extends CharacterBody3D
## Soldado enemigo de cubos (modelo propio, no usa los de Juli ni Candy).
## Armadura morada oscura con detalles magenta y ojos rojos brillantes: se distingue de los personajes buenos.
## kind 0 = espada y casco con cuernos · 1 = lanza y cresta · 2 = capitán (más alto, capa).
## Anima caminar / correr / atacar / apuntar. Colisiona con terreno y bloques. Frente = -Z.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const ARMOR := Color(0.30, 0.20, 0.42)
const ARMOR2 := Color(0.22, 0.14, 0.32)
const ACCENT := Color(0.86, 0.22, 0.45)
const SKIN := Color(0.58, 0.52, 0.64)
const STEEL := Color(0.82, 0.84, 0.92)
const WOOD := Color(0.42, 0.29, 0.18)

var kind := 0
var controlled := false        # true = lo mueve un tween (descenso), sin física
var goal := Vector3.ZERO
var has_goal := false
var run := false
var arrived := false
var face_at := Vector3.ZERO
var has_face := false
var aiming := false
var hostile := true
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _phase := 0.0
var _atk := 0.0
var _t := 0.0
var breaker: Node = null       # survival: permite destruir bloques que estorban en la escena
var _stuck := 0.0
var kin := false               # movimiento cinemático (sin física): nunca se atora
var ground_src: Node = null    # terreno, para seguir el suelo en modo cinemático
var _jump_cd := 0.0


func _ready() -> void:
	add_to_group("enemy3d")
	collision_layer = 4
	collision_mask = 1 | 8
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.9
	cs.shape = cap
	cs.position = Vector3(0, 0.95, 0)
	add_child(cs)
	_build()


func _part(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow: bool = false) -> MeshInstance3D:
	var mat: Material = LP.emissive(col, 3.0, true) if glow else LP.vmat(0.7)
	var b := LP.Builder.new(true)
	b.add(LP.box(size), LP.xf(Vector3.ZERO), col)
	var mi := LP.mesh_instance(b.build(), mat, pos)
	parent.add_child(mi)
	return mi


func _build() -> void:
	var sc := 1.12 if kind == 2 else 1.0
	var root := Node3D.new()
	root.scale = Vector3(sc, sc, sc)
	add_child(root)
	# piernas (pivote en la cadera)
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.18, 0.92, 0)
		root.add_child(leg)
		_part(leg, Vector3(0.3, 0.55, 0.3), Vector3(0, -0.28, 0), ARMOR2)
		_part(leg, Vector3(0.34, 0.4, 0.4), Vector3(0, -0.72, -0.03), ARMOR)
		_legs.append(leg)
	# torso, peto y hombreras
	_part(root, Vector3(0.82, 0.85, 0.46), Vector3(0, 1.32, 0), ARMOR)
	_part(root, Vector3(0.92, 0.52, 0.56), Vector3(0, 1.42, 0), ACCENT.darkened(0.25))
	_part(root, Vector3(0.3, 0.3, 0.06), Vector3(0, 1.45, -0.3), ACCENT, true)
	_part(root, Vector3(0.86, 0.18, 0.5), Vector3(0, 0.95, 0), ARMOR2)
	for sx in [-1.0, 1.0]:
		_part(root, Vector3(0.38, 0.24, 0.56), Vector3(sx * 0.62, 1.76, 0), ACCENT.darkened(0.1))
	# cabeza y casco
	_part(root, Vector3(0.5, 0.5, 0.5), Vector3(0, 2.0, 0), SKIN)
	_part(root, Vector3(0.6, 0.26, 0.6), Vector3(0, 2.3, 0), ARMOR)
	_part(root, Vector3(0.6, 0.3, 0.12), Vector3(0, 2.05, -0.26), ARMOR2)
	for sx in [-1.0, 1.0]:
		_part(root, Vector3(0.14, 0.07, 0.03), Vector3(sx * 0.13, 2.04, -0.33), Color(1.0, 0.15, 0.2), true)
	if kind == 0:
		for sx in [-1.0, 1.0]:
			_part(root, Vector3(0.12, 0.34, 0.12), Vector3(sx * 0.34, 2.52, 0), STEEL)
			_part(root, Vector3(0.12, 0.12, 0.12), Vector3(sx * 0.4, 2.72, 0), STEEL)
	else:
		_part(root, Vector3(0.12, 0.34, 0.56), Vector3(0, 2.55, 0), ACCENT)
	if kind == 2:
		_part(root, Vector3(0.8, 1.2, 0.08), Vector3(0, 1.3, 0.3), ACCENT.darkened(0.35))
	# brazos (pivote en el hombro); el derecho lleva el arma
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.58, 1.72, 0)
		root.add_child(arm)
		_part(arm, Vector3(0.26, 0.5, 0.26), Vector3(0, -0.28, 0), ARMOR)
		_part(arm, Vector3(0.28, 0.4, 0.28), Vector3(0, -0.68, 0), SKIN.darkened(0.2))
		_arms.append(arm)
	var hand: Node3D = _arms[1]
	if kind == 1:
		_part(hand, Vector3(0.07, 2.1, 0.07), Vector3(0, -0.7, -0.15), WOOD)
		_part(hand, Vector3(0.16, 0.4, 0.16), Vector3(0, 0.5, -0.15), STEEL)
		_part(hand, Vector3(0.3, 0.08, 0.1), Vector3(0, 0.3, -0.15), ACCENT)
	else:
		_part(hand, Vector3(0.1, 0.95, 0.06), Vector3(0, -1.1, -0.15), STEEL)
		_part(hand, Vector3(0.36, 0.08, 0.12), Vector3(0, -0.66, -0.15), ACCENT)
		_part(hand, Vector3(0.08, 0.24, 0.08), Vector3(0, -0.5, -0.15), WOOD)


func go_to(p: Vector3, running: bool) -> void:
	goal = p
	has_goal = true
	run = running
	arrived = false


func face(p: Vector3) -> void:
	face_at = p
	has_face = true


func attack() -> void:
	_atk = 1.0


func _physics_process(delta: float) -> void:
	_t += delta
	var moving := false
	if not controlled:
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		else:
			velocity.y = 0.0
		var hv := Vector3.ZERO
		if has_goal and not arrived:
			var to := goal - global_position
			to.y = 0.0
			if to.length() < 0.35:
				arrived = true
			else:
				var d := to.normalized()
				hv = d * (5.2 if run else 2.6)
				rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-12.0 * delta))
				moving = true
		velocity.x = hv.x
		velocity.z = hv.z
		_jump_cd = maxf(0.0, _jump_cd - delta)
		move_and_slide()
		if moving:
			_obstacles(delta, hv)
		else:
			_stuck = 0.0
		if not moving and has_face:
			var f := face_at - global_position
			if Vector2(f.x, f.z).length() > 0.1:
				rotation.y = lerp_angle(rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-8.0 * delta))
	elif kin and has_goal and not arrived:
		var to2 := goal - global_position
		to2.y = 0.0
		if to2.length() < 0.35:
			arrived = true
		else:
			var d2 := to2.normalized()
			var np := global_position + d2 * (5.2 if run else 2.6) * delta
			if ground_src != null:
				var gy := float(ground_src.column_top(floori(np.x), floori(np.z))) + 0.05
				np.y = lerpf(global_position.y, gy, 1.0 - exp(-14.0 * delta))
			global_position = np
			rotation.y = lerp_angle(rotation.y, atan2(-d2.x, -d2.z), 1.0 - exp(-12.0 * delta))
			moving = true
	elif kin and has_face:
		var f2 := face_at - global_position
		if Vector2(f2.x, f2.z).length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-f2.x, -f2.z), 1.0 - exp(-8.0 * delta))
	_animate(delta, moving)


## Si algo le cierra el paso: salta; si sigue atorado, rompe el bloque; como último recurso sube de un empujón.
func _obstacles(delta: float, hv: Vector3) -> void:
	var blocked := false
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if absf(n.y) < 0.4:
			blocked = true
	var slow := Vector2(velocity.x, velocity.z).length() < Vector2(hv.x, hv.z).length() * 0.4
	if blocked and slow:
		_stuck += delta
		if is_on_floor() and _jump_cd <= 0.0:
			velocity.y = 7.6
			_jump_cd = 0.6
	else:
		_stuck = maxf(0.0, _stuck - delta * 2.0)
	var d := Vector3(hv.x, 0, hv.z).normalized()
	if _stuck > 1.3 and breaker != null:
		_break_front(d)
		_stuck = 0.8
	if _stuck > 2.6:
		global_position += Vector3(0, 1.3, 0) + d * 0.9
		_stuck = 0.0


func _break_front(d: Vector3) -> void:
	for hgt in [0.4, 1.4, 2.2]:
		var q := global_position + d * 0.75 + Vector3(0, hgt, 0)
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		if breaker.blocks.has_block(c):
			breaker._burst(Vector3(c) + Vector3(0.5, 0.5, 0.5), Color(0.6, 0.45, 0.3))
			breaker.blocks.remove_block(c)
			attack()
			return


func _animate(delta: float, moving: bool) -> void:
	_atk = maxf(0.0, _atk - delta * 2.4)
	var amp := 0.9 if run else 0.55
	if moving:
		_phase += delta * (11.0 if run else 6.5)
		_legs[0].rotation.x = sin(_phase) * amp
		_legs[1].rotation.x = -sin(_phase) * amp
		_arms[0].rotation.x = -sin(_phase) * amp * 0.8
		_arms[1].rotation.x = sin(_phase) * amp * 0.5
	else:
		for l in _legs:
			l.rotation.x = lerpf(l.rotation.x, 0.0, 1.0 - exp(-10.0 * delta))
		_arms[0].rotation.x = lerpf(_arms[0].rotation.x, 0.1 + sin(_t * 2.0) * 0.03, 1.0 - exp(-10.0 * delta))
		var tgt := -1.5 if aiming else (0.1 + sin(_t * 2.0) * 0.03)
		_arms[1].rotation.x = lerpf(_arms[1].rotation.x, tgt, 1.0 - exp(-10.0 * delta))
	if _atk > 0.0:
		_arms[1].rotation.x = -2.4 + (1.0 - _atk) * 3.0
