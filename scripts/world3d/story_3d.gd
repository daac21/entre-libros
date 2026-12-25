extends Node
## Aventura de Candy (SOLO desde PROBAR JUEGO, nunca automática).
## Entrega 1: estado guardado + cinemática de la llegada de la nave (modelo de cubos, luces, propulsores,
## sonido procedural). Siguientes entregas: enemigos, secuestro, cofre y mapa.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const Enemy := preload("res://scripts/world3d/enemy_3d.gd")
const BW := preload("res://scripts/world3d/block_world.gd")
const Map := preload("res://scripts/world3d/map_3d.gd")

# Dirección en que se llevaron a Candy (la nave voló hacia +x / -z = noreste)
const KIDNAP_DIR := Vector2(140.0, -160.0)
const CHEST_SPOTS := [Vector2i(-3, 8), Vector2i(3, 8), Vector2i(-6, 6), Vector2i(6, 6), Vector2i(0, 10), Vector2i(-8, 9), Vector2i(8, 9)]

# Estado de la aventura (se guarda)
const NONE := 0           # evento no iniciado
const PLAYING := 1        # evento en reproducción
const CANDY_TAKEN := 2    # Candy secuestrada
const CHEST_READY := 3    # cofre disponible
const MAP_GOT := 4        # mapa obtenido
const RESCUE := 5         # aventura de rescate iniciada
const RESCUED := 6        # Candy rescatada

var s: Node
var state := NONE
var home_pos := Vector3.ZERO      # punto de referencia permanente de la casa
var home_set := false
var running := false

var ship: Node3D
var ramp: Node3D
var lights_blink: Array = []
var thrusters: Array = []
var hum: AudioStreamPlayer3D
var cam: Camera3D
var cam_on := false
var cam_pos := Vector3.ZERO
var cam_target := Vector3.ZERO
var _prev_cam: Camera3D
var enemies: Array = []
var carrier: Node3D
var carrying := false
var _scared := false
var _kid_applied := false
var _t := 0.0
var _lift := 0.0
var cam_follow: Node3D = null      # si existe, la cámara apunta a este nodo
var _shake := 0.0
var _mark_t := 0.0
var _rescuing := false
var bars: CanvasLayer
var chest_cell := Vector3i.ZERO
var chest_set := false
var map_ui: Node
var _farewell := false
var _play_t := 0.0
var _fw_abort := false
var _fw_t := 0.0
var _held := false
var _fig: Node3D
var _sub: Label
var _voice: AudioStreamPlayer
var _voice_wav: AudioStreamWAV


const FILE := "user://entre_paginas_story.json"


func setup(surv: Node) -> void:
	s = surv
	_load_file()
	map_ui = Map.new()
	map_ui.name = "Map3D"
	add_child(map_ui)
	map_ui.setup(self)


## La historia tiene su propio archivo de guardado (también funciona dentro de PROBAR JUEGO).
func _save_file() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(export()))
		f.close()


func _load_file() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) == TYPE_DICTIONARY:
		import_data(d)


func _set_state(v: int) -> void:
	state = v
	_save_file()


## Candy secuestrada: sigue existiendo (modelo y datos), pero no está en el mundo ni te sigue.
func _apply_kidnap() -> void:
	var c = s.level.get("candy")
	if c == null:
		return
	var gone := state >= CANDY_TAKEN and state != RESCUED
	c.visible = not gone
	c.set_physics_process(not gone)
	c.process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	_kid_applied = true


func reset_adventure() -> void:
	if running:
		return
	_set_state(NONE)
	var c = s.level.get("candy")
	if c != null:
		c.process_mode = Node.PROCESS_MODE_INHERIT
		c.visible = true
		c.set_physics_process(true)
		c.global_position = s.player.global_position + Vector3(1.2, 0.5, 1.2)
		c.set_stay(false)
		c.rotation.z = 0.0
	s._toast("Aventura reiniciada: Candy volvió")


func export() -> Dictionary:
	var st := state
	if st == PLAYING:
		st = NONE        # si se cierra en mitad de la escena, no queda a medias
	return {"state": st, "home": [home_pos.x, home_pos.y, home_pos.z], "home_set": home_set,
		"chest": [chest_cell.x, chest_cell.y, chest_cell.z], "chest_set": chest_set}


func import_data(d: Dictionary) -> void:
	state = int(d.get("state", NONE))
	var h: Array = d.get("home", [0.0, 0.0, 0.0])
	home_pos = Vector3(float(h[0]), float(h[1]), float(h[2]))
	home_set = bool(d.get("home_set", false))
	var c: Array = d.get("chest", [0, 0, 0])
	chest_cell = Vector3i(int(c[0]), int(c[1]), int(c[2]))
	chest_set = bool(d.get("chest_set", false))


## Punto de la casa registrado una sola vez (no depende de dónde esté Juli ni de que la casa cambie).
func register_home() -> void:
	if home_set:
		return
	var y: int = s.terrain.column_top(0, 0)
	home_pos = Vector3(-0.5, float(y), -0.5)
	home_set = true


func _process(delta: float) -> void:
	_t += delta
	_auto_tick(delta)
	if not running:
		_story_tick()
	if not _kid_applied and not running and s.level.get("candy") != null:
		_apply_kidnap()
	if carrying and carrier != null and is_instance_valid(carrier):
		var c: Node3D = s.level.candy
		c.global_position = carrier.global_position + carrier.global_transform.basis * Vector3(0.25, 1.35, -0.5)
		c.rotation.y = carrier.rotation.y
		c.rotation.z = sin(_t * 20.0) * 0.3
	elif _scared and s.level.get("candy") != null:
		s.level.candy.rotation.z = sin(_t * 26.0) * 0.12
	if running and not _rescuing and not _farewell and _t - _mark_t > 22.0:
		_rescue()
	if _held and _fig != null and is_instance_valid(_fig) and s.level.get("candy") != null:
		var hc: Node3D = s.level.candy
		hc.global_position = _fig.global_transform * Vector3(0.0, 1.55, -0.6)
		hc.rotation.y = _fig.rotation.y
		hc.rotation.z = sin(_t * 12.0) * 0.1
	if _farewell and not _fw_abort and _t - _fw_t > 80.0:
		_abort_farewell()
	if cam_follow != null and is_instance_valid(cam_follow):
		cam_target = cam_follow.global_position + Vector3(0, 1.1, 0)
	_shake = maxf(0.0, _shake - delta * 0.9)
	if cam_on and cam != null:
		# si árboles u otras cosas tapan la toma, la cámara sube hasta ver el objetivo
		var want := 0.0
		var space := cam.get_world_3d().direct_space_state
		var lifts: Array = [0.0] if _farewell else [0.0, 3.0, 6.0, 9.0, 12.0, 15.0]
		for lift in lifts:
			var q := PhysicsRayQueryParameters3D.create(cam_target, cam_pos + Vector3(0, lift, 0), 1 | 8)
			want = lift
			if space.intersect_ray(q).is_empty():
				break
		_lift = lerpf(_lift, want, 0.06)
		cam.global_position = cam_pos + Vector3(sin(_t * 0.7) * 0.05 + randf_range(-_shake, _shake) * 0.4, _lift + cos(_t * 0.9) * 0.04 + randf_range(-_shake, _shake) * 0.4, randf_range(-_shake, _shake) * 0.4)
		cam.look_at(cam_target, Vector3.UP)
	for l in lights_blink:
		if is_instance_valid(l["node"]):
			var on := fmod(_t * l["rate"] + l["ph"], 1.0) < 0.5
			l["node"].visible = on


# ---------------------------------------------------------------- inicio automático
## Tras 1 minuto jugando en el mundo 3D empieza solo la captura de Candy.
func _auto_tick(delta: float) -> void:
	if state != NONE or running or s == null or s.player == null or s.level == null:
		return
	if s.level.get("candy") == null or not s.player.control_enabled or s.panel_open or s.level._busy:
		return
	_play_t += delta
	if _play_t >= 60.0:
		_play_t = 0.0
		register_home()
		_arrival()


# ---------------------------------------------------------------- inicio manual
func start() -> void:
	if running:
		return
	if not s.test_mode:
		s._toast("Solo desde PROBAR JUEGO")
		return
	if state != NONE:
		s._toast("La aventura ya comenzó (usa Reiniciar aventura)")
		return
	if not s.player.control_enabled or s.panel_open or s.level._busy:
		return
	register_home()
	await _arrival()


func _arrival() -> void:
	running = true
	_set_state(PLAYING)
	# bloquear controles y cambiar de cámara
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	s.level._busy = true
	_prev_cam = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 600.0
	s.level.add_child(cam)
	cam_pos = s.player.global_position + Vector3(10, 3.5, 14)
	cam_target = s.player.global_position + Vector3(0, 8, -30)
	cam.global_position = cam_pos
	cam.make_current()
	cam_on = true
	_lift = 0.0
	var hover := home_pos + Vector3(0, 21, 0)
	_build_ship(hover + Vector3(-170, 60, -150))
	var rl := OmniLight3D.new()
	rl.light_color = Color(1.0, 0.2, 0.3)
	rl.light_energy = 4.0
	rl.omni_range = 28.0
	rl.position = Vector3(0, -3.0, 0)
	ship.add_child(rl)
	_make_bars()
	_mark_t = _t
	_rescuing = false
	var w = s.weather
	# 1) el cielo se oscurece
	var tw0 := create_tween()
	tw0.tween_property(w, "cinematic", 0.9, 3.0)
	await get_tree().create_timer(2.0).timeout
	_mark_t = _t
	# 2) la nave aparece a lo lejos y se acerca
	var tw1 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw1.tween_property(ship, "global_position", hover + Vector3(0, 4, 0), 9.0)
	tw1.tween_property(self, "cam_target", hover, 9.0)
	await tw1.finished
	_mark_t = _t
	# 3) cámara en órbita mientras desciende y se posiciona sobre la casa
	var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(ship, "global_position", hover, 3.5)
	tw2.tween_property(self, "cam_pos", home_pos + Vector3(-16, 9, 16), 3.5)
	tw2.tween_property(self, "cam_target", hover + Vector3(0, -3, 0), 3.5)
	await tw2.finished
	_mark_t = _t
	# 4) se abre la compuerta y la luz baja hacia la casa
	var tw3 := create_tween().set_parallel(true)
	tw3.tween_property(ramp, "rotation_degrees:x", -62.0, 1.6)
	tw3.tween_property(self, "cam_pos", home_pos + Vector3(8, 2.0, 12), 3.0)
	tw3.tween_property(self, "cam_target", hover + Vector3(0, -6, 0), 3.0)
	await tw3.finished
	_mark_t = _t
	# 5) los enemigos descienden por la compuerta
	var candy = s.level.candy
	s.level.candy.set_stay(true)
	enemies = _spawn_enemies()
	await _descend(enemies)
	_mark_t = _t
	# 6) corren hacia Candy y la rodean con las armas en alto
	var cp: Vector3 = candy.global_position
	for i in enemies.size():
		var e: Node3D = enemies[i]
		var ang := float(i) / float(enemies.size()) * TAU + 0.5
		e.go_to(cp + Vector3(cos(ang) * 2.3, 0, sin(ang) * 2.3), true)
		e.face(cp)
	var tw_r := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_r.tween_property(self, "cam_pos", cp + Vector3(7, 3.0, 8), 3.0)
	tw_r.tween_property(self, "cam_target", cp + Vector3(0, 1.0, 0), 3.0)
	var guard := 0.0
	while guard < 9.0 and not _all_arrived():
		await get_tree().create_timer(0.2).timeout
		guard += 0.2
	for e2 in enemies:
		e2.aiming = true
		e2.face(cp)
	_mark_t = _t
	# 7) Candy reacciona con miedo: tiembla, retrocede de un salto y gimotea
	var tw_f := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_f.tween_property(self, "cam_pos", cp + Vector3(1.6, 0.7, 2.2), 1.6)
	tw_f.tween_property(cam, "fov", 42.0, 1.6)
	tw_f.tween_property(self, "cam_target", cp + Vector3(0, 0.6, 0), 1.6)
	_whimper(candy)
	candy.velocity.y = 4.5
	_scared = true
	await get_tree().create_timer(0.9).timeout
	_whimper(candy)
	for e3 in enemies:
		e3.attack()
	await get_tree().create_timer(1.3).timeout
	_mark_t = _t
	# 8) los enemigos cierran el círculo y el capitán la atrapa
	for i in enemies.size():
		var e4: Node3D = enemies[i]
		var ang2 := float(i) / float(enemies.size()) * TAU + 0.5
		e4.go_to(cp + Vector3(cos(ang2) * 0.9, 0, sin(ang2) * 0.9), false)
	var tw_g := create_tween().set_parallel(true)
	tw_g.tween_property(self, "cam_pos", cp + Vector3(4.5, 2.2, 5.5), 2.0)
	await get_tree().create_timer(1.6).timeout
	carrier = enemies[3]
	_shake = 0.5
	candy.set_physics_process(false)
	carrying = true
	_whimper(candy)
	await get_tree().create_timer(0.8).timeout
	_mark_t = _t
	# 9) se la llevan corriendo hacia la nave, que se coloca sobre ellos
	cam.fov = 62.0
	var spot := cp + Vector3(0, 0, -9)
	var tgt_ship := Vector3(spot.x, hover.y, spot.z - 2.0)
	var tw_s := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_s.tween_property(ship, "global_position", tgt_ship, 3.5)
	tw_s.tween_property(self, "cam_pos", cp + Vector3(10, 3.5, 6), 3.5)
	tw_s.tween_property(self, "cam_target", spot + Vector3(0, 2.0, 0), 3.5)
	for i in enemies.size():
		var e5: Node3D = enemies[i]
		var off := Vector3(float(i) * 0.9 - 1.3, 0, 0.0)
		e5.aiming = false
		e5.go_to(Vector3(spot.x, _ground(spot.x, spot.z), spot.z) + off, true)
	guard = 0.0
	while guard < 8.0 and not _all_arrived():
		await get_tree().create_timer(0.2).timeout
		guard += 0.2
	if tw_s.is_running():
		await tw_s.finished
	_mark_t = _t
	# 10) el haz de luz los sube a la nave con Candy
	var gate := ship.global_position + Vector3(0, -2.6, 0)
	var tw_b := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for e6 in enemies:
		e6.controlled = true
		e6.kin = false
		e6.go_to(e6.global_position, false)
		tw_b.tween_property(e6, "global_position", gate, 3.2)
	tw_b.tween_property(self, "cam_pos", spot + Vector3(5, 0.8, 7), 3.2)
	cam_follow = enemies[3]
	await tw_b.finished
	cam_follow = null
	cam_target = gate
	for e7 in enemies:
		_poof(e7.global_position)
		e7.queue_free()
	enemies.clear()
	carrying = false
	carrier = null
	_scared = false
	candy.visible = false
	_poof(gate)
	_mark_t = _t
	# 11) se cierra la compuerta y la nave despega hasta perderse en el cielo
	var tw4 := create_tween()
	tw4.tween_property(ramp, "rotation_degrees:x", 0.0, 1.0)
	await tw4.finished
	var away := ship.global_position + Vector3(140, 100, -160)
	var tw5 := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw5.tween_property(ship, "global_position", away, 6.5)
	tw5.tween_property(self, "cam_target", away, 6.5)
	await tw5.finished
	if ship != null:
		ship.queue_free()
		ship = null
	await _chest_scene()
	_end()


## Si la escena se traba (error o espera que nunca llega), se completa sola: se va la nave y aparece el cofre.
func _rescue() -> void:
	_rescuing = true
	cam_follow = null
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	carrying = false
	carrier = null
	_scared = false
	var c = s.level.get("candy")
	if c != null:
		c.visible = false
	if ship != null:
		ship.queue_free()
		ship = null
	chest_set = false
	_spawn_chest(true)
	_mark_t = _t
	_end()


func _make_bars() -> void:
	bars = CanvasLayer.new()
	bars.layer = 20
	add_child(bars)
	var top := ColorRect.new()
	top.color = Color(0, 0, 0, 1)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(top)
	var bot := ColorRect.new()
	bot.color = Color(0, 0, 0, 1)
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = 0
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(bot)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(top, "offset_bottom", 110.0, 1.2)
	tw.tween_property(bot, "offset_top", -110.0, 1.2)


func _all_arrived() -> bool:
	for e in enemies:
		if not e.arrived:
			return false
	return true


func _ground(x: float, z: float) -> float:
	return float(s.terrain.column_top(floori(x), floori(z)))


## 4 soldados (2 espadas, 1 lanza, 1 capitán) salen de la compuerta y bajan por el haz de luz.
func _spawn_enemies() -> Array:
	var out: Array = []
	var kinds := [0, 1, 0, 2]
	for i in kinds.size():
		var e := Enemy.new()
		e.kind = kinds[i]
		e.breaker = s
		e.controlled = true
		e.visible = false
		s.level.add_child(e)
		e.global_position = ship.global_position + Vector3(0, -2.6, 0)
		out.append(e)
	return out


func _descend(list: Array) -> void:
	var ends := [Vector3(-7, 0, 8.5), Vector3(-2.5, 0, 9.5), Vector3(2.5, 0, 9.5), Vector3(7, 0, 8.5)]
	for i in list.size():
		var e: Node3D = list[i]
		_mark_t = _t
		var ex: float = ends[i].x
		var ez: float = ends[i].z
		var gy := _ground(ex, ez) + 0.05
		# toma en contrapicado: la cámara sigue al soldado que baja
		cam_follow = e
		var tw_cam := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_cam.tween_property(self, "cam_pos", Vector3(ex + 3.2, gy + 0.6, ez + 5.5), 0.9)
		await get_tree().create_timer(0.5).timeout
		e.global_position = ship.global_position + Vector3(0, -2.6, 0)
		e.visible = true
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(e, "global_position", Vector3(ex, ship.global_position.y - 4.0, ez), 0.5)
		tw.tween_property(e, "global_position", Vector3(ex, gy, ez), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		_shake = 0.45
		_poof(Vector3(ex, gy + 0.2, ez))
		await get_tree().create_timer(0.35).timeout
	cam_follow = null
	for e2 in list:
		e2.controlled = true
		e2.kin = true
		e2.ground_src = s.terrain
	# plano general: los cuatro en línea frente a la casa
	var wide := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wide.tween_property(self, "cam_pos", Vector3(0, 1.4, 17.0), 1.2)
	wide.tween_property(self, "cam_target", Vector3(0, 1.6, 9.0), 1.2)
	await get_tree().create_timer(1.4).timeout


func _poof(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 24
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -3, 0)
	var bm := LP.box(Vector3(0.18, 0.18, 0.18))
	bm.material = LP.emissive(Color(0.8, 0.4, 1.0), 2.0, true)
	p.mesh = bm
	s.level.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _end() -> void:
	cam_on = false
	cam_follow = null
	if bars != null:
		bars.queue_free()
		bars = null
	if cam != null:
		cam.queue_free()
		cam = null
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.make_current()
	if ship != null:
		ship.queue_free()
		ship = null
	lights_blink.clear()
	thrusters.clear()
	var tw := create_tween()
	tw.tween_property(s.weather, "cinematic", 0.0, 2.5)
	s.player.control_enabled = true
	s.level.touch.show_controls()
	s.level._busy = false
	running = false
	_set_state(CHEST_READY)
	_apply_kidnap()
	s._toast("¡Se llevaron a Candy! Un cofre apareció junto a la casa")


# ---------------------------------------------------------------- nave de cubos
func _build_ship(at: Vector3) -> void:
	ship = Node3D.new()
	s.level.add_child(ship)
	ship.global_position = at
	var b := LP.Builder.new(true)
	var hull := Color(0.80, 0.76, 0.94)
	var hull2 := Color(0.66, 0.62, 0.84)
	var pink := Color(0.96, 0.72, 0.82)
	var mint := Color(0.70, 0.90, 0.80)
	var dark := Color(0.36, 0.33, 0.48)
	# cuerpo principal escalonado (cubos)
	b.add(LP.box(Vector3(5, 2, 9)), LP.xf(Vector3(0, 0, 0)), hull)
	b.add(LP.box(Vector3(3.4, 1.4, 3)), LP.xf(Vector3(0, -0.2, -5.5)), pink)
	b.add(LP.box(Vector3(1.8, 0.9, 2)), LP.xf(Vector3(0, -0.3, -7.5)), pink.lightened(0.15))
	b.add(LP.box(Vector3(4, 0.7, 6)), LP.xf(Vector3(0, 1.3, 0.5)), hull2)
	b.add(LP.box(Vector3(5.2, 0.35, 1.2)), LP.xf(Vector3(0, 0.3, 1.5)), mint)
	# alas escalonadas
	for sx in [-1.0, 1.0]:
		b.add(LP.box(Vector3(4.5, 0.45, 3.4)), LP.xf(Vector3(sx * 4.6, -0.3, 1.2)), mint)
		b.add(LP.box(Vector3(2.6, 0.45, 2.2)), LP.xf(Vector3(sx * 7.6, -0.3, 2.0)), mint.darkened(0.12))
		b.add(LP.box(Vector3(0.5, 1.6, 1.6)), LP.xf(Vector3(sx * 8.7, 0.3, 2.4)), pink)
		# motores laterales
		b.add(LP.box(Vector3(1.7, 1.7, 3.4)), LP.xf(Vector3(sx * 3.6, -0.9, 3.4)), dark)
		b.add(LP.box(Vector3(1.2, 1.2, 0.6)), LP.xf(Vector3(sx * 3.6, -0.9, 5.3)), dark.darkened(0.25))
	# aleta trasera
	b.add(LP.box(Vector3(0.5, 2.6, 2.6)), LP.xf(Vector3(0, 2.2, 3.6)), pink)
	# patas de aterrizaje (cubos)
	for sx in [-1.0, 1.0]:
		for sz in [-2.5, 3.0]:
			b.add(LP.box(Vector3(0.5, 1.2, 0.5)), LP.xf(Vector3(sx * 2.0, -1.6, sz)), dark)
			b.add(LP.box(Vector3(1.1, 0.25, 1.1)), LP.xf(Vector3(sx * 2.0, -2.25, sz)), dark.lightened(0.1))
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.7, 0.2))
	ship.add_child(mi)
	# cabina de cristal con brillo propio
	var gb := LP.Builder.new(true)
	gb.add(LP.box(Vector3(2.6, 1.2, 3.0)), LP.xf(Vector3(0, 1.6, -2.4)), Color(0.55, 0.85, 1.0))
	gb.add(LP.box(Vector3(2.0, 0.8, 1.2)), LP.xf(Vector3(0, 1.4, -4.4)), Color(0.55, 0.85, 1.0))
	var gm := LP.vmat(0.2)
	gm.emission_enabled = true
	gm.emission = Color(0.5, 0.8, 1.0)
	gm.emission_energy_multiplier = 0.9
	ship.add_child(LP.mesh_instance(gb.build(), gm))
	# compuerta inferior (bisagra)
	ramp = Node3D.new()
	ramp.position = Vector3(0, -1.0, -1.0)
	ship.add_child(ramp)
	var rb := LP.Builder.new(true)
	rb.add(LP.box(Vector3(2.2, 0.2, 3.4)), LP.xf(Vector3(0, 0, 1.7)), Color(0.55, 0.5, 0.72))
	ramp.add_child(LP.mesh_instance(rb.build(), LP.vmat(0.8)))
	# luces de posición (parpadean)
	_blink(Vector3(-8.9, 0.9, 2.4), Color(1.0, 0.25, 0.3), 1.1, 0.0)
	_blink(Vector3(8.9, 0.9, 2.4), Color(0.3, 1.0, 0.45), 1.1, 0.5)
	_blink(Vector3(0, 3.7, 3.6), Color(1, 1, 1), 1.7, 0.2)
	_blink(Vector3(0, -1.05, -5.0), Color(1.0, 0.9, 0.5), 2.0, 0.7)
	# propulsores con partículas (motores traseros + inferiores)
	for sx in [-1.0, 1.0]:
		_thruster(Vector3(sx * 3.6, -0.9, 5.7), Vector3(0, 0, 1))
		_thruster(Vector3(sx * 2.0, -1.8, 3.0), Vector3(0, -1, 0))
		_thruster(Vector3(sx * 2.0, -1.8, -2.5), Vector3(0, -1, 0))
	# iluminación propia: luz bajo la nave y haz hacia la casa
	var ol := OmniLight3D.new()
	ol.position = Vector3(0, -2.5, 0)
	ol.omni_range = 18.0
	ol.light_energy = 2.0
	ol.light_color = Color(0.75, 0.8, 1.0)
	ship.add_child(ol)
	var sp := SpotLight3D.new()
	sp.position = Vector3(0, -1.2, 0)
	sp.rotation_degrees = Vector3(-90, 0, 0)
	sp.spot_range = 40.0
	sp.spot_angle = 24.0
	sp.light_energy = 8.0
	sp.light_color = Color(0.85, 0.9, 1.0)
	sp.shadow_enabled = true
	ship.add_child(sp)
	# sonido procedural (zumbido grave)
	hum = AudioStreamPlayer3D.new()
	hum.stream = _hum_stream()
	hum.unit_size = 25.0
	hum.max_distance = 400.0
	hum.volume_db = 2.0
	ship.add_child(hum)
	hum.play()


func _blink(pos: Vector3, col: Color, rate: float, ph: float) -> void:
	var mi := LP.mesh_instance(LP.box(Vector3(0.5, 0.5, 0.5)), LP.emissive(col, 3.0, true), pos)
	ship.add_child(mi)
	lights_blink.append({"node": mi, "rate": rate, "ph": ph})


func _thruster(pos: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 36
	p.lifetime = 0.7
	p.local_coords = false
	p.direction = dir
	p.spread = 8.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3.ZERO
	var m := LP.emissive(Color(1.0, 0.62, 0.22), 2.5, true)
	var bm := LP.box(Vector3(0.28, 0.28, 0.28))
	bm.material = m
	p.mesh = bm
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	ship.add_child(p)
	thrusters.append(p)


## Zumbido grave de motores: onda sintetizada en bucle, sin archivos de audio.
func _hum_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var v := sin(TAU * 55.0 * t) * 0.45 + sin(TAU * 82.5 * t) * 0.28 + sin(TAU * 110.0 * t) * 0.12
		lp = lp * 0.9 + rng.randf_range(-1.0, 1.0) * 0.1
		v += lp * 0.5
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 14000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


## Gimoteo de Candy: tono que baja con vibrato, generado por código.
func _whimper(c: Node3D) -> void:
	var rate := 22050
	var n := int(rate * 0.45)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := lerpf(1150.0, 700.0, u) + sin(u * 38.0) * 60.0
		ph += TAU * f / float(rate)
		var env := sin(u * PI)
		data.encode_s16(i * 2, int(sin(ph) * env * 9000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	var pl := AudioStreamPlayer3D.new()
	pl.stream = w
	pl.unit_size = 12.0
	c.add_child(pl)
	pl.play()
	pl.finished.connect(pl.queue_free)


# ---------------------------------------------------------------- cofre y mapa
func _chest_free(c: Vector3i) -> bool:
	return not s.blocks.has_block(c) and not s.blocks.has_block(c + Vector3i(0, 1, 0))


func _pick_chest_cell() -> Vector3i:
	for sp in CHEST_SPOTS:
		var c := Vector3i(sp.x, s.terrain.column_top(sp.x, sp.y), sp.y)
		if _chest_free(c):
			return c
	# todo ocupado: busca en anillos alrededor de la entrada
	for r in range(9, 16):
		for a in range(0, 8):
			var x := int(round(cos(a * 0.785) * r))
			var z := int(round(sin(a * 0.785) * r))
			var c2 := Vector3i(x, s.terrain.column_top(x, z), z)
			if _chest_free(c2):
				return c2
	return Vector3i(0, s.terrain.column_top(0, 12), 12)


func _spawn_chest(announce: bool) -> void:
	if not chest_set:
		chest_cell = _pick_chest_cell()
		chest_set = true
		_save_file()
	if announce:
		_poof(Vector3(chest_cell) + Vector3(0.5, 0.8, 0.5))
	s.blocks.set_block(chest_cell, BW.CHEST, 0)
	s.chests[chest_cell] = {"mapa": 1}


## Pausa tras el despegue; luego aparece el cofre y la cámara lo muestra.
func _chest_scene() -> void:
	await get_tree().create_timer(2.0).timeout
	chest_set = false
	_spawn_chest(true)
	var cp := Vector3(chest_cell) + Vector3(0.5, 0.5, 0.5)
	var back: Vector3 = (home_pos - cp)
	back.y = 0.0
	back = back.normalized() if back.length() > 0.1 else Vector3(0, 0, -1)
	cam_pos = cp + back * 4.5 + Vector3(0, 2.6, 0)
	cam_target = cp
	await get_tree().create_timer(3.0).timeout


## Reglas de estado mientras no hay escena: reaparece el cofre si hace falta y detecta el mapa.
func _story_tick() -> void:
	if state == CHEST_READY:
		if int(s.inv.get("mapa", 0)) > 0:
			_set_state(MAP_GOT)
			s._toast("Obtuviste el Mapa del rescate (ábrelo con el botón Mapa)")
			return
		if chest_set:
			var missing: bool = not s.blocks.has_block(chest_cell) or s.blocks.get_id(chest_cell) != BW.CHEST
			var empty: bool = not s.chests.has(chest_cell) or s.chests[chest_cell].is_empty()
			if missing and not s.panel_open:
				s.blocks.set_block(chest_cell, BW.CHEST, 0)
				s.chests[chest_cell] = {"mapa": 1}
			elif empty and not s.panel_open and int(s.inv.get("mapa", 0)) <= 0:
				s.chests[chest_cell] = {"mapa": 1}
	elif state >= MAP_GOT and state != RESCUED and int(s.inv.get("mapa", 0)) <= 0 and not s.test_mode:
		# el mapa nunca se pierde una vez obtenido
		s.inv["mapa"] = 1


## Candy espera en la ciudadela (visible y quieta) hasta que Juli llegue.
func candy_wait_at(pos: Vector3) -> void:
	var c = s.level.get("candy")
	if c == null:
		return
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.visible = true
	c.set_physics_process(true)
	c.global_position = pos
	c.velocity = Vector3.ZERO
	c.set_stay(true)


## Final de la aventura: Candy vuelve con Juli.
func complete_rescue() -> void:
	if state == RESCUED:
		return
	_set_state(RESCUED)
	var c = s.level.get("candy")
	if c != null:
		c.process_mode = Node.PROCESS_MODE_INHERIT
		c.visible = true
		c.set_physics_process(true)
		c.set_stay(false)
		c.rotation.z = 0.0
		s._burst(c.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.4))
	if s.health != null:
		s.health.heal(20.0)


func has_map() -> bool:
	return state >= MAP_GOT and state != RESCUED


func open_map() -> void:
	if not has_map() or map_ui == null:
		return
	if state == MAP_GOT:
		_set_state(RESCUE)
	map_ui.open()


# ---------------------------------------------------------------- final cinematográfico del rescate
func _w(d: float) -> bool:
	await get_tree().create_timer(d).timeout
	return not _fw_abort


func play_farewell(dest: Vector3) -> void:
	if running or _farewell or state == RESCUED:
		return
	_farewell = true
	_fw_abort = false
	_fw_t = _t
	running = true
	_do_farewell(dest)


func _do_farewell(dest: Vector3) -> void:
	var candy = s.level.get("candy")
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	s.level._busy = true
	_prev_cam = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 600.0
	s.level.add_child(cam)
	var pp: Vector3 = s.player.global_position
	cam_pos = pp + Vector3(4, 2.4, 6)
	cam_target = dest + Vector3(0, 10, 0)
	cam.global_position = cam_pos
	cam.make_current()
	cam_on = true
	_lift = 0.0
	_make_bars()
	_make_subtitle()
	create_tween().tween_property(s.weather, "cinematic", 0.65, 2.0)
	if candy != null:
		candy.process_mode = Node.PROCESS_MODE_INHERIT
		candy.visible = true
		candy.set_stay(true)
		candy.set_physics_process(false)
	# 1) la nave baja del cielo sobre la ciudadela
	var hover := dest + Vector3(0, 12.0, 0)
	_build_ship(hover + Vector3(0, 45, 0))
	_build_figure()
	var to_j := Vector3(pp.x - dest.x, 0, pp.z - dest.z)
	if to_j.length() < 0.1:
		to_j = Vector3(0, 0, 1)
	_fig.rotation.y = atan2(-to_j.x, -to_j.z)
	s.player.model.rotation.y = atan2(to_j.x, to_j.z)
	if not await _w(0.8):
		return
	var tw1 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw1.tween_property(ship, "global_position", hover, 3.2)
	tw1.tween_property(self, "cam_target", hover + Vector3(0, -2, 0), 3.2)
	if not await _w(3.3):
		return
	# 2) un haz sube a Candy hasta los brazos de la figura
	if candy != null:
		var hold: Vector3 = _fig.global_transform * Vector3(0.0, 1.55, -0.6)
		var tw2 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw2.tween_property(candy, "global_position", hold, 1.4)
		_whimper(candy)
		if not await _w(1.5):
			return
		_held = true
	# 3) primer plano de la figura que mira a Juli
	var fp: Vector3 = _fig.global_position + Vector3(0, 2.0, 0)
	var dj := to_j.normalized()
	var tw3 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw3.tween_property(self, "cam_pos", fp + dj * 6.5 + Vector3(0, 0.1, 0), 2.0)
	tw3.tween_property(self, "cam_target", fp, 2.0)
	tw3.tween_property(cam, "fov", 48.0, 2.0)
	if not await _w(2.4):
		return
	if not await _say_line("«Esta vez ganaste…»"):
		return
	if not await _w(0.7):
		return
	if not await _say_line("«…pero regresaré, Juli. Regresaré.»"):
		return
	if not await _w(0.8):
		return
	if not await _say_line("«No te olvides de Daac.»"):
		return
	if not await _w(0.5):
		return
	_clear_subtitle()
	# 4) la nave se eleva; la figura suelta a Candy y cae suavemente
	create_tween().tween_property(cam, "fov", 62.0, 1.0)
	var tw4 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw4.tween_property(ship, "global_position", hover + Vector3(0, 12, 0), 5.5)
	tw4.tween_property(self, "cam_pos", dest + Vector3(8, 4.0, 12), 5.5)
	cam_follow = _fig
	if not await _w(3.0):
		return
	_held = false
	var land := Vector3(pp.x, 0, pp.z).lerp(Vector3(dest.x, 0, dest.z), 0.55)
	land.y = _ground(land.x, land.z) + 0.15
	if candy != null:
		candy.rotation.z = 0.0
		var tw5 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw5.tween_property(candy, "global_position", land, 3.4)
		_sparkle_trail(candy, 3.4)
	if not await _w(2.5):
		return
	cam_follow = candy
	if not await _w(1.0):
		return
	if candy != null:
		_poof(land + Vector3(0, 0.2, 0))
		s._burst(land + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.4))
	# 5) la nave sigue subiendo y se pierde en el cielo
	cam_follow = null
	var away := ship.global_position + Vector3(70, 170, -110)
	var tw6 := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw6.tween_property(ship, "global_position", away, 6.5)
	tw6.tween_property(self, "cam_target", away, 6.5)
	tw6.tween_property(self, "cam_pos", land + Vector3(-6, 1.8, 8), 2.5)
	if not await _w(6.6):
		return
	if ship != null:
		ship.queue_free()
		ship = null
	_fig = null
	lights_blink.clear()
	thrusters.clear()
	# 6) vuelve la cámara a Juli: Candy la reconoce y corre hacia ella
	var jp: Vector3 = s.player.global_position
	var mid := jp.lerp(land, 0.5)
	var side := Vector3(-(land.z - jp.z), 0, land.x - jp.x).normalized()
	var tw7 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw7.tween_property(self, "cam_pos", mid + side * 6.0 + Vector3(0, 1.8, 0), 1.6)
	tw7.tween_property(self, "cam_target", mid + Vector3(0, 0.9, 0), 1.6)
	if candy != null:
		var dl: Vector3 = land - jp
		s.player.model.rotation.y = atan2(-dl.x, -dl.z)
		candy.set_physics_process(true)
		candy.process_mode = Node.PROCESS_MODE_INHERIT
		candy.rotation.z = 0.0
		candy.velocity = Vector3.ZERO
		candy.velocity.y = 4.0
	if not await _w(1.2):
		return
	if candy != null:
		candy.set_stay(false)
		var guard := 0.0
		while guard < 6.0 and candy.global_position.distance_to(s.player.global_position) > 2.0:
			candy.velocity.y = maxf(candy.velocity.y, 0.0)
			if candy.is_on_floor() and fmod(guard, 0.9) < 0.1:
				candy.velocity.y = 3.2
			if not await _w(0.1):
				return
			guard += 0.1
		# alegría: saltitos y corazones
		for i in range(2):
			if candy.is_on_floor():
				candy.velocity.y = 4.6
			_hearts(candy.global_position + Vector3(0, 1.0, 0))
			if not await _w(0.7):
				return
	# 7) misión terminada
	complete_rescue()
	_hearts(s.player.global_position + Vector3(0, 1.6, 0))
	if not await _w(1.8):
		return
	_end_farewell()


func _abort_farewell() -> void:
	_fw_abort = true
	if state != RESCUED:
		complete_rescue()
	_end_farewell()


func _end_farewell() -> void:
	_fw_abort = true
	_held = false
	cam_on = false
	cam_follow = null
	if bars != null:
		bars.queue_free()
		bars = null
	_sub = null
	if cam != null:
		cam.queue_free()
		cam = null
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.make_current()
	if ship != null:
		ship.queue_free()
		ship = null
	_fig = null
	lights_blink.clear()
	thrusters.clear()
	var c = s.level.get("candy")
	if c != null:
		c.visible = true
		c.process_mode = Node.PROCESS_MODE_INHERIT
		c.set_physics_process(true)
		c.set_stay(false)
		c.rotation.z = 0.0
	create_tween().tween_property(s.weather, "cinematic", 0.0, 2.5)
	s.player.control_enabled = true
	s.level.touch.show_controls()
	s.level._busy = false
	running = false
	_farewell = false


## Figura misteriosa: capa y capucha completamente cerradas, sin rostro (el hueco de la capucha es oscuridad).
func _build_figure() -> void:
	var f := Node3D.new()
	f.position = Vector3(0, -6.4, 0)
	ship.add_child(f)
	_fig = f
	var cl := Color(0.22, 0.17, 0.36)
	var cl2 := Color(0.14, 0.10, 0.25)
	var b := LP.Builder.new(true)
	b.add(LP.box(Vector3(1.2, 1.5, 0.85)), LP.xf(Vector3(0, 0.75, 0)), cl)
	b.add(LP.box(Vector3(0.95, 0.9, 0.65)), LP.xf(Vector3(0, 1.85, 0)), cl)
	b.add(LP.box(Vector3(1.4, 0.45, 0.8)), LP.xf(Vector3(0, 2.25, 0)), cl2)
	b.add(LP.box(Vector3(1.3, 2.1, 0.16)), LP.xf(Vector3(0, 1.25, 0.5)), cl2)
	b.add(LP.box(Vector3(0.8, 0.8, 0.8)), LP.xf(Vector3(0, 2.8, 0)), cl)
	b.add(LP.box(Vector3(0.9, 0.3, 0.9)), LP.xf(Vector3(0, 3.25, 0.02)), cl2)
	b.add(LP.box(Vector3(0.55, 0.5, 0.1)), LP.xf(Vector3(0, 2.75, -0.38)), Color(0.01, 0.01, 0.02))
	for sx in [-1.0, 1.0]:
		b.add(LP.box(Vector3(0.28, 0.3, 0.95)), LP.xf(Vector3(sx * 0.55, 1.95, -0.55)), cl2)
	f.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9)))
	var plat := LP.mesh_instance(LP.box(Vector3(3.2, 0.2, 3.2)), LP.emissive(Color(0.55, 0.85, 1.0), 1.4, true), Vector3(0, -0.1, 0))
	f.add_child(plat)
	var gl := OmniLight3D.new()
	gl.light_color = Color(0.9, 0.85, 1.0)
	gl.light_energy = 3.5
	gl.omni_range = 11.0
	gl.position = Vector3(0, 2.2, -4.0)
	f.add_child(gl)
	# haz que une la nave con la plataforma
	var beam := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.5
	bc.bottom_radius = 1.5
	bc.height = 4.2
	beam.mesh = bc
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.6, 0.85, 1.0, 0.14)
	beam.material_override = bmat
	beam.position = Vector3(0, 2.1, 0)
	f.add_child(beam)


func _make_subtitle() -> void:
	_sub = Label.new()
	_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = -100
	_sub.offset_bottom = -10
	_sub.offset_left = 40
	_sub.offset_right = -40
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_font_size_override("font_size", 30)
	_sub.add_theme_color_override("font_color", Color(0.86, 0.72, 1.0))
	_sub.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	_sub.add_theme_constant_override("outline_size", 8)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(_sub)
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = -4.0
	add_child(_voice)
	_voice_wav = _voice_stream()
	_voice.stream = _voice_wav


func _clear_subtitle() -> void:
	if _sub != null:
		_sub.text = ""


## Texto que se escribe letra a letra con una voz grave generada por código.
func _say_line(text: String) -> bool:
	if _sub == null:
		return await _w(1.0)
	_sub.text = ""
	for i in range(text.length()):
		_sub.text = text.substr(0, i + 1)
		if i % 2 == 0 and _voice != null and text[i] != " ":
			_voice.pitch_scale = randf_range(0.78, 1.0)
			_voice.play()
		if not await _w(0.05):
			return false
	return await _w(1.6)


func _voice_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.09)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(rate)
		var env := sin(PI * float(i) / float(n))
		var v := (fposmod(t * 95.0, 1.0) * 2.0 - 1.0) * 0.55 + sin(TAU * 190.0 * t) * 0.3 + sin(TAU * 285.0 * t) * 0.12
		data.encode_s16(i * 2, int(clampf(v * env, -1.0, 1.0) * 14000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _sparkle_trail(target: Node3D, life: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.9
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -0.5, 0)
	var m := LP.box(Vector3(0.09, 0.09, 0.09))
	m.material = LP.emissive(Color(1.0, 0.9, 0.5), 2.5, true)
	p.mesh = m
	p.position = Vector3(0, 0.5, 0)
	target.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.8).timeout.connect(p.queue_free)


func _hearts(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 14
	p.lifetime = 1.4
	p.explosiveness = 0.9
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -0.6, 0)
	var m := LP.box(Vector3(0.16, 0.16, 0.16))
	m.material = LP.emissive(Color(1.0, 0.4, 0.62), 2.2, true)
	p.mesh = m
	s.level.add_child(p)
	p.emitting = true
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


func _banner(text: String) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 22
	add_child(cl)
	var l := Label.new()
	l.text = text
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_left = -400
	l.offset_right = 400
	l.offset_top = -60
	l.offset_bottom = 60
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 56)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	l.add_theme_color_override("font_outline_color", Color(0.55, 0.25, 0.4))
	l.add_theme_constant_override("outline_size", 14)
	l.pivot_offset = Vector2(400, 60)
	l.scale = Vector2(0.4, 0.4)
	l.modulate.a = 0.0
	cl.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.5)
	tw.tween_property(l, "scale", Vector2(1.0, 1.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	tw2.tween_interval(2.8)
	tw2.tween_property(l, "modulate:a", 0.0, 0.7)
	tw2.tween_callback(cl.queue_free)
