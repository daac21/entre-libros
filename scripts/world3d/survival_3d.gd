extends Node
## Supervivencia en la cabaña 3D (versión de bloques):
## - Golpea (G / X o botón GOLPE) árboles de cubos, tierra, piedra y minerales.
## - Pon bloques (B o botón PONER): tablones, troncos, piedra, rampas de techo, ventanas, antorchas.
## - Fabrica en el Inventario (C). Semillas: plántalas en tierra y crece un árbol.
## Todo es de esta sesión (no toca el guardado de la historia).

const LowPoly := preload("res://scripts/world3d/lowpoly.gd")
const BW := preload("res://scripts/world3d/block_world.gd")

const Kitchen := preload("res://scripts/world3d/kitchen_db.gd")

var RECIPES := [
	{"id": "tablon", "gives": 4, "need": {"tronco": 1}},
	{"id": "vara", "gives": 4, "need": {"tablon": 2}},
	{"id": "rampa", "gives": 4, "need": {"tablon": 3}},
	{"id": "ventana", "gives": 2, "need": {"vara": 4}},
	{"id": "antorcha", "gives": 4, "need": {"vara": 1, "carbon": 1}},
	{"id": "cofre", "gives": 1, "need": {"tablon": 8, "pigmento": 4}},
	{"id": "pigmento", "gives": 2, "need": {"flor_rosa": 1}},
	{"id": "camino", "gives": 4, "need": {"piedra": 1, "grava": 2}},
	{"id": "puente", "gives": 4, "need": {"tablon": 3, "vara": 2}},
	{"id": "mesa", "gives": 1, "need": {"tablon": 4}},
	{"id": "puerta", "gives": 1, "need": {"tablon": 6}},
	{"id": "cama", "gives": 1, "need": {"tablon": 3, "hilo": 4, "pigmento": 1}},
	{"id": "silla", "gives": 1, "need": {"tablon": 3, "vara": 2}},
	{"id": "cofre_doble", "gives": 1, "need": {"cofre": 2, "tablon": 4}},
	{"id": "barril", "gives": 1, "need": {"tablon": 7, "vara": 2}},
	{"id": "caja", "gives": 1, "need": {"tablon": 4, "vara": 2}},
	{"id": "cubeta", "gives": 1, "need": {"lingote_hierro": 3}},
	{"id": "mochila", "gives": 1, "need": {"hilo": 10, "pigmento": 2}},
	{"id": "estante", "gives": 1, "need": {"tablon": 6, "vara": 2}},
	{"id": "casa", "gives": 1, "need": {"tablon": 24, "rampa": 4, "ventana": 2}},
	{"id": "hacha", "tool": true, "need": {"vara": 2, "tablon": 3}},
	{"id": "pala", "tool": true, "need": {"vara": 2, "tablon": 2}},
	{"id": "pico", "tool": true, "need": {"vara": 2, "tablon": 3}},
	{"id": "azada", "gives": 1, "need": {"vara": 2, "tablon": 2}},
	{"id": "regadera", "gives": 1, "need": {"tablon": 3, "lingote_hierro": 1}},
	{"id": "fertilizante", "gives": 2, "need": {"fibra": 3, "tierra": 2}},
	{"id": "hacha_hierro", "tool": true, "req": "hacha", "need": {"vara": 2, "lingote_hierro": 3}},
	{"id": "pala_hierro", "tool": true, "req": "pala", "need": {"vara": 2, "lingote_hierro": 2}},
	{"id": "pico_hierro", "tool": true, "req": "pico", "need": {"vara": 2, "lingote_hierro": 3}},
	{"id": "hilo", "gives": 2, "need": {"fibra": 2}},
	{"id": "lingote_hierro", "gives": 1, "need": {"hierro": 2, "carbon": 1}},
	{"id": "lingote_cobre", "gives": 1, "need": {"cobre": 2, "carbon": 1}},
	{"id": "lingote_oro", "gives": 1, "need": {"oro": 2, "carbon": 1}},
	{"id": "vidrio_claro", "gives": 2, "need": {"arena": 2, "carbon": 1}},
	{"id": "cable_cobre", "gives": 3, "need": {"lingote_cobre": 1}},
]
const ItemDB := preload("res://scripts/world3d/item_db.gd")
const GearDB := preload("res://scripts/world3d/gear_db.gd")
const InvUI := preload("res://scripts/world3d/inventory_ui_3d.gd")
const RecipeDB := preload("res://scripts/world3d/recipe_db.gd")
const BookUI := preload("res://scripts/world3d/recipe_book_ui.gd")
const NAMES := {"tronco": "Tronco", "tablon": "Tablón", "vara": "Vara", "semilla": "Semilla", "piedra": "Piedra",
	"tierra": "Tierra", "carbon": "Carbón", "cobre": "Cobre", "diamante": "Diamante", "rampa": "Rampa de techo",
	"ventana": "Ventana", "antorcha": "Antorcha", "pigmento": "Pigmento rosa", "cofre": "Cofre rosa", "flor_rosa": "Flor rosa", "flor_amarilla": "Flor amarilla",
	"flor_azul": "Flor azul", "flor_roja": "Flor roja", "camino": "Camino", "puente": "Puente", "casa": "Casa", "mesa": "Mesa de trabajo", "cama": "Cama", "mochila": "Mochila", "cubeta": "Cubeta", "cubeta_agua": "Cubeta con agua", "cofre_doble": "Cofre doble", "barril": "Barril", "caja": "Caja transportable", "silla": "Silla", "estante": "Estante", "puerta": "Puerta", "hacha": "Hacha", "pala": "Pala", "pico": "Pico", "mano": "Mano"}
const PLACEABLE := ["tronco", "tablon", "piedra", "tierra", "rampa", "ventana", "antorcha", "semilla", "cofre",
	"camino", "puente", "casa", "mesa", "puerta", "flor_rosa", "flor_amarilla", "flor_azul", "flor_roja", "brote_bambu", "refrigerador", "congelador", "horno", "estufa", "mesa_prep", "fundicion", "yunque", "cama", "silla", "estante", "cofre_doble", "barril", "caja", "arena", "grava"]
const FLOWER_ITEMS := ["flor_rosa", "flor_amarilla", "flor_azul", "flor_roja"]
const ITEM_BLOCK := {"tronco": BW.LOG, "tablon": BW.PLANK, "piedra": BW.STONE, "tierra": BW.DIRT,
	"rampa": BW.RAMP, "ventana": BW.GLASS, "antorcha": BW.TORCH, "cofre": BW.CHEST, "camino": BW.PATH, "puente": BW.BRIDGE, "mesa": BW.TABLE,
	"refrigerador": BW.FRIDGE, "congelador": BW.FREEZER, "horno": BW.OVEN, "estufa": BW.STOVE, "mesa_prep": BW.PREP, "fundicion": BW.FURNACE, "yunque": BW.ANVIL, "cama": BW.BED, "silla": BW.CHAIR, "estante": BW.SHELF, "cofre_doble": BW.DCHEST, "barril": BW.BARREL, "caja": BW.BOX, "arena": BW.SAND, "grava": BW.GRAVEL}
const DROP_COLOR := {"tronco": Color(0.45, 0.3, 0.17), "tablon": Color(0.75, 0.55, 0.32), "piedra": Color(0.55, 0.56, 0.62),
	"tierra": Color(0.5, 0.34, 0.21), "carbon": Color(0.15, 0.15, 0.17), "cobre": Color(0.8, 0.46, 0.25),
	"diamante": Color(0.4, 0.92, 0.95), "rampa": Color(0.4, 0.36, 0.66), "ventana": Color(0.7, 0.88, 0.98),
	"antorcha": Color(1.0, 0.7, 0.25), "vara": Color(0.5, 0.32, 0.18), "pigmento": Color(1.0, 0.45, 0.70), "flor_rosa": Color(1.0, 0.45, 0.70), "flor_amarilla": Color(1.0, 0.86, 0.2),
	"flor_azul": Color(0.35, 0.55, 1.0), "flor_roja": Color(0.92, 0.18, 0.18), "camino": Color(0.6, 0.57, 0.5), "puente": Color(0.66, 0.47, 0.28), "casa": Color(0.7, 0.5, 0.3), "mesa": Color(0.7, 0.5, 0.3), "coral": Color(1.0, 0.5, 0.55), "cama": Color(0.85, 0.3, 0.35), "cofre_doble": Color(0.9, 0.4, 0.62), "barril": Color(0.6, 0.42, 0.25), "caja": Color(0.72, 0.52, 0.3), "silla": Color(0.7, 0.5, 0.3), "estante": Color(0.55, 0.38, 0.2), "puerta": Color(0.62, 0.43, 0.25), "cofre": Color(0.9, 0.4, 0.62), "semilla": Color(0.78, 0.5, 0.2), "manzana": Color(0.85, 0.15, 0.15), "bambu": Color(0.5, 0.76, 0.3), "brote_bambu": Color(0.62, 0.84, 0.4),
	"fibra": Color(0.62, 0.78, 0.35), "musgo": Color(0.3, 0.55, 0.22), "hongo": Color(0.85, 0.25, 0.22), "cactus": Color(0.25, 0.55, 0.28),
	"bayas": Color(0.8, 0.1, 0.25), "flor_magica": Color(0.6, 0.5, 1.0), "planta_luminosa": Color(0.3, 0.95, 0.85),
	"hierro": Color(0.78, 0.58, 0.46), "oro": Color(0.98, 0.8, 0.18), "cuarzo": Color(0.94, 0.9, 0.96), "esmeralda": Color(0.15, 0.78, 0.38),
	"cristal_magico": Color(0.62, 0.38, 0.98), "arcilla": Color(0.6, 0.53, 0.48), "arena": Color(0.88, 0.78, 0.52), "grava": Color(0.55, 0.53, 0.5),
	"hielo": Color(0.7, 0.88, 0.98), "hueso": Color(0.93, 0.9, 0.82), "lingote_hierro": Color(0.75, 0.75, 0.8), "lingote_cobre": Color(0.85, 0.5, 0.3),
	"lingote_oro": Color(1.0, 0.85, 0.3), "vidrio_claro": Color(0.8, 0.93, 1.0), "cable_cobre": Color(0.85, 0.5, 0.3), "hilo": Color(0.95, 0.93, 0.85)}
const MINERAL_CAT := {"tierra": "tierra", "piedra": "piedra", "carbon": "mena", "cobre": "mena", "diamante": "gema",
	"hierro": "mena", "oro": "mena", "cuarzo": "mena", "esmeralda": "gema", "cristal_magico": "gema", "arcilla": "tierra",
	"arena": "tierra", "grava": "tierra", "hielo": "mena"}
# daño por golpe: herramienta -> tipo de material
const MANO_POWER := {"madera": 1.0, "hoja": 1.0, "tierra": 0.34, "piedra": 0.0, "mena": 0.0, "gema": 0.0}
var POWER := {}
const HP := {"madera": 3.0, "hoja": 0.8, "tierra": 2.0, "piedra": 3.0, "mena": 4.0, "gema": 6.0}
const HIT_COOLDOWN := 0.4
const REACH := 3.6

var level: Node3D
var terrain: Node3D
var blocks: Node3D
var player: CharacterBody3D
var rig: Node3D
var inv := {}
var tools := GearDB.initial_tools()
var dur := {}
var equipped := {}
var combat: Node
var health: Node
var farming: Node
var sel := ""
var prog_voxel := {}
var prog_block := {}
var drops: Array = []
var target: Dictionary = {}
var swing := 0.0
var cd := 0.0
var panel_open := false
var hunger: Node
var cooking: Node
var fauna: Node
var tab := "Inventario"
var tab_btns := {}
var panel_title: Label
var eat_btn: Button
var unlocked := {}        # recetas bloqueadas que ya se descubrieron (las demás están libres)
var test_mode := false
var creative_on := false
var weather: Node
var story: Node
var story_btn: Button
var story_reset_btn: Button
var map_btn: Button
var dist_btn: Button
var opt_btn := 1.0         # tamaño de botones táctiles (0.7–1.5)
var opt_walk := 1.0        # velocidad al caminar (×)
var opt_run := 1.0         # velocidad al correr (×)
var opt_jump := 1.0        # fuerza de salto (×)
var opt_sens := 1.0        # sensibilidad de cámara (×)
var opt_fov := 0.0         # campo de visión extra (grados)
var settings_btn: Button
var settings_panel: PanelContainer
var menu_secs: Array = []
var menu_tabs: Array = []
var _settings_open := false
var render_pref := -1     # -1 auto · 0 cerca · 1 media · 2 lejos
var furn: Node
var physics: Node
var adv_fx: Node3D
var extras: Node
var extras_btn: Button
var carried_boxes: Array = []     # contenido de las cajas que llevas contigo (una entrada por caja)
var creative: Node
var creative_btn: Button
var blocks_btn: Button
var xp_points := 0.0
var xp_level := 1
var vitals: Control
var home_btn: Button
var test_btn: Button
var tester: Node
var chests := {}          # Vector3i -> {item: cantidad}
var chest_cell := Vector3i.ZERO
var chest_open := false
var station_open := false
var book_open := false
var book
var station_kind := ""
var station_panel: PanelContainer
var station_list: VBoxContainer
var station_title: Label
var chest_panel: PanelContainer
var chest_list: VBoxContainer
var chest_title: Label

var inv_label: Label
var tool_label: Label
var toast_label: Label
var panel: PanelContainer
var panel_list: VBoxContainer
var hotbar: Control
var invui: Node
var exit_btn: Button
var candy_btn: Button
var hot_page := 0
var fp: Node
var touch: Node
var holding := false
var hold_pos := Vector2.ZERO
var quick_place := true          # false = previsualización + confirmar · true = colocar al tocar
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var ghost_edge_mat: StandardMaterial3D
var ghost_cell := Vector3i.ZERO
var ghost_on := false
var prog_bar: ProgressBar
var crack_mi: MeshInstance3D
var crack_tex: Array = []
var ring: Control
var cancel_btn: Button
var quick_btn: Button
var bag_btn: Button
var _lock_until := 0
var _idle_t := 0.0
const TOUCH_REACH := 5.0
var crosshair: Label
var view_btn: Button
var reach_btn: Button
const PER_PAGE := 6
var torch: OmniLight3D
var marker: MeshInstance3D
var _toast_tween: Tween


func setup(lvl: Node3D, ter: Node3D, bw: Node3D) -> void:
	level = lvl
	terrain = ter
	blocks = bw
	POWER = {"mano": MANO_POWER}
	POWER.merge(GearDB.power_table())
	RECIPES = RECIPES.filter(func(r): return not GearDB.is_gear(str(r["id"])))
	RECIPES.append_array(GearDB.recipes())
	for aid in Kitchen.COSTS.keys():
		RECIPES.append({"id": aid, "gives": 1, "need": Kitchen.COSTS[aid]})
	RECIPES.append({"id": "abono", "gives": 2, "need": {"comida_podrida": 2}})
	RECIPES.append({"id": "arena", "gives": 2, "need": {"grava": 2}})
	for rr in RECIPES:
		if RecipeDB.discover_item(rr) != "":
			rr["locked"] = true
	RECIPES.append({"id": "fundicion", "gives": 1, "need": {"piedra": 16, "arcilla": 6, "carbon": 4}})
	RECIPES.append({"id": "yunque", "gives": 1, "need": {"lingote_hierro": 6, "piedra": 4, "tablon": 2}})
	player = lvl.player
	rig = lvl.rig
	player.floor_max_angle = deg_to_rad(52.0)   # para subir las rampas de techo
	blocks.drop_requested.connect(_spawn_drop)
	_ensure_actions()
	_build_hud()
	_build_marker()
	_build_ghost()
	touch = lvl.touch
	touch.tap.connect(_on_tap)
	touch.hold_begin.connect(_on_hold_begin)
	touch.hold_update.connect(_on_hold_update)
	touch.hold_end.connect(_on_hold_end)
	touch.ui_blockers = [hotbar, panel, chest_panel, station_panel, book, candy_btn, view_btn, reach_btn, exit_btn, quick_btn, settings_btn, settings_panel, cancel_btn, bag_btn, eat_btn, test_btn, home_btn, creative_btn, blocks_btn, story_btn, story_reset_btn, map_btn, dist_btn, extras_btn, furn.stand_btn]
	torch = OmniLight3D.new()
	torch.position = Vector3(0, 1.5, 0)
	torch.omni_range = 8.0
	torch.light_energy = 1.3
	torch.light_color = Color(1.0, 0.8, 0.5)
	torch.omni_attenuation = 1.2
	torch.visible = false
	player.add_child(torch)
	_refresh()


func _ensure_actions() -> void:
	var map := {"hit": [KEY_G, KEY_X], "craft": [KEY_C], "place": [KEY_B], "candy": [KEY_V], "view": [KEY_F]}
	for a in map.keys():
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			for kc in map[a]:
				var ev := InputEventKey.new()
				ev.physical_keycode = kc
				InputMap.action_add_event(a, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var i: int = event.keycode - KEY_1
		if i >= 0 and i < InvUI.HOT:
			invui.select_slot(i)
			sel = invui.current_id()
			_refresh()
		elif event.keycode == KEY_Q or event.keycode == KEY_E:
			_cycle_item(-1 if event.keycode == KEY_Q else 1)
	elif event is InputEventMouseButton and event.pressed and fp != null and fp.active and not panel_open:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_item(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_item(1)


# ---------------------------------------------------------------- bucle
func _physics_process(delta: float) -> void:
	if player == null:
		return
	cd -= delta
	var free: bool = player.control_enabled and not panel_open
	var fp_on: bool = fp != null and fp.active
	if not free and holding:
		holding = false
	if free and holding and not fp_on:
		target = _aim_at(hold_pos)
	else:
		target = _aim() if free else {}
	_update_marker()
	_update_progress()
	_decay_progress(delta)
	if ghost_on and not free:
		_cancel_ghost()
	elif free and fp_on:
		_live_ghost()
	if free and cd <= 0.0 and (Input.is_action_pressed("hit") or holding):
		cd = 0.12 if creative_on else HIT_COOLDOWN
		_do_hit()
	if free and Input.is_action_just_pressed("place"):
		_do_place()
	if free and Input.is_action_just_pressed("candy"):
		_toggle_candy()
	if free and Input.is_action_just_pressed("view"):
		_toggle_view()
	if Input.is_action_just_pressed("craft") and (free or panel_open):
		_toggle_panel()
	_animate_arm(delta)
	if station_panel.visible:
		_fit_panel(station_panel)
	if chest_panel.visible:
		_fit_panel(chest_panel)
	_unstick(delta)
	_update_drops(delta)
	var under: bool = player.global_position.y < -1.2 or terrain.covered(player.global_position)
	var night := 0.0
	var dn = level.get("daynight")
	if dn != null:
		night = dn.night_amount
	torch.visible = under or (night > 0.5 and int(inv.get("antorcha", 0)) > 0) or (extras != null and extras.offhand == "antorcha")
	exit_btn.visible = player.global_position.y < -1.6


func _animate_arm(delta: float) -> void:
	swing = maxf(swing - delta * 3.2, 0.0)
	if swing <= 0.0 or player.model == null:
		return
	var arms: Array = player.model._arms
	if arms.size() < 2:
		return
	var a := sin((1.0 - swing) * PI)
	arms[1].rotation.x = -2.1 * a + 0.3
	arms[1].rotation.z = -0.15


func _facing() -> Vector3:
	var r: float = player.model.rotation.y
	return Vector3(-sin(r), 0, -cos(r))


# ---------------------------------------------------------------- puntería
func _aim() -> Dictionary:
	var cam: Camera3D = rig.camera()
	if fp != null and fp.active:
		# primera persona: RayCast3D desde el centro de la cámara, alcance configurable
		return _bridge(_resolve(fp.ray_result(), cam.global_position, fp.reach), cam)
	var space := level.get_world_3d().direct_space_state
	var chest := player.global_position + Vector3(0, 1.0, 0)
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (rig.distance + 6.0), 1 | 8)
	var res := _resolve(space.intersect_ray(q), chest, REACH)
	if not res.is_empty():
		return res
	var f := _facing()
	var d2 := (f * cos(0.62) + Vector3(0, -sin(0.62), 0)).normalized()
	var q2 := PhysicsRayQueryParameters3D.create(chest, chest + d2 * 2.9, 1 | 8)
	return _resolve(space.intersect_ray(q2), chest, 4.0)


func _resolve(r: Dictionary, chest: Vector3, reach: float) -> Dictionary:
	if r.is_empty() or chest.distance_to(r["position"]) > reach:
		return {}
	var p: Vector3 = r["position"]
	var n: Vector3 = r["normal"]
	var col: Object = r["collider"]
	if col.has_meta("dig"):
		var sn := _snap(n)
		var v = terrain.voxel_from_hit(p, sn)
		if v == null:
			return {}
		var vi: Vector3i = v
		var sv := Vector3i(roundi(sn.x), roundi(sn.y), roundi(sn.z))
		# la celda nueva es siempre la vecina del cubo golpeado por la cara que se mira (no necesita suelo debajo)
		return {"type": "voxel", "voxel": v, "face": sn, "place": Vector3i(vi.x - 42, vi.y, vi.z - 42) + sv}
	if col.has_meta("blk"):
		var sn2 := _snap(n)
		var q := p - sn2 * 0.02
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		if not blocks.has_block(c):
			return {}
		var step := Vector3i(roundi(sn2.x), roundi(sn2.y), roundi(sn2.z))
		return {"type": "block", "cell": c, "face": sn2, "place": c + step}
	return {}


static func _snap(n: Vector3) -> Vector3:
	var ax := absf(n.x)
	var ay := absf(n.y)
	var az := absf(n.z)
	if ax >= ay and ax >= az:
		return Vector3(signf(n.x), 0, 0)
	if ay >= az:
		return Vector3(0, signf(n.y), 0)
	return Vector3(0, 0, signf(n.z))


# ---------------------------------------------------------------- toque directo
func _now() -> int:
	return Time.get_ticks_msec()


func _can_act() -> bool:
	return player.control_enabled and not panel_open and not level._busy and _now() >= _lock_until


func _lock(ms: int = 250) -> void:
	_lock_until = _now() + ms


func _view_center() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5


## Rayo desde la cámara por el punto tocado. En primera persona siempre es el centro.
## Colocación en la arista: al mirar hacia abajo desde el borde de un cubo, el bloque va al lado del cubo
## donde estás parado (mismo nivel), no en el hueco de abajo; así se construye en línea.
func _bridge(res: Dictionary, cam: Camera3D) -> Dictionary:
	return res      # la colocación depende solo de la cara apuntada (sin trucos de arista)
	if res.is_empty() or sel == "" or not (sel in PLACEABLE):
		return res
	var fwd := -cam.global_transform.basis.z
	if fwd.y > -0.5:
		return res
	var pp: Vector3 = player.global_position
	var fy := floori(pp.y + 0.05)
	var pc: Vector3i = res["place"]
	if pc.y >= fy:
		return res
	var yaw: float = rig.yaw
	var hx := -sin(yaw)
	var hz := -cos(yaw)
	var step := Vector3i.ZERO
	if absf(hx) >= absf(hz):
		step.x = 1 if hx > 0.0 else -1
	else:
		step.z = 1 if hz > 0.0 else -1
	var cand := Vector3i(floori(pp.x), fy - 1, floori(pp.z)) + step
	if blocks.has_block(cand) or terrain.solid_world(cand):
		return res
	res["place"] = cand
	return res


func _aim_at(pos: Vector2) -> Dictionary:
	if fp != null and fp.active:
		return _aim()   # primera persona: la mira fija del centro, como Minecraft
	var cam: Camera3D = rig.camera()
	var from := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 40.0, 1 | 8)
	var chest := player.global_position + Vector3(0, 1.0, 0)
	return _resolve(level.get_world_3d().direct_space_state.intersect_ray(q), chest, TOUCH_REACH)


## Objeto interactivo (puerta de la cabaña, etc.) más cercano al toque y al alcance de Juli.
func _tap_interactable(pos: Vector2) -> bool:
	var cam: Camera3D = rig.camera()
	var best: Node = null
	var best_d := 150.0 if (fp != null and fp.active) else 110.0
	for n in get_tree().get_nodes_in_group("interactable3d"):
		if not n.enabled:
			continue
		if player.global_position.distance_to(n.global_position) > n.radius + 0.6:
			continue
		var wp: Vector3 = n.global_position + Vector3(0, n.prompt_height * 0.5, 0)
		if cam.is_position_behind(wp):
			continue
		var d := cam.unproject_position(wp).distance_to(pos)
		if d < best_d:
			best_d = d
			best = n
	if best == null:
		return false
	var to: Vector3 = best.global_position - player.global_position
	if Vector2(to.x, to.z).length() > 0.3:
		player.model.rotation.y = atan2(-to.x, -to.z)
	best.interact(player)
	return true


func _on_tap(pos: Vector2) -> void:
	if not _can_act():
		return
	if sel == "mapa" and int(inv.get("mapa", 0)) > 0 and story != null and story.has_map():
		story.open_map()
		return
	_lock()
	var p := _view_center() if (fp != null and fp.active) else pos
	if combat != null and combat.try_shoot(p):
		_cancel_ghost()
		return
	if _tap_interactable(p):
		_cancel_ghost()
		return
	var tgt := _aim_at(p)
	if (sel == "cubeta" or sel == "cubeta_agua") and int(inv.get(sel, 0)) > 0 and physics != null:
		_cancel_ghost()
		physics.use_bucket(sel, tgt, p)
		return
	if not tgt.is_empty() and tgt["type"] == "block":
		var cell: Vector3i = tgt["cell"]
		var id: int = blocks.get_id(cell)
		if _use_block(cell, id):
			_cancel_ghost()
			return
		if id == BW.TABLE:
			_cancel_ghost()
			_open_book("mesa")
			return
		if id == BW.DOOR:
			_cancel_ghost()
			blocks.toggle_door(cell)
			return
		if id == BW.CROP and farming != null and farming.tap_crop(cell):
			_cancel_ghost()
			return
	if farming != null and sel != "" and int(inv.get(sel, 0)) > 0 and farming.handles(sel):
		_cancel_ghost()
		farming.use(sel, tgt)
		return
	if sel == "" or int(inv.get(sel, 0)) <= 0 or not (sel in PLACEABLE):
		return
	if sel == "casa":
		_cancel_ghost()
		_build_house()
		return
	if tgt.is_empty():
		_cancel_ghost()
		return
	var pc: Vector3i = tgt["place"]
	if quick_place:
		_place_with(tgt)
		return
	if ghost_on and pc == ghost_cell:
		_cancel_ghost()
		_place_with(tgt)
		return
	_show_ghost(pc)


func _on_hold_begin(pos: Vector2) -> void:
	if not _can_act():
		return
	_cancel_ghost()
	holding = true
	hold_pos = pos


func _on_hold_update(pos: Vector2) -> void:
	hold_pos = pos


func _on_hold_end() -> void:
	holding = false


## Centra el panel en pantalla y lo reduce si no cabe (evita que se desfase fuera de la vista).
func _fit_panel(p: Control) -> void:
	var vs := get_viewport().get_visible_rect().size
	var ms := p.get_combined_minimum_size()
	var key := [ms, vs]
	if p.has_meta("fit") and p.get_meta("fit") == key:
		return
	p.set_meta("fit", key)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.grow_horizontal = Control.GROW_DIRECTION_END
	p.grow_vertical = Control.GROW_DIRECTION_END
	p.size = ms
	var k := minf(1.0, minf(vs.x * 0.96 / maxf(ms.x, 1.0), vs.y * 0.92 / maxf(ms.y, 1.0)))
	p.pivot_offset = Vector2.ZERO
	p.scale = Vector2(k, k)
	p.position = (vs - ms * k) * 0.5


func xp_need() -> float:
	return 10.0 + float(xp_level) * 8.0


func add_xp(n: float) -> void:
	xp_points += n
	while xp_points >= xp_need():
		xp_points -= xp_need()
		xp_level += 1
		_toast("¡Nivel %d!" % xp_level)


func _toggle_creative() -> void:
	if creative == null or not player.control_enabled or panel_open:
		return
	creative.toggle()
	creative_btn.text = "Superviv." if creative_on else "Creativo"
	blocks_btn.visible = creative_on


func _go_home() -> void:
	if not player.control_enabled or panel_open or level._busy:
		return
	var y: int = terrain.column_top(0, 7)
	player.global_position = Vector3(0.5, float(y) + 0.1, 7.5)
	player.velocity = Vector3.ZERO
	_toast("De vuelta en la cabaña")


func _toggle_test() -> void:
	if tester == null or not player.control_enabled or panel_open:
		return
	tester.toggle()
	test_btn.text = "SALIR DE PRUEBAS" if test_mode else "PROBAR JUEGO"
	story_btn.visible = test_mode
	story_reset_btn.visible = test_mode


func _toggle_quick() -> void:
	quick_place = true
	quick_btn.text = "Colocar: rápido" if quick_place else "Colocar: con previa"
	_cancel_ghost()


## Primera persona: cubo fantasma vivo en la cara apuntada (verde = se puede, rojo = no).
func _live_ghost() -> void:
	var ok: bool = sel != "" and int(inv.get(sel, 0)) > 0 and (sel in PLACEABLE) and sel != "casa" and not target.is_empty()
	if not ok:
		if ghost_on:
			_cancel_ghost()
		return
	var pc: Vector3i = target["place"]
	if ghost_on and pc == ghost_cell:
		return
	_show_ghost(pc, true)


func _build_ghost() -> void:
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.38)
	ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.0, 1.0)
	ghost = MeshInstance3D.new()
	ghost.mesh = bm
	ghost.material_override = ghost_mat
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.visible = false
	level.add_child(ghost)
	# contorno brillante para que se distinga siempre
	var eb := LowPoly.Builder.new(true)
	var th := 0.035
	for ax in [-0.5, 0.5]:
		for ay in [-0.5, 0.5]:
			eb.add(LowPoly.box(Vector3(th, th, 1.0)), LowPoly.xf(Vector3(ax, ay, 0)), Color.WHITE)
			eb.add(LowPoly.box(Vector3(th, 1.0, th)), LowPoly.xf(Vector3(ax, 0, ay)), Color.WHITE)
			eb.add(LowPoly.box(Vector3(1.0, th, th)), LowPoly.xf(Vector3(0, ax, ay)), Color.WHITE)
	ghost_edge_mat = StandardMaterial3D.new()
	ghost_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_edge_mat.vertex_color_use_as_albedo = true
	ghost_edge_mat.no_depth_test = true
	ghost_edge_mat.albedo_color = Color(0.5, 1.0, 0.6)
	var em := MeshInstance3D.new()
	em.mesh = eb.build()
	em.material_override = ghost_edge_mat
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(em)


func _show_ghost(cell: Vector3i, quiet: bool = false) -> void:
	_cancel_ghost()      # sin previsualización: se coloca directo
	return
	ghost_cell = cell
	ghost_on = true
	var why := _can_place(cell)
	ghost_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.5) if why == "" else Color(1.0, 0.3, 0.3, 0.5)
	ghost_edge_mat.albedo_color = Color(0.7, 1.0, 0.75) if why == "" else Color(1.0, 0.55, 0.55)
	var tall := 2.0 if sel == "puerta" else (0.5 if sel == "puente" else 1.0)
	ghost.scale = Vector3(1.0, tall, 1.0)
	ghost.position = Vector3(cell) + Vector3(0.5, tall * 0.5, 0.5)
	ghost.visible = true
	cancel_btn.visible = not quiet
	if why != "" and not quiet:
		_toast(why)


func _cancel_ghost() -> void:
	ghost_on = false
	if ghost:
		ghost.visible = false
	if cancel_btn:
		cancel_btn.visible = false


func _target_progress() -> float:
	if target.is_empty():
		return 0.0
	if target["type"] == "voxel":
		var v: Vector3i = target["voxel"]
		var cat: String = MINERAL_CAT.get(terrain.kind_of(v), "tierra")
		return clampf(float(prog_voxel.get(v, 0.0)) / float(HP[cat]), 0.0, 1.0)
	var c: Vector3i = target["cell"]
	var cat2: String = blocks.cat_of(blocks.get_id(c))
	return clampf(float(prog_block.get(c, 0.0)) / float(HP[cat2]), 0.0, 1.0)


func _update_progress() -> void:
	_update_cracks()
	if not holding or target.is_empty() or (fp != null and fp.active):
		prog_bar.visible = false
		return
	var world: Vector3 = terrain.block_center(target["voxel"]) if target["type"] == "voxel" else Vector3(target["cell"]) + Vector3(0.5, 0.5, 0.5)
	var cam: Camera3D = rig.camera()
	if cam.is_position_behind(world):
		prog_bar.visible = false
		return
	var sp := cam.unproject_position(world)
	prog_bar.position = sp - Vector2(48, 52)
	prog_bar.value = _target_progress()
	prog_bar.visible = true


## Grietas progresivas en la cara apuntada (25 / 50 / 75 %) y anillo circular junto a la mira.
class HomeIcon extends Control:
	func _draw() -> void:
		var c := size * 0.5
		draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -2), c + Vector2(0, -22), c + Vector2(22, -2)]), Color(0.93, 0.55, 0.62))
		draw_rect(Rect2(c + Vector2(-16, -2), Vector2(32, 22)), Color(0.98, 0.93, 0.8))
		draw_rect(Rect2(c + Vector2(-5, 6), Vector2(10, 14)), Color(0.62, 0.45, 0.32))
		draw_rect(Rect2(c + Vector2(-16, -2), Vector2(32, 22)), Color(0.45, 0.62, 0.45), false, 2.0)


class Ring extends Control:
	var stage := 0   # 0..4 cuartos

	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, 34.0, 0, TAU, 40, Color(1, 1, 1, 0.18), 4.0)
		for i in stage:
			var a0 := -PI * 0.5 + float(i) * PI * 0.5 + 0.06
			draw_arc(c, 34.0, a0, a0 + PI * 0.5 - 0.12, 12, Color(1.0, 0.92, 0.5, 0.95), 6.0)


func _crack_tex(stage: int) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for s in stage * 7:
		var x := 8.0
		var y := 8.0
		var a := rng.randf() * TAU
		for st in 5 + stage * 2:
			img.set_pixel(clampi(int(x), 0, 15), clampi(int(y), 0, 15), Color(0.05, 0.04, 0.04, 1.0))
			a += rng.randf_range(-0.7, 0.7)
			x += cos(a)
			y += sin(a)
	return ImageTexture.create_from_image(img)


func _update_cracks() -> void:
	if crack_mi == null:
		crack_mi = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		crack_mi.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		crack_mi.material_override = m
		crack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crack_mi.visible = false
		level.add_child(crack_mi)
		for s in 3:
			crack_tex.append(_crack_tex(s + 1))
		ring = Ring.new()
		ring.size = Vector2(80, 80)
		ring.set_anchors_preset(Control.PRESET_CENTER)
		ring.offset_left = -40
		ring.offset_top = -40
		ring.offset_right = 40
		ring.offset_bottom = 40
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.visible = false
		crosshair.get_parent().add_child(ring)
	var p := 0.0 if target.is_empty() else _target_progress()
	var stage := int(floorf(p * 4.0))
	if p <= 0.0 or stage <= 0 or not target.has("face"):
		crack_mi.visible = false
		ring.visible = (p > 0.0 and fp != null and fp.active)
		ring.stage = 0
		ring.queue_redraw()
		return
	var f: Vector3 = target["face"]
	var ctr: Vector3 = terrain.block_center(target["voxel"]) if target["type"] == "voxel" else Vector3(target["cell"]) + Vector3(0.5, 0.5, 0.5)
	crack_mi.position = ctr + f * 0.506
	var bs := Basis()
	if f.z < -0.5:
		bs = Basis(Vector3.UP, PI)
	elif f.z < 0.5:
		bs = Basis(Quaternion(Vector3.BACK, f))
	crack_mi.basis = bs
	(crack_mi.material_override as StandardMaterial3D).albedo_texture = crack_tex[mini(stage, 3) - 1]
	crack_mi.visible = true
	ring.visible = fp != null and fp.active
	if ring.stage != stage:
		ring.stage = stage
		ring.queue_redraw()


## Si sueltas, el progreso de extracción se pierde tras un instante (como en Minecraft).
func _decay_progress(delta: float) -> void:
	if holding or Input.is_action_pressed("hit"):
		_idle_t = 0.0
		return
	_idle_t += delta
	if _idle_t > 0.7 and (not prog_block.is_empty() or not prog_voxel.is_empty()):
		prog_block.clear()
		prog_voxel.clear()


func _build_marker() -> void:
	var b := LowPoly.Builder.new(true)
	var t := 0.025
	for ax in [-0.5, 0.5]:
		for ay in [-0.5, 0.5]:
			b.add(LowPoly.box(Vector3(t, t, 1.0)), LowPoly.xf(Vector3(ax, ay, 0)), Color.WHITE)
			b.add(LowPoly.box(Vector3(t, 1.0, t)), LowPoly.xf(Vector3(ax, 0, ay)), Color.WHITE)
			b.add(LowPoly.box(Vector3(1.0, t, t)), LowPoly.xf(Vector3(0, ax, ay)), Color.WHITE)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.95, 0.6)
	m.vertex_color_use_as_albedo = true
	marker = MeshInstance3D.new()
	marker.mesh = b.build()
	marker.material_override = m
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.scale = Vector3(1.02, 1.02, 1.02)
	marker.visible = false
	level.add_child(marker)


func _update_marker() -> void:
	marker.visible = false      # sin contornos sobre el bloque apuntado
	return
	var fpo: bool = fp != null and fp.active
	if target.is_empty() or not (fpo or holding or Input.is_action_pressed("hit")):
		marker.visible = false
		return
	marker.visible = true
	if target["type"] == "voxel":
		marker.position = terrain.block_center(target["voxel"])
	else:
		marker.position = Vector3(target["cell"]) + Vector3(0.5, 0.5, 0.5)


# ---------------------------------------------------------------- golpear
func _best(cat: String) -> Array:
	var best := "mano"
	var bp: float = POWER["mano"][cat]
	for t in tools.keys():
		if tools[t] and POWER.has(t) and POWER[t][cat] > bp:
			best = t
			bp = POWER[t][cat]
	return [best, bp]


func _tool_for_target() -> String:
	if target.is_empty():
		return "mano"
	var cat := "tierra"
	if target["type"] == "voxel":
		cat = MINERAL_CAT.get(terrain.kind_of(target["voxel"]), "tierra")
	else:
		cat = blocks.cat_of(blocks.get_id(target["cell"]))
	return _best(cat)[0]


func _do_hit() -> void:
	swing = 1.0
	if fp != null and fp.active:
		fp.hands.swing(_tool_for_target())
	if target.is_empty():
		if hunger:
			hunger.spend(0.03)
		return
	var used := _tool_for_target()
	if used != "mano" and not creative_on:
		wear(used, 1.0)
	if hunger:
		hunger.spend(0.14 if target["type"] == "voxel" else 0.1)
	if target["type"] == "voxel":
		_hit_voxel(target["voxel"])
	else:
		_hit_cell(target["cell"])


func _hit_cell(c: Vector3i) -> void:
	var id: int = blocks.get_id(c)
	var cat: String = blocks.cat_of(id)
	if (id == BW.CHEST or id == BW.FRIDGE or id == BW.FREEZER or id == BW.SHELF or id == BW.DCHEST or id == BW.BARREL) and not chests.get(c, {}).is_empty():
		_toast("Vacíalo antes de romperlo")
		return
	var lparam: int = blocks.get_param(c)
	var pick := _best(cat)
	var prog: float = prog_block.get(c, 0.0) + float(pick[1])
	if float(pick[1]) <= 0.0:
		_toast("Necesitas un pico")
		return
	var ctr := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	var bc := Color(0.35, 0.65, 0.3)
	match id:
		BW.LOG, BW.PLANK, BW.RAMP, BW.ROOF, BW.TABLE, BW.DOOR, BW.BED, BW.CHAIR, BW.SHELF, BW.DCHEST, BW.BARREL, BW.BOX:
			bc = Color(0.55, 0.38, 0.2)
		BW.STONE:
			bc = Color(0.55, 0.56, 0.62)
		BW.DIRT:
			bc = Color(0.5, 0.34, 0.21)
		BW.GLASS:
			bc = Color(0.7, 0.88, 0.98)
		BW.CHEST:
			bc = Color(0.93, 0.46, 0.66)
		BW.FRIDGE, BW.FREEZER, BW.OVEN, BW.STOVE, BW.FURNACE, BW.ANVIL:
			bc = Color(0.8, 0.82, 0.86)
		BW.PREP:
			bc = Color(0.75, 0.55, 0.35)
		BW.PATH:
			bc = Color(0.6, 0.57, 0.5)
		BW.BRIDGE:
			bc = Color(0.66, 0.47, 0.28)
		BW.FLOWER:
			bc = DROP_COLOR[FLOWER_ITEMS[lparam & 3]]
		BW.LEAVES:
			if lparam >= 4 and lparam < 8:
				bc = Color(1.0, 0.55, 0.72)
		BW.BAMBOO:
			bc = Color(0.5, 0.76, 0.3)
	_burst(ctr, bc)
	if prog >= HP[cat] or creative_on:
		prog_block.erase(c)
		add_xp(0.6)
		if id == BW.CROP and farming != null:
			farming.break_crop(c)
			return
		if id == BW.FARM and farming != null:
			farming.on_farm_removed(c)
		if id == BW.PLANT and lparam == 8:
			blocks.set_block(c, BW.PLANT, 2)
			_spawn_drop("bayas", ctr)
			_spawn_drop("bayas", ctr + Vector3(0.1, 0.2, 0.0))
			get_tree().create_timer(90.0).timeout.connect(_regrow_berries.bind(c))
			return
		var kind: String = blocks.drop_of(id)
		if id == BW.PLANT:
			kind = blocks.plant_drop(lparam)
		if id == BW.LEAVES and lparam >= 4 and lparam < 8 and randf() < 0.45:
			kind = "pigmento"
		if id == BW.CHEST or id == BW.FRIDGE or id == BW.FREEZER or id == BW.SHELF or id == BW.DCHEST or id == BW.BARREL:
			chests.erase(c)
		if id == BW.BOX:
			carried_boxes.append(chests.get(c, {}))
			chests.erase(c)
		if id == BW.FLOWER:
			kind = FLOWER_ITEMS[lparam & 3]
		if id == BW.BAMBOO:
			var is_root: bool = blocks.get_id(c + Vector3i(0, -1, 0)) != BW.BAMBOO
			var upc := c + Vector3i(0, 1, 0)
			while blocks.get_id(upc) == BW.BAMBOO:
				blocks.remove_block(upc, false)
				_spawn_drop("bambu", Vector3(upc) + Vector3(0.5, 0.5, 0.5))
				upc += Vector3i(0, 1, 0)
			kind = "brote_bambu" if is_root else "bambu"
		if id == BW.DOOR:
			var pc = blocks.door_partner(c)
			if pc != null:
				blocks.remove_block(pc)
			if (lparam & 4) != 0:
				kind = ""
		blocks.remove_block(c)
		if physics != null:
			physics.on_removed(c)
		if kind != "":
			_spawn_drop(kind, ctr)
	else:
		prog_block[c] = prog


func _hit_voxel(v: Vector3i) -> void:
	var why: String = terrain.why_not(v)
	if why != "":
		_toast(why)
		return
	var kind: String = terrain.kind_of(v)
	var cat: String = MINERAL_CAT[kind]
	var pick := _best(cat)
	if float(pick[1]) <= 0.0:
		_toast("Necesitas un pico")
		return
	var prog: float = prog_voxel.get(v, 0.0) + float(pick[1])
	var c: Vector3 = terrain.block_center(v)
	_burst(c, DROP_COLOR.get(kind, Color(0.5, 0.34, 0.21)))
	if prog >= HP[cat] or creative_on:
		prog_voxel.erase(v)
		add_xp(0.6)
		terrain.dig(v)
		_clear_above(v)
		if physics != null:
			physics.on_removed(Vector3i(v.x - 42, v.y, v.z - 42))
		_spawn_drop(kind, c + Vector3(0, 0.3, 0))
		if kind == "piedra" and randf() < 0.03:
			_spawn_drop("hueso", c + Vector3(0, 0.4, 0.2))
	else:
		prog_voxel[v] = prog


# ---------------------------------------------------------------- poner
func _hotbar_items() -> Array:
	return invui.hot_ids()


func _do_place() -> void:
	if not target.is_empty() and target["type"] == "block" and _use_block(target["cell"], blocks.get_id(target["cell"])):
		return
	_place_with(target)


## ¿Se puede poner el objeto seleccionado en esa celda? "" = sí; si no, el motivo.
func _can_place(cell: Vector3i) -> String:
	if blocks.has_block(cell) or terrain.solid_world(cell):
		return "Ahí no cabe"
	if sel == "puerta":
		var up := cell + Vector3i(0, 1, 0)
		if blocks.has_block(up) or terrain.solid_world(up):
			return "La puerta necesita 2 bloques de alto"
	var id: int = BW.FLOWER if sel in FLOWER_ITEMS else int(ITEM_BLOCK.get(sel, BW.PLANK))
	if id != BW.TORCH and id != BW.RAMP and id != BW.FLOWER and sel != "semilla" and sel != "brote_bambu":
		var h := 0.5 if id == BW.BRIDGE else (2.0 if sel == "puerta" else 1.0)
		if _overlaps_player(cell, h):
			return "Muévete, estás en medio"
	if _object_in_cell(cell):
		return "Hay un objeto en medio"
	return ""


## ¿Hay un objeto sólido (mueble, animal…) dentro de la celda? El terreno y los bloques no cuentan.
func _object_in_cell(cell: Vector3i) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 0.9, 0.9)
	q.shape = bs
	q.transform = Transform3D(Basis(), Vector3(cell) + Vector3(0.5, 0.5, 0.5))
	q.collision_mask = 1 | 4
	for r in level.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var col: Object = r["collider"]
		if col != null and not col.has_meta("dig") and not col.has_meta("blk"):
			return true
	return false


func _place_with(tgt: Dictionary) -> bool:
	if sel == "" or int(inv.get(sel, 0)) <= 0:
		_toast("Elige algo de tu inventario abajo")
		return false
	if ItemDB.is_food(sel):
		_eat(sel)
		return true
	if farming != null and farming.handles(sel):
		return farming.use(sel, tgt)
	if sel == "casa":
		_build_house()
		return true
	if tgt.is_empty():
		return false
	var cell: Vector3i = tgt["place"]
	var why := _can_place(cell)
	if why != "":
		_toast(why)
		return false
	if sel == "semilla":
		var on_dirt: bool = tgt["type"] == "voxel" or blocks.get_id(tgt.get("cell", Vector3i.ZERO)) == BW.DIRT
		if not on_dirt:
			_toast("La semilla va en la tierra")
			return false
		blocks.set_block(cell, BW.LEAVES, 1)
		get_tree().create_timer(22.0).timeout.connect(_grow.bind(cell))
		inv[sel] -= 1
		_toast("Brote plantado")
		_refresh()
		return true
	if sel == "brote_bambu":
		var on_ground: bool = tgt["type"] == "voxel" or blocks.get_id(tgt.get("cell", Vector3i.ZERO)) == BW.DIRT
		if not on_ground:
			_toast("El bambú va en el suelo o en tierra")
			return false
		blocks.set_block(cell, BW.BAMBOO, 0)
		inv[sel] -= 1
		_toast("Brote de bambú plantado")
		_after_place()
		return true
	if sel == "puerta":
		var f := _facing()
		var axis := 1 if absf(f.x) > absf(f.z) else 0
		blocks.set_block(cell, BW.DOOR, axis, false)
		blocks.set_block(cell + Vector3i(0, 1, 0), BW.DOOR, axis | 4, false)
		blocks.flush()
		inv[sel] -= 1
		_after_place()
		return true
	var id: int = BW.FLOWER if sel in FLOWER_ITEMS else ITEM_BLOCK[sel]
	var param := 0
	if id == BW.FLOWER:
		param = FLOWER_ITEMS.find(sel)
	if id == BW.FRIDGE or id == BW.FREEZER or id == BW.OVEN or id == BW.STOVE or id == BW.PREP or id == BW.FURNACE or id == BW.ANVIL or id == BW.BED or id == BW.CHAIR or id == BW.SHELF or id == BW.DCHEST:
		var f3 := _facing()
		if absf(f3.x) > absf(f3.z):
			param = 2 if f3.x < 0.0 else 3
		else:
			param = 0 if f3.z < 0.0 else 1
	if id == BW.RAMP:
		var f2 := _facing()
		param = posmod(roundi(atan2(-f2.z, f2.x) / (PI * 0.5)), 4)
	blocks.set_block(cell, id, param)
	if id == BW.CHEST:
		chests[cell] = {}
		_toast("Cofre puesto · tócalo para abrirlo")
	elif id == BW.FRIDGE or id == BW.FREEZER:
		chests[cell] = {}
		_toast("Puesto · tócalo para guardar comida")
	elif id == BW.OVEN or id == BW.STOVE or id == BW.PREP:
		_toast("Puesto · tócalo para cocinar")
	elif id == BW.FURNACE or id == BW.ANVIL:
		_toast("Puesto · tócalo para ver sus recetas")
	elif id == BW.DCHEST or id == BW.BARREL:
		chests[cell] = {}
		_toast("Puesto · tócalo para guardar cosas (%d espacios)" % cap_of(id))
	elif id == BW.BOX:
		chests[cell] = carried_boxes.pop_back() if not carried_boxes.is_empty() else {}
		_toast("Caja puesta · rómpela para llevártela con su contenido")
	elif id == BW.SHELF:
		chests[cell] = {}
		_toast("Estante puesto · tócalo para guardar cosas")
	elif id == BW.BED:
		_toast("Cama puesta · tócala de noche para dormir")
	elif id == BW.CHAIR:
		_toast("Silla puesta · tócala para sentarte")
	inv[sel] -= 1
	if physics != null:
		physics.on_placed(cell, id)
	_after_place()
	return true


func _after_place() -> void:
	if fp != null and fp.active:
		fp.hands.swing("place")
	_refresh()


## ¿La celda choca con el cuerpo de Juli? Permite poner bloques bajo los pies al saltar.
func _overlaps_player(cell: Vector3i, hgt: float) -> bool:
	var pp := player.global_position
	var lo := Vector3(cell)
	var hi := lo + Vector3(1.0, hgt, 1.0)
	return pp.x + 0.3 > lo.x + 0.001 and pp.x - 0.3 < hi.x - 0.001 \
		and pp.z + 0.3 > lo.z + 0.001 and pp.z - 0.3 < hi.z - 0.001 \
		and pp.y + 1.4 > lo.y + 0.001 and pp.y < hi.y - 0.03


func held_name() -> String:
	if sel != "" and tools.get(sel, false):
		return "mano" if GearDB.is_armor(sel) else sel
	if sel != "" and int(inv.get(sel, 0)) > 0 and not ItemDB.is_food(sel):
		if ItemDB.is_seed(sel):
			return "semilla"
		if sel in PLACEABLE or sel in ItemDB.farm_items():
			return sel
	return "mano"


func _toggle_view() -> void:
	if fp == null or level._busy or panel_open:
		return
	fp.toggle()


func _cycle_reach() -> void:
	if fp != null:
		fp.cycle_reach()
		reach_btn.text = "Alcance %.1f" % fp.reach


func on_view_changed(v: bool) -> void:
	if touch:
		touch.hold_looks = v
	if crosshair:
		crosshair.text = "x" if v else "+"
		crosshair.add_theme_font_size_override("font_size", 24 if v else 30)
		crosshair.offset_left = -7 if v else -10
		crosshair.offset_top = -17 if v else -22
		crosshair.modulate = Color(1, 1, 1, 0.9) if v else Color(1, 1, 1, 0.45)
		crosshair.visible = true
	view_btn.text = "Vista: 1ª" if v else "Vista: 3ª"
	reach_btn.visible = v
	if v:
		reach_btn.text = "Alcance %.1f" % fp.reach


func _cycle_item(d: int) -> void:
	_cancel_ghost()
	invui.cycle(d)
	sel = invui.current_id()
	_refresh()


## Casa de madera 5x5 delante de Juli: paredes de tablón, esquinas de tronco, ventanas, puerta y tejado escalonado.
func _build_house() -> void:
	var f := _facing()
	var dir := Vector2i(signi(roundi(f.x)), 0) if absf(f.x) > absf(f.z) else Vector2i(0, signi(roundi(f.z)))
	if dir == Vector2i.ZERO:
		dir = Vector2i(0, -1)
	var pp := player.global_position
	var cx := floori(pp.x) + dir.x * 4
	var cz := floori(pp.z) + dir.y * 4
	var tops: Array = []
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			tops.append(terrain.column_top(cx + dx, cz + dz))
	var base_y: int = tops.max()
	if base_y - int(tops.min()) > 4:
		_toast("Terreno muy desnivelado")
		return
	if int(tops.min()) < 1:
		_toast("Aquí no: hay agua o lava")
		return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for y in range(base_y, base_y + 5):
				var c := Vector3i(cx + dx, y, cz + dz)
				if blocks.has_block(c) or terrain.solid_world(c):
					_toast("No hay espacio libre")
					return
	var door := Vector2i(-dir.x * 2, -dir.y * 2)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var wx := cx + dx
			var wz := cz + dz
			var col_top: int = terrain.column_top(wx, wz)
			for y in range(col_top, base_y):
				blocks.set_block(Vector3i(wx, y, wz), BW.DIRT, 0, false)
			var edge := absi(dx) == 2 or absi(dz) == 2
			var corner := absi(dx) == 2 and absi(dz) == 2
			if edge:
				var is_door := Vector2i(dx, dz) == door
				for y in 3:
					var cell := Vector3i(wx, base_y + y, wz)
					if is_door and y < 2:
						continue
					var bid := BW.LOG if corner else BW.PLANK
					var centered := (absi(dx) == 2 and dz == 0) or (absi(dz) == 2 and dx == 0)
					if y == 1 and centered and not is_door:
						bid = BW.GLASS
					blocks.set_block(cell, bid, 0, false)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			blocks.set_block(Vector3i(cx + dx, base_y + 3, cz + dz), BW.ROOF, 0, false)
			if absi(dx) <= 1 and absi(dz) <= 1:
				blocks.set_block(Vector3i(cx + dx, base_y + 4, cz + dz), BW.ROOF, 0, false)
	blocks.set_block(Vector3i(cx, base_y + 5, cz), BW.ROOF, 0, false)
	blocks.flush()
	inv["casa"] = int(inv.get("casa", 0)) - 1
	_toast("¡Casa construida!")
	_refresh()


func _regrow_berries(cell: Vector3i) -> void:
	if blocks.get_id(cell) == BW.PLANT and blocks.get_param(cell) == 2:
		blocks.set_block(cell, BW.PLANT, 8)


func _grow(cell: Vector3i) -> void:
	if blocks.get_id(cell) != BW.LEAVES:
		return
	blocks.remove_block(cell)
	blocks.spawn_tree(cell.x, cell.y, cell.z, 1, 1.0)


# ---------------------------------------------------------------- botín
func _ground_at(x: float, z: float, y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 2.5, z), Vector3(x, y - 8.0, z), 1)
	var r := level.get_world_3d().direct_space_state.intersect_ray(q)
	return r["position"].y if r else y


func _spawn_drop(kind: String, pos: Vector3, instant: bool = false) -> void:
	var mi := MeshInstance3D.new()
	match kind:
		"vara":
			mi.mesh = LowPoly.cyl(0.03, 0.035, 0.55, 5)
			mi.rotation = Vector3(randf_range(1.2, 1.9), randf() * TAU, randf_range(-0.4, 0.4))
		"semilla":
			mi.mesh = LowPoly.sphere(0.075, 6, 4)
		_:
			mi.mesh = LowPoly.box(Vector3(0.2, 0.2, 0.2))
			mi.rotation = Vector3(0, randf() * TAU, 0)
	var mat := StandardMaterial3D.new()
	var dcol := Color(0.6, 0.6, 0.6)
	if ItemDB.CROPS.has(kind):
		dcol = ItemDB.CROPS[kind][3]
	elif ItemDB.is_seed(kind):
		dcol = Color(0.78, 0.5, 0.2)
	mat.albedo_color = DROP_COLOR.get(kind, dcol)
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = pos
	level.add_child(mi)
	while drops.size() > 150:          # tope: se borran los más viejos
		var old: Dictionary = drops.pop_front()
		if is_instance_valid(old["node"]):
			old["node"].queue_free()
	if instant:
		drops.append({"node": mi, "kind": kind, "t": 0.7})
		return
	var ang := randf() * TAU
	var rr := randf_range(0.4, 1.2)
	var lx := pos.x + cos(ang) * rr
	var lz := pos.z + sin(ang) * rr
	var ly := _ground_at(lx, lz, pos.y) + 0.12
	var tw := create_tween()
	tw.tween_method(_drop_step.bind(mi, pos, Vector3(lx, ly, lz)), 0.0, 1.0, 0.55)
	drops.append({"node": mi, "kind": kind, "t": 0.7})


func _drop_step(t: float, mi: Node3D, start: Vector3, land: Vector3) -> void:
	if not is_instance_valid(mi):
		return
	var p := start.lerp(land, t)
	p.y += sin(t * PI) * 0.9
	mi.position = p


var _stuck_t := 0.0


## Al excavar la capa de arriba, las plantas, flores y hierba que estaban encima desaparecen (no quedan flotando).
func _clear_above(v: Vector3i) -> void:
	if not terrain.top_dug(v.x, v.z):
		return
	var wc: Vector3 = terrain.block_center(v)
	var cell := Vector3i(floori(wc.x), floori(wc.y), floori(wc.z))
	for dy in range(1, 5):
		var c := cell + Vector3i(0, dy, 0)
		var id: int = blocks.get_id(c)
		if id in [BW.FLOWER, BW.PLANT, BW.CROP, BW.BAMBOO, BW.TORCH]:
			var dn: String = blocks.drop_of(id)
			blocks.remove_block(c)
			if dn != "":
				_spawn_drop(dn, wc + Vector3(0, 0.6, 0))
		else:
			break
	for n in get_tree().get_nodes_in_group("scatter_mm"):
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var t: Transform3D = mm.get_instance_transform(i)
			if absf(t.origin.x - wc.x) < 0.8 and absf(t.origin.z - wc.z) < 0.8 and absf(t.origin.y - (wc.y + 0.5)) < 1.3:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), t.origin))


func _solid_cell(c: Vector3i) -> bool:
	return terrain.solid_world(c) or (blocks.has_block(c) and blocks.get_id(c) in [BW.STONE, BW.DIRT, BW.LOG, BW.PLANK, BW.FARM, BW.TABLE])


## Si Juli queda dentro de un bloque más de 1 s, la sube a la primera casilla libre.
func _unstick(delta: float) -> void:
	if player == null or level._busy:
		return
	var p: Vector3 = player.global_position + Vector3(0, 0.7, 0)
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	if not _solid_cell(c):
		_stuck_t = 0.0
		return
	_stuck_t += delta
	if _stuck_t < 1.0:
		return
	_stuck_t = 0.0
	for dy in range(1, 60):
		var t := Vector3i(c.x, c.y + dy, c.z)
		if not _solid_cell(t) and not _solid_cell(t + Vector3i(0, 1, 0)):
			player.global_position = Vector3(float(c.x) + 0.5, float(t.y) + 0.05, float(c.z) + 0.5)
			_toast("Te saqué de la pared")
			return


## Sin suelo debajo (se rompió el bloque que los sostenía) los objetos caen hasta apoyarse.
func _drop_gravity(d: Dictionary, n: Node3D, delta: float) -> void:
	var p := n.global_position
	var below := Vector3i(floori(p.x), floori(p.y - 0.14), floori(p.z))
	var vy := float(d.get("vy", 0.0))
	if _drop_solid(below):
		if vy < 0.0:
			p.y = float(below.y) + 1.12
			n.global_position = p
		d["vy"] = 0.0
		return
	vy = maxf(vy - 18.0 * delta, -30.0)
	d["vy"] = vy
	p.y += vy * delta
	if p.y < -40.0:
		n.queue_free()
		return
	n.global_position = p


func _drop_solid(c: Vector3i) -> bool:
	if terrain.solid_world(c):
		return true
	if blocks.has_block(c):
		return not (blocks.get_id(c) in [BW.FLOWER, BW.PLANT, BW.CROP, BW.BAMBOO, BW.TORCH])
	return false


func _update_drops(delta: float) -> void:
	var chest := player.global_position + Vector3(0, 0.8, 0)
	for d in drops.duplicate():
		var n: Node3D = d["node"]
		if not is_instance_valid(n):
			drops.erase(d)
			continue
		d["t"] -= delta
		d["age"] = float(d.get("age", 0.0)) + delta
		if float(d["age"]) > 0.6:
			_drop_gravity(d, n, delta)
		if d["t"] > 0.0:
			continue
		var dist := n.global_position.distance_to(chest)
		if dist < 1.7 and not has_room_for(str(d["kind"])):
			_full_toast_t -= delta
			if dist < 1.0 and _full_toast_t <= 0.0:
				_full_toast_t = 2.5
				_toast("Sin espacio: libera un hueco")
			continue
		if dist < 1.7:
			n.global_position = n.global_position.move_toward(chest, 7.0 * delta)
			if dist < 0.5:
				var k: String = d["kind"]
				inv[k] = int(inv.get(k, 0)) + 1
				n.queue_free()
				drops.erase(d)
				_toast("+1 " + _iname(k))
				_refresh()


func _burst(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 9
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9.0, 0)
	p.mesh = LowPoly.box(Vector3(0.07, 0.07, 0.07))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	p.material_override = m
	level.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- espacio (pilas de 64)
const STACK := 64
const CAP_INV := 36
const CAP_CHEST := 27


func cap_inv() -> int:
	return CAP_INV + (extras.cap_bonus() if extras != null else 0)


func cap_of(id: int) -> int:
	match id:
		BW.DCHEST:
			return 54
		BW.BARREL:
			return 18
		BW.BOX:
			return 9
	return CAP_CHEST
var _full_toast_t := 0.0


func slots_used(d: Dictionary) -> int:
	var n := 0
	for k in d.keys():
		var v := int(d[k])
		if v > 0:
			n += ceili(float(v) / float(STACK))
	return n


## Cuántas unidades de k caben todavía en el almacén d (límite cap casillas).
func fit_amount(d: Dictionary, k: String, want: int, cap: int) -> int:
	var cur := int(d.get(k, 0))
	var others := slots_used(d) - ceili(float(cur) / float(STACK))
	var allowed := (cap - others) * STACK - cur
	return clampi(allowed, 0, want)


func has_room_for(id: String, n: int = 1) -> bool:
	return fit_amount(inv, id, n, cap_inv()) >= n


## ¿Cabe el resultado de la receta una vez gastados los materiales?
func recipe_fits(r: Dictionary) -> bool:
	if r.get("tool", false) or not r.has("gives"):
		return true
	var tmp := inv.duplicate()
	for k in r["need"].keys():
		tmp[k] = int(tmp.get(k, 0)) - int(r["need"][k])
		if int(tmp[k]) <= 0:
			tmp.erase(k)
	return fit_amount(tmp, str(r["id"]), int(r["gives"]), cap_inv()) >= int(r["gives"])


func inv_slots_text() -> String:
	return "%d / %d" % [slots_used(inv), cap_inv()]


# ---------------------------------------------------------------- fabricar
func _can_craft(r: Dictionary) -> bool:
	if r.get("tool", false) and tools[r["id"]]:
		return false
	if r.has("req_type") and not _has_tool_type(str(r["req_type"]), int(r["req_tier"])):
		return false
	for k in r["need"].keys():
		if int(inv.get(k, 0)) < r["need"][k]:
			return false
	return true


func _craft(id: String, station: String = "") -> void:
	for r in RECIPES:
		if r["id"] == id and RecipeDB.station_of(r) != station:
			_toast("Se fabrica en: " + RecipeDB.title_of(RecipeDB.station_of(r)))
			return
		if r["id"] == id and _can_craft(r):
			if not recipe_fits(r):
				_toast("Sin espacio en tu barra")
				return
			for k in r["need"].keys():
				inv[k] = int(inv.get(k, 0)) - r["need"][k]
			if r.get("tool", false):
				tools[id] = true
				dur[id] = GearDB.max_dur(id)
				if GearDB.is_armor(id) and not equipped.has(GearDB.type_of(id)):
					equip(id)
			else:
				inv[id] = int(inv.get(id, 0)) + r["gives"]
			_toast("¡Hecho: " + _iname(id) + "!")
			add_xp(3.0)
	_refresh()


# ---------------------------------------------------------------- equipo y durabilidad
func _has_tool_type(type: String, min_tier: int) -> bool:
	for t in tools.keys():
		if tools[t] and GearDB.type_of(t) == type and GearDB.tier_index(t) >= min_tier:
			return true
	return false


func durability_fraction(id: String) -> float:
	if not tools.get(id, false):
		return -1.0
	var m := GearDB.max_dur(id)
	if m <= 0.0:
		return -1.0
	return clampf(float(dur.get(id, m)) / m, 0.0, 1.0)


func wear(id: String, amount: float) -> void:
	if not tools.get(id, false):
		return
	var m := GearDB.max_dur(id)
	var left: float = float(dur.get(id, m)) - amount
	if left > 0.0:
		dur[id] = left
		if invui:
			invui.refresh_hotbar()
		return
	_break(id)


func _break(id: String) -> void:
	tools[id] = false
	dur.erase(id)
	var ty := GearDB.type_of(id)
	if GearDB.is_armor(id) and equipped.get(ty, "") == id:
		equipped.erase(ty)
		_update_armor_visual()
	_toast("¡Se rompió: %s!" % _iname(id))
	_refresh()


func equip(id: String) -> void:
	if not GearDB.is_armor(id) or not tools.get(id, false):
		return
	equipped[GearDB.type_of(id)] = id
	_update_armor_visual()
	_refresh()


func unequip(slot: String) -> void:
	equipped.erase(slot)
	_update_armor_visual()
	_refresh()


func armor_total() -> int:
	var tot := 0
	for k in equipped.keys():
		tot += GearDB.defense(str(equipped[k]))
	return tot


func armor_reduction() -> float:
	return clampf(float(armor_total()) * GearDB.DEF_FACTOR, 0.0, 0.7)


## Cada golpe recibido desgasta un poco cada pieza puesta.
func wear_armor() -> void:
	for k in equipped.keys():
		wear(str(equipped[k]), 1.0)


func _update_armor_visual() -> void:
	if player != null and player.model != null and player.model.has_method("set_armor"):
		player.model.set_armor(equipped)
	if health:
		health.refresh_armor()


func _toggle_panel() -> void:
	if book_open:
		close_book()
		return
	if chest_open:
		_close_chest()
		return
	if station_open:
		if cooking and cooking.running:
			return
		_close_station()
		return
	if not panel_open and level._busy:
		return
	panel_open = not panel_open
	panel.visible = panel_open
	player.control_enabled = not panel_open
	if panel_open:
		level.touch.hide_controls()
	else:
		level.touch.show_controls()
	_refresh()


func _refresh() -> void:
	if inv_label == null or invui == null:
		return
	inv_label.visible = false
	tool_label.visible = false
	_check_discoveries()
	invui.sync()
	if sel != invui.current_id():
		if sel != "" and invui.owned(sel):
			invui.select_item(sel)
		else:
			sel = invui.current_id()
	invui.refresh_hotbar()
	if not panel_open:
		eat_btn.visible = sel != "" and ItemDB.is_food(sel) and int(inv.get(sel, 0)) > 0
		if eat_btn.visible:
			eat_btn.text = "Comer " + _iname(sel)
		return
	for c in panel_list.get_children():
		c.queue_free()
	panel_title.text = ("Espacio extra  %s" % inv_slots_text()) if tab == "Inventario" else "Espacio · " + tab
	for t in tab_btns.keys():
		tab_btns[t].modulate = Color(1.0, 0.9, 0.4) if t == tab else Color.WHITE
	match tab:
		"Inventario":
			invui.fill_panel(panel_list)
		"Equipo":
			_fill_equipment()
		"Fabricar":
			_fill_recipes(false)
		"Recetas":
			_fill_recipes(true)
		"Herramientas":
			for t in tools.keys():
				if not tools[t]:
					continue
				var l := Label.new()
				l.text = "%s  —  durabilidad %d / %d" % [_iname(t), int(dur.get(t, GearDB.max_dur(t))), int(GearDB.max_dur(t))]
				l.add_theme_font_size_override("font_size", 20)
				panel_list.add_child(l)
			_fill_items()
		_:
			_fill_items()
	eat_btn.visible = sel != "" and ItemDB.is_food(sel) and int(inv.get(sel, 0)) > 0 and not panel_open
	if eat_btn.visible:
		eat_btn.text = "Comer " + _iname(sel)


const JuliM := preload("res://scripts/world3d/juli_3d.gd")
var prev_yaw := 3.54
var prev_juli: Node3D


func _make_preview() -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(230, 330)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(230, 330)
	box.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.95)
	env.ambient_light_energy = 0.75
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.position = Vector3(0, 0.95, 3.7)
	vp.add_child(cam)
	cam.current = true
	prev_juli = JuliM.new()
	vp.add_child(prev_juli)
	prev_juli.rotation.y = prev_yaw
	prev_juli.set_armor(equipped)
	box.gui_input.connect(_prev_input)
	return box


func _prev_input(ev: InputEvent) -> void:
	var dx := 0.0
	if ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		dx = ev.relative.x
	elif ev is InputEventScreenDrag:
		dx = ev.relative.x
	if dx != 0.0 and prev_juli != null and is_instance_valid(prev_juli):
		prev_yaw += dx * 0.012
		prev_juli.rotation.y = prev_yaw


func _unequip_all() -> void:
	for slot in equipped.keys().duplicate():
		unequip(str(slot))


func _fill_equipment() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.add_child(_make_preview())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	panel_list.add_child(hb)
	var hint := Label.new()
	hint.text = "Arrastra a Juli para girarla"
	hint.add_theme_font_size_override("font_size", 16)
	hint.modulate = Color(1, 1, 1, 0.7)
	vb.add_child(hint)
	var any := false
	for t in tools.keys():
		if not tools[t] or not GearDB.is_armor(str(t)):
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := Label.new()
		var on: bool = equipped.get(GearDB.type_of(str(t)), "") == t
		l.text = "%s%s" % [_iname(str(t)), "  (puesta)" if on else ""]
		l.custom_minimum_size = Vector2(230, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 19)
		row.add_child(l)
		var b := Button.new()
		b.text = "Quitar" if on else "Ponerse"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 19)
		if on:
			b.pressed.connect(unequip.bind(GearDB.type_of(str(t))))
		else:
			b.pressed.connect(equip.bind(str(t)))
		row.add_child(b)
		vb.add_child(row)
	if any and not equipped.is_empty():
		var ba := Button.new()
		ba.text = "Quitar todo"
		ba.focus_mode = Control.FOCUS_NONE
		ba.add_theme_font_size_override("font_size", 19)
		ba.pressed.connect(_unequip_all)
		vb.add_child(ba)
	if not any:
		var e := Label.new()
		e.text = "Aún no tienes armadura. Se forja en la Mesa o el Yunque."
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.add_theme_font_size_override("font_size", 20)
		vb.add_child(e)


func _fill_items() -> void:
	var any := false
	for k in _all_items():
		if int(inv.get(k, 0)) <= 0 or ItemDB.tab_of(k) != tab:
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var l2 := Label.new()
		l2.text = "%s  x%d" % [_iname(k), inv[k]]
		if ItemDB.is_food(k):
			l2.text += "  (+%d hambre)" % ItemDB.food(k)
		l2.custom_minimum_size = Vector2(330, 0)
		l2.add_theme_font_size_override("font_size", 20)
		row.add_child(l2)
		if ItemDB.is_food(k) or k in PLACEABLE or k in ItemDB.farm_items():
			var b2 := Button.new()
			b2.text = "Comer" if ItemDB.is_food(k) else "Elegir"
			b2.focus_mode = Control.FOCUS_NONE
			b2.add_theme_font_size_override("font_size", 19)
			if ItemDB.is_food(k):
				b2.pressed.connect(_eat.bind(k))
			else:
				b2.pressed.connect(_select.bind(k))
			row.add_child(b2)
		panel_list.add_child(row)
	if not any and tab != "Herramientas":
		var e := Label.new()
		e.text = "Aún no tienes nada aquí."
		e.add_theme_font_size_override("font_size", 20)
		panel_list.add_child(e)


func _fill_recipes(info_only: bool, gear_only: bool = false) -> void:
	var hint := Label.new()
	hint.text = "Fabrica tocando una estación del mundo:\nMesa de trabajo, Horno de fundición o Yunque de herrero."
	hint.add_theme_font_size_override("font_size", 20)
	panel_list.add_child(hint)
	return
	var last_tier := ""
	for r in RECIPES:
		if not _recipe_open(r):
			continue
		if bool(r.get("gear", false)) != gear_only:
			continue
		if gear_only and str(r["tier"]) != last_tier:
			last_tier = str(r["tier"])
			var hl := Label.new()
			hl.text = "— " + last_tier.capitalize() + " —"
			hl.add_theme_font_size_override("font_size", 20)
			panel_list.add_child(hl)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var need: Array = []
		for k in r["need"].keys():
			need.append("%d %s" % [r["need"][k], _iname(k).to_lower()])
		var l := Label.new()
		var title: String = _iname(r["id"]) + (" x%d" % r["gives"] if r.has("gives") else "")
		l.text = "%s  ←  %s" % [title, ", ".join(need)]
		if GearDB.is_gear(r["id"]):
			l.text += "\n" + GearDB.describe(r["id"]) + " · durabilidad %d" % int(GearDB.max_dur(r["id"]))
		if r.has("req_type"):
			l.text += "\n(necesitas un %s%s)" % [r["req_type"], " de hierro o mejor" if int(r["req_tier"]) >= 3 else ""]
		l.custom_minimum_size = Vector2(380, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 19)
		row.add_child(l)
		if not info_only:
			var b := Button.new()
			b.text = "Ya la tienes" if (r.get("tool", false) and tools[r["id"]]) else "Hacer"
			b.disabled = not _can_craft(r)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 19)
			b.pressed.connect(_craft.bind(r["id"]))
			row.add_child(b)
		panel_list.add_child(row)


func _open_chest(c: Vector3i) -> void:
	if level._busy:
		return
	if not chests.has(c):
		chests[c] = {}
	chest_cell = c
	chest_open = true
	var cid: int = blocks.get_id(c)
	if cid == BW.FRIDGE:
		chest_title.text = "Refrigerador · la comida dura 4 veces más"
	elif cid == BW.FREEZER:
		chest_title.text = "Congelador · la comida dura 20 veces más"
	elif cid == BW.DCHEST:
		chest_title.text = "Cofre doble"
	elif cid == BW.BARREL:
		chest_title.text = "Barril"
	elif cid == BW.BOX:
		chest_title.text = "Caja"
	elif cid == BW.SHELF:
		chest_title.text = "Estante"
	else:
		chest_title.text = "Cofre rosa"
	panel_open = true
	chest_panel.visible = true
	player.control_enabled = false
	level.touch.hide_controls()
	_refresh_chest()


## Toque sobre un bloque con función (cofre, electrodomésticos, mesa de trabajo...). true si lo usó.
func _use_block(cell: Vector3i, id: int) -> bool:
	if id == BW.CHEST or id == BW.FRIDGE or id == BW.FREEZER or id == BW.DCHEST or id == BW.BARREL or id == BW.BOX:
		_open_chest(cell)
		return true
	if furn != null and furn.use(cell, id):
		return true
	if id == BW.OVEN:
		_open_station("horno")
		return true
	if id == BW.STOVE:
		_open_station("estufa")
		return true
	if id == BW.PREP:
		_open_station("mesa_prep")
		return true
	if id == BW.FURNACE:
		_open_book("fundicion")
		return true
	if id == BW.ANVIL:
		_open_book("yunque")
		return true
	return false


func _open_station(kind: String) -> void:
	if level._busy:
		return
	station_kind = kind
	station_open = true
	panel_open = true
	station_panel.visible = true
	player.control_enabled = false
	level.touch.hide_controls()
	_refresh_station()


func _open_book(st: String) -> void:
	if level._busy or book_open or station_open or chest_open:
		return
	book_open = true
	panel_open = true
	player.control_enabled = false
	level.touch.hide_controls()
	book.open(st)


func close_book() -> void:
	if not book_open:
		return
	book_open = false
	panel_open = false
	book.visible = false
	player.control_enabled = true
	level.touch.show_controls()
	_refresh()


## Pone la Mesa de trabajo junto a la cabaña la primera vez (rompe el círculo tablón ↔ mesa).
func place_start_table() -> void:
	var c := Vector3i(3, 0, 13)
	c.y = terrain.column_top(c.x, c.z)
	if blocks.get_id(c) == 0:
		blocks.set_block(c, BW.TABLE, 0)
		blocks.base[c] = blocks.blocks[c]


func _close_station() -> void:
	station_open = false
	panel_open = false
	station_panel.visible = false
	player.control_enabled = true
	level.touch.show_controls()
	_refresh()


func _refresh_station() -> void:
	if not station_open:
		return
	var lv := 0
	if cooking:
		lv = cooking.level()
		station_title.text = "%s — %s" % [Kitchen.STATIONS[station_kind]["title"], cooking.level_name()]
	else:
		station_title.text = Kitchen.STATIONS[station_kind]["title"]
	for c in station_list.get_children():
		c.queue_free()
	for r in Kitchen.STATIONS[station_kind]["recipes"]:
		var need: Array = []
		var ok := true
		for k in r["need"].keys():
			need.append("%d %s" % [r["need"][k], _iname(k).to_lower()])
			if int(inv.get(k, 0)) < int(r["need"][k]):
				ok = false
		var locked: bool = lv < int(r["level"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := Label.new()
		var txt := "%s (+%d hambre)  ←  %s" % [_iname(r["id"]), ItemDB.food(r["id"]), ", ".join(need)]
		if locked:
			txt = "%s — requiere %s" % [_iname(r["id"]), str(Kitchen.LEVEL_NAMES[int(r["level"])])]
		elif cooking and cooking.best_of(r["id"]) > 0:
			txt += "  · mejor: %d" % cooking.best_of(r["id"])
		l.text = txt
		l.custom_minimum_size = Vector2(430, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 19)
		if locked:
			l.modulate = Color(0.65, 0.65, 0.65)
		row.add_child(l)
		var b := Button.new()
		b.text = "Bloqueada" if locked else "Cocinar"
		b.disabled = locked or not ok
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(_cook.bind(r["id"]))
		row.add_child(b)
		station_list.add_child(row)


func _cook(id: String) -> void:
	if cooking == null or cooking.running:
		return
	for r in Kitchen.STATIONS[station_kind]["recipes"]:
		if r["id"] != id:
			continue
		if cooking.level() < int(r["level"]):
			return
		for k in r["need"].keys():
			if int(inv.get(k, 0)) < int(r["need"][k]):
				return
		cooking.start(r, station_kind)
		return


func _close_chest() -> void:
	chest_open = false
	panel_open = false
	chest_panel.visible = false
	chest_panel.theme = invui.theme
	player.control_enabled = true
	level.touch.show_controls()
	_refresh()


func _move_item(k: String, amount: int, to_chest: bool) -> void:
	var store: Dictionary = chests[chest_cell]
	var cid: int = blocks.get_id(chest_cell)
	if to_chest and (cid == BW.FRIDGE or cid == BW.FREEZER) and not ItemDB.is_food(k):
		_toast("Aquí solo cabe comida")
		return
	var from: Dictionary = inv if to_chest else store
	var dest: Dictionary = store if to_chest else inv
	var n: int = mini(amount, int(from.get(k, 0)))
	if n <= 0:
		return
	var fitted := fit_amount(dest, k, n, cap_of(blocks.get_id(chest_cell)) if to_chest else cap_inv())
	if fitted <= 0:
		_toast("Sin espacio: no se mueve nada")
		return
	n = fitted
	from[k] = int(from.get(k, 0)) - n
	if int(from[k]) <= 0:
		from.erase(k)
	dest[k] = int(dest.get(k, 0)) + n
	_refresh_chest()
	_refresh()


func _chest_row(k: String, qty: int, to_chest: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l := Label.new()
	l.text = "%s %d" % [_iname(k), qty]
	l.custom_minimum_size = Vector2(190, 0)
	l.add_theme_font_size_override("font_size", 19)
	row.add_child(l)
	var b1 := Button.new()
	b1.text = "→ 1" if to_chest else "← 1"
	var b2 := Button.new()
	b2.text = "→ todo" if to_chest else "← todo"
	for b in [b1, b2]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 18)
		row.add_child(b)
	b1.pressed.connect(_move_item.bind(k, 1, to_chest))
	b2.pressed.connect(_move_item.bind(k, 100000, to_chest))
	return row


func _refresh_chest() -> void:
	if chest_list == null or not chest_open:
		return
	for c in chest_list.get_children():
		c.queue_free()
	var store: Dictionary = chests.get(chest_cell, {})
	var h1 := Label.new()
	h1.text = "— Tu barra %s (guardar) —" % inv_slots_text()
	h1.add_theme_font_size_override("font_size", 20)
	chest_list.add_child(h1)
	var any := false
	var only_food: bool = blocks.get_id(chest_cell) == BW.FRIDGE or blocks.get_id(chest_cell) == BW.FREEZER
	for k in _all_items():
		if only_food and not ItemDB.is_food(k):
			continue
		if int(inv.get(k, 0)) > 0:
			chest_list.add_child(_chest_row(k, int(inv[k]), true))
			any = true
	if not any:
		var e1 := Label.new()
		e1.text = "(vacía)"
		chest_list.add_child(e1)
	var h2 := Label.new()
	h2.text = "— %s %d / %d (sacar) —" % [chest_title.text.get_slice(" ·", 0), slots_used(store), cap_of(blocks.get_id(chest_cell))]
	h2.add_theme_font_size_override("font_size", 20)
	chest_list.add_child(h2)
	any = false
	for k in _all_items():
		if int(store.get(k, 0)) > 0:
			chest_list.add_child(_chest_row(k, int(store[k]), false))
			any = true
	if not any:
		var e2 := Label.new()
		e2.text = "(vacío)"
		chest_list.add_child(e2)


func _page_button(t: String, d: int) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(_page.bind(d))
	return b


func _page(d: int) -> void:
	var items := _hotbar_items()
	var pages := maxi(1, ceili(float(items.size()) / float(PER_PAGE)))
	hot_page = posmod(hot_page + d, pages)
	var first := hot_page * PER_PAGE
	if first < items.size():
		sel = items[first]
	_refresh()


func _select(k: String) -> void:
	_cancel_ghost()
	sel = k
	_refresh()


# ---------------------------------------------------------------- interfaz
func _iname(k: String) -> String:
	if GearDB.is_gear(k):
		return GearDB.name_of(k)
	return NAMES.get(k, ItemDB.item_name(k))


func _all_items() -> Array:
	var out: Array = NAMES.keys()
	for k in ItemDB.ids():
		if not (k in out):
			out.append(k)
	return out


func _recipe_open(r: Dictionary) -> bool:
	return not r.get("locked", false) or unlocked.has(r["id"])


## Descubre recetas cuando el jugador consigue el objeto clave (ver RecipeDB.DISCOVER).
func _check_discoveries() -> void:
	for r in RECIPES:
		if not r.get("locked", false) or unlocked.has(r["id"]):
			continue
		var key := RecipeDB.discover_item(r)
		if key != "" and (int(inv.get(key, 0)) > 0 or bool(tools.get(key, false))):
			unlocked[r["id"]] = true
			_toast("Receta nueva: " + _iname(str(r["id"])))
			add_xp(5.0)
		elif bool(tools.get(str(r["id"]), false)) or int(inv.get(str(r["id"]), 0)) > 0:
			unlocked[r["id"]] = true


func unlock(id: String) -> void:
	if not unlocked.has(id):
		unlocked[id] = true
		_toast("Receta nueva: " + _iname(id))
		_refresh()


func _eat(k: String) -> void:
	if hunger == null or int(inv.get(k, 0)) <= 0 or not ItemDB.is_food(k):
		return
	if not hunger.eat(float(ItemDB.food(k))):
		_toast("Ya estás satisfecha")
		return
	inv[k] = int(inv[k]) - 1
	if int(inv[k]) <= 0:
		inv.erase(k)
	_toast("Comes: %s (+%d)" % [_iname(k), ItemDB.food(k)])
	_refresh()


func _set_tab(t: String) -> void:
	tab = t
	_refresh()


func _lbl(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _top_button(text: String, left: float, right: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = left
	b.offset_right = right
	b.offset_top = 16
	b.offset_bottom = 72
	b.pressed.connect(cb)
	return b


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 6
	add_child(hud)
	inv_label = _lbl(20)
	inv_label.position = Vector2(24, 60)
	inv_label.custom_minimum_size = Vector2(620, 0)
	inv_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(inv_label)
	tool_label = _lbl(19)
	tool_label.position = Vector2(24, 126)
	tool_label.modulate = Color(1, 1, 1, 0.85)
	hud.add_child(tool_label)
	var dot := _lbl(30)
	crosshair = dot
	dot.text = "+"
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -10
	dot.offset_top = -22
	dot.modulate = Color(1, 1, 1, 0.45)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dot)
	toast_label = _lbl(28)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -400
	toast_label.offset_right = 400
	toast_label.offset_top = -190
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toast_label)
	invui = InvUI.new()
	invui.name = "InventoryUI"
	add_child(invui)
	invui.setup(self)
	hotbar = invui.build_hotbar(hud)
	bag_btn = _top_button("Más espacio", -340, -170, _toggle_panel)
	bag_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bag_btn.offset_left = -95
	bag_btn.offset_right = 95
	bag_btn.offset_top = -138
	bag_btn.offset_bottom = -92
	bag_btn.add_theme_font_size_override("font_size", 20)
	bag_btn.theme = invui.theme
	tester = load("res://scripts/world3d/test_mode_3d.gd").new()
	add_child(tester)
	tester.setup(self)
	test_btn = _top_button("PROBAR JUEGO", -560, -250, _toggle_test)
	test_btn.offset_top = 84
	test_btn.offset_bottom = 136
	test_btn.add_theme_font_size_override("font_size", 20)
	hud.add_child(test_btn)
	vitals = load("res://scripts/world3d/vitals_3d.gd").new()
	vitals.setup(self, hud)
	creative = load("res://scripts/world3d/creative_3d.gd").new()
	add_child(creative)
	creative.setup(self, hud)
	weather = load("res://scripts/world3d/weather_3d.gd").new()
	add_child(weather)
	weather.setup(self)
	story = load("res://scripts/world3d/story_3d.gd").new()
	add_child(story)
	story.setup(self)
	adv_fx = load("res://scripts/world3d/adventure_fx_3d.gd").new()
	add_child(adv_fx)
	adv_fx.setup(self, story)
	story_btn = _top_button("Aventura Candy", 0, 0, story.start)
	story_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	story_btn.position = Vector2(14, 316)
	story_btn.size = Vector2(190, 44)
	story_btn.add_theme_font_size_override("font_size", 18)
	story_btn.visible = false
	hud.add_child(story_btn)
	story_reset_btn = _top_button("Reiniciar aventura", 0, 0, story.reset_adventure)
	story_reset_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	story_reset_btn.position = Vector2(14, 366)
	story_reset_btn.size = Vector2(190, 44)
	story_reset_btn.add_theme_font_size_override("font_size", 18)
	story_reset_btn.visible = false
	hud.add_child(story_reset_btn)
	extras = load("res://scripts/world3d/grid_craft_3d.gd").new()
	add_child(extras)
	extras.setup(self)
	extras_btn = _top_button("Crafteo", 0, 0, extras.open)
	extras_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	extras_btn.position = Vector2(14, 470)
	extras_btn.size = Vector2(190, 44)
	extras_btn.add_theme_font_size_override("font_size", 18)
	hud.add_child(extras_btn)
	physics = load("res://scripts/world3d/physics_3d.gd").new()
	add_child(physics)
	physics.setup(self)
	_load_cfg()
	dist_btn = _top_button("", 0, 0, _cycle_dist)
	dist_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	dist_btn.position = Vector2(14, 272)
	dist_btn.size = Vector2(190, 40)
	dist_btn.add_theme_font_size_override("font_size", 18)
	hud.add_child(dist_btn)
	_apply_dist(false)
	furn = load("res://scripts/world3d/furniture_3d.gd").new()
	add_child(furn)
	furn.setup(self, hud)
	map_btn = _top_button("Mapa", 0, 0, story.open_map)
	map_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	map_btn.position = Vector2(14, 416)
	map_btn.size = Vector2(190, 44)
	map_btn.add_theme_font_size_override("font_size", 18)
	map_btn.visible = false
	hud.add_child(map_btn)
	creative_btn = _top_button("Creativo", 0, 0, _toggle_creative)
	creative_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	creative_btn.position = Vector2(14, 172)
	creative_btn.size = Vector2(124, 44)
	creative_btn.add_theme_font_size_override("font_size", 18)
	hud.add_child(creative_btn)
	blocks_btn = _top_button("Bloques", 0, 0, creative.open)
	blocks_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	blocks_btn.position = Vector2(14, 224)
	blocks_btn.size = Vector2(124, 44)
	blocks_btn.add_theme_font_size_override("font_size", 18)
	blocks_btn.visible = false
	hud.add_child(blocks_btn)
	home_btn = Button.new()
	home_btn.focus_mode = Control.FOCUS_NONE
	home_btn.position = Vector2(14, 100)
	home_btn.custom_minimum_size = Vector2(64, 64)
	home_btn.size = Vector2(64, 64)
	home_btn.theme = invui.theme
	home_btn.pressed.connect(_go_home)
	var hi := HomeIcon.new()
	hi.set_anchors_preset(Control.PRESET_FULL_RECT)
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_btn.add_child(hi)
	hud.add_child(home_btn)
	hud.add_child(bag_btn)
	candy_btn = _top_button("Candy: Ven", -640, -460, _toggle_candy)
	hud.add_child(candy_btn)
	view_btn = _top_button("Vista: 3ª", -810, -650, _toggle_view)
	hud.add_child(view_btn)
	reach_btn = _top_button("Alcance 4.5", -1000, -820, _cycle_reach)
	reach_btn.visible = false
	hud.add_child(reach_btn)
	exit_btn = _top_button("Salir", -450, -350, _exit_underground)
	exit_btn.visible = false
	hud.add_child(exit_btn)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -260
	panel.offset_bottom = 260
	panel.visible = false
	panel.theme = invui.theme
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel_title = Label.new()
	panel_title.text = "Espacio extra"
	panel_title.add_theme_font_size_override("font_size", 28)
	box.add_child(panel_title)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 4)
	for t in ["Inventario", "Equipo"] + ItemDB.CATS.filter(func(c): return c != "Fabricar" and c != "Recetas"):
		var tb := Button.new()
		tb.text = "Espacio" if t == "Inventario" else t
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 18)
		tb.pressed.connect(_set_tab.bind(t))
		tabs.add_child(tb)
		tab_btns[t] = tb
	box.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	panel_list = VBoxContainer.new()
	panel_list.add_theme_constant_override("separation", 10)
	scroll.add_child(panel_list)
	box.add_child(scroll)
	var close := Button.new()
	close.text = "Cerrar"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(_toggle_panel)
	box.add_child(close)
	panel.add_child(box)
	hud.add_child(panel)
	chest_panel = PanelContainer.new()
	chest_panel.theme = invui.theme
	chest_panel.custom_minimum_size = Vector2(620, 0)
	chest_panel.set_anchors_preset(Control.PRESET_CENTER)
	chest_panel.offset_left = -330
	chest_panel.offset_right = 330
	chest_panel.offset_top = -250
	chest_panel.offset_bottom = 250
	chest_panel.visible = false
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 10)
	chest_title = Label.new()
	chest_title.text = "Cofre rosa"
	chest_title.add_theme_font_size_override("font_size", 28)
	cbox.add_child(chest_title)
	var cscroll := ScrollContainer.new()
	cscroll.custom_minimum_size = Vector2(0, 360)
	chest_list = VBoxContainer.new()
	chest_list.add_theme_constant_override("separation", 6)
	cscroll.add_child(chest_list)
	cbox.add_child(cscroll)
	var cclose := Button.new()
	cclose.text = "Cerrar"
	cclose.focus_mode = Control.FOCUS_NONE
	cclose.add_theme_font_size_override("font_size", 22)
	cclose.pressed.connect(_close_chest)
	cbox.add_child(cclose)
	chest_panel.add_child(cbox)
	hud.add_child(chest_panel)
	book = BookUI.new()
	book.name = "RecipeBook"
	hud.add_child(book)
	book.setup(self)
	station_panel = PanelContainer.new()
	station_panel.theme = invui.theme
	station_panel.custom_minimum_size = Vector2(620, 0)
	station_panel.set_anchors_preset(Control.PRESET_CENTER)
	station_panel.offset_left = -330
	station_panel.offset_right = 330
	station_panel.offset_top = -250
	station_panel.offset_bottom = 250
	station_panel.visible = false
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 10)
	station_title = Label.new()
	station_title.add_theme_font_size_override("font_size", 28)
	sbox.add_child(station_title)
	var sscroll := ScrollContainer.new()
	sscroll.custom_minimum_size = Vector2(0, 360)
	station_list = VBoxContainer.new()
	station_list.add_theme_constant_override("separation", 8)
	sscroll.add_child(station_list)
	sbox.add_child(sscroll)
	var sclose := Button.new()
	sclose.text = "Cerrar"
	sclose.focus_mode = Control.FOCUS_NONE
	sclose.add_theme_font_size_override("font_size", 22)
	sclose.pressed.connect(_close_station)
	sbox.add_child(sclose)
	station_panel.add_child(sbox)
	hud.add_child(station_panel)
	prog_bar = ProgressBar.new()
	prog_bar.custom_minimum_size = Vector2(96, 14)
	prog_bar.size = Vector2(96, 14)
	prog_bar.min_value = 0.0
	prog_bar.max_value = 1.0
	prog_bar.show_percentage = false
	prog_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_bar.visible = false
	hud.add_child(prog_bar)
	cancel_btn = Button.new()
	cancel_btn.text = "✕ Cancelar"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.add_theme_font_size_override("font_size", 24)
	cancel_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cancel_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cancel_btn.offset_top = -150
	cancel_btn.offset_bottom = -90
	cancel_btn.visible = false
	cancel_btn.pressed.connect(_cancel_ghost)
	hud.add_child(cancel_btn)
	eat_btn = Button.new()
	eat_btn.text = "Comer"
	eat_btn.focus_mode = Control.FOCUS_NONE
	eat_btn.add_theme_font_size_override("font_size", 24)
	eat_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	eat_btn.offset_left = 24
	eat_btn.offset_right = 260
	eat_btn.offset_top = -140
	eat_btn.offset_bottom = -80
	eat_btn.visible = false
	eat_btn.pressed.connect(func(): _eat(sel))
	hud.add_child(eat_btn)
	quick_btn = Button.new()
	quick_btn.text = "Colocar: con previa"
	quick_btn.focus_mode = Control.FOCUS_NONE
	quick_btn.add_theme_font_size_override("font_size", 20)
	quick_btn.position = Vector2(24, 164)
	quick_btn.pressed.connect(_toggle_quick)
	quick_btn.visible = false
	hud.add_child(quick_btn)
	_build_pause_menu(hud)
	_apply_controls()


func _toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.1)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


const CFG := "user://entre_paginas_cfg.json"
const DIST_NAMES := ["Auto", "Cerca", "Media", "Lejos"]


func _load_cfg() -> void:
	if not FileAccess.file_exists(CFG):
		return
	var f := FileAccess.open(CFG, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) == TYPE_DICTIONARY:
		render_pref = clampi(int(d.get("render", -1)), -1, 2)
		opt_btn = clampf(float(d.get("btn", 1.0)), 0.7, 1.5)
		opt_walk = clampf(float(d.get("walk", 1.0)), 0.5, 2.0)
		opt_run = clampf(float(d.get("run", 1.0)), 0.5, 2.0)
		opt_jump = clampf(float(d.get("jump", 1.0)), 0.6, 1.6)
		opt_sens = clampf(float(d.get("sens", 1.0)), 0.4, 2.5)
		opt_fov = clampf(float(d.get("fov", 0.0)), -10.0, 30.0)


func _save_cfg() -> void:
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"render": render_pref, "btn": opt_btn, "walk": opt_walk, "run": opt_run, "jump": opt_jump, "sens": opt_sens, "fov": opt_fov}))
		f.close()


func _apply_controls() -> void:
	if level != null and level.touch != null:
		level.touch.set_btn_scale(opt_btn)
	if player != null:
		player.walk_speed = 3.9 * opt_walk
		player.run_speed = 6.7 * opt_run
		player.jump_scale = opt_jump
	if rig != null:
		rig.sens = opt_sens
		rig.set_fov_bonus(opt_fov)


func _slider_theme() -> Theme:
	var th := Theme.new()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.35, 0.5, 0.35, 0.55)
	track.set_corner_radius_all(6)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	th.set_stylebox("slider", "HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.78, 0.5)
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 7
	fill.content_margin_bottom = 7
	th.set_stylebox("grabber_area", "HSlider", fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	for y in range(40):
		for x in range(40):
			var dd := Vector2(float(x) - 19.5, float(y) - 19.5).length()
			if dd < 18.0:
				img.set_pixel(x, y, Color(1.0, 0.97, 0.85) if dd < 14.0 else Color(0.3, 0.5, 0.3))
	var tex := ImageTexture.create_from_image(img)
	th.set_icon("grabber", "HSlider", tex)
	th.set_icon("grabber_highlight", "HSlider", tex)
	th.set_icon("grabber_disabled", "HSlider", tex)
	return th


func _slider_row(parent: Node, title: String, mn: float, mx: float, stp: float, key: String) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 19)
	parent.add_child(l)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = stp
	sl.value = float(get("opt_" + key))
	sl.custom_minimum_size = Vector2(500, 44)
	sl.theme = _slider_theme()
	sl.focus_mode = Control.FOCUS_NONE
	l.text = _opt_text(title, float(sl.value), key)
	sl.value_changed.connect(_on_slider.bind(key, title, l))
	sl.drag_ended.connect(_on_slider_end)
	parent.add_child(sl)


func _opt_text(title: String, v: float, key: String) -> String:
	if key == "fov":
		return "%s: %+d°" % [title, int(v)]
	return "%s: ×%.2f" % [title, v]


func _on_slider(v: float, key: String, title: String, l: Label) -> void:
	set("opt_" + key, v)
	l.text = _opt_text(title, v, key)
	_apply_controls()


func _on_slider_end(_changed: bool) -> void:
	_save_cfg()


func _menu_btn(parent: Node, b: Button, closes: bool) -> void:
	if b.get_parent() != null:
		b.get_parent().remove_child(b)
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.offset_left = 0
	b.offset_top = 0
	b.offset_right = 0
	b.offset_bottom = 0
	b.custom_minimum_size = Vector2(250, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.theme = invui.theme
	if closes:
		for cn in b.pressed.get_connections():
			var cb: Callable = cn["callable"]
			b.pressed.disconnect(cb)
			b.pressed.connect(_menu_run.bind(cb))
	parent.add_child(b)


func _menu_run(cb: Callable) -> void:
	_close_settings()
	cb.call()


func _build_pause_menu(hud: CanvasLayer) -> void:
	settings_btn = _top_button("Pausa", 0, 0, _open_settings)
	settings_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	settings_btn.position = Vector2(24, 164)
	settings_btn.size = Vector2(170, 40)
	settings_btn.add_theme_font_size_override("font_size", 18)
	hud.add_child(settings_btn)
	settings_panel = PanelContainer.new()
	settings_panel.theme = invui.theme
	settings_panel.visible = false
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	settings_panel.add_child(vb)
	var title := Label.new()
	title.text = "Menú de juego"
	title.add_theme_font_size_override("font_size", 28)
	vb.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)
	var names := ["Configuración", "Mundo y partida", "Pruebas"]
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	vb.add_child(body)
	for i in range(3):
		var tb := Button.new()
		tb.text = str(names[i])
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 19)
		tb.custom_minimum_size = Vector2(160, 46)
		tb.pressed.connect(_menu_tab.bind(i))
		tabs.add_child(tb)
		menu_tabs.append(tb)
		if i == 0:
			var vsec := VBoxContainer.new()
			vsec.add_theme_constant_override("separation", 6)
			body.add_child(vsec)
			menu_secs.append(vsec)
		else:
			var gsec := GridContainer.new()
			gsec.columns = 2
			gsec.add_theme_constant_override("h_separation", 10)
			gsec.add_theme_constant_override("v_separation", 10)
			body.add_child(gsec)
			menu_secs.append(gsec)
	var s0: Node = menu_secs[0]
	_slider_row(s0, "Tamaño de botones", 0.7, 1.5, 0.05, "btn")
	_slider_row(s0, "Velocidad al caminar", 0.5, 2.0, 0.05, "walk")
	_slider_row(s0, "Velocidad al correr", 0.5, 2.0, 0.05, "run")
	_slider_row(s0, "Fuerza de salto", 0.6, 1.6, 0.05, "jump")
	_slider_row(s0, "Sensibilidad de cámara", 0.4, 2.5, 0.05, "sens")
	_slider_row(s0, "Campo de visión", -10.0, 30.0, 1.0, "fov")
	var s1: Node = menu_secs[1]
	_menu_btn(s1, creative_btn, true)
	_menu_btn(s1, blocks_btn, true)
	_menu_btn(s1, dist_btn, false)
	_menu_btn(s1, story_btn, true)
	_menu_btn(s1, story_reset_btn, true)
	_menu_btn(s1, map_btn, true)
	_menu_btn(s1, extras_btn, true)
	_menu_btn(s1, candy_btn, false)
	var s2: Node = menu_secs[2]
	_menu_btn(s2, test_btn, true)
	_menu_btn(s2, reach_btn, false)
	var cl := Button.new()
	cl.text = "Cerrar"
	cl.focus_mode = Control.FOCUS_NONE
	cl.add_theme_font_size_override("font_size", 22)
	cl.pressed.connect(_close_settings)
	vb.add_child(cl)
	hud.add_child(settings_panel)
	_menu_tab(0)


func _menu_tab(i: int) -> void:
	for k in range(menu_secs.size()):
		(menu_secs[k] as Control).visible = (k == i)
		(menu_tabs[k] as Button).modulate = Color(1.0, 0.9, 0.4) if k == i else Color.WHITE


func _open_settings() -> void:
	if _settings_open or panel_open or not player.control_enabled or level._busy:
		return
	_settings_open = true
	panel_open = true
	player.control_enabled = false
	level.touch.hide_controls()
	settings_panel.visible = true
	settings_panel.reset_size()
	if settings_panel.has_meta("fit"):
		settings_panel.remove_meta("fit")
	_fit_panel(settings_panel)


func _close_settings() -> void:
	if not _settings_open:
		return
	_settings_open = false
	settings_panel.visible = false
	panel_open = false
	player.control_enabled = true
	level.touch.show_controls()
	_save_cfg()


func _cycle_dist() -> void:
	render_pref += 1
	if render_pref > 2:
		render_pref = -1
	_save_cfg()
	_apply_dist(true)


func _apply_dist(announce: bool) -> void:
	dist_btn.text = "Distancia: " + DIST_NAMES[render_pref + 1]
	if level != null and level.has_method("set_render_pref"):
		level.set_render_pref(render_pref)
	if announce:
		_toast("Distancia de dibujado: " + DIST_NAMES[render_pref + 1])


func _toggle_candy() -> void:
	var c = level.get("candy")
	if c == null or not c.has_method("set_stay"):
		return
	if story != null and story.state >= story.CANDY_TAKEN:
		_toast("Candy no está: se la llevaron")
		return
	c.set_stay(not c.stay)
	candy_btn.text = "Candy: Quieta" if c.stay else "Candy: Ven"
	_toast("Candy te espera aquí" if c.stay else "Candy te sigue")


func _exit_underground() -> void:
	player.global_position = Vector3(0, 0.4, 6.5)
	player.velocity = Vector3.ZERO
	_toast("De vuelta en la superficie")
