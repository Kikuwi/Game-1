extends RefCounted
## The look of the game in one place: colors, text sizes, panels, buttons, icons and bars.
## Color has a job: EMBER is the one main action, GOLD is what you can pick or must read,
## BLOOD is danger, MOSS is health and help, VIOLET is abilities, STEEL is your side.

const Fx = preload("res://scripts/fx.gd")

const INK: Color = Color(0.05, 0.053, 0.068)
const PANEL: Color = Color(0.085, 0.09, 0.115, 0.97)
const CARD: Color = Color(0.13, 0.138, 0.172)
const RAISED: Color = Color(0.185, 0.197, 0.243)
const EDGE: Color = Color(0.27, 0.285, 0.34)
const BONE: Color = Color(0.93, 0.905, 0.85)
const ASH: Color = Color(0.67, 0.675, 0.71)
const DIM: Color = Color(0.5, 0.51, 0.56)
const GOLD: Color = Color(0.93, 0.76, 0.4)
const EMBER: Color = Color(0.66, 0.25, 0.17)
const BLOOD: Color = Color(0.95, 0.44, 0.38)
const MOSS: Color = Color(0.47, 0.78, 0.5)
const VIOLET: Color = Color(0.73, 0.63, 0.96)
const STEEL: Color = Color(0.48, 0.71, 0.84)

## Text sizes. Nothing the player has to read is smaller than SMALL.
const SMALL: int = 14
const BODY: int = 16
const LEAD: int = 19
const HEAD: int = 24
const TITLE: int = 36

const KIND_ICON: Dictionary = {"weapon": "damage", "armor": "armor", "ability": "ability", "use": "item", "key": "key", "trial": "ability", "scrap": "scrap", "blueprint": "event"}
const KIND_COLOR: Dictionary = {"weapon": BLOOD, "armor": STEEL, "ability": VIOLET, "use": MOSS, "key": GOLD, "trial": VIOLET, "scrap": GOLD, "blueprint": STEEL}
## Every class has its own color and icon, the same on every screen.
const CLASS_COLOR: Dictionary = {"rogue": Color(0.85, 0.55, 0.95), "juggernaut": Color(0.95, 0.6, 0.35), "sharpshooter": Color(0.6, 0.88, 0.45), "gunner": Color(0.35, 0.82, 0.8), "brawler": Color(0.95, 0.42, 0.38), "guardian": Color(0.5, 0.68, 1.0), "medic": Color(0.95, 0.85, 0.9)}
const CLASS_ICON: Dictionary = {"rogue": "speed", "juggernaut": "boss", "sharpshooter": "move", "gunner": "fight", "brawler": "damage", "guardian": "armor", "medic": "health"}
const TAG_COLOR: Dictionary = {"heavy": Color(0.95, 0.65, 0.4), "light": Color(0.6, 0.85, 1.0), "area": Color(0.8, 0.6, 1.0), "single": Color(0.85, 0.84, 0.78), "bleed": Color(1.0, 0.42, 0.38), "heal": Color(0.55, 0.9, 0.55)}


## Line icons drawn in code on a 1x1 grid, so that they stay sharp at any size.
class Icon extends Control:
	var kind: String = ""
	var color: Color = Color.WHITE

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		draw_set_transform((size - Vector2(s, s)) * 0.5, 0.0, Vector2(s, s))
		match kind:
			"health":
				draw_circle(Vector2(0.31, 0.36), 0.2, color)
				draw_circle(Vector2(0.69, 0.36), 0.2, color)
				poly([0.13, 0.45, 0.87, 0.45, 0.5, 0.9])
				poly([0.31, 0.3, 0.69, 0.3, 0.69, 0.5, 0.31, 0.5])
			"speed":
				poly([0.58, 0.05, 0.2, 0.56, 0.46, 0.56, 0.4, 0.95, 0.8, 0.42, 0.53, 0.42])
			"armor", "guard":
				poly([0.5, 0.06, 0.88, 0.2, 0.84, 0.58, 0.5, 0.94, 0.16, 0.58, 0.12, 0.2])
			"damage":
				sword(Vector2(0.14, 0.86), Vector2(0.86, 0.14))
			"fight":
				sword(Vector2(0.14, 0.86), Vector2(0.86, 0.14))
				sword(Vector2(0.86, 0.86), Vector2(0.14, 0.14))
			"elite", "boss":
				draw_circle(Vector2(0.5, 0.42), 0.34, color)
				poly([0.3, 0.6, 0.7, 0.6, 0.66, 0.92, 0.34, 0.92])
				draw_circle(Vector2(0.36, 0.44), 0.09, Color(0, 0, 0, 0.85))
				draw_circle(Vector2(0.64, 0.44), 0.09, Color(0, 0, 0, 0.85))
				if kind == "boss":
					poly([0.12, 0.3, 0.1, -0.06, 0.32, 0.14])
					poly([0.88, 0.3, 0.9, -0.06, 0.68, 0.14])
			"ability":
				poly([0.5, 0.02, 0.62, 0.38, 0.98, 0.5, 0.62, 0.62, 0.5, 0.98, 0.38, 0.62, 0.02, 0.5, 0.38, 0.38])
			"event":
				poly([0.06, 0.2, 0.46, 0.28, 0.46, 0.88, 0.06, 0.78])
				poly([0.94, 0.2, 0.54, 0.28, 0.54, 0.88, 0.94, 0.78])
			"unknown":
				draw_arc(Vector2(0.5, 0.32), 0.2, -PI, PI * 0.5, 16, color, 0.13)
				draw_line(Vector2(0.5, 0.48), Vector2(0.5, 0.68), color, 0.13)
				draw_circle(Vector2(0.5, 0.86), 0.085, color)
			"survivor":
				draw_circle(Vector2(0.5, 0.28), 0.2, color)
				poly([0.14, 0.94, 0.2, 0.64, 0.38, 0.52, 0.62, 0.52, 0.8, 0.64, 0.86, 0.94])
			"cache":
				poly([0.1, 0.42, 0.18, 0.2, 0.82, 0.2, 0.9, 0.42])
				poly([0.1, 0.49, 0.9, 0.49, 0.9, 0.85, 0.1, 0.85])
				draw_rect(Rect2(0.43, 0.42, 0.14, 0.2), Color(0, 0, 0, 0.75))
			"token":
				draw_arc(Vector2(0.5, 0.5), 0.4, 0.0, TAU, 28, color, 0.09)
				poly([0.5, 0.18, 0.6, 0.4, 0.82, 0.5, 0.6, 0.6, 0.5, 0.82, 0.4, 0.6, 0.18, 0.5, 0.4, 0.4])
			"ration":
				poly([0.2, 0.3, 0.8, 0.3, 0.8, 0.9, 0.2, 0.9])
				poly([0.14, 0.1, 0.86, 0.1, 0.86, 0.22, 0.14, 0.22])
			"scrap":
				draw_arc(Vector2(0.5, 0.5), 0.27, 0.0, TAU, 24, color, 0.17)
				for i: int in range(6):
					var d: Vector2 = Vector2.from_angle(i * TAU / 6.0)
					draw_line(Vector2(0.5, 0.5) + d * 0.32, Vector2(0.5, 0.5) + d * 0.48, color, 0.16)
			"key":
				draw_arc(Vector2(0.28, 0.5), 0.17, 0.0, TAU, 20, color, 0.11)
				draw_line(Vector2(0.45, 0.5), Vector2(0.95, 0.5), color, 0.11)
				draw_line(Vector2(0.86, 0.5), Vector2(0.86, 0.72), color, 0.11)
				draw_line(Vector2(0.68, 0.5), Vector2(0.68, 0.66), color, 0.11)
			"item":
				poly([0.4, 0.06, 0.6, 0.06, 0.6, 0.36, 0.86, 0.8, 0.78, 0.94, 0.22, 0.94, 0.14, 0.8, 0.4, 0.36])
			"move":
				draw_line(Vector2(0.1, 0.5), Vector2(0.9, 0.5), color, 0.12)
				poly([0.0, 0.5, 0.26, 0.28, 0.26, 0.72])
				poly([1.0, 0.5, 0.74, 0.28, 0.74, 0.72])
			"done":
				draw_polyline(PackedVector2Array([Vector2(0.16, 0.54), Vector2(0.4, 0.78), Vector2(0.86, 0.24)]), color, 0.14)

	func poly(n: Array) -> void:
		var points: PackedVector2Array = PackedVector2Array()
		for i: int in range(0, n.size(), 2):
			points.append(Vector2(n[i], n[i + 1]))
		draw_colored_polygon(points, color)

	func sword(from: Vector2, to: Vector2) -> void:
		var d: Vector2 = to - from
		var side: Vector2 = d.normalized().orthogonal() * 0.17
		draw_line(from, to, color, 0.11)
		draw_line(from + d * 0.3 + side, from + d * 0.3 - side, color, 0.1)


## A health bar. The bright end is what the planned attacks would take.
class Meter extends Control:
	var value: float = 1.0:
		set(v):
			value = v
			queue_redraw()
	var top: float = 1.0
	var loss: float = 0.0
	var color: Color = MOSS
	var clock: float = 0.0

	func _process(delta: float) -> void:
		if loss > 0.0:
			clock += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.02, 0.95))
		var inner: Vector2 = size - Vector2(2, 2)
		var now: float = clampf(value / top, 0.0, 1.0)
		var after: float = clampf((value - loss) / top, 0.0, 1.0)
		if loss > 0.0 and loss >= value:
			# A killing blow: the bar blinks from end to end.
			draw_rect(Rect2(1, 1, inner.x, inner.y), Color(1.0, 0.45, 0.3, 0.25 + 0.25 * sin(clock * 6.0)))
		if loss > 0.0:
			draw_rect(Rect2(1, 1, inner.x * now, inner.y), Color(1.0, 0.86, 0.55, 0.6 + 0.4 * sin(clock * 6.0)))
		draw_rect(Rect2(1, 1, inner.x * after, inner.y), color)
		draw_rect(Rect2(1, 1, inner.x * after, maxf(1.0, inner.y * 0.35)), Color(1, 1, 1, 0.24))


## Thin gold corners and a glow along the top, like the frame of an old card.
class Frame extends Control:
	var color: Color = GOLD
	var arm: float = 22.0

	func _draw() -> void:
		var faint: Color = Color(color, 0.35)
		for c: Array in [[Vector2.ZERO, 1, 1], [Vector2(size.x, 0), -1, 1], [Vector2(0, size.y), 1, -1], [size, -1, -1]]:
			var at: Vector2 = c[0] + Vector2(c[1], c[2]) * 6.0
			draw_line(at, at + Vector2(c[1] * arm, 0), color, 2.0)
			draw_line(at, at + Vector2(0, c[2] * arm), color, 2.0)
			var d: Vector2 = at + Vector2(c[1], c[2]) * 6.0
			draw_colored_polygon(PackedVector2Array([d + Vector2(0, -3), d + Vector2(3, 0), d + Vector2(0, 3), d + Vector2(-3, 0)]), faint)
		draw_line(Vector2(arm + 14, 6), Vector2(size.x - arm - 14, 6), Color(color, 0.18), 1.0)
		draw_line(Vector2(arm + 14, size.y - 6), Vector2(size.x - arm - 14, size.y - 6), Color(color, 0.18), 1.0)


## A face in the dark, lit from one side. What they wear tells who they are.
class Face extends Control:
	var color: Color = Color.WHITE
	var kind: String = ""

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		draw_rect(Rect2(Vector2.ZERO, size), color.darkened(0.78))
		draw_set_transform((size - Vector2(s, s)) * 0.5, 0.0, Vector2(s, s))
		draw_circle(Vector2(0.5, 0.42), 0.4, Color(color.darkened(0.3), 0.35))
		var cloth: Color = color.darkened(0.12)
		var deep: Color = color.darkened(0.55)
		var skin: Color = Color(0.9, 0.76, 0.64)
		poly([0.06, 1.0, 0.14, 0.76, 0.36, 0.65, 0.64, 0.65, 0.86, 0.76, 0.94, 1.0], cloth)
		poly([0.5, 0.65, 0.64, 0.65, 0.86, 0.76, 0.94, 1.0, 0.5, 1.0], deep)
		if kind == "foe":
			poly([0.3, 0.3, 0.12, 0.04, 0.44, 0.2], cloth)
			poly([0.7, 0.3, 0.88, 0.04, 0.56, 0.2], deep)
			draw_circle(Vector2(0.5, 0.42), 0.24, cloth)
			poly([0.36, 0.56, 0.64, 0.56, 0.5, 0.8], cloth)
			for x: float in [0.4, 0.6]:
				draw_circle(Vector2(x, 0.43), 0.06, Color(1.0, 0.45, 0.15))
				draw_circle(Vector2(x, 0.43), 0.028, Color(1.0, 0.95, 0.7))
			return
		if kind == "rogue":
			poly([0.5, 0.03, 0.8, 0.32, 0.77, 0.7, 0.23, 0.7, 0.2, 0.32], deep)
		draw_circle(Vector2(0.5, 0.42), 0.19, skin)
		poly([0.35, 0.5, 0.65, 0.5, 0.58, 0.67, 0.42, 0.67], skin)
		poly([0.53, 0.23, 0.63, 0.28, 0.69, 0.4, 0.66, 0.54, 0.57, 0.66, 0.53, 0.66], skin.darkened(0.42))
		match kind:
			"rogue":
				poly([0.5, 0.1, 0.71, 0.36, 0.5, 0.33, 0.29, 0.36], cloth)
				poly([0.31, 0.51, 0.69, 0.51, 0.6, 0.69, 0.4, 0.69], deep)
			"sharpshooter":
				poly([0.1, 0.33, 0.3, 0.27, 0.7, 0.27, 0.9, 0.33, 0.7, 0.37, 0.3, 0.37], deep)
				poly([0.3, 0.29, 0.34, 0.1, 0.66, 0.1, 0.7, 0.29], cloth)
			"gunner":
				poly([0.28, 0.37, 0.31, 0.2, 0.5, 0.12, 0.69, 0.2, 0.72, 0.37], Color(0.5, 0.55, 0.55))
				draw_rect(Rect2(0.3, 0.37, 0.4, 0.09), Color(0.08, 0.1, 0.12))
			"medic":
				poly([0.28, 0.33, 0.33, 0.15, 0.67, 0.15, 0.72, 0.33], Color(0.94, 0.94, 0.94))
				draw_rect(Rect2(0.47, 0.17, 0.06, 0.14), Color(0.85, 0.2, 0.18))
				draw_rect(Rect2(0.43, 0.21, 0.14, 0.06), Color(0.85, 0.2, 0.18))
			"juggernaut":
				poly([0.27, 0.62, 0.29, 0.2, 0.5, 0.13, 0.71, 0.2, 0.73, 0.62, 0.5, 0.7], Color(0.55, 0.57, 0.62))
				draw_rect(Rect2(0.33, 0.37, 0.34, 0.06), Color(0.03, 0.03, 0.04))
				draw_rect(Rect2(0.475, 0.43, 0.05, 0.22), Color(0.03, 0.03, 0.04))
			"brawler":
				poly([0.3, 0.34, 0.34, 0.2, 0.5, 0.17, 0.66, 0.2, 0.7, 0.34, 0.5, 0.28], Color(0.16, 0.12, 0.1))
				poly([0.34, 0.5, 0.66, 0.5, 0.6, 0.7, 0.4, 0.7], Color(0.16, 0.12, 0.1))
			"guardian":
				poly([0.28, 0.42, 0.3, 0.2, 0.5, 0.08, 0.7, 0.2, 0.72, 0.42, 0.62, 0.34, 0.38, 0.34], Color(0.58, 0.6, 0.66))
				draw_rect(Rect2(0.475, 0.3, 0.05, 0.2), Color(0.58, 0.6, 0.66))
		if kind != "gunner" and kind != "juggernaut":
			draw_circle(Vector2(0.43, 0.44), 0.024, Color(0.05, 0.04, 0.05))
			draw_circle(Vector2(0.58, 0.44), 0.024, Color(0.05, 0.04, 0.05))

	func poly(n: Array, c: Color) -> void:
		var points: PackedVector2Array = PackedVector2Array()
		for i: int in range(0, n.size(), 2):
			points.append(Vector2(n[i], n[i + 1]))
		draw_colored_polygon(points, c)


static func theme() -> Theme:
	var t: Theme = Theme.new()
	t.default_font_size = BODY
	var serif: SystemFont = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	t.set_constant("line_spacing", "Label", -2)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", serif)
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.03, 0.032, 0.04, 0.98), 10, GOLD.darkened(0.45)))
	t.set_color("font_color", "TooltipLabel", BONE)
	t.set_font_size("font_size", "TooltipLabel", BODY)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", box(EDGE if state == "grabber" else ASH, 3, Color.TRANSPARENT, 4))
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.3), 3, Color.TRANSPARENT, 4))
	return t


static func box(color: Color, pad: int = 12, edge: Color = Color.TRANSPARENT, radius: int = 6) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_content_margin_all(pad)
	s.set_corner_radius_all(radius)
	if edge.a > 0.0:
		s.border_color = edge
		s.set_border_width_all(1)
	return s


static func label(text: String, size: int = BODY, color: Color = BONE, width: float = 0.0) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if width > 0.0:
		l.custom_minimum_size.x = width
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func title(text: String, size: int = TITLE, color: Color = BONE) -> Label:
	var l: Label = label(text, size, color)
	l.theme_type_variation = "Title"
	return l


## One line that ends in dots when there is no room.
static func short_line(text: String, size: int = BODY, color: Color = BONE) -> Label:
	var l: Label = label(text, size, color)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Fills the free space, so that what comes after it sits at the far end.
static func gap() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func button(text: String, action: Callable, size: int = BODY, color: Color = RAISED) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, BONE)
	b.add_theme_color_override("font_disabled_color", DIM)
	paint(b, color, color.lightened(0.16))
	Fx.lift(b)
	b.pressed.connect(action)
	return b


static func paint(b: Button, color: Color, edge: Color) -> void:
	var states: Dictionary = {
		"normal": box(color, 8, edge),
		"hover": box(color.lightened(0.09), 8, GOLD),
		"pressed": box(color.darkened(0.25), 8, GOLD),
		"disabled": box(Color(0.1, 0.105, 0.13), 8, Color(0.17, 0.18, 0.215)),
	}
	for s: String in states:
		states[s].content_margin_left = 14
		states[s].content_margin_right = 14
		b.add_theme_stylebox_override(s, states[s])


## The one thing most players want to do next. At most one look like this per choice.
static func primary(text: String, action: Callable, size: int = LEAD) -> Button:
	var b: Button = button(text, action, size, EMBER)
	b.custom_minimum_size.y = 46
	for s: String in ["normal", "hover"]:
		var style: StyleBoxFlat = b.get_theme_stylebox(s)
		style.shadow_color = Color(0.95, 0.32, 0.14, 0.3 if s == "normal" else 0.55)
		style.shadow_size = 9 if s == "normal" else 16
		style.border_color = Color(1.0, 0.55, 0.35) if s == "normal" else Color(1.0, 0.82, 0.5)
	return b


## Puts any layout inside a button. Clicks go through it to the button.
static func fill(b: Button, content: Control, pad: int = 8) -> void:
	b.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, pad)
	ignore_mouse(content)


static func ignore_mouse(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Node in c.get_children():
		if n is Control:
			ignore_mouse(n)


static func panel(color: Color = PANEL, pad: int = 14, edge: Color = EDGE) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, pad, edge))
	return p


## A small pill with one word in it.
static func chip(text: String, color: Color, kind: String = "", tip: String = "") -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = Color(color, 0.16)
	b.border_color = Color(color, 0.6)
	b.set_border_width_all(1)
	b.set_corner_radius_all(9)
	b.content_margin_left = 8
	b.content_margin_right = 8
	b.content_margin_top = 0
	b.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", b)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.tooltip_text = tip
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE if tip == "" else Control.MOUSE_FILTER_PASS
	var h: HBoxContainer = line(4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if kind != "":
		h.add_child(icon(kind, 11, color))
	h.add_child(label(text, 13, color))
	return p


static func class_chip(archetype: String) -> PanelContainer:
	return chip(archetype.capitalize(), CLASS_COLOR[archetype], CLASS_ICON[archetype])


## A row of chips that wraps.
static func chips(list: Array) -> HFlowContainer:
	var f: HFlowContainer = HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5)
	f.add_theme_constant_override("v_separation", 4)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in list:
		f.add_child(c)
	return f


static func tag_chips(tags: Array) -> HFlowContainer:
	return chips(tags.map(func(t: Array) -> Control: return chip(t[0], TAG_COLOR[t[1]])))


## A panel that touches the edge of the window.
static func bar(pad: int = 10) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, pad, EDGE, 0))
	return p


static func column(space: int = 8) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", space)
	return v


static func line(space: int = 8) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", space)
	return h


static func rule() -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = EDGE
	r.custom_minimum_size.y = 1
	return r


static func icon(kind: String, size: int = 16, color: Color = BONE) -> Icon:
	var i: Icon = Icon.new()
	i.kind = kind
	i.color = color
	i.custom_minimum_size = Vector2(size, size)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## An icon with its number. The tip says what the icon means.
static func stat(kind: String, text: String, color: Color, tip: String, size: int = BODY) -> HBoxContainer:
	var h: HBoxContainer = line(5)
	h.add_child(icon(kind, size, color))
	h.add_child(label(text, size))
	h.tooltip_text = tip
	return h


static func meter(value: float, top: float, height: int, color: Color = MOSS, loss: float = 0.0) -> Meter:
	var m: Meter = Meter.new()
	m.value = value
	m.top = top
	m.loss = loss
	m.color = color
	m.custom_minimum_size.y = height
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


static func health_color(hp: int, max_hp: int) -> Color:
	return MOSS if hp * 2 > max_hp else (GOLD if hp * 4 > max_hp else BLOOD)


## The face of a character or monster in a small frame.
static func portrait(kind: String, color: Color, size: int) -> PanelContainer:
	var p: PanelContainer = panel(Color.BLACK, 2, color.lightened(0.15))
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Face = Face.new()
	f.kind = kind
	f.color = color
	p.add_child(f)
	return p


## The name that fits on a small tag: Hale for Deacon Hale, Brute for Grave Brute.
static func short_name(full_name: String, is_foe: bool = false) -> String:
	var words: PackedStringArray = full_name.trim_prefix("The ").trim_prefix("Sister ").trim_prefix("Deacon ").split(" ")
	return words[words.size() - 1] if is_foe else words[0]


## A small heading right on top of its text, in a box of its own.
## lines: room kept for the text, so that boxes line up from card to card.
static func fact(v: VBoxContainer, kind: String, head: String, text: String, color: Color, width: float, lines: int = 0) -> void:
	var p: PanelContainer = panel(Color(0, 0, 0, 0.26), 7, Color(color, 0.28))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(p)
	var c: VBoxContainer = column(-1)
	p.add_child(c)
	var h: HBoxContainer = line(6)
	h.add_child(icon(kind, 13, color))
	h.add_child(label(head, 15, color))
	c.add_child(h)
	var l: Label = label(text, SMALL, ASH.lightened(0.12), width - 16)
	l.add_theme_constant_override("line_spacing", -4)
	l.custom_minimum_size.y = lines * 18
	c.add_child(l)


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## A panel in the middle of the window, over a darkened background. Returns its column.
static func card(parent: Control, width: float) -> VBoxContainer:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.018, 0.5)
	parent.add_child(shade)
	full(shade)
	var c: CenterContainer = CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	full(c)
	var p: PanelContainer = panel(Color(0.06, 0.063, 0.082, 0.93), 26)
	var style: StyleBoxFlat = p.get_theme_stylebox("panel")
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 34
	c.add_child(p)
	p.add_child(frame(20))
	shade.modulate.a = 0.0
	shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.3)
	Fx.enter(p, 0.05, Vector2(0, 40), 0.45)
	var v: VBoxContainer = column(12)
	v.custom_minimum_size.x = width
	p.add_child(v)
	return v


## Gold corners around a panel. pad: how far they stand outside its content.
static func frame(pad: int, color: Color = GOLD.darkened(0.25)) -> Control:
	var hold: Control = Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Frame = Frame.new()
	f.color = color
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.offset_left = -pad
	f.offset_top = -pad
	f.offset_right = pad
	f.offset_bottom = pad
	return hold


static func clear(n: Node) -> void:
	for c: Node in n.get_children():
		n.remove_child(c)
		c.queue_free()


# --- The table: stone, candles, light ---

static var stone_look: NoiseTexture2D
static var stone_bump: NoiseTexture2D


static func cube(size: Vector3, color: Color) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	m.material_override = mat
	return m


## A cube with worn, uneven stone on all sides.
static func stone(size: Vector3, color: Color) -> MeshInstance3D:
	if stone_look == null:
		var n: FastNoiseLite = FastNoiseLite.new()
		n.seed = 4
		# Cracked slabs: dark where two cells meet, with a grain over it.
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.cellular_jitter = 0.85
		n.frequency = 0.012
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.fractal_gain = 0.42
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
		g.colors = PackedColorArray([Color(0.4, 0.39, 0.4), Color(0.82, 0.81, 0.8), Color(1.0, 0.98, 0.95)])
		stone_look = NoiseTexture2D.new()
		stone_look.seamless = true
		stone_look.noise = n
		stone_look.color_ramp = g
		stone_look.generate_mipmaps = true
		stone_bump = NoiseTexture2D.new()
		stone_bump.seamless = true
		stone_bump.noise = n
		stone_bump.as_normal_map = true
		stone_bump.bump_strength = 7.0
	var m: MeshInstance3D = cube(size, color)
	var mat: StandardMaterial3D = m.material_override
	mat.albedo_texture = stone_look
	mat.normal_enabled = true
	mat.normal_texture = stone_bump
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.16
	mat.emission_enabled = true
	mat.emission = Color.BLACK
	return m


## Color of a slot, and how much it shines by itself.
static func tint(m: MeshInstance3D, color: Color, shine: float = 0.0) -> void:
	var mat: StandardMaterial3D = m.material_override
	mat.albedo_color = color
	mat.emission = Color(color.r * shine, color.g * shine, color.b * shine)


static func flame(parent: Node3D, at: Vector3, power: float = 1.6, reach: float = 6.0, color: Color = Color(1.0, 0.56, 0.24)) -> void:
	var l: OmniLight3D = Fx.Flame.new()
	l.base = power
	l.light_color = color
	l.omni_range = reach
	l.position = at
	parent.add_child(l)


static func candle(parent: Node3D, at: Vector3, tall: float = 0.55) -> void:
	var c: MeshInstance3D = MeshInstance3D.new()
	var wax: CylinderMesh = CylinderMesh.new()
	wax.top_radius = 0.11
	wax.bottom_radius = 0.14
	wax.height = tall
	c.mesh = wax
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.78, 0.64)
	c.material_override = mat
	c.position = at + Vector3(0, tall * 0.5, 0)
	parent.add_child(c)
	var f: MeshInstance3D = MeshInstance3D.new()
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.07
	drop.height = 0.26
	f.mesh = drop
	f.material_override = Fx.glow(Color(1.0, 0.62, 0.24), 5.0)
	f.position = at + Vector3(0, tall + 0.14, 0)
	parent.add_child(f)
	flame(parent, at + Vector3(0, tall + 0.35, 0))


static func stage(parent: Node3D, from: Vector3, to: Vector3, fov: float) -> Camera3D:
	var e: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.016, 0.018, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color(0.62, 0.64, 0.66)
	env.volumetric_fog_ambient_inject = 0.06
	e.environment = env
	parent.add_child(e)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 38, 0)
	moon.light_energy = 0.75
	moon.light_color = Color(0.8, 0.87, 0.97)
	moon.light_volumetric_fog_energy = 0.25
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	parent.add_child(moon)
	var cam: Camera3D = Camera3D.new()
	cam.fov = fov
	parent.add_child(cam)
	cam.look_at_from_position(from, to)
	cam.current = true
	return cam
