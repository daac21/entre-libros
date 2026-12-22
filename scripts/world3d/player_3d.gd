extends CharacterBody3D
## Juli controlable en 3D: caminar, correr, saltar, girar con la cámara e interactuar.

const Juli3D := preload("res://scripts/world3d/juli_3d.gd")

@export var walk_speed := 3.2
@export var run_speed := 5.8
@export var jump_velocity := 6.3
@export var gravity := 17.0

var control_enabled := true
var cam_rig: Node3D
var touch: Node
var model: Node3D
var running := false
var swim := false           # nadando (agua profunda)
var water_y := -0.5
var flying := false         # modo creativo
var fly_mul := 1.0
var auto_jump := true      # sube solo los escalones de 1 bloque (se puede desactivar)
var speed_mods := {}      # multiplicadores de velocidad (agua, hambre...)
var jump_scale := 1.0
var _highlighted: Node = null


func _ready() -> void:
	add_to_group("player3d")
	collision_layer = 2
	collision_mask = 1 | 8   # 8 = hojas y arbustos de bloques: son sólidos
	if not InputMap.has_action("fly_down"):
		InputMap.add_action("fly_down")
		var ek := InputEventKey.new()
		ek.physical_keycode = KEY_C
		InputMap.action_add_event("fly_down", ek)
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.35
	cs.shape = cap
	cs.position = Vector3(0, 0.68, 0)
	add_child(cs)
	model = Juli3D.new()
	add_child(model)


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	var from_touch := false
	if control_enabled:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if touch and touch.move_vector.length() > input.length():
			input = touch.move_vector
			from_touch = true
	var yaw: float = cam_rig.yaw if cam_rig else 0.0
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y))
	var speed := 0.0
	if input.length() > 0.1:
		dir = dir.normalized()
		if from_touch:
			running = bool(touch.run_on)
			speed = run_speed if running else walk_speed
		else:
			running = Input.is_action_pressed("run")
			speed = run_speed if running else walk_speed
	else:
		running = false
	var sm := 1.0
	for mk in speed_mods.keys():
		sm *= float(speed_mods[mk])
	speed *= sm
	if swim and not flying:
		speed *= 0.7
	if flying:
		speed *= fly_mul * 1.6
	var accel := 22.0 if speed > 0.0 else 18.0
	velocity.x = move_toward(velocity.x, dir.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, accel * delta)
	if flying:
		var vy := 0.0
		if control_enabled:
			if Input.is_action_pressed("jump"):
				vy += 1.0
			if Input.is_action_pressed("fly_down"):
				vy -= 1.0
		velocity.y = move_toward(velocity.y, vy * 6.0 * fly_mul, 40.0 * delta)
	elif swim:
		var vy2 := clampf((water_y - 0.8 - global_position.y) * 3.0, -1.2, 1.5)
		if control_enabled:
			if Input.is_action_pressed("jump"):
				vy2 = 2.6
			elif Input.is_action_pressed("fly_down"):
				vy2 = -2.6
		velocity.y = move_toward(velocity.y, vy2, 14.0 * delta)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	elif control_enabled and not flying and not swim and Input.is_action_just_pressed("jump"):
		# contra una pared (p. ej. dentro de un hoyo) el salto es más fuerte para poder salir
		velocity.y = jump_velocity * jump_scale * (1.45 if is_on_wall() else 1.0)
	if not flying and not swim and auto_jump and (touch == null or touch.auto_jump) and control_enabled and is_on_floor() and speed > 0.0 and dir.length() > 0.1:
		var stp := dir.normalized() * 0.45
		if test_move(global_transform, stp) and not test_move(global_transform.translated(Vector3(0, 1.1, 0)), stp):
			velocity.y = jump_velocity * 0.95
	move_and_slide()
	if speed > 0.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-13.0 * delta))
	model.animate(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor(), velocity.y, running)
	_update_interaction()


func _update_interaction() -> void:
	var best: Node = null
	var best_d := INF
	if control_enabled:
		for n in get_tree().get_nodes_in_group("interactable3d"):
			if not n.enabled:
				continue
			var d := global_position.distance_to(n.global_position)
			if d < n.radius and d < best_d:
				best = n
				best_d = d
	if best != _highlighted:
		if _highlighted and is_instance_valid(_highlighted):
			_highlighted.set_highlight(false)
		_highlighted = best
		if best:
			best.set_highlight(true)
	if best and Input.is_action_just_pressed("interact"):
		var to: Vector3 = best.global_position - global_position
		if Vector2(to.x, to.z).length() > 0.3:
			model.rotation.y = atan2(-to.x, -to.z)   # Juli se voltea hacia lo que examina
		best.interact(self)
