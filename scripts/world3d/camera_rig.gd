extends Node3D
## Cámara en tercera persona: sigue al objetivo con suavidad, gira con yaw/pitch,
## se acerca sola si hay una pared en medio (SpringArm3D).

var target: Node3D
var yaw := 0.0
var pitch := -0.28
var distance := 4.3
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
	_cam.far = 260.0
	_cam.near = 0.1
	_arm.add_child(_cam)
	_cam.make_current()


func look(rel: Vector2) -> void:
	yaw -= rel.x * 0.0055
	pitch = clampf(pitch - rel.y * 0.004, -1.0, 0.32)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 0.4, 2.2, 7.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 0.4, 2.2, 7.5)


func _process(delta: float) -> void:
	yaw -= Input.get_axis("cam_left", "cam_right") * 2.0 * delta
	_arm.spring_length = lerpf(_arm.spring_length, distance, 1.0 - exp(-6.0 * delta))
	if target:
		var goal := target.global_position + Vector3(0, 1.25, 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-14.0 * delta))
	rotation = Vector3(pitch, yaw, 0)


func camera() -> Camera3D:
	return _cam
