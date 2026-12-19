extends Node
## Supervivencia en la cabaña 3D (versión de bloques):
## - Golpea (G / X o botón GOLPE) árboles de cubos, tierra, piedra y minerales.
## - Pon bloques (B o botón PONER): tablones, troncos, piedra, rampas de techo, ventanas, antorchas.
## - Fabrica en la Mochila (C). Semillas: plántalas en tierra y crece un árbol.
## Todo es de esta sesión (no toca el guardado de la historia).

const LowPoly := preload("res://scripts/world3d/lowpoly.gd")
const BW := preload("res://scripts/world3d/block_world.gd")

const RECIPES := [
	{"id": "tablon", "gives": 4, "need": {"tronco": 1}},
	{"id": "vara", "gives": 4, "need": {"tablon": 2}},
	{"id": "rampa", "gives": 4, "need": {"tablon": 3}},
	{"id": "ventana", "gives": 2, "need": {"vara": 4}},
	{"id": "antorcha", "gives": 4, "need": {"vara": 1, "carbon": 1}},
	{"id": "cofre", "gives": 1, "need": {"tablon": 8, "pigmento": 4}},
	{"id": "pigmento", "gives": 2, "need": {"flor_rosa": 1}},
	{"id": "camino", "gives": 4, "need": {"piedra": 2}},
	{"id": "puente", "gives": 4, "need": {"tablon": 3, "vara": 2}},
	{"id": "casa", "gives": 1, "need": {"tablon": 24, "rampa": 4, "ventana": 2}},
	{"id": "hacha", "tool": true, "need": {"vara": 2, "tablon": 3}},
	{"id": "pala", "tool": true, "need": {"vara": 2, "tablon": 2}},
	{"id": "pico", "tool": true, "need": {"vara": 2, "tablon": 3}},
]
const NAMES := {"tronco": "Tronco", "tablon": "Tablón", "vara": "Vara", "semilla": "Semilla", "piedra": "Piedra",
	"tierra": "Tierra", "carbon": "Carbón", "cobre": "Cobre", "diamante": "Diamante", "rampa": "Rampa de techo",
	"ventana": "Ventana", "antorcha": "Antorcha", "pigmento": "Pigmento rosa", "cofre": "Cofre rosa", "flor_rosa": "Flor rosa", "flor_amarilla": "Flor amarilla",
	"flor_azul": "Flor azul", "flor_roja": "Flor roja", "camino": "Camino", "puente": "Puente", "casa": "Casa", "hacha": "Hacha", "pala": "Pala", "pico": "Pico", "mano": "Mano"}
const PLACEABLE := ["tronco", "tablon", "piedra", "tierra", "rampa", "ventana", "antorcha", "semilla", "cofre",
	"camino", "puente", "casa", "flor_rosa", "flor_amarilla", "flor_azul", "flor_roja"]
const FLOWER_ITEMS := ["flor_rosa", "flor_amarilla", "flor_azul", "flor_roja"]
const ITEM_BLOCK := {"tronco": BW.LOG, "tablon": BW.PLANK, "piedra": BW.STONE, "tierra": BW.DIRT,
	"rampa": BW.RAMP, "ventana": BW.GLASS, "antorcha": BW.TORCH, "cofre": BW.CHEST, "camino": BW.PATH, "puente": BW.BRIDGE}
const DROP_COLOR := {"tronco": Color(0.45, 0.3, 0.17), "tablon": Color(0.75, 0.55, 0.32), "piedra": Color(0.55, 0.56, 0.62),
	"tierra": Color(0.5, 0.34, 0.21), "carbon": Color(0.15, 0.15, 0.17), "cobre": Color(0.8, 0.46, 0.25),
	"diamante": Color(0.4, 0.92, 0.95), "rampa": Color(0.4, 0.36, 0.66), "ventana": Color(0.7, 0.88, 0.98),
	"antorcha": Color(1.0, 0.7, 0.25), "vara": Color(0.5, 0.32, 0.18), "pigmento": Color(1.0, 0.45, 0.70), "flor_rosa": Color(1.0, 0.45, 0.70), "flor_amarilla": Color(1.0, 0.86, 0.2),
	"flor_azul": Color(0.35, 0.55, 1.0), "flor_roja": Color(0.92, 0.18, 0.18), "camino": Color(0.6, 0.57, 0.5), "puente": Color(0.66, 0.47, 0.28), "casa": Color(0.7, 0.5, 0.3), "cofre": Color(0.9, 0.4, 0.62), "semilla": Color(0.78, 0.5, 0.2)}
const MINERAL_CAT := {"tierra": "tierra", "piedra": "piedra", "carbon": "mena", "cobre": "mena", "diamante": "mena"}
# daño por golpe: herramienta -> tipo de material
const POWER := {
	"mano": {"madera": 1.0, "hoja": 1.0, "tierra": 0.34, "piedra": 0.0, "mena": 0.0},
	"hacha": {"madera": 3.0, "hoja": 1.0, "tierra": 0.6, "piedra": 0.0, "mena": 0.0},
	"pala": {"madera": 1.0, "hoja": 1.0, "tierra": 2.0, "piedra": 0.5, "mena": 0.0},
	"pico": {"madera": 1.5, "hoja": 1.0, "tierra": 1.0, "piedra": 3.0, "mena": 2.0},
}
const HP := {"madera": 3.0, "hoja": 0.8, "tierra": 2.0, "piedra": 3.0, "mena": 4.0}
const HIT_COOLDOWN := 0.4
const REACH := 3.6

var level: Node3D
var terrain: Node3D
var blocks: Node3D
var player: CharacterBody3D
var rig: Node3D
var inv := {}
var tools := {"hacha": false, "pala": false, "pico": false}
var sel := ""
var prog_voxel := {}
var prog_block := {}
var drops: Array = []
var target: Dictionary = {}
var swing := 0.0
var cd := 0.0
var panel_open := false
var chests := {}          # Vector3i -> {item: cantidad}
var chest_cell := Vector3i.ZERO
var chest_open := false
var chest_panel: PanelContainer
var chest_list: VBoxContainer
var chest_title: Label

var inv_label: Label
var tool_label: Label
var toast_label: Label
var panel: PanelContainer
var panel_list: VBoxContainer
var hotbar: HBoxContainer
var exit_btn: Button
var candy_btn: Button
var hot_page := 0
var fp: Node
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
	player = lvl.player
	rig = lvl.rig
	player.floor_max_angle = deg_to_rad(52.0)   # para subir las rampas de techo
	blocks.drop_requested.connect(_spawn_drop)
	_ensure_actions()
	_build_hud()
	_build_marker()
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
		if i >= 0 and i < PER_PAGE:
			var items := _hotbar_items()
			var idx := hot_page * PER_PAGE + i
			if idx < items.size():
				sel = items[idx]
				_refresh()
		elif event.keycode == KEY_Q or event.keycode == KEY_E:
			_page(-1 if event.keycode == KEY_Q else 1)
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
	target = _aim() if free else {}
	_update_marker()
	if free and cd <= 0.0 and Input.is_action_pressed("hit"):
		cd = HIT_COOLDOWN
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
	_update_drops(delta)
	var under: bool = player.global_position.y < -1.2 or terrain.covered(player.global_position)
	var night := 0.0
	var dn = level.get("daynight")
	if dn != null:
		night = dn.night_amount
	torch.visible = under or (night > 0.5 and int(inv.get("antorcha", 0)) > 0)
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
		return _resolve(fp.ray_result(), cam.global_position, fp.reach)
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
		var v = terrain.voxel_from_hit(p, n)
		if v == null:
			return {}
		var pl := p + n * 0.03
		return {"type": "voxel", "voxel": v, "place": Vector3i(floori(pl.x), floori(pl.y), floori(pl.z))}
	if col.has_meta("blk"):
		var q := p - n * 0.02
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		if not blocks.has_block(c):
			return {}
		var ax := absf(n.x)
		var ay := absf(n.y)
		var az := absf(n.z)
		var step := Vector3i.ZERO
		if ax >= ay and ax >= az:
			step.x = 1 if n.x > 0 else -1
		elif ay >= az:
			step.y = 1 if n.y > 0 else -1
		else:
			step.z = 1 if n.z > 0 else -1
		return {"type": "block", "cell": c, "place": c + step}
	return {}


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
	if target.is_empty() or (fp != null and fp.active):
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
		if tools[t] and POWER[t][cat] > bp:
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
		return
	if target["type"] == "voxel":
		_hit_voxel(target["voxel"])
	else:
		_hit_cell(target["cell"])


func _hit_cell(c: Vector3i) -> void:
	var id: int = blocks.get_id(c)
	var cat: String = blocks.cat_of(id)
	if id == BW.CHEST and not chests.get(c, {}).is_empty():
		_toast("Vacía el cofre antes de romperlo")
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
		BW.LOG, BW.PLANK, BW.RAMP, BW.ROOF:
			bc = Color(0.55, 0.38, 0.2)
		BW.STONE:
			bc = Color(0.55, 0.56, 0.62)
		BW.DIRT:
			bc = Color(0.5, 0.34, 0.21)
		BW.GLASS:
			bc = Color(0.7, 0.88, 0.98)
		BW.CHEST:
			bc = Color(0.93, 0.46, 0.66)
		BW.PATH:
			bc = Color(0.6, 0.57, 0.5)
		BW.BRIDGE:
			bc = Color(0.66, 0.47, 0.28)
		BW.FLOWER:
			bc = DROP_COLOR[FLOWER_ITEMS[lparam & 3]]
		BW.LEAVES:
			if lparam >= 4 and lparam < 8:
				bc = Color(1.0, 0.55, 0.72)
	_burst(ctr, bc)
	if prog >= HP[cat]:
		prog_block.erase(c)
		var kind: String = blocks.drop_of(id)
		if id == BW.LEAVES and lparam >= 4 and lparam < 8 and randf() < 0.45:
			kind = "pigmento"
		if id == BW.CHEST:
			chests.erase(c)
		if id == BW.FLOWER:
			kind = FLOWER_ITEMS[lparam & 3]
		blocks.remove_block(c)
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
	if prog >= HP[cat]:
		prog_voxel.erase(v)
		terrain.dig(v)
		_spawn_drop(kind, c + Vector3(0, 0.3, 0))
	else:
		prog_voxel[v] = prog


# ---------------------------------------------------------------- poner
func _hotbar_items() -> Array:
	var out: Array = []
	for k in PLACEABLE:
		if int(inv.get(k, 0)) > 0:
			out.append(k)
	return out


func _do_place() -> void:
	if not target.is_empty() and target["type"] == "block" and blocks.get_id(target["cell"]) == BW.CHEST:
		_open_chest(target["cell"])
		return
	if sel == "" or int(inv.get(sel, 0)) <= 0:
		_toast("Elige algo de tu inventario abajo")
		return
	if sel == "casa":
		_build_house()
		return
	if target.is_empty():
		return
	var cell: Vector3i = target["place"]
	if blocks.has_block(cell) or terrain.solid_world(cell):
		_toast("Ahí no cabe")
		return
	if sel == "semilla":
		var on_dirt: bool = target["type"] == "voxel" or blocks.get_id(target.get("cell", Vector3i.ZERO)) == BW.DIRT
		if not on_dirt:
			_toast("La semilla va en la tierra")
			return
		blocks.set_block(cell, BW.LEAVES, 1)
		get_tree().create_timer(22.0).timeout.connect(_grow.bind(cell))
		inv[sel] -= 1
		_toast("Brote plantado")
		_refresh()
		return
	var id: int = BW.FLOWER if sel in FLOWER_ITEMS else ITEM_BLOCK[sel]
	if id != BW.TORCH and id != BW.RAMP and id != BW.FLOWER:
		if _overlaps_player(cell, 0.5 if id == BW.BRIDGE else 1.0):
			_toast("Muévete, estás en medio")
			return
	if fp != null and fp.active:
		fp.hands.swing("place")
	var param := 0
	if id == BW.FLOWER:
		param = FLOWER_ITEMS.find(sel)
	if id == BW.RAMP:
		var f := _facing()
		param = posmod(roundi(atan2(-f.z, f.x) / (PI * 0.5)), 4)
	blocks.set_block(cell, id, param)
	if id == BW.CHEST:
		chests[cell] = {}
		_toast("Cofre puesto · apúntalo y toca PONER para abrirlo")
	inv[sel] -= 1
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
	if sel != "" and int(inv.get(sel, 0)) > 0:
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
	if crosshair:
		crosshair.visible = not v
	view_btn.text = "Vista: 1ª" if v else "Vista: 3ª"
	reach_btn.visible = v
	if v:
		reach_btn.text = "Alcance %.1f" % fp.reach


func _cycle_item(d: int) -> void:
	var items := _hotbar_items()
	if items.is_empty():
		return
	var i := items.find(sel)
	sel = items[posmod(i + d, items.size())]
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


func _spawn_drop(kind: String, pos: Vector3) -> void:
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
	mat.albedo_color = DROP_COLOR.get(kind, Color(0.6, 0.6, 0.6))
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = pos
	level.add_child(mi)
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


func _update_drops(delta: float) -> void:
	var chest := player.global_position + Vector3(0, 0.8, 0)
	for d in drops.duplicate():
		var n: Node3D = d["node"]
		if not is_instance_valid(n):
			drops.erase(d)
			continue
		d["t"] -= delta
		if d["t"] > 0.0:
			continue
		var dist := n.global_position.distance_to(chest)
		if dist < 1.7:
			n.global_position = n.global_position.move_toward(chest, 7.0 * delta)
			if dist < 0.5:
				var k: String = d["kind"]
				inv[k] = int(inv.get(k, 0)) + 1
				n.queue_free()
				drops.erase(d)
				_toast("+1 " + NAMES.get(k, k))
				if sel == "" and k in PLACEABLE:
					sel = k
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


# ---------------------------------------------------------------- fabricar
func _can_craft(r: Dictionary) -> bool:
	if r.get("tool", false) and tools[r["id"]]:
		return false
	for k in r["need"].keys():
		if int(inv.get(k, 0)) < r["need"][k]:
			return false
	return true


func _craft(id: String) -> void:
	for r in RECIPES:
		if r["id"] == id and _can_craft(r):
			for k in r["need"].keys():
				inv[k] = int(inv.get(k, 0)) - r["need"][k]
			if r.get("tool", false):
				tools[id] = true
			else:
				inv[id] = int(inv.get(id, 0)) + r["gives"]
				if sel == "" and id in PLACEABLE:
					sel = id
			_toast("¡Hecho: " + NAMES[id] + "!")
	_refresh()


func _toggle_panel() -> void:
	if chest_open:
		_close_chest()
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
	if inv_label == null:
		return
	var parts: Array = []
	for k in NAMES.keys():
		if int(inv.get(k, 0)) > 0:
			parts.append("%s %d" % [NAMES[k], inv[k]])
	inv_label.text = "  ·  ".join(parts) if parts.size() > 0 else "Mochila vacía: golpea un árbol"
	var have: Array = []
	for t in tools.keys():
		if tools[t]:
			have.append(NAMES[t])
	tool_label.text = "Herramientas: " + (", ".join(have) if have.size() > 0 else "solo las manos")
	# barra de bloques para poner
	var items := _hotbar_items()
	if sel != "" and not (sel in items):
		sel = items[0] if items.size() > 0 else ""
	if sel == "" and items.size() > 0:
		sel = items[0]
	for c in hotbar.get_children():
		c.queue_free()
	var pages := maxi(1, ceili(float(items.size()) / float(PER_PAGE)))
	var si := items.find(sel)
	if si >= 0:
		hot_page = si / PER_PAGE
	hot_page = clampi(hot_page, 0, pages - 1)
	if pages > 1:
		hotbar.add_child(_page_button("◀", -1))
	for n in range(hot_page * PER_PAGE, mini(items.size(), (hot_page + 1) * PER_PAGE)):
		var k: String = items[n]
		var b := Button.new()
		b.text = "%d %s %d" % [n - hot_page * PER_PAGE + 1, NAMES[k], inv[k]]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 17)
		if k == sel:
			b.modulate = Color(1.0, 0.9, 0.4)
		b.pressed.connect(_select.bind(k))
		hotbar.add_child(b)
	if pages > 1:
		hotbar.add_child(_page_button("▶", 1))
	if not panel_open:
		return
	for c in panel_list.get_children():
		c.queue_free()
	for r in RECIPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var need: Array = []
		for k in r["need"].keys():
			need.append("%d %s" % [r["need"][k], NAMES[k].to_lower()])
		var l := Label.new()
		var title: String = NAMES[r["id"]] + (" x%d" % r["gives"] if r.has("gives") else "")
		l.text = "%s  ←  %s" % [title, ", ".join(need)]
		l.custom_minimum_size = Vector2(380, 0)
		l.add_theme_font_size_override("font_size", 19)
		row.add_child(l)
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
	panel_open = true
	chest_panel.visible = true
	player.control_enabled = false
	level.touch.hide_controls()
	_refresh_chest()


func _close_chest() -> void:
	chest_open = false
	panel_open = false
	chest_panel.visible = false
	player.control_enabled = true
	level.touch.show_controls()
	_refresh()


func _move_item(k: String, amount: int, to_chest: bool) -> void:
	var store: Dictionary = chests[chest_cell]
	var from: Dictionary = inv if to_chest else store
	var dest: Dictionary = store if to_chest else inv
	var n: int = mini(amount, int(from.get(k, 0)))
	if n <= 0:
		return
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
	l.text = "%s %d" % [NAMES.get(k, k), qty]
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
	h1.text = "— Mochila (guardar) —"
	h1.add_theme_font_size_override("font_size", 20)
	chest_list.add_child(h1)
	var any := false
	for k in NAMES.keys():
		if int(inv.get(k, 0)) > 0:
			chest_list.add_child(_chest_row(k, int(inv[k]), true))
			any = true
	if not any:
		var e1 := Label.new()
		e1.text = "(vacía)"
		chest_list.add_child(e1)
	var h2 := Label.new()
	h2.text = "— Cofre (sacar) —"
	h2.add_theme_font_size_override("font_size", 20)
	chest_list.add_child(h2)
	any = false
	for k in NAMES.keys():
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
	sel = k
	_refresh()


# ---------------------------------------------------------------- interfaz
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
	hotbar = HBoxContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar.offset_top = -64
	hotbar.offset_bottom = -12
	hotbar.add_theme_constant_override("separation", 6)
	hud.add_child(hotbar)
	hud.add_child(_top_button("Mochila", -310, -170, _toggle_panel))
	candy_btn = _top_button("Candy: Ven", -640, -460, _toggle_candy)
	hud.add_child(candy_btn)
	view_btn = _top_button("Vista: 3ª", -810, -650, _toggle_view)
	hud.add_child(view_btn)
	reach_btn = _top_button("Alcance 4.5", -1000, -820, _cycle_reach)
	reach_btn.visible = false
	hud.add_child(reach_btn)
	exit_btn = _top_button("Salir", -450, -330, _exit_underground)
	exit_btn.visible = false
	hud.add_child(exit_btn)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -230
	panel.offset_bottom = 230
	panel.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Mochila · Fabricar"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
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


func _toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.1)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


func _toggle_candy() -> void:
	var c = level.get("candy")
	if c == null or not c.has_method("set_stay"):
		return
	c.set_stay(not c.stay)
	candy_btn.text = "Candy: Quieta" if c.stay else "Candy: Ven"
	_toast("Candy te espera aquí" if c.stay else "Candy te sigue")


func _exit_underground() -> void:
	player.global_position = Vector3(0, 0.4, 6.5)
	player.velocity = Vector3.ZERO
	_toast("De vuelta en la superficie")
