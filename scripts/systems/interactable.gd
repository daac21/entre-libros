extends Area2D
## Base de todo objeto con el que se puede interactuar (libros, cofres, puertas, NPCs).
## Las subclases usan _on_ready() en vez de _ready().

signal interacted(by)

@export var prompt_text := "Interactuar"
@export var enabled := true : set = set_enabled

var _label: Label


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	_label = Label.new()
	_label.text = prompt_text
	_label.custom_minimum_size = Vector2(240, 0)
	_label.position = Vector2(-120, -170)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.z_index = 20
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	_label.visible = false
	add_child(_label)
	_on_ready()


func _on_ready() -> void:
	pass


func interact(by: Node) -> void:
	if enabled:
		interacted.emit(by)


func set_highlight(on: bool) -> void:
	if _label:
		_label.visible = on and enabled


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled and _label:
		_label.visible = false
