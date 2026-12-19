extends CharacterBody3D
## Candy acompañando a Juli: la sigue con naturalidad, corre si se aleja, salta, y no atraviesa
## objetos (colisiona con el mundo, no con Juli). Si se queda muy lejos, reaparece cerca de ella.

const Candy3D := preload("res://scripts/world3d/candy_3d.gd")

var leader: CharacterBody3D
var model: Node3D
var gravity := 17.0
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _running := false
var stay := false          # true = Candy espera donde está


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 0.6
	cs.shape = cap
	cs.position = Vector3(0, 0.32, 0)
	add_child(cs)
	model = Candy3D.new()
	add_child(model)


func set_stay(v: bool) -> void:
	stay = v
	velocity.x = 0.0
	velocity.z = 0.0


func _stay_step(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()
	var lp := leader.global_position
	var tl := lp - global_position
	tl.y = 0.0
	if tl.length() > 0.5 and tl.length() < 14.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-tl.x, -tl.z), 1.0 - exp(-6.0 * delta))
	_rescue(lp)
	model.animate(delta, 0.0, is_on_floor(), velocity.y, false)


## Si cae al foso de lava (o al vacío), vuelve junto a Juli.
func _rescue(lp: Vector3) -> void:
	var m := maxf(absf(global_position.x), absf(global_position.z))
	if global_position.y < -6.0 or (m > 28.0 and m < 43.0 and global_position.y < -1.2):
		global_position = lp + Vector3(0.9, 0.4, 1.2)
		velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if leader == null:
		return
	if stay:
		_stay_step(delta)
		return
	var lp := leader.global_position
	var to_leader := lp - global_position
	to_leader.y = 0.0
	var dist := to_leader.length()
	# punto de espera: detrás-izquierda de Juli
	var lead_yaw: float = leader.model.rotation.y
	var behind := Basis(Vector3.UP, lead_yaw) * Vector3(0.9, 0, 1.4)
	var goal := lp + behind
	var l_in := _inside(lp)
	var c_in := _inside(global_position)
	if l_in and not c_in:
		goal = Vector3(0.0, 0.0, 2.0) if absf(global_position.x) < 2.0 else Vector3(0.0, 0.0, 4.6)
		if global_position.z < 4.8 and absf(global_position.x) > 1.2:
			goal = Vector3(0.0, 0.0, 4.6)
	elif l_in and c_in:
		goal.x = clampf(goal.x, -3.0, 3.0)
		goal.z = clampf(goal.z, -2.5, 2.6)
	elif c_in and not l_in:
		goal = Vector3(0.0, 0.0, 4.6)
	var to_goal := goal - global_position
	to_goal.y = 0.0
	var gd := to_goal.length()
	var speed := 0.0
	if (dist > 2.0 or l_in != c_in) and gd > 0.25:
		_running = dist > 4.0
		speed = 6.2 if _running else 3.2
		if dist > 7.5:
			speed = 7.5
	else:
		_running = false
	var dir := to_goal.normalized() if speed > 0.0 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, dir.x * speed, 24.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 24.0 * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif speed > 0.0 and _stuck_t > 0.35:
		velocity.y = 5.4  # salta obstáculos bajos
		_stuck_t = 0.0
	move_and_slide()
	# ¿atorada?
	if speed > 0.0 and global_position.distance_to(_last_pos) < 0.02:
		_stuck_t += delta
	else:
		_stuck_t = maxf(0.0, _stuck_t - delta)
	_last_pos = global_position
	_rescue(lp)
	if dist > 16.0 or global_position.y < -6.0:
		global_position = lp + behind + Vector3(0, 0.3, 0)
		velocity = Vector3.ZERO
	# orientación: hacia donde corre; si está quieta, mira a Juli
	var face := dir if speed > 0.0 else (to_leader.normalized() if dist > 0.3 else Vector3.ZERO)
	if face.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-10.0 * delta))
	model.animate(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor(), velocity.y, _running)


static func _inside(p: Vector3) -> bool:
	return absf(p.x) < 3.3 and p.z > -2.9 and p.z < 3.0
