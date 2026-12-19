extends Node3D
## Mundo de bloques (árboles de cubos + lo que construyes). Trozos de 16³, una malla por trozo,
## oclusión ambiental en cada vértice, colisión propia. Quitar un cubo NO mueve el resto:
## lo de arriba queda flotando hasta que tiras todo el tronco (entonces las hojas se caen).

const Atlas := preload("res://scripts/world3d/block_atlas.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")

signal drop_requested(kind: String, pos: Vector3)
var silent := false   # true al cargar partida: sin botín

const LOG := 1
const LEAVES := 2
const PLANK := 3
const STONE := 4
const RAMP := 5
const ROOF := 6
const GLASS := 7
const TORCH := 8
const DIRT := 9
const CHEST := 10
const FLOWER := 11
const PATH := 12
const BRIDGE := 13

# ¿tapa las caras vecinas?
const OCC := [false, true, true, true, true, false, true, false, false, true, true, false, true, false]
const CS := 16
const AO_LV := [0.5, 0.7, 0.86, 1.0]
const FN := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]
const FU := [Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 0, 0)]
const FV := [Vector3i(0, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]
const SU := [-1, 1, 1, -1]
const SV := [-1, -1, 1, 1]
# 0-3 verdes · 4-7 rosas · 8-11 pino
const TINTS := [
	Color(0.30, 0.62, 0.28), Color(0.36, 0.72, 0.30), Color(0.46, 0.82, 0.34), Color(0.58, 0.90, 0.42),
	Color(0.80, 0.40, 0.58), Color(0.92, 0.52, 0.66), Color(0.98, 0.66, 0.74), Color(1.0, 0.80, 0.82),
	Color(0.12, 0.42, 0.33), Color(0.18, 0.52, 0.38), Color(0.26, 0.63, 0.43), Color(0.38, 0.74, 0.50),
]

var terrain: Node3D
var player: Node3D
var blocks := {}          # Vector3i -> id | (param << 8)
var base := {}            # estado "de fábrica" de los árboles generados (para guardar solo cambios)
var pending_rem := {}     # celdas que el jugador quitó en árboles aún no generados
var generating := false
var view_dist := 110.0     # más lejos que esto los bloques se ocultan (sin perder datos)
var _cull_t := 0.0
var gen_done := {}        # trozos de terreno con árboles ya generados
var chunk_blocks := {}    # Vector3i(trozo) -> {Vector3i: true}
var chunks := {}
var trees: Array = []
var tree_of := {}
var torches := {}
var _dirty := {}
var _lights: Array = []
var _light_t := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
# buffers de la malla en curso
var _st_s: SurfaceTool
var _st_c: SurfaceTool
var _st_t: SurfaceTool
var _has_s := false
var _has_c := false
var _has_t := false
var _col_s: Array = []
var _col_l: Array = []


func setup(ter: Node3D, pl: Node3D) -> void:
	terrain = ter
	player = pl
	terrain.chunk_loaded.connect(on_chunk_loaded)
	_rng.randomize()
	for i in 5:
		var l := OmniLight3D.new()
		l.omni_range = 8.5
		l.light_energy = 1.3
		l.light_color = Color(1.0, 0.72, 0.4)
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)


# ---------------------------------------------------------------- datos
static func make(id: int, param: int = 0) -> int:
	return id | (param << 8)


func get_id(p: Vector3i) -> int:
	return int(blocks.get(p, 0)) & 0xff


func get_param(p: Vector3i) -> int:
	return int(blocks.get(p, 0)) >> 8


func has_block(p: Vector3i) -> bool:
	return blocks.has(p)


func _ck(p: Vector3i) -> Vector3i:
	return Vector3i(floori(float(p.x) / CS), floori(float(p.y) / CS), floori(float(p.z) / CS))


func _mark(p: Vector3i) -> void:
	var ck := _ck(p)
	_dirty[ck] = true
	var lx := posmod(p.x, CS)
	var ly := posmod(p.y, CS)
	var lz := posmod(p.z, CS)
	if lx == 0:
		_dirty[ck + Vector3i(-1, 0, 0)] = true
	if lx == CS - 1:
		_dirty[ck + Vector3i(1, 0, 0)] = true
	if ly == 0:
		_dirty[ck + Vector3i(0, -1, 0)] = true
	if ly == CS - 1:
		_dirty[ck + Vector3i(0, 1, 0)] = true
	if lz == 0:
		_dirty[ck + Vector3i(0, 0, -1)] = true
	if lz == CS - 1:
		_dirty[ck + Vector3i(0, 0, 1)] = true


func set_block(p: Vector3i, id: int, param: int = 0, rebuild: bool = true) -> void:
	blocks[p] = make(id, param)
	var ck := _ck(p)
	if not chunk_blocks.has(ck):
		chunk_blocks[ck] = {}
	chunk_blocks[ck][p] = true
	if id == TORCH:
		torches[p] = true
	_mark(p)
	if rebuild:
		flush()


## Quita un bloque. Devuelve el id que había (0 si no había nada).
func remove_block(p: Vector3i, rebuild: bool = true) -> int:
	if not blocks.has(p):
		return 0
	var id := get_id(p)
	blocks.erase(p)
	var ck := _ck(p)
	if chunk_blocks.has(ck):
		chunk_blocks[ck].erase(p)
	torches.erase(p)
	var tid: int = tree_of.get(p, -1)
	tree_of.erase(p)
	_mark(p)
	if tid >= 0 and id == LOG:
		trees[tid]["logs"] -= 1
		if trees[tid]["logs"] <= 0:
			_decay(tid)
	if rebuild:
		flush()
	return id


## Sin troncos, las hojas del árbol se caen solas.
func _decay(tid: int) -> void:
	for lp in trees[tid]["leaves"]:
		if get_id(lp) == LEAVES and tree_of.get(lp, -1) == tid:
			var lparam := get_param(lp)
			remove_block(lp, false)
			var r := _rng.randf()
			if lparam >= 4 and lparam < 8 and r < 0.18:
				_emit_drop("pigmento", Vector3(lp) + Vector3(0.5, 0.5, 0.5))
			elif r < 0.07:
				_emit_drop("vara", Vector3(lp) + Vector3(0.5, 0.5, 0.5))
			elif r < 0.10:
				_emit_drop("semilla", Vector3(lp) + Vector3(0.5, 0.5, 0.5))
	trees[tid]["leaves"] = []


func _emit_drop(kind: String, pos: Vector3) -> void:
	if not silent:
		drop_requested.emit(kind, pos)


func flush() -> void:
	for ck in _dirty.keys():
		_rebuild_chunk(ck)
	_dirty.clear()


func cat_of(id: int) -> String:
	match id:
		LEAVES, TORCH, FLOWER:
			return "hoja"
		STONE, PATH:
			return "piedra"
		DIRT:
			return "tierra"
	return "madera"


func drop_of(id: int) -> String:
	match id:
		LOG:
			return "tronco"
		PLANK:
			return "tablon"
		STONE:
			return "piedra"
		RAMP, ROOF:
			return "rampa"
		GLASS:
			return "ventana"
		TORCH:
			return "antorcha"
		DIRT:
			return "tierra"
		CHEST:
			return "cofre"
		FLOWER:
			return "flor_rosa"
		PATH:
			return "camino"
		BRIDGE:
			return "puente"
		LEAVES:
			var r := _rng.randf()
			if r < 0.4:
				return "vara"
			if r < 0.55:
				return "semilla"
	return ""


# ---------------------------------------------------------------- árboles
func populate_trees(list: Array) -> void:
	generating = true
	for t in list:
		var pos: Vector3 = t["pos"]
		var bx := floori(pos.x)
		var bz := floori(pos.z)
		var top: int = terrain.column_top(bx, bz)
		if top < 0:
			continue
		spawn_tree(bx, top - 1, bz, t["kind"], t["sc"], false)
	generating = false
	flush()
	for k in terrain.chunks.keys():
		gen_chunk(k)


func on_chunk_loaded(cx: int, cy: int) -> void:
	gen_chunk(Vector2i(cx, cy))


## Flores silvestres: praderas, bosques y el prado de la isla. Se pueden recoger.
func _gen_flowers(key: Vector2i) -> void:
	var CHs: int = terrain.CH
	var rng := RandomNumberGenerator.new()
	rng.seed = (key.x * 19349663) ^ (key.y * 83492791) ^ 9393
	generating = true
	for n in 12:
		var wx := key.x * CHs + rng.randi_range(0, CHs - 1) - 42
		var wz := key.y * CHs + rng.randi_range(0, CHs - 1) - 42
		var kind := rng.randi_range(0, 3)
		var keep := rng.randf()
		var m := maxi(absi(wx), absi(wz))
		var d := Vector2(wx, wz).length()
		if m < 46:
			if d < 13.0 or m > 28:
				continue
			if CabinBuilder.lake_dist(float(wx), float(wz)) < 1.6:
				continue
			if wz > -3 and wz < 40 and absf(float(wx) - CabinBuilder.path_x(float(wz))) < 4.0:
				continue
		else:
			var bio := WorldGen.biome(float(wx) + 0.5, float(wz) + 0.5)
			if bio == WorldGen.ARENA or bio == WorldGen.MONTANA:
				continue
			if bio == WorldGen.BOSQUE and keep > 0.6:
				continue
		var top: int = terrain.column_top(wx, wz)
		if top < 1:
			continue
		var cell := Vector3i(wx, top, wz)
		var raw := make(FLOWER, kind)
		base[cell] = raw
		if blocks.has(cell) or pending_rem.has(cell):
			continue
		set_block(cell, FLOWER, kind, false)
	generating = false
	flush()


## Árboles del continente: se generan una vez por trozo de terreno, siempre iguales (semilla fija).
func gen_chunk(key: Vector2i) -> void:
	if gen_done.has(key):
		return
	gen_done[key] = true
	_gen_flowers(key)
	var CHs: int = terrain.CH
	var i0 := key.x * CHs
	var j0 := key.y * CHs
	var rng := RandomNumberGenerator.new()
	rng.seed = (key.x * 73856093) ^ (key.y * 19349663) ^ 5151
	var cxw := float(i0 + CHs / 2) - 42.0
	var czw := float(j0 + CHs / 2) - 42.0
	var count := 0
	match WorldGen.biome(cxw, czw):
		WorldGen.BOSQUE:
			count = 6
		WorldGen.PRADERA:
			count = 1
		WorldGen.MONTANA:
			count = 2
	if count == 0:
		return
	generating = true
	for n in count:
		var wx := i0 + rng.randi_range(0, CHs - 1) - 42
		var wz := j0 + rng.randi_range(0, CHs - 1) - 42
		var kr := rng.randf()
		var sc := rng.randf_range(0.85, 1.5)
		if maxi(absi(wx), absi(wz)) < 46:
			continue
		var bio := WorldGen.biome(float(wx) + 0.5, float(wz) + 0.5)
		if bio == WorldGen.ARENA:
			continue
		var t0: int = terrain.column_top(wx, wz)
		var t1: int = terrain.column_top(wx + 1, wz)
		var t2: int = terrain.column_top(wx, wz + 1)
		var t3: int = terrain.column_top(wx + 1, wz + 1)
		if maxi(maxi(t0, t1), maxi(t2, t3)) - mini(mini(t0, t1), mini(t2, t3)) > 1:
			continue
		if t0 < 1:
			continue
		var kind := 1
		if bio == WorldGen.MONTANA:
			if t0 > 15:
				continue
			kind = 0
		elif bio == WorldGen.BOSQUE:
			kind = 0 if kr < 0.35 else (1 if kr < 0.8 else 2)
		else:
			kind = 1 if kr < 0.8 else 2
		spawn_tree(wx, t0 - 1, wz, kind, sc, false)
	generating = false
	flush()


func spawn_tree(bx: int, by: int, bz: int, kind: int, sc: float, rebuild: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = bx * 7919 + bz * 104729 + by * 13
	var id := trees.size()
	trees.append({"logs": 0, "leaves": []})
	if kind == 0:
		_pine(id, bx, by, bz, sc, rng)
	else:
		_round(id, bx, by, bz, sc, rng, kind == 2)
	if rebuild:
		flush()


func _tlog(id: int, p: Vector3i) -> void:
	if get_id(p) == LOG:
		return
	if generating:
		base[p] = LOG
		if pending_rem.has(p) or blocks.has(p):
			return
	set_block(p, LOG, 0, false)
	tree_of[p] = id
	trees[id]["logs"] += 1


func _tleaf(id: int, p: Vector3i, param: int) -> void:
	if blocks.has(p):
		return
	if generating:
		base[p] = make(LEAVES, param)
		if pending_rem.has(p):
			return
	set_block(p, LEAVES, param, false)
	tree_of[p] = id
	trees[id]["leaves"].append(p)


@warning_ignore("integer_division")
func _pine(id: int, bx: int, by: int, bz: int, sc: float, rng: RandomNumberGenerator) -> void:
	var h := 9 + int(sc * 3.0) + rng.randi_range(0, 1)
	for y in range(by, by + h):
		_tlog(id, Vector3i(bx, y, bz))
	var top := by + h + 1
	var low := by + 3
	for y in range(low, top + 1):
		var t := top - y
		var r := 0
		if t > 0:
			r = mini(3, (t + 1) / 2)
			if t % 2 == 0 and r > 1:
				r -= 1
		var frac := float(y - low) / float(maxi(top - low, 1))
		var param := 8 + clampi(int(frac * 3.99), 0, 3)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx == 0 and dz == 0 and y < by + h:
					continue
				var d := absi(dx) + absi(dz)
				var lim := r + (1 if r >= 2 else 0)
				if d > lim:
					continue
				if d >= lim and r > 0 and rng.randf() < 0.14:
					continue
				_tleaf(id, Vector3i(bx + dx, y, bz + dz), param)


func _round(id: int, bx: int, by: int, bz: int, sc: float, rng: RandomNumberGenerator, pink: bool) -> void:
	var ht := 6 + int(sc * 2.0) + rng.randi_range(0, 1)
	for y in range(by, by + ht):
		for dx in 2:
			for dz in 2:
				_tlog(id, Vector3i(bx + dx, y, bz + dz))
	# raíces
	for c in [Vector2i(-1, 0), Vector2i(2, 1), Vector2i(1, -1), Vector2i(0, 2), Vector2i(-1, 1), Vector2i(2, 0)]:
		if rng.randf() < 0.55:
			_tlog(id, Vector3i(bx + c.x, by + 1, bz + c.y))
	# ramas escalonadas
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for k in 2:
		var d: Vector2i = dirs[rng.randi_range(0, 3)]
		var y := by + ht - 3 + rng.randi_range(0, 1)
		var px := bx + (2 if d.x > 0 else (-1 if d.x < 0 else rng.randi_range(0, 1)))
		var pz := bz + (2 if d.y > 0 else (-1 if d.y < 0 else rng.randi_range(0, 1)))
		_tlog(id, Vector3i(px, y, pz))
		_tlog(id, Vector3i(px + d.x, y + 1, pz + d.y))
	# copa por niveles: [alto, radio, tono]
	var layers := [[ht - 1, 3, 0], [ht, 4, 0], [ht + 1, 4, 1], [ht + 2, 3, 2], [ht + 3, 2, 3], [ht + 4, 1, 3]]
	var base := 4 if pink else 0
	for ly in layers:
		var y: int = by + ly[0]
		var r: int = ly[1]
		for ox in range(-r + 1, r + 1):
			for oz in range(-r + 1, r + 1):
				var ax := absf(float(ox) - 0.5)
				var az := absf(float(oz) - 0.5)
				if maxf(ax, az) > float(r) - 0.5:
					continue
				if r >= 3 and ax >= float(r) - 1.0 and az >= float(r) - 1.0:
					continue
				if maxf(ax, az) >= float(r) - 1.0 and rng.randf() < 0.14:
					continue
				var tone: int = ly[2]
				if rng.randf() < 0.25:
					tone += rng.randi_range(-1, 1)
				_tleaf(id, Vector3i(bx + ox, y, bz + oz), base + clampi(tone, 0, 3))


# ---------------------------------------------------------------- mallado
func _occ(p: Vector3i) -> bool:
	if OCC[get_id(p)]:
		return true
	return terrain != null and terrain.solid_world(p)


func _vao(p: Vector3i, f: int, k: int) -> float:
	var n: Vector3i = FN[f]
	var u: Vector3i = FU[f]
	var v: Vector3i = FV[f]
	var su: int = SU[k]
	var sv: int = SV[k]
	var b := p + n
	var s1 := 1 if _occ(b + u * su) else 0
	var s2 := 1 if _occ(b + v * sv) else 0
	var c := 1 if _occ(b + u * su + v * sv) else 0
	var lv := 0 if (s1 == 1 and s2 == 1) else 3 - (s1 + s2 + c)
	return AO_LV[lv]


func _rebuild_chunk(ck: Vector3i) -> void:
	var set: Dictionary = chunk_blocks.get(ck, {})
	if set.is_empty():
		_free_chunk(ck)
		return
	_st_s = SurfaceTool.new()
	_st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_c = SurfaceTool.new()
	_st_c.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_t = SurfaceTool.new()
	_st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
	_has_s = false
	_has_c = false
	_has_t = false
	_col_s = []
	_col_l = []
	for p in set.keys():
		_emit_block(p)
	var mesh := ArrayMesh.new()
	if _has_s:
		_st_s.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Atlas.mat_opaque())
	if _has_c:
		_st_c.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Atlas.mat_cut())
	if _has_t:
		_st_t.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Atlas.mat_torch())
	if not chunks.has(ck):
		var bs := StaticBody3D.new()
		bs.collision_layer = 1
		bs.set_meta("blk", true)
		var mi := MeshInstance3D.new()
		bs.add_child(mi)
		var cs := CollisionShape3D.new()
		bs.add_child(cs)
		var bl := StaticBody3D.new()
		bl.collision_layer = 8      # hojas: no estorban a Juli ni a la cámara, pero sí se pueden golpear
		bl.collision_mask = 0
		bl.set_meta("blk", true)
		var cl := CollisionShape3D.new()
		bl.add_child(cl)
		add_child(bs)
		add_child(bl)
		chunks[ck] = {"mi": mi, "cs": cs, "cl": cl, "bs": bs, "bl": bl}
	var c: Dictionary = chunks[ck]
	c["mi"].mesh = mesh
	_set_shape(c["cs"], _col_s)
	_set_shape(c["cl"], _col_l)


func _set_shape(node: CollisionShape3D, tris: Array) -> void:
	if tris.is_empty():
		node.shape = null
		return
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(PackedVector3Array(tris))
	node.shape = sh


func _free_chunk(ck: Vector3i) -> void:
	if chunks.has(ck):
		chunks[ck]["bs"].queue_free()
		chunks[ck]["bl"].queue_free()
		chunks.erase(ck)


func _jit(p: Vector3i, amp: float) -> float:
	var h := ((p.x * 73856093) ^ (p.y * 19349663) ^ (p.z * 83492791)) & 255
	return 1.0 - amp + amp * 2.0 * float(h) / 255.0


func _emit_block(p: Vector3i) -> void:
	var id := get_id(p)
	var param := get_param(p)
	match id:
		RAMP:
			_emit_ramp(p, param)
		TORCH:
			_emit_torch(p)
		FLOWER:
			_emit_flower(p, param)
		BRIDGE:
			_emit_slab(p)
		_:
			_emit_cube(p, id, param)


func _emit_cube(p: Vector3i, id: int, param: int) -> void:
	var cut := id == LEAVES or id == GLASS
	var st: SurfaceTool = _st_c if cut else _st_s
	var col: Array = _col_l if id == LEAVES else _col_s
	var tint := Color.WHITE
	if id == LEAVES:
		tint = TINTS[param]
	var j := _jit(p, 0.10 if id == LEAVES else 0.04)
	var o := Vector3(p)
	for f in 6:
		var n: Vector3i = FN[f]
		var nid := get_id(p + n)
		if OCC[nid] or (id == GLASS and nid == GLASS):
			continue
		var tile := _tile_for(id, f)
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		var aos := []
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			var pos := o + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.5 + Vector3(u) * (float(su) * 0.5) + Vector3(v) * (float(sv) * 0.5)
			ps.append(pos)
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, 1.0 - float(sv + 1) * 0.5))
			var ao := _vao(p, f, k) if id != GLASS else 1.0
			aos.append(ao)
			cs.append(Color(tint.r * ao * j, tint.g * ao * j, tint.b * ao * j, 1.0))
		var flip: bool = aos[0] + aos[2] < aos[1] + aos[3]
		Atlas.quad(st, ps, Vector3(n), uvs, cs, flip, col)
		if cut:
			_has_c = true
		else:
			_has_s = true


func _tile_for(id: int, f: int) -> int:
	match id:
		LOG:
			return Atlas.LOG_TOP if f >= 4 else Atlas.LOG_SIDE
		LEAVES:
			return Atlas.LEAVES
		PLANK:
			return Atlas.PLANK
		STONE:
			return Atlas.STONE
		ROOF:
			return Atlas.ROOF
		GLASS:
			return Atlas.GLASS
		DIRT:
			return Atlas.DIRT
		CHEST:
			return Atlas.CHEST_TOP if f >= 4 else Atlas.CHEST_SIDE
		PATH:
			return Atlas.COBBLE
	return Atlas.PLANK


func _rv(p: Vector3i, rot: int, v: Vector3) -> Vector3:
	var q := Basis(Vector3.UP, float(rot) * PI * 0.5) * (v - Vector3(0.5, 0.5, 0.5))
	return Vector3(p) + q + Vector3(0.5, 0.5, 0.5)


## Rampa: sube hacia +X (se gira 0..3 veces 90°). Pendiente de 45°.
func _emit_ramp(p: Vector3i, rot: int) -> void:
	var st := _st_s
	var col := _col_s
	_has_s = true
	var w := Color.WHITE
	var b := Basis(Vector3.UP, float(rot) * PI * 0.5)
	# pendiente
	var a0 := _rv(p, rot, Vector3(0, 0, 0))
	var a1 := _rv(p, rot, Vector3(1, 1, 0))
	var a2 := _rv(p, rot, Vector3(1, 1, 1))
	var a3 := _rv(p, rot, Vector3(0, 0, 1))
	var ns := b * Vector3(-1, 1, 0).normalized()
	Atlas.quad(_st_s, [a0, a1, a2, a3], ns, [Atlas.uv(Atlas.ROOF, 0, 1), Atlas.uv(Atlas.ROOF, 1, 0), Atlas.uv(Atlas.ROOF, 1, 0), Atlas.uv(Atlas.ROOF, 0, 1)], [w, w, w, w], false, col)
	# cara alta (x=1)
	var h0 := _rv(p, rot, Vector3(1, 0, 0))
	var h1 := _rv(p, rot, Vector3(1, 1, 0))
	var h2 := _rv(p, rot, Vector3(1, 1, 1))
	var h3 := _rv(p, rot, Vector3(1, 0, 1))
	Atlas.quad(st, [h0, h1, h2, h3], b * Vector3(1, 0, 0), [Atlas.uv(Atlas.PLANK, 0, 1), Atlas.uv(Atlas.PLANK, 0, 0), Atlas.uv(Atlas.PLANK, 1, 0), Atlas.uv(Atlas.PLANK, 1, 1)], [w, w, w, w], false, col)
	# base
	var d0 := _rv(p, rot, Vector3(0, 0, 0))
	var d1 := _rv(p, rot, Vector3(1, 0, 0))
	var d2 := _rv(p, rot, Vector3(1, 0, 1))
	var d3 := _rv(p, rot, Vector3(0, 0, 1))
	Atlas.quad(st, [d0, d1, d2, d3], Vector3.DOWN, [Atlas.uv(Atlas.PLANK, 0, 0), Atlas.uv(Atlas.PLANK, 1, 0), Atlas.uv(Atlas.PLANK, 1, 1), Atlas.uv(Atlas.PLANK, 0, 1)], [w, w, w, w], false, col)
	# lados triangulares
	var t0 := _rv(p, rot, Vector3(0, 0, 0))
	var t1 := _rv(p, rot, Vector3(1, 0, 0))
	var t2 := _rv(p, rot, Vector3(1, 1, 0))
	Atlas.tri(st, t0, t1, t2, b * Vector3(0, 0, -1), Atlas.uv(Atlas.PLANK, 0, 1), Atlas.uv(Atlas.PLANK, 1, 1), Atlas.uv(Atlas.PLANK, 1, 0), w, w, w, col)
	var s0 := _rv(p, rot, Vector3(0, 0, 1))
	var s1 := _rv(p, rot, Vector3(1, 0, 1))
	var s2 := _rv(p, rot, Vector3(1, 1, 1))
	Atlas.tri(st, s0, s1, s2, b * Vector3(0, 0, 1), Atlas.uv(Atlas.PLANK, 0, 1), Atlas.uv(Atlas.PLANK, 1, 1), Atlas.uv(Atlas.PLANK, 1, 0), w, w, w, col)


## Flor: dos planos cruzados (recortados por alfa). Se puede golpear, no estorba al caminar.
func _emit_flower(p: Vector3i, param: int) -> void:
	_has_c = true
	var tile := Atlas.FLOWER_PINK + (param & 3)
	var j := _jit(p, 0.06)
	var cw := Color(j, j, j, 1.0)
	var o := Vector3(p) + Vector3(0.5, 0.0, 0.5)
	var hw := 0.42
	var ht := 0.84
	var uv := [Atlas.uv(tile, 0, 1), Atlas.uv(tile, 1, 1), Atlas.uv(tile, 1, 0), Atlas.uv(tile, 0, 0)]
	for d in [Vector3(1, 0, 1).normalized(), Vector3(1, 0, -1).normalized()]:
		var a: Vector3 = d * hw
		var n := Vector3(-d.z, 0, d.x)
		Atlas.quad(_st_c, [o - a, o + a, o + a + Vector3(0, ht, 0), o - a + Vector3(0, ht, 0)], n, uv, [cw, cw, cw, cw], false, _col_l)


## Losa de puente: medio bloque de alto, se camina encima.
func _emit_slab(p: Vector3i) -> void:
	_has_s = true
	var o := Vector3(p)
	var j := _jit(p, 0.04)
	for f in 6:
		var n: Vector3i = FN[f]
		var nid := get_id(p + n)
		if OCC[nid]:
			continue
		var tile := Atlas.BRIDGE_TOP if f == 4 else Atlas.PLANK
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			var pos := o + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.5 + Vector3(u) * (float(su) * 0.5) + Vector3(v) * (float(sv) * 0.5)
			pos.y = o.y + (pos.y - o.y) * 0.5
			ps.append(pos)
			var vv := 1.0 - float(sv + 1) * 0.5
			if f < 4:
				vv = 1.0 - (1.0 - vv) * 0.5
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, vv))
			var sh := 1.0 if f == 4 else (0.8 if f == 5 else 0.9)
			cs.append(Color(sh * j, sh * j, sh * j, 1.0))
		Atlas.quad(_st_s, ps, Vector3(n), uvs, cs, false, _col_s)


func _emit_torch(p: Vector3i) -> void:
	_has_t = true
	var st := _st_t
	var w := Color.WHITE
	var o := Vector3(p) + Vector3(0.5, 0.0, 0.5)
	var hw := 0.07
	var ht := 0.62
	var c := [
		Vector3(-hw, 0, -hw), Vector3(hw, 0, -hw), Vector3(hw, 0, hw), Vector3(-hw, 0, hw),
	]
	var uv := [Atlas.uv(Atlas.TORCH, 0, 1), Atlas.uv(Atlas.TORCH, 1, 1), Atlas.uv(Atlas.TORCH, 1, 0), Atlas.uv(Atlas.TORCH, 0, 0)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var n := Vector3(a.x + b.x, 0, a.z + b.z).normalized()
		Atlas.quad(st, [o + a, o + b, o + b + Vector3(0, ht, 0), o + a + Vector3(0, ht, 0)], n, uv, [w, w, w, w], false)
	var tp := Atlas.uv(Atlas.TORCH, 0.5, 0.05)
	Atlas.quad(st, [o + c[0] + Vector3(0, ht, 0), o + c[1] + Vector3(0, ht, 0), o + c[2] + Vector3(0, ht, 0), o + c[3] + Vector3(0, ht, 0)], Vector3.UP, [tp, tp, tp, tp], [w, w, w, w], false)


# ---------------------------------------------------------------- antorchas (luces)
func _cull(delta: float) -> void:
	_cull_t += delta
	if _cull_t < 0.6 or player == null:
		return
	_cull_t = 0.0
	var pp: Vector3 = player.global_position
	for ck in chunks.keys():
		var c: Dictionary = chunks[ck]
		var ctr := Vector3(ck.x * CS + CS / 2, 0.0, ck.z * CS + CS / 2)
		var d := Vector2(ctr.x - pp.x, ctr.z - pp.z).length()
		var vis: bool = c["mi"].visible
		if vis and d > view_dist + 16.0:
			_set_chunk_active(c, false)
		elif not vis and d < view_dist:
			_set_chunk_active(c, true)


func _set_chunk_active(c: Dictionary, on: bool) -> void:
	c["mi"].visible = on
	c["cs"].disabled = not on
	c["cl"].disabled = not on


func _process(delta: float) -> void:
	_cull(delta)
	_clock += delta
	_light_t -= delta
	if _light_t > 0.0 or player == null:
		return
	_light_t = 0.4
	var best: Array = []
	var pp := player.global_position
	for tp in torches.keys():
		var d := (Vector3(tp) + Vector3(0.5, 0.5, 0.5)).distance_to(pp)
		if d < 26.0:
			best.append([d, tp])
	best.sort_custom(func(a, b): return a[0] < b[0])
	for i in _lights.size():
		var l: OmniLight3D = _lights[i]
		if i < best.size():
			l.global_position = Vector3(best[i][1]) + Vector3(0.5, 0.9, 0.5)
			l.visible = true
		else:
			l.visible = false
