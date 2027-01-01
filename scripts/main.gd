extends Node3D
## Moves between the screens of a run.

const Ui = preload("res://scripts/ui.gd")
const Fx = preload("res://scripts/fx.gd")
const Known = preload("res://scripts/known.gd")
const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Run = preload("res://scripts/run.gd")
const Battle = preload("res://scripts/battle.gd")
const MapBoard = preload("res://scripts/map_board.gd")
const BattleView = preload("res://scripts/battle_view.gd")
const Camp = preload("res://scripts/camp.gd")
const Autoplay = preload("res://scripts/autoplay.gd")

var run: Run
var world: Node3D
var screen: Control
var fight_type: String = "fight"
## The squad screen while it is open.
var camp: Camp = null
## Darkens the edges of the window, and reddens them when someone is hurt.
var lens: ColorRect
var wipe: ColorRect
var memory_button: Button
## Loot that waits while the squad follows something else: title, text, gains, rewards.
var pending: Array = []


func _ready() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)
	Ui.full(screen)
	screen.theme = Ui.theme()
	var over: CanvasLayer = CanvasLayer.new()
	over.layer = 5
	add_child(over)
	# The lens lies over the world but under the panels, so that no button is dimmed.
	var between: CanvasLayer = CanvasLayer.new()
	between.layer = 0
	add_child(between)
	lens = Fx.sheet(between, Fx.LENS)
	wipe = Fx.sheet(over, Fx.WIPE)
	wipe.hide()
	show_title()


func set_world(n: Node3D) -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	world = n
	add_child(n)


func show_board(active: bool, below: bool = false) -> void:
	Ui.clear(screen)
	camp = null
	var m: MapBoard = MapBoard.new()
	set_world(m)
	m.active = active
	m.from_below = below
	m.setup(run)
	m.chosen.connect(on_node)


func show_title() -> void:
	run = Run.new()
	run.learns = true
	pending = []
	show_board(false, true)
	Fx.reveal(wipe, 1.5)
	# A dark edge on the left keeps the words readable over the stairs.
	var dark: TextureRect = TextureRect.new()
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([Color(0.01, 0.01, 0.015, 0.97), Color(0.01, 0.01, 0.02, 0.0)])
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.gradient = g
	dark.texture = gt
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dark)
	Ui.full(dark)
	dark.anchor_right = 0.6
	var v: VBoxContainer = Ui.column(14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	screen.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 88
	v.offset_right = 560
	v.add_child(Ui.label("A CLIMB IN THREE MAPS", Ui.BODY, Ui.GOLD))
	var name_line: Label = Ui.title("GAME 1", 112)
	name_line.add_theme_color_override("font_shadow_color", Color(0.75, 0.16, 0.08, 0.9))
	name_line.add_theme_constant_override("shadow_offset_x", 0)
	name_line.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(name_line)
	v.add_child(Ui.label("Place your squad. Plan each round.\nExpect to lose people.", 21, Ui.ASH, 440))
	var facts: VBoxContainer = Ui.column(10)
	v.add_child(facts)
	for t: Array in [["move", "Every step is a fight, a story or loot."], ["fight", "Monsters show their attacks before you act."], ["health", "Wounds stay. The dead stay dead."]]:
		var h: HBoxContainer = Ui.line(12)
		h.add_child(Ui.icon(t[0], 20, Ui.GOLD))
		h.add_child(Ui.label(t[1], 17, Ui.BONE))
		facts.add_child(h)
	var space: Control = Control.new()
	space.custom_minimum_size.y = 14
	v.add_child(space)
	var start: Button = Ui.primary("Begin the climb", show_pick, Ui.HEAD)
	start.custom_minimum_size = Vector2(300, 62)
	start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(start)
	var memory: Button = Ui.button("Discovered %d of %d items" % [Known.found(), Db.WEAPONS.size() + Db.ARMORS.size() + Db.USES.size() - 2], forget_all, Ui.SMALL, Color(0.07, 0.07, 0.09))
	memory.tooltip_text = "Click twice to forget everything and discover it again."
	memory.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	memory.set_meta("sure", false)
	memory.name = "Memory"
	v.add_child(memory)
	memory_button = memory
	Fx.cascade(v, 0.7, 0.16, Vector2(-40, 0))


func forget_all() -> void:
	if memory_button.get_meta("sure"):
		Known.forget()
		memory_button.text = "Everything is unknown again"
		memory_button.set_meta("sure", false)
	else:
		memory_button.text = "Click again to forget it all"
		memory_button.set_meta("sure", true)


func show_pick() -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 1060)
	v.add_child(Ui.title("Who starts the climb?"))
	v.add_child(Ui.label("You begin with one person. Others can join on the way.", Ui.BODY, Ui.ASH))
	var h: HBoxContainer = Ui.line(14)
	v.add_child(h)
	for u: Unit in run.starters():
		var c: VBoxContainer = person(h, u)
		c.add_child(Ui.primary("Choose " + Ui.short_name(u.name), start_with.bind(u)))
	Fx.cascade(h, 0.2, 0.1, Vector2(0, 60))


## The frame of a big card: a colored upper edge, and a glow for things that are rare.
func show_card(parent: Control, color: Color, shine: float = 0.0) -> PanelContainer:
	var p: PanelContainer = Ui.panel(Ui.CARD, 16)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = p.get_theme_stylebox("panel")
	style.border_width_top = 4
	style.border_color = color.darkened(0.15)
	style.shadow_color = Color(color, shine) if shine > 0.0 else Color(0, 0, 0, 0.45)
	style.shadow_size = 18
	parent.add_child(p)
	return p


## All you can tell about a stranger: a face, a name, and what kind of fighter they are.
func stranger(v: VBoxContainer, u: Unit) -> void:
	var p: PanelContainer = show_card(v, u.color)
	var h: HBoxContainer = Ui.line(16)
	p.add_child(h)
	h.add_child(Ui.portrait(u.archetype, u.color, 84))
	var c: VBoxContainer = Ui.column(2)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	c.add_child(Ui.title(u.name, Ui.HEAD))
	c.add_child(Ui.chips([Ui.class_chip(u.archetype)]))
	c.add_child(Ui.label(Db.CLASS_LINE[u.archetype], Ui.BODY, Ui.ASH))
	c.add_child(Ui.label("Eats 1 ration per room. Your food would last %d rooms instead of %d." % [run.rooms_left(run.party.size() + 1), run.rooms_left(run.party.size())], Ui.SMALL, Ui.GOLD))


## A character card. What the caller adds to the column ends up at its bottom edge.
func person(parent: Control, u: Unit, width: float = 300.0) -> VBoxContainer:
	var p: PanelContainer = show_card(parent, u.color)
	var c: VBoxContainer = Ui.column(4)
	p.add_child(c)
	var kind: Dictionary = Db.ARCHETYPES[u.archetype]
	var top: HBoxContainer = Ui.line(12)
	c.add_child(top)
	top.add_child(Ui.portrait(u.archetype, u.color, 72))
	var names: VBoxContainer = Ui.column(0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	names.add_child(Ui.title(u.name, Ui.HEAD))
	names.add_child(Ui.label(u.subclass + (" (2 slots)" if u.size == 2 else ""), 15, Ui.GOLD))
	var kinds: HFlowContainer = Ui.chips([Ui.class_chip(u.archetype)])
	if Db.CRAFTERS.has(u.id):
		kinds.add_child(Ui.chip("Crafter", Ui.GOLD, "scrap", Db.CRAFTERS[u.id]["trade"]))
	kinds.custom_minimum_size.x = width - 90
	names.add_child(kinds)
	# Wide cards need one line where narrow ones need two.
	var rows: int = 1 if width > 400 else 2
	# Every part has a fixed height, so that the cards line up next to each other.
	var about: Label = Ui.label(u.desc, Ui.SMALL, Ui.ASH, width)
	about.add_theme_constant_override("line_spacing", -4)
	about.custom_minimum_size.y = rows * 18
	c.add_child(about)
	var stats: HBoxContainer = Ui.line(18)
	c.add_child(stats)
	stats.add_child(Ui.stat("health", "%d/%d" % [u.hp, u.max_hp], Ui.MOSS, "Health", Ui.LEAD))
	stats.add_child(Ui.stat("speed", str(u.speed()), Ui.GOLD, "Speed. Faster characters act first.", Ui.LEAD))
	stats.add_child(Ui.stat("armor", str(u.armor_value()), Ui.STEEL, "Armor. Taken off every hit.", Ui.LEAD))
	for id: String in u.passives:
		stats.add_child(Ui.stat("survivor", Db.PASSIVES[id]["name"], Ui.MOSS, Db.PASSIVES[id]["desc"], Ui.SMALL))
	var perk: PackedStringArray = str(kind["trait"]).split(": ", true, 1)
	Ui.fact(c, "survivor", perk[0], perk[1].left(1).to_upper() + perk[1].substr(1), Ui.GOLD, width, rows)
	for a: Dictionary in u.abilities:
		Ui.fact(c, "ability", a["name"], a["desc"], Ui.VIOLET, width, rows)
	Ui.fact(c, "damage", u.weapon["name"], u.weapon["desc"], Ui.BLOOD, width, 1)
	Ui.fact(c, "armor", "Can use", kind["gear"] + ".", Ui.STEEL, width, 1)
	c.add_child(Ui.gap())
	return c


func start_with(u: Unit) -> void:
	run.join(u)
	Fx.reveal(wipe)
	show_map()


func show_map() -> void:
	if not pending.is_empty():
		var p: Array = pending
		pending = []
		show_rewards(p[0], p[1], p[2], p[3])
		return
	if run.map_cleared():
		show_event(run.make_landing())
		return
	show_board(true)
	var top: PanelContainer = Ui.bar(10)
	screen.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var h: HBoxContainer = Ui.line(18)
	top.add_child(h)
	h.add_child(Ui.title(Db.MAPS[run.map_no]["name"], Ui.HEAD))
	h.add_child(Ui.label("Map %d of %d" % [run.map_no + 1, Db.MAPS.size()], Ui.BODY, Ui.ASH))
	h.add_child(Ui.label("Step %d of %d" % [run.at.y + 1, Run.ROWS] if run.at.y >= 0 else "At the foot of the stairs", Ui.BODY, Ui.ASH))
	h.add_child(Ui.gap())
	h.add_child(Ui.stat("scrap", str(run.scrap), Ui.GOLD, "Scrap. Pays for crafting and trades.", Ui.LEAD))
	h.add_child(Ui.stat("key", str(run.keys), Ui.GOLD, "Keys. Open locked chests.", Ui.LEAD))
	h.add_child(Ui.stat("token", str(run.tokens), Ui.VIOLET, "Ability tokens. Every ability in a fight costs one.", Ui.LEAD))
	var food: int = run.rooms_left(run.party.size())
	h.add_child(Ui.stat("ration", "%d rations, %d rooms" % [run.rations, food], Ui.BLOOD if food < 2 else Ui.MOSS, "Everyone eats one in every room, the bench too. Without food they lose 3 health.", Ui.LEAD))
	h.add_child(Ui.button("Bag (%d)" % run.bag.size(), open_camp, Ui.BODY))
	var craft: Button = Ui.button("Craft", open_camp.bind(null, "craft"), Ui.BODY)
	craft.disabled = run.crafters().is_empty()
	craft.tooltip_text = "Nobody in the squad can craft" if craft.disabled else goal_text()
	h.add_child(craft)
	draw_side()
	var low: PanelContainer = Ui.panel(Ui.PANEL, 9)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(low)
	if not run.hungry.is_empty():
		low.add_child(Ui.label("No food left. %s lost 3 health." % ", ".join(run.hungry), Ui.BODY, Ui.BLOOD))
		run.hungry = []
	else:
		low.add_child(Ui.label("Choose a bright node to climb. Click a character to manage them.", Ui.BODY, Ui.GOLD))
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)


## The squad at the left edge of the map.
func draw_side() -> void:
	var p: PanelContainer = Ui.bar(8)
	screen.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	p.offset_top = 62
	p.offset_right = 320
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v: VBoxContainer = Ui.column(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	for u: Unit in run.party:
		v.add_child(side_card(u))
	Fx.cascade(v, 0.05, 0.06, Vector2(-50, 0))


func side_card(u: Unit) -> Button:
	var b: Button = Ui.button("", open_camp.bind(u), Ui.BODY, Ui.CARD)
	b.custom_minimum_size.y = 98
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h: HBoxContainer = Ui.line(10)
	h.add_child(Ui.portrait(u.archetype, u.color, 62))
	var v: VBoxContainer = Ui.column(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var top: HBoxContainer = Ui.line(6)
	v.add_child(top)
	top.add_child(Ui.short_line(u.name, 17))
	top.add_child(Ui.label("%d/%d" % [u.hp, u.max_hp], Ui.BODY, Ui.health_color(u.hp, u.max_hp)))
	v.add_child(Ui.meter(u.hp, u.max_hp, 8, Ui.health_color(u.hp, u.max_hp)))
	var place: String = "Bench" if u.slot < 0 else ("Front" if u.slot < 2 else "Back")
	var stats: HBoxContainer = Ui.line(10)
	v.add_child(stats)
	stats.add_child(Ui.class_chip(u.archetype))
	stats.add_child(Ui.short_line(place, Ui.SMALL, Ui.ASH))
	stats.add_child(Ui.stat("speed", str(u.speed()), Ui.GOLD, "", Ui.SMALL))
	stats.add_child(Ui.stat("armor", str(u.armor_value()), Ui.STEEL, "", Ui.SMALL))
	v.add_child(Ui.short_line("Bare fists" if u.weapon.is_empty() else u.weapon["name"], Ui.SMALL, Ui.ASH))
	Ui.fill(b, h, 9)
	return b


func open_camp(u: Unit = null, tab: String = "all") -> void:
	camp = Camp.new()
	screen.add_child(camp)
	Ui.full(camp)
	camp.setup(run, u, tab)
	Fx.enter(camp, 0.0, Vector2(0, 30), 0.25)
	camp.closed.connect(close_camp)


func close_camp() -> void:
	camp.queue_free()
	camp = null
	if world is BattleView:
		world.sim.bag = run.bag
		world.sim.heroes = run.party
		world.pick(world.sim.living(run.party)[0])
	else:
		show_map()


func on_node(key: Vector2i) -> void:
	var type: String = run.enter(key)
	match type:
		"survivor":
			show_survivor(run.find_recruit())
		"event":
			open_event()
		"unknown":
			show_scene(run.make_scene(0))
		"cache":
			show_cache(run.make_cache())
		_:
			start_fight(type)


func open_event() -> void:
	var trial: Dictionary = run.make_trial()
	if run.rng.randf() < Run.TRIAL_CHANCE and not trial["offers"].is_empty():
		show_trial(trial)
	else:
		show_event(run.make_event(false))


# --- Unknown places ---

func show_scene(scene: Dictionary) -> void:
	var v: VBoxContainer = story_card(scene["title"], scene["text"], Ui.BONE)
	for o: Dictionary in scene["options"]:
		choice(v, o["label"], follow.bind(scene, o))
	Fx.cascade(v, 0.15, 0.09)


func follow(scene: Dictionary, option: Dictionary) -> void:
	var r: Dictionary = run.follow(scene, option)
	if r["kind"] == "scene":
		show_scene(run.make_scene(scene["step"] + 1))
		return
	var v: VBoxContainer = story_card(scene["title"], r["text"], Ui.BLOOD if r["kind"] in ["fight", "elite", "hurt"] else Ui.BONE)
	gain_cards(v, r["gains"].map(gain_of), "You found")
	match r["kind"]:
		"fight", "elite":
			v.add_child(Ui.primary("Fight", start_fight.bind(r["kind"])))
		"cache":
			v.add_child(Ui.primary("Look closer", func() -> void: show_cache(run.make_cache())))
		"event":
			v.add_child(Ui.primary("Step closer", open_event))
		"person":
			v.add_child(Ui.primary("Look closer", show_survivor.bind(r["unit"])))
		_:
			v.add_child(Ui.primary("Continue", show_map))


# --- Survivors ---

func show_survivor(u: Unit) -> void:
	var plight: Dictionary = run.make_plight()
	var v: VBoxContainer = story_card(plight["title"], plight["text"] % u.name, Ui.BONE)
	stranger(v, u)
	v.add_child(Ui.label("\"%s\"" % plight["plea"], Ui.LEAD, Ui.GOLD, 680))
	choice(v, "Take them with you (%s joins you)" % u.name, join_squad.bind(u), "The squad is full" if run.party.size() >= Run.MAX_PARTY else "")
	choice(v, "Tie them up and take their supplies (%s)" % plight["tie"], rob.bind(u, plight))
	Fx.cascade(v, 0.15, 0.09)


func rob(u: Unit, plight: Dictionary) -> void:
	var r: Dictionary = run.rob(u, plight)
	var v: VBoxContainer = story_card(plight["title"], r["text"], Ui.BLOOD)
	gain_cards(v, r["gains"].map(gain_of), "Taken from %s" % Ui.short_name(u.name))
	if r["fight"]:
		v.add_child(Ui.primary("Fight", start_fight.bind("fight")))
	else:
		v.add_child(Ui.primary("Walk on", show_map))


# --- Fights ---

func start_fight(type: String) -> void:
	fight_type = type
	Ui.clear(screen)
	camp = null
	var sim: Battle = Battle.new()
	sim.tokens = run.tokens
	sim.setup(run.party, run.make_foes(type), run.bag, run.threat())
	var b: BattleView = BattleView.new()
	set_world(b)
	b.lens = lens
	b.setup(sim, screen)
	Fx.reveal(wipe)
	b.announce({"elite": "Elite", "boss": "Boss"}.get(type, "Fight"))
	b.gear_wanted.connect(open_camp)
	b.finished.connect(func(won: bool) -> void:
		run.tokens = sim.tokens
		on_fight_end(won))


func on_fight_end(won: bool) -> void:
	Fx.reveal(wipe)
	var dead: Array = run.after_fight()
	if not won:
		show_end(false)
	elif fight_type == "boss" and run.last_map():
		show_end(true)
	else:
		var gains: Array = [gain_of(["scrap", run.scrap_reward(fight_type)]), gain_of(["ration", run.ration_reward()])]
		var coins: int = run.token_reward(fight_type)
		if coins > 0:
			gains.push_front(gain_of(["token", coins]))
		if run.heal_drop():
			gains.append(["item", "1x Heal Pack", Db.item("use", "heal")["desc"], Ui.MOSS])
		for who: String in dead:
			gains.append(["boss", who + " is dead", "Their gear is in your bag.", Ui.BLOOD])
		var title: String = "The way up is open" if fight_type == "boss" else "The room goes quiet"
		var person_here: Unit = run.make_captive(fight_type)
		if person_here != null:
			show_captive(title, gains, person_here)
		else:
			show_rewards(title, "You search what is left of them.", gains, run.make_rewards(fight_type))


## How far the scrap goes towards the next thing a crafter could make.
func goal_text() -> String:
	var g: Dictionary = run.goal()
	if g.is_empty():
		return "Used for crafting and trades."
	if run.scrap >= int(g["cost"]):
		return "%d, enough for %s" % [run.scrap, g["name"]]
	return "%d of %d for %s" % [run.scrap, g["cost"], g["name"]]


## A card for [kind, amount or item]: icon, name, one line about it, color.
func gain_of(g: Array) -> Array:
	match g[0]:
		"scrap":
			return ["scrap", "%dx Scrap" % g[1], "Used for crafting and trades.", Ui.GOLD]
		"token":
			return ["token", "%dx Ability Token" % g[1], "Pays for one ability.", Ui.VIOLET]
		"ration":
			return ["ration", "%dx Rations" % g[1], "Lasts %d rooms now." % run.rooms_left(run.party.size()), Ui.MOSS]
		"key":
			return ["key", "%dx Key" % g[1], "Opens a locked box at a cache.", Ui.GOLD]
	var it: Dictionary = g[1]
	return [Ui.KIND_ICON[it["kind"]], it["name"], it["desc"], Db.RARITY_COLOR[it["rarity"]], it["rarity"]]


## What you got for certain, each on its own small card. from: where it came from.
func gain_cards(v: VBoxContainer, gains: Array, from: String) -> void:
	# The dead are not loot, so they stand on a line of their own.
	for g: Array in gains:
		if g[0] == "boss":
			v.add_child(Ui.stat("boss", g[1] + ". " + g[2], Ui.BLOOD, "", Ui.LEAD))
	var loot: Array = gains.filter(func(g: Array) -> bool: return g[0] != "boss")
	if loot.is_empty():
		return
	var h: HFlowContainer = Ui.chips([])
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	v.add_child(h)
	var said: Label = Ui.label(from, Ui.SMALL, Ui.ASH)
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(said)
	for g: Array in loot:
		var p: PanelContainer
		if g[0] == "token":
			# Tokens are precious, so their card glows.
			p = show_card(h, g[3], 0.6)
			p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		else:
			p = Ui.panel(Ui.CARD, 10, Color(g[3], 0.6))
			h.add_child(p)
		var c: HBoxContainer = Ui.line(8)
		c.add_child(Ui.icon(g[0], 24, g[3]))
		var t: VBoxContainer = Ui.column(-2)
		c.add_child(t)
		t.add_child(Ui.label(g[1], 17))
		t.add_child(Ui.label(g[2], Ui.SMALL, Ui.ASH))
		if g[0] == "scrap" and not run.goal().is_empty():
			t.add_child(Ui.label(goal_text(), Ui.SMALL, Ui.GOLD))
			t.add_child(Ui.meter(minf(run.scrap, run.goal()["cost"]), run.goal()["cost"], 6, Ui.GOLD))
		p.add_child(c)
		Ui.ignore_mouse(c)
		Fx.lift(p, 1.05)
		if g.size() > 4:
			Fx.glimmer(p, g[4])
	Fx.cascade(h, 0.15, 0.12, Vector2(0, 30))


func show_captive(title: String, gains: Array, u: Unit) -> void:
	var v: VBoxContainer = story_card(title, Db.CAPTIVES[run.rng.randi() % Db.CAPTIVES.size()], Ui.BONE)
	gain_cards(v, gains, "Looted from the room")
	stranger(v, u)
	choice(v, "Save them (%s joins you)" % u.name, join_squad.bind(u))
	choice(v, "Take what is in the chest (pick 1 of 3)", func() -> void: show_rewards(title, "You do not look back at them.", [], run.make_rewards(fight_type)))


func join_squad(u: Unit) -> void:
	run.join(u)
	welcome(u)


## Somebody new is rare, so they get the whole screen.
func welcome(u: Unit) -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 640)
	v.add_child(Ui.label("You are not alone anymore", Ui.BODY, Ui.GOLD))
	v.add_child(Ui.label("\"%s\"" % Db.MEET.get(u.id, "..."), Ui.LEAD, Ui.BONE, 640))
	person(v, u, 608).add_child(Ui.primary("Continue", show_map))
	Fx.cascade(v, 1.0, 0.25)
	Fx.banner(screen, Ui.title(u.name, 46, u.color.lightened(0.3)), Ui.label("joins the squad", Ui.HEAD, Ui.BONE), 1.0)


## lure: something else that caught the eye, or empty.
func show_rewards(title: String, text: String, gains: Array, rewards: Array, lure: Array = [], from: String = "Looted from the room") -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 1060)
	v.add_child(Ui.title(title))
	gain_cards(v, gains, from)
	v.add_child(Ui.label(text + " You can carry one thing.", Ui.LEAD, Ui.ASH, 1060))
	var h: HBoxContainer = Ui.line(14)
	v.add_child(h)
	for r: Dictionary in rewards:
		thing(h, r).add_child(Ui.primary("Listen to it" if r["kind"] == "trial" else "Take it", take.bind(r)))
	Fx.cascade(h, 0.2, 0.12, Vector2(0, 60))
	var low: HBoxContainer = Ui.line(14)
	v.add_child(low)
	if not lure.is_empty():
		choice(low, "%s (%s The rest will wait.)" % [lure[1], lure[0]], func() -> void:
			pending = [title, text, [], rewards]
			show_lure(lure[1]))
		low.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		low.alignment = BoxContainer.ALIGNMENT_CENTER
	var skip: Button = Ui.button("Leave it all", show_map, Ui.SMALL, Ui.CARD)
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	low.add_child(skip)


func show_lure(title: String) -> void:
	var r: Dictionary = run.follow_lure()
	var v: VBoxContainer = story_card(title, r["text"], Ui.GOLD)
	if r["unit"] != null:
		v.add_child(Ui.primary("Look closer", show_survivor.bind(r["unit"])))
	elif r["fight"]:
		v.add_child(Ui.primary("Fight", start_fight.bind("fight")))
	else:
		v.add_child(Ui.primary("Go back", show_map))


## A found thing: its name, its rarity and its story. What it does is only told once you have had one.
func thing(parent: Control, it: Dictionary) -> VBoxContainer:
	var p: PanelContainer = show_card(parent, Db.RARITY_COLOR[it["rarity"]], [0.0, 0.25, 0.38, 0.52, 0.68, 0.9][it["rarity"]])
	var c: VBoxContainer = Ui.column(9)
	c.custom_minimum_size = Vector2(300, 262)
	p.add_child(c)
	Fx.glimmer(p, it["rarity"])
	var top: HBoxContainer = Ui.line(12)
	c.add_child(top)
	var badge: PanelContainer = Ui.panel(Ui.INK, 12, Db.RARITY_COLOR[it["rarity"]])
	badge.add_child(Ui.icon(Ui.KIND_ICON[it["kind"]], 30, Ui.KIND_COLOR[it["kind"]]))
	top.add_child(badge)
	var names: VBoxContainer = Ui.column(0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	names.add_child(Ui.title(it["name"], 22, Db.RARITY_COLOR[it["rarity"]]))
	names.add_child(Ui.label("%s %s" % [Db.RARITY[it["rarity"]], it["kind"] if it["kind"] != "use" else "item"], Ui.SMALL, Ui.ASH))
	c.add_child(Ui.tag_chips(Db.tags(it)))
	c.add_child(Ui.rule())
	c.add_child(Ui.label(it.get("story", Db.STORY.get(it["id"], "")), 17, Ui.BONE, 300))
	c.add_child(Ui.gap())
	if it.get("broken", false):
		Ui.fact(c, "scrap", "Broken", "A %s can repair it for %d scrap." % [Db.maker(it["id"]), Run.repair_cost(it)], Ui.GOLD, 300, 2)
	elif Known.has(it):
		Ui.fact(c, Ui.KIND_ICON[it["kind"]], "What it does", it["desc"], Ui.KIND_COLOR[it["kind"]], 300, 2)
	else:
		Ui.fact(c, "unknown", "Undiscovered", "Take it to find out what it does.", Ui.DIM, 300, 2)
	if it["kind"] in ["weapon", "armor"]:
		var row: HFlowContainer = Ui.chips([Ui.label("Can use", Ui.SMALL, Ui.ASH)])
		for u: Unit in run.party:
			if run.fits(u, it):
				row.add_child(Ui.chip(Ui.short_name(u.name), Ui.CLASS_COLOR[u.archetype], Ui.CLASS_ICON[u.archetype]))
		if row.get_child_count() == 1:
			row.add_child(Ui.chip("Nobody", Ui.BLOOD))
		c.add_child(row)
	return c


func take(r: Dictionary) -> void:
	if r["kind"] == "trial":
		show_trial(run.make_trial())
		return
	var fresh: bool = not Known.has(r) and not r.get("broken", false)
	run.gain(r)
	# The best finds get their moment every time.
	if not fresh and (int(r["rarity"]) < 3 or r["kind"] == "blueprint" or r.get("broken", false)):
		show_map()
		return
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 440)
	Fx.glimmer(v.get_parent(), r["rarity"])
	v.add_child(Ui.label("Discovered" if fresh else Db.RARITY[r["rarity"]], Ui.BODY, Ui.GOLD))
	v.add_child(Ui.title(r["name"], Ui.TITLE, Db.RARITY_COLOR[r["rarity"]]))
	Ui.fact(v, Ui.KIND_ICON[r["kind"]], "What it does", r["desc"], Ui.KIND_COLOR[r["kind"]], 440)
	if fresh:
		v.add_child(Ui.label("You will know this one in every run from now on.", Ui.SMALL, Ui.ASH))
	v.add_child(Ui.primary("Continue", show_map))


# --- Trials ---

func show_trial(t: Dictionary) -> void:
	var v: VBoxContainer = story_card(t["title"], t["text"], Ui.VIOLET)
	for o: Dictionary in t["offers"]:
		var u: Unit = o["unit"]
		var perk: Dictionary = Db.PASSIVES[o["passive"]]
		var b: Button = Ui.button("", try_trial.bind(t, o))
		b.custom_minimum_size.y = 60
		b.tooltip_text = "If it fails, %s loses 8 health." % u.name
		var h: HBoxContainer = Ui.line(12)
		h.add_child(Ui.portrait(u.archetype, u.color, 44))
		var c: VBoxContainer = Ui.column(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(c)
		c.add_child(Ui.label("%s: %s" % [Ui.short_name(u.name), perk["name"]], 17))
		c.add_child(Ui.short_line(perk["desc"], Ui.SMALL, Ui.VIOLET))
		h.add_child(Ui.label("%d%%" % int(o["chance"] * 100), Ui.HEAD, Ui.GOLD))
		Ui.fill(b, h, 8)
		v.add_child(b)
	v.add_child(Ui.label("Only one can try. Failing costs 8 health.", Ui.SMALL, Ui.ASH))
	v.add_child(Ui.button("Walk past", show_map, Ui.BODY, Ui.CARD))


func try_trial(t: Dictionary, o: Dictionary) -> void:
	var u: Unit = o["unit"]
	var won: bool = run.attempt(o)
	var text: String = "%s comes back different, and better for it." % u.name if won else "%s comes back pale and will not talk about it. They lose 8 health." % u.name
	var v: VBoxContainer = story_card(t["title"], text, Ui.MOSS if won else Ui.BLOOD)
	if won:
		Ui.fact(v, "ability", Db.PASSIVES[o["passive"]]["name"], Db.PASSIVES[o["passive"]]["desc"], Ui.VIOLET, 680)
	v.add_child(Ui.primary("Continue", show_map))


# --- Cards ---

## A choice in a story. What it costs and gives stands under it.
func choice(v: BoxContainer, text: String, action: Callable, missing: String = "") -> void:
	var parts: PackedStringArray = text.split(" (", true, 1)
	var b: Button = Ui.button("", action)
	b.custom_minimum_size.y = 64
	b.disabled = missing != ""
	var c: VBoxContainer = Ui.column(0)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(Ui.label(parts[0], Ui.LEAD, Ui.DIM if b.disabled else Ui.BONE))
	var gives: String = parts[1].trim_suffix(")") if parts.size() > 1 else ""
	if gives != "":
		gives = gives.left(1).to_upper() + gives.substr(1)
	if missing != "":
		gives += ("  |  " if gives != "" else "") + missing
	if gives != "":
		c.add_child(Ui.label(gives, Ui.BODY, Ui.BLOOD if b.disabled else Ui.GOLD))
	Ui.fill(b, c, 8)
	c.offset_left = 16
	v.add_child(b)


func story_card(title: String, text: String, color: Color) -> VBoxContainer:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 680)
	if run.was_unknown:
		v.add_child(Ui.label("The unknown", Ui.SMALL, Ui.GOLD))
	if not run.hungry.is_empty():
		v.add_child(Ui.label("No food left. %s lost 3 health." % ", ".join(run.hungry), Ui.BODY, Ui.BLOOD))
		run.hungry = []
	v.add_child(Ui.title(title, Ui.TITLE, color))
	v.add_child(Ui.label(text, Ui.LEAD, Ui.BONE, 680))
	return v


func show_event(e: Dictionary) -> void:
	var v: VBoxContainer = story_card(e["title"], e["text"], Ui.VIOLET)
	if e["unit"] != null and (e["title"] == Db.SURVIVOR["title"] or e["title"] == Db.LANDING["title"]):
		stranger(v, e["unit"])
	for c: Dictionary in e["choices"]:
		var missing: String = ""
		if not run.can_choose(c):
			missing = "Needs %d scrap" % c["scrap"] if run.scrap < int(c["scrap"]) else ("Needs a key" if run.keys < int(c["key"]) else "The squad is full")
		choice(v, c["label"], choose.bind(e, c), missing)
	Fx.cascade(v, 0.15, 0.09)


func choose(e: Dictionary, c: Dictionary) -> void:
	var r: Dictionary = run.choose(e, c)
	if e["title"] == Db.LANDING["title"]:
		run.next_map()
	var v: VBoxContainer = story_card(e["title"], r["text"], Ui.VIOLET)
	if r["fight"]:
		v.add_child(Ui.primary("Fight", start_fight.bind("fight")))
	elif r["joined"] != null:
		v.add_child(Ui.primary("Continue", welcome.bind(r["joined"])))
	else:
		v.add_child(Ui.primary("Continue", show_map))


func show_cache(c: Dictionary) -> void:
	var text: String = c["text"]
	if c["unit"] != null:
		text += " " + Db.CACHE_PERSON[run.rng.randi() % Db.CACHE_PERSON.size()]
	var v: VBoxContainer = story_card(c["title"], text, Ui.GOLD)
	if c["unit"] != null:
		stranger(v, c["unit"])
		choice(v, "Ask them to come along (%s joins you, the cache stays theirs)" % c["unit"].name, join_squad.bind(c["unit"]))
	choice(v, "Take from the open part (pick 1 of 3)", open_cache.bind(c, false))
	choice(v, "Unlock the heavy box (uses 1 key, better things)", use_key.bind(c), "Needs a key" if run.keys < 1 else "")
	if run.has_passive("locks") and not c.has("jammed"):
		choice(v, "Pick the lock (60% chance, no key needed)", pick_lock.bind(c))


func use_key(c: Dictionary) -> void:
	run.keys -= 1
	open_cache(c, true)


func pick_lock(c: Dictionary) -> void:
	if run.rng.randf() < 0.6:
		open_cache(c, true)
		return
	c["jammed"] = true
	c["text"] = "The pick snaps and the lock jams. Only a key will open it now."
	c["unit"] = null
	show_cache(c)


func open_cache(c: Dictionary, locked: bool) -> void:
	var n: int = run.scrap_reward("elite" if locked else "fight") + int(c["scrap"])
	run.scrap += int(c["scrap"])
	var gains: Array = [gain_of(["scrap", n])]
	if run.rng.randf() < 0.35:
		run.tokens += 1
		gains.push_front(gain_of(["token", 1]))
	if run.rng.randf() < 0.5:
		run.rations += 8
		gains.append(gain_of(["ration", 8]))
	if run.rng.randf() < float(c["key"]):
		run.keys += 1
		gains.append(gain_of(["key", 1]))
	var from: String = {"soldier": "Also in the crate", "medic": "Also in the bag", "scavenger": "Also in the hoard", "shrine": "Left as an offering"}[c["type"]]
	show_rewards(c["title"], "Somebody meant to come back for this.", gains, run.cache_rewards(c, locked), c["lure"], from)


func show_end(won: bool) -> void:
	var text: String = "The Hollow Bishop is dead." if won else "The climb ended in %s, on map %d of %d, step %d of %d." % [Db.MAPS[run.map_no]["name"], run.map_no + 1, Db.MAPS.size(), run.at.y + 1, Run.ROWS]
	var v: VBoxContainer = story_card("The bell stops" if won else "Nobody is left", text, Ui.MOSS if won else Ui.BLOOD)
	v.add_child(Ui.rule())
	if won:
		var names: Array = run.party.map(func(u: Unit) -> String: return u.name)
		Ui.fact(v, "survivor", "Walked out", ", ".join(names), Ui.MOSS, 680)
	Ui.fact(v, "boss", "Left behind", "Nobody" if run.lost.is_empty() else ", ".join(run.lost), Ui.VIOLET, 680)
	v.add_child(Ui.primary("New run", show_title, Ui.HEAD))


# --- Keys ---

## These work in the finished game too.
func play_key(code: Key) -> bool:
	if code == KEY_ESCAPE and camp != null:
		close_camp()
	elif camp == null and world is BattleView and code in [KEY_SPACE, KEY_A, KEY_ESCAPE]:
		if code == KEY_SPACE:
			world.on_go()
		elif code == KEY_A:
			world.on_plan()
		else:
			world.cancel()
	else:
		return false
	return true


## Shortcuts for testing, only when run from the editor.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or play_key(event.keycode) or not OS.has_feature("editor"):
		return
	match event.keycode:
		KEY_F:
			debug_squad(4)
			start_fight("fight")
		KEY_B:
			debug_squad(8)
			start_fight("boss")
		KEY_1:
			debug_squad(0)
			start_fight("fight")
		KEY_2:
			debug_squad(8)
			run.party = [run.party[0]]
			run.party[0].hp = 1
			start_fight("boss")
		KEY_N:
			if not run.party.is_empty() and not run.last_map():
				run.at = Vector2i(2, Run.ROWS - 1)
				show_map()
		KEY_M:
			debug_squad(3)
			show_map()
		KEY_C:
			debug_squad(3)
			show_map()
			open_camp()
		KEY_E:
			debug_squad(1)
			show_survivor(run.find_recruit())
		KEY_R:
			debug_squad(5)
			show_rewards("Test", "Test.", [["scrap", "8x Scrap", "Test.", Ui.GOLD]], run.make_rewards("elite"), Db.LURES[0])
		KEY_T:
			Autoplay.report(300)


func debug_squad(row: int) -> void:
	run = Run.new()
	pending = []
	for k: Vector2i in run.nodes:
		if k.y == row:
			run.at = k
	for i: int in range(4):
		run.join(run.find_recruit())
	for i: int in range(6):
		run.gain(Db.random_item(run.rng, row, 0, ""))
