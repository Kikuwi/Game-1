extends RefCounted
## All game content and balance numbers. Tune the game here.

const RARITY: Array = ["Common", "Uncommon", "Rare", "Mythic", "Legendary", "Artifact"]
const RARITY_COLOR: Array = [Color(0.78, 0.78, 0.8), Color(0.42, 0.86, 0.45), Color(0.38, 0.66, 1.0), Color(0.76, 0.46, 1.0), Color(1.0, 0.82, 0.28), Color(1.0, 0.27, 0.22)]
## Chance of each rarity above common: a base, and what every threat level adds. Artifacts do not exist yet.
const ODDS: Array = [[1, 0.3, 0.005], [2, 0.11, 0.012], [3, 0.03, 0.008], [4, 0.006, 0.005]]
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

## All a stranger's looks give away.
const CLASS_LINE: Dictionary = {"rogue": "Quick, and strikes before others act.", "juggernaut": "Huge, slow, hard to bring down.", "sharpshooter": "Kills from far away.", "gunner": "Sprays fire and slows enemies.", "brawler": "Fights close, worse when wounded.", "guardian": "Stands in front of others.", "medic": "Keeps people alive."}

## What people say when they join. Somebody new is rare, so they get a moment of their own.
const MEET: Dictionary = {
	"mara": "I have been counting heartbeats through the wall. Yours were the first in a week.",
	"hale": "I asked for a sign. You will have to do.",
	"wren": "I had you in my sights since the door. You walk too loud.",
	"otto": "They gave me these hands to build things. Let me show you what else they do.",
	"ines": "I saw your light from far away. So did everything else.",
	"finch": "I dug a grave for each of you. I would rather not fill them.",
	"agnes": "Oh good. I was starting to talk to the knives.",
	"crane": "The radio said you would come. The radio has not had a battery since spring.",
	"lottie": "Is this the way out? No? Well, I was getting bored anyway.",
	"silas": "The horses ran. I should have run with them. Now I am done running."}

## How somebody new is found, the state they are in, and what they say. %s is their name.
## fights: chance that they fight back when robbed. chased: chance that what hunts them comes for you as well.
const PLIGHTS: Array = [
	{"title": "Under the Stairs", "text": "A hand grabs your ankle from between the steps. Behind it is %s, wedged in the dark, thin as a coat on a hook. They have been eating candle wax.", "plea": "I know how it sounds. But I have listened to those things for nine days, and I know when they sleep. Take me with you.", "tie": "Too weak to stop you. Probably.", "fights": 0.15, "chased": 0.0},
	{"title": "The Wrong Side of the Door", "text": "Someone is hammering on a locked door from the inside. It gives way, and %s falls at your feet. Something heavy is still coming down the hall behind them.", "plea": "Close it! Close it! Please. I can run, I can fight, just do not leave me in here with that.", "tie": "They are out of breath. What follows them is not.", "fights": 0.1, "chased": 0.5},
	{"title": "A Knife and a Candle", "text": "%s sits in a corner with a knife in both hands. Three bodies lie around them. Only two of those were ever human.", "plea": "Stay where you are. No, wait. You blink. They never blink. Oh, thank God, you blink.", "tie": "They have not let go of the knife.", "fights": 0.75, "chased": 0.0},
	{"title": "The Last of Five", "text": "Five bedrolls around a dead fire. %s is sitting on the fifth, sharing out food for people who are not there.", "plea": "They went to look for the way up. One each night. Tomorrow would be my turn. I would rather go with you.", "tie": "They look tired, not helpless.", "fights": 0.4, "chased": 0.15},
	{"title": "Caught in the Wire", "text": "%s hangs in a tangle of barbed wire across the corridor. The more they move, the louder the little bells on it ring.", "plea": "Do not touch the bells. Cut the left one first. Get me out of this and I will owe you a life.", "tie": "They are half tied up already. But the bells are loud.", "fights": 0.1, "chased": 0.4}]
const ROBBED: Dictionary = {
	"yield": "%s does not fight. They only watch you tie the knots, and tell you which pocket the good things are in. You can hear them for two floors. Then you can't.",
	"struggle": "%s would rather die than stay here, so they do. It is quick, and it is ugly. %s loses 3 health.",
	"chased": "You pull the last knot tight, and %s starts to laugh. What was hunting them has found you both. It starts with the one who can't run."}

## Unknown places are short adventures, put together from these parts. Change the setting here.
## Odds are weights. Outcomes: cache, event, fight, elite, person, item, scrap, token, ration, hurt, nothing, scene (goes deeper).
const ROOMS: Array = [
	["The Waiting Room", "Rows of chairs, all facing the door you came in by. The clock is running backwards."],
	["A Flooded Cellar", "Black water up to the ankle. Ripples come from a corner where nothing moves."],
	["The Long Hallway", "Wallpaper hangs down in strips. It was clawed off from the other side."],
	["A Child's Bedroom", "The bed is made. The night light is on. The window is bricked up."],
	["The Dining Hall", "A table laid for twelve. Eleven plates are dusty and one is clean."],
	["A Broken Chapel", "The pews are stacked against the far door, as if to keep it shut."]]
const DEEPER: Array = [
	["Further In", "It gets colder. Your own footsteps arrive a moment late."],
	["Behind the Wall", "A narrow space between two rooms. Somebody has lived in here, and not long ago."],
	["Down the Steps", "You count thirteen steps down. When you look back there are only nine."]]
const PLACES: Array = ["To your right,", "In front of you,", "To your left,"]
# what you see, what you do, odds
const SIGHTS: Array = [
	["a door stands open, and it is dark behind it.", "Go through the open door", {"scene": 5, "fight": 2, "elite": 1, "event": 2}],
	["there is a chest with its lid ajar.", "Walk up to the chest", {"cache": 7, "fight": 2, "hurt": 1}],
	["something glints under a loose floorboard.", "Lift the floorboard", {"token": 3, "scrap": 3, "item": 2, "hurt": 2}],
	["a pantry door hangs on one hinge.", "Look into the pantry", {"ration": 6, "fight": 2, "nothing": 1, "person": 0.5}],
	["a figure sits with its back to you.", "Touch its shoulder", {"fight": 3, "item": 3, "event": 2, "person": 1}],
	["a ladder leads up into a hole in the ceiling.", "Climb the ladder", {"scene": 4, "cache": 4, "hurt": 1}],
	["a desk is covered in letters, all of them unopened.", "Read one of the letters", {"event": 4, "token": 2, "nothing": 2}],
	["a coat hangs from a nail, and its pockets are full.", "Go through the pockets", {"scrap": 4, "item": 3, "token": 1, "fight": 1}]]
# what happens, what you do about it, odds
const MOMENTS: Array = [
	["Then you hear a sound behind you.", "Stand still and wait for it", {"fight": 4, "person": 1, "item": 2, "nothing": 2, "elite": 1}],
	["Somebody is humming, very close by.", "Hum along", {"token": 3, "event": 3, "fight": 3, "person": 1}],
	["The light goes out, and comes back a little dimmer.", "Wait for it to go out again", {"scene": 3, "token": 2, "fight": 3}],
	["The door behind you closes softly, like someone being polite.", "Knock on it", {"person": 1, "event": 3, "fight": 3, "nothing": 2}]]
const SAY: Dictionary = {
	"cache": ["Nobody has been here in a while. Whatever they left is still here."],
	"event": ["This is not what you expected. It seems to have expected you."],
	"fight": ["It was not alone. Neither are you.", "Too late, you see the teeth."],
	"elite": ["The room was quiet because everything else is afraid of this one."],
	"person": ["Someone is there. A real someone, with warm hands."],
	"item": ["Somebody hid this well. Not well enough."],
	"scrap": ["Metal, and plenty of it. Somebody was building something."],
	"token": ["A small coin, warm to the touch. It hums the same note your hearts do."],
	"ration": ["Tins, stacked to the ceiling. The labels are all in the same handwriting."],
	"hurt": ["It bites. You are not sure what it was, or whether it was alive."],
	"nothing": ["Nothing happens. You are almost disappointed."],
	"grab": ["You take what is in reach and do not look back."]}

## One attack, ability or item effect. reach: melee, any, ally, self. pattern: single, triangle, row, all.
const SPEC: Dictionary = {"name": "", "dmg": 0, "reach": "any", "pattern": "single", "bleed": 0, "stun": 0, "mark": 0, "shield": 0, "haste": 0, "heal": 0, "pull": false, "self_dmg": 0, "summon": "", "hits": 1, "slow": 0, "cure": false, "brace": 0, "cover": false, "weapon": false}

# id, name, category, damage, speed, pattern, bleed, rarity
const WEAPONS: Array = [
	["knife", "Combat Knife", "LM", 6, 2, "single", 0, 0],
	["hatchet", "Fire Hatchet", "LM", 8, 0, "single", 0, 0],
	["bonesaw", "Bone Saw", "LM", 7, 1, "single", 2, 1],
	["sabre", "Silver Sabre", "LM", 12, 2, "single", 0, 3],
	["sledge", "Sledgehammer", "HM", 12, -2, "single", 0, 0],
	["fists", "Hydraulic Fists", "HM", 14, -2, "single", 0, 2],
	["railing", "Iron Railing", "HM", 9, -2, "row", 0, 1],
	["chainsaw", "Chainsaw", "HM", 15, -3, "single", 4, 3],
	["pistol", "Pistol", "LR", 6, 1, "single", 0, 0],
	["smg", "SMG", "LR", 4, 1, "row", 0, 1],
	["bow", "Poacher's Bow", "LR", 7, 1, "single", 2, 1],
	["pistols", "Twin Pistols", "LR", 11, 2, "single", 0, 3],
	["rifle", "Hunting Rifle", "HR", 11, -2, "single", 0, 0],
	["shotgun", "Shotgun", "HR", 7, -2, "triangle", 0, 1],
	["assault", "Assault Rifle", "HR", 7, -2, "row", 0, 2],
	["sniper", "Sniper Rifle", "HR", 20, -3, "single", 0, 4],
	["rpg", "RPG", "HR", 12, -4, "triangle", 0, 4],
	["minigun", "Minigun", "HR", 7, -4, "all", 0, 4],
]

# id, name, weight, armor, speed, rarity
const ARMORS: Array = [
	["jacket", "Leather Jacket", "Light", 1, 1, 0],
	["plate", "Scrap Plate", "Heavy", 2, -2, 0],
	["vest", "Kevlar Vest", "Light", 2, 1, 1],
	["diving", "Diving Suit", "Heavy", 4, -3, 2],
	["shroud", "Saint's Shroud", "Light", 2, 3, 3],
	["bombsuit", "Bomb Suit", "Heavy", 6, -4, 4],
]

# id, name, rarity, description, spec
const USES: Array = [
	["heal", "Heal Pack", 0, "Restores 12 health.", {"reach": "ally", "heal": 12}],
	["grenade", "Grenade", 0, "8 damage to a triangle of 3 slots.", {"dmg": 8, "pattern": "triangle"}],
	["adrenaline", "Adrenaline", 0, "+5 speed for 3 rounds. Works at once.", {"reach": "ally", "haste": 5}],
	["molotov", "Molotov", 1, "5 damage and 3 bleed to a whole row.", {"dmg": 5, "bleed": 3, "pattern": "row"}],
	["surgeon", "Surgeon's Kit", 1, "Restores 25 health.", {"reach": "ally", "heal": 25}],
]

# id, name, rarity (unused), cooldown, description, spec. They belong to characters and never drop.
const ABILITIES: Array = [
	["mend", "Field Surgery", 0, 2, "Heals an ally for 10 and stops their bleeding.", {"reach": "ally", "heal": 10, "cure": true}],
	["ward", "Ward", 0, 2, "An ally gets a 12 point shield.", {"reach": "ally", "shield": 12}],
	["cleave", "Cleave", 0, 2, "10 damage to a whole row, melee reach.", {"dmg": 10, "reach": "melee", "pattern": "row"}],
	["penance", "Penance", 0, 3, "Lose 6 health, deal 28 damage in melee.", {"dmg": 28, "self_dmg": 6, "reach": "melee"}],
	["doublenock", "Double Nock", 0, 2, "Attacks twice with the weapon in hand.", {"weapon": true, "hits": 2}],
	["graveshot", "Grave Shot", 0, 3, "18 damage to any slot.", {"dmg": 18}],
	["deathmark", "Death Mark", 0, 2, "Target takes half again as much damage for 2 rounds.", {"dmg": 4, "mark": 2}],
	["volley", "Black Volley", 0, 4, "9 damage to every enemy.", {"dmg": 9, "pattern": "all"}],
	["wreck", "Wreck", 0, 2, "12 damage to a whole row, melee reach.", {"dmg": 12, "reach": "melee", "pattern": "row"}],
	["slam", "Ground Slam", 0, 3, "8 damage in melee. Target loses its next action.", {"dmg": 8, "stun": 1, "reach": "melee"}],
	["brace", "Iron Stance", 0, 3, "Takes half damage for 2 rounds, from the start of this one. Gains 6 shield.", {"reach": "self", "brace": 2, "shield": 6}],
	["bulwark", "Bulwark", 0, 3, "The whole squad gets a 7 point shield.", {"reach": "self", "shield": 7, "pattern": "all"}],
	["drag", "Drag Out", 0, 2, "8 damage and pulls a back line target to the front.", {"dmg": 8, "pull": true}],
	["standguard", "Stand Guard", 0, 1, "Takes every hit meant for an ally this round, at half damage.", {"reach": "ally", "cover": true}],
	["terrify", "Terrify", 0, 3, "3 damage. Target loses its next action.", {"dmg": 3, "stun": 1}],
	["bloodlet", "Bloodletting", 0, 3, "4 damage and 5 bleed to a whole row.", {"dmg": 4, "bleed": 5, "pattern": "row"}],
	["quicken", "Quicken", 0, 3, "The whole squad gets +4 speed for 3 rounds.", {"reach": "self", "haste": 4, "pattern": "all"}],
	["flurry", "Flurry", 0, 2, "Two quick stabs of 7 damage, any slot.", {"dmg": 7, "hits": 2}],
	["requiem", "Requiem", 0, 3, "11 damage to a triangle of 3 slots.", {"dmg": 11, "pattern": "triangle"}],
	["whitenoise", "White Noise", 0, 3, "2 damage and -3 speed to every enemy for 2 rounds.", {"dmg": 2, "slow": 3, "pattern": "all"}],
]

## Passives are learned in trials. Each class has its own pool. They work in battle.gd, run.gd and unit.gd.
const MAX_PASSIVES: int = 3
const PASSIVES: Dictionary = {
	"locks": {"name": "Light Fingers", "desc": "Can try to pick locked chests without a key.", "for": ["rogue"]},
	"evade": {"name": "Slip Away", "desc": "One hit in four misses.", "for": ["rogue"]},
	"opener": {"name": "First Blood", "desc": "+4 damage in the first round.", "for": ["rogue", "sharpshooter"]},
	"thorns": {"name": "Hit Back", "desc": "Melee attackers take 4 damage.", "for": ["juggernaut", "guardian", "brawler"]},
	"thick": {"name": "Thick Skin", "desc": "+1 armor.", "for": ["juggernaut", "guardian", "brawler"]},
	"laststand": {"name": "Last Stand", "desc": "Once per fight, survives a killing blow with 1 health.", "for": ["juggernaut", "guardian"]},
	"drinker": {"name": "Blood Drinker", "desc": "Heals 3 when a weapon attack lands.", "for": ["brawler"]},
	"steady": {"name": "Steady Hand", "desc": "+2 weapon damage.", "for": ["sharpshooter", "gunner"]},
	"pierce": {"name": "Piercing Rounds", "desc": "Weapon attacks ignore 2 armor.", "for": ["sharpshooter", "gunner"]},
	"scavenger": {"name": "Scavenger", "desc": "+4 scrap after every won fight.", "for": ["gunner", "medic"]},
	"bedside": {"name": "Bedside Manner", "desc": "The whole squad heals 3 after every won fight.", "for": ["medic"]},
	"calm": {"name": "Calm Hands", "desc": "One ability in four costs no token.", "for": ["medic"]},
}

# id, name, class, size, speed, health, subclass, abilities, weapon, color, description, passives from the start
const HEROES: Array = [
	["mara", "Mara Voss", "medic", 1, 6, 28, "Field Surgeon", ["mend", "ward"], "pistol", Color(0.4, 0.75, 0.9), "Night-shift nurse. The ward emptied; she did not.", []],
	["hale", "Deacon Hale", "brawler", 1, 5, 36, "Zealot", ["cleave", "penance"], "sledge", Color(0.55, 0.55, 0.85), "Defrocked priest. Still prays, no longer to God.", []],
	["wren", "Wren", "sharpshooter", 1, 7, 22, "Hunter", ["doublenock", "graveshot"], "bow", Color(0.5, 0.85, 0.5), "Poacher's kid. Never misses, never sleeps.", []],
	["otto", "Otto the Butcher", "juggernaut", 2, 3, 54, "Wrecker", ["wreck", "slam"], "fists", Color(0.85, 0.6, 0.45), "The factory gave him metal arms the size of doors. Takes up 2 slots.", []],
	["ines", "Ines Calloway", "sharpshooter", 1, 6, 26, "Spotter", ["deathmark", "volley"], "rifle", Color(0.9, 0.85, 0.5), "Lighthouse keeper. She saw what came ashore.", []],
	["finch", "Tobias Finch", "guardian", 1, 5, 34, "Gravekeeper", ["drag", "standguard"], "hatchet", Color(0.65, 0.5, 0.4), "Gravedigger. Knows which ones are empty.", []],
	["agnes", "Sister Agnes", "rogue", 1, 7, 23, "Assassin", ["terrify", "bloodlet"], "knife", Color(0.9, 0.9, 0.95), "Smiles at the wrong moments. Keeps knives in the hymn book.", []],
	["crane", "Edmund Crane", "gunner", 1, 6, 27, "Tinkerer", ["requiem", "whitenoise"], "assault", Color(0.45, 0.65, 0.65), "Radio man. The line answers by itself now.", []],
	["lottie", "Lottie Pell", "rogue", 1, 8, 19, "Trickster", ["quicken", "flurry"], "smg", Color(0.95, 0.6, 0.8), "Circus runaway. Fast, and out of luck.", ["locks"]],
	["silas", "Silas Groom", "juggernaut", 1, 5, 38, "Smith", ["brace", "bulwark"], "sledge", Color(0.6, 0.7, 0.4), "Stablehand with a salvaged steel arm. The horses warned him first.", []],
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
## The only people who can craft. knows: recipes they bring along. can: everything they could learn to make, and repair.
const CRAFTERS: Dictionary = {
	"crane": {"trade": "Guns and gadgets", "knows": ["grenade", "key", "smg"], "can": ["grenade", "key", "molotov", "pistol", "smg", "bow", "pistols", "rifle", "shotgun", "assault", "sniper", "rpg", "minigun"]},
	"silas": {"trade": "Armor and melee weapons", "knows": ["plate", "hatchet", "railing"], "can": ["jacket", "plate", "vest", "diving", "shroud", "bombsuit", "knife", "hatchet", "bonesaw", "sabre", "sledge", "fists", "railing", "chainsaw"]},
	"mara": {"trade": "Medicine", "knows": ["heal", "adrenaline"], "can": ["heal", "adrenaline", "surgeon"]},
}
## Scrap to make a weapon or armor, and to make an item, by rarity. Repairs cost half.
const COST: Array = [9, 18, 24, 36, 50, 80]
const COST_USE: Array = [7, 12, 18, 24, 30, 40]
const BLUEPRINT_STORY: Array = ["Drawn on the back of a hymn sheet, by someone with very steady hands.", "Pinned to a workbench with a knife. The last step is crossed out twice.", "Folded into a boot. The owner of the boot had no more use for it."]
## The maps of a run, in order. budget: points for monsters on each row before the boss. Add a fourth entry for a longer run.
const MAPS: Array = [
	{"name": "The Drowned Village", "color": Color(0.28, 0.33, 0.37), "budget": [2, 2, 4, 5, 6, 7, 8, 8], "boss": ["gatekeeper", "spitter"]},
	{"name": "The Asylum", "color": Color(0.34, 0.33, 0.28), "budget": [6, 6, 7, 8, 9, 10, 11, 11], "boss": ["choirmaster", "stitcher"]},
	{"name": "The Hollow Cathedral", "color": Color(0.35, 0.27, 0.31), "budget": [9, 9, 10, 11, 12, 13, 14, 14], "boss": ["bishop", "choir"]},
]
## How much harder a map starts than the one before, counted in rows.
const MAP_STEP: int = 5

const SALVAGE: Array = [3, 5, 8, 12, 18, 30]

## Story cards. Effects: scrap, key, heal (all), hurt (one), hurt_all, item, weapon, ability, recruit, fight, maxhp, speed.
const EVENTS: Array = [
	{"title": "The Confession Booth", "text": "The booth is nailed shut. Something inside asks, politely, what you would give to be lighter.", "choices": [
		{"label": "Give blood (one character loses 8 health, one learns a passive)", "scrap": 0, "key": 0, "fx": [["hurt", 8], ["passive", 1]]},
		{"label": "Give metal (8 scrap, everyone heals 10)", "scrap": 8, "key": 0, "fx": [["scrap", -8], ["heal", 10]]},
		{"label": "Say nothing and leave", "scrap": 0, "key": 0, "fx": []}]},
	{"title": "A Warm Kitchen", "text": "Soup on the stove. Five bowls, still steaming. Nobody has lived here for years.", "choices": [
		{"label": "Eat (everyone heals 12)", "scrap": 0, "key": 0, "fx": [["heal", 12]]},
		{"label": "Pack it all up (18 rations)", "scrap": 0, "key": 0, "fx": [["ration", 18]]},
		{"label": "Wait for the owners (fight, better loot)", "scrap": 0, "key": 0, "fx": [["item", 2], ["fight", 1]]}]},
	{"title": "The Well", "text": "Your own voice calls up from the bottom. It knows a name you have not told anyone.", "choices": [
		{"label": "Climb down (everyone loses 4 health, rare find)", "scrap": 0, "key": 0, "fx": [["hurt_all", 4], ["item", 2]]},
		{"label": "Drop a key in (one character gains 10 max health)", "scrap": 0, "key": 1, "fx": [["key", -1], ["maxhp", 10]]},
		{"label": "Cover the well", "scrap": 0, "key": 0, "fx": [["scrap", 4]]}]},
	{"title": "Field Hospital", "text": "Rows of cots under wet canvas. One of the sheets is breathing.", "choices": [
		{"label": "Search the cabinets (everyone heals 8, find a key)", "scrap": 0, "key": 0, "fx": [["heal", 8], ["key", 1]]},
		{"label": "Lift the sheet (one character loses 5 health, and you find out)", "scrap": 0, "key": 0, "fx": [["hurt", 5], ["maybe", 1]]}]},
	{"title": "The Tinker's Cart", "text": "A cart with no horse and no driver. The price tags are in your handwriting.", "choices": [
		{"label": "Buy a weapon (12 scrap)", "scrap": 12, "key": 0, "fx": [["scrap", -12], ["weapon", 1]]},
		{"label": "Buy medicine (8 scrap, everyone heals 14)", "scrap": 8, "key": 0, "fx": [["scrap", -8], ["heal", 14]]},
		{"label": "Rob the cart (gain an item, then fight)", "scrap": 0, "key": 0, "fx": [["item", 1], ["fight", 1]]}]},
	{"title": "Clockwork Saint", "text": "A statue turns its head as you pass. Its hands are open and full of needles.", "choices": [
		{"label": "Take its hand (one character: +2 speed, loses 6 health)", "scrap": 0, "key": 0, "fx": [["speed", 2], ["hurt", 6]]},
		{"label": "Look it in the eye (one character loses 6 health, 2 ability tokens)", "scrap": 0, "key": 0, "fx": [["hurt", 6], ["token", 2]]},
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


## What monsters leave behind: chances of weapon, armor, item. Singers can also leave a trial.
const LOOT: Dictionary = {
	"husk": [0.6, 0.2, 0.2], "crawler": [0.2, 0.15, 0.65], "spitter": [0.15, 0.2, 0.65], "hound": [0.65, 0.15, 0.2],
	"stitcher": [0.1, 0.15, 0.75], "choir": [0.3, 0.3, 0.4], "brute": [0.35, 0.55, 0.1], "warden": [0.2, 0.7, 0.1],
	"lurker": [0.7, 0.15, 0.15], "colossus": [0.25, 0.65, 0.1], "gatekeeper": [0.5, 0.45, 0.05], "choirmaster": [0.5, 0.4, 0.1],
	"collector": [0.55, 0.4, 0.05], "bishop": [0.5, 0.45, 0.05]}
const SINGERS: Array = ["choir", "choirmaster"]
const ANY_LOOT: Array = [0.42, 0.24, 0.34]

## Caches. Every kind has an owner, a story and its own chances. Put real loot pools here later.
const CACHES: Dictionary = {
	"soldier": {"title": "A Soldier's Stash", "text": "An ammunition crate under a tarp, packed with care. The last line in the logbook is only a time, no words.", "loot": [0.55, 0.4, 0.05], "scrap": 0, "key": 0.0},
	"medic": {"title": "A Medic's Bag", "text": "A leather bag by an empty stretcher. The straps of the stretcher were cut from the inside.", "loot": [0.05, 0.15, 0.8], "scrap": 0, "key": 0.0},
	"scavenger": {"title": "A Scavenger's Hoard", "text": "Spoons, wire, wedding rings, all sorted by size. Whoever did this had a lot of time and then ran out of it.", "loot": [0.4, 0.3, 0.3], "scrap": 8, "key": 0.35},
	"shrine": {"title": "A Strange Shrine", "text": "Candles around a pile of other people's belongings. They were lit a few minutes ago.", "loot": [0.4, 0.3, 0.3], "scrap": 0, "key": 0.0},
}
const CACHE_PERSON: Array = ["Someone sits next to it, watching you. They have not touched any of it.", "Someone is asleep against it, one hand on the lid.", "Someone steps out from behind it, hands raised, before you can speak."]
## Things that catch the eye at a cache. What comes of them is random.
const LURES: Array = [
	["Something scratches behind the wall.", "Follow the noise"],
	["A letter lies in the dust, with one of your names on it.", "Open the letter"],
	["A light moves in the next room, and stops when you look.", "Follow the light"],
	["A music box is playing, very slowly.", "Find the music box"]]
const LURE_STORY: Array = ["It is a list of everyone who climbed before you. The last line is blank, and the ink is wet.", "You find a child's drawing of these stairs. There are more steps in it than you have counted.", "There is nothing there. On the way back you count one more footprint than before."]

## Who waits after a fight. They come instead of the chest.
const CAPTIVES: Array = ["Someone is chained to the wall in iron cuffs. They look weak. In the corner stands a chest, half open.", "Someone is locked in a cage too small to stand in. The fire is spreading, and there is a chest across the room.", "Someone hangs from a hook by the coat, still breathing. Below them lies everything the monsters had taken."]

const TRIALS: Array = [
	["The Empty Chair", "A chair faces a dark mirror. Your reflection is already sitting in it, and it looks better at this than you are."],
	["The Long Rope", "A rope goes down into the dark. Someone below is calling out instructions, patiently."],
	["The Unfinished Hymn", "The song stops one note early. It wants somebody to finish it."]]

## Small stories of items. This is all the player sees until they have had one.
const STORY: Dictionary = {
	"knife": "Stuck in a table, through a hand-drawn map.", "hatchet": "From a fire cabinet. The glass was broken from behind.",
	"bonesaw": "It hangs over a clean table in a filthy room.", "sabre": "An officer still holds it. He lets go when you ask.",
	"sledge": "It leans on a wall with a hole in the shape of a person.", "fists": "They twitch on the workbench when you come close.",
	"railing": "Torn out of the stairs by something in a hurry.", "chainsaw": "Still warm. Nobody is in the room.",
	"pistol": "In a drawer, on top of a letter that begins with sorry.", "smg": "Under a pulpit, loaded, wrapped in a choir robe.",
	"bow": "Strung with something that is not string.", "pistols": "Two of them, two skeletons, ten paces apart.",
	"rifle": "Over the fireplace. The animal next to it has no name.", "shotgun": "Behind a door with six holes in it.",
	"assault": "A whole squad's gear in a neat row. Only one rifle is missing its owner.", "sniper": "In a bell tower, aimed at the door you just came through.",
	"rpg": "The crate says do not open indoors. Somebody did.", "minigun": "Bolted to the floor. The bolts give up before you do.",
	"jacket": "It fits. There is a ticket for tomorrow in the pocket.", "plate": "Road signs and wire. The signs all point back.",
	"vest": "Two holes in the back, none in the front.", "diving": "It stands in the corner, upright, full of water.",
	"shroud": "Folded on an altar. It is lighter than it should be.", "bombsuit": "Scorched on the outside, spotless on the inside.",
	"heal": "Bandages, pills, a note that says you are doing fine.", "grenade": "The pin has a name tag on it.",
	"adrenaline": "The label warns about dreams.", "molotov": "Good wine, once.", "surgeon": "Every tool is in its place except one.",
	"trial": "The thing that sang left the last note to you."}


static func spec(over: Dictionary) -> Dictionary:
	var d: Dictionary = SPEC.duplicate()
	d.merge(over, true)
	return d


## Builds a fresh item dictionary. Every item has the same keys.
static func item(kind: String, id: String) -> Dictionary:
	var d: Dictionary = {"kind": kind, "id": id, "name": "Key", "rarity": 0, "cat": "", "dmg": 0, "spd": 0, "pattern": "single", "bleed": 0, "armor": 0, "cd": 0, "left": 0, "desc": "Opens a locked chest.", "spec": {}}
	var rows: Array = {"weapon": WEAPONS, "armor": ARMORS, "use": USES, "ability": ABILITIES, "key": [], "trial": [], "blueprint": []}[kind]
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
				d["desc"] = r[4]
				d["spec"] = spec(r[5])
				d["spec"]["name"] = r[1]
	return d


## loot: chances of weapon, armor, item. Rarity grows with depth.
static func random_item(rng: RandomNumberGenerator, depth: int, min_rarity: int, kind: String, loot: Array = ANY_LOOT) -> Dictionary:
	if kind == "":
		var k: float = rng.randf()
		kind = "weapon" if k < loot[0] else ("armor" if k < loot[0] + loot[1] else "use")
	var want: int = 0
	var roll: float = rng.randf()
	for o: Array in ODDS:
		var chance: float = o[1] + o[2] * depth
		if roll < chance:
			want = o[0]
			break
		roll -= chance
	want = maxi(want, min_rarity)
	var at: int = {"weapon": 7, "armor": 5, "use": 2}[kind]
	var rows: Array = {"weapon": WEAPONS, "armor": ARMORS, "use": USES}[kind]
	while want >= 0:
		var ids: Array = []
		for r: Array in rows:
			if r[at] == want:
				ids.append(r[0])
		if not ids.is_empty():
			return item(kind, ids[rng.randi() % ids.size()])
		want -= 1
	return item("use", "heal")


## Scrap needed to make a thing.
static func cost(it: Dictionary) -> int:
	return (COST if it["kind"] in ["weapon", "armor"] else COST_USE)[it["rarity"]]


static func kind_of(id: String) -> String:
	for g: Array in [["weapon", WEAPONS], ["armor", ARMORS], ["use", USES]]:
		for r: Array in g[1]:
			if r[0] == id:
				return g[0]
	return "key"


## Name of the kind of crafter who can make or repair a thing. Empty when nobody can.
static func maker(id: String) -> String:
	for h: Array in HEROES:
		if CRAFTERS.has(h[0]) and CRAFTERS[h[0]]["can"].has(id):
			return h[6]
	return ""


static func blueprint(it: Dictionary, story: String) -> Dictionary:
	var d: Dictionary = item("blueprint", it["id"])
	d["name"] = "Blueprint: " + it["name"]
	d["rarity"] = it["rarity"]
	d["story"] = story
	d["desc"] = "Shows a %s how to make the %s." % [maker(it["id"]), it["name"]]
	return d


## One or two words that hint at a thing, also before it is discovered: [text, color kind].
static func tags(it: Dictionary) -> Array:
	var out: Array = []
	var area: Array = {"triangle": ["Cone", "area"], "row": ["Hits a row", "area"], "all": ["Hits everyone", "area"]}.get(it["spec"].get("pattern", "single"), ["Single target", "single"])
	match it["kind"]:
		"weapon":
			out.append(["Heavy", "heavy"] if str(it["cat"]).begins_with("H") else ["Light", "light"])
			out.append(["Bleed", "bleed"] if it["bleed"] > 0 else area)
		"armor":
			out.append(["Heavy", "heavy"] if it["cat"] == "Heavy" else ["Light", "light"])
			out.append(["Slow", "heavy"] if it["spd"] < 0 else ["Quick", "light"])
		"use":
			if int(it["spec"]["heal"]) > 0:
				out.append(["Healing", "heal"])
			elif int(it["spec"]["haste"]) > 0:
				out.append(["Speed", "light"])
			else:
				out.append(area)
				if int(it["spec"]["bleed"]) > 0:
					out.append(["Bleed", "bleed"])
		"blueprint":
			out.append(["Recipe", "single"])
		"trial":
			out.append(["Passive", "area"])
	if it.get("broken", false):
		out.append(["Broken", "bleed"])
	return out


## A reward that leads to a trial.
static func trial() -> Dictionary:
	var d: Dictionary = item("trial", "trial")
	d["name"] = "An Unfinished Hymn"
	d["rarity"] = 2
	d["desc"] = "One of the squad can try to learn a passive."
	return d
