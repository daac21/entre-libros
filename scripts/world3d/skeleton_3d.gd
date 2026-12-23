extends CharacterBody3D
## Esqueleto guardián de la ruta de Candy. Persigue a Juli, ataca cuerpo a cuerpo y se puede
## derrotar con espada/hacha (combat_3d.melee_hit), flechas (Arrow llama a hurt) o a puñetazos.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const Interactable := preload("res://scripts/world3d/interactable_3d.gd")
const BONE := Color(0.86, 0.83, 0.74)
const BONE2 := Color(0.66, 0.62, 0.54)
const RUST := Color(0.5, 0.36, 0.26)

var s: Node
var player: CharacterBody3D
var home := Vector3.ZERO
var hp := 8.0
var dmg := 2.0
var big := false
var leash := 16.0
var sight := 15.0
var speed := 3.1
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _root: Node3D
var _phase := 0.0
var _atk := 0.0            # animación de golpe
var _wind := 0.0           # cuenta atrás del golpe
var _cool := 0.0
var _kb := Vector3.ZERO
var _fist_cd := 0.0
var _t := randf() * 10.0
var _pulse := 0.0
var _dead := false


func setup(surv: Node, pl: CharacterBody3D, at: Vector3, is_big: bool) -> void:
	s = surv
	player = pl
	home = at
	big = is_big
	if big:
		hp = 26.0
		dmg = 3.5
		speed = 3.4
	global_position = at
	collision_layer = 4
	collision_mask = 0
	add_to_group("skeleton3d")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.9
	cs.shape = cap
	cs.position = Vector3(0, 0.95, 0) * (1.3 if big else 1.0)
	add_child(cs)
	_build()
	var ia := Interactable.new()
	ia.radius = 3.4
	ia.prompt_height = 2.9 if big else 2.4
	ia.set_prompt("Atacar")
	add_child(ia)
	ia.interacted.connect(_on_interact)


func _part(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow: bool = false) -> void:
	var mat: Material = LP.emissive(col, 3.0, true) if glow else LP.vmat(0.9)
	var b := LP.Builder.new(true)
	b.add(LP.box(size), LP.xf(Vector3.ZERO), col)
	parent.add_child(LP.mesh_instance(b.build(), mat, pos))


func _build() -> void:
	_root = Node3D.new()
	var sc := 1.3 if big else 1.0
	_root.scale = Vector3(sc, sc, sc)
	add_child(_root)
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.17, 0.92, 0)
		_root.add_child(leg)
		_part(leg, Vector3(0.12, 0.85, 0.12), Vector3(0, -0.45, 0), BONE)
		_part(leg, Vector3(0.2, 0.1, 0.3), Vector3(0, -0.9, -0.06), BONE2)
		_legs.append(leg)
	_part(_root, Vector3(0.5, 0.18, 0.28), Vector3(0, 0.98, 0), BONE2)         # pelvis
	_part(_root, Vector3(0.1, 0.6, 0.1), Vector3(0, 1.38, 0.04), BONE)         # columna
	for i in range(4):
		_part(_root, Vector3(0.58 - float(i) * 0.05, 0.07, 0.3), Vector3(0, 1.3 + float(i) * 0.14, -0.02), BONE)
	_part(_root, Vector3(0.62, 0.08, 0.14), Vector3(0, 1.74, 0), BONE2)        # clavículas
	_part(_root, Vector3(0.42, 0.42, 0.42), Vector3(0, 2.0, 0), BONE)          # cráneo
	_part(_root, Vector3(0.3, 0.12, 0.34), Vector3(0, 1.74, -0.02), BONE2)      # mandíbula
	for sx in [-1.0, 1.0]:
		_part(_root, Vector3(0.11, 0.11, 0.04), Vector3(sx * 0.11, 2.03, -0.22), Color(0.3, 0.9, 1.0), true)
	if big:
		_part(_root, Vector3(0.5, 0.14, 0.5), Vector3(0, 2.27, 0), RUST)       # corona/casco
		for sx in [-1.0, 1.0]:
			_part(_root, Vector3(0.16, 0.3, 0.16), Vector3(sx * 0.3, 2.42, 0), RUST)
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.36, 1.72, 0)
		_root.add_child(arm)
		_part(arm, Vector3(0.1, 0.8, 0.1), Vector3(0, -0.4, 0), BONE)
		_arms.append(arm)
	var hand: Node3D = _arms[1]
	_part(hand, Vector3(0.09, 0.9, 0.05), Vector3(0, -1.05, -0.12), RUST)       # espada oxidada
	_part(hand, Vector3(0.3, 0.07, 0.1), Vector3(0, -0.62, -0.12), Color(0.35, 0.25, 0.18))


func _on_interact(_by: Node) -> void:
	var cb = s.get("combat")
	if cb != null and cb.melee_ready():
		cb.melee_hit(self)
		return
	if _fist_cd <= 0.0:
		_fist_cd = 0.7
		s.swing = 1.0
		hurt(1.0, player)
		if hp > 0.0 and randf() < 0.25:
			s._toast("Con una espada o un hacha harías más daño")


func hurt(amount: float, _from: Node) -> void:
	if _dead:
		return
	hp -= amount
	_pulse = 1.0
	var away := global_position - player.global_position
	away.y = 0.0
	if away.length() > 0.01:
		_kb = away.normalized() * (3.0 if not big else 1.6)
	s._burst(global_position + Vector3(0, 1.4, 0), Color(0.9, 0.88, 0.78))
	_wind = 0.0
	if hp <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	for i in range(1 + randi() % 2 + (2 if big else 0)):
		s._spawn_drop("hueso", global_position + Vector3(randf_range(-0.4, 0.4), 0.6, randf_range(-0.4, 0.4)))
	s._burst(global_position + Vector3(0, 1.0, 0), Color(0.8, 0.9, 1.0))
	s._toast("Capitán esqueleto derrotado" if big else "Esqueleto derrotado")
	queue_free()


func _ground(x: float, z: float) -> float:
	return float(s.terrain.column_top(floori(x), floori(z))) + 0.02


func _physics_process(delta: float) -> void:
	if _dead or player == null or not is_visible_in_tree():
		return
	_t += delta
	_cool = maxf(0.0, _cool - delta)
	_fist_cd = maxf(0.0, _fist_cd - delta)
	_pulse = maxf(0.0, _pulse - delta * 4.0)
	var sc := (1.3 if big else 1.0)
	_root.scale = Vector3(sc, sc, sc) * (1.0 + 0.12 * _pulse)
	var pp: Vector3 = player.global_position
	var to := pp - global_position
	to.y = 0.0
	var dist := to.length()
	var moving := false
	var mv := Vector3.ZERO
	if _kb.length() > 0.1:
		mv = _kb
		_kb = _kb.lerp(Vector3.ZERO, clampf(delta * 6.0, 0.0, 1.0))
	elif dist < 60.0:
		var home_d := Vector2(global_position.x - home.x, global_position.z - home.z).length()
		var chase := dist < sight and home_d < leash and absf(pp.y - global_position.y) < 7.0
		if chase and dist > 1.5:
			mv = to.normalized() * speed
			moving = true
		elif not chase and home_d > 2.0:
			var back := home - global_position
			back.y = 0.0
			mv = back.normalized() * speed * 0.7
			moving = true
		if dist > 0.1 and (chase or moving):
			var d := to.normalized() if chase else mv.normalized()
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
		# ataque
		if chase and dist <= 1.9 and _cool <= 0.0 and _wind <= 0.0:
			_wind = 0.45
			_cool = 1.3
			_atk = 1.0
		if _wind > 0.0:
			_wind -= delta
			if _wind <= 0.0 and dist <= 2.3 and absf(pp.y - global_position.y) < 2.2:
				var hl = s.get("health")
				if hl != null:
					hl.damage(dmg)
	if mv.length() > 0.01:
		var np := global_position + mv * delta
		var gy := _ground(np.x, np.z)
		# no se lanza a grietas ni escala paredes
		if absf(gy - global_position.y) < 1.6:
			np.y = lerpf(global_position.y, gy, 1.0 - exp(-14.0 * delta))
			global_position = np
		else:
			moving = false
	else:
		global_position.y = lerpf(global_position.y, _ground(global_position.x, global_position.z), 1.0 - exp(-10.0 * delta))
	_animate(delta, moving)


func _animate(delta: float, moving: bool) -> void:
	_atk = maxf(0.0, _atk - delta * 2.0)
	if moving:
		_phase += delta * 7.0
		_legs[0].rotation.x = sin(_phase) * 0.6
		_legs[1].rotation.x = -sin(_phase) * 0.6
		_arms[0].rotation.x = -sin(_phase) * 0.5
		_arms[1].rotation.x = sin(_phase) * 0.3
	else:
		for l in _legs:
			l.rotation.x = lerpf(l.rotation.x, 0.0, 1.0 - exp(-10.0 * delta))
		_arms[0].rotation.x = lerpf(_arms[0].rotation.x, 0.05 + sin(_t * 1.7) * 0.04, 1.0 - exp(-10.0 * delta))
		_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 0.05 + sin(_t * 1.7) * 0.04, 1.0 - exp(-10.0 * delta))
	if _atk > 0.0:
		_arms[1].rotation.x = -2.5 + (1.0 - _atk) * 3.2
