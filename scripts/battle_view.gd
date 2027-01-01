extends Node3D
## Shows a fight as boxes on two mirrored formations, takes the plan, plays the result.

signal finished(won: bool)
signal gear_wanted

const Ui = preload("res://scripts/ui.gd")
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
var order_box: HBoxContainer
var hint: Label
var squad_box: VBoxContainer
var action_box: HFlowContainer
var go: Button
var auto: Button
var story: Label
var lines: Array = []


func spot(foe: bool, cell: int) -> Vector3:
	var p: Vector3 = SPOTS[cell]
	return Vector3(-p.x, p.y, p.z) if foe else p


func setup(s: Battle, parent: Control) -> void:
	sim = s
	cam = Ui.stage(self, Vector3(0, 10.5, 10.5), Vector3(0, 0, 2.3), 48.0)
	var floor_box: MeshInstance3D = Ui.cube(Vector3(17, 0.2, 10), Color(0.24, 0.25, 0.3))
	floor_box.position = Vector3(0, -0.2, 0)
	add_child(floor_box)
	for side: int in range(2):
		for c: int in range(5):
			var t: MeshInstance3D = Ui.cube(Vector3(2.3, 0.1, 2.3), Color.GRAY)
			t.position = spot(side == 1, c)
			add_child(t)
			tiles[side].append(t)
	build_ui(parent)
	picked = sim.living(sim.heroes)[0]
	refresh()


func build_ui(parent: Control) -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(ui)
	Ui.full(ui)
	var top: PanelContainer = Ui.panel(Color(0.11, 0.12, 0.16, 0.9), 6)
	ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	order_box = Ui.line(6)
	top.add_child(order_box)
	var low: PanelContainer = Ui.panel(Color(0.11, 0.12, 0.16, 0.96), 10)
	ui.add_child(low)
	low.custom_minimum_size.y = 250
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var v: VBoxContainer = Ui.column(6)
	low.add_child(v)
	hint = Ui.label("", 20, Color(1.0, 0.9, 0.5))
	hint.clip_text = true
	v.add_child(hint)
	var h: HBoxContainer = Ui.line(14)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size.x = 350
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	squad_box = Ui.column(4)
	squad_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(squad_box)
	action_box = HFlowContainer.new()
	action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_box.add_theme_constant_override("h_separation", 6)
	action_box.add_theme_constant_override("v_separation", 6)
	h.add_child(action_box)
	var right: VBoxContainer = Ui.column(6)
	right.custom_minimum_size.x = 250
	h.add_child(right)
	go = Ui.button("Start fight", on_go, 24, Color(0.65, 0.3, 0.2))
	right.add_child(go)
	auto = Ui.button("Squad and gear", on_auto, 20)
	right.add_child(auto)
	story = Ui.label("", 16, Color(0.75, 0.77, 0.82), 250)
	right.add_child(story)


func on_go() -> void:
	if phase == "setup":
		new_round()
	elif phase == "plan":
		resolve()


func on_auto() -> void:
	if phase == "setup":
		gear_wanted.emit()
	elif phase == "plan":
		for u: Unit in sim.living(sim.heroes):
			if u.plan.is_empty():
				sim.auto_plan(u)
		aim = {}
		refresh()


func new_round() -> void:
	phase = "plan"
	sim.start_round()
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
		t += " %d" % s["dmg"]
	match s["pattern"]:
		"triangle":
			return t + " (3 slots)"
		"row":
			return t + " (row)"
		"all":
			return t + " (all)"
	if p["target"] != null and s["reach"] != "self":
		t += " on " + p["target"].name.split(" ")[0]
	return t


func body_of(u: Unit) -> Dictionary:
	if bodies.has(u):
		return bodies[u]
	var root: Node3D = Node3D.new()
	add_child(root)
	var big: bool = u.size == 2
	var tall: float = 2.0 if big else 1.3
	var b: MeshInstance3D = Ui.cube(Vector3(1.3, tall, 3.4) if big else Vector3(0.9, tall, 0.9), u.color)
	b.position.y = tall * 0.5
	root.add_child(b)
	var nose: MeshInstance3D = Ui.cube(Vector3(0.35, 0.25, 0.5), u.color.darkened(0.45))
	nose.position = Vector3((-0.55 if u.is_foe else 0.55) * (1.3 if big else 1.0), tall * 0.75, 0)
	root.add_child(nose)
	var back: MeshInstance3D = Ui.cube(Vector3(1.6, 0.14, 0.06), Color(0.1, 0.1, 0.1))
	back.position = Vector3(0, tall + 0.2, 0.1)
	root.add_child(back)
	var bar: MeshInstance3D = Ui.cube(Vector3(1.6, 0.14, 0.1), Color(0.9, 0.3, 0.3) if u.is_foe else Color(0.35, 0.85, 0.4))
	root.add_child(bar)
	var tag: Label3D = Ui.text3d("", 30, Color.WHITE)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tag.position = Vector3(0, tall + 0.35, 0)
	root.add_child(tag)
	var does: Label3D = Ui.text3d("", 28, Color(1.0, 0.65, 0.35) if u.is_foe else Color(0.6, 1.0, 0.65))
	does.position = Vector3(0, tall * 0.4, 0.5)
	root.add_child(does)
	bodies[u] = {"root": root, "box": b, "bar": bar, "tag": tag, "does": does, "tall": tall}
	root.position = home(u)
	return bodies[u]


func home(u: Unit) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for c: int in u.cells():
		sum += spot(u.is_foe, c)
	return sum / float(u.size)


func refresh() -> void:
	var threat: Array = []
	if phase != "setup":
		for f: Unit in sim.living(sim.foes):
			if not f.acted and not f.plan.is_empty() and sim.target_side(f, f.plan["spec"]) == sim.heroes:
				threat.append_array(Battle.pattern_cells(f.plan["cell"], f.plan["spec"]["pattern"]))
	for c: int in range(5):
		var base: Color = Color(0.42, 0.45, 0.52) if c < 2 else Color(0.34, 0.37, 0.44)
		Ui.tint(tiles[0][c], Color(0.55, 0.25, 0.22) if threat.has(c) else base)
		Ui.tint(tiles[1][c], base)
	if picked != null and picked.alive() and phase != "resolve":
		for c: int in picked.cells():
			Ui.tint(tiles[1 if picked.is_foe else 0][c], Color(0.75, 0.85, 0.95))
	if not aim.is_empty():
		for c: int in aim["cells"]:
			Ui.tint(tiles[aim["side"]][c], Color(1.0, 0.85, 0.25))
	for u: Unit in bodies:
		bodies[u]["root"].visible = false
	for u: Unit in sim.heroes + sim.foes:
		var b: Dictionary = body_of(u)
		b["root"].visible = u.alive() and u.slot >= 0
		if not b["root"].visible:
			continue
		var goal: Vector3 = home(u)
		if b["root"].position.distance_to(goal) > 0.05:
			create_tween().tween_property(b["root"], "position", goal, 0.2)
		var part: float = clampf(float(u.hp) / u.max_hp, 0.01, 1.0)
		b["bar"].scale.x = part
		b["bar"].position = Vector3(-0.8 * (1.0 - part), float(b["tall"]) + 0.2, 0.12)
		var st: String = u.status_text()
		b["tag"].text = (st + "\n" if st != "" else "") + "%s %d" % [u.name.trim_prefix("The "), u.hp]
		b["does"].text = "" if u.acted or phase == "setup" else plan_text(u)
	draw_order()
	draw_squad()
	draw_actions()


func draw_order() -> void:
	Ui.clear(order_box)
	order_box.add_child(Ui.label("Speed order" if phase != "setup" else "Place your squad", 20, Color(1.0, 0.9, 0.5)))
	for u: Unit in sim.turn_order():
		var p: PanelContainer = Ui.panel(Color(0.4, 0.2, 0.2) if u.is_foe else Color(0.2, 0.34, 0.42), 5)
		p.add_child(Ui.label("%d %s" % [u.speed(), u.name.trim_prefix("The ").split(" ")[0]], 18))
		order_box.add_child(p)


func draw_squad() -> void:
	Ui.clear(squad_box)
	for u: Unit in sim.heroes:
		if not u.alive():
			continue
		var what: String = "bench" if u.slot < 0 else plan_text(u)
		var b: Button = Ui.button("%s %d/%d  %s" % [u.name.split(" ")[0], u.hp, u.max_hp, what], pick.bind(u), 18, Color(0.3, 0.45, 0.55) if u == picked else Color(0.22, 0.25, 0.32))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size.y = 29
		for s: String in ["normal", "hover", "pressed", "disabled"]:
			(b.get_theme_stylebox(s) as StyleBoxFlat).set_content_margin_all(2)
		b.disabled = phase == "resolve"
		squad_box.add_child(b)


func draw_actions() -> void:
	Ui.clear(action_box)
	go.disabled = phase == "resolve"
	auto.disabled = phase == "resolve"
	go.text = {"setup": "Start fight", "plan": "Play out round %d" % sim.round_no, "resolve": "Resolving..."}[phase]
	auto.text = "Squad and gear" if phase == "setup" else "Auto-plan the rest"
	story.text = "\n".join(lines.slice(-4))
	if phase == "resolve":
		hint.text = "Everyone acts in speed order."
		return
	if phase == "setup":
		hint.text = "Click a character, then a slot. Left column is your back line, right column is your front."
		if picked != null:
			action_box.add_child(Ui.label("%s, %s. Speed %d, armor %d.\n%s" % [picked.name, Db.ARCHETYPES[picked.archetype]["name"], picked.speed(), picked.armor_value(), Db.ARCHETYPES[picked.archetype]["trait"]], 20, Color.WHITE, 560))
		return
	if picked == null or picked.is_foe or picked.slot < 0:
		return
	if not aim.is_empty():
		hint.text = "%s: click a yellow slot. Right click cancels." % aim["label"]
	else:
		hint.text = "%s: choose an action. Red slots will be attacked. No plan means guard." % picked.name
	var w: Dictionary = picked.weapon_spec()
	action_box.add_child(Ui.button("%s %d" % [w["name"], w["dmg"]], start_aim.bind("attack", w, {}), 20, Color(0.5, 0.3, 0.25)))
	for a: Dictionary in picked.abilities:
		var left: int = a["left"]
		var b: Button = Ui.button(a["name"] + (" (%d)" % left if left > 0 else ""), start_aim.bind("ability", a["spec"], a), 20, Color(0.4, 0.3, 0.58))
		b.disabled = left > 0
		b.tooltip_text = a["desc"]
		action_box.add_child(b)
	var counts: Dictionary = {}
	for it: Dictionary in sim.free_items():
		counts[it["id"]] = [it, counts[it["id"]][1] + 1 if counts.has(it["id"]) else 1]
	for id: String in counts:
		var it: Dictionary = counts[id][0]
		var b: Button = Ui.button("%s x%d" % [it["name"], counts[id][1]], start_aim.bind("item", it["spec"], it), 20, Color(0.25, 0.45, 0.35))
		b.tooltip_text = it["desc"]
		action_box.add_child(b)
	action_box.add_child(Ui.button("Move", start_aim.bind("move", {}, {}), 20))
	action_box.add_child(Ui.button("Guard (half damage)", set_plan.bind("guard", {}, 0, {}), 20))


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
		aim = {}
		refresh()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var best: float = 75.0
	var side: int = -1
	var cell: int = -1
	for s: int in range(2):
		for c: int in range(5):
			var d: float = cam.unproject_position(spot(s == 1, c) + Vector3(0, 0.45, 0)).distance_to(event.position)
			if d < best:
				best = d
				side = s
				cell = c
	if cell >= 0:
		clicked(side, cell)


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
	if u == null:
		return
	if u.is_foe:
		var does: Array = u.moves.map(func(m: Dictionary) -> String: return "%s %d" % [m["name"], m["dmg"]])
		hint.text = "%s: %d/%d health, speed %d, armor %d. Attacks: %s" % [u.name, u.hp, u.max_hp, u.speed(), u.armor_value(), ", ".join(does)]
	else:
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
		await show_notes(sim.act(u))
	if sim.winner() == 0:
		await show_notes(sim.end_round())
	if sim.winner() == 0:
		new_round()
		return
	await get_tree().create_timer(0.7).timeout
	finished.emit(sim.winner() == 1)


func show_notes(notes: Array) -> void:
	if notes.is_empty():
		return
	for n: Dictionary in notes:
		var b: Dictionary = body_of(n["unit"])
		if n["kind"] == "act" or n["kind"] == "info" or n["kind"] == "die":
			lines.append(n["text"])
		if n["kind"] == "act":
			var step: float = -0.7 if n["unit"].is_foe else 0.7
			var t: Tween = create_tween()
			t.tween_property(b["box"], "position:x", step, 0.12)
			t.tween_property(b["box"], "position:x", 0.0, 0.18)
			await get_tree().create_timer(0.2).timeout
		else:
			var color: Color = {"hit": Color(1.0, 0.4, 0.35), "good": Color(0.5, 1.0, 0.6), "info": Color.WHITE, "die": Color(0.8, 0.6, 1.0)}[n["kind"]]
			var l: Label3D = Ui.text3d(n["text"], 44, color)
			l.render_priority = 9
			l.outline_render_priority = 8
			l.position = b["root"].position + Vector3(0, 1.2 if n["kind"] != "die" else 0.6, 0.5)
			add_child(l)
			var t: Tween = create_tween()
			t.tween_property(l, "position:y", l.position.y + 1.2, 0.8)
			t.tween_callback(l.queue_free)
	refresh()
	await get_tree().create_timer(0.5).timeout
