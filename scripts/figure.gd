extends RefCounted
## Tabletop figurines made of simple shapes. Every archetype and every monster has its own outline.

const Unit = preload("res://scripts/unit.gd")
const Fx = preload("res://scripts/fx.gd")

## Which body a monster has. What is not here is a hunched walker.
const SHAPE: Dictionary = {"crawler": "beast", "hound": "beast", "spitter": "stalker", "lurker": "stalker", "stitcher": "robe", "choir": "robe", "choirmaster": "robe", "bishop": "robe", "brute": "hulk", "colossus": "hulk", "warden": "hulk", "gatekeeper": "hulk", "collector": "stalker"}


## Returns the root, the part that moves, its tintable material and its height.
static func build(u: Unit) -> Dictionary:
	var root: Node3D = Node3D.new()
	var body: Node3D = Node3D.new()
	root.add_child(body)
	var grow: float = 1.75 if u.size == 2 else 1.12
	var side: Color = Color(1.0, 0.25, 0.16) if u.is_foe else Color(0.35, 0.75, 1.0)
	var metal: StandardMaterial3D = paint(Color(0.1, 0.1, 0.12), 0.45, 0.7)
	disc(root, 0.62, 0.68, 0.12, Vector3(0, 0.1, 0), metal)
	var rim: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.66
	rim.mesh = torus
	rim.material_override = Fx.glow(side, 1.5)
	rim.position.y = 0.16
	root.add_child(rim)
	var mat: StandardMaterial3D = paint(u.color.darkened(0.22), 0.75, 0.0)
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.emission_enabled = true
	mat.emission = Color.BLACK
	body.position.y = 0.16
	var tall: float = 1.55
	if u.is_foe:
		tall = foe(body, mat, SHAPE.get(u.id, "walker"), u.size == 2)
		body.rotation.y = PI
	else:
		hero(body, mat, u.archetype, u.weapon_spec()["reach"] == "any")
	root.scale = Vector3.ONE * grow
	return {"root": root, "box": body, "mat": mat, "rim": rim.material_override, "side": side, "tall": tall * grow}


static func paint(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func add(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation_degrees = turn
	parent.add_child(m)
	return m


static func disc(parent: Node3D, top: float, bottom: float, tall: float, at: Vector3, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = tall
	return add(parent, c, at, mat, turn)


static func ball(parent: Node3D, r: float, at: Vector3, mat: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var s: SphereMesh = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	var m: MeshInstance3D = add(parent, s, at, mat)
	m.scale = squash
	return m


static func block(parent: Node3D, size: Vector3, at: Vector3, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	return add(parent, b, at, mat, turn)


static func hero(b: Node3D, mat: StandardMaterial3D, kind: String, ranged: bool) -> void:
	var dark: StandardMaterial3D = paint(mat.albedo_color.darkened(0.62), 0.9, 0.0)
	var skin: StandardMaterial3D = paint(Color(0.86, 0.72, 0.6), 0.8, 0.0)
	var steel: StandardMaterial3D = paint(Color(0.62, 0.64, 0.7), 0.3, 0.85)
	var wide: float = 1.35 if kind in ["juggernaut", "brawler", "guardian"] else 1.0
	disc(b, 0.2 * wide, 0.42, 0.86, Vector3(0, 0.43, 0), mat)
	ball(b, 0.27, Vector3(0, 0.86, 0), mat, Vector3(0.85, 0.6, 1.2 * wide))
	disc(b, 0.27, 0.29, 0.07, Vector3(0, 0.55, 0), dark)
	ball(b, 0.19, Vector3(0.03, 1.16, 0), skin)
	match kind:
		"rogue":
			disc(b, 0.0, 0.27, 0.5, Vector3(-0.06, 1.28, 0), dark, Vector3(0, 0, 14))
		"sharpshooter":
			disc(b, 0.36, 0.38, 0.04, Vector3(0, 1.26, 0), dark)
			disc(b, 0.15, 0.2, 0.2, Vector3(0, 1.37, 0), dark)
		"gunner":
			ball(b, 0.225, Vector3(0, 1.21, 0), steel, Vector3(1, 0.8, 1))
		"medic":
			disc(b, 0.2, 0.2, 0.09, Vector3(0.02, 1.27, 0), paint(Color(0.95, 0.95, 0.95), 0.7, 0.0))
			var red: StandardMaterial3D = Fx.glow(Color(1.0, 0.2, 0.18), 1.3)
			block(b, Vector3(0.03, 0.22, 0.07), Vector3(0.29, 0.68, 0), red)
			block(b, Vector3(0.03, 0.07, 0.22), Vector3(0.29, 0.68, 0), red)
		"juggernaut":
			disc(b, 0.17, 0.22, 0.32, Vector3(0, 1.2, 0), steel)
			for z: float in [-0.52, 0.52]:
				ball(b, 0.22, Vector3(0, 0.9, z), steel)
				block(b, Vector3(0.24, 0.55, 0.24), Vector3(0.1, 0.55, z), steel, Vector3(0, 0, 14))
		"brawler":
			for z: float in [-0.42, 0.42]:
				ball(b, 0.17, Vector3(0.28, 0.66, z), skin)
			disc(b, 0.17, 0.13, 0.13, Vector3(0.1, 1.03, 0), dark)
		"guardian":
			block(b, Vector3(0.07, 0.72, 0.56), Vector3(0.42, 0.56, -0.14), steel)
			disc(b, 0.12, 0.21, 0.2, Vector3(0, 1.3, 0), steel)
	if ranged:
		block(b, Vector3(0.78, 0.07, 0.07), Vector3(0.38, 0.72, 0.36), steel)
		block(b, Vector3(0.24, 0.16, 0.06), Vector3(0.08, 0.66, 0.36), dark)
	elif kind != "juggernaut":
		block(b, Vector3(0.07, 0.8, 0.12), Vector3(0.4, 0.95, 0.42), steel, Vector3(0, 0, -18))
		block(b, Vector3(0.1, 0.06, 0.3), Vector3(0.28, 0.58, 0.42), dark, Vector3(0, 0, -18))


static func foe(b: Node3D, mat: StandardMaterial3D, kind: String, boss: bool) -> float:
	var dark: StandardMaterial3D = paint(mat.albedo_color.darkened(0.6), 0.9, 0.0)
	var bone: StandardMaterial3D = paint(Color(0.82, 0.77, 0.66), 0.7, 0.0)
	var eye: StandardMaterial3D = Fx.glow(Color(1.0, 0.35, 0.12), 3.5)
	var head: Vector3 = Vector3(0.14, 1.12, 0)
	var tall: float = 1.45
	match kind:
		"beast":
			ball(b, 0.3, Vector3(-0.12, 0.5, 0), mat, Vector3(1.6, 0.85, 0.95))
			for x: float in [-0.42, 0.24]:
				for z: float in [-0.24, 0.24]:
					disc(b, 0.08, 0.03, 0.5, Vector3(x, 0.25, z), dark)
			for i: int in range(4):
				disc(b, 0.0, 0.06, 0.28, Vector3(-0.45 + i * 0.2, 0.82, 0), bone, Vector3(0, 0, 22))
			head = Vector3(0.44, 0.62, 0)
			ball(b, 0.2, head, mat, Vector3(1.3, 0.85, 0.9))
			tall = 1.05
		"stalker":
			disc(b, 0.17, 0.1, 1.15, Vector3(0, 0.58, 0), mat)
			for i: int in range(3):
				for z: float in [-1.0, 1.0]:
					disc(b, 0.0, 0.05, 0.62, Vector3(-0.05, 0.6 + i * 0.22, z * 0.3), dark, Vector3(z * (62 - i * 18), 0, 0))
			head = Vector3(0.1, 1.28, 0)
			ball(b, 0.2, head, mat, Vector3(1.0, 1.35, 0.9))
			tall = 1.65
		"robe":
			disc(b, 0.13, 0.5, 1.1, Vector3(0, 0.55, 0), mat)
			disc(b, 0.3, 0.36, 0.08, Vector3(0, 0.62, 0), dark)
			head = Vector3(0.07, 1.2, 0)
			ball(b, 0.18, head, bone)
			disc(b, 0.02, 0.2, 0.52 if boss else 0.34, Vector3(-0.02, 1.52 if boss else 1.42, 0), mat)
			tall = 1.85 if boss else 1.65
		"hulk":
			block(b, Vector3(0.5, 0.66, 0.8), Vector3(0, 0.72, 0), mat)
			block(b, Vector3(0.38, 0.42, 0.52), Vector3(0, 0.22, 0), dark)
			for z: float in [-0.56, 0.56]:
				ball(b, 0.24, Vector3(0, 0.95, z), mat)
				disc(b, 0.13, 0.17, 0.7, Vector3(0.12, 0.5, z), dark, Vector3(0, 0, 10))
			head = Vector3(0.14, 1.17, 0)
			ball(b, 0.19, head, bone)
			for z: float in [-1.0, 1.0]:
				disc(b, 0.0, 0.06, 0.4, head + Vector3(-0.04, 0.2, z * 0.2), bone, Vector3(z * 32, 0, 0))
			tall = 1.55
		_:
			disc(b, 0.24, 0.3, 0.85, Vector3(0, 0.42, 0), mat, Vector3(0, 0, -10))
			ball(b, 0.27, Vector3(0.06, 0.85, 0), mat, Vector3(0.9, 0.7, 1.25))
			for z: float in [-0.34, 0.34]:
				disc(b, 0.07, 0.04, 0.62, Vector3(0.3, 0.68, z), dark, Vector3(0, 0, 62))
			ball(b, 0.19, head, mat)
	for z: float in [-0.075, 0.075]:
		ball(b, 0.042, head + Vector3(0.2 if kind == "beast" else 0.165, 0.03, z), eye)
	return tall


## Goes white for a moment.
static func flash(f: Dictionary, color: Color, seconds: float) -> void:
	var m: StandardMaterial3D = f["mat"]
	m.emission = color
	m.emission_energy_multiplier = 2.5
	f["box"].create_tween().tween_property(m, "emission", Color.BLACK, seconds)
