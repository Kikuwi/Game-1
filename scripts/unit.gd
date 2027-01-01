extends RefCounted
## One character or monster: its stats, its gear and its state in a fight.

const Db = preload("res://scripts/db.gd")

var id: String = ""
var name: String = ""
var desc: String = ""
## Key of Db.ARCHETYPES. Empty for monsters.
var archetype: String = ""
var size: int = 1
var base_speed: int = 5
var base_armor: int = 0
var max_hp: int = 20
var hp: int = 20
var color: Color = Color.WHITE
var weapon: Dictionary = {}
var armor: Dictionary = {}
var abilities: Array = []
var subclass: String = ""
## Keys of Db.PASSIVES.
var passives: Array = []
## Bosses this character has outlived in this run.
var maps_survived: int = 0

var is_foe: bool = false
var moves: Array = []
var cycle: bool = false

## First occupied slot: 0-1 front, 2-4 back, -1 on the bench. Large units also fill slot + 1.
var slot: int = -1
var plan: Dictionary = {}
var acted: bool = false
var guard: bool = false
var shield: int = 0
var bleed: int = 0
var stun: int = 0
var mark: int = 0
var haste: int = 0
var haste_left: int = 0
var slow: int = 0
var slow_left: int = 0
## Rounds of half damage.
var brace: int = 0
## Who takes the hits for this character this round.
var protector: RefCounted = null
var stood: bool = false


func alive() -> bool:
	return hp > 0


func cells() -> Array:
	if slot < 0:
		return []
	return [slot, slot + 1] if size == 2 else [slot]


func speed() -> int:
	var s: int = base_speed + haste - slow
	if not weapon.is_empty():
		var w: int = weapon["spd"]
		s += maxi(0, w) if archetype == "juggernaut" else w
	if not armor.is_empty():
		s += int(armor["spd"])
	return maxi(1, s)


func armor_value() -> int:
	return base_armor + (1 if passives.has("thick") else 0) + (0 if armor.is_empty() else int(armor["armor"]))


func weapon_spec() -> Dictionary:
	if weapon.is_empty():
		return Db.spec({"name": "Bare Fists", "dmg": 3, "reach": "melee"})
	return weapon["spec"]


func can_wield(w: Dictionary) -> bool:
	return Db.ARCHETYPES[archetype]["cats"].has(w["cat"])


func can_wear(a: Dictionary) -> bool:
	return Db.ARCHETYPES[archetype]["armor"].has(a["cat"])


func reset_fight() -> void:
	plan = {}
	acted = false
	guard = false
	shield = 0
	bleed = 0
	stun = 0
	mark = 0
	haste = 0
	haste_left = 0
	slow = 0
	slow_left = 0
	brace = 0
	protector = null
	stood = false


func status_text() -> String:
	var t: Array = []
	if shield > 0:
		t.append("Shield %d" % shield)
	if bleed > 0:
		t.append("Bleed %d" % bleed)
	if stun > 0:
		t.append("Stunned")
	if mark > 0:
		t.append("Marked")
	if haste > 0:
		t.append("Fast")
	if slow > 0:
		t.append("Slowed")
	if brace > 0:
		t.append("Braced")
	if protector != null:
		t.append("Protected")
	if guard:
		t.append("Guard")
	return " ".join(t)
