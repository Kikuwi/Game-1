extends Node3D
## Moves between the screens of a run.

const Ui = preload("res://scripts/ui.gd")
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


func _ready() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)
	Ui.full(screen)
	show_title()


func set_world(n: Node3D) -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	world = n
	add_child(n)


func show_board(active: bool) -> void:
	Ui.clear(screen)
	var m: MapBoard = MapBoard.new()
	set_world(m)
	m.setup(run)
	m.active = active
	m.chosen.connect(on_node)


func show_title() -> void:
	run = Run.new()
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 620)
	v.add_child(Ui.label("GAME 1", 64))
	v.add_child(Ui.label("Graybox prototype. Climb the board, place your squad, plan each round, and expect to lose people.", 24, Color(0.8, 0.82, 0.86), 620))
	v.add_child(Ui.label("Mouse only: click nodes, characters, actions and slots.", 20, Color(1.0, 0.9, 0.5), 620))
	v.add_child(Ui.button("Start run", show_pick, 32, Color(0.75, 0.32, 0.2)))


func show_pick() -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 1080)
	v.add_child(Ui.label("Who starts the climb?", 34))
	var h: HBoxContainer = Ui.line(14)
	v.add_child(h)
	for u: Unit in run.starters():
		var c: VBoxContainer = person(h, u)
		c.add_child(Ui.button("Choose", start_with.bind(u), 24, Color(0.65, 0.3, 0.2)))


func person(parent: Control, u: Unit) -> VBoxContainer:
	var p: PanelContainer = Ui.panel(Color(0.19, 0.2, 0.25), 14)
	parent.add_child(p)
	var c: VBoxContainer = Ui.column(6)
	p.add_child(c)
	var kind: Dictionary = Db.ARCHETYPES[u.archetype]
	c.add_child(Ui.label(u.name, 26, u.color))
	c.add_child(Ui.label(u.desc, 18, Color(0.8, 0.82, 0.86), 310))
	c.add_child(Ui.label("Health %d/%d   Speed %d   Abilities %d" % [u.hp, u.max_hp, u.speed(), u.ability_slots], 18))
	c.add_child(Ui.label("%s%s. %s." % [kind["name"], " (2 slots)" if u.size == 2 else "", kind["gear"]], 18, Color(1.0, 0.9, 0.5), 310))
	c.add_child(Ui.label(kind["trait"], 18, Color(0.6, 1.0, 0.65), 310))
	c.add_child(Ui.label("%s: %s" % [u.weapon["name"], u.weapon["desc"]], 18, Color.WHITE, 310))
	c.add_child(Ui.label("%s: %s" % [u.abilities[0]["name"], u.abilities[0]["desc"]], 18, Color(0.8, 0.7, 1.0), 310))
	return c


func start_with(u: Unit) -> void:
	run.join(u)
	show_map()


func show_map() -> void:
	if run.map_cleared():
		show_event(run.make_landing())
		return
	show_board(true)
	var top: PanelContainer = Ui.panel(Color(0.11, 0.12, 0.16, 0.9), 10)
	screen.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var h: HBoxContainer = Ui.line(16)
	top.add_child(h)
	var l: Label = Ui.label("Map %d/%d  %s    Step %d/%d    Scrap %d    Keys %d" % [run.map_no + 1, Db.MAPS.size(), Db.MAPS[run.map_no]["name"], run.at.y + 1, Run.ROWS, run.scrap, run.keys], 20)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	h.add_child(Ui.button("Bag (%d)" % run.bag.size(), open_camp, 20, Color(0.3, 0.45, 0.55)))
	h.add_child(Ui.button("Craft", open_camp.bind(null, "craft"), 20, Color(0.25, 0.45, 0.35)))
	draw_side()
	var low: PanelContainer = Ui.panel(Color(0.11, 0.12, 0.16, 0.9), 10)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	screen.add_child(low)
	low.add_child(Ui.label("Click a pulsing node to climb, or a character to manage them.", 20, Color(1.0, 0.9, 0.5)))
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)


## The squad at the left edge of the map.
func draw_side() -> void:
	var p: PanelContainer = Ui.panel(Color(0.11, 0.12, 0.16, 0.9), 6)
	screen.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	p.offset_top = 70
	p.offset_right = 340
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v: VBoxContainer = Ui.column(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	for u: Unit in run.party:
		v.add_child(side_card(u))


func side_card(u: Unit) -> Button:
	var b: Button = Ui.button("", open_camp.bind(u), 16, Color(0.2, 0.23, 0.3))
	b.custom_minimum_size.y = 104
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = Ui.column(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	var place: String = "Bench" if u.slot < 0 else ("Front" if u.slot < 2 else "Back")
	side_line(v, "%s   %d/%d" % [u.name, u.hp, u.max_hp], 18, u.color)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = u.max_hp
	bar.value = u.hp
	bar.custom_minimum_size.y = 7
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Ui.box(Color(0.1, 0.1, 0.12), 0))
	bar.add_theme_stylebox_override("fill", Ui.box(Color(0.35, 0.8, 0.4) if u.hp * 2 > u.max_hp else Color(0.9, 0.4, 0.3), 0))
	v.add_child(bar)
	side_line(v, "%s   Speed %d   Armor %d   %s" % [Db.ARCHETYPES[u.archetype]["name"], u.speed(), u.armor_value(), place], 15, Color(1.0, 0.9, 0.5))
	side_line(v, "%s, %s" % ["Bare fists" if u.weapon.is_empty() else u.weapon["name"], "no armor" if u.armor.is_empty() else u.armor["name"]], 15, Color.WHITE)
	var ready: bool = run.bag.any(func(i: Dictionary) -> bool: return i["kind"] == "ability" and run.can_equip(u, i))
	if ready:
		side_line(v, "New ability to bind", 15, Color(0.6, 1.0, 0.65))
	else:
		var known: Array = u.abilities.map(func(a: Dictionary) -> String: return a["name"])
		side_line(v, "%d/%d: %s" % [known.size(), u.ability_slots, ", ".join(known)], 15, Color(0.8, 0.7, 1.0))
	return b


func side_line(v: VBoxContainer, text: String, size: int, color: Color) -> void:
	var l: Label = Ui.label(text, size, color)
	l.clip_text = true
	v.add_child(l)


func open_camp(u: Unit = null, tab: String = "all") -> void:
	var c: Camp = Camp.new()
	screen.add_child(c)
	Ui.full(c)
	c.setup(run, u, tab)
	if world is BattleView:
		c.closed.connect(func() -> void:
			c.queue_free()
			world.sim.bag = run.bag
			world.sim.heroes = run.party
			world.pick(world.sim.living(run.party)[0]))
	else:
		c.closed.connect(show_map)


func on_node(key: Vector2i) -> void:
	var type: String = run.enter(key)
	match type:
		"event", "survivor":
			show_event(run.make_event(type == "survivor"))
		"cache":
			show_cache()
		_:
			start_fight(type)


# --- Fights ---

func start_fight(type: String) -> void:
	fight_type = type
	Ui.clear(screen)
	var sim: Battle = Battle.new()
	sim.setup(run.party, run.make_foes(type), run.bag, run.threat())
	var b: BattleView = BattleView.new()
	set_world(b)
	b.setup(sim, screen)
	b.gear_wanted.connect(open_camp)
	b.finished.connect(on_fight_end)


func on_fight_end(won: bool) -> void:
	var dead: Array = run.after_fight()
	if not won:
		show_end(false)
	elif fight_type == "boss" and run.last_map():
		show_end(true)
	else:
		var n: int = run.scrap_reward(fight_type)
		var text: String = "You find %d scrap." % n
		if run.heal_drop():
			text += " There is a Heal Pack too."
		if not dead.is_empty():
			text = "Lost: %s. Their gear is in your bag. %s" % [", ".join(dead), text]
		show_rewards("The way up is open" if fight_type == "boss" else "The room goes quiet", text, run.make_rewards(fight_type))


func show_rewards(title: String, text: String, rewards: Array) -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 1080)
	v.add_child(Ui.label(title, 34))
	v.add_child(Ui.label(text + " Take one:", 22, Color(1.0, 0.9, 0.5), 1080))
	var h: HBoxContainer = Ui.line(14)
	v.add_child(h)
	for r: Dictionary in rewards:
		var c: VBoxContainer = null
		if r["kind"] == "recruit":
			c = person(h, r["unit"])
		else:
			var p: PanelContainer = Ui.panel(Color(0.19, 0.2, 0.25), 14)
			h.add_child(p)
			c = Ui.column(6)
			p.add_child(c)
			c.add_child(Ui.label(r["name"], 26, Db.RARITY_COLOR[r["rarity"]]))
			c.add_child(Ui.label("%s %s" % [Db.RARITY[r["rarity"]], r["kind"] if r["kind"] != "use" else "item"], 18, Color(0.7, 0.72, 0.78)))
			c.add_child(Ui.label(r["desc"], 20, Color.WHITE, 310))
		c.add_child(Ui.button("Recruit" if r["kind"] == "recruit" else "Take", take.bind(r), 24, Color(0.65, 0.3, 0.2)))
	v.add_child(Ui.button("Take nothing", show_map, 20))


func take(r: Dictionary) -> void:
	run.take(r)
	show_map()


# --- Cards ---

func show_event(e: Dictionary) -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 760)
	v.add_child(Ui.label(e["title"], 38, Color(0.8, 0.7, 1.0)))
	v.add_child(Ui.label(e["text"], 24, Color.WHITE, 760))
	if e["title"] == Db.SURVIVOR["title"] or e["title"] == Db.LANDING["title"]:
		person(v, e["unit"])
	for c: Dictionary in e["choices"]:
		var b: Button = Ui.button(c["label"], choose.bind(e, c), 22)
		b.disabled = not run.can_choose(c)
		v.add_child(b)


func choose(e: Dictionary, c: Dictionary) -> void:
	var r: Dictionary = run.choose(e, c)
	if e["title"] == Db.LANDING["title"]:
		run.next_map()
	Ui.clear(screen)
	var v: VBoxContainer = Ui.card(screen, 760)
	v.add_child(Ui.label(e["title"], 38, Color(0.8, 0.7, 1.0)))
	v.add_child(Ui.label(r["text"], 24, Color.WHITE, 760))
	if r["fight"]:
		v.add_child(Ui.button("Fight", start_fight.bind("fight"), 26, Color(0.65, 0.3, 0.2)))
	else:
		v.add_child(Ui.button("Continue", show_map, 26, Color(0.65, 0.3, 0.2)))


func show_cache() -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 760)
	v.add_child(Ui.label("Abandoned Cache", 38, Color(1.0, 0.9, 0.5)))
	v.add_child(Ui.label("An open crate, and next to it a chest with a heavy lock. There is time for one of them.", 24, Color.WHITE, 760))
	v.add_child(Ui.button("Search the crate (scrap, pick 1 of 3)", open_cache.bind(false), 22))
	var b: Button = Ui.button("Unlock the chest (uses 1 key, better things)", open_cache.bind(true), 22)
	b.disabled = run.keys < 1
	v.add_child(b)


func open_cache(locked: bool) -> void:
	if locked:
		run.keys -= 1
	var type: String = "elite" if locked else "fight"
	show_rewards("Cache", "You find %d scrap." % run.scrap_reward(type), run.make_rewards(type))


func show_end(won: bool) -> void:
	show_board(false)
	var v: VBoxContainer = Ui.card(screen, 700)
	v.add_child(Ui.label("The bell stops" if won else "Nobody is left", 48, Color(0.6, 1.0, 0.7) if won else Color(1.0, 0.45, 0.4)))
	v.add_child(Ui.label("The Hollow Bishop is dead." if won else "The climb ended on map %d of %d, step %d." % [run.map_no + 1, Db.MAPS.size(), run.at.y + 1], 24))
	var names: Array = run.party.map(func(u: Unit) -> String: return u.name)
	if won:
		v.add_child(Ui.label("Walked out: " + ", ".join(names), 22, Color.WHITE, 700))
	v.add_child(Ui.label("Left behind: " + ("nobody" if run.lost.is_empty() else ", ".join(run.lost)), 22, Color(0.8, 0.7, 1.0), 700))
	v.add_child(Ui.button("New run", show_title, 30, Color(0.65, 0.3, 0.2)))


# --- Shortcuts for testing, only when run from the editor ---

func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.has_feature("editor") or not event.pressed or event.echo:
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
			show_event(run.make_event(true))
		KEY_R:
			debug_squad(5)
			show_rewards("Test", "Test.", run.make_rewards("elite"))
		KEY_A:
			if world is BattleView:
				world.on_auto()
		KEY_SPACE:
			if world is BattleView:
				world.on_go()
		KEY_T:
			Autoplay.report(300)


func debug_squad(row: int) -> void:
	run = Run.new()
	for k: Vector2i in run.nodes:
		if k.y == row:
			run.at = k
	for i: int in range(4):
		run.join(run.find_recruit())
	for i: int in range(6):
		run.gain(Db.random_item(run.rng, row, 0, ""))
