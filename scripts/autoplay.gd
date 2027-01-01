extends RefCounted
## Plays whole runs without graphics and prints how they went. Press T in the editor.
## It plays simply: random path, random story choices, greedy attacks, never moves.

const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Run = preload("res://scripts/run.gd")
const Battle = preload("res://scripts/battle.gd")


static func report(count: int) -> void:
	var ends: Array = []
	ends.resize(Db.MAPS.size() * Run.ROWS)
	ends.fill(0)
	var squad: Array = []
	squad.resize(Db.MAPS.size())
	squad.fill(0)
	var cleared: Array = squad.duplicate()
	var wins: int = 0
	var lost: int = 0
	var met: int = 0
	var fights: int = 0
	var rounds: int = 0
	var longest: int = 0
	for i: int in range(count):
		var r: Run = Run.new()
		r.join(r.starters()[0])
		var won: bool = false
		while true:
			camp(r)
			var open: Array = r.reachable()
			if r.map_cleared():
				cleared[r.map_no] += 1
				squad[r.map_no] += r.party.size()
				if r.last_map():
					won = true
					break
				var l: Dictionary = r.make_landing()
				var pick: Dictionary = l["choices"][2 if r.party.size() < 4 else 0]
				r.choose(l, pick)
				r.next_map()
				continue
			var type: String = r.enter(open[r.rng.randi() % open.size()])
			if type == "event" or type == "survivor":
				var e: Dictionary = r.make_event(type == "survivor")
				var can: Array = e["choices"].filter(r.can_choose)
				var c: Dictionary = can[0] if type == "survivor" else can[r.rng.randi() % can.size()]
				if not r.choose(e, c)["fight"]:
					continue
				type = "fight"
				camp(r)
			if type != "cache":
				var n: int = fight(r, type)
				fights += 1
				rounds += n
				longest = maxi(longest, n)
				r.after_fight()
				if r.party.is_empty():
					break
				r.heal_drop()
			r.scrap_reward(type)
			var loot: Array = r.make_rewards(type)
			r.take(loot[2])
		if won:
			wins += 1
		else:
			ends[r.map_no * Run.ROWS + r.at.y] += 1
		lost += r.lost.size()
		met += r.seen.size()
	print("AUTOPLAY runs %d, won %.1f%%" % [count, 100.0 * wins / count])
	for m: int in range(Db.MAPS.size()):
		print("map %d: boss beaten in %d runs, %.1f characters alive after it" % [m + 1, cleared[m], float(squad[m]) / maxi(1, cleared[m])])
	print("runs that ended on each step: ", ends)
	print("characters met %.1f, lost %.1f per run" % [float(met) / count, float(lost) / count])
	print("rounds per fight %.1f, longest %d" % [float(rounds) / fights, longest])


static func fight(r: Run, type: String) -> int:
	var b: Battle = Battle.new()
	b.setup(r.party, r.make_foes(type), r.bag, r.threat())
	while b.winner() == 0 and b.round_no < 100:
		b.start_round()
		for u: Unit in b.living(b.heroes):
			b.auto_plan(u)
		b.begin_resolve()
		while b.winner() == 0:
			var u: Unit = b.next_actor()
			if u == null:
				break
			b.act(u)
		if b.winner() == 0:
			b.end_round()
	return b.round_no


static func camp(r: Run) -> void:
	for u: Unit in r.party:
		for it: Dictionary in r.bag.duplicate():
			if not r.can_equip(u, it):
				if it["kind"] == "use" and int(it["spec"]["heal"]) > 0 and u.max_hp - u.hp >= int(it["spec"]["heal"]):
					r.heal_with(u, it)
				continue
			if it["kind"] == "ability":
				r.equip(u, it)
			elif it["kind"] == "weapon" and (u.weapon.is_empty() or int(it["rarity"]) > int(u.weapon["rarity"])):
				r.equip(u, it)
			elif it["kind"] == "armor" and (u.armor.is_empty() or int(it["armor"]) > int(u.armor["armor"])):
				r.equip(u, it)
	while r.scrap >= 7:
		r.craft(Db.RECIPES[0])
	Battle.deploy(r.party)
