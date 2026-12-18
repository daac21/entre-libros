extends Node3D
## Terreno excavable de la cabaña: misma malla low poly de antes, pero en trozos,
## con bloques de tierra de 1 m debajo. Al quitar un bloque se rehace solo ese trozo
## (malla + colisión). Si se quita el bloque superior, desaparece ese cuadro de pasto.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")

const N := 84            # celdas por lado (1 m cada una)
const HALF := 42.0
const CH := 12           # celdas por trozo
const NCH := 7           # trozos por lado
const KMIN := -16        # fondo excavable (más abajo: roca madre)
const STONE_K := -5      # de aquí hacia abajo el bloque es piedra
const BORDER := 3        # no se excava junto al borde del mapa

var noise: FastNoiseLite
var H := PackedFloat32Array()    # alturas de vértices (N+1)²
var KT := PackedInt32Array()     # bloque superior de cada columna
var dug := {}                    # Vector3i -> true
var chunk_dug := {}              # id de trozo -> {Vector3i: true}
var chunks := {}                 # id de trozo -> {mi, cs}
var mat: StandardMaterial3D


func setup(n: FastNoiseLite) -> void:
	noise = n
	mat = LP.vmat(0.95)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	H.resize((N + 1) * (N + 1))
	KT.resize(N * N)
	for j in N + 1:
		for i in N + 1:
			H[j * (N + 1) + i] = CabinBuilder.terrain_height(float(i) - HALF, float(j) - HALF, n)
	for j in N:
		for i in N:
			var m := minf(minf(h(i, j), h(i + 1, j)), minf(h(i, j + 1), h(i + 1, j + 1)))
			KT[j * N + i] = floori(m) - 1
	for cy in NCH:
		for cx in NCH:
			_rebuild(cx, cy)


func h(i: int, j: int) -> float:
	return H[j * (N + 1) + i]


func solid(i: int, j: int, k: int) -> bool:
	if i < 0 or j < 0 or i >= N or j >= N:
		return true
	if k < KMIN:
		return true
	if k > KT[j * N + i]:
		return false
	return not dug.has(Vector3i(i, k, j))


func top_dug(i: int, j: int) -> bool:
	return dug.has(Vector3i(i, KT[j * N + i], j))


func block_center(v: Vector3i) -> Vector3:
	return Vector3(float(v.x) - HALF + 0.5, float(v.y) + 0.5, float(v.z) - HALF + 0.5)


func kind_of(v: Vector3i) -> String:
	return "piedra" if v.y <= STONE_K else "tierra"


## Devuelve "" si se puede excavar, o el motivo si no.
func why_not(v: Vector3i) -> String:
	if v.x < BORDER or v.z < BORDER or v.x >= N - BORDER or v.z >= N - BORDER:
		return "Aquí termina el mundo"
	if v.y < KMIN:
		return "Roca madre: no se rompe"
	if not solid(v.x, v.z, v.y):
		return "Ahí no hay nada que excavar"
	var c := block_center(v)
	if absf(c.x) < 5.3 and c.z > -3.9 and c.z < 4.9:
		return "No excaves bajo la cabaña"
	return ""


## Convierte un punto golpeado (y su normal) en el bloque excavable que le corresponde.
func voxel_from_hit(p: Vector3, nrm: Vector3) -> Variant:
	var q := p - nrm * 0.03
	var i := floori(q.x + HALF)
	var j := floori(q.z + HALF)
	if i < 0 or j < 0 or i >= N or j >= N:
		return null
	var k := mini(floori(q.y), KT[j * N + i])
	if not solid(i, j, k):
		return null
	return Vector3i(i, k, j)


func dig(v: Vector3i) -> void:
	dug[v] = true
	var id := _cid(v.x, v.z)
	if not chunk_dug.has(id):
		chunk_dug[id] = {}
	chunk_dug[id][v] = true
	var todo := {}
	for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cx := clampi(floori(float(v.x + o.x) / float(CH)), 0, NCH - 1)
		var cy := clampi(floori(float(v.z + o.y) / float(CH)), 0, NCH - 1)
		todo[cy * NCH + cx] = Vector2i(cx, cy)
	for key in todo.keys():
		_rebuild(todo[key].x, todo[key].y)


func _cid(i: int, j: int) -> int:
	return clampi(floori(float(j) / float(CH)), 0, NCH - 1) * NCH + clampi(floori(float(i) / float(CH)), 0, NCH - 1)


# ---------------------------------------------------------------- mallas
func _rebuild(cx: int, cy: int) -> void:
	var id := cy * NCH + cx
	var b := LP.Builder.new(true)
	for j in range(cy * CH, cy * CH + CH):
		for i in range(cx * CH, cx * CH + CH):
			if not top_dug(i, j):
				_terrain_cell(b, i, j)
	var set: Dictionary = chunk_dug.get(id, {})
	for d in set.keys():
		_dirt_faces(b, d)
	var mesh := b.build()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	if not chunks.has(id):
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.set_meta("dig", true)
		var mi := MeshInstance3D.new()
		mi.material_override = mat
		mi.name = "Terrain_%d_%d" % [cx, cy]
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		body.add_child(cs)
		add_child(body)
		chunks[id] = {"mi": mi, "cs": cs}
	chunks[id]["mi"].mesh = mesh
	chunks[id]["cs"].shape = shape


func _terrain_cell(b: LP.Builder, i: int, j: int) -> void:
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var p00 := Vector3(x0, h(i, j), z0)
	var p10 := Vector3(x0 + 1.0, h(i + 1, j), z0)
	var p01 := Vector3(x0, h(i, j + 1), z0 + 1.0)
	var p11 := Vector3(x0 + 1.0, h(i + 1, j + 1), z0 + 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 1000 + j + 17
	b.tri(p00, p10, p01, CabinBuilder._ground_color(p00, p10, p01, noise, rng))
	b.tri(p10, p11, p01, CabinBuilder._ground_color(p10, p11, p01, noise, rng))


func _dirt_color(v: Vector3i) -> Color:
	var hv := ((v.x * 73856093) ^ (v.z * 19349663) ^ (v.y * 83492791)) & 0xffff
	var jit := (float(hv % 100) / 100.0 - 0.5) * 0.07
	var base: Color
	if v.y <= STONE_K:
		base = Color(0.47, 0.48, 0.54).darkened(clampf(float(STONE_K - v.y) * 0.025, 0.0, 0.3))
	else:
		base = Color(0.50, 0.34, 0.21).darkened(clampf(float(-1 - v.y) * 0.04, 0.0, 0.2))
	return Color(base.r + jit, base.g + jit, base.b + jit)


func _quad(b: LP.Builder, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, col: Color) -> void:
	var c := (p1 - p0).cross(p2 - p0)
	if c.dot(n) > 0.0:
		b.tri(p0, p2, p1, col)
		b.tri(p0, p3, p2, col)
	else:
		b.tri(p0, p1, p2, col)
		b.tri(p0, p2, p3, col)


func _dirt_faces(b: LP.Builder, d: Vector3i) -> void:
	var i := d.x
	var j := d.z
	var k := d.y
	var x0 := float(i) - HALF
	var z0 := float(j) - HALF
	var yk := float(k)
	# techo y piso
	if solid(i, j, k + 1):
		_quad(b, Vector3(x0, yk + 1, z0), Vector3(x0 + 1, yk + 1, z0), Vector3(x0 + 1, yk + 1, z0 + 1), Vector3(x0, yk + 1, z0 + 1), Vector3.DOWN, _dirt_color(Vector3i(i, k + 1, j)))
	if solid(i, j, k - 1):
		_quad(b, Vector3(x0, yk, z0), Vector3(x0 + 1, yk, z0), Vector3(x0 + 1, yk, z0 + 1), Vector3(x0, yk, z0 + 1), Vector3.UP, _dirt_color(Vector3i(i, k - 1, j)))
	var top_d := k == KT[j * N + i]
	# paredes
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var ni: int = i + dir.x
		var nj: int = j + dir.y
		var inside := ni >= 0 and nj >= 0 and ni < N and nj < N
		# esquinas del borde compartido y sus alturas de terreno
		var ax: float
		var az: float
		var bx: float
		var bz: float
		var ha: float
		var hb: float
		if dir.x == 1:
			ax = x0 + 1; az = z0; bx = x0 + 1; bz = z0 + 1
			ha = h(i + 1, j); hb = h(i + 1, j + 1)
		elif dir.x == -1:
			ax = x0; az = z0; bx = x0; bz = z0 + 1
			ha = h(i, j); hb = h(i, j + 1)
		elif dir.y == 1:
			ax = x0; az = z0 + 1; bx = x0 + 1; bz = z0 + 1
			ha = h(i, j + 1); hb = h(i + 1, j + 1)
		else:
			ax = x0; az = z0; bx = x0 + 1; bz = z0
			ha = h(i, j); hb = h(i + 1, j)
		var n := Vector3(-dir.x, 0, -dir.y)
		var top_a := yk + 1.0
		var top_b := yk + 1.0
		var col := Color(0.5, 0.34, 0.21)
		var draw := false
		if solid(ni, nj, k):
			draw = true
			col = _dirt_color(Vector3i(ni, k, nj))
			if inside and (top_d or k == KT[nj * N + ni]):
				top_a = maxf(ha, top_a)     # sube hasta la superficie del terreno
				top_b = maxf(hb, top_b)
		elif top_d and inside and KT[nj * N + ni] < k and not top_dug(ni, nj):
			draw = true
			col = _dirt_color(Vector3i(i, k, j))
			top_a = maxf(ha, top_a)
			top_b = maxf(hb, top_b)
		if draw:
			_quad(b, Vector3(ax, yk, az), Vector3(bx, yk, bz), Vector3(bx, top_b, bz), Vector3(ax, top_a, az), n, col)
