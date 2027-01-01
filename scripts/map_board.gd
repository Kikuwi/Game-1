extends Node3D
## The run map: a stepped 3D board with a clickable marker on every node.

signal chosen(key: Vector2i)

const Ui = preload("res://scripts/ui.gd")
const Fx = preload("res://scripts/fx.gd")
const Db = preload("res://scripts/db.gd")
const Run = preload("res://scripts/run.gd")

## Name, color, what to expect there.
const LOOK: Dictionary = {
	"fight": ["Fight", Color(0.82, 0.36, 0.31), "Monsters. Win for scrap and one reward."],
	"elite": ["Elite", Color(0.95, 0.56, 0.2), "A hard fight for better rewards."],
	"event": ["Event", Color(0.62, 0.52, 0.92), "A story with a choice."],
	"survivor": ["Survivor", Color(0.38, 0.75, 0.56), "Someone who may join the squad."],
	"cache": ["Cache", Color(0.86, 0.76, 0.36), "Free loot. A key opens the better chest."],
	"unknown": ["Unknown", Color(0.72, 0.74, 0.8), "Could be anything. Caches are likely."],
	"boss": ["Boss", Color(0.93, 0.2, 0.26), "The way to the next map."],
}

var run: Run
var cam: Camera3D
## Set this before setup.
var active: bool = true
## The title shows the stairs from below, without markers.
var from_below: bool = false
var rest: Transform3D
var layer: CanvasLayer
var markers: Dictionary = {}
var pulse: Array = []
var clock: float = 0.0


func spot(k: Vector2i) -> Vector3:
	return Vector3((k.x - 2) * 2.5, k.y * 0.35, -k.y * 1.75)


func setup(r: Run) -> void:
	run = r
	if from_below:
		cam = Ui.stage(self, Vector3(-4.6, 2.0, 7.2), Vector3(-4.2, 4.4, -12.0), 50.0)
	else:
		cam = Ui.stage(self, Vector3(0, 12.5, 6.5), Vector3(0, 0.5, -5.8), 52.0)
		# Moves the board to the right, to leave room for the squad at the left edge.
		cam.h_offset = -2.5
	rest = cam.transform
	layer = CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var fog: ColorRect = Fx.sheet(layer, Fx.FOG)
	(fog.material as ShaderMaterial).set_shader_parameter("strength", 0.3 if from_below else 0.2)
	Fx.embers(layer)
	var ground: Color = Db.MAPS[run.map_no]["color"]
	for row: int in range(Run.ROWS):
		var step: MeshInstance3D = Ui.stone(Vector3(13, 1.6, 1.75), ground.lightened(0.12) if row % 2 == 0 else ground)
		step.position = spot(Vector2i(2, row)) + Vector3(0, -0.8, 0)
		add_child(step)
		if row % 2 == 0:
			for x: float in [-6.1, 6.1]:
				Ui.candle(self, spot(Vector2i(2, row)) + Vector3(x, 0, 0), 0.4 + 0.1 * ((row * 7 + int(x)) % 4))
	gate()
	var open: Array = run.reachable()
	for k: Vector2i in run.nodes:
		for to: Vector2i in run.nodes[k]["next"]:
			if not from_below:
				link(spot(k), spot(to), k == run.at)
		add_marker(k, open.has(k))
	follow()
	layer.move_child(fog, 0)
	if from_below:
		for k: Vector2i in markers:
			markers[k][0].hide()
			markers[k][1].hide()


## The door of the boss at the top of the stairs, with something red behind it.
func gate() -> void:
	var top: Vector3 = spot(Vector2i(2, Run.ROWS - 1))
	var rock: Color = Color(0.2, 0.2, 0.24)
	for x: float in [-1.9, 1.9]:
		var pillar: MeshInstance3D = Ui.stone(Vector3(0.9, 5.2, 0.9), rock)
		pillar.position = top + Vector3(x, 2.4, -1.5)
		add_child(pillar)
	for b: Array in [[Vector3(5.4, 0.8, 1.1), 5.2], [Vector3(3.2, 0.6, 0.9), 5.9], [Vector3(1.2, 0.9, 0.7), 6.5]]:
		var beam: MeshInstance3D = Ui.stone(b[0], rock)
		beam.position = top + Vector3(0, b[1], -1.5)
		add_child(beam)
	var glow: MeshInstance3D = MeshInstance3D.new()
	var plane: QuadMesh = QuadMesh.new()
	plane.size = Vector2(2.9, 4.9)
	glow.mesh = plane
	var sh: Shader = Shader.new()
	sh.code = Fx.DOOR
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	glow.material_override = mat
	glow.position = top + Vector3(0, 2.4, -1.9)
	add_child(glow)
	Ui.flame(self, top + Vector3(0, 2.2, -0.2), 4.5, 11.0, Color(1.0, 0.16, 0.1))


func add_marker(k: Vector2i, can: bool) -> void:
	var n: Dictionary = run.nodes[k]
	var here: bool = k == run.at
	var color: Color = LOOK[n["type"]][1]
	var wide: float = 54.0 if n["type"] == "boss" else (46.0 if can or here else 32.0)
	var b: Button = Ui.button("", pick.bind(k))
	b.size = Vector2(wide, wide)
	b.pivot_offset = b.size * 0.5
	b.tooltip_text = LOOK[n["type"]][0] + ("\n" + LOOK[n["type"]][2] if not n["done"] else "\nAlready visited.")
	var back: Color = color.darkened(0.25) if can else (Ui.RAISED if here else color.darkened(0.62))
	if n["done"] and not here:
		back = Color(0.13, 0.135, 0.16)
	var edge: Color = Ui.BONE if can else (Ui.GOLD if here else color.darkened(0.15))
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBoxFlat = Ui.box(back.lightened(0.2) if s == "hover" and can else back, 0, edge, int(wide * 0.5))
		box.set_border_width_all(3 if can or here else 1)
		if can or here or n["type"] == "boss":
			box.shadow_color = Color(Ui.GOLD if here else color, 0.5)
			box.shadow_size = 16 if can else 10
		b.add_theme_stylebox_override(s, box)
	if not can:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if not active:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark: Color = Ui.BONE if can else (Ui.GOLD if here else color)
	if n["done"] and not here:
		mark = Ui.DIM
	Ui.fill(b, Ui.icon("survivor" if here else ("done" if n["done"] else n["type"]), 16, mark), int(wide * 0.24))
	var l: Label = Ui.label("You are here" if here else LOOK[n["type"]][0], 15 if can or here else 13, Ui.BONE if can else (Ui.GOLD if here else Ui.ASH))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Ui.INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = here or not n["done"]
	layer.add_child(b)
	layer.add_child(l)
	markers[k] = [b, l]
	if can:
		pulse.append(b)


## Keeps the markers on the board, also when the window changes size.
func follow() -> void:
	for k: Vector2i in markers:
		var at: Vector2 = cam.unproject_position(spot(k) + Vector3(0, 0.2, 0))
		var b: Button = markers[k][0]
		var l: Label = markers[k][1]
		b.position = at - b.size * 0.5
		l.position = at + Vector2(-l.size.x * 0.5, b.size.y * 0.5 + 1)


func link(a: Vector3, b: Vector3, open: bool) -> void:
	var m: MeshInstance3D = Ui.cube(Vector3(0.14 if open else 0.1, 0.06, a.distance_to(b)), Color(0.5, 0.48, 0.46))
	if open:
		m.material_override = Fx.glow(Color(1.0, 0.62, 0.2), 1.9)
	add_child(m)
	m.look_at_from_position((a + b) * 0.5 + Vector3(0, 0.2, 0), b + Vector3(0, 0.2, 0))


func _process(delta: float) -> void:
	clock += delta
	# Only the title moves. On the map everything stands still until the mouse is on it.
	if from_below:
		cam.transform = rest.translated_local(Vector3(sin(clock * 0.31) * 0.35, sin(clock * 0.47) * 0.17, 0))
	follow()
	if active:
		for b: Button in pulse:
			b.scale = b.scale.lerp(Vector2.ONE * (1.14 if b.is_hovered() else 1.0), minf(1.0, delta * 14.0))


func pick(k: Vector2i) -> void:
	if active and run.reachable().has(k):
		active = false
		chosen.emit(k)
