extends RefCounted
## Small builders for the placeholder interface.

static func box(color: Color, pad: int = 12) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_content_margin_all(pad)
	return s


static func label(text: String, size: int = 20, color: Color = Color.WHITE, width: float = 0.0) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if width > 0.0:
		l.custom_minimum_size.x = width
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, action: Callable, size: int = 20, color: Color = Color(0.27, 0.3, 0.38)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", box(color, 9))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.18), 9))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.2), 9))
	b.add_theme_stylebox_override("disabled", box(Color(0.17, 0.18, 0.21), 9))
	b.pressed.connect(action)
	return b


static func panel(color: Color = Color(0.11, 0.12, 0.16, 0.96), pad: int = 14) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, pad))
	return p


static func column(gap: int = 8) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func line(gap: int = 8) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## A panel in the middle of the window. Returns its column.
static func card(parent: Control, width: float) -> VBoxContainer:
	var c: CenterContainer = CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	full(c)
	var p: PanelContainer = panel(Color(0.11, 0.12, 0.16, 0.97), 24)
	c.add_child(p)
	var v: VBoxContainer = column(12)
	v.custom_minimum_size.x = width
	p.add_child(v)
	return v


static func clear(n: Node) -> void:
	for c: Node in n.get_children():
		n.remove_child(c)
		c.queue_free()


# --- Graybox 3D ---

static func cube(size: Vector3, color: Color) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	m.material_override = mat
	return m


static func tint(m: MeshInstance3D, color: Color) -> void:
	(m.material_override as StandardMaterial3D).albedo_color = color


static func text3d(text: String, size: int, color: Color) -> Label3D:
	var l: Label3D = Label3D.new()
	l.text = text
	l.font_size = size * 2
	l.pixel_size = 0.0055
	l.outline_size = 14
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	return l


static func stage(parent: Node3D, from: Vector3, to: Vector3, fov: float) -> Camera3D:
	var e: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.21)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	e.environment = env
	parent.add_child(e)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 0.8
	parent.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.fov = fov
	parent.add_child(cam)
	cam.look_at_from_position(from, to)
	cam.current = true
	return cam
