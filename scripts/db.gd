extends RefCounted
## All game content and balance numbers. Tune the game here.

const RARITY: Array = ["Common", "Uncommon", "Rare"]
const RARITY_COLOR: Array = [Color(0.85, 0.85, 0.85), Color(0.45, 0.85, 1.0), Color(1.0, 0.75, 0.3)]
const CAT: Dictionary = {"LM": "Light Melee", "HM": "Heavy Melee", "LR": "Light Ranged", "HR": "Heavy Ranged"}

## What a character is. cats: weapons they can use. armor: weights they can wear. Each has one trait, always on.
## The traits work in battle.gd; the juggernaut's is in Unit.speed().
const ARCHETYPES: Dictionary = {
	"rogue": {"name": "Rogue", "cats": ["LM", "LR"], "armor": ["Light"], "gear": "Light weapons, light armor", "trait": "Ambush: +4 damage to anyone who has not acted yet this round."},
	"juggernaut": {"name": "Juggernaut", "cats": ["HM", "HR"], "armor": ["Heavy"], "gear": "Heavy weapons, heavy armor", "trait": "Metal Arms: heavy weapons do not slow them down."},
	"sharpshooter": {"name": "Sharpshooter", "cats": ["LR", "HR"], "armor": ["Light"], "gear": "Ranged only, light armor", "trait": "Deadeye: +4 damage to the back line."},
	"gunner": {"name": "Gunner", "cats": ["LR", "HR"], "armor": ["Light", "Heavy"], "gear": "Ranged only, any armor", "trait": "Suppress: weapon hits cost the target 3 speed until the end of next round."},
	"brawler": {"name": "Brawler", "cats": ["LM", "HM"], "armor": ["Light", "Heavy"], "gear": "Melee only, any armor", "trait": "Bloodied: +5 damage at half health or less."},
	"guardian": {"name": "Guardian", "cats": ["LM", "HM", "LR"], "armor": ["Light", "Heavy"], "gear": "Any melee, light ranged, any armor", "trait": "Cover: while in front, allies in the back line take 2 less damage."},
	"medic": {"name": "Medic", "cats": ["LM", "LR"], "armor": ["Light"], "gear": "Light weapons, light armor", "trait": "Triage: healing items restore half again as much for the whole squad."},
}

## One attack, ability or item effect. reach: melee, any, ally, self. pattern: single, triangle, row, all.
const SPEC: Dictionary = {"name": "", "dmg": 0, "reach": "any", "pattern": "single", "bleed": 0, "stun": 0, "mark": 0, "shield": 0, "haste": 0, "heal": 0, "pull": false, "self_dmg": 0, "summon": ""}

# id, name, category, damage, speed, pattern, bleed, rarity
const WEAPONS: Array = [
	["knife", "Combat Knife", "LM", 6, 2, "single", 0, 0],
	["hatchet", "Fire Hatchet", "LM", 8, 0, "single", 0, 0],
	["bonesaw", "Bone Saw", "LM", 7, 1, "single", 2, 1],
	["sabre", "Silver Sabre", "LM", 12, 2, "single", 0, 2],
	["sledge", "Sledgehammer", "HM", 12, -2, "single", 0, 0],
	["fists", "Hydraulic Fists", "HM", 14, -2, "single", 0, 1],
	["railing", "Iron Railing", "HM", 9, -2, "row", 0, 1],
	["chainsaw", "Chainsaw", "HM", 15, -3, "single", 4, 2],
	["pistol", "Pistol", "LR", 6, 1, "single", 0, 0],
	["smg", "SMG", "LR", 4, 1, "row", 0, 1],
	["bow", "Poacher's Bow", "LR", 7, 1, "single", 2, 1],
	["pistols", "Twin Pistols", "LR", 11, 2, "single", 0, 2],
	["rifle", "Hunting Rifle", "HR", 11, -2, "single", 0, 0],
	["shotgun", "Shotgun", "HR", 7, -2, "triangle", 0, 1],
	["assault", "Assault Rifle", "HR", 7, -2, "row", 0, 1],
	["sniper", "Sniper Rifle", "HR", 20, -3, "single", 0, 2],
	["rpg", "RPG", "HR", 12, -4, "triangle", 0, 2],
	["minigun", "Minigun", "HR", 7, -4, "all", 0, 2],
]

# id, name, weight, armor, speed, rarity
const ARMORS: Array = [
	["jacket", "Leather Jacket", "Light", 1, 1, 0],
	["plate", "Scrap Plate", "Heavy", 2, -2, 0],
	["vest", "Kevlar Vest", "Light", 2, 1, 1],
	["diving", "Diving Suit", "Heavy", 4, -3, 1],
	["shroud", "Saint's Shroud", "Light", 2, 3, 2],
	["bombsuit", "Bomb Suit", "Heavy", 6, -4, 2],
]

# id, name, rarity, description, spec
const USES: Array = [
	["heal", "Heal Pack", 0, "Restores 12 health.", {"reach": "ally", "heal": 12}],
	["grenade", "Grenade", 0, "8 damage to a triangle of 3 slots.", {"dmg": 8, "pattern": "triangle"}],
	["adrenaline", "Adrenaline", 0, "+5 speed for 3 rounds. Works at once.", {"reach": "ally", "haste": 5}],
	["molotov", "Molotov", 1, "5 damage and 3 bleed to a whole row.", {"dmg": 5, "bleed": 3, "pattern": "row"}],
	["surgeon", "Surgeon's Kit", 1, "Restores 25 health.", {"reach": "ally", "heal": 25}],
]

# id, name, rarity, cooldown, description, spec
const ABILITIES: Array = [
	["cleave", "Cleave", 0, 2, "10 damage to a whole row, melee reach.", {"dmg": 10, "reach": "melee", "pattern": "row"}],
	["graveshot", "Grave Shot", 0, 3, "18 damage to any slot.", {"dmg": 18}],
	["ward", "Ward", 0, 2, "An ally gets a 12 point shield.", {"reach": "ally", "shield": 12}],
	["terrify", "Terrify", 0, 3, "Target loses its next action.", {"dmg": 3, "stun": 1}],
	["drag", "Drag Out", 0, 2, "8 damage and pulls a back line target to the front.", {"dmg": 8, "pull": true}],
	["requiem", "Requiem", 1, 3, "11 damage to a triangle of 3 slots.", {"dmg": 11, "pattern": "triangle"}],
	["bulwark", "Bulwark", 1, 3, "The whole squad gets a 7 point shield.", {"reach": "self", "shield": 7, "pattern": "all"}],
	["bloodlet", "Bloodletting", 1, 3, "4 damage and 5 bleed to a whole row.", {"dmg": 4, "bleed": 5, "pattern": "row"}],
	["quicken", "Quicken", 1, 3, "The whole squad gets +4 speed for 3 rounds.", {"reach": "self", "haste": 4, "pattern": "all"}],
	["deathmark", "Death Mark", 1, 2, "Target takes half again as much damage for 2 rounds.", {"dmg": 4, "mark": 2}],
	["sacrifice", "Blood Price", 2, 3, "Lose 5 health, deal 30 damage to any slot.", {"dmg": 30, "self_dmg": 5}],
	["volley", "Black Volley", 2, 4, "9 damage to every enemy.", {"dmg": 9, "pattern": "all"}],
]

# id, name, archetype, size, speed, health, ability slots, starting ability, weapon, color, description
const HEROES: Array = [
	["mara", "Mara Voss", "medic", 1, 6, 28, 3, "ward", "pistol", Color(0.4, 0.75, 0.9), "Night-shift nurse. The ward emptied; she did not."],
	["hale", "Deacon Hale", "brawler", 1, 5, 36, 2, "cleave", "sledge", Color(0.55, 0.55, 0.85), "Defrocked priest. Still prays, no longer to God."],
	["wren", "Wren", "sharpshooter", 1, 7, 22, 2, "graveshot", "bow", Color(0.5, 0.85, 0.5), "Poacher's kid. Never misses, never sleeps."],
	["otto", "Otto the Butcher", "juggernaut", 2, 3, 54, 2, "cleave", "fists", Color(0.85, 0.6, 0.45), "The factory gave him metal arms the size of doors. Takes up 2 slots."],
	["ines", "Ines Calloway", "sharpshooter", 1, 6, 26, 3, "deathmark", "rifle", Color(0.9, 0.85, 0.5), "Lighthouse keeper. She saw what came ashore."],
	["finch", "Tobias Finch", "guardian", 1, 5, 32, 2, "drag", "hatchet", Color(0.65, 0.5, 0.4), "Gravedigger. Knows which ones are empty."],
	["agnes", "Sister Agnes", "rogue", 1, 7, 23, 3, "terrify", "knife", Color(0.9, 0.9, 0.95), "Smiles at the wrong moments. Keeps knives in the hymn book."],
	["crane", "Edmund Crane", "gunner", 1, 6, 27, 3, "terrify", "assault", Color(0.45, 0.65, 0.65), "Radio man. The line answers by itself now."],
	["lottie", "Lottie Pell", "rogue", 1, 8, 19, 3, "quicken", "smg", Color(0.95, 0.6, 0.8), "Circus runaway. Fast, and out of luck."],
	["silas", "Silas Groom", "juggernaut", 1, 5, 38, 2, "bulwark", "sledge", Color(0.6, 0.7, 0.4), "Stablehand with a salvaged steel arm. The horses warned him first."],
]

# row: the earliest threat level (see Run.threat) it shows up at. cost: its share of the budget. moves are specs.
const FOES: Dictionary = {
	"husk": {"name": "Husk", "hp": 14, "spd": 3, "armor": 0, "size": 1, "line": "front", "cost": 2, "row": 0, "cycle": false, "color": Color(0.6, 0.45, 0.4), "moves": [{"name": "Claw", "dmg": 4, "reach": "melee"}]},
	"crawler": {"name": "Crawler", "hp": 10, "spd": 7, "armor": 0, "size": 1, "line": "front", "cost": 2, "row": 0, "cycle": false, "color": Color(0.7, 0.3, 0.3), "moves": [{"name": "Bite", "dmg": 2, "bleed": 2, "reach": "melee"}]},
	"spitter": {"name": "Spitter", "hp": 10, "spd": 5, "armor": 0, "size": 1, "line": "back", "cost": 2, "row": 0, "cycle": false, "color": Color(0.55, 0.6, 0.25), "moves": [{"name": "Spit", "dmg": 4}]},
	"hound": {"name": "Flayed Hound", "hp": 16, "spd": 9, "armor": 0, "size": 1, "line": "front", "cost": 3, "row": 2, "cycle": false, "color": Color(0.85, 0.35, 0.35), "moves": [{"name": "Maul", "dmg": 6, "reach": "melee"}]},
	"stitcher": {"name": "Stitcher", "hp": 18, "spd": 6, "armor": 0, "size": 1, "line": "back", "cost": 3, "row": 2, "cycle": false, "color": Color(0.6, 0.35, 0.6), "moves": [{"name": "Needle", "dmg": 3, "bleed": 2}]},
	"choir": {"name": "Choir", "hp": 20, "spd": 4, "armor": 0, "size": 1, "line": "back", "cost": 4, "row": 3, "cycle": false, "color": Color(0.5, 0.45, 0.75), "moves": [{"name": "Hymn", "dmg": 4, "pattern": "triangle"}]},
	"brute": {"name": "Grave Brute", "hp": 42, "spd": 2, "armor": 1, "size": 2, "line": "front", "cost": 5, "row": 3, "cycle": false, "color": Color(0.5, 0.35, 0.3), "moves": [{"name": "Sweep", "dmg": 7, "reach": "melee", "pattern": "row"}]},
	"warden": {"name": "Warden", "hp": 30, "spd": 3, "armor": 3, "size": 1, "line": "front", "cost": 4, "row": 4, "cycle": false, "color": Color(0.4, 0.4, 0.45), "moves": [{"name": "Mace", "dmg": 8, "reach": "melee"}]},
	"lurker": {"name": "Lurker", "hp": 18, "spd": 8, "armor": 0, "size": 1, "line": "back", "cost": 4, "row": 6, "cycle": false, "color": Color(0.3, 0.5, 0.5), "moves": [{"name": "Lash", "dmg": 6}]},
	"colossus": {"name": "Bone Colossus", "hp": 52, "spd": 1, "armor": 2, "size": 2, "line": "front", "cost": 7, "row": 10, "cycle": false, "color": Color(0.75, 0.72, 0.62), "moves": [{"name": "Crush", "dmg": 11, "reach": "melee"}, {"name": "Quake", "dmg": 4, "pattern": "all"}]},
	"gatekeeper": {"name": "The Gatekeeper", "hp": 70, "spd": 4, "armor": 0, "size": 2, "line": "front", "cost": 99, "row": 99, "cycle": true, "color": Color(0.75, 0.5, 0.2), "moves": [{"name": "Lantern Swing", "dmg": 5, "reach": "melee", "pattern": "row"}, {"name": "Chain", "dmg": 6, "pull": true}]},
	"choirmaster": {"name": "The Choirmaster", "hp": 95, "spd": 6, "armor": 1, "size": 2, "line": "front", "cost": 99, "row": 99, "cycle": true, "color": Color(0.45, 0.35, 0.8), "moves": [{"name": "Chorus", "dmg": 5, "pattern": "triangle"}, {"name": "Call the Choir", "reach": "self", "summon": "crawler"}, {"name": "Drown", "dmg": 9, "bleed": 2}]},
	"collector": {"name": "The Collector", "hp": 55, "spd": 7, "armor": 1, "size": 1, "line": "front", "cost": 99, "row": 99, "cycle": true, "color": Color(0.9, 0.5, 0.15), "moves": [{"name": "Hook", "dmg": 8, "pull": true}, {"name": "Harvest", "dmg": 7, "pattern": "row"}]},
	"bishop": {"name": "The Hollow Bishop", "hp": 110, "spd": 5, "armor": 1, "size": 2, "line": "front", "cost": 99, "row": 99, "cycle": true, "color": Color(0.8, 0.15, 0.25), "moves": [{"name": "Censer", "dmg": 6, "pattern": "triangle"}, {"name": "Raise the Dead", "reach": "self", "summon": "husk"}, {"name": "Last Rites", "dmg": 12}, {"name": "Bell Toll", "dmg": 4, "pattern": "all"}]},
}

# id of product, kind, scrap cost
const RECIPES: Array = [["heal", "use", 7], ["grenade", "use", 7], ["adrenaline", "use", 5], ["molotov", "use", 11], ["key", "key", 9], ["jacket", "armor", 9], ["diving", "armor", 20], ["bonesaw", "weapon", 16], ["railing", "weapon", 20], ["smg", "weapon", 16], ["assault", "weapon", 20], ["shotgun", "weapon", 20]]
## The maps of a run, in order. budget: points for monsters on each row before the boss. Add a fourth entry for a longer run.
const MAPS: Array = [
	{"name": "The Drowned Village", "color": Color(0.28, 0.33, 0.37), "budget": [2, 2, 4, 5, 6, 7, 8, 8], "boss": ["gatekeeper", "spitter"]},
	{"name": "The Asylum", "color": Color(0.34, 0.33, 0.28), "budget": [6, 6, 7, 8, 9, 10, 11, 11], "boss": ["choirmaster", "stitcher"]},
	{"name": "The Hollow Cathedral", "color": Color(0.35, 0.27, 0.31), "budget": [9, 9, 10, 11, 12, 13, 14, 14], "boss": ["bishop", "choir"]},
]
## How much harder a map starts than the one before, counted in rows.
const MAP_STEP: int = 5

const SALVAGE: Array = [3, 6, 12]

## Story cards. Effects: scrap, key, heal (all), hurt (one), hurt_all, item, weapon, ability, recruit, fight, maxhp, speed.
const EVENTS: Array = [
	{"title": "The Confession Booth", "text": "The booth is nailed shut. Something inside asks, politely, what you would give to be lighter.", "choices": [
		{"label": "Give blood (one character loses 8 health, gain an ability)", "scrap": 0, "key": 0, "fx": [["hurt", 8], ["ability", 1]]},
		{"label": "Give metal (8 scrap, everyone heals 10)", "scrap": 8, "key": 0, "fx": [["scrap", -8], ["heal", 10]]},
		{"label": "Say nothing and leave", "scrap": 0, "key": 0, "fx": []}]},
	{"title": "A Warm Kitchen", "text": "Soup on the stove. Five bowls, still steaming. Nobody has lived here for years.", "choices": [
		{"label": "Eat (everyone heals 12)", "scrap": 0, "key": 0, "fx": [["heal", 12]]},
		{"label": "Strip the kitchen (12 scrap)", "scrap": 0, "key": 0, "fx": [["scrap", 12]]},
		{"label": "Wait for the owners (fight, better loot)", "scrap": 0, "key": 0, "fx": [["item", 2], ["fight", 1]]}]},
	{"title": "The Well", "text": "Your own voice calls up from the bottom. It knows a name you have not told anyone.", "choices": [
		{"label": "Climb down (everyone loses 4 health, rare find)", "scrap": 0, "key": 0, "fx": [["hurt_all", 4], ["item", 2]]},
		{"label": "Drop a key in (one character gains 10 max health)", "scrap": 0, "key": 1, "fx": [["key", -1], ["maxhp", 10]]},
		{"label": "Cover the well", "scrap": 0, "key": 0, "fx": [["scrap", 4]]}]},
	{"title": "Field Hospital", "text": "Rows of cots under wet canvas. One of the sheets is breathing.", "choices": [
		{"label": "Search the cabinets (everyone heals 8, find a key)", "scrap": 0, "key": 0, "fx": [["heal", 8], ["key", 1]]},
		{"label": "Lift the sheet (someone joins you, one character loses 5 health)", "scrap": 0, "key": 0, "fx": [["hurt", 5], ["recruit", 1]]}]},
	{"title": "The Tinker's Cart", "text": "A cart with no horse and no driver. The price tags are in your handwriting.", "choices": [
		{"label": "Buy a weapon (12 scrap)", "scrap": 12, "key": 0, "fx": [["scrap", -12], ["weapon", 1]]},
		{"label": "Buy medicine (8 scrap, everyone heals 14)", "scrap": 8, "key": 0, "fx": [["scrap", -8], ["heal", 14]]},
		{"label": "Rob the cart (gain an item, then fight)", "scrap": 0, "key": 0, "fx": [["item", 1], ["fight", 1]]}]},
	{"title": "Clockwork Saint", "text": "A statue turns its head as you pass. Its hands are open and full of needles.", "choices": [
		{"label": "Take its hand (one character: +2 speed, loses 6 health)", "scrap": 0, "key": 0, "fx": [["speed", 2], ["hurt", 6]]},
		{"label": "Break it for parts (14 scrap)", "scrap": 0, "key": 0, "fx": [["scrap", 14]]}]},
]

const SURVIVOR: Dictionary = {"title": "A Survivor", "text": "Someone is waiting on the stairs, hands where you can see them.", "choices": [
	{"label": "Take them with you", "scrap": 0, "key": 0, "fx": [["recruit", 1]]},
	{"label": "Take their supplies instead (10 scrap and an item)", "scrap": 0, "key": 0, "fx": [["scrap", 10], ["item", 1]]}]}

## The card between two maps.
const LANDING: Dictionary = {"title": "The Landing Between", "text": "The boss is dead and a door stands open. For one night, nothing follows you.", "choices": [
	{"label": "Rest (everyone heals 20)", "scrap": 0, "key": 0, "fx": [["heal", 20]]},
	{"label": "Train (everyone heals 8, one character gains 10 max health)", "scrap": 0, "key": 0, "fx": [["heal", 8], ["maxhp", 10]]},
	{"label": "Answer the knocking (everyone heals 8, this person joins)", "scrap": 0, "key": 0, "fx": [["heal", 8], ["recruit", 1]]}]}


static func spec(over: Dictionary) -> Dictionary:
	var d: Dictionary = SPEC.duplicate()
	d.merge(over, true)
	return d


## Builds a fresh item dictionary. Every item has the same keys.
static func item(kind: String, id: String) -> Dictionary:
	var d: Dictionary = {"kind": kind, "id": id, "name": "Key", "rarity": 0, "cat": "", "dmg": 0, "spd": 0, "pattern": "single", "bleed": 0, "armor": 0, "cd": 0, "left": 0, "desc": "Opens a locked chest.", "spec": {}}
	var rows: Array = {"weapon": WEAPONS, "armor": ARMORS, "use": USES, "ability": ABILITIES, "key": []}[kind]
	for r: Array in rows:
		if r[0] != id:
			continue
		d["name"] = r[1]
		match kind:
			"weapon":
				d["cat"] = r[2]
				d["dmg"] = r[3]
				d["spd"] = r[4]
				d["pattern"] = r[5]
				d["bleed"] = r[6]
				d["rarity"] = r[7]
				var t: String = "%s. %d damage" % [CAT[r[2]], r[3]]
				if r[5] == "triangle":
					t += " to a triangle of 3"
				elif r[5] == "row":
					t += " to a whole row"
				elif r[5] == "all":
					t += " to every enemy"
				if r[6] > 0:
					t += ", %d bleed" % r[6]
				if r[4] != 0:
					t += ", %+d speed" % r[4]
				d["desc"] = t + "."
				d["spec"] = spec({"name": r[1], "dmg": r[3], "pattern": r[5], "bleed": r[6], "reach": "melee" if str(r[2]).ends_with("M") else "any"})
			"armor":
				d["cat"] = r[2]
				d["armor"] = r[3]
				d["spd"] = r[4]
				d["rarity"] = r[5]
				d["desc"] = "%s armor. Blocks %d" % [r[2], r[3]]
				if r[4] != 0:
					d["desc"] += ", %+d speed" % r[4]
				d["desc"] += "."
			"use":
				d["rarity"] = r[2]
				d["desc"] = r[3]
				d["spec"] = spec(r[4])
				d["spec"]["name"] = r[1]
			"ability":
				d["rarity"] = r[2]
				d["cd"] = r[3]
				d["desc"] = "%s Cooldown %d." % [r[4], r[3]]
				d["spec"] = spec(r[5])
				d["spec"]["name"] = r[1]
	return d


static func random_item(rng: RandomNumberGenerator, depth: int, min_rarity: int, kind: String) -> Dictionary:
	if kind == "":
		var k: float = rng.randf()
		kind = "weapon" if k < 0.35 else ("armor" if k < 0.55 else ("use" if k < 0.8 else "ability"))
	var roll: float = rng.randf()
	var want: int = 0
	if roll < 0.05 + 0.02 * depth:
		want = 2
	elif roll < 0.35 + 0.03 * depth:
		want = 1
	want = maxi(want, min_rarity)
	var at: int = {"weapon": 7, "armor": 5, "use": 2, "ability": 2}[kind]
	var rows: Array = {"weapon": WEAPONS, "armor": ARMORS, "use": USES, "ability": ABILITIES}[kind]
	while want >= 0:
		var ids: Array = []
		for r: Array in rows:
			if r[at] == want:
				ids.append(r[0])
		if not ids.is_empty():
			return item(kind, ids[rng.randi() % ids.size()])
		want -= 1
	return item("use", "heal")
