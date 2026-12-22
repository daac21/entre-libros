extends Node3D
## Mundo de bloques (árboles de cubos + lo que construyes). Trozos de 16³, una malla por trozo,
## oclusión ambiental en cada vértice, colisión propia. Quitar un cubo NO mueve el resto:
## lo de arriba queda flotando hasta que tiras todo el tronco (entonces las hojas se caen).

const Atlas := preload("res://scripts/world3d/block_atlas.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const Species := preload("res://scripts/world3d/tree_species.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")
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
const TABLE := 14
const DOOR := 15
const BAMBOO := 16
const PLANT := 17
const FARM := 18
const CROP := 19
const FRIDGE := 20
const FREEZER := 21
const OVEN := 22
const STOVE := 23
const PREP := 24
const FURNACE := 25
const ANVIL := 26
const BED := 27
const CHAIR := 28
const SHELF := 29
const DCHEST := 30
const BARREL := 31
const BOX := 32
const SAND := 33
const GRAVEL := 34
const FARM_H := 0.9

# ¿tapa las caras vecinas?
const OCC := [false, true, true, true, true, false, true, false, false, true, true, false, true, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true]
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
	Color(0.62, 0.80, 0.36), Color(0.70, 0.86, 0.40), Color(0.78, 0.90, 0.46), Color(0.86, 0.93, 0.55),
	Color(0.10, 0.45, 0.18), Color(0.14, 0.55, 0.20), Color(0.20, 0.65, 0.24), Color(0.30, 0.74, 0.30),
	Color(0.34, 0.66, 0.22), Color(0.42, 0.74, 0.26), Color(0.52, 0.82, 0.30), Color(0.62, 0.88, 0.36),
	Color(0.48, 0.58, 0.22), Color(0.56, 0.66, 0.26), Color(0.64, 0.72, 0.30), Color(0.72, 0.78, 0.36),
	Color(0.08, 0.26, 0.16), Color(0.10, 0.32, 0.18), Color(0.14, 0.38, 0.20), Color(0.18, 0.44, 0.24),
	Color(0.45, 0.30, 0.85), Color(0.30, 0.55, 0.95), Color(0.25, 0.85, 0.90), Color(0.75, 0.40, 0.95),
	Color(0.20, 0.48, 0.30), Color(0.26, 0.56, 0.34), Color(0.32, 0.64, 0.38), Color(0.40, 0.70, 0.44),
]
# tinte del tronco según especie (param): roble, abedul, oscuro, jungla, acacia, palmera, manglar, fantasía, ancestral
const LOG_TINTS := [
	Color(1, 1, 1), Color(1, 1, 1), Color(0.55, 0.46, 0.44), Color(0.82, 0.88, 0.72), Color(0.88, 0.82, 0.76),
	Color(1.0, 0.92, 0.75), Color(0.72, 0.64, 0.52), Color(0.82, 0.70, 1.0), Color(0.78, 0.74, 0.68),
]
var bamboo_roots := {}
var springs: Array = []     # manantiales naturales pendientes (los recoge physics_3d)
var _bam_t := 8.0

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
	if id == BAMBOO and get_id(p + Vector3i(0, -1, 0)) != BAMBOO:
		bamboo_roots[p] = true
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
			elif r < 0.16:
				_emit_drop("manzana", Vector3(lp) + Vector3(0.5, 0.5, 0.5))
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
		LEAVES, TORCH, FLOWER, BAMBOO, PLANT, CROP:
			return "hoja"
		FARM:
			return "tierra"
		STONE, PATH:
			return "piedra"
		DIRT, SAND, GRAVEL:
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
		FRIDGE, FREEZER, OVEN, STOVE, PREP, FURNACE, ANVIL:
			return "piedra"
		DIRT, FARM:
			return "tierra"
		CHEST:
			return "cofre"
		FLOWER:
			return "flor_rosa"
		PATH:
			return "camino"
		BRIDGE:
			return "puente"
		TABLE:
			return "mesa"
		DOOR:
			return "puerta"
		BAMBOO:
			return "bambu"
		FRIDGE:
			return "refrigerador"
		FREEZER:
			return "congelador"
		OVEN:
			return "horno"
		STOVE:
			return "estufa"
		PREP:
			return "mesa_prep"
		FURNACE:
			return "fundicion"
		ANVIL:
			return "yunque"
		BED:
			return "cama"
		CHAIR:
			return "silla"
		SHELF:
			return "estante"
		DCHEST:
			return "cofre_doble"
		BARREL:
			return "barril"
		BOX:
			return "caja"
		SAND:
			return "arena"
		GRAVEL:
			return "grava"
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
	_gen_trees(key)
	_gen_plants(key)
	_gen_bamboo(key)


func _gen_trees(key: Vector2i) -> void:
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
		WorldGen.ARENA:
			count = 1
		WorldGen.NIEVE:
			count = 3
	var bio0 := WorldGen.biome(cxw, czw)
	var extra := 0 if (bio0 == WorldGen.MONTANA or bio0 == WorldGen.OCEANO) else 2   # intentos extra: manglares en las orillas
	if count + extra == 0:
		return
	generating = true
	for n in count + extra:
		var wx := i0 + rng.randi_range(0, CHs - 1) - 42
		var wz := j0 + rng.randi_range(0, CHs - 1) - 42
		var kr := rng.randf()
		var sc := rng.randf_range(0.85, 1.5)
		var kr2 := rng.randf()
		if maxi(absi(wx), absi(wz)) < 46:
			continue
		var bio := WorldGen.biome(float(wx) + 0.5, float(wz) + 0.5)
		var only_mangrove := n >= count
		if only_mangrove and (bio == WorldGen.ARENA or bio == WorldGen.MONTANA or bio == WorldGen.NIEVE or bio == WorldGen.OCEANO):
			continue
		var t0: int = terrain.column_top(wx, wz)
		var t1: int = terrain.column_top(wx + 1, wz)
		var t2: int = terrain.column_top(wx, wz + 1)
		var t3: int = terrain.column_top(wx + 1, wz + 1)
		if maxi(maxi(t0, t1), maxi(t2, t3)) - mini(mini(t0, t1), mini(t2, t3)) > 1:
			continue
		if t0 < 1:
			continue
		var fx := float(wx) + 0.5
		var fz := float(wz) + 0.5
		var tmp := WorldGen.temp(fx, fz)
		var wet := WorldGen.moist(fx, fz)
		var shore := WorldGen.river(fx, fz) > 0.04 and t0 <= 3 and bio != WorldGen.MONTANA
		var kind := 1
		if only_mangrove:
			if not shore:
				continue
			kind = Species.MANGROVE
		elif shore and kr2 < 0.7:
			kind = Species.MANGROVE
		elif bio == WorldGen.NIEVE:
			kind = Species.DARK
		elif bio == WorldGen.MONTANA:
			if t0 > 15:
				continue
			kind = 0 if kr < 0.8 else Species.DARK
		elif bio == WorldGen.ARENA:
			if t0 > 4:
				continue
			kind = Species.PALM
		elif bio == WorldGen.BOSQUE:
			if kr2 < 0.012:
				kind = Species.ANCIENT
			elif wet > 0.35 and tmp > 0.05 and kr < 0.75:
				kind = Species.JUNGLE
			elif wet > 0.2 and kr2 < 0.06:
				kind = Species.FANTASY
			elif tmp < -0.2:
				kind = 0 if kr < 0.6 else Species.DARK
			else:
				if kr < 0.2:
					kind = 0
				elif kr < 0.4:
					kind = 1
				elif kr < 0.58:
					kind = Species.OAK_MED
				elif kr < 0.72:
					kind = Species.BIRCH
				elif kr < 0.82:
					kind = Species.DARK
				elif kr < 0.88:
					kind = Species.OAK_GIANT
				elif kr < 0.94:
					kind = 2
				else:
					kind = Species.OAK_SMALL
		else:
			if tmp > 0.1 and kr < 0.7:
				kind = Species.ACACIA
			elif kr < 0.28:
				kind = Species.OAK_SMALL
			elif kr < 0.5:
				kind = Species.OAK_MED
			elif kr < 0.68:
				kind = Species.BIRCH
			elif kr < 0.8:
				kind = 1
			elif kr < 0.9:
				kind = 2
			else:
				kind = Species.OAK_SMALL
		spawn_tree(wx, t0 - 1, wz, kind, sc, false)
	generating = false
	flush()


func spawn_tree(bx: int, by: int, bz: int, kind: int, sc: float, rebuild: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = bx * 7919 + bz * 104729 + by * 13
	var id := trees.size()
	trees.append({"logs": 0, "leaves": []})
	if kind >= 3:
		Species.build(self, id, bx, by, bz, kind, sc, rng)
	elif kind == 0:
		_pine(id, bx, by, bz, sc, rng)
	else:
		_round(id, bx, by, bz, sc, rng, kind == 2)
	if rebuild:
		flush()


func _tlog(id: int, p: Vector3i, param: int = 0) -> void:
	if get_id(p) == LOG:
		return
	if generating:
		base[p] = make(LOG, param)
		if pending_rem.has(p) or blocks.has(p):
			return
	set_block(p, LOG, param, false)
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
		DOOR:
			_emit_door(p, param)
		BAMBOO:
			_emit_bamboo(p, param)
		PLANT:
			_emit_plant(p, param)
		FARM:
			_emit_farm(p, param)
		FRIDGE, FREEZER, OVEN, STOVE, PREP, FURNACE, ANVIL:
			_emit_appliance(p, id, param)
		BED, CHAIR, SHELF, DCHEST, BARREL, BOX:
			_emit_furniture(p, id, param)
		CROP:
			_emit_crop(p, param)
		_:
			_emit_cube(p, id, param)


func _emit_cube(p: Vector3i, id: int, param: int) -> void:
	var cut := id == LEAVES or id == GLASS
	var st: SurfaceTool = _st_c if cut else _st_s
	var col: Array = _col_l if id == LEAVES else _col_s
	var tint := Color.WHITE
	if id == LEAVES:
		tint = TINTS[mini(param, TINTS.size() - 1)]
	elif id == LOG:
		tint = LOG_TINTS[mini(param, LOG_TINTS.size() - 1)]
	var j := _jit(p, 0.10 if id == LEAVES else 0.04)
	var o := Vector3(p)
	for f in 6:
		var n: Vector3i = FN[f]
		var nid := get_id(p + n)
		if OCC[nid] or (id == GLASS and nid == GLASS):
			continue
		var tile := _tile_for(id, f, param)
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
	# enredaderas colgantes bajo las hojas y pegadas a los lados de la roca
	if id == LEAVES or id == STONE:
		var hv := ((p.x * 73856093) ^ (p.y * 19349663) ^ (p.z * 83492791)) & 255
		if id == LEAVES and hv < 70 and not OCC[get_id(p + Vector3i(0, -1, 0))]:
			var ln := 1.0
			if hv < 28 and not OCC[get_id(p + Vector3i(0, -2, 0))]:
				ln = 2.0
			var lt := Color(tint.r * 0.9 * j, tint.g * 1.05 * j, tint.b * 0.8 * j, 1.0)
			_emit_cross(p, Atlas.VINE, 0.5 + (float(hv & 7) / 7.0 - 0.5) * 0.3, 0.5 + (float((hv >> 3) & 7) / 7.0 - 0.5) * 0.3, 0.42, ln, lt, false, -ln + 0.12)
		elif id == STONE and hv < 22 and param == 0:
			var side := hv % 4
			var sn: Vector3i = FN[side]
			if not OCC[get_id(p + sn)]:
				_emit_wall_vine(p, side, 1.0 + float(hv % 2))


## Enredadera pegada a la cara lateral de un bloque (cae desde su borde superior).
func _emit_wall_vine(p: Vector3i, side: int, ln: float) -> void:
	_has_c = true
	var n: Vector3i = FN[side]
	var u: Vector3i = FU[side]
	var o := Vector3(p) + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.53
	var uu := Vector3(u) * 0.46
	var top := Vector3(0, 0.5, 0)
	var bot := Vector3(0, 0.5 - ln, 0)
	var uv := [Atlas.uv(Atlas.VINE, 0, 1), Atlas.uv(Atlas.VINE, 1, 1), Atlas.uv(Atlas.VINE, 1, 0), Atlas.uv(Atlas.VINE, 0, 0)]
	var cw := Color(0.55, 0.95, 0.45, 1.0)
	Atlas.quad(_st_c, [o - uu + bot, o + uu + bot, o + uu + top, o - uu + top], Vector3(n), uv, [cw, cw, cw, cw], false, _col_l)


func _tile_for(id: int, f: int, param: int = 0) -> int:
	match id:
		LOG:
			if f < 4 and param == 1:
				return Atlas.BIRCH_SIDE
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
		SAND:
			return Atlas.SAND
		GRAVEL:
			return Atlas.GRAVEL
		CHEST:
			return Atlas.CHEST_TOP if f >= 4 else Atlas.CHEST_SIDE
		PATH:
			return Atlas.COBBLE
		TABLE:
			return Atlas.TABLE_TOP if f >= 4 else Atlas.TABLE_SIDE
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


## Bambú: tallo fino (param = etapa 0 brote · 1 joven · 2 maduro). Cada columna se desplaza un poco para que el bosquecillo se vea natural.
func _emit_bamboo(p: Vector3i, param: int) -> void:
	var st := clampi(param & 3, 0, 2)
	var hsh := ((p.x * 73856093) ^ (p.z * 19349663)) & 255
	var ox := (float(hsh & 15) / 15.0 - 0.5) * 0.5
	var oz := (float((hsh >> 4) & 15) / 15.0 - 0.5) * 0.5
	var w: float = [0.07, 0.10, 0.13][st]
	var hgt := 0.55 if st == 0 else 1.0
	var cx := 0.5 + ox
	var cz := 0.5 + oz
	var tint := Color(1.0, 1.0, 1.0) if st == 2 else Color(0.85, 1.0, 0.7)
	_emit_boxc(p, Vector3(cx - w, 0.0, cz - w), Vector3(cx + w, hgt, cz + w), Atlas.BAMBOO, tint)
	if st >= 1 and get_id(p + Vector3i(0, 1, 0)) != BAMBOO:
		var lt := Color(0.55, 0.85, 0.32)
		_emit_boxc(p, Vector3(cx - 0.42, hgt - 0.3, cz - 0.05), Vector3(cx + 0.42, hgt - 0.24, cz + 0.05), Atlas.LEAVES, lt)
		_emit_boxc(p, Vector3(cx - 0.05, hgt - 0.3, cz - 0.42), Vector3(cx + 0.05, hgt - 0.24, cz + 0.42), Atlas.LEAVES, lt)
		_emit_boxc(p, Vector3(cx - 0.3, hgt - 0.05, cz - 0.04), Vector3(cx + 0.3, hgt + 0.01, cz + 0.04), Atlas.LEAVES, lt)


## Caja para plantas: va a la malla con recorte y a la colisión sin bloqueo (capa 8).
func _emit_boxc(p: Vector3i, lo: Vector3, hi: Vector3, tile: int, tint: Color) -> void:
	_has_c = true
	var o := Vector3(p)
	var ctr := (lo + hi) * 0.5
	var hf := (hi - lo) * 0.5
	var j := _jit(p, 0.05)
	for f in 6:
		var n: Vector3i = FN[f]
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		var sh := 1.0 if f == 4 else (0.7 if f == 5 else 0.88)
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			ps.append(o + ctr + Vector3(n) * hf + Vector3(u) * float(su) * hf + Vector3(v) * float(sv) * hf)
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, 1.0 - float(sv + 1) * 0.5))
			cs.append(Color(tint.r * sh * j, tint.g * sh * j, tint.b * sh * j, 1.0))
		Atlas.quad(_st_c, ps, Vector3(n), uvs, cs, false, _col_l)


## Electrodomésticos: caja con la cara delantera según param (0 +Z · 1 -Z · 2 +X · 3 -X).
func _emit_appliance(p: Vector3i, id: int, param: int) -> void:
	var front: int = [2, 3, 0, 1][param & 3]
	var lo := Vector3(0.08, 0.0, 0.08)
	var hi := Vector3(0.92, 1.0, 0.92)
	var ft := Atlas.METAL
	var top := Atlas.METAL
	var side := Atlas.METAL
	match id:
		FRIDGE:
			ft = Atlas.FRIDGE_FRONT
		FREEZER:
			lo = Vector3(0.04, 0.0, 0.1)
			hi = Vector3(0.96, 0.72, 0.9)
			ft = Atlas.FREEZER_FRONT
			top = Atlas.FREEZER_TOP
		OVEN:
			lo = Vector3(0.04, 0.0, 0.04)
			hi = Vector3(0.96, 0.95, 0.96)
			ft = Atlas.OVEN_FRONT
		STOVE:
			lo = Vector3(0.04, 0.0, 0.04)
			hi = Vector3(0.96, 0.9, 0.96)
			ft = Atlas.OVEN_FRONT
			top = Atlas.STOVE_TOP
		FURNACE:
			lo = Vector3(0.02, 0.0, 0.02)
			hi = Vector3(0.98, 1.0, 0.98)
			ft = Atlas.OVEN_FRONT
			top = Atlas.COBBLE
			side = Atlas.COBBLE
		ANVIL:
			_emit_box_t(p, Vector3(0.3, 0.0, 0.3), Vector3(0.7, 0.35, 0.7), [Atlas.METAL, Atlas.METAL, Atlas.METAL, Atlas.METAL, Atlas.METAL, Atlas.METAL])
			lo = Vector3(0.08, 0.35, 0.2)
			hi = Vector3(0.92, 0.75, 0.8)
		PREP:
			lo = Vector3(0.0, 0.0, 0.04)
			hi = Vector3(1.0, 0.9, 0.96)
			ft = Atlas.PLANK
			top = Atlas.PREP_TOP
			side = Atlas.PLANK
	var tiles := [side, side, side, side, top, side]
	tiles[front] = ft
	_emit_box_t(p, lo, hi, tiles)


## Muebles: se dibujan en coordenadas locales (frente = +Z) y se giran según param (0 +Z · 1 -Z · 2 +X · 3 -X).
func _fbox(p: Vector3i, lo: Vector3, hi: Vector3, param: int, tiles: Array) -> void:
	var a := lo
	var b := hi
	match param & 3:
		1:
			a = Vector3(1.0 - hi.x, lo.y, 1.0 - hi.z)
			b = Vector3(1.0 - lo.x, hi.y, 1.0 - lo.z)
		2:
			a = Vector3(lo.z, lo.y, 1.0 - hi.x)
			b = Vector3(hi.z, hi.y, 1.0 - lo.x)
		3:
			a = Vector3(1.0 - hi.z, lo.y, lo.x)
			b = Vector3(1.0 - lo.z, hi.y, hi.x)
	var front: int = [2, 3, 0, 1][param & 3]
	var tl: Array = tiles.duplicate()
	if tl.size() == 7:           # el 7.º elemento es la cara delantera
		var ft: int = tl[6]
		tl.resize(6)
		tl[front] = ft
	_emit_box_t(p, a, b, tl)


func _emit_furniture(p: Vector3i, id: int, param: int) -> void:
	var W := Atlas.PLANK
	var w6 := [W, W, W, W, W, W]
	match id:
		BED:
			_fbox(p, Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.3, 1.0), param, w6)
			var bl := Atlas.BLANKET
			_fbox(p, Vector3(0.04, 0.3, 0.04), Vector3(0.96, 0.52, 0.96), param, [bl, bl, bl, bl, bl, bl])
			var q := Atlas.QUARTZ
			_fbox(p, Vector3(0.12, 0.52, 0.06), Vector3(0.88, 0.64, 0.36), param, [q, q, q, q, q, q])
			_fbox(p, Vector3(0.0, 0.3, 0.0), Vector3(1.0, 0.85, 0.06), param, w6)
		CHAIR:
			_fbox(p, Vector3(0.15, 0.4, 0.15), Vector3(0.85, 0.5, 0.85), param, w6)
			_fbox(p, Vector3(0.15, 0.0, 0.15), Vector3(0.27, 0.4, 0.27), param, w6)
			_fbox(p, Vector3(0.73, 0.0, 0.15), Vector3(0.85, 0.4, 0.27), param, w6)
			_fbox(p, Vector3(0.15, 0.0, 0.73), Vector3(0.27, 0.4, 0.85), param, w6)
			_fbox(p, Vector3(0.73, 0.0, 0.73), Vector3(0.85, 0.4, 0.85), param, w6)
			_fbox(p, Vector3(0.15, 0.5, 0.15), Vector3(0.85, 1.05, 0.27), param, w6)
		DCHEST:
			var cs := Atlas.CHEST_SIDE
			var ct := Atlas.CHEST_TOP
			var mt := Atlas.METAL
			_fbox(p, Vector3(0.0, 0.0, 0.04), Vector3(1.0, 0.82, 0.96), param, [cs, cs, cs, cs, ct, ct])
			_fbox(p, Vector3(0.47, 0.82, 0.04), Vector3(0.53, 0.88, 0.96), param, [mt, mt, mt, mt, mt, mt])
			_fbox(p, Vector3(0.2, 0.55, 0.96), Vector3(0.32, 0.72, 1.0), param, [mt, mt, mt, mt, mt, mt])
			_fbox(p, Vector3(0.68, 0.55, 0.96), Vector3(0.8, 0.72, 1.0), param, [mt, mt, mt, mt, mt, mt])
		BARREL:
			var lt := Atlas.LOG_TOP
			var mm := Atlas.METAL
			_fbox(p, Vector3(0.12, 0.0, 0.12), Vector3(0.88, 1.0, 0.88), 0, [W, W, W, W, lt, lt])
			_fbox(p, Vector3(0.09, 0.18, 0.09), Vector3(0.91, 0.27, 0.91), 0, [mm, mm, mm, mm, mm, mm])
			_fbox(p, Vector3(0.09, 0.73, 0.09), Vector3(0.91, 0.82, 0.91), 0, [mm, mm, mm, mm, mm, mm])
		BOX:
			var cr := Atlas.CRATE
			_fbox(p, Vector3(0.1, 0.0, 0.1), Vector3(0.9, 0.8, 0.9), 0, [cr, cr, cr, cr, cr, cr])
		SHELF:
			var sf := Atlas.SHELF_FRONT
			_fbox(p, Vector3(0.02, 0.0, 0.1), Vector3(0.98, 1.0, 0.96), param, [W, W, W, W, W, W, sf])


func _emit_box_t(p: Vector3i, lo: Vector3, hi: Vector3, tiles: Array) -> void:
	_has_s = true
	var o := Vector3(p)
	var ctr := (lo + hi) * 0.5
	var hf := (hi - lo) * 0.5
	var j := _jit(p, 0.03)
	for f in 6:
		var n: Vector3i = FN[f]
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		var sh := 1.0 if f == 4 else (0.7 if f == 5 else 0.88)
		var tile: int = tiles[f]
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			ps.append(o + ctr + Vector3(n) * hf + Vector3(u) * float(su) * hf + Vector3(v) * float(sv) * hf)
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, 1.0 - float(sv + 1) * 0.5))
			cs.append(Color(sh * j, sh * j, sh * j, 1.0))
		Atlas.quad(_st_s, ps, Vector3(n), uvs, cs, false, _col_s)


## Bancal arado: losa de 0.9 de alto. param bit0 = regado (más oscuro).
func _emit_farm(p: Vector3i, param: int) -> void:
	_has_s = true
	var o := Vector3(p)
	var hf := Vector3(0.5, FARM_H * 0.5, 0.5)
	var ctr := Vector3(0.5, FARM_H * 0.5, 0.5)
	var j := _jit(p, 0.04)
	var top_tile := Atlas.FARM_WET if (param & 1) != 0 else Atlas.FARM_DRY
	for f in 5:
		var n: Vector3i = FN[f]
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		var sh := 1.0 if f == 4 else 0.82
		var tile := top_tile if f == 4 else Atlas.DIRT
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			ps.append(o + ctr + Vector3(n) * hf + Vector3(u) * float(su) * hf + Vector3(v) * float(sv) * hf)
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, 1.0 - float(sv + 1) * 0.5))
			cs.append(Color(sh * j, sh * j, sh * j, 1.0))
		Atlas.quad(_st_s, ps, Vector3(n), uvs, cs, false, _col_s)


## Cultivo: param bits 0-3 = cultivo · 4-6 = etapa (0-4) · 7 = fertilizado.
func _emit_crop(p: Vector3i, param: int) -> void:
	var stage := clampi((param >> 4) & 7, 0, 4)
	var crop: String = ItemDB.CROP_IDS[mini(param & 15, ItemDB.CROP_IDS.size() - 1)]
	var info: Array = ItemDB.CROPS[crop]
	var ht: float = float(info[4]) * float([0.25, 0.45, 0.7, 0.95, 1.0][stage])
	var leaf: Color = info[6]
	var tiles := [Atlas.CROP_0, Atlas.CROP_1, Atlas.CROP_2, Atlas.CROP_3, Atlas.CROP_3]
	var y0 := -(1.0 - FARM_H)
	for sp in [[0.5, 0.5, 0.42], [0.26, 0.28, 0.27], [0.74, 0.72, 0.27]]:
		var cx: float = sp[0]
		var cz: float = sp[1]
		var hw: float = sp[2]
		_emit_cross(p, int(tiles[stage]), cx, cz, hw, ht, leaf, false, y0)
		if stage == 3:
			_emit_cross(p, Atlas.CROP_FLOWER, cx, cz, hw, ht, Color(1.0, 1.0, 0.9), false, y0, 0.012)
			_emit_cross(p, Atlas.CROP_FLOWER, cx, cz, hw, ht, Color(1.0, 1.0, 0.9), false, y0, -0.012)
		elif stage == 4:
			var fc: Color = info[3]
			_emit_cross(p, Atlas.CROP_FRUIT, cx, cz, hw, ht, fc, false, y0, 0.012)
			_emit_cross(p, Atlas.CROP_FRUIT, cx, cz, hw, ht, fc, false, y0, -0.012)


## Plantas del suelo. param: 0 pasto · 1 helecho · 2 arbusto · 3 musgo · 4 hongo · 5 cactus · 6 planta tropical · 7 flor mágica · 8 arbusto de bayas · 9 planta luminosa
func _emit_plant(p: Vector3i, param: int) -> void:
	var hsh := ((p.x * 73856093) ^ (p.z * 19349663)) & 255
	var ox := (float(hsh & 15) / 15.0 - 0.5) * 0.4
	var oz := (float((hsh >> 4) & 15) / 15.0 - 0.5) * 0.4
	var j := 0.88 + 0.2 * float(hsh) / 255.0
	var cx := 0.5 + ox
	var cz := 0.5 + oz
	var jc := Color(j, j, j)
	match param:
		0:
			_emit_cross(p, Atlas.GRASS_TUFT, cx, cz, 0.46, 0.66, jc, false)
		1:
			_emit_cross(p, Atlas.FERN, cx, cz, 0.52, 0.86, jc, false)
		2:
			_emit_boxc(p, Vector3(cx - 0.38, 0.0, cz - 0.38), Vector3(cx + 0.38, 0.7, cz + 0.38), Atlas.LEAVES, Color(0.34 * j, 0.66 * j, 0.30 * j))
		3:
			_emit_boxc(p, Vector3(0.08, 0.0, 0.08), Vector3(0.92, 0.07, 0.92), Atlas.MOSS, jc)
		4:
			_emit_boxc(p, Vector3(cx - 0.05, 0.0, cz - 0.05), Vector3(cx + 0.05, 0.28, cz + 0.05), Atlas.BIRCH_SIDE, Color(0.95, 0.9, 0.8))
			_emit_boxc(p, Vector3(cx - 0.2, 0.26, cz - 0.2), Vector3(cx + 0.2, 0.38, cz + 0.2), Atlas.MUSH, jc)
			_emit_boxc(p, Vector3(cx + 0.22, 0.0, cz + 0.18), Vector3(cx + 0.28, 0.16, cz + 0.24), Atlas.BIRCH_SIDE, Color(0.95, 0.9, 0.8))
			_emit_boxc(p, Vector3(cx + 0.15, 0.15, cz + 0.11), Vector3(cx + 0.35, 0.22, cz + 0.31), Atlas.MUSH, jc)
		5:
			_emit_box(p, Vector3(0.32, 0.0, 0.32), Vector3(0.68, 1.0, 0.68), Atlas.CACTUS)
			_emit_box(p, Vector3(0.68, 0.45, 0.42), Vector3(0.9, 0.58, 0.58), Atlas.CACTUS)
			_emit_box(p, Vector3(0.8, 0.45, 0.42), Vector3(0.9, 0.82, 0.58), Atlas.CACTUS)
		6:
			_emit_cross(p, Atlas.TROPICAL, cx, cz, 0.56, 1.05, jc, false)
		7:
			_emit_cross(p, Atlas.MAGIC_FLOWER, cx, cz, 0.42, 0.84, Color.WHITE, true)
		8:
			_emit_boxc(p, Vector3(cx - 0.38, 0.0, cz - 0.38), Vector3(cx + 0.38, 0.7, cz + 0.38), Atlas.BERRY, jc)
		9:
			_emit_cross(p, Atlas.LUMI, cx, cz, 0.45, 0.8, Color.WHITE, true)
		10:
			_emit_cross(p, Atlas.FERN, cx, cz, 0.5, 1.15, Color(0.55 * j, 1.0 * j, 0.85 * j), false)
		11, 12:
			var ct := Atlas.CORAL_PINK if param == 11 else Atlas.CORAL_ORANGE
			_emit_box(p, Vector3(cx - 0.12, 0.0, cz - 0.12), Vector3(cx + 0.12, 0.55, cz + 0.12), ct)
			_emit_box(p, Vector3(cx + 0.1, 0.0, cz - 0.05), Vector3(cx + 0.3, 0.32, cz + 0.12), ct)
			_emit_box(p, Vector3(cx - 0.3, 0.0, cz + 0.02), Vector3(cx - 0.12, 0.4, cz + 0.22), ct)
			_emit_box(p, Vector3(cx - 0.05, 0.55, cz - 0.05), Vector3(cx + 0.07, 0.78, cz + 0.07), ct)


## Dos planos cruzados (hierba, helechos...). glow = material sin sombreado (brilla de noche).
func _emit_cross(p: Vector3i, tile: int, cx: float, cz: float, hw: float, ht: float, tint: Color, glow: bool, y0: float = 0.0, noff: float = 0.0) -> void:
	var st: SurfaceTool = _st_t if glow else _st_c
	if glow:
		_has_t = true
	else:
		_has_c = true
	var o := Vector3(p) + Vector3(cx, y0, cz)
	var cw := Color(tint.r, tint.g, tint.b, 1.0)
	var uv := [Atlas.uv(tile, 0, 1), Atlas.uv(tile, 1, 1), Atlas.uv(tile, 1, 0), Atlas.uv(tile, 0, 0)]
	for d in [Vector3(1, 0, 1).normalized(), Vector3(1, 0, -1).normalized()]:
		var a: Vector3 = d * hw
		var n := Vector3(-d.z, 0, d.x)
		var sh := n * noff
		Atlas.quad(st, [o - a + sh, o + a + sh, o + a + sh + Vector3(0, ht, 0), o - a + sh + Vector3(0, ht, 0)], n, uv, [cw, cw, cw, cw], false, _col_l)


func plant_drop(param: int) -> String:
	var r := _rng.randf()
	if (param == 0 or param == 1 or param == 6) and _rng.randf() < 0.12:
		return "semilla_" + str(ItemDB.CROP_IDS[_rng.randi() % ItemDB.CROP_IDS.size()])
	match param:
		0:
			return "fibra" if r < 0.55 else ""
		1:
			return "fibra" if r < 0.7 else ""
		2:
			return "vara" if r < 0.4 else ("fibra" if r < 0.8 else "")
		3:
			return "musgo"
		4:
			return "hongo"
		5:
			return "cactus"
		6:
			return "fibra" if r < 0.8 else ""
		7:
			return "flor_magica"
		8:
			return "bayas"
		9:
			return "planta_luminosa"
		10:
			return "fibra" if r < 0.7 else ""
		11, 12:
			return "coral"
	return ""


## Plantas silvestres (hierba, helechos, hongos, cactus, bayas...). Se generan después de los árboles.
func _gen_plants(key: Vector2i) -> void:
	var CHs: int = terrain.CH
	var rng := RandomNumberGenerator.new()
	rng.seed = (key.x * 60013) ^ (key.y * 33911) ^ 4242
	generating = true
	for n in 20:
		var wx := key.x * CHs + rng.randi_range(0, CHs - 1) - 42
		var wz := key.y * CHs + rng.randi_range(0, CHs - 1) - 42
		var roll := rng.randf()
		var m := maxi(absi(wx), absi(wz))
		var sp := -1
		if m < 46:
			if Vector2(wx, wz).length() < 13.0 or m > 28:
				continue
			if CabinBuilder.lake_dist(float(wx), float(wz)) < 1.6:
				continue
			if wz > -3 and wz < 40 and absf(float(wx) - CabinBuilder.path_x(float(wz))) < 4.0:
				continue
			sp = 0 if roll < 0.7 else (1 if roll < 0.85 else (2 if roll < 0.95 else 8))
		else:
			var fx := float(wx) + 0.5
			var fz := float(wz) + 0.5
			var bio := WorldGen.biome(fx, fz)
			var tmp := WorldGen.temp(fx, fz)
			var wet := WorldGen.moist(fx, fz)
			if bio == WorldGen.PRADERA:
				sp = 0 if roll < 0.55 else (1 if roll < 0.64 else (2 if roll < 0.76 else (8 if roll < 0.82 else -1)))
			elif bio == WorldGen.BOSQUE:
				if tmp > 0.05 and wet > 0.35:
					sp = 6 if roll < 0.35 else (1 if roll < 0.58 else (9 if roll < 0.66 else (4 if roll < 0.76 else (0 if roll < 0.9 else (7 if roll < 0.92 else -1)))))
				else:
					sp = 1 if roll < 0.28 else (0 if roll < 0.5 else (4 if roll < 0.62 else (3 if roll < 0.74 else (2 if roll < 0.82 else (8 if roll < 0.88 else (9 if roll < 0.9 else (7 if roll < 0.915 else -1)))))))
			elif bio == WorldGen.ARENA:
				sp = 5 if (roll < 0.3 and tmp > 0.25) else (0 if roll < 0.4 else -1)
			elif bio == WorldGen.MONTANA:
				sp = 3 if roll < 0.3 else (0 if roll < 0.45 else -1)
			elif bio == WorldGen.NIEVE:
				sp = 1 if roll < 0.08 else (3 if roll < 0.14 else -1)
			elif bio == WorldGen.OCEANO:
				sp = 10 if roll < 0.35 else (11 if roll < 0.48 else (12 if roll < 0.6 else -1))
		if sp < 0:
			continue
		var top: int = terrain.column_top(wx, wz)
		if top < 1 and sp < 10:
			continue
		var cell := Vector3i(wx, top, wz)
		if blocks.has(cell):
			continue
		base[cell] = make(PLANT, sp)
		if pending_rem.has(cell):
			continue
		set_block(cell, PLANT, sp, false)
	_gen_cave_life(key, rng)
	_gen_springs(key, rng)
	generating = false
	flush()


## Cuevas con vida: musgo, helechos, hongos y plantas luminosas sobre el suelo de las cuevas.
func _gen_cave_life(key: Vector2i, rng: RandomNumberGenerator) -> void:
	terrain._ensure_regions(key.x, key.y)
	var cc: Dictionary = terrain.chunk_carved.get(key, {})
	if cc.is_empty():
		return
	var placed := 0
	for v in cc.keys():
		if placed >= 40:
			break
		if rng.randf() > 0.07:
			continue
		var below := Vector3i(v.x, v.y - 1, v.z)
		if cc.has(below) or terrain.carved.has(below) or terrain.dug.has(below):
			continue
		if v.y - 1 < terrain.KMIN + 1 or terrain.dug.has(v):
			continue
		var r := rng.randf()
		var sp := 9 if r < 0.35 else (3 if r < 0.65 else (1 if r < 0.85 else 4))
		var cell := Vector3i(v.x - 42, v.y, v.z - 42)
		if blocks.has(cell):
			continue
		base[cell] = make(PLANT, sp)
		if pending_rem.has(cell):
			continue
		set_block(cell, PLANT, sp, false)
		placed += 1
	# cueva inundada: un charco en el punto más bajo
	if rng.randf() < 0.3:
		var best := Vector3i(0, 9999, 0)
		for v in cc.keys():
			var bl := Vector3i(v.x, v.y - 1, v.z)
			if terrain.carved.has(bl) or terrain.dug.has(bl) or terrain.dug.has(v):
				continue
			if v.y < best.y:
				best = v
		if best.y < 9999 and not blocks.has(Vector3i(best.x - 42, best.y, best.z - 42)):
			var wc := Vector3i(best.x - 42, best.y, best.z - 42)
			springs.append(wc)
			springs.append(wc + Vector3i(0, 1, 0))


## Manantiales en las montañas: el agua baja por la ladera formando cascadas.
func _gen_springs(key: Vector2i, rng: RandomNumberGenerator) -> void:
	var CHs: int = terrain.CH
	var wx := key.x * CHs + rng.randi_range(2, CHs - 3) - 42
	var wz := key.y * CHs + rng.randi_range(2, CHs - 3) - 42
	var roll := rng.randf()
	if maxi(absi(wx), absi(wz)) < 60 or roll > 0.06:
		return
	if WorldGen.biome(float(wx) + 0.5, float(wz) + 0.5) != WorldGen.MONTANA:
		return
	var top: int = terrain.column_top(wx, wz)
	if top >= 10 and top < 30:
		springs.append(Vector3i(wx, top, wz))


## Bambú silvestre: grupos en bosques húmedos y orillas de río. Crece solo con el tiempo.
func _gen_bamboo(key: Vector2i) -> void:
	var CHs: int = terrain.CH
	var rng := RandomNumberGenerator.new()
	rng.seed = (key.x * 40503) ^ (key.y * 92821) ^ 7171
	var cx := key.x * CHs + rng.randi_range(2, CHs - 3) - 42
	var cz := key.y * CHs + rng.randi_range(2, CHs - 3) - 42
	var roll := rng.randf()
	if maxi(absi(cx), absi(cz)) < 50:
		return
	var fx := float(cx) + 0.5
	var fz := float(cz) + 0.5
	var bio := WorldGen.biome(fx, fz)
	var chance := 0.0
	if bio == WorldGen.BOSQUE and WorldGen.moist(fx, fz) > 0.1:
		chance = 0.55
	elif bio != WorldGen.ARENA and bio != WorldGen.MONTANA and WorldGen.river(fx, fz) > 0.02:
		chance = 0.45
	if roll >= chance:
		return
	generating = true
	var n := 4 + rng.randi_range(0, 5)
	for i in n:
		var wx := cx + rng.randi_range(-2, 2)
		var wz := cz + rng.randi_range(-2, 2)
		var hh := 3 + rng.randi_range(0, 3)
		var top: int = terrain.column_top(wx, wz)
		if top < 1:
			continue
		for k in hh:
			var cell := Vector3i(wx, top + k, wz)
			if blocks.has(cell):
				continue
			base[cell] = make(BAMBOO, 2)
			if pending_rem.has(cell):
				continue
			set_block(cell, BAMBOO, 2, false)
	generating = false
	flush()


func _grow_bamboo() -> void:
	if player == null:
		return
	var pp := player.global_position
	var changed := false
	for r in bamboo_roots.keys():
		var rv: Vector3i = r
		if absf(float(rv.x) - pp.x) > 48.0 or absf(float(rv.z) - pp.z) > 48.0:
			continue
		if get_id(rv) != BAMBOO or get_id(rv + Vector3i(0, -1, 0)) == BAMBOO:
			bamboo_roots.erase(rv)
			continue
		var target := 3 + (absi(rv.x * 31 + rv.z * 17) % 4)
		var cur := rv
		var h := 0
		while get_id(cur) == BAMBOO and h < 12:
			var stg := get_param(cur) & 3
			if stg < 2:
				set_block(cur, BAMBOO, stg + 1, false)
				changed = true
			cur += Vector3i(0, 1, 0)
			h += 1
		var top_stage := get_param(cur + Vector3i(0, -1, 0)) & 3
		if h < target and top_stage >= 1 and not has_block(cur) and not terrain.solid_world(cur):
			set_block(cur, BAMBOO, 0, false)
			changed = true
	if changed:
		flush()


## Puerta: dos bloques (inferior y superior). param: bit0 eje (0 = a lo largo de X, 1 = a lo largo de Z), bit1 abierta, bit2 mitad superior.
func _emit_door(p: Vector3i, param: int) -> void:
	var lo := Vector3.ZERO
	var hi := Vector3.ONE
	var open := (param & 2) != 0
	if (param & 1) == 0:
		lo = Vector3(0, 0, 0) if open else Vector3(0, 0, 0.4)
		hi = Vector3(0.2, 1, 1) if open else Vector3(1, 1, 0.6)
	else:
		lo = Vector3(0, 0, 0) if open else Vector3(0.4, 0, 0)
		hi = Vector3(1, 1, 0.2) if open else Vector3(0.6, 1, 1)
	_emit_box(p, lo, hi, Atlas.DOOR)


## Caja con textura (para puertas): sin recorte de caras vecinas.
func _emit_box(p: Vector3i, lo: Vector3, hi: Vector3, tile: int) -> void:
	_has_s = true
	var o := Vector3(p)
	var ctr := (lo + hi) * 0.5
	var hf := (hi - lo) * 0.5
	var j := _jit(p, 0.04)
	for f in 6:
		var n: Vector3i = FN[f]
		var u: Vector3i = FU[f]
		var v: Vector3i = FV[f]
		var ps := []
		var uvs := []
		var cs := []
		var sh := 1.0 if f == 4 else (0.7 if f == 5 else 0.88)
		for k in 4:
			var su: int = SU[k]
			var sv: int = SV[k]
			var pos := o + ctr + Vector3(n) * hf + Vector3(u) * float(su) * hf + Vector3(v) * float(sv) * hf
			ps.append(pos)
			uvs.append(Atlas.uv(tile, float(su + 1) * 0.5, 1.0 - float(sv + 1) * 0.5))
			cs.append(Color(sh * j, sh * j, sh * j, 1.0))
		Atlas.quad(_st_s, ps, Vector3(n), uvs, cs, false, _col_s)


## Abre/cierra una puerta (las dos mitades a la vez).
func toggle_door(c: Vector3i) -> void:
	if get_id(c) != DOOR:
		return
	var cells := [c]
	var up := c + Vector3i(0, 1, 0)
	var dn := c - Vector3i(0, 1, 0)
	var upper := (get_param(c) & 4) != 0
	if not upper and get_id(up) == DOOR and (get_param(up) & 4) != 0:
		cells.append(up)
	elif upper and get_id(dn) == DOOR and (get_param(dn) & 4) == 0:
		cells.append(dn)
	var newp := {}
	for cc in cells:
		newp[cc] = get_param(cc) ^ 2
	for cc in cells:
		set_block(cc, DOOR, newp[cc], true)


## La otra mitad de una puerta (o null).
func door_partner(c: Vector3i) -> Variant:
	var upper := (get_param(c) & 4) != 0
	var o := c - Vector3i(0, 1, 0) if upper else c + Vector3i(0, 1, 0)
	if get_id(o) == DOOR:
		return o
	return null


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
	_bam_t -= delta
	if _bam_t <= 0.0:
		_bam_t = 12.0
		_grow_bamboo()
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
