extends Node3D
## Shows a fight as boxes on two mirrored formations, takes the plan, plays the result.

signal finished(won: bool)
signal gear_wanted

const Ui = preload("res://scripts/ui.gd")
const Fx = preload("res://scripts/fx.gd")
const Figure = preload("res://scripts/figure.gd")
const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Battle = preload("res://scripts/battle.gd")

const SPOTS: Array = [Vector3(-2.0, 0, -1.35), Vector3(-2.0, 0, 1.35), Vector3(-4.9, 0, -2.7), Vector3(-4.9, 0, 0), Vector3(-4.9, 0, 2.7)]

var sim: Battle
var cam: Camera3D
var phase: String = "setup"
var picked: Unit = null
var aim: Dictionary = {}
var tiles: Array = [[], []]
var bodies: Dictionary = {}
var ui: Control
## Name plates, attack tags and damage numbers. They lie under the panels.
var tags: Control
var order_box: HBoxContainer
var hint: Label
var squad_box: VBoxContainer
var action_box: HFlowContainer
var go: Button
var auto: Button
var fast: Button
var story: Label
var info: PanelContainer
var lines: Array = []
var lens: ColorRect
## Where the camera stands, how hard it shakes, and how close it has moved.
var rest: Transform3D
var shake: float = 0.0
var punch: float = 0.0
var clock: float = 0.0
## Who acts at this moment, while the round plays.
var acting: Unit = null
## The slot under the mouse: [side, cell], or empty.
var over: Array = []

## How fast rounds play. Kept from fight to fight.
static var pace: float = 1.0


func spot(foe: bool, cell: int) -> Vector3:
	var p: Vector3 = SPOTS[cell]
	return Vector3(-p.x, p.y, p.z) if foe else p


func setup(s: Battle, parent: Control) -> void:
	sim = s
	cam = Ui.stage(self, Vector3(0, 10.5, 10.5), Vector3(0, 0, 2.25), 51.0)
	rest = cam.transform
	var ground: MeshInstance3D = Ui.stone(Vector3(70, 0.4, 60), Color(0.15, 0.15, 0.16))
	ground.position = Vector3(0, -0.75, -12)
	add_child(ground)
	var slab: MeshInstance3D = Ui.stone(Vector3(14.4, 0.6, 9.2), Color(0.3, 0.295, 0.3))
	slab.position = Vector3(0, -0.36, 0)
	add_child(slab)
	for side: int in range(2):
		for c: int in range(5):
			var t: MeshInstance3D = Ui.stone(Vector3(2.35, 0.16, 2.35), Color.GRAY)
			t.position = spot(side == 1, c)
			add_child(t)
			tiles[side].append(t)
	for x: float in [-6.75, 6.75]:
		for z: float in [-4.1, 4.1]:
			Ui.candle(self, Vector3(x, -0.06, z), 0.5)
			Ui.candle(self, Vector3(x * 0.95, -0.06, z * 0.93), 0.3)
	# Ruined pillars at the back catch the light.
	for i: int in range(6):
		var tall: float = [5.0, 2.2, 6.0, 6.0, 3.1, 5.0][i]
		var pillar: MeshInstance3D = Ui.stone(Vector3(1.1, tall, 1.1), Color(0.24, 0.245, 0.3))
		pillar.position = Vector3(-11.5 + i * 4.6, tall * 0.5 - 0.6, -7.6)
		add_child(pillar)
	Ui.flame(self, Vector3(0, 3.6, 0.5), 1.3, 9.0, Color(1.0, 0.82, 0.62))
	var air: CanvasLayer = CanvasLayer.new()
	air.layer = -1
	add_child(air)
	var fog: ColorRect = Fx.sheet(air, Fx.FOG)
	(fog.material as ShaderMaterial).set_shader_parameter("strength", 0.13)
	Fx.embers(air, 30)
	build_ui(parent)
	picked = sim.living(sim.heroes)[0]
	refresh()


func build_ui(parent: Control) -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(ui)
	Ui.full(ui)
	tags = Control.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tags)
	Ui.full(tags)
	var top: PanelContainer = Ui.bar(7)
	ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	order_box = Ui.line(6)
	order_box.clip_contents = true
	order_box.custom_minimum_size.y = 36
	top.add_child(order_box)
	info = Ui.panel(Ui.PANEL, 12)
	info.visible = false
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(info)
	var low: PanelContainer = Ui.bar(12)
	ui.add_child(low)
	low.custom_minimum_size.y = 250
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var v: VBoxContainer = Ui.column(8)
	low.add_child(v)
	hint = Ui.short_line("", 17, Ui.GOLD)
	v.add_child(hint)
	var h: HBoxContainer = Ui.line(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size.x = 340
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	squad_box = Ui.column(4)
	squad_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(squad_box)
	var mid: ScrollContainer = ScrollContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(mid)
	action_box = HFlowContainer.new()
	action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_box.add_theme_constant_override("h_separation", 6)
	action_box.add_theme_constant_override("v_separation", 6)
	mid.add_child(action_box)
	var right: VBoxContainer = Ui.column(6)
	right.custom_minimum_size.x = 240
	h.add_child(right)
	go = Ui.primary("Start fight", on_go)
	go.tooltip_text = "Space"
	right.add_child(go)
	var extra: HBoxContainer = Ui.line(6)
	right.add_child(extra)
	auto = Ui.button("Squad and gear", on_auto)
	auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extra.add_child(auto)
	fast = Ui.button("", on_fast)
	fast.tooltip_text = "How fast rounds play"
	extra.add_child(fast)
	show_pace()
	story = Ui.short_line("", Ui.SMALL, Ui.ASH)
	right.add_child(story)


func show_pace() -> void:
	fast.text = "%dx" % int(pace)


func on_fast() -> void:
	pace = 1.0 if pace >= 4.0 else pace * 2.0
	show_pace()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / pace).timeout


func on_go() -> void:
	if phase == "setup":
		new_round()
	elif phase == "plan":
		resolve()


func on_auto() -> void:
	if phase == "setup":
		gear_wanted.emit()
	else:
		on_plan()


## Gives everybody without a plan a sensible one.
func on_plan() -> void:
	if phase != "plan":
		return
	for u: Unit in sim.living(sim.heroes):
		if u.plan.is_empty():
			sim.auto_plan(u)
	aim = {}
	refresh()


func cancel() -> void:
	if phase != "resolve" and not aim.is_empty():
		aim = {}
		refresh()


## The fight opens with the name of the worst thing in it.
func announce(kind: String) -> void:
	var worst: Unit = sim.foes[0]
	for f: Unit in sim.foes:
		if f.max_hp > worst.max_hp:
			worst = f
	var title: Label = Ui.title(worst.name if kind == "Boss" else ("Something stronger" if kind == "Elite" else "They heard you"), 52, Ui.BLOOD if kind != "Fight" else Ui.BONE)
	Fx.banner(tags, title, Ui.label("Place your squad", Ui.LEAD, Ui.GOLD), 1.6 if kind == "Fight" else 2.2)


func new_round() -> void:
	phase = "plan"
	sim.start_round()
	Fx.banner(tags, Ui.title("Round %d" % sim.round_no, 44), null, 0.5, pace)
	aim = {}
	picked = sim.living(sim.heroes)[0]
	refresh()


# --- Drawing ---

func plan_text(u: Unit) -> String:
	if u.plan.is_empty():
		return ""
	var p: Dictionary = u.plan
	if p["type"] == "guard":
		return "Guard"
	if p["type"] == "move":
		return "Move"
	var s: Dictionary = p["spec"]
	var t: String = s["name"]
	if int(s["dmg"]) > 0:
		t += " %d" % s["dmg"] + (" x%d" % s["hits"] if int(s["hits"]) > 1 else "")
	match s["pattern"]:
		"triangle":
			return t + " (3 slots)"
		"row":
			return t + " (row)"
		"all":
			return t + " (all)"
	if p["target"] != null and s["reach"] != "self":
		t += " on " + Ui.short_name(p["target"].name, p["target"].is_foe)
	return t


func body_of(u: Unit) -> Dictionary:
	if bodies.has(u):
		return bodies[u]
	var f: Dictionary = Figure.build(u)
	var root: Node3D = f["root"]
	add_child(root)
	var plate: VBoxContainer = Ui.column(1)
	plate.custom_minimum_size.x = 136
	var status: Label = Ui.label("", Ui.SMALL, Ui.VIOLET)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag: Label = Ui.label("", 15)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l: Label in [status, tag]:
		l.add_theme_constant_override("outline_size", 7)
		l.add_theme_color_override("font_outline_color", Ui.INK)
		plate.add_child(l)
	var bar: Ui.Meter = Ui.meter(u.hp, u.max_hp, 9)
	# The bar keeps its width, however long the text above it is.
	bar.custom_minimum_size.x = 136
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_child(bar)
	tags.add_child(plate)
	var does: PanelContainer = Ui.panel(Color(0.04, 0.042, 0.055, 0.88), 4, Ui.BLOOD.darkened(0.3) if u.is_foe else Ui.STEEL.darkened(0.3))
	var does_text: Label = Ui.label("", Ui.SMALL, Color(1.0, 0.72, 0.6) if u.is_foe else Color(0.75, 0.9, 1.0))
	does.add_child(does_text)
	tags.add_child(does)
	Ui.ignore_mouse(plate)
	Ui.ignore_mouse(does)
	bodies[u] = {"root": root, "box": f["box"], "mat": f["mat"], "rim": f["rim"], "side": f["side"], "phase": randf() * TAU, "plate": plate, "status": status, "tag": tag, "bar": bar, "does": does, "does_text": does_text, "tall": f["tall"]}
	root.position = home(u)
	return bodies[u]


## Keeps plates and tags at their boxes, and follows the mouse.
func _process(delta: float) -> void:
	clock += delta
	shake = move_toward(shake, 0.0, delta * 1.5 * maxf(1.0, pace))
	punch = move_toward(punch, 0.0, delta * 2.2)
	var jolt: Vector3 = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake
	cam.transform = rest.translated_local(jolt + Vector3(sin(clock * 0.3) * 0.05, sin(clock * 0.43) * 0.03, -punch))
	for u: Unit in bodies:
		var b: Dictionary = bodies[u]
		var at: Vector3 = b["root"].position
		if u.alive():
			b["box"].scale.y = 1.0 + 0.018 * sin(clock * 2.1 + b["phase"])
		var head: Vector2 = cam.unproject_position(at + Vector3(0, float(b["tall"]) + 0.1, 0))
		b["plate"].position = head - Vector2(b["plate"].size.x * 0.5, b["plate"].size.y)
		b["does"].position = b["plate"].position + Vector2((b["plate"].size.x - b["does"].size.x) * 0.5, -b["does"].size.y - 1.0)
	var now: Array = []
	if phase != "resolve" and get_viewport().gui_get_hovered_control() == null:
		now = cell_at(get_viewport().get_mouse_position())
	if now != over:
		over = now
		paint_tiles()
		draw_plates()
		draw_info()


func home(u: Unit) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for c: int in u.cells():
		sum += spot(u.is_foe, c)
	return sum / float(u.size)


func refresh() -> void:
	paint_tiles()
	for u: Unit in bodies:
		show_body(u, false)
	for u: Unit in sim.heroes + sim.foes:
		var b: Dictionary = body_of(u)
		var seen: bool = u.alive() and u.slot >= 0
		show_body(u, seen)
		var goal: Vector3 = home(u)
		if seen and b["root"].position.distance_to(goal) > 0.05:
			create_tween().tween_property(b["root"], "position", goal, 0.2)
	draw_plates()
	draw_info()
	draw_order()
	draw_squad()
	draw_actions()


func show_body(u: Unit, on: bool) -> void:
	for part: String in ["root", "plate", "does"]:
		bodies[u][part].visible = on


## The slots that a click under the mouse would hit, or empty.
func aimed_cells() -> Array:
	if aim.is_empty() or over.is_empty() or over[0] != aim["side"] or not aim["cells"].has(over[1]):
		return []
	return [over[1]] if aim["type"] == "move" else Battle.pattern_cells(over[1], aim["spec"]["pattern"])


func paint_tiles() -> void:
	var threat: Array = []
	if phase != "setup":
		for f: Unit in sim.living(sim.foes):
			if not f.acted and not f.plan.is_empty() and sim.target_side(f, f.plan["spec"]) == sim.heroes:
				threat.append_array(Battle.pattern_cells(f.plan["cell"], f.plan["spec"]["pattern"]))
	for side: int in range(2):
		for c: int in range(5):
			var color: Color = Color(0.42, 0.44, 0.52) if c < 2 else Color(0.31, 0.33, 0.4)
			var shine: float = 0.0
			if side == 0 and threat.has(c):
				color = Color(0.72, 0.12, 0.08)
				shine = 0.55
			if over == [side, c] and aim.is_empty():
				color = color.lightened(0.2)
				shine += 0.15
			Ui.tint(tiles[side][c], color, shine)
	var focus: Unit = acting if phase == "resolve" else picked
	for u: Unit in bodies:
		var c: Color = Color(1.0, 0.78, 0.3) * 2.6 if u == focus else bodies[u]["side"] * 1.4
		bodies[u]["rim"].albedo_color = Color(c.r, c.g, c.b)
	if focus != null and focus.alive():
		for c: int in focus.cells():
			# A threatened slot stays red when its character is picked. The gold ring tells who it is.
			if focus.is_foe or not threat.has(c):
				Ui.tint(tiles[1 if focus.is_foe else 0][c], Color(0.5, 0.66, 0.78), 0.3)
	if not aim.is_empty():
		for c: int in aim["cells"]:
			Ui.tint(tiles[aim["side"]][c], Color(0.8, 0.52, 0.12), 0.5)
		for c: int in aimed_cells():
			Ui.tint(tiles[aim["side"]][c], Color(1.0, 0.8, 0.3), 1.3)


## Names, health and tags. Health that is about to be lost shows bright in the bar.
func draw_plates() -> void:
	var total: Dictionary = {}
	if phase == "plan":
		# The attack being aimed counts as planned while the mouse is on a target.
		var old: Dictionary = {} if picked == null else picked.plan
		var trying: bool = picked != null and not aim.is_empty() and aim["type"] != "move" and not aimed_cells().is_empty()
		if trying:
			picked.plan = sim.make_plan(aim["type"], aim["spec"], over[1], Battle.unit_at(sim.target_side(picked, aim["spec"]), over[1]), aim["ref"])
		total = sim.planned()
		if trying:
			picked.plan = old
	for u: Unit in bodies:
		if not u.alive() or u.slot < 0:
			continue
		var b: Dictionary = bodies[u]
		var loss: int = 0
		if u.is_foe:
			loss = total.get(u, 0)
		elif not u.is_foe and phase == "plan":
			loss = sim.incoming(u)
		var dies: bool = loss >= u.hp
		var state: String = u.status_text()
		if dies:
			state = ("WILL DIE" if u.is_foe else "IN DANGER") + ("" if state == "" else "\n" + state)
		b["status"].text = state
		b["status"].add_theme_color_override("font_color", Ui.BLOOD if dies else Ui.VIOLET)
		b["status"].visible = state != ""
		b["tag"].text = "%s  %d%s" % [Ui.short_name(u.name, u.is_foe), u.hp, "  -%d" % loss if loss > 0 else ""]
		b["tag"].add_theme_color_override("font_color", Ui.BLOOD if loss >= u.hp else (Ui.GOLD if loss > 0 or u == picked else Ui.BONE))
		if b["bar"].value != u.hp:
			create_tween().tween_property(b["bar"], "value", float(u.hp), 0.3 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		b["bar"].top = u.max_hp
		b["bar"].loss = loss
		b["bar"].color = Color(0.85, 0.3, 0.27) if u.is_foe else Ui.MOSS
		b["bar"].queue_redraw()
		b["plate"].reset_size()
		# Your own plans stand in the squad list. Over the board only the monsters tell theirs.
		b["does_text"].text = plan_text(u) if u.is_foe and not u.acted and phase != "setup" else ""
		if phase == "setup" and not u.is_foe:
			b["does_text"].text = Db.ARCHETYPES[u.archetype]["name"]
			b["does_text"].add_theme_color_override("font_color", Ui.CLASS_COLOR[u.archetype])
		b["does"].visible = b["does_text"].text != ""
		b["does"].reset_size()


## Everything about the character or monster under the mouse.
func draw_info() -> void:
	Ui.clear(info)
	var u: Unit = null
	if not over.is_empty():
		u = Battle.unit_at(sim.foes if over[0] == 1 else sim.heroes, over[1])
	info.visible = u != null and aim.is_empty() and phase != "resolve"
	if not info.visible:
		return
	var v: VBoxContainer = Ui.column(5)
	info.add_child(v)
	v.add_child(Ui.title(u.name, Ui.LEAD))
	if not u.is_foe:
		v.add_child(Ui.label(Db.ARCHETYPES[u.archetype]["name"], Ui.SMALL, Ui.GOLD))
	var h: HBoxContainer = Ui.line(12)
	v.add_child(h)
	h.add_child(Ui.stat("health", "%d/%d" % [u.hp, u.max_hp], Ui.MOSS, ""))
	h.add_child(Ui.stat("speed", str(u.speed()), Ui.GOLD, ""))
	h.add_child(Ui.stat("armor", str(u.armor_value()), Ui.STEEL, ""))
	v.add_child(Ui.rule())
	if u.is_foe:
		for m: Dictionary in u.moves:
			Ui.fact(v, "damage", m["name"], spec_text(m), Ui.BLOOD, 190)
	else:
		v.add_child(Ui.label(Db.ARCHETYPES[u.archetype]["trait"], Ui.SMALL, Ui.ASH, 190))
	Ui.ignore_mouse(info)
	info.reset_size()
	# Each side is described at its own edge of the window.
	info.position = Vector2(ui.size.x - 226 if u.is_foe else 12.0, 58)


## What an attack does, in a few words.
func spec_text(s: Dictionary) -> String:
	if s["summon"] != "":
		return "Calls more monsters"
	var out: Array = []
	if int(s["dmg"]) > 0:
		out.append("%d damage%s" % [s["dmg"], " x%d" % s["hits"] if int(s["hits"]) > 1 else ""])
	for k: Array in [["heal", "%d health"], ["shield", "%d shield"], ["haste", "+%d speed"], ["bleed", "%d bleed"]]:
		if int(s[k[0]]) > 0:
			out.append(k[1] % s[k[0]])
	if int(s["stun"]) > 0:
		out.append("stun")
	if int(s["mark"]) > 0:
		out.append("mark")
	if s["pull"]:
		out.append("pull")
	if int(s["slow"]) > 0:
		out.append("slow")
	if int(s["brace"]) > 0:
		out.append("half damage")
	if s["cover"]:
		out.append("takes their hits")
	var where: String = {"single": "", "triangle": "3 slots", "row": "a row", "all": "everyone"}[s["pattern"]]
	if where != "":
		out.append(where)
	return ", ".join(out)


func draw_order() -> void:
	Ui.clear(order_box)
	var head: Label = Ui.title("Place your squad" if phase == "setup" else "Round %d" % sim.round_no, Ui.LEAD, Ui.GOLD)
	order_box.add_child(head)
	order_box.add_child(Ui.label("  Acts first:", Ui.SMALL, Ui.ASH))
	var order: Array = sim.turn_order()
	order.erase(acting)
	if acting != null and acting.alive():
		order.push_front(acting)
	for u: Unit in order:
		var side: Color = Color(0.3, 0.13, 0.12) if u.is_foe else Color(0.12, 0.21, 0.27)
		var p: PanelContainer = Ui.panel(side, 4, Ui.GOLD if u == acting or u == picked and phase == "plan" else side.lightened(0.2))
		var h: HBoxContainer = Ui.line(5)
		p.add_child(h)
		h.add_child(Ui.portrait("foe" if u.is_foe else u.archetype, u.color, 24))
		h.add_child(Ui.label(str(u.speed()), 15, Ui.GOLD))
		h.add_child(Ui.label(Ui.short_name(u.name, u.is_foe), 15))
		p.tooltip_text = "%s, speed %d" % [u.name, u.speed()]
		order_box.add_child(p)


func draw_squad() -> void:
	Ui.clear(squad_box)
	var purse: HBoxContainer = Ui.stat("token", "%d ability token%s" % [sim.tokens, "" if sim.tokens == 1 else "s"], Ui.VIOLET, "Every ability costs one. The whole squad shares them.", Ui.BODY)
	squad_box.add_child(purse)
	for u: Unit in sim.heroes:
		if not u.alive():
			continue
		var b: Button = Ui.button("", pick.bind(u), Ui.BODY, Ui.RAISED if u == picked else Ui.CARD)
		if u == picked:
			Ui.paint(b, Ui.RAISED, Ui.GOLD)
		b.custom_minimum_size.y = 34
		b.disabled = phase == "resolve"
		var h: HBoxContainer = Ui.line(8)
		h.add_child(Ui.portrait(u.archetype, u.color, 26))
		var n: Label = Ui.short_line(Ui.short_name(u.name), 15)
		n.size_flags_horizontal = Control.SIZE_FILL
		n.custom_minimum_size.x = 62
		h.add_child(n)
		var m: Ui.Meter = Ui.meter(u.hp, u.max_hp, 8, Ui.health_color(u.hp, u.max_hp), sim.incoming(u) if phase == "plan" and u.slot >= 0 else 0)
		m.custom_minimum_size.x = 54
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(m)
		h.add_child(Ui.label("%d" % u.hp, Ui.SMALL, Ui.ASH))
		if phase == "setup":
			h.add_child(Ui.class_chip(u.archetype))
		var what: String = plan_text(u)
		if u.slot < 0:
			what = "Bench" if phase == "setup" else "On the bench"
		elif what == "" and phase == "plan":
			what = "No plan yet"
		h.add_child(Ui.short_line(what, Ui.SMALL, Ui.STEEL if not u.plan.is_empty() else Ui.DIM))
		Ui.fill(b, h, 5)
		squad_box.add_child(b)


## A card for one thing this character can do.
func action(kind: String, name_text: String, sub: String, color: Color, tip: String, does: Callable, chosen: bool = false) -> Button:
	var b: Button = Ui.button("", does, Ui.BODY, Ui.CARD)
	Ui.paint(b, Ui.RAISED if chosen else Ui.CARD, Ui.GOLD if chosen else color.darkened(0.45))
	b.custom_minimum_size = Vector2(198, 54)
	b.tooltip_text = tip
	var h: HBoxContainer = Ui.line(9)
	h.add_child(Ui.icon(kind, 20, color))
	var v: VBoxContainer = Ui.column(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Ui.short_line(name_text, Ui.BODY))
	v.add_child(Ui.short_line(sub, Ui.SMALL, Ui.ASH))
	Ui.fill(b, h, 6)
	h.offset_left = 11
	action_box.add_child(b)
	return b


## True when this is what the picked character aims or has planned.
func is_chosen(type: String, ref: Dictionary) -> bool:
	var p: Dictionary = aim if not aim.is_empty() else picked.plan
	return not p.is_empty() and p["type"] == type and (ref.is_empty() or p["ref"].get("id", "") == ref["id"])


func draw_actions() -> void:
	Ui.clear(action_box)
	go.disabled = phase == "resolve"
	auto.disabled = phase == "resolve"
	go.text = {"setup": "Start fight", "plan": "Play round %d" % sim.round_no, "resolve": "Playing..."}[phase]
	auto.text = "Squad and gear" if phase == "setup" else "Plan the rest"
	auto.tooltip_text = "" if phase == "setup" else "A: pick a sensible action for everyone without a plan"
	story.text = "\n".join(lines.slice(-4))
	if phase == "resolve":
		hint.text = "Everyone acts in order of speed."
		story.text = ""
		var log_box: VBoxContainer = Ui.column(5)
		action_box.add_child(log_box)
		var last: Array = lines.slice(-5)
		for i: int in range(last.size()):
			log_box.add_child(Ui.label(last[i], 19 if i == last.size() - 1 else Ui.BODY, Ui.BONE if i == last.size() - 1 else Ui.ASH.darkened(0.12 * (last.size() - 1 - i))))
		return
	if phase == "setup":
		hint.text = "Click a character, then a slot. The right column is your front line, closest to the monsters."
		if picked != null:
			var v: VBoxContainer = Ui.column(6)
			action_box.add_child(v)
			v.add_child(Ui.title(picked.name, Ui.HEAD))
			var h: HBoxContainer = Ui.line(16)
			v.add_child(h)
			h.add_child(Ui.class_chip(picked.archetype))
			h.add_child(Ui.stat("health", "%d/%d" % [picked.hp, picked.max_hp], Ui.MOSS, "Health"))
			h.add_child(Ui.stat("speed", str(picked.speed()), Ui.GOLD, "Speed"))
			h.add_child(Ui.stat("armor", str(picked.armor_value()), Ui.STEEL, "Armor"))
			v.add_child(Ui.label(Db.ARCHETYPES[picked.archetype]["trait"], Ui.BODY, Ui.BONE, 560))
			var w: Dictionary = picked.weapon_spec()
			v.add_child(Ui.label("%s: %s. Reaches %s." % [w["name"], spec_text(w), "the front line first" if w["reach"] == "melee" else "any slot"], Ui.BODY, Ui.ASH, 560))
		return
	if picked == null or picked.is_foe or picked.slot < 0:
		hint.text = "This character is on the bench. Pick someone on the board."
		return
	if not aim.is_empty():
		hint.text = "%s: click a gold slot. Right click or Esc cancels." % aim["label"]
	else:
		hint.text = "%s: choose an action. Red slots will be attacked. Without a plan they guard." % Ui.short_name(picked.name)
	var w: Dictionary = picked.weapon_spec()
	action("damage", w["name"], spec_text(w), Ui.BLOOD, "Bare hands." if picked.weapon.is_empty() else picked.weapon["desc"], start_aim.bind("attack", w, {}), is_chosen("attack", {}))
	for a: Dictionary in picked.abilities:
		var short: bool = sim.free_tokens(picked) < 1
		var spec: Dictionary = Battle.spec_of(picked, a)
		var b: Button = action("token", a["name"], "No tokens left" if short else spec_text(spec), Ui.DIM if short else Ui.VIOLET, a["desc"] + " Costs 1 ability token.", start_aim.bind("ability", spec, a), is_chosen("ability", a))
		b.disabled = short
	action("move", "Move", "Step away or swap", Ui.STEEL, "Go to another slot on your side. Attacks aimed at the old slot can miss.", start_aim.bind("move", {}, {}), is_chosen("move", {}))
	action("guard", "Guard", "Take half damage", Ui.STEEL, "Halves every hit this round, from the start of the round.", set_plan.bind("guard", {}, 0, {}), is_chosen("guard", {}))
	var counts: Dictionary = {}
	for it: Dictionary in sim.free_items():
		counts[it["id"]] = [it, counts[it["id"]][1] + 1 if counts.has(it["id"]) else 1]
	for id: String in counts:
		var it: Dictionary = counts[id][0]
		action("item", "%s x%d" % [it["name"], counts[id][1]], spec_text(it["spec"]), Ui.MOSS, it["desc"], start_aim.bind("item", it["spec"], it), is_chosen("item", it))


# --- Input ---

func pick(u: Unit) -> void:
	picked = u
	aim = {}
	refresh()


func start_aim(type: String, spec: Dictionary, ref: Dictionary) -> void:
	if type == "move":
		var cells: Array = range(5).filter(func(c: int) -> bool: return sim.can_move(picked, c))
		aim = {"type": type, "spec": spec, "ref": ref, "cells": cells, "side": 0, "label": "Move"}
	else:
		if spec["reach"] == "self":
			set_plan(type, spec, picked.slot, ref)
			return
		var label: String = str(spec["name"]) + (" (" + ref["desc"] + ")" if not ref.is_empty() else "")
		if type == "attack" and not picked.weapon.is_empty():
			label += " (" + str(picked.weapon["desc"]) + ")"
		aim = {"type": type, "spec": spec, "ref": ref, "cells": sim.legal_cells(picked, spec), "side": 0 if spec["reach"] == "ally" else 1, "label": label}
	refresh()


func set_plan(type: String, spec: Dictionary, cell: int, ref: Dictionary) -> void:
	var target: Unit = null
	if not spec.is_empty():
		target = Battle.unit_at(sim.target_side(picked, spec), cell)
	picked.plan = sim.make_plan(type, spec, cell, target, ref)
	aim = {}
	for u: Unit in sim.living(sim.heroes):
		if u.plan.is_empty():
			picked = u
			break
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if phase == "resolve" or not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var at: Array = cell_at(event.position)
	if not at.is_empty():
		clicked(at[0], at[1])


## The slot closest to a point in the window: [side, cell], or empty.
func cell_at(point: Vector2) -> Array:
	var best: float = 75.0
	var out: Array = []
	for s: int in range(2):
		for c: int in range(5):
			var d: float = cam.unproject_position(spot(s == 1, c) + Vector3(0, 0.45, 0)).distance_to(point)
			if d < best:
				best = d
				out = [s, c]
	return out


func clicked(side: int, cell: int) -> void:
	if not aim.is_empty():
		if side == aim["side"] and aim["cells"].has(cell):
			set_plan(aim["type"], aim["spec"], cell, aim["ref"])
		return
	var u: Unit = Battle.unit_at(sim.foes if side == 1 else sim.heroes, cell)
	if phase == "setup" and side == 0 and picked != null and u != picked:
		if u == null or picked.slot < 0:
			Battle.place(sim.heroes, picked, cell)
			refresh()
			return
	if u != null and not u.is_foe:
		pick(u)


# --- Playing the round ---

func resolve() -> void:
	phase = "resolve"
	aim = {}
	sim.begin_resolve()
	refresh()
	while sim.winner() == 0:
		var u: Unit = sim.next_actor()
		if u == null:
			break
		acting = u
		paint_tiles()
		draw_order()
		await show_notes(sim.act(u))
	acting = null
	if sim.winner() == 0:
		await show_notes(sim.end_round())
	if sim.winner() == 0:
		new_round()
		return
	var won: bool = sim.winner() == 1
	Fx.banner(tags, Ui.title("Victory" if won else "Nobody is left", 64, Ui.GOLD if won else Ui.BLOOD), null, 1.1, pace)
	await wait(1.6)
	finished.emit(won)


func show_notes(notes: Array) -> void:
	if notes.is_empty():
		return
	var stacked: Dictionary = {}
	var died: bool = false
	for i: int in range(notes.size()):
		var n: Dictionary = notes[i]
		var u: Unit = n["unit"]
		var b: Dictionary = body_of(u)
		if n["kind"] == "act" or n["kind"] == "info" or n["kind"] == "die":
			lines.append(n["text"])
		if n["kind"] == "act":
			await strike(u, notes.slice(i + 1))
			continue
		# Several notes about one character stand under each other.
		var row: int = stacked.get(u, 0)
		stacked[u] = row + 1
		float_text(n["text"], n["kind"], b["root"].position, row)
		var middle: Vector3 = b["root"].position + Vector3(0, float(b["tall"]) * 0.5, 0)
		match n["kind"]:
			"hit":
				var force: float = clampf(absf(float(n["text"].to_int())) / 16.0, 0.15, 1.0)
				shake = maxf(shake, 0.16 + force * 0.42)
				punch = maxf(punch, force * 0.45)
				Figure.flash(b, Color(1.0, 0.9, 0.8), 0.3 / pace)
				Fx.burst(self, middle, Color(1.0, 0.3, 0.12), int(10 + force * 34), 4.0 + force * 5.0)
				recoil(b, 0.25 + force * 0.4, u.is_foe)
				if not u.is_foe:
					hurt_lens(0.35 + force * 0.65)
			"good":
				Fx.ring(self, b["root"].position, Ui.MOSS, pace)
				Figure.flash(b, Color(0.2, 0.9, 0.4), 0.5 / pace)
			"die":
				died = true
				topple(b)
				Fx.burst(self, middle, Color(0.6, 0.35, 1.0), 46, 7.0)
	draw_plates()
	if died:
		await wait(0.55)
	refresh()
	await wait(0.5)


## The attacker lunges or shoots. Returns when the blow lands.
func strike(u: Unit, after: Array) -> void:
	var b: Dictionary = body_of(u)
	var box: Node3D = b["box"]
	var goals: Array = []
	for n: Dictionary in after:
		if n["unit"] != u and bodies.has(n["unit"]) and not goals.has(n["unit"]):
			goals.append(n["unit"])
	var way: float = -1.0 if u.is_foe else 1.0
	var close: bool = not u.plan.is_empty() and not u.plan["spec"].is_empty() and u.plan["spec"]["reach"] == "melee"
	var hostile: bool = not goals.is_empty() and goals[0].is_foe != u.is_foe
	var t: Tween = create_tween()
	t.tween_property(box, "position:x", -0.28 * way, 0.14 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if close and hostile:
		# Runs at the target, in the measure of the figure.
		var gap: Vector3 = (body_of(goals[0])["root"].position - b["root"].position) / b["root"].scale.x
		var land: Vector3 = gap * maxf(0.0, 1.0 - 1.5 / maxf(0.1, gap.length() * b["root"].scale.x))
		t.tween_property(box, "position", Vector3(land.x, 0.3, land.z), 0.13 / pace).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(0.14 / pace)
	else:
		t.tween_property(box, "position:x", 0.3 * way, 0.09 / pace)
	t.tween_property(box, "position", Vector3(0, 0.16, 0), 0.24 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await wait(0.27 if close and hostile else 0.23)
	if hostile and not close:
		var from: Vector3 = b["root"].position + Vector3(0.6 * way, float(b["tall"]) * 0.5, 0)
		for g: Unit in goals:
			var to: Dictionary = body_of(g)
			Fx.tracer(self, from, to["root"].position + Vector3(0, float(to["tall"]) * 0.5, 0), Color(1.0, 0.4, 0.2) if u.is_foe else Color(0.6, 0.85, 1.0), pace)
		Fx.burst(self, from, Color(1.0, 0.75, 0.35), 8, 3.0)


func recoil(b: Dictionary, far: float, is_foe: bool) -> void:
	var box: Node3D = b["box"]
	var t: Tween = create_tween()
	t.tween_property(box, "position:x", far if is_foe else -far, 0.05 / pace)
	t.tween_property(box, "position:x", 0.0, 0.28 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func topple(b: Dictionary) -> void:
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(b["box"], "rotation:z", 1.5, 0.4 / pace).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(b["root"], "position:y", -1.4, 0.35 / pace).set_delay(0.25 / pace)


## Red at the edges of the window while your side is hurt.
func hurt_lens(much: float) -> void:
	if lens == null:
		return
	var m: ShaderMaterial = lens.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("pain", v), much, 0.0, 0.55 / pace)


func float_text(text: String, kind: String, at: Vector3, row: int) -> void:
	var color: Color = {"hit": Color(1.0, 0.5, 0.38), "good": Ui.MOSS, "info": Ui.BONE, "die": Ui.VIOLET}[kind]
	var big: int = 22
	if kind == "hit":
		big = clampi(34 + absi(text.to_int()), 34, 60)
	var l: Label = Ui.title(text, big, color)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_child(l)
	var wide: Vector2 = l.get_minimum_size()
	l.pivot_offset = wide * 0.5
	l.position = cam.unproject_position(at + Vector3(0, 1.3, 0.5)) + Vector2(-wide.x * 0.5, row * 30.0 - 26.0)
	l.scale = Vector2.ONE * (1.9 if kind == "hit" else 0.6)
	var t: Tween = create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.16 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(l, "position:y", l.position.y - 52.0, 0.85 / pace).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35 / pace).set_delay(0.5 / pace)
	t.tween_callback(l.queue_free)
