extends RefCounted
## One character or monster: its stats, its gear and its state in a fight.

const Db = preload("res://scripts/db.gd")

var id: String = ""
var name: String = ""
var desc: String = ""
var cls: String = "both"
var size: int = 1
var base_speed: int = 5
var base_armor: int = 0
var max_hp: int = 20
var hp: int = 20
var color: Color = Color.WHITE
var weapon: Dictionary = {}
var armor: Dictionary = {}
var abilities: Array = []
var ability_slots: int = 2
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


func alive() -> bool:
	return hp > 0


func cells() -> Array:
	if slot < 0:
		return []
	return [slot, slot + 1] if size == 2 else [slot]


func speed() -> int:
	var s: int = base_speed + haste
	if not weapon.is_empty():
		s += int(weapon["spd"])
	if not armor.is_empty():
		s += int(armor["spd"])
	return maxi(1, s)


func armor_value() -> int:
	return base_armor + (0 if armor.is_empty() else int(armor["armor"]))


func weapon_spec() -> Dictionary:
	if weapon.is_empty():
		return Db.spec({"name": "Bare Fists", "dmg": 3, "reach": "melee"})
	return weapon["spec"]


func can_wield(w: Dictionary) -> bool:
	if cls == "both":
		return true
	return str(w["cat"]).ends_with("M") == (cls == "melee")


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
	for a: Dictionary in abilities:
		a["left"] = 0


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
	if guard:
		t.append("Guard")
	return " ".join(t)
