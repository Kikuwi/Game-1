extends RefCounted
## Makes characters and monsters from the tables in db.gd.

const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")


static func hero(r: Array) -> Unit:
	var u: Unit = Unit.new()
	u.id = r[0]
	u.name = r[1]
	u.archetype = r[2]
	u.size = r[3]
	u.base_speed = r[4]
	u.max_hp = r[5]
	u.hp = r[5]
	u.subclass = r[6]
	for a: String in r[7]:
		u.abilities.append(Db.item("ability", a))
	u.passives = r[11].duplicate()
	u.weapon = Db.item("weapon", r[8])
	u.color = r[9]
	u.desc = r[10]
	return u


## Monsters grow with the threat level of the run.
static func foe(id: String, threat: int) -> Unit:
	var d: Dictionary = Db.FOES[id]
	var u: Unit = Unit.new()
	u.is_foe = true
	u.id = id
	u.name = d["name"]
	u.size = d["size"]
	u.base_speed = d["spd"]
	u.base_armor = d["armor"]
	u.max_hp = int(round(float(d["hp"]) * (1.0 + 0.04 * threat)))
	u.hp = u.max_hp
	u.color = d["color"]
	u.cycle = d["cycle"]
	for m: Dictionary in d["moves"]:
		var s: Dictionary = Db.spec(m)
		if int(s["dmg"]) > 0:
			s["dmg"] = int(s["dmg"]) + int(threat / 4.0)
		u.moves.append(s)
	return u
