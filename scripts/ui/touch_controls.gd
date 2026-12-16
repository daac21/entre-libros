extends CanvasLayer
## Botones táctiles en pantalla. Disparan las mismas acciones que el teclado
## (move_left, move_right, jump, interact). Multitáctil real con TouchScreenButton.

const SIZE := 120

var _buttons := {}


func _ready() -> void:
	layer = 10
	_add("move_left", "<")
	_add("move_right", ">")
	_add("jump", "SALTAR")
	_add("interact", "ACCIÓN")
	get_viewport().size_changed.connect(_layout)
	_layout()


func _make_texture(alpha: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, alpha), Color(1, 1, 1, alpha), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = SIZE
	tex.height = SIZE
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _add(action: String, text: String) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = _make_texture(0.25)
	b.texture_pressed = _make_texture(0.55)
	b.action = action
	b.passby_press = true
	var shape := CircleShape2D.new()
	shape.radius = SIZE / 2.0
	b.shape = shape
	var l := Label.new()
	l.text = text
	l.size = Vector2(SIZE, SIZE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 40 if text.length() < 3 else 20)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	b.add_child(l)
	add_child(b)
	_buttons[action] = b


func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	var m := 36.0
	var y := s.y - SIZE - m
	_buttons["move_left"].position = Vector2(m, y)
	_buttons["move_right"].position = Vector2(m + SIZE + 24.0, y)
	_buttons["jump"].position = Vector2(s.x - m - SIZE, y)
	_buttons["interact"].position = Vector2(s.x - m - SIZE * 2.0 - 24.0, y)
