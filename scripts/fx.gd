extends RefCounted
## Atmosphere and motion: fog, embers, vignette, wipes, banners, sparks. Nothing here changes the rules.

const FOG: String = "shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.42, 0.44, 0.48, 1.0);
uniform float strength = 0.3;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return v; }
void fragment() {
	vec2 p = UV * vec2(3.2, 1.8);
	float n = fbm(p + vec2(TIME * 0.035, fbm(p + TIME * 0.02)));
	float low = smoothstep(0.1, 1.0, UV.y);
	COLOR = vec4(tint.rgb, smoothstep(0.35, 0.85, n) * strength * (0.35 + 0.65 * low));
}"

const LENS: String = "shader_type canvas_item;
uniform float pain = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 d = UV - 0.5;
	float edge = smoothstep(0.38, 0.86, length(d * vec2(1.0, 0.92)));
	float grain = (hash(floor(FRAGCOORD.xy / 1.5) + floor(mod(TIME, 10.0) * 20.0) * 17.0) - 0.5) * 0.035;
	vec3 c = mix(vec3(0.0), vec3(0.5, 0.02, 0.02), pain);
	COLOR = vec4(c + max(grain, 0.0), clamp(edge * (0.62 + pain * 0.5) + abs(grain), 0.0, 1.0));
}"

const DOOR: String = "shader_type spatial;
render_mode unshaded;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV;
	float smoke = noise(p * vec2(4.0, 3.0) + vec2(0.0, TIME * 0.5)) * 0.6 + noise(p * vec2(9.0, 7.0) + vec2(TIME * 0.2, TIME * 0.9)) * 0.4;
	float heart = smoothstep(0.62, 0.0, length((p - vec2(0.5, 0.72)) * vec2(1.25, 0.95)));
	float glow = heart * (0.45 + smoke);
	ALBEDO = vec3(1.5, 0.16, 0.06) * glow * glow * 1.7 + vec3(0.07, 0.004, 0.006);
}"

const WIPE: String = "shader_type canvas_item;
uniform float gone = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float n = noise(UV * vec2(9.0, 5.0)) * 0.55 + noise(UV * vec2(28.0, 16.0)) * 0.25 + length(UV - 0.5) * 0.35;
	float cut = gone * 1.25 - 0.1;
	float burn = smoothstep(cut + 0.09, cut, n) * step(cut, n) * step(0.001, gone);
	COLOR = vec4(mix(vec3(0.012, 0.012, 0.018), vec3(1.0, 0.45, 0.12), burn), step(cut, n));
}"


## A light that flickers like a flame.
class Flame extends OmniLight3D:
	var base: float = 1.0
	var seed_at: float = randf() * 100.0
	var clock: float = 0.0

	func _process(delta: float) -> void:
		clock += delta
		var t: float = clock + seed_at
		light_energy = base * (0.86 + 0.09 * sin(t * 9.0) + 0.07 * sin(t * 17.3) + 0.05 * sin(t * 4.1))


## Embers that rise through the whole window.
class Embers extends CPUParticles2D:
	func _process(_delta: float) -> void:
		var s: Vector2 = get_viewport_rect().size
		position = Vector2(s.x * 0.5, s.y + 10.0)
		emission_rect_extents = Vector2(s.x * 0.55, 8.0)


## Small beams that flicker around the edge of a card for a few seconds. Gold ones come with soft round lights.
class Glimmer extends Control:
	const LIFE: float = 4.0
	var color: Color
	var bokeh: bool = false
	var clock: float = -0.35
	var beams: Array = []
	var lights: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var add: CanvasItemMaterial = CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add
		for i: int in range(52 if bokeh else 36):
			beams.append([randf(), randf_range(-0.03, 0.03), randf_range(9.0, 26.0), randf_range(2.5, 6.0), randf() * TAU])
		if bokeh:
			for i: int in range(16):
				lights.append([randf(), randf_range(-0.02, 0.02), randf_range(3.0, 9.0), randf_range(1.2, 2.8), randf() * TAU])

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()
		if clock > LIFE:
			queue_free()

	## A point on the edge and the way out from there. t runs once around.
	func edge(t: float, s: Vector2) -> Array:
		var d: float = fposmod(t, 1.0) * 2.0 * (s.x + s.y)
		if d < s.x:
			return [Vector2(d, 0), Vector2.UP]
		d -= s.x
		if d < s.y:
			return [Vector2(s.x, d), Vector2.RIGHT]
		d -= s.y
		if d < s.x:
			return [Vector2(s.x - d, s.y), Vector2.DOWN]
		return [Vector2(0, s.y - (d - s.x)), Vector2.LEFT]

	func _draw() -> void:
		if clock < 0.0:
			return
		var s: Vector2 = get_parent().size
		var power: float = minf(1.0, clock * 4.0) * clampf((LIFE - clock) / 1.5, 0.0, 1.0)
		for b: Array in beams:
			var e: Array = edge(b[0] + b[1] * clock, s)
			var at: Vector2 = e[0] - position
			var side: Vector2 = e[1].orthogonal() * 2.2
			var on: float = power * pow(maxf(0.0, sin(clock * b[3] + b[4])), 2.0)
			var tip: Color = Color(color, 0.0)
			draw_polygon(PackedVector2Array([at - side, at + side, at + e[1] * b[2] * (0.5 + 0.5 * on)]), PackedColorArray([Color(color, on * 0.9), Color(color, on * 0.9), tip]))
		for l: Array in lights:
			var e: Array = edge(l[0] + l[1] * clock, s)
			var at: Vector2 = e[0] - position + e[1] * (4.0 + 5.0 * sin(clock * 0.9 + l[4]))
			var on: float = power * (0.5 + 0.5 * sin(clock * l[3] + l[4]))
			draw_circle(at, l[2], Color(color, on * 0.16), true, -1.0, true)
			draw_circle(at, l[2] * 0.55, Color(color, on * 0.22), true, -1.0, true)


## Mythic and legendary things glimmer when they show up. Others do nothing.
static func glimmer(card: Control, rarity: int) -> void:
	if rarity != 3 and rarity != 4:
		return
	var g: Glimmer = Glimmer.new()
	g.color = Color(1.0, 0.8, 0.3) if rarity == 4 else Color(0.72, 0.38, 1.0)
	g.bokeh = rarity == 4
	card.add_child(g)


static func sheet(parent: Node, code: String) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = code
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	r.material = m
	parent.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


static func embers(parent: Node, amount: int = 46) -> Embers:
	var p: Embers = Embers.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0.25, -1)
	p.spread = 22.0
	p.gravity = Vector2(3, -7)
	p.initial_velocity_min = 28.0
	p.initial_velocity_max = 82.0
	p.scale_amount_min = 1.6
	p.scale_amount_max = 4.6
	p.hue_variation_max = 0.03
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.62, 0.25, 0.85), Color(0.9, 0.3, 0.1, 0.5), Color(0.5, 0.1, 0.05, 0.0)])
	p.color_ramp = g
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	parent.add_child(p)
	return p


# --- Motion ---

## Slides a control in and fades it up. Works inside containers too.
static func enter(c: Control, delay: float = 0.0, from: Vector2 = Vector2(0, 26), seconds: float = 0.38) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_position = from
	c.modulate.a = 0.0
	var t: Tween = c.create_tween().set_parallel(true)
	t.tween_property(c, "offset_transform_position", Vector2.ZERO, seconds).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, seconds * 0.8).set_delay(delay)


## The children come in one after the other.
static func cascade(box: Node, delay: float = 0.0, step: float = 0.06, from: Vector2 = Vector2(0, 26)) -> void:
	var at: float = delay
	for c: Node in box.get_children():
		if c is Control:
			enter(c, at, from)
			at += step


## The control swells under the mouse.
static func lift(c: Control, grow: float = 1.03, up: float = 3.0) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var go: Callable = func(on: bool) -> void:
		if c is BaseButton and c.disabled:
			on = false
		var t: Tween = c.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "offset_transform_scale", Vector2.ONE * (grow if on else 1.0), 0.16)
		t.tween_property(c, "offset_transform_position", Vector2(0, -up if on else 0.0), 0.16)
	c.mouse_entered.connect(go.bind(true))
	c.mouse_exited.connect(go.bind(false))


## Burns the black away from a new screen.
static func reveal(wipe: ColorRect, seconds: float = 0.85) -> void:
	var m: ShaderMaterial = wipe.material
	wipe.visible = true
	m.set_shader_parameter("gone", 0.0)
	var t: Tween = wipe.create_tween()
	t.tween_interval(0.08)
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("gone", v), 0.0, 1.0, seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(wipe.hide)


## Words across the middle of the fight that come and go by themselves.
static func banner(parent: Control, big: Label, small: Label, hold: float, pace: float = 1.0) -> void:
	var c: Control = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band: TextureRect = TextureRect.new()
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.88), Color(0, 0, 0, 0)])
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.gradient = g
	band.texture = gt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	var tall: float = 128.0 if small != null else 92.0
	band.anchor_top = 0.36
	band.anchor_bottom = 0.36
	band.offset_top = -tall * 0.5
	band.offset_bottom = tall * 0.5
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	band.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l: Label in [big, small]:
		if l != null:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
	band.pivot_offset_ratio = Vector2(0.5, 0.5)
	band.scale.y = 0.0
	v.modulate.a = 0.0
	var t: Tween = c.create_tween()
	t.tween_property(band, "scale:y", 1.0, 0.2 / pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(v, "modulate:a", 1.0, 0.25 / pace)
	t.tween_interval(hold / pace)
	t.tween_property(c, "modulate:a", 0.0, 0.3 / pace)
	t.tween_callback(c.queue_free)


# --- Fight effects ---

static func glow(color: Color, power: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * power, color.g * power, color.b * power)
	return m


static func burst(parent: Node3D, at: Vector3, color: Color, amount: int, speed: float = 5.0) -> void:
	var p: CPUParticles3D = CPUParticles3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = Vector3(0.09, 0.09, 0.09)
	p.mesh = b
	p.material_override = glow(color, 2.6)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.65
	p.direction = Vector3(0, 1, 0)
	p.spread = 75.0
	p.gravity = Vector3(0, -12, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.3
	p.scale_amount_max = 1.2
	var c: Curve = Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	parent.add_child(p)
	p.position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## A streak of light from a shooter to the target.
static func tracer(parent: Node3D, from: Vector3, to: Vector3, color: Color, pace: float) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = Vector3(0.07, 0.07, maxf(0.1, from.distance_to(to)))
	m.mesh = b
	m.material_override = glow(color, 4.0)
	parent.add_child(m)
	m.look_at_from_position((from + to) * 0.5, to)
	var t: Tween = m.create_tween()
	t.tween_property(m, "scale", Vector3(0.01, 0.01, 1.0), 0.22 / pace)
	t.tween_callback(m.queue_free)


## A ring that opens on the ground.
static func ring(parent: Node3D, at: Vector3, color: Color, pace: float) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var r: TorusMesh = TorusMesh.new()
	r.inner_radius = 0.82
	r.outer_radius = 0.9
	m.mesh = r
	var mat: StandardMaterial3D = glow(color, 2.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	parent.add_child(m)
	m.position = at + Vector3(0, 0.12, 0)
	m.scale = Vector3.ONE * 0.3
	var t: Tween = m.create_tween().set_parallel(true)
	t.tween_property(m, "scale", Vector3(1.9, 0.5, 1.9), 0.5 / pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.5 / pace)
	t.chain().tween_callback(m.queue_free)
