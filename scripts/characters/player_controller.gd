extends Node
## Lee las acciones (teclado o botones táctiles) y se las pasa al personaje.

@export var character_path: NodePath

var character: Node


func _ready() -> void:
	character = get_node_or_null(character_path)


func _physics_process(_delta: float) -> void:
	if character == null:
		return
	if not character.control_enabled:
		character.set_input(0.0, false)
		return
	character.set_input(
		Input.get_axis("move_left", "move_right"),
		Input.is_action_just_pressed("jump"))
	if Input.is_action_just_pressed("interact"):
		character.try_interact()
