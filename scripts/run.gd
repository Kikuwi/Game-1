extends RefCounted
## The state of one run: map, squad, bag, and what happens at a node.

const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Factory = preload("res://scripts/factory.gd")
const Battle = preload("res://scripts/battle.gd")

const ROWS: int = 9
const LANES: int = 5
const MAX_PARTY: int = 6
## Chance that a won fight also leaves a Heal Pack, so that a squad can last several maps.
const HEAL_DROP: float = 0.45

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var party: Array = []
var bag: Array = []
var scrap: int = 6
var keys: int = 0
var map_no: int = 0
var nodes: Dictionary = {}
var at: Vector2i = Vector2i(-1, -1)
var lost: Array = []
var seen: Array = []
var event_deck: Array = []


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
	if row == ROWS - 2:
		return "event" if rng.randf() < 0.6 else "cache"
	var r: float = rng.randf()
	if row >= 4 and r < 0.17:
		return "elite"
	if r < 0.55:
		return "fight"
	return "event" if r < 0.83 else "cache"


func reachable() -> Array:
	if at.y < 0:
		return nodes.keys().filter(func(k: Vector2i) -> bool: return k.y == 0)
	return nodes[at]["next"]


func enter(key: Vector2i) -> String:
	at = key
	nodes[key]["done"] = true
	return nodes[key]["type"]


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
	var ranged: bool = u.weapon_spec()["reach"] == "any"
	u.slot = Battle.free_slot(party, u, [3, 2, 4, 0, 1] if ranged else [0, 1, 3, 2, 4])


func find_recruit() -> Unit:
	var here: Array = party.map(func(u: Unit) -> String: return u.id)
	var pool: Array = Db.HEROES.filter(func(r: Array) -> bool: return not seen.has(r[0]))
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
	return names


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
	elif it["kind"] == "ability":
		u.abilities.append(it)


## Puts a weapon or armor back into the bag. Abilities stay for good.
func unequip(u: Unit, kind: String) -> void:
	if kind == "weapon" and not u.weapon.is_empty():
		bag.append(u.weapon)
		u.weapon = {}
	elif kind == "armor" and not u.armor.is_empty():
		bag.append(u.armor)
		u.armor = {}


func can_equip(u: Unit, it: Dictionary) -> bool:
	match it["kind"]:
		"weapon":
			return u.can_wield(it)
		"armor":
			return u.can_wear(it)
		"ability":
			var known: Array = u.abilities.map(func(a: Dictionary) -> String: return a["id"])
			return u.abilities.size() < u.ability_slots and not known.has(it["id"])
	return false


func heal_with(u: Unit, it: Dictionary) -> void:
	bag.erase(it)
	u.hp = mini(u.max_hp, u.hp + Battle.heal_amount(party, int(it["spec"]["heal"])))


func salvage(it: Dictionary) -> void:
	bag.erase(it)
	scrap += int(Db.SALVAGE[it["rarity"]])


func craft(recipe: Array) -> void:
	scrap -= int(recipe[2])
	gain(Db.item(recipe[1], recipe[0]))


func gain(it: Dictionary) -> void:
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
	if survivor or (party.size() < 3 and rng.randf() < 0.5):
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
	return e


func recruits(c: Dictionary) -> bool:
	return c["fx"].any(func(f: Array) -> bool: return f[0] == "recruit")


func can_choose(c: Dictionary) -> bool:
	return scrap >= c["scrap"] and keys >= c["key"] and not (recruits(c) and party.size() >= MAX_PARTY)


## Applies a story choice and tells what happened. Events never kill.
func choose(e: Dictionary, c: Dictionary) -> Dictionary:
	var text: Array = []
	var fight: bool = false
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
			"item", "weapon", "ability":
				var it: Dictionary = Db.random_item(rng, threat(), n, "" if f[0] == "item" else f[0])
				gain(it)
				text.append("You gain %s." % it["name"])
			"recruit":
				join(e["unit"])
				text.append("%s joins you." % e["unit"].name)
			"fight":
				fight = true
				text.append("Something heard you.")
	if text.is_empty():
		text.append("You walk on. Nothing follows, as far as you can tell.")
	return {"text": " ".join(text), "fight": fight}


## Three things to pick one from. Small squads are offered people.
func make_rewards(type: String) -> Array:
	var best: int = {"boss": 2, "elite": 1}.get(type, 0)
	var out: Array = []
	for i: int in range(3):
		var it: Dictionary = Db.random_item(rng, threat(), best, "")
		while out.any(func(o: Dictionary) -> bool: return o["name"] == it["name"]):
			it = Db.random_item(rng, threat(), best, "")
		out.append(it)
	if party.size() < MAX_PARTY and threat() > 0 and type != "boss" and rng.randf() < (0.8 if party.size() < 3 else 0.4):
		var u: Unit = find_recruit()
		out[2] = {"kind": "recruit", "name": u.name, "unit": u, "rarity": 1, "desc": ""}
	return out


func take(reward: Dictionary) -> void:
	if reward["kind"] == "recruit":
		join(reward["unit"])
	else:
		gain(reward)


func scrap_reward(type: String) -> int:
	var n: int = 4 + int(threat() / 2.0) + rng.randi_range(0, 3) + (0 if type == "fight" else 6)
	scrap += n
	return n


func heal_drop() -> bool:
	if rng.randf() >= HEAL_DROP:
		return false
	gain(Db.item("use", "heal"))
	return true
