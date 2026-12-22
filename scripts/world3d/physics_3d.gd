extends Node
## Física de bloques: AGUA que fluye y se propaga (cubeta, manantiales, cuevas inundadas, cascadas)
## y ARENA / GRAVA que caen cuando se queda sin apoyo.

const BW := preload("res://scripts/world3d/block_world.gd")
const CB := preload("res://scripts/world3d/cabin_builder.gd")
const MAXL := 4              # alcance horizontal del agua (0 = fuente o caída)
const MAX_CELLS := 1800
const TICK := 0.2
const PER_TICK := 90

var s: Node
var water := {}              # Vector3i -> nivel (0 fuente/caída, 1..MAXL flujo)
var src := {}                # Vector3i -> true (fuentes)
var psrc := {}               # fuentes puestas por el jugador (se guardan)
var active := {}
var dirty := false
var mesh_node: MeshInstance3D
var mat: StandardMaterial3D
var _acc := 0.0
var _macc := 0.0
var _dirs := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


func setup(surv: Node) -> void:
	s = surv
	mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.15
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_node = MeshInstance3D.new()
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)


# ---------------------------------------------------------------- guardado
func export() -> Array:
	var out: Array = []
	for c in psrc.keys():
		out.append([c.x, c.y, c.z])
	return out


func import_data(list: Array) -> void:
	for a in list:
		var c := Vector3i(int(a[0]), int(a[1]), int(a[2]))
		psrc[c] = true
		add_source(c)


# ---------------------------------------------------------------- utilidades
func blocked(c: Vector3i) -> bool:
	return s.blocks.has_block(c) or s.terrain.solid_world(c)


func add_source(c: Vector3i) -> void:
	if blocked(c):
		return
	src[c] = true
	water[c] = 0
	active[c] = true
	dirty = true


func _wake_around(c: Vector3i) -> void:
	active[c] = true
	active[c + Vector3i(0, 1, 0)] = true
	active[c + Vector3i(0, -1, 0)] = true
	for d in _dirs:
		active[c + d] = true


func remove_water_at(c: Vector3i) -> void:
	if water.has(c):
		water.erase(c)
		src.erase(c)
		psrc.erase(c)
		_wake_around(c)
		dirty = true


# ---------------------------------------------------------------- eventos de bloques
func on_placed(c: Vector3i, id: int) -> void:
	remove_water_at(c)
	if id == BW.SAND or id == BW.GRAVEL:
		wake_sand(c)


func on_removed(c: Vector3i) -> void:
	_wake_around(c)
	wake_sand(c + Vector3i(0, 1, 0))


# ---------------------------------------------------------------- arena y grava
func _is_fall(id: int) -> bool:
	return id == BW.SAND or id == BW.GRAVEL


func wake_sand(c: Vector3i) -> void:
	var cur := c
	var guard := 0
	while _is_fall(s.blocks.get_id(cur)) and guard < 40:
		var below := cur + Vector3i(0, -1, 0)
		if blocked(below):
			return
		_start_fall(cur)
		cur += Vector3i(0, 1, 0)
		guard += 1


func _start_fall(c: Vector3i) -> void:
	var id: int = s.blocks.get_id(c)
	s.blocks.remove_block(c)
	var ly := c.y - 1
	var found := false
	while ly > c.y - 90:
		if blocked(Vector3i(c.x, ly - 1, c.z)):
			found = true
			break
		ly -= 1
	if not found:
		return
	var land := Vector3i(c.x, ly, c.z)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.98, 0.98, 0.98)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.8, 0.52) if id == BW.SAND else Color(0.55, 0.53, 0.5)
	mi.material_override = m
	add_child(mi)
	mi.global_position = Vector3(c) + Vector3(0.5, 0.5, 0.5)
	var dist := float(c.y - ly)
	var tw := create_tween()
	tw.tween_property(mi, "global_position:y", float(ly) + 0.5, sqrt(2.0 * dist / 18.0) + 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_land.bind(mi, land, id))


func _land(mi: Node, land: Vector3i, id: int) -> void:
	if is_instance_valid(mi):
		mi.queue_free()
	if s.blocks.has_block(land):
		land += Vector3i(0, 1, 0)
	remove_water_at(land)
	s.blocks.set_block(land, id, 0)


# ---------------------------------------------------------------- cubeta
func _in_world_water() -> bool:
	var p: Vector3 = s.player.global_position
	var m := maxf(absf(p.x), absf(p.z))
	return p.y < CB.WATER_Y - 0.1 and (CB.lake_dist(p.x, p.z) < 1.4 or m >= 44.0)


func _ray_water(p: Vector2) -> Vector3i:
	var cam: Camera3D = s.rig.camera()
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if s.fp != null and s.fp.active:
		o = cam.global_position
		d = -cam.global_transform.basis.z
	var t := 0.3
	while t < 7.0:
		var q := o + d * t
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		if water.has(c):
			return c
		if blocked(c):
			break
		t += 0.2
	return Vector3i(0, -999, 0)


func _swap(from_id: String, to_id: String) -> void:
	s.inv[from_id] = int(s.inv.get(from_id, 0)) - 1
	if int(s.inv[from_id]) <= 0:
		s.inv.erase(from_id)
	s.inv[to_id] = int(s.inv.get(to_id, 0)) + 1
	s._select(to_id)


func use_bucket(kind: String, tgt: Dictionary, p: Vector2) -> void:
	if kind == "cubeta":
		var wc := _ray_water(p)
		if wc.y > -900:
			remove_water_at(wc)
			_swap("cubeta", "cubeta_agua")
			s._toast("Cubeta llena")
		elif _in_world_water():
			_swap("cubeta", "cubeta_agua")
			s._toast("Cubeta llena")
		else:
			s._toast("Apunta a agua o métete al agua")
		return
	# cubeta con agua: vacía en la celda de colocación
	if tgt.is_empty():
		return
	var c: Vector3i = tgt["place"]
	if blocked(c):
		s._toast("Ahí no cabe")
		return
	if water.size() >= MAX_CELLS:
		s._toast("Hay demasiada agua")
		return
	psrc[c] = true
	add_source(c)
	_swap("cubeta_agua", "cubeta")
	s._toast("Agua vertida")


# ---------------------------------------------------------------- simulación
func _process(delta: float) -> void:
	if s == null or s.blocks == null:
		return
	if not s.blocks.springs.is_empty():
		for c in s.blocks.springs:
			if water.size() < MAX_CELLS:
				add_source(c)
		s.blocks.springs.clear()
	_acc += delta
	if _acc >= TICK:
		_acc = 0.0
		_tick()
	_macc += delta
	if dirty and _macc >= 0.35:
		_macc = 0.0
		dirty = false
		_rebuild()
	# vadear en agua de bloques: más lento
	if s.player != null and not water.is_empty():
		var pp: Vector3 = s.player.global_position
		var fc := Vector3i(floori(pp.x), floori(pp.y + 0.2), floori(pp.z))
		s.player.speed_mods["agua_bloque"] = 0.6 if water.has(fc) else 1.0
	elif s.player != null and s.player.speed_mods.has("agua_bloque"):
		s.player.speed_mods["agua_bloque"] = 1.0


func _tick() -> void:
	if active.is_empty():
		return
	var cells := active.keys()
	var n := mini(cells.size(), PER_TICK)
	for i in n:
		var c: Vector3i = cells[i]
		active.erase(c)
		_step(c)


func _step(c: Vector3i) -> void:
	if not water.has(c):
		return
	var lvl: int = water[c]
	var up := c + Vector3i(0, 1, 0)
	var down := c + Vector3i(0, -1, 0)
	if not src.has(c):
		var ok := water.has(up)
		if not ok and lvl > 0:
			for d in _dirs:
				var nc: Vector3i = c + d
				if water.has(nc) and int(water[nc]) < lvl:
					ok = true
					break
		if not ok:
			water.erase(c)
			_wake_around(c)
			dirty = true
			return
	if water.size() >= MAX_CELLS:
		return
	if not blocked(down):
		if not water.has(down) or int(water[down]) > 0:
			water[down] = 0
			active[down] = true
			dirty = true
		return
	if lvl < MAXL:
		for d in _dirs:
			var nc: Vector3i = c + d
			if blocked(nc):
				continue
			if not water.has(nc) or int(water[nc]) > lvl + 1:
				water[nc] = lvl + 1
				active[nc] = true
				dirty = true


func _rebuild() -> void:
	if water.is_empty():
		mesh_node.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in water.keys():
		var lvl: int = water[c]
		var o := Vector3(c)
		var has_up := water.has(c + Vector3i(0, 1, 0))
		var hgt := 1.0 if has_up else (0.9 - 0.1 * float(lvl))
		var col := Color(0.2, 0.5, 0.9, 0.55)
		var e := 0.01
		if not has_up:
			_quad(st, o + Vector3(e, hgt, e), o + Vector3(1 - e, hgt, e), o + Vector3(1 - e, hgt, 1 - e), o + Vector3(e, hgt, 1 - e), Vector3.UP, col)
		for d in _dirs:
			if water.has(c + d):
				continue
			var a := o
			var b := o
			if d.x == 1:
				a = o + Vector3(1 - e, 0, e)
				b = o + Vector3(1 - e, 0, 1 - e)
			elif d.x == -1:
				a = o + Vector3(e, 0, 1 - e)
				b = o + Vector3(e, 0, e)
			elif d.z == 1:
				a = o + Vector3(1 - e, 0, 1 - e)
				b = o + Vector3(e, 0, 1 - e)
			else:
				a = o + Vector3(e, 0, e)
				b = o + Vector3(1 - e, 0, e)
			_quad(st, a, b, b + Vector3(0, hgt, 0), a + Vector3(0, hgt, 0), Vector3(d), col)
	var m := st.commit()
	m.surface_set_material(0, mat)
	mesh_node.mesh = m


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)
