extends CharacterBody2D
## Base de Juli y Candy: movimiento lateral, salto e interacción.
## El control (teclado/táctil) NO vive aquí: lo manda un PlayerController o un script.

@export var speed := 260.0
@export var jump_velocity := -560.0
@export var gravity := 1500.0
@export var acceleration := 2600.0

var control_enabled := true
var facing := 1
var input_dir := 0.0

var _jump_requested := false
var _nearby: Array = []
var _highlighted: Area2D = null

@onready var _visual: Node = get_node_or_null("Visual")
@onready var _sensor: Area2D = get_node_or_null("InteractSensor") as Area2D


func _ready() -> void:
	if _sensor:
		_sensor.area_entered.connect(_on_area_entered)
		_sensor.area_exited.connect(_on_area_exited)


func set_input(dir: float, jump: bool) -> void:
	input_dir = dir
	if jump:
		_jump_requested = true


func try_interact() -> void:
	if control_enabled and _highlighted and is_instance_valid(_highlighted):
		_highlighted.interact(self)


func remove_from_play() -> void:
	set_physics_process(false)
	visible = false
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	var dir := input_dir if control_enabled else 0.0
	velocity.x = move_toward(velocity.x, dir * speed, acceleration * delta)
	if _jump_requested and is_on_floor() and control_enabled:
		velocity.y = jump_velocity
	_jump_requested = false
	move_and_slide()
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	if _visual and _visual.has_method("animate"):
		_visual.animate(delta, velocity, is_on_floor(), facing)
	_update_highlight()


func _on_area_entered(area: Area2D) -> void:
	if area.has_method("interact"):
		_nearby.append(area)


func _on_area_exited(area: Area2D) -> void:
	_nearby.erase(area)


func _update_highlight() -> void:
	var best: Area2D = null
	var best_d := INF
	if control_enabled:
		for a in _nearby:
			if not is_instance_valid(a) or not a.enabled:
				continue
			var d := global_position.distance_to(a.global_position)
			if d < best_d:
				best = a
				best_d = d
	if best != _highlighted:
		if _highlighted and is_instance_valid(_highlighted):
			_highlighted.set_highlight(false)
		_highlighted = best
		if best:
			best.set_highlight(true)
