extends Node3D
## Juli en 3D (procedural, low poly estilizado). Fiel a la hoja de referencia:
## cabello largo ondulado vino→magenta con fleco, ojos grandes café, playera negra,
## jeans con dobladillo, tenis blancos con detalle azul marino, muñequeras negras.
## Frente = -Z. Origen en los pies. animate() mueve brazos, piernas, pelo y parpadeo.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const ModelGLB := preload("res://scripts/world3d/model_glb.gd")
const GearDB := preload("res://scripts/world3d/gear_db.gd")

const SKIN := Color(0.93, 0.72, 0.58)
const HAIR := Color(0.24, 0.045, 0.11)
const HAIR_TIP := Color(0.44, 0.08, 0.26)
const SHIRT := Color(0.07, 0.07, 0.09)
const JEANS := Color(0.16, 0.28, 0.55)
const JEANS_LIGHT := Color(0.32, 0.46, 0.72)
const SHOE := Color(0.97, 0.97, 0.95)
const NAVY := Color(0.10, 0.14, 0.36)
const EYE := Color(0.20, 0.10, 0.07)

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _hair: Node3D
var _head: Node3D
var _eyes: Array[Node3D] = []
var _body: Node3D
var _t := 0.0
var _walk := 0.0
var _blink := 0.0
var _next_blink := 2.5
var _squash := 0.0
var _was_air := false
var _armor_nodes: Array = []


var _glb: Dictionary = {}
var _glb_idle := 0.0


func _ready() -> void:
	_glb = ModelGLB.attach(self, "res://assets/models/juli")
	if _glb.is_empty():
		_build()


func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rim: float = 0.25) -> MeshInstance3D:
	var b := LP.Builder.new(false)
	b.add(mesh, Transform3D.IDENTITY, color)
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.7, rim), pos)
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _build() -> void:
	_body = _pivot(self, Vector3.ZERO)
	# --- piernas (pivote en la cadera)
	for side in [-1.0, 1.0]:
		var leg := _pivot(_body, Vector3(side * 0.095, 0.60, 0))
		_part(leg, LP.capsule(0.085, 0.58, 14, 5), JEANS, Vector3(0, -0.27, 0))
		_part(leg, LP.cyl(0.098, 0.098, 0.07, 14), JEANS_LIGHT, Vector3(0, -0.46, 0))      # dobladillo
		_part(leg, LP.sphere(0.11, 14, 7), SHOE, Vector3(0, -0.54, -0.04), Vector3.ZERO, Vector3(0.95, 0.62, 1.55))
		_part(leg, LP.sphere(0.045, 8, 4), NAVY, Vector3(side * -0.02, -0.52, -0.1), Vector3.ZERO, Vector3(1.0, 0.5, 1.6))
		_part(leg, LP.sphere(0.035, 8, 4), JEANS_LIGHT, Vector3(side * 0.03, -0.2, -0.075), Vector3.ZERO, Vector3(1, 1.5, 0.3))  # rotura
		_legs.append(leg)
	# --- torso y cinturón
	_part(_body, LP.capsule(0.175, 0.42, 16, 6), SHIRT, Vector3(0, 0.84, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
	_part(_body, LP.cyl(0.18, 0.18, 0.04, 16), Color(0.30, 0.2, 0.12), Vector3(0, 0.66, 0))
	for side in [-1.0, 1.0]:
		# --- brazos
		var arm := _pivot(_body, Vector3(side * 0.205, 1.0, 0))
		_part(arm, LP.sphere(0.075, 12, 6), SHIRT, Vector3(0, -0.02, 0))
		_part(arm, LP.capsule(0.052, 0.34, 10, 4), SKIN, Vector3(0, -0.2, 0))
		_part(arm, LP.cyl(0.06, 0.06, 0.05, 10), SHIRT, Vector3(0, -0.34, 0))                # muñequera
		_part(arm, LP.sphere(0.06, 10, 5), SKIN, Vector3(0, -0.4, 0))
		_arms.append(arm)
	# --- cabeza
	_head = _pivot(_body, Vector3(0, 1.17, 0))
	_part(_head, LP.sphere(0.31, 22, 11), SKIN, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.97, 0.98))
	_part(_head, LP.sphere(0.05, 8, 4), SKIN.darkened(0.04), Vector3(0, -0.03, -0.3), Vector3.ZERO, Vector3(0.8, 0.7, 0.8))  # nariz
	for side in [-1.0, 1.0]:
		var eye := _pivot(_head, Vector3(side * 0.115, 0.0, -0.275))
		_part(eye, LP.sphere(0.062, 14, 7), EYE, Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1.15, 0.5), 0.0)
		_part(eye, LP.sphere(0.021, 8, 4), Color.WHITE, Vector3(side * -0.012, 0.028, -0.026), Vector3.ZERO, Vector3.ONE, 0.0)
		_part(eye, LP.sphere(0.011, 6, 3), Color.WHITE, Vector3(side * 0.02, -0.018, -0.028), Vector3.ZERO, Vector3.ONE, 0.0)
		_eyes.append(eye)
		_part(_head, LP.capsule(0.008, 0.11, 6, 2), Color(0.12, 0.06, 0.05), Vector3(side * 0.115, 0.075, -0.28), Vector3(0, 0, 90 + side * 8))  # párpado/pestaña
		_part(_head, LP.capsule(0.011, 0.1, 6, 2), HAIR.darkened(0.2), Vector3(side * 0.115, 0.135, -0.27), Vector3(0, 0, 90 - side * 10))        # ceja
		_part(_head, LP.sphere(0.05, 8, 4), Color(0.98, 0.55, 0.52), Vector3(side * 0.19, -0.075, -0.235), Vector3.ZERO, Vector3(1, 0.65, 0.35), 0.0)  # rubor
		_part(_head, LP.sphere(0.045, 8, 4), SKIN, Vector3(side * 0.3, -0.01, 0.0), Vector3.ZERO, Vector3(0.5, 1, 0.8))                              # oreja
		_part(_head, LP.sphere(0.014, 6, 3), Color(0.95, 0.8, 0.3), Vector3(side * 0.31, -0.06, 0.0))                                                # arete
	_part(_head, LP.capsule(0.012, 0.075, 6, 2), Color(0.55, 0.2, 0.2), Vector3(0, -0.125, -0.285), Vector3(0, 0, 90))          # sonrisa
	_part(_head, LP.capsule(0.01, 0.04, 6, 2), Color(0.55, 0.2, 0.2), Vector3(-0.045, -0.115, -0.283), Vector3(0, 0, 60))
	_part(_head, LP.capsule(0.01, 0.04, 6, 2), Color(0.55, 0.2, 0.2), Vector3(0.045, -0.115, -0.283), Vector3(0, 0, 120))
	# --- cabello: casco, fleco y mechones laterales
	_part(_head, LP.sphere(0.335, 22, 11), HAIR, Vector3(0, 0.035, 0.045), Vector3.ZERO, Vector3(1.0, 0.98, 1.0))
	for i in 7:
		var u := float(i) / 6.0 - 0.5
		_part(_head, LP.sphere(0.095, 10, 5), HAIR.lightened(0.05 * float(i % 2)), Vector3(u * 0.5, 0.2 - absf(u) * 0.12, -0.245), Vector3(0, 0, -u * 55), Vector3(1.0, 1.35, 0.55))
	for side in [-1.0, 1.0]:
		_part(_head, LP.capsule(0.042, 0.4, 10, 4), HAIR, Vector3(side * 0.275, -0.15, -0.07), Vector3(0, 0, side * 5))
		_part(_head, LP.capsule(0.03, 0.26, 8, 3), HAIR_TIP.darkened(0.1), Vector3(side * 0.272, -0.31, -0.08), Vector3(0, 0, side * 7))
	# --- cabello largo ondulado (se balancea): capas anchas y planas + mechones
	_hair = _pivot(_head, Vector3(0, 0.12, 0.2))
	_part(_hair, LP.sphere(0.3, 18, 9), HAIR, Vector3(0, -0.1, 0.0), Vector3.ZERO, Vector3(0.9, 1.2, 0.6), 0.15)
	_part(_hair, LP.sphere(0.28, 16, 8), HAIR.lerp(HAIR_TIP, 0.15), Vector3(0, -0.34, 0.03), Vector3.ZERO, Vector3(0.85, 1.25, 0.5), 0.15)
	_part(_hair, LP.sphere(0.24, 16, 8), HAIR.lerp(HAIR_TIP, 0.4), Vector3(0, -0.56, 0.05), Vector3.ZERO, Vector3(0.8, 1.1, 0.45), 0.15)
	for k in 5:
		var x := -0.16 + float(k) * 0.08
		var tilt := 8.0 if k % 2 == 0 else -8.0
		_part(_hair, LP.capsule(0.05, 0.34, 8, 3), HAIR.lerp(HAIR_TIP, 0.6 + 0.1 * float(k % 2)), Vector3(x, -0.74 - 0.03 * float(k % 3), 0.08), Vector3(0, 0, tilt), Vector3(1, 1, 0.8), 0.15)


func _ap(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	_armor_nodes.append(_part(parent, mesh, color, pos, rot, scl, 0.45))


## Viste las piezas de armadura equipadas (slot -> id), en colores pastel según el material.
func set_armor(eq: Dictionary) -> void:
	for n in _armor_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_armor_nodes.clear()
	if _body == null:
		return
	for slot in eq.keys():
		var id := str(eq[slot])
		if not GearDB.is_gear(id):
			continue
		var m := GearDB.main_color(id)
		var a := GearDB.accent_color(id)
		var rich := GearDB.tier_of(id) == "diamante"
		match str(slot):
			"casco":
				_ap(_head, LP.sphere(0.345, 18, 8), m, Vector3(0, 0.16, 0.04), Vector3.ZERO, Vector3(1.0, 0.62, 1.02))
				_ap(_head, LP.cyl(0.335, 0.335, 0.035, 18), a, Vector3(0, 0.16, 0.04))
				_ap(_head, LP.sphere(0.065, 8, 4), a, Vector3(0, 0.38 if rich else 0.33, 0.04))
				if rich:
					_ap(_head, LP.cone(0.04, 0.14, 5), a.lightened(0.15), Vector3(0, 0.46, 0.04))
			"peto":
				_ap(_body, LP.capsule(0.195, 0.40, 16, 6), m, Vector3(0, 0.84, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.88))
				_ap(_body, LP.cyl(0.205, 0.205, 0.05, 16), a, Vector3(0, 0.67, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.88))
				_ap(_body, LP.sphere(0.045, 8, 4), a, Vector3(0, 0.93, -0.17))
				for sd in [-1.0, 1.0]:
					_ap(_body, LP.sphere(0.095, 10, 5), a, Vector3(float(sd) * 0.215, 1.03, 0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
					_ap(_body, LP.sphere(0.085, 10, 5), m, Vector3(float(sd) * 0.215, 1.0, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
			"pantalones":
				for leg in _legs:
					_ap(leg, LP.capsule(0.108, 0.36, 12, 5), m, Vector3(0, -0.16, 0))
					_ap(leg, LP.sphere(0.065, 8, 4), a, Vector3(0, -0.3, -0.08))
			"botas":
				for leg in _legs:
					_ap(leg, LP.sphere(0.128, 12, 6), m, Vector3(0, -0.54, -0.04), Vector3.ZERO, Vector3(1.0, 0.72, 1.6))
					_ap(leg, LP.cyl(0.108, 0.118, 0.13, 12), a, Vector3(0, -0.42, 0))


func animate(delta: float, speed: float, on_floor: bool, vy: float, running: bool) -> void:
	if not _glb.is_empty():
		_glb_idle = _glb_idle + delta if (speed < 0.15 and on_floor) else 0.0
		ModelGLB.drive(_glb, speed, on_floor, vy, running, _glb_idle)
		return
	_t += delta
	var moving := speed > 0.25 and on_floor
	if moving:
		_walk += delta * (speed * (2.6 if running else 3.2))
	var swing := 0.0
	var arm_amp := 0.0
	if moving:
		swing = sin(_walk) * (0.85 if running else 0.55)
		arm_amp = swing * 0.9
	var lean := 0.12 if (moving and running) else 0.0
	_body.rotation.x = lerp_angle(_body.rotation.x, -lean, 1.0 - exp(-10.0 * delta))
	var bob := (absf(sin(_walk)) * 0.05) if moving else (sin(_t * 2.0) * 0.008)
	if not on_floor:
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, -0.7 if vy > 0.0 else -0.3, 1.0 - exp(-14.0 * delta))
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, 0.5 if vy > 0.0 else 0.2, 1.0 - exp(-14.0 * delta))
		for i in 2:
			_arms[i].rotation.x = lerpf(_arms[i].rotation.x, -2.4 if vy > 0.0 else -1.4, 1.0 - exp(-12.0 * delta))
			_arms[i].rotation.z = lerpf(_arms[i].rotation.z, (0.5 if i == 1 else -0.5), 1.0 - exp(-12.0 * delta))
	else:
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, swing, 1.0 - exp(-18.0 * delta))
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -swing, 1.0 - exp(-18.0 * delta))
		_arms[0].rotation.x = lerpf(_arms[0].rotation.x, -arm_amp, 1.0 - exp(-18.0 * delta))
		_arms[1].rotation.x = lerpf(_arms[1].rotation.x, arm_amp, 1.0 - exp(-18.0 * delta))
		_arms[0].rotation.z = lerpf(_arms[0].rotation.z, 0.05, 1.0 - exp(-10.0 * delta))
		_arms[1].rotation.z = lerpf(_arms[1].rotation.z, -0.05, 1.0 - exp(-10.0 * delta))
	# aterrizaje: pequeño "squash"
	if _was_air and on_floor:
		_squash = 1.0
	_was_air = not on_floor
	_squash = maxf(0.0, _squash - delta * 5.0)
	_body.scale = Vector3(1.0 + _squash * 0.06, 1.0 - _squash * 0.08, 1.0 + _squash * 0.06)
	_body.position.y = bob
	# cabello y cabeza
	var sway := sin(_t * 2.2) * 0.04 + (0.28 + sin(_walk * 2.0) * 0.06 if moving else 0.0) * (1.4 if running else 1.0)
	if not on_floor:
		sway = 0.4 if vy < 0.0 else 0.15
	_hair.rotation.x = lerpf(_hair.rotation.x, sway, 1.0 - exp(-8.0 * delta))
	_hair.rotation.z = sin(_t * 1.7) * 0.03
	_head.rotation.z = sin(_t * 1.3) * 0.02
	# parpadeo
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.2, 4.8)
	_blink = maxf(0.0, _blink - delta)
	for e in _eyes:
		e.scale.y = 0.12 if _blink > 0.0 else 1.0
