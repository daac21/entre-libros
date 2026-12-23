extends Node3D
## Terreno excavable por CHUNKS: se genera y se descarga alrededor de Juli (mundo abierto).
## Misma malla low poly + bloques de tierra/piedra/minerales de 1 m debajo.
## Coordenadas de bloque: Vector3i(i, k, j) con i = x + 42, j = z + 42 (puede ser negativo).

signal chunk_loaded(cx: int, cy: int)

const LP := preload("res://scripts/world3d/lowpoly.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const Atlas := preload("res://scripts/world3d/block_atlas.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const Liquids := preload("res://scripts/world3d/liquids_3d.gd")

const HALF := 42.0
const CH := 12           # celdas por trozo
const KMIN := -16        # fondo excavable (más abajo: roca madre)
const STONE_K := -5      # de aquí hacia abajo el bloque es piedra
const R_SYNC := 3        # trozos cargados al iniciar (radio)
const PER_FRAME := 1     # trozos nuevos por cuadro

var noise: FastNoiseLite
var data := {}                   # Vector2i -> {H, KT}
var dug := {}                    # Vector3i -> true
var carved := {}                 # Vector3i -> true (cuevas generadas)
var chunk_carved := {}           # Vector2i -> {Vector3i: true}
var regions := {}                # regiones de 40x40 con cuevas ya generadas
var wmat: ShaderMaterial
var chunk_dug := {}              # Vector2i -> {Vector3i: true}
var chunks := {}                 # Vector2i -> {mi, cs}
var mat: ShaderMaterial
var focus: Node3D
var _dst: SurfaceTool
var _dcount := 0
var r_load := 4          # trozos que se mantienen alrededor de Juli (se ajusta a la calidad)
var r_keep := 5          # más allá de esto se descargan
var _qcenter := Vector2i(99999, 99999)
var _queue: Array = []


## Detalle de pasto procedural (ligero): moteado, vetas de hojas y manchas cálidas; se desvanece con la distancia.
const TERRAIN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
varying float up;
uniform vec3 season_tint = vec3(1.0);
uniform float snow = 0.0;
float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL.y;
}
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float fade = 1.0 - smoothstep(22.0, 50.0, length(VERTEX));
	float speck = h21(floor(wp.xz * 7.0));
	float blades = vn(vec2(wp.x * 16.0 + wp.z * 4.0, wp.z * 3.5));
	float patch = vn(wp.xz * 0.4);
	float detail = (speck - 0.5) * 0.24 + (blades - 0.5) * 0.34 + (patch - 0.5) * 0.28;
	vec3 col = base * (1.0 + detail * fade);
	col *= mix(vec3(1.0), vec3(1.10, 1.04, 0.84), patch * fade * 0.55);
	col *= season_tint;
	float sn = snow * smoothstep(0.55, 0.85, up);
	col = mix(col, vec3(0.86, 0.90, 1.0), sn);
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""


func setup(n: FastNoiseLite) -> void:
	noise = n
	var tsh := Shader.new()
	tsh.code = TERRAIN_SHADER
	mat = ShaderMaterial.new()
	mat.shader = tsh
	var wsh := Shader.new()
	wsh.code = Liquids.WATER_SHADER
	wmat = ShaderMaterial.new()
	wmat.shader = wsh
	var c0 := Vector2i(floori(HALF / float(CH)), floori((HALF + 15.0) / float(CH)))
	for dy in range(-R_SYNC, R_SYNC + 1):
		for dx in range(-R_SYNC, R_SYNC + 1):
			_load(Vector2i(c0.x + dx, c0.y + dy))


# ---------------------------------------------------------------- datos por columna
static func key_of(i: int, j: int) -> Vector2i:
	return Vector2i(floori(float(i) / float(CH)), floori(float(j) / float(CH)))


func _data(k: Vector2i) -> Dictionary:
	if data.has(k):
		return data[k]
	var hh := PackedFloat32Array()
	hh.resize((CH + 1) * (CH + 1))
	for jj in CH + 1:
		for ii in CH + 1:
			hh[jj * (CH + 1) + ii] = WorldGen.height(float(k.x * CH + ii) - HALF, float(k.y * CH + jj) - HALF, noise)
	var kk := PackedInt32Array()
	kk.resize(CH * CH)
	for jj in CH:
		for ii in CH:
			var a := minf(hh[jj * (CH + 1) + ii], hh[jj * (CH + 1) + ii + 1])
			var b := minf(hh[(jj + 1) * (CH + 1) + ii], hh[(jj + 1) * (CH + 1) + ii + 1])
			kk[jj * CH + ii] = floori(minf(a, b)) - 1
	var d := {"H": hh, "KT": kk}
	data[k] = d
	return d


func h(i: int, j: int) -> float:
	var k := key_of(i, j)
	var d := _data(k)
	return d["H"][(j - k.y * CH) * (CH + 1) + (i - k.x * CH)]


func kt(i: int, j: int) -> int:
	var k := key_of(i, j)
	var d := _data(k)
	return d["KT"][(j - k.y * CH) * CH + (i - k.x * CH)]


func solid(i: int, j: int, k: int) -> bool:
	if k < KMIN:
		return true
	if k > kt(i, j):
		return false
	return not _gone(i, j, k)


func _gone(i: int, j: int, k: int) -> bool:
	var v := Vector3i(i, k, j)
	return dug.has(v) or carved.has(v)


func top_dug(i: int, j: int) -> bool:
	return _gone(i, j, kt(i, j))


## ¿Está Juli bajo la superficie (cueva / túnel)? Sirve para encender su antorcha.
func covered(p: Vector3) -> bool:
	var i := floori(p.x + HALF)
	var j := floori(p.z + HALF)
	return p.y + 1.8 < h(i, j)


# ---------------------------------------------------------------- cuevas (entradas en montañas)
const REG := 40


func _ensure_regions(cx: int, cy: int) -> void:
	var i0 := cx * CH
	var j0 := cy * CH
	for rz in range(floori(float(j0 - 20) / REG), floori(float(j0 + CH + 20) / REG) + 1):
		for rx in range(floori(float(i0 - 20) / REG), floori(float(i0 + CH + 20) / REG) + 1):
			_gen_region(rx, rz)


func _gen_region(rx: int, rz: int) -> void:
	var rk := Vector2i(rx, rz)
	if regions.has(rk):
		return
	regions[rk] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = (rx * 92837111) ^ (rz * 689287499) ^ 777
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for a in 3:
		var mi := rx * REG + rng.randi_range(0, REG - 1)
		var mj := rz * REG + rng.randi_range(0, REG - 1)
		var wx := float(mi) - HALF
		var wz := float(mj) - HALF
		if WorldGen.blend(wx, wz) < 1.0 or WorldGen.mount(wx, wz) < 0.35:
			continue
		var top := kt(mi, mj)
		if top < 6:
			continue
		# túnel sinuoso que baja y se ensancha en cámaras
		var ci := mi
		var cj := mj
		var ck := top - 1
		var d: Vector2i = dirs[rng.randi_range(0, 3)]
		var steps := rng.randi_range(28, 46)
		for t in steps:
			var rw := 2 if t % 14 == 13 else 1
			_carve_box(ci, cj, ck, rw, rw, 1 if rw == 1 else 2)
			if rng.randf() < 0.18:
				d = dirs[rng.randi_range(0, 3)]
			ci += d.x
			cj += d.y
			if rng.randf() < 0.5 and ck > KMIN + 6:
				ck -= 1
		_carve_box(ci, cj, ck, 3, 3, 3)
		# galería lateral
		var side := Vector2i(d.y, d.x)
		for t in 10:
			_carve_box(ci + side.x * t, cj + side.y * t, ck, 1, 1, 1)


## Quita un cubo de (2r+1) de ancho por (2*rv+1) de alto centrado en (ci, ck, cj).
@warning_ignore("integer_division")
func _carve_box(ci: int, cj: int, ck: int, rw: int, _rd: int, rv: int) -> void:
	for dj in range(-rw, rw + 1):
		for di in range(-rw, rw + 1):
			for dk in range(-1, rv + 1):
				var i := ci + di
				var j := cj + dj
				var k := ck + dk
				if k < KMIN + 2 or k > kt(i, j):
					continue
				var v := Vector3i(i, k, j)
				carved[v] = true
				var key := key_of(i, j)
				if not chunk_carved.has(key):
					chunk_carved[key] = {}
				chunk_carved[key][v] = true


func block_center(v: Vector3i) -> Vector3:
	return Vector3(float(v.x) - HALF + 0.5, float(v.y) + 0.5, float(v.z) - HALF + 0.5)


func kind_of(v: Vector3i) -> String:
	var o := ore_at(v)
	if o != "":
		return o
	if v.y >= kt(v.x, v.z) - 3:
		var wx := float(v.x) - HALF
		var wz := float(v.z) - HALF
		if WorldGen.blend(wx, wz) > 0.6:
			var bio := WorldGen.biome(wx, wz)
			if bio == WorldGen.ARENA or bio == WorldGen.OCEANO:
				return "arena"
			if bio == WorldGen.NIEVE:
				return "hielo"
			if bio == WorldGen.MONTANA and v.y >= 16 + int(32.0 * WorldGen.Route.massif(wx, wz)):
				return "hielo"
	return "piedra" if v.y <= maxi(STONE_K, kt(v.x, v.z) - 5) else "tierra"


## Mineral escondido en ese bloque ("" si no hay). Siempre el mismo en cada partida.
func ore_at(v: Vector3i) -> String:
	var hv := ((v.x * 7349 + 13) ^ (v.z * 9173 + 29) ^ (v.y * 3511 + 71)) & 0xffff
	hv = (hv * 2654435761) & 0xffff
	var r := hv % 1000
	if v.y <= -4 and r < 70:
		return "carbon"
	if v.y <= -6 and r >= 70 and r < 108:
		return "cobre"
	if v.y <= -8 and r >= 108 and r < 136:
		return "hierro"
	if v.y >= -6 and v.y <= -1 and r >= 136 and r < 160:
		return "arcilla"
	if v.y >= -8 and v.y <= -1 and r >= 161 and r < 200:
		return "grava"
	if v.y <= -9 and r >= 201 and r < 212:
		return "cuarzo"
	if v.y <= -12 and r >= 212 and r < 222:
		return "oro"
	if v.y <= -14 and r >= 222 and r < 227:
		return "esmeralda"
	if v.y <= -11 and r >= 228 and r < 237:
		return "diamante"
	if v.y <= -15 and r >= 237 and r < 241:
		return "cristal_magico"
	return ""


## Altura (entera) de la superficie en esa columna del mundo.
func column_top(wx: int, wz: int) -> int:
	return kt(wx + int(HALF), wz + int(HALF)) + 1


## ¿Esa celda del mundo está dentro de tierra sólida del terreno?
func solid_world(c: Vector3i) -> bool:
	return solid(c.x + int(HALF), c.z + int(HALF), c.y)


## Devuelve "" si se puede excavar, o el motivo si no.
func why_not(v: Vector3i) -> String:
	if v.y < KMIN:
		return "Roca madre: no se rompe"
	if not solid(v.x, v.z, v.y):
		return "Ahí no hay nada que excavar"
	return ""


## Convierte un punto golpeado (y su normal) en el bloque excavable que le corresponde.
func voxel_from_hit(p: Vector3, nrm: Vector3) -> Variant:
	var q := p - nrm * 0.03
	var i := floori(q.x + HALF)
	var j := floori(q.z + HALF)
	var k := mini(floori(q.y), kt(i, j))
	if not solid(i, j, k):
		return null
	return Vector3i(i, k, j)


func _mark_rebuild(v: Vector3i, todo: Dictionary) -> void:
	for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var k := key_of(v.x + o.x, v.z + o.y)
		if chunks.has(k):
			todo[k] = true


func dig(v: Vector3i) -> void:
	dug[v] = true
	var id := key_of(v.x, v.z)
	if not chunk_dug.has(id):
		chunk_dug[id] = {}
	chunk_dug[id][v] = true
	var todo := {}
	_mark_rebuild(v, todo)
	for k in todo.keys():
		_rebuild(k.x, k.y)


## Carga masiva de bloques excavados (partida guardada): una sola reconstrucción por trozo.
func load_dug(list: Array) -> void:
	var todo := {}
	for r in list:
		var v := Vector3i(int(r[0]), int(r[1]), int(r[2]))
		dug[v] = true
		var id := key_of(v.x, v.z)
		if not chunk_dug.has(id):
			chunk_dug[id] = {}
		chunk_dug[id][v] = true
		_mark_rebuild(v, todo)
	for k in todo.keys():
		_rebuild(k.x, k.y)


# ---------------------------------------------------------------- carga / descarga de trozos
func _load(k: Vector2i) -> void:
	if chunks.has(k):
		return
	_rebuild(k.x, k.y)
	chunk_loaded.emit(k.x, k.y)


## Radio de trozos visibles (2 bajo · 3 medio · 4 alto). Forma parte del ajuste automático de calidad.
func set_view(r: int) -> void:
	r_load = r
	r_keep = r + 1
	_qcenter = Vector2i(99999, 99999)


## Carga de golpe los trozos alrededor de una posición (por ejemplo al cargar partida).
func ensure_around(pos: Vector3, radius: int = 1) -> void:
	var c := Vector2i(floori((pos.x + HALF) / float(CH)), floori((pos.z + HALF) / float(CH)))
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			_load(Vector2i(c.x + dx, c.y + dy))


func _process(_delta: float) -> void:
	if focus == null:
		var lv := get_parent()
		if lv != null and lv.get("player") != null:
			focus = lv.get("player")
		else:
			return
	var p := focus.global_position
	var c := Vector2i(floori((p.x + HALF) / float(CH)), floori((p.z + HALF) / float(CH)))
	_load(c)   # el trozo bajo los pies siempre existe
	if c != _qcenter:
		_qcenter = c
		_queue.clear()
		for dy in range(-r_load, r_load + 1):
			for dx in range(-r_load, r_load + 1):
				_queue.append(Vector2i(c.x + dx, c.y + dy))
		_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return (a - c).length_squared() < (b - c).length_squared())
		for k in chunks.keys():
			if maxi(absi(k.x - c.x), absi(k.y - c.y)) > r_keep:
				var rec: Dictionary = chunks[k]
				rec["mi"].get_parent().queue_free()
				chunks.erase(k)
	var built := 0
	while not _queue.is_empty() and built < PER_FRAME:
		var k: Vector2i = _queue.pop_front()
		if not chunks.has(k):
			_load(k)
			built += 1


# ---------------------------------------------------------------- mallas
func _rebuild(cx: int, cy: int) -> void:
	var id := Vector2i(cx, cy)
	var b := LP.Builder.new(true)
	_dst = SurfaceTool.new()
	_dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	_dcount = 0
	for j in range(cy * CH, cy * CH + CH):
		for i in range(cx * CH, cx * CH + CH):
			if not top_dug(i, j):
				_block_cell(b, i, j)
	_ensure_regions(cx, cy)
	for d in chunk_dug.get(id, {}).keys():
		_dirt_faces(d)
	for d in chunk_carved.get(id, {}).keys():
		_dirt_faces(d)
	var mesh := b.build()
	mesh.surface_set_material(0, mat)
	if _dcount > 0:
		var si := mesh.get_surface_count()
		_dst.commit(mesh)
		mesh.surface_set_material(si, Atlas.mat_opaque())
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	if not chunks.has(id):
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.set_meta("dig", true)
		var mi := MeshInstance3D.new()
		mi.name = "Terrain_%d_%d" % [cx, cy]
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		body.add_child(cs)
		add_child(body)
		chunks[id] = {"mi": mi, "cs": cs}
		_build_water(body, cx, cy)
	chunks[id]["mi"].mesh = mesh
	chunks[id]["cs"].shape = shape


## Agua de ríos (y de charcos): una malla plana por trozo, solo fuera de la isla.
func _build_water(body: Node3D, cx: int, cy: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var y := CabinBuilder.WATER_Y
	for j in range(cy * CH, cy * CH + CH):
		for i in range(cx * CH, cx * CH + CH):
			var wx := i - int(HALF)
			var wz := j - int(HALF)
			if maxi(absi(wx), absi(wz)) < 44:
				continue
			var hs := [h(i, j), h(i + 1, j), h(i, j + 1), h(i + 1, j + 1)]
			if minf(minf(hs[0], hs[1]), minf(hs[2], hs[3])) > y - 0.05:
				continue
			var ps := [Vector3(wx, y, wz), Vector3(wx + 1, y, wz), Vector3(wx, y, wz + 1), Vector3(wx + 1, y, wz + 1)]
			for idx in [0, 2, 1, 1, 2, 3]:
				st.set_normal(Vector3.UP)
				var e := clampf(1.0 - (y - float(hs[idx])) / 1.0, 0.0, 1.0)
				st.set_color(Color(e, 0, 0, 1))
				st.add_vertex(ps[idx])
			n += 1
	if n == 0:
		return
	var wi := MeshInstance3D.new()
	wi.name = "Agua"
	wi.mesh = st.commit()
	wi.material_override = wmat
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(wi)


func _terrain_cell(b: LP.Builder, i: int, j: int) -> void:
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var p00 := Vector3(x0, h(i, j), z0)
	var p10 := Vector3(x0 + 1.0, h(i + 1, j), z0)
	var p01 := Vector3(x0, h(i, j + 1), z0 + 1.0)
	var p11 := Vector3(x0 + 1.0, h(i + 1, j + 1), z0 + 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 1000 + j + 17
	var c1 := CabinBuilder._ground_color(p00, p10, p01, noise, rng)
	var c2 := CabinBuilder._ground_color(p10, p11, p01, noise, rng)
	b.tri(p00, p10, p01, WorldGen.biome_color(c1, p00, p10, p01))
	b.tri(p10, p11, p01, WorldGen.biome_color(c2, p10, p11, p01))


func _tile_of(v: Vector3i) -> int:
	match kind_of(v):
		"carbon":
			return Atlas.COAL
		"cobre":
			return Atlas.COPPER
		"diamante":
			return Atlas.DIAMOND
		"hierro":
			return Atlas.IRON
		"oro":
			return Atlas.GOLD
		"cuarzo":
			return Atlas.QUARTZ
		"esmeralda":
			return Atlas.EMERALD
		"cristal_magico":
			return Atlas.MAGIC_CRYSTAL
		"arcilla":
			return Atlas.CLAY
		"arena":
			return Atlas.SAND
		"grava":
			return Atlas.GRAVEL
		"hielo":
			return Atlas.ICE
		"piedra":
			return Atlas.STONE
	return Atlas.DIRT


func _shade(v: Vector3i, f: float) -> Color:
	var hv := ((v.x * 73856093) ^ (v.z * 19349663) ^ (v.y * 83492791)) & 0xff
	var j := (0.93 + 0.14 * float(hv) / 255.0) * f
	var deep := clampf(1.0 + float(v.y) * 0.025, 0.6, 1.0)   # más oscuro mientras más profundo
	return Color(j * deep, j * deep, j * deep, 1.0)


func _dq(p: Array, n: Vector3, tile: int, c: Color, v1: Array) -> void:
	# v1 = coordenada v (0 abajo.. 1 arriba) de cada esquina; u = 0,1,1,0
	var us := [0.0, 1.0, 1.0, 0.0]
	var uvs := []
	for k in 4:
		uvs.append(Atlas.uv(tile, us[k], 1.0 - float(v1[k])))
	Atlas.quad(_dst, p, n, uvs, [c, c, c, c], false)
	_dcount += 1


func _flat(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, tile: int, c: Color) -> void:
	var uvs := [Atlas.uv(tile, 0, 0), Atlas.uv(tile, 1, 0), Atlas.uv(tile, 1, 1), Atlas.uv(tile, 0, 1)]
	Atlas.quad(_dst, [p0, p1, p2, p3], n, uvs, [c, c, c, c], false)
	_dcount += 1


func _dirt_faces(d: Vector3i) -> void:
	var i := d.x
	var j := d.z
	var k := d.y
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var yk := float(k)
	if solid(i, j, k + 1):
		var vv := Vector3i(i, k + 1, j)
		_flat(Vector3(x0, yk + 1, z0), Vector3(x0 + 1, yk + 1, z0), Vector3(x0 + 1, yk + 1, z0 + 1), Vector3(x0, yk + 1, z0 + 1), Vector3.DOWN, _tile_of(vv), _shade(vv, 0.7))
	if solid(i, j, k - 1):
		var vv := Vector3i(i, k - 1, j)
		_flat(Vector3(x0, yk, z0), Vector3(x0 + 1, yk, z0), Vector3(x0 + 1, yk, z0 + 1), Vector3(x0, yk, z0 + 1), Vector3.UP, _tile_of(vv), _shade(vv, 1.0))
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var ni: int = i + dir.x
		var nj: int = j + dir.y
		if solid(ni, nj, k):
			_face_side(i, j, k, dir, Vector3i(ni, k, nj))


## Cara lateral de 1 m del bloque vecino (en la dirección dir) que mira hacia la casilla (i, j) del nivel k.
func _face_side(i: int, j: int, k: int, dir: Vector2i, vv: Vector3i) -> void:
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var yk := float(k)
	var ax: float
	var az: float
	var bx: float
	var bz: float
	if dir.x == 1:
		ax = x0 + 1; az = z0; bx = x0 + 1; bz = z0 + 1
	elif dir.x == -1:
		ax = x0; az = z0; bx = x0; bz = z0 + 1
	elif dir.y == 1:
		ax = x0; az = z0 + 1; bx = x0 + 1; bz = z0 + 1
	else:
		ax = x0; az = z0; bx = x0 + 1; bz = z0
	var n := Vector3(-dir.x, 0, -dir.y)
	var side := 0.82 if dir.x != 0 else 0.92
	_dq([Vector3(ax, yk, az), Vector3(bx, yk, bz), Vector3(bx, yk + 1, bz), Vector3(ax, yk + 1, az)], n, _tile_of(vv), _shade(vv, side), [0.0, 0.0, 1.0, 1.0])


## Superficie de cubos: tapa plana a la altura del bloque y paredes de 1 m hacia los vecinos más bajos.
func _block_cell(b: LP.Builder, i: int, j: int) -> void:
	var k := kt(i, j)
	var y := float(k + 1)
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var p00 := Vector3(x0, y, z0)
	var p10 := Vector3(x0 + 1.0, y, z0)
	var p01 := Vector3(x0, y, z0 + 1.0)
	var p11 := Vector3(x0 + 1.0, y, z0 + 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 1000 + j + 17
	var col := WorldGen.biome_color(CabinBuilder._ground_color(p00, p10, p01, noise, rng), p00, p10, p01)
	b.tri(p00, p10, p01, col)
	b.tri(p10, p11, p01, col)
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var ni: int = i + dir.x
		var nj: int = j + dir.y
		var nk := kt(ni, nj)
		for lv in range(nk + 1, k + 1):
			_face_side(ni, nj, lv, Vector2i(-dir.x, -dir.y), Vector3i(i, lv, j))
