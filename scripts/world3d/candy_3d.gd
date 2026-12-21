extends Node3D
## Candy en 3D (procedural): cachorra café y crema con orejas oscuras caídas, mancha en los ojos,
## hocico crema, pañuelo morado con huellita (referencia: hoja de Candy). Frente = -Z.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const ModelGLB := preload("res://scripts/world3d/model_glb.gd")

const BROWN := Color(0.44, 0.25, 0.14)
const CREAM := Color(0.97, 0.90, 0.76)
const EAR := Color(0.23, 0.11, 0.07)
const PURPLE := Color(0.45, 0.25, 0.68)
const NOSE := Color(0.08, 0.06, 0.06)

var _legs: Array[Node3D] = []     # 0 delantera izq, 1 delantera der, 2 trasera izq, 3 trasera der
var _ears: Array[Node3D] = []
var _tail: Node3D
var _head: Node3D
var _body: Node3D
var _tongue: MeshInstance3D
var _eyes: Array[Node3D] = []
var _t := 0.0
var _walk := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _idle := 0.0
var _sit := 0.0


var _glb: Dictionary = {}
var _glb_idle := 0.0


func _ready() -> void:
	_glb = ModelGLB.attach(self, "res://assets/models/candy")
	if _glb.is_empty():
		_build()


func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rim: float = 0.3) -> MeshInstance3D:
	var b := LP.Builder.new(false)
	b.add(mesh, Transform3D.IDENTITY, color)
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.8, rim), pos)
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
	# cuerpo y vientre
	_part(_body, LP.sphere(0.23, 16, 8), BROWN, Vector3(0, 0.36, 0.02), Vector3.ZERO, Vector3(0.92, 0.88, 1.4))
	_part(_body, LP.sphere(0.2, 14, 7), CREAM, Vector3(0, 0.29, -0.06), Vector3.ZERO, Vector3(0.88, 0.62, 1.3))
	_part(_body, LP.sphere(0.12, 10, 5), CREAM, Vector3(0, 0.4, -0.27), Vector3.ZERO, Vector3(0.9, 1.1, 0.8))  # pecho
	for p in [Vector3(0.14, 0.48, 0.12), Vector3(-0.1, 0.5, 0.2), Vector3(0.05, 0.45, -0.05)]:
		_part(_body, LP.sphere(0.05, 8, 4), BROWN.darkened(0.2), p, Vector3.ZERO, Vector3(1, 0.5, 1))        # manchas
	# patas
	var lp := [Vector3(-0.115, 0.22, -0.2), Vector3(0.115, 0.22, -0.2), Vector3(-0.115, 0.22, 0.2), Vector3(0.115, 0.22, 0.2)]
	for p in lp:
		var leg := _pivot(_body, p)
		_part(leg, LP.capsule(0.058, 0.24, 10, 4), CREAM.darkened(0.04), Vector3(0, -0.1, 0))
		_part(leg, LP.sphere(0.07, 10, 5), Color.WHITE, Vector3(0, -0.2, -0.015), Vector3.ZERO, Vector3(1, 0.7, 1.25))
		_legs.append(leg)
	# cola
	_tail = _pivot(_body, Vector3(0, 0.44, 0.3))
	_part(_tail, LP.capsule(0.04, 0.26, 8, 3), BROWN, Vector3(0, 0.1, 0.05), Vector3(-35, 0, 0))
	_part(_tail, LP.sphere(0.05, 8, 4), CREAM, Vector3(0, 0.22, 0.14), Vector3.ZERO, Vector3(1, 1.2, 1))
	# cabeza
	_head = _pivot(_body, Vector3(0, 0.55, -0.3))
	_part(_head, LP.sphere(0.215, 20, 10), CREAM, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.96, 0.98))
	for side in [-1.0, 1.0]:
		_part(_head, LP.sphere(0.1, 12, 6), BROWN, Vector3(side * 0.115, 0.045, -0.13), Vector3.ZERO, Vector3(1, 1.05, 0.7))      # mancha del ojo
		var eye := _pivot(_head, Vector3(side * 0.098, 0.03, -0.185))
		_part(eye, LP.sphere(0.047, 12, 6), Color(0.14, 0.07, 0.05), Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.1, 0.6), 0.0)
		_part(eye, LP.sphere(0.016, 8, 4), Color.WHITE, Vector3(side * -0.01, 0.02, -0.025), Vector3.ZERO, Vector3.ONE, 0.0)
		_eyes.append(eye)
		_part(_head, LP.capsule(0.009, 0.05, 6, 2), Color(0.8, 0.55, 0.3), Vector3(side * 0.098, 0.1, -0.19), Vector3(0, 0, 90 - side * 15))  # ceja
		# orejas caídas (pivote en la parte alta de la cabeza)
		var ear := _pivot(_head, Vector3(side * 0.17, 0.12, -0.01))
		_part(ear, LP.capsule(0.07, 0.3, 10, 4), EAR, Vector3(side * 0.03, -0.12, 0.0), Vector3(0, 0, side * 14), Vector3(0.6, 1.0, 1.0))
		_ears.append(ear)
	_part(_head, LP.sphere(0.075, 10, 5), CREAM, Vector3(0, -0.015, -0.205), Vector3.ZERO, Vector3(0.3, 0.2, 0.2))  # franja blanca
	_part(_head, LP.sphere(0.115, 14, 7), CREAM.lightened(0.05), Vector3(0, -0.06, -0.2), Vector3.ZERO, Vector3(0.95, 0.78, 1.0))  # hocico
	_part(_head, LP.sphere(0.04, 10, 5), NOSE, Vector3(0, -0.03, -0.3), Vector3.ZERO, Vector3(1.2, 0.85, 0.9))
	_part(_head, LP.capsule(0.007, 0.07, 6, 2), Color(0.35, 0.15, 0.12), Vector3(0, -0.105, -0.285), Vector3(90, 0, 0))
	_tongue = _part(_head, LP.sphere(0.035, 8, 4), Color(0.95, 0.45, 0.5), Vector3(0, -0.14, -0.27), Vector3.ZERO, Vector3(0.9, 0.5, 1.4), 0.0)
	_tongue.visible = false
	# pañuelo morado con huellita
	_part(_body, LP.cyl(0.14, 0.15, 0.07, 14), PURPLE, Vector3(0, 0.5, -0.24), Vector3(65, 0, 0))
	_part(_body, LP.prism(Vector3(0.24, 0.2, 0.03), 0.5), PURPLE, Vector3(0, 0.37, -0.35), Vector3(-10, 0, 180))
	_part(_body, LP.sphere(0.018, 8, 4), Color.WHITE, Vector3(0, 0.37, -0.368), Vector3.ZERO, Vector3(1.3, 1, 0.3), 0.0)


func animate(delta: float, speed: float, on_floor: bool, vy: float, running: bool) -> void:
	if not _glb.is_empty():
		_glb_idle = _glb_idle + delta if (speed < 0.15 and on_floor) else 0.0
		ModelGLB.drive(_glb, speed, on_floor, vy, running, _glb_idle)
		return
	_t += delta
	var moving := speed > 0.2 and on_floor
	if moving:
		_walk += delta * (speed * 3.0 + 4.0)
	var swing := sin(_walk) * (0.8 if running else 0.5) if moving else 0.0
	var k := 1.0 - exp(-16.0 * delta)
	if not on_floor:
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, -0.9, k)
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -0.9, k)
		_legs[2].rotation.x = lerpf(_legs[2].rotation.x, 0.8, k)
		_legs[3].rotation.x = lerpf(_legs[3].rotation.x, 0.8, k)
	else:
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, swing, k)
		_legs[3].rotation.x = lerpf(_legs[3].rotation.x, swing, k)
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -swing, k)
		_legs[2].rotation.x = lerpf(_legs[2].rotation.x, -swing, k)
	# se sienta si lleva un rato quieta
	_idle = _idle + delta if (speed < 0.15 and on_floor) else 0.0
	_sit = lerpf(_sit, 1.0 if _idle > 2.2 else 0.0, 1.0 - exp(-5.0 * delta))
	if _sit > 0.02:
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, -0.5 * _sit, k)
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -0.5 * _sit, k)
		_legs[2].rotation.x = lerpf(_legs[2].rotation.x, -1.25 * _sit, k)
		_legs[3].rotation.x = lerpf(_legs[3].rotation.x, -1.25 * _sit, k)
	_body.position.y = (absf(sin(_walk)) * 0.045) if moving else (sin(_t * 2.4) * 0.006 - 0.06 * _sit)
	_body.rotation.x = lerp_angle(_body.rotation.x, (-0.08 if running else 0.0) + 0.5 * _sit, k)
	# cola y orejas
	_tail.rotation.z = sin(_t * (16.0 if moving else (9.0 if _sit > 0.5 else 7.0))) * 0.55
	_tail.rotation.x = -0.2 if moving else 0.1
	for i in 2:
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, (0.5 + sin(_walk * 2.0) * 0.25) if moving else sin(_t * 1.5) * 0.04, k)
	_head.rotation.x = sin(_t * 1.1) * 0.03 + (-0.1 if moving else 0.0)
	_tongue.visible = moving and running
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.13
		_next_blink = randf_range(2.5, 5.0)
	_blink = maxf(0.0, _blink - delta)
	for e in _eyes:
		e.scale.y = 0.12 if _blink > 0.0 else 1.0
