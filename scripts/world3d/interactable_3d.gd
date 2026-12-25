extends Node3D
## Objeto 3D con el que se puede interactuar. Muestra "prompt" cuando Juli está cerca.
signal interacted(by)

@export var prompt_text := "Examinar"
@export var radius := 2.4
@export var prompt_height := 1.6

var enabled := true
var show_label := true
var _label: Label3D


func _ready() -> void:
	add_to_group("interactable3d")
	_label = Label3D.new()
	_label.text = prompt_text
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.0042
	_label.font_size = 56
	_label.outline_size = 14
	_label.modulate = Color(1.0, 0.94, 0.65)
	_label.outline_modulate = Color(0.1, 0.05, 0.15)
	_label.position = Vector3(0, prompt_height, 0)
	_label.visible = false
	add_child(_label)


func interact(by: Node) -> void:
	if enabled:
		interacted.emit(by)


func set_prompt(t: String) -> void:
	prompt_text = t
	if _label:
		_label.text = t


func set_highlight(on: bool) -> void:
	if _label:
		_label.visible = on and enabled and show_label
