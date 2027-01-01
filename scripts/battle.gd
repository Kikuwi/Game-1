extends RefCounted
## The rules of a fight, with no graphics, so that the balance test can play them too.
## Slots of a side:   back 2    front 0
##                    back 3
##                    back 4    front 1

const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Factory = preload("res://scripts/factory.gd")

const TRIANGLE: Dictionary = {0: [0, 2, 3], 1: [1, 3, 4], 2: [2, 0, 3], 3: [3, 0, 1], 4: [4, 1, 3]}
const LARGE_SLOTS: Array = [0, 2, 3]

var heroes: Array = []
var foes: Array = []
var bag: Array = []
var threat: int = 0
var round_no: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(party: Array, enemies: Array, inventory: Array, level: int) -> void:
	rng.randomize()
	heroes = party
	foes = enemies
	bag = inventory
	threat = level
	for u: Unit in heroes:
		u.reset_fight()
	if living(heroes).is_empty():
		deploy(heroes)


func living(side: Array) -> Array:
	return side.filter(func(u: Unit) -> bool: return u.alive() and u.slot >= 0)


func allies_of(u: Unit) -> Array:
	return foes if u.is_foe else heroes


func enemies_of(u: Unit) -> Array:
	return heroes if u.is_foe else foes


static func unit_at(side: Array, cell: int) -> Unit:
	for u: Unit in side:
		if u.alive() and cell in u.cells():
			return u
	return null


static func units_in(side: Array, cells: Array) -> Array:
	var out: Array = []
	for c: int in cells:
		var u: Unit = unit_at(side, c)
		if u != null and not out.has(u):
			out.append(u)
	return out


static func pattern_cells(cell: int, pattern: String) -> Array:
	match pattern:
		"triangle":
			return TRIANGLE[cell]
		"row":
			return [0, 1] if cell < 2 else [2, 3, 4]
		"all":
			return [0, 1, 2, 3, 4]
	return [cell]


# --- Placement ---

static func free_slot(side: Array, u: Unit, order: Array) -> int:
	for c: int in order:
		if u.size == 2 and not LARGE_SLOTS.has(c):
			continue
		var want: Array = [c, c + 1] if u.size == 2 else [c]
		var taken: Array = units_in(side, want)
		taken.erase(u)
		if taken.is_empty():
			return c
	return -1


## Free placement before a fight. Whoever stood there goes to the freed slot, or to the bench.
static func place(side: Array, u: Unit, cell: int) -> void:
	if u.size == 2 and not LARGE_SLOTS.has(cell):
		cell = {1: 0, 4: 3}[cell]
	var old: Array = u.cells()
	var want: Array = [cell, cell + 1] if u.size == 2 else [cell]
	var moved: Array = units_in(side, want)
	moved.erase(u)
	u.slot = cell
	for m: Unit in moved:
		m.slot = -1
	for m: Unit in moved:
		m.slot = free_slot(side, m, old + [0, 1, 3, 2, 4])


## Puts everybody on the board: melee in front, ranged behind.
static func deploy(side: Array) -> void:
	for u: Unit in side:
		u.slot = -1
	for u: Unit in side:
		if u.alive():
			var ranged: bool = u.weapon_spec()["reach"] == "any"
			u.slot = free_slot(side, u, [3, 2, 4, 0, 1] if ranged else [0, 1, 3, 2, 4])


## During a fight a move swaps with one small unit or takes empty slots.
func can_move(u: Unit, cell: int) -> bool:
	if u.size == 2:
		return cell != u.slot and LARGE_SLOTS.has(cell) and free_slot(allies_of(u), u, [cell]) == cell
	var other: Unit = unit_at(allies_of(u), cell)
	return other != u and (other == null or other.size == 1)


func swap_to(u: Unit, cell: int) -> void:
	var other: Unit = unit_at(allies_of(u), cell)
	if other != null and other != u:
		other.slot = u.slot
	u.slot = cell


# --- Planning ---

## Extra damage from the attacker's trait. Thrown items do not get it.
func trait_damage(u: Unit, t: Unit, type: String) -> int:
	if type == "item":
		return 0
	match u.archetype:
		"rogue":
			return 0 if t.acted else 4
		"sharpshooter":
			return 4 if t.slot >= 2 else 0
		"brawler":
			return 5 if u.hp * 2 <= u.max_hp else 0
	return 0


## Healing items do more while a medic is alive in the squad.
static func heal_amount(side: Array, amount: int) -> int:
	for u: Unit in side:
		if u.alive() and u.archetype == "medic":
			return int(ceil(amount * 1.5))
	return amount


func covered(t: Unit) -> bool:
	if t.slot < 2:
		return false
	return units_in(allies_of(t), [0, 1]).any(func(a: Unit) -> bool: return a.archetype == "guardian")


func start_round() -> void:
	round_no += 1
	if living(heroes).is_empty():
		deploy(heroes)
	for u: Unit in heroes + foes:
		u.plan = {}
		u.acted = false
		u.guard = false
	for f: Unit in living(foes):
		plan_foe(f)


func make_plan(type: String, spec: Dictionary, cell: int, target: Unit, ref: Dictionary) -> Dictionary:
	return {"type": type, "spec": spec, "cell": cell, "target": target, "ref": ref}


func target_side(u: Unit, spec: Dictionary) -> Array:
	return allies_of(u) if spec["reach"] == "ally" or spec["reach"] == "self" else enemies_of(u)


## Slots this attack may aim at now. Melee has to clear the front line before it reaches the back.
func legal_cells(u: Unit, spec: Dictionary) -> Array:
	if spec["reach"] == "self":
		return u.cells()
	var side: Array = target_side(u, spec)
	var pool: Array = [0, 1, 2, 3, 4]
	if spec["reach"] == "melee":
		pool = [2, 3, 4] if units_in(side, [0, 1]).is_empty() else [0, 1]
	var out: Array = []
	for c: int in pool:
		if not units_in(side, pattern_cells(c, spec["pattern"])).is_empty():
			out.append(c)
	return out


func plan_foe(f: Unit) -> void:
	var i: int = (round_no - 1) % f.moves.size() if f.cycle else rng.randi() % f.moves.size()
	var spec: Dictionary = f.moves[i]
	var legal: Array = legal_cells(f, spec)
	if legal.is_empty():
		return
	var cell: int = legal[rng.randi() % legal.size()]
	f.plan = make_plan("attack", spec, cell, unit_at(target_side(f, spec), cell), {})


## Simple choice of a good action, for the Auto button and the balance test.
func auto_plan(u: Unit) -> void:
	if u.hp * 2 < u.max_hp:
		for it: Dictionary in free_items():
			if int(it["spec"]["heal"]) > 0:
				u.plan = make_plan("item", it["spec"], u.slot, u, it)
				return
	var options: Array = [["attack", u.weapon_spec(), {}]]
	for a: Dictionary in u.abilities:
		if int(a["left"]) == 0:
			options.append(["ability", a["spec"], a])
	for it: Dictionary in free_items():
		if int(it["spec"]["dmg"]) > 0:
			options.append(["item", it["spec"], it])
	var best: float = 0.0
	for o: Array in options:
		var s: Dictionary = o[1]
		for c: int in legal_cells(u, s):
			var score: float = -4.0 if o[0] == "item" else 0.0
			for t: Unit in units_in(target_side(u, s), pattern_cells(c, s["pattern"])):
				if int(s["dmg"]) > 0:
					var d: int = maxi(1, int(s["dmg"]) + trait_damage(u, t, o[0]) - t.armor_value())
					score += minf(d, t.hp) + int(s["bleed"]) * 1.5 + int(s["stun"]) * 6.0 + (5.0 if d >= t.hp else 0.0)
				else:
					score += minf(int(s["shield"]), 8.0) + int(s["haste"]) * 0.5
			if score > best:
				best = score
				u.plan = make_plan(o[0], s, c, unit_at(target_side(u, s), c), o[2])


## Items in the bag that no character has planned to use yet.
func free_items() -> Array:
	var out: Array = bag.filter(func(i: Dictionary) -> bool: return i["kind"] == "use")
	for h: Unit in heroes:
		if h.alive() and not h.acted and not h.plan.is_empty() and h.plan["type"] == "item":
			out.erase(h.plan["ref"])
	return out


# --- Resolving ---

## Characters without a plan guard. Guard works from the start of the round.
func begin_resolve() -> void:
	for u: Unit in living(heroes):
		if u.plan.is_empty():
			u.plan = make_plan("guard", {}, u.slot, u, {})
		if u.plan["type"] == "guard":
			u.guard = true


func before(a: Unit, b: Unit) -> bool:
	if a.speed() != b.speed():
		return a.speed() > b.speed()
	if a.is_foe != b.is_foe:
		return b.is_foe
	return a.slot < b.slot


func turn_order() -> Array:
	var all: Array = living(heroes) + living(foes)
	all = all.filter(func(u: Unit) -> bool: return not u.acted)
	all.sort_custom(before)
	return all


## Asked again after every action, so a speed boost counts in the same round.
func next_actor() -> Unit:
	var all: Array = turn_order()
	return null if all.is_empty() else all[0]


func note(kind: String, u: Unit, text: String) -> Dictionary:
	return {"kind": kind, "unit": u, "text": text}


## Plays one action. The answer is a list of things to show.
func act(u: Unit) -> Array:
	u.acted = true
	if u.stun > 0:
		u.stun = 0
		return [note("info", u, "%s is stunned" % u.name)]
	if u.plan.is_empty():
		return []
	var p: Dictionary = u.plan
	match p["type"]:
		"guard":
			return [note("info", u, "%s guards" % u.name)]
		"move":
			if can_move(u, p["cell"]):
				swap_to(u, p["cell"])
				return [note("info", u, "%s moves" % u.name)]
			return [note("info", u, "%s can't move there" % u.name)]
		"item":
			if not bag.has(p["ref"]):
				return [note("info", u, "%s finds nothing in the bag" % u.name)]
			bag.erase(p["ref"])
		"ability":
			p["ref"]["left"] = int(p["ref"]["cd"]) + 1
	return apply(u, p["spec"], p["cell"], p["target"])


func apply(u: Unit, spec: Dictionary, cell: int, target: Unit) -> Array:
	var out: Array = [note("act", u, "%s: %s" % [u.name, spec["name"]])]
	if spec["summon"] != "":
		for c: int in [2, 4]:
			if unit_at(foes, c) == null:
				var s: Unit = Factory.foe(spec["summon"], threat)
				s.slot = c
				s.acted = true
				foes.append(s)
				out.append(note("info", s, "%s rises" % s.name))
		return out
	var side: Array = target_side(u, spec)
	if side == allies_of(u):
		if target == null or not target.alive():
			return out
		cell = target.slot
	else:
		var legal: Array = legal_cells(u, spec)
		if not legal.has(cell):
			# Attacks aim at a slot: stepping away dodges, a dead target is replaced.
			if target != null and target.alive():
				out.append(note("info", target, "Dodged"))
				return out
			if legal.is_empty():
				return out
			cell = legal[rng.randi() % legal.size()]
	if int(spec["self_dmg"]) > 0:
		u.hp = maxi(1, u.hp - int(spec["self_dmg"]))
		out.append(note("hit", u, "-%d" % spec["self_dmg"]))
	for t: Unit in units_in(side, pattern_cells(cell, spec["pattern"])):
		if int(spec["heal"]) > 0:
			var healed: int = heal_amount(side, int(spec["heal"]))
			t.hp = mini(t.max_hp, t.hp + healed)
			out.append(note("good", t, "+%d health" % healed))
		if int(spec["shield"]) > 0:
			t.shield += int(spec["shield"])
			out.append(note("good", t, "Shield +%d" % spec["shield"]))
		if int(spec["haste"]) > 0:
			t.haste = maxi(t.haste, int(spec["haste"]))
			t.haste_left = 3
			out.append(note("good", t, "Speed +%d" % spec["haste"]))
		if int(spec["dmg"]) > 0:
			out.append_array(hurt(t, int(spec["dmg"]) + trait_damage(u, t, u.plan["type"]), true))
			if t.alive():
				if u.archetype == "gunner" and u.plan["type"] == "attack":
					t.slow = 3
					t.slow_left = 2
				t.bleed += int(spec["bleed"])
				t.stun = maxi(t.stun, int(spec["stun"]))
				t.mark = maxi(t.mark, int(spec["mark"]))
				if spec["pull"]:
					pull(t)
	return out


func pull(t: Unit) -> void:
	if t.slot < 2 or t.size == 2:
		return
	for c: int in [0, 1]:
		if unit_at(allies_of(t), c) == null:
			t.slot = c
			return
	if can_move(t, 0):
		swap_to(t, 0)


func hurt(t: Unit, amount: int, blockable: bool) -> Array:
	var d: int = amount
	if blockable:
		if t.mark > 0:
			d = int(ceil(d * 1.5))
		if t.guard:
			d = int(ceil(d * 0.5))
		d = maxi(1, d - t.armor_value() - (2 if covered(t) else 0))
		var soaked: int = mini(t.shield, d)
		t.shield -= soaked
		d -= soaked
	t.hp = maxi(0, t.hp - d)
	var out: Array = [note("hit", t, "-%d" % d if d > 0 else "Blocked")]
	if not t.alive():
		out.append(note("die", t, "%s dies" % t.name))
	return out


## Bleed deals its number and then drops by one.
func end_round() -> Array:
	var out: Array = []
	for u: Unit in living(heroes) + living(foes):
		if u.bleed > 0:
			out.append_array(hurt(u, u.bleed, false))
			u.bleed -= 1
		u.mark = maxi(0, u.mark - 1)
		if u.haste_left > 0:
			u.haste_left -= 1
			if u.haste_left == 0:
				u.haste = 0
		if u.slow_left > 0:
			u.slow_left -= 1
			if u.slow_left == 0:
				u.slow = 0
		for a: Dictionary in u.abilities:
			a["left"] = maxi(0, int(a["left"]) - 1)
	return out


## 0 goes on, 1 won, 2 lost. The run is only lost when the bench is dead too.
func winner() -> int:
	if living(foes).is_empty():
		return 1
	for h: Unit in heroes:
		if h.alive():
			return 0
	return 2
