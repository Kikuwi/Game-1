extends Node3D
## The run map as a stepped 3D board.

signal chosen(key: Vector2i)

const Ui = preload("res://scripts/ui.gd")
const Db = preload("res://scripts/db.gd")
const Run = preload("res://scripts/run.gd")

const LOOK: Dictionary = {
	"fight": ["Fight", Color(0.8, 0.35, 0.3)],
	"elite": ["Elite", Color(0.95, 0.55, 0.15)],
	"event": ["Event", Color(0.55, 0.45, 0.85)],
	"survivor": ["Survivor", Color(0.35, 0.75, 0.55)],
	"cache": ["Cache", Color(0.85, 0.8, 0.35)],
	"boss": ["BOSS", Color(0.9, 0.1, 0.2)],
}

var run: Run
var cam: Camera3D
var active: bool = true
var pulse: Array = []
var clock: float = 0.0


func spot(k: Vector2i) -> Vector3:
	return Vector3((k.x - 2) * 2.5, k.y * 0.35, -k.y * 1.75)


func setup(r: Run) -> void:
	run = r
	cam = Ui.stage(self, Vector3(0, 12.5, 6.5), Vector3(0, 0.5, -5.8), 52.0)
	# Moves the board to the right, to leave room for the squad at the left edge.
	cam.h_offset = -2.5
	var ground: Color = Db.MAPS[run.map_no]["color"]
	for row: int in range(Run.ROWS):
		var step: MeshInstance3D = Ui.cube(Vector3(13, 0.35, 1.75), ground if row % 2 == 0 else ground.darkened(0.15))
		step.position = spot(Vector2i(2, row)) + Vector3(0, -0.17, 0)
		add_child(step)
	var open: Array = run.reachable()
	for k: Vector2i in run.nodes:
		var n: Dictionary = run.nodes[k]
		for to: Vector2i in n["next"]:
			link(spot(k), spot(to), Color(0.95, 0.9, 0.6) if k == run.at else Color(0.5, 0.52, 0.58))
		var color: Color = LOOK[n["type"]][1]
		var can: bool = open.has(k)
		if n["done"]:
			color = Color(0.22, 0.22, 0.24)
		elif not can:
			color = color.darkened(0.4)
		var big: float = 1.5 if n["type"] == "boss" else 0.8
		var b: MeshInstance3D = Ui.cube(Vector3(big, big * 0.7, big), color)
		b.position = spot(k) + Vector3(0, big * 0.35, 0)
		add_child(b)
		if can:
			pulse.append(b)
		if not n["done"]:
			var l: Label3D = Ui.text3d(LOOK[n["type"]][0], 56 if can else 44, Color.WHITE if can else Color(0.7, 0.7, 0.75))
			l.position = b.position + Vector3(0, big * 0.35 + 0.35, 0)
			add_child(l)
	if run.at.y >= 0:
		var me: MeshInstance3D = Ui.cube(Vector3(0.45, 1.1, 0.45), Color(0.95, 0.95, 1.0))
		me.position = spot(run.at) + Vector3(0, 1.1, 0)
		add_child(me)


func link(a: Vector3, b: Vector3, color: Color) -> void:
	var m: MeshInstance3D = Ui.cube(Vector3(0.12, 0.08, a.distance_to(b)), color)
	add_child(m)
	m.look_at_from_position((a + b) * 0.5 + Vector3(0, 0.2, 0), b + Vector3(0, 0.2, 0))


func _process(delta: float) -> void:
	clock += delta
	for b: MeshInstance3D in pulse:
		b.scale = Vector3.ONE * (1.12 + 0.12 * sin(clock * 5.0))


func _unhandled_input(event: InputEvent) -> void:
	if not active or not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var best: float = 60.0
	var hit: Vector2i = Vector2i(-1, -1)
	for k: Vector2i in run.reachable():
		var d: float = cam.unproject_position(spot(k) + Vector3(0, 0.4, 0)).distance_to(event.position)
		if d < best:
			best = d
			hit = k
	if hit.x >= 0:
		active = false
		chosen.emit(hit)
