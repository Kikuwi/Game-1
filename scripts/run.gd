extends RefCounted
## The state of one run: map, squad, bag, and what happens at a node.

const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Factory = preload("res://scripts/factory.gd")
const Known = preload("res://scripts/known.gd")
const Battle = preload("res://scripts/battle.gd")

const ROWS: int = 9
const LANES: int = 5
const MAX_PARTY: int = 6
## How many event nodes are trials.
const TRIAL_CHANCE: float = 0.3
## Chance that a won fight also leaves a Heal Pack, so that a squad can last several maps.
const HEAL_DROP: float = 0.45

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var party: Array = []
var bag: Array = []
var scrap: int = 6
var keys: int = 0
## Ability tokens, shared by the squad.
var tokens: int = 2
## Everyone eats one in every room, the bench too.
var rations: int = 12
## Who went without food in the last room.
var hungry: Array = []
## Things the squad has blueprints for, or has taken apart.
var recipes: Array = []
## People who were left to die. They do not come back in this run.
var gone: Array = []
var map_no: int = 0
var nodes: Dictionary = {}
var at: Vector2i = Vector2i(-1, -1)
var lost: Array = []
var seen: Array = []
var event_deck: Array = []
## True in the real game: what the squad gets, the player learns about.
var learns: bool = false
## Whether the last node was an unknown one.
var was_unknown: bool = false
## Kinds of the monsters in the last fight. They decide the loot.
var fought: Array = []


func _init() -> void:
	rng.randomize()
	make_map()
	bag = [Db.item("use", "heal"), Db.item("use", "heal"), Db.item("use", "grenade")]


func depth() -> int:
	return maxi(0, at.y)


## Difficulty of the run so far: the row, plus a step for every map already cleared.
func threat() -> int:
	return map_no * Db.MAP_STEP + depth()


func last_map() -> bool:
	return map_no == Db.MAPS.size() - 1


func map_cleared() -> bool:
	return at.y == ROWS - 1


## The squad, its wounds and the bag carry over. Only the board is new.
func next_map() -> void:
	map_no += 1
	at = Vector2i(-1, -1)
	nodes = {}
	for u: Unit in party:
		u.maps_survived += 1
	make_map()


# --- Map ---

## Four walks from the bottom to the boss. Keys are (lane, row).
func make_map() -> void:
	var starts: Array = [0, 1, 3, 4]
	for s: int in starts:
		var lane: int = s
		for row: int in range(ROWS - 1):
			var key: Vector2i = Vector2i(lane, row)
			if not nodes.has(key):
				nodes[key] = {"type": pick_type(row), "next": [], "done": false}
			var to: int = 2
			if row < ROWS - 2:
				to = clampi(lane + rng.randi_range(-1, 1), 0, LANES - 1)
				var side: Vector2i = Vector2i(to, row)
				if to != lane and nodes.has(side) and nodes[side]["next"].has(Vector2i(lane, row + 1)):
					to = lane
			var next: Vector2i = Vector2i(to, row + 1)
			if not nodes[key]["next"].has(next):
				nodes[key]["next"].append(next)
			lane = to
	nodes[Vector2i(2, ROWS - 1)] = {"type": "boss", "next": [], "done": false}


func pick_type(row: int) -> String:
	if row == 0:
		return "fight"
	if row == 1:
		return "survivor" if map_no == 0 else "event"
	var r: float = rng.randf()
	if row == ROWS - 2:
		return "event" if r < 0.5 else ("cache" if r < 0.75 else "unknown")
	if row >= 4 and r < 0.13:
		return "elite"
	if r < 0.4:
		return "fight"
	if r < 0.74:
		return "event"
	return "unknown" if r < 0.92 else "cache"


func reachable() -> Array:
	if at.y < 0:
		return nodes.keys().filter(func(k: Vector2i) -> bool: return k.y == 0)
	return nodes[at]["next"]


func enter(key: Vector2i) -> String:
	at = key
	nodes[key]["done"] = true
	was_unknown = nodes[key]["type"] == "unknown"
	eat()
	return nodes[key]["type"]


func eat() -> void:
	hungry = []
	var order: Array = party.duplicate()
	order.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp < b.hp)
	for u: Unit in order:
		if rations > 0:
			rations -= 1
		else:
			u.hp = maxi(1, u.hp - 3)
			hungry.append(u.name)


func rooms_left(mouths: int) -> int:
	return int(float(rations) / maxi(1, mouths))


# --- Unknown places ---

## A short scene: two or three things to look at, and often something that happens.
func make_scene(step: int) -> Dictionary:
	var rooms: Array = Db.ROOMS if step == 0 else Db.DEEPER
	var room: Array = rooms[rng.randi() % rooms.size()]
	var sights: Array = Db.SIGHTS.duplicate()
	var text: Array = []
	var options: Array = []
	var moment: bool = rng.randf() < 0.65
	for i: int in range(2 if moment else 3):
		var s: Array = sights.pop_at(rng.randi() % sights.size())
		text.append("%s %s" % [Db.PLACES[i], s[0]])
		options.append({"label": s[1], "odds": s[2]})
	if moment:
		var m: Array = Db.MOMENTS[rng.randi() % Db.MOMENTS.size()]
		text.append(m[0])
		options.append({"label": m[1], "odds": m[2]})
	options.append({"label": "Grab something and get out of here", "odds": {"grab": 1}})
	return {"title": room[0], "text": room[1] + "\n\n" + " ".join(text), "options": options, "step": step}


## Rolls what comes of a choice. gains: [kind, amount or item].
func follow(scene: Dictionary, option: Dictionary) -> Dictionary:
	var sum: float = 0.0
	for k: String in option["odds"]:
		sum += option["odds"][k]
	var roll: float = rng.randf() * sum
	var kind: String = "nothing"
	for k: String in option["odds"]:
		kind = k
		roll -= option["odds"][k]
		if roll < 0.0:
			break
	if kind == "scene" and scene["step"] >= 2:
		kind = "cache"
	elif kind == "elite" and at.y < 4:
		kind = "fight"
	elif kind == "person" and party.size() >= MAX_PARTY:
		kind = "item"
	var out: Dictionary = {"kind": kind, "text": "", "gains": [], "unit": null}
	if Db.SAY.has(kind):
		out["text"] = Db.SAY[kind][rng.randi() % Db.SAY[kind].size()]
	match kind:
		"person":
			out["unit"] = find_recruit()
		"item":
			var it: Dictionary = Db.random_item(rng, threat(), 0, "")
			gain(it)
			out["gains"] = [["found", it]]
		"scrap":
			scrap += 10
			out["gains"] = [["scrap", 10]]
		"token":
			tokens += 1
			out["gains"] = [["token", 1]]
		"ration":
			rations += 15
			out["gains"] = [["ration", 15]]
		"grab":
			scrap += 3
			rations += 4
			out["gains"] = [["scrap", 3], ["ration", 4]]
		"hurt":
			var who: Unit = party[rng.randi() % party.size()]
			who.hp = maxi(1, who.hp - 5)
			out["text"] += " %s loses 5 health." % who.name
	return out


# --- Survivors ---

func make_plight() -> Dictionary:
	return Db.PLIGHTS[rng.randi() % Db.PLIGHTS.size()]


## Ties somebody up and takes what they have. They may fight, or something may come for them.
func rob(u: Unit, plight: Dictionary) -> Dictionary:
	gone.append(u.id)
	var it: Dictionary = Db.random_item(rng, threat(), 1, "")
	gain(it)
	scrap += 10
	rations += 6
	var out: Dictionary = {"gains": [["found", it], ["scrap", 10], ["ration", 6]], "fight": false}
	var r: float = rng.randf()
	if r < plight["fights"]:
		var who: Unit = party[rng.randi() % party.size()]
		who.hp = maxi(1, who.hp - 3)
		out["text"] = Db.ROBBED["struggle"] % [u.name, who.name]
	elif r < plight["fights"] + plight["chased"]:
		out["text"] = Db.ROBBED["chased"] % u.name
		out["fight"] = true
	else:
		out["text"] = Db.ROBBED["yield"] % u.name
	return out


# --- Crafting ---

func crafters() -> Array:
	return party.filter(func(u: Unit) -> bool: return Db.CRAFTERS.has(u.id))


## The one in the squad who can work on this, or null.
func crafter_for(id: String) -> Unit:
	for u: Unit in crafters():
		if Db.CRAFTERS[u.id]["can"].has(id):
			return u
	return null


func knows_recipe(u: Unit, id: String) -> bool:
	return Db.CRAFTERS[u.id]["can"].has(id) and (Db.CRAFTERS[u.id]["knows"].has(id) or recipes.has(id))


func recipes_of(u: Unit) -> Array:
	return Db.CRAFTERS[u.id]["can"].filter(func(id: String) -> bool: return knows_recipe(u, id)).map(func(id: String) -> Dictionary: return Db.item(Db.kind_of(id), id))


## Taking this apart would teach somebody how to make it.
func teaches(it: Dictionary) -> bool:
	var u: Unit = crafter_for(it["id"])
	return u != null and not knows_recipe(u, it["id"])


## The next thing worth saving scrap for: {name, cost}, or empty without a crafter.
func goal() -> Dictionary:
	var all: Array = []
	for u: Unit in crafters():
		all.append_array(recipes_of(u))
	if all.is_empty():
		return {}
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Db.cost(a) < Db.cost(b))
	for it: Dictionary in all:
		if Db.cost(it) > scrap:
			return {"name": it["name"], "cost": Db.cost(it)}
	return {"name": all[-1]["name"], "cost": Db.cost(all[-1])}


func repair(it: Dictionary) -> void:
	scrap -= repair_cost(it)
	bag.erase(it)
	gain(Db.item(it["kind"], it["id"]))


static func repair_cost(it: Dictionary) -> int:
	return int(Db.cost(it) / 2.0)


# --- Squad ---

func starters() -> Array:
	var rows: Array = Db.HEROES.filter(func(r: Array) -> bool: return r[3] == 1)
	var out: Array = []
	while out.size() < 3:
		var r: Array = rows[rng.randi() % rows.size()]
		rows.erase(r)
		out.append(Factory.hero(r))
	return out


func join(u: Unit) -> void:
	u.slot = -1
	party.append(u)
	seen.append(u.id)
	if learns:
		Known.learn(u.weapon)
	var ranged: bool = u.weapon_spec()["reach"] == "any"
	u.slot = Battle.free_slot(party, u, [3, 2, 4, 0, 1] if ranged else [0, 1, 3, 2, 4])


func find_recruit() -> Unit:
	var here: Array = party.map(func(u: Unit) -> String: return u.id)
	var pool: Array = Db.HEROES.filter(func(r: Array) -> bool: return not seen.has(r[0]) and not gone.has(r[0]))
	if pool.is_empty():
		pool = Db.HEROES.filter(func(r: Array) -> bool: return not here.has(r[0]) and not gone.has(r[0]))
	if pool.is_empty():
		pool = Db.HEROES.filter(func(r: Array) -> bool: return not here.has(r[0]))
	var u: Unit = Factory.hero(pool[rng.randi() % pool.size()])
	if lost.has(u.name):
		u.desc = "You buried them. They insist you did not."
	u.hp = int(u.max_hp * rng.randf_range(0.75, 1.0))
	return u


## The dead leave their weapon and armor behind. Their abilities are gone.
func after_fight() -> Array:
	var names: Array = []
	for u: Unit in party:
		u.reset_fight()
		if not u.alive():
			names.append(u.name)
			if not u.weapon.is_empty():
				bag.append(u.weapon)
			if not u.armor.is_empty():
				bag.append(u.armor)
	lost.append_array(names)
	party = party.filter(func(u: Unit) -> bool: return u.alive())
	if has_passive("bedside"):
		for u: Unit in party:
			u.hp = mini(u.max_hp, u.hp + 3)
	return names


func has_passive(id: String) -> bool:
	return party.any(func(u: Unit) -> bool: return u.passives.has(id))


## Passives this character could still learn.
func can_learn(u: Unit) -> Array:
	if u.passives.size() >= Db.MAX_PASSIVES:
		return []
	return Db.PASSIVES.keys().filter(func(k: String) -> bool: return Db.PASSIVES[k]["for"].has(u.archetype) and not u.passives.has(k))


# --- Trials ---

## One offer for everybody who can still learn. Wounded people do worse.
func make_trial() -> Dictionary:
	var t: Array = Db.TRIALS[rng.randi() % Db.TRIALS.size()]
	var offers: Array = []
	for u: Unit in party:
		var pool: Array = can_learn(u)
		if not pool.is_empty():
			offers.append({"unit": u, "passive": pool[rng.randi() % pool.size()], "chance": 0.7 if u.hp * 2 > u.max_hp else 0.5})
	return {"title": t[0], "text": t[1], "offers": offers}


func attempt(offer: Dictionary) -> bool:
	var u: Unit = offer["unit"]
	if rng.randf() < offer["chance"]:
		u.passives.append(offer["passive"])
		return true
	u.hp = maxi(1, u.hp - 8)
	return false


# --- Caches ---

func make_cache() -> Dictionary:
	var type: String = Db.CACHES.keys()[rng.randi() % Db.CACHES.size()]
	var c: Dictionary = Db.CACHES[type].duplicate(true)
	c["type"] = type
	c["unit"] = find_recruit() if party.size() < MAX_PARTY and rng.randf() < 0.08 else null
	c["lure"] = [] if c["unit"] != null or rng.randf() < 0.45 else Db.LURES[rng.randi() % Db.LURES.size()]
	return c


## Three things out of a cache. A locked chest holds better ones.
func cache_rewards(c: Dictionary, locked: bool) -> Array:
	var out: Array = pick_three(2 if locked else 0, c["loot"])
	if c["type"] == "shrine" and not make_trial()["offers"].is_empty():
		out[2] = Db.trial()
	elif rng.randf() < 0.45:
		var it: Dictionary = Db.random_item(rng, threat() + 2, 1, "")
		if Db.maker(it["id"]) != "" and not recipes.has(it["id"]):
			out[2] = Db.blueprint(it, Db.BLUEPRINT_STORY[rng.randi() % Db.BLUEPRINT_STORY.size()])
	return out


## What was behind the thing that caught the eye.
func follow_lure() -> Dictionary:
	var r: float = rng.randf()
	if r < 0.3:
		var it: Dictionary = Db.random_item(rng, threat(), 1, "")
		gain(it)
		return {"text": "Somebody hid this well, and not long ago. You gain %s." % it["name"], "fight": false, "unit": null}
	if r < 0.5:
		scrap += 10
		return {"text": "A loose board, and behind it a tin full of metal. +10 scrap.", "fight": false, "unit": null}
	if r < 0.62:
		tokens += 1
		return {"text": "A coin, still spinning. You gain an ability token.", "fight": false, "unit": null}
	if r < 0.66 and party.size() < MAX_PARTY:
		var u: Unit = find_recruit()
		return {"text": "It was a person, hiding from you. They look relieved.", "fight": false, "unit": u}
	if r < 0.83:
		return {"text": "It was waiting for you to do exactly this.", "fight": true, "unit": null}
	return {"text": Db.LURE_STORY[rng.randi() % Db.LURE_STORY.size()], "fight": false, "unit": null}


func dismiss(u: Unit) -> void:
	for g: Dictionary in [u.weapon, u.armor]:
		if not g.is_empty():
			bag.append(g)
	party.erase(u)
	if not party.any(func(p: Unit) -> bool: return p.slot >= 0):
		Battle.deploy(party)


# --- Bag ---

func equip(u: Unit, it: Dictionary) -> void:
	bag.erase(it)
	if it["kind"] == "weapon":
		if not u.weapon.is_empty():
			bag.append(u.weapon)
		u.weapon = it
	elif it["kind"] == "armor":
		if not u.armor.is_empty():
			bag.append(u.armor)
		u.armor = it


## Puts a weapon or armor back into the bag. Abilities stay for good.
func unequip(u: Unit, kind: String) -> void:
	if kind == "weapon" and not u.weapon.is_empty():
		bag.append(u.weapon)
		u.weapon = {}
	elif kind == "armor" and not u.armor.is_empty():
		bag.append(u.armor)
		u.armor = {}


func can_equip(u: Unit, it: Dictionary) -> bool:
	return fits(u, it) and not it.get("broken", false)


## Whether it is made for this kind of fighter, broken or not.
func fits(u: Unit, it: Dictionary) -> bool:
	match it["kind"]:
		"weapon":
			return u.can_wield(it)
		"armor":
			return u.can_wear(it)
	return false


func heal_with(u: Unit, it: Dictionary) -> void:
	bag.erase(it)
	u.hp = mini(u.max_hp, u.hp + Battle.heal_amount(party, int(it["spec"]["heal"])))


func salvage(it: Dictionary) -> void:
	if teaches(it):
		recipes.append(it["id"])
	bag.erase(it)
	scrap += int(Db.SALVAGE[it["rarity"]])


func craft(it: Dictionary) -> void:
	scrap -= Db.cost(it)
	gain(Db.item(it["kind"], it["id"]))


func gain(it: Dictionary) -> void:
	if it["kind"] == "blueprint":
		if not recipes.has(it["id"]):
			recipes.append(it["id"])
		return
	if learns and not it.get("broken", false):
		Known.learn(it)
	if it["kind"] == "key":
		keys += 1
	else:
		bag.append(it)


# --- Nodes ---

func make_foes(type: String) -> Array:
	var level: int = threat()
	var ids: Array = []
	if type == "boss":
		ids = Db.MAPS[map_no]["boss"].duplicate()
	elif type == "elite":
		ids = ["collector", "stitcher" if rng.randf() < 0.5 else "choir"]
	else:
		var budget: Array = Db.MAPS[map_no]["budget"]
		var left: int = budget[mini(depth(), budget.size() - 1)]
		var room: int = 5
		while left >= 2 and room > 0:
			var least: int = mini(4, int(float(left) / room))
			var pool: Array = Db.FOES.keys().filter(func(k: String) -> bool: return Db.FOES[k]["row"] <= level and Db.FOES[k]["cost"] >= least and Db.FOES[k]["cost"] <= left and Db.FOES[k]["size"] <= room and not (Db.FOES[k]["size"] == 2 and ids.has(k)))
			if pool.is_empty():
				break
			var id: String = pool[rng.randi() % pool.size()]
			ids.append(id)
			left -= int(Db.FOES[id]["cost"])
			room -= int(Db.FOES[id]["size"])
	fought = ids.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool: return Db.FOES[a]["size"] > Db.FOES[b]["size"])
	var out: Array = []
	for id: String in ids:
		var f: Unit = Factory.foe(id, level)
		var order: Array = [0, 1, 3, 2, 4] if Db.FOES[id]["line"] == "front" else [3, 2, 4, 0, 1]
		f.slot = Battle.free_slot(out, f, order)
		if f.slot >= 0:
			out.append(f)
	return out


func make_event(survivor: bool) -> Dictionary:
	var e: Dictionary = {}
	if survivor:
		e = Db.SURVIVOR.duplicate(true)
	else:
		if event_deck.is_empty():
			event_deck = range(Db.EVENTS.size())
		var i: int = event_deck[rng.randi() % event_deck.size()]
		event_deck.erase(i)
		e = Db.EVENTS[i].duplicate(true)
	e["unit"] = find_recruit()
	return e


func make_landing() -> Dictionary:
	var e: Dictionary = Db.LANDING.duplicate(true)
	e["unit"] = find_recruit()
	# Somebody new is rare, so the knock on the door does not always come.
	if rng.randf() < 0.5:
		e["unit"] = null
		e["choices"].pop_back()
	return e


func recruits(c: Dictionary) -> bool:
	return c["fx"].any(func(f: Array) -> bool: return f[0] == "recruit")


func can_choose(c: Dictionary) -> bool:
	return scrap >= c["scrap"] and keys >= c["key"] and not (recruits(c) and party.size() >= MAX_PARTY)


## Applies a story choice and tells what happened. Events never kill.
func choose(e: Dictionary, c: Dictionary) -> Dictionary:
	var text: Array = []
	var fight: bool = false
	var joined: Unit = null
	for f: Array in c["fx"]:
		var n: int = f[1]
		var who: Unit = party[rng.randi() % party.size()]
		match f[0]:
			"scrap":
				scrap += n
				text.append("%+d scrap." % n)
			"key":
				keys += n
				text.append("%+d key." % n)
			"heal":
				for u: Unit in party:
					u.hp = mini(u.max_hp, u.hp + n)
				text.append("Everyone heals %d." % n)
			"hurt":
				who.hp = maxi(1, who.hp - n)
				text.append("%s loses %d health." % [who.name, n])
			"hurt_all":
				for u: Unit in party:
					u.hp = maxi(1, u.hp - n)
				text.append("Everyone loses %d health." % n)
			"maxhp":
				who.max_hp += n
				who.hp += n
				text.append("%s gains %d max health." % [who.name, n])
			"speed":
				who.base_speed += n
				text.append("%s gains %d speed." % [who.name, n])
			"passive":
				var can: Array = party.filter(func(u: Unit) -> bool: return not can_learn(u).is_empty())
				if can.is_empty():
					text.append("Nobody has anything left to learn.")
				else:
					who = can[rng.randi() % can.size()]
					var pool: Array = can_learn(who)
					var id: String = pool[rng.randi() % pool.size()]
					who.passives.append(id)
					text.append("%s learns %s: %s" % [who.name, Db.PASSIVES[id]["name"], Db.PASSIVES[id]["desc"]])
			"item", "weapon":
				var it: Dictionary = Db.random_item(rng, threat(), n, "" if f[0] == "item" else f[0])
				gain(it)
				text.append("You gain %s." % it["name"])
			"token":
				tokens += n
				text.append("You gain %d ability tokens." % n)
			"ration":
				rations += n
				text.append("+%d rations." % n)
			"maybe":
				if rng.randf() < 0.3 and party.size() < MAX_PARTY:
					join(e["unit"])
					joined = e["unit"]
					text.append("Under it lies a living person, holding their breath.")
				else:
					var it: Dictionary = Db.random_item(rng, threat(), 1, "")
					gain(it)
					text.append("Nobody is under it. Only the breathing, and %s." % it["name"])
			"recruit":
				join(e["unit"])
				joined = e["unit"]
				text.append("%s joins you." % e["unit"].name)
			"fight":
				fight = true
				text.append("Something heard you.")
	if text.is_empty():
		text.append("You walk on. Nothing follows, as far as you can tell.")
	return {"text": " ".join(text), "fight": fight, "joined": joined}


func pick_three(best: int, loot: Array) -> Array:
	var out: Array = []
	var tries: int = 0
	while out.size() < 3:
		tries += 1
		# Narrow pools run dry, so after a while anything will do.
		var pool: Array = loot if tries < 12 else Db.ANY_LOOT
		var it: Dictionary = Db.random_item(rng, threat(), best, "", pool)
		# Broken things are a step better than usual. A crafter has to fix them first.
		if it["kind"] != "use" and rng.randf() < 0.16:
			it = Db.random_item(rng, threat() + 3, mini(best + 1, 4), it["kind"])
			it["broken"] = true
			it["name"] = "Broken " + it["name"]
		if not out.any(func(o: Dictionary) -> bool: return o["name"] == it["name"]):
			out.append(it)
	return out


## Three things that fit the monsters of the last fight.
func make_rewards(type: String) -> Array:
	var loot: Array = [0.0, 0.0, 0.0]
	for id: String in fought:
		for i: int in range(3):
			loot[i] += float(Db.LOOT[id][i]) / fought.size()
	var out: Array = pick_three({"boss": 3, "elite": 2}.get(type, 0), Db.ANY_LOOT if fought.is_empty() else loot)
	if fought.any(func(id: String) -> bool: return Db.SINGERS.has(id)) and not make_trial()["offers"].is_empty():
		out[2] = Db.trial()
	return out


## Once in a long while a fight frees somebody. They come instead of the chest.
func make_captive(type: String) -> Unit:
	if party.size() < MAX_PARTY and threat() > 0 and type != "boss" and rng.randf() < 0.07:
		return find_recruit()
	return null


func scrap_reward(type: String) -> int:
	var n: int = 4 + int(threat() / 2.0) + rng.randi_range(0, 3) + (0 if type == "fight" else 6) + (4 if has_passive("scavenger") else 0)
	scrap += n
	return n


## Plenty for now. Deeper rooms hold more, so that they can feed a bigger squad.
func ration_reward() -> int:
	var n: int = 10 + threat() + rng.randi_range(0, 4)
	rations += n
	return n


func token_reward(type: String) -> int:
	var n: int = {"boss": 2, "elite": 1}.get(type, 1 if rng.randf() < 0.45 else 0)
	tokens += n
	return n


func heal_drop() -> bool:
	if rng.randf() >= HEAL_DROP:
		return false
	gain(Db.item("use", "heal"))
	return true
