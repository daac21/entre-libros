extends Node3D
## Cámara en tercera persona: sigue al objetivo con suavidad, gira con yaw/pitch,
## se acerca sola si hay una pared en medio (SpringArm3D).

var target: Node3D
var yaw := 0.0
var pitch := -0.28
var distance := 4.3
var first_person := false
var eye_height := 1.5
var _tp_pitch := -0.28
var _arm: SpringArm3D
var _cam: Camera3D


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.margin = 0.2
	var s := SphereShape3D.new()
	s.radius = 0.22
	_arm.shape = s
	_arm.collision_mask = 1
	add_child(_arm)
	_cam = Camera3D.new()
	_cam.fov = 64.0
	_cam.far = 1100.0
	_cam.near = 0.1
	_arm.add_child(_cam)
	_cam.make_current()


var sens := 1.0
var fov_bonus := 0.0


func set_fov_bonus(v: float) -> void:
	fov_bonus = v
	_cam.fov = (84.0 if first_person else 64.0) + v


func look(rel: Vector2) -> void:
	rel = rel * sens
	yaw -= rel.x * 0.0055
	if first_person:
		pitch = clampf(pitch - rel.y * 0.004, -1.553, 1.553)   # ±89°: cielo y suelo
	else:
		pitch = clampf(pitch - rel.y * 0.004, -1.0, 0.32)


func set_first_person(v: bool) -> void:
	if v == first_person:
		return
	first_person = v
	if v:
		_tp_pitch = pitch
		pitch = 0.0
		_cam.near = 0.04
		_cam.fov = 84.0 + fov_bonus
		_arm.spring_length = 0.0
	else:
		pitch = clampf(_tp_pitch, -1.0, 0.32)
		_cam.near = 0.1
		_cam.fov = 64.0 + fov_bonus


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 0.4, 2.2, 7.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 0.4, 2.2, 7.5)


func _process(delta: float) -> void:
	yaw -= Input.get_axis("cam_left", "cam_right") * 2.0 * delta
	if first_person:
		_arm.spring_length = 0.0
		if target:
			global_position = target.global_position + Vector3(0, eye_height, 0)
		rotation = Vector3(pitch, yaw, 0)
		return
	_arm.spring_length = lerpf(_arm.spring_length, distance, 1.0 - exp(-6.0 * delta))
	if target:
		var goal := target.global_position + Vector3(0, 1.25, 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-14.0 * delta))
	rotation = Vector3(pitch, yaw, 0)


func camera() -> Camera3D:
	return _cam
