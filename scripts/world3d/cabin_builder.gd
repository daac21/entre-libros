extends RefCounted
## Construye por código el mundo 3D de la cabaña (low poly estilizado, sin assets externos):
## terreno, cabaña de troncos, interior amueblado, árboles, flores, hongos, fogata, etc.
## Todo con color por vértice y MultiMesh para que sea ligero en Android.

const LP := preload("res://scripts/world3d/lowpoly.gd")

const LOG := Color(0.56, 0.34, 0.19)
const LOG2 := Color(0.47, 0.27, 0.15)
const PLANK := Color(0.70, 0.49, 0.29)
const DARKWOOD := Color(0.33, 0.20, 0.12)
const STONE := Color(0.56, 0.56, 0.62)
const ROOF_A := Color(0.33, 0.23, 0.52)
const ROOF_B := Color(0.27, 0.38, 0.60)
const WALL_H := 2.9
const PATH_AMP := 0.8

const POI := {
	"sign": Vector3(3.2, 0, 7.5),
	"door": Vector3(0, 0, 3.7),
	"campfire": Vector3(-8.0, 0, 7.5),
	"doghouse": Vector3(-4.6, 0, 5.2),
	"garden": Vector3(6.6, 0, 3.2),
	"book": Vector3(-0.8, 0.8, 0.2),
	"shelf": Vector3(-2.3, 0, -2.4),
	"bed": Vector3(1.9, 0, -2.0),
	"fireplace": Vector3(2.7, 0, -0.5),
	"chest": Vector3(-2.7, 0, 2.2),
	"potions": Vector3(-3.0, 0, 0.9),
	"tree": Vector3(0, 0, -11.5),
}


static func path_x(z: float) -> float:
	return sin(z * 0.2) * PATH_AMP


const LAKE_C := Vector2(-19.0, -12.0)
const LAKE_R := 7.5
const LAVA_Y := -1.3
const WATER_Y := -0.5


static func lake_dist(x: float, z: float) -> float:
	# distancia normalizada al centro del lago (1.0 = orilla), con borde irregular
	var dx := x - LAKE_C.x
	var dz := z - LAKE_C.y
	var a := atan2(dz, dx)
	var r := LAKE_R * (1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.09 * sin(a * 5.0 + 2.0))
	return sqrt(dx * dx + dz * dz) / r


static func terrain_height(x: float, z: float, n: FastNoiseLite) -> float:
	var d := sqrt(x * x + z * z)
	var h := n.get_noise_2d(x, z) * 2.4 + n.get_noise_2d(x * 2.4 + 40.0, z * 2.4) * 0.45
	h += smoothf(22.0, 42.0, d) * 5.5
	var flat := smoothf(CLEAR_R, CLEAR_R + 10.0, d)
	var corridor := 1.0
	if z > -1.0 and z < 38.0:
		var near_path := smoothf(2.0, 6.0, absf(x - path_x(z)))
		corridor = 1.0 - (1.0 - near_path) * smoothf(-1.0, 3.0, z) * smoothf(38.0, 30.0, z)
	var r := maxf(h * flat * corridor, -0.9)
	# foso de lava alrededor de la isla
	var m := maxf(absf(x), absf(z))
	var w := smoothf(31.0, 35.0, m) * (1.0 - smoothf(39.0, 41.5, m))
	r = lerpf(r, -2.4, w)
	# lago
	var l := lake_dist(x, z)
	if l < 1.35:
		var lw := 1.0 - smoothf(0.55, 1.35, l)
		r = lerpf(r, -3.4, lw)
	return r


static func smoothf(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


# ---------------------------------------------------------------- terreno
static func build_terrain(parent: Node3D, n: FastNoiseLite) -> void:
	var cells := 60
	var cell := 1.4
	var half := float(cells) * cell * 0.5
	var b := LP.Builder.new(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in cells:
		for j in cells:
			var x0 := -half + float(i) * cell
			var z0 := -half + float(j) * cell
			var p00 := Vector3(x0, terrain_height(x0, z0, n), z0)
			var p10 := Vector3(x0 + cell, terrain_height(x0 + cell, z0, n), z0)
			var p01 := Vector3(x0, terrain_height(x0, z0 + cell, n), z0 + cell)
			var p11 := Vector3(x0 + cell, terrain_height(x0 + cell, z0 + cell, n), z0 + cell)
			b.tri(p00, p10, p01, _ground_color(p00, p10, p01, n, rng))
			b.tri(p10, p11, p01, _ground_color(p10, p11, p01, n, rng))
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.95))
	mi.name = "Terrain"
	parent.add_child(mi)
	mi.create_trimesh_collision()


static func _ground_color(a: Vector3, b: Vector3, c: Vector3, n: FastNoiseLite, rng: RandomNumberGenerator) -> Color:
	var m := (a + b + c) / 3.0
	var t := n.get_noise_2d(m.x * 1.7 + 200.0, m.z * 1.7) * 0.5 + 0.5
	var col := Color(0.20, 0.47, 0.22).lerp(Color(0.34, 0.60, 0.26), t)
	col = col.lerp(Color(0.17, 0.46, 0.38), clampf(-m.y * 0.35, 0.0, 0.6))
	var d := Vector2(m.x, m.z).length()
	col = col.lerp(Color(0.16, 0.34, 0.26), smoothf(24.0, 40.0, d))
	col = col.lerp(Color(0.52, 0.42, 0.27), smoothf(8.5, 5.0, d) * 0.85)       # tierra alrededor de la cabaña
	if m.z > 0.0 and m.z < 36.0 and absf(m.x - path_x(m.z)) < 1.3:
		col = col.lerp(Color(0.55, 0.45, 0.30), 0.7)                            # camino de tierra
	var mx := maxf(absf(m.x), absf(m.z))
	col = col.lerp(Color(0.17, 0.12, 0.12), smoothf(29.0, 35.0, mx))              # roca volcanica del foso
	if mx > 29.0:
		col = col.lerp(Color(0.75, 0.22, 0.06), (1.0 - smoothf(LAVA_Y, LAVA_Y + 0.9, m.y)) * 0.8)   # brillo de la lava
	var ll := lake_dist(m.x, m.z)
	if ll < 1.6:
		col = col.lerp(Color(0.80, 0.72, 0.48), 1.0 - smoothf(0.9, 1.6, ll))      # arena del lago
	var j := rng.randf_range(-0.035, 0.035)
	return Color(col.r + j, col.g + j, col.b + j)


# ---------------------------------------------------------------- cabaña
## true = la cabaña es de bloques del juego (ver cabin_blocks.gd) y no se dibuja la antigua.
const BLOCK_CABIN := true
const DECOR := false      # decoración fija de la zona de construcción (cerca, farolas, fogata, huerto...): desactivada
const CLEAR_R := 20.0     # radio despejado alrededor del inicio


static func build_cabin(parent: Node3D) -> Dictionary:
	if BLOCK_CABIN:
		var dd := Node3D.new()
		dd.name = "Door"
		parent.add_child(dd)
		return {"door": dd, "door_shape": CollisionShape3D.new()}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var b := LP.Builder.new(true)
	var glass := LP.Builder.new(true)
	# --- piso exterior (losa) y suelo interior de tablones
	for k in 12:
		var z := -2.85 + float(k) * 0.5
		var c := PLANK.lerp(PLANK.darkened(0.12), rng.randf())
		b.add(LP.box(Vector3(6.7, 0.07, 0.47)), LP.xf(Vector3(0, 0.0, z)), c)
	# --- paredes de troncos con huecos (puerta y ventanas)
	var cuts_front := [
		{"a0": -0.8, "a1": 0.8, "y0": 0.0, "y1": 2.3},
		{"a0": 1.55, "a1": 2.85, "y0": 0.95, "y1": 2.0},
		{"a0": -2.85, "a1": -1.55, "y0": 0.95, "y1": 2.0},
	]
	var cuts_back := [{"a0": -0.65, "a1": 0.65, "y0": 0.95, "y1": 2.0}]
	var cuts_left := [{"a0": -0.65, "a1": 0.65, "y0": 0.95, "y1": 2.0}]
	var cuts_right := [{"a0": 1.5, "a1": 2.5, "y0": 0.95, "y1": 2.0}]
	for k in 9:
		var y := 0.17 + float(k) * 0.335
		var even := k % 2 == 0
		var fb: Array = [-3.85, 3.85] if even else [-3.2, 3.2]
		var sd: Array = [-2.7, 2.7] if even else [-3.35, 3.35]
		_log_row(b, rng, true, 3.0, fb[0], fb[1], cuts_front, y)
		_log_row(b, rng, true, -3.0, fb[0], fb[1], cuts_back, y)
		_log_row(b, rng, false, -3.5, sd[0], sd[1], cuts_left, y)
		_log_row(b, rng, false, 3.5, sd[0], sd[1], cuts_right, y)
	# --- techo a dos aguas (cumbrera a lo largo de Z; puerta en el hastial)
	var ang := 26.0
	var panel_len := 4.56
	for side in [-1.0, 1.0]:
		var center := Vector3(side * 2.05, 3.75, 0)
		var pt := LP.xf(center, Vector3(0, 0, -side * ang))
		b.add(LP.box(Vector3(panel_len, 0.16, 7.9)), pt, Color(0.25, 0.17, 0.12))
		for r in 9:
			var off := -panel_len * 0.5 + 0.28 + float(r) * 0.5
			var col: Color = ROOF_A if r % 2 == 0 else ROOF_B
			b.add(LP.box(Vector3(0.52, 0.07, 7.95)), pt * LP.xf(Vector3(off, 0.1, 0)), col)
	b.add(LP.cyl(0.14, 0.14, 8.0, 6), LP.xf(Vector3(0, 4.78, 0), Vector3(90, 0, 0)), DARKWOOD)
	for zf in [-3.0, 3.0]:
		b.add(LP.prism(Vector3(7.2, 1.65, 0.3), 0.5), LP.xf(Vector3(0, 2.9 + 0.825, zf)), PLANK.darkened(0.1))
		for q in 6:
			b.add(LP.box(Vector3(0.05, 1.3, 0.04)), LP.xf(Vector3(-1.5 + float(q) * 0.6, 3.5, zf + signf(zf) * 0.17)), DARKWOOD)
	# --- marcos de puerta y ventanas
	b.add(LP.box(Vector3(0.14, 2.4, 0.42)), LP.xf(Vector3(-0.87, 1.2, 3.0)), DARKWOOD)
	b.add(LP.box(Vector3(0.14, 2.4, 0.42)), LP.xf(Vector3(0.87, 1.2, 3.0)), DARKWOOD)
	b.add(LP.box(Vector3(1.9, 0.16, 0.42)), LP.xf(Vector3(0, 2.38, 3.0)), DARKWOOD)
	var wins := [
		Vector3(2.2, 1.475, 3.0), Vector3(-2.2, 1.475, 3.0), Vector3(0, 1.475, -3.0),
		Vector3(-3.5, 1.475, 0), Vector3(3.5, 1.475, 2.0),
	]
	for w in wins:
		var side_wall := absf(w.x) > 3.0
		var sz := Vector2(1.35, 1.1)
		var rot := Vector3(0, 90, 0) if side_wall else Vector3.ZERO
		_window(b, glass, w, sz, rot)
	# --- porche: techito, postes, tapete, escalón
	b.add(LP.box(Vector3(3.2, 0.12, 1.9)), LP.xf(Vector3(0, 2.75, 4.0), Vector3(10, 0, 0)), ROOF_A)
	b.add(LP.box(Vector3(3.2, 0.06, 1.9)), LP.xf(Vector3(0, 2.82, 4.0), Vector3(10, 0, 0)), ROOF_B)
	for px in [-1.45, 1.45]:
		b.add(LP.cyl(0.09, 0.1, 2.6, 7), LP.xf(Vector3(px, 1.3, 4.7)), LOG)
	b.add(LP.box(Vector3(1.4, 0.03, 0.9)), LP.xf(Vector3(0, 0.02, 3.8)), Color(0.55, 0.15, 0.25))
	b.add(LP.box(Vector3(1.2, 0.03, 0.7)), LP.xf(Vector3(0, 0.035, 3.8)), Color(0.85, 0.65, 0.35))
	# --- chimenea de piedra (exterior) + hogar (interior)
	_stone_stack(b, rng, Vector3(4.06, 0, -0.5), Vector3(0.78, 5.15, 1.0))
	_stone_stack(b, rng, Vector3(3.0, 0, -0.5), Vector3(0.62, 1.55, 1.8))
	b.add(LP.box(Vector3(0.95, 0.2, 1.2)), LP.xf(Vector3(4.06, 5.2, -0.5)), STONE.darkened(0.25))
	# --- techo interior y vigas
	b.add(LP.box(Vector3(7.0, 0.1, 6.0)), LP.xf(Vector3(0, 2.88, 0)), PLANK.darkened(0.2))
	for z in [-2.0, 0.0, 2.0]:
		b.add(LP.box(Vector3(7.1, 0.2, 0.2)), LP.xf(Vector3(0, 2.76, z)), DARKWOOD)
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.9, 0.12))
	mi.name = "CabinShell"
	parent.add_child(mi)
	var gm := LP.mesh_instance(glass.build(), LP.emissive(Color(1.0, 0.8, 0.5), 0.85))
	gm.name = "Windows"
	parent.add_child(gm)
	# --- colisiones de paredes y suelo
	LP.box_collider(parent, Vector3(0, -0.02, 0), Vector3(7.0, 0.12, 6.2))
	LP.box_collider(parent, Vector3(-2.35, 1.5, 3.0), Vector3(3.1, 3.0, 0.4))
	LP.box_collider(parent, Vector3(2.35, 1.5, 3.0), Vector3(3.1, 3.0, 0.4))
	LP.box_collider(parent, Vector3(0, 2.7, 3.0), Vector3(1.7, 0.6, 0.4))
	LP.box_collider(parent, Vector3(0, 1.5, -3.0), Vector3(7.4, 3.0, 0.4))
	LP.box_collider(parent, Vector3(-3.5, 1.5, 0), Vector3(0.4, 3.0, 6.4))
	LP.box_collider(parent, Vector3(3.5, 1.5, 0), Vector3(0.4, 3.0, 6.4))
	LP.box_collider(parent, Vector3(4.06, 2.5, -0.5), Vector3(0.9, 5.0, 1.1))
	# --- puerta con bisagra
	var door := Node3D.new()
	door.name = "Door"
	door.position = Vector3(-0.78, 0, 3.0)
	parent.add_child(door)
	var db := LP.Builder.new(true)
	for k in 5:
		db.add(LP.box(Vector3(0.3, 2.2, 0.1)), LP.xf(Vector3(0.15 + float(k) * 0.3, 1.1, 0)), PLANK.lerp(LOG, 0.25 * float(k % 2)))
	db.add(LP.box(Vector3(1.5, 0.1, 0.13)), LP.xf(Vector3(0.75, 0.5, 0)), DARKWOOD)
	db.add(LP.box(Vector3(1.5, 0.1, 0.13)), LP.xf(Vector3(0.75, 1.75, 0)), DARKWOOD)
	db.add(LP.sphere(0.06, 8, 4), LP.xf(Vector3(1.32, 1.05, -0.1)), Color(0.9, 0.75, 0.3))
	db.add(LP.sphere(0.06, 8, 4), LP.xf(Vector3(1.32, 1.05, 0.1)), Color(0.9, 0.75, 0.3))
	door.add_child(LP.mesh_instance(db.build(), LP.vmat(0.85, 0.1)))
	var door_body := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(1.5, 2.2, 0.14)
	dcs.shape = dshape
	dcs.position = Vector3(0.75, 1.1, 0)
	door_body.add_child(dcs)
	door.add_child(door_body)
	return {"door": door, "door_shape": dcs}


static func _log_row(b, rng: RandomNumberGenerator, along_x: bool, fixed: float, a0: float, a1: float, cuts: Array, y: float) -> void:
	var blocked: Array = []
	for c in cuts:
		if y >= c["y0"] - 0.05 and y <= c["y1"] + 0.05:
			blocked.append(Vector2(c["a0"], c["a1"]))
	blocked.sort_custom(func(p, q): return p.x < q.x)
	var cur := a0
	var segs: Array = []
	for r in blocked:
		if r.x > cur:
			segs.append(Vector2(cur, r.x))
		cur = maxf(cur, r.y)
	if cur < a1:
		segs.append(Vector2(cur, a1))
	for s in segs:
		var length: float = s.y - s.x
		if length < 0.1:
			continue
		var mid: float = (s.x + s.y) * 0.5
		var col := LOG.lerp(LOG2, rng.randf())
		var pos := Vector3(mid, y, fixed) if along_x else Vector3(fixed, y, mid)
		var rot := Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0)
		b.add(LP.cyl(0.17, 0.17, length, 7), LP.xf(pos, rot), col)


static func _window(b, glass, center: Vector3, size: Vector2, rot: Vector3) -> void:
	var t := LP.xf(center, rot)
	var wood := DARKWOOD.lightened(0.1)
	b.add(LP.box(Vector3(size.x + 0.2, 0.1, 0.3)), t * LP.xf(Vector3(0, size.y * 0.5 + 0.05, 0)), wood)
	b.add(LP.box(Vector3(size.x + 0.3, 0.1, 0.4)), t * LP.xf(Vector3(0, -size.y * 0.5 - 0.05, 0.05)), wood)
	b.add(LP.box(Vector3(0.1, size.y, 0.3)), t * LP.xf(Vector3(-size.x * 0.5 - 0.05, 0, 0)), wood)
	b.add(LP.box(Vector3(0.1, size.y, 0.3)), t * LP.xf(Vector3(size.x * 0.5 + 0.05, 0, 0)), wood)
	b.add(LP.box(Vector3(0.05, size.y, 0.12)), t, wood)
	b.add(LP.box(Vector3(size.x, 0.05, 0.12)), t, wood)
	glass.add(LP.box(Vector3(size.x, size.y, 0.06)), t, Color(1.0, 0.8, 0.5))
	for s in [-1.0, 1.0]:
		b.add(LP.box(Vector3(0.38, size.y + 0.1, 0.06)), t * LP.xf(Vector3(s * (size.x * 0.5 + 0.28), 0, 0.12), Vector3(0, s * 22, 0)), Color(0.20, 0.50, 0.55))
	# macetero con flores
	b.add(LP.box(Vector3(size.x + 0.3, 0.2, 0.3)), t * LP.xf(Vector3(0, -size.y * 0.5 - 0.22, 0.3)), DARKWOOD)
	var fcol := [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.35), Color(0.8, 0.5, 1.0)]
	for q in 6:
		var fx := -size.x * 0.42 + float(q) * (size.x * 0.84 / 5.0)
		b.add(LP.sphere(0.07, 8, 4), t * LP.xf(Vector3(fx, -size.y * 0.5 - 0.06, 0.3)), fcol[q % 3])
		b.add(LP.sphere(0.06, 6, 3), t * LP.xf(Vector3(fx + 0.04, -size.y * 0.5 - 0.1, 0.3)), Color(0.25, 0.6, 0.3))


static func _stone_stack(b, rng: RandomNumberGenerator, base: Vector3, size: Vector3) -> void:
	var rows := int(size.y / 0.3)
	for r in rows:
		var y := 0.15 + float(r) * 0.3
		var n := 3
		for k in n:
			var w := size.z / float(n)
			var c := STONE.lerp(STONE.darkened(0.2), rng.randf())
			var off := 0.0 if r % 2 == 0 else w * 0.5
			var z := base.z - size.z * 0.5 + w * (float(k) + 0.5) + off - (w * 0.5 if r % 2 == 1 else 0.0)
			b.add(LP.box(Vector3(size.x - 0.04 * float(r % 2), 0.27, w - 0.03)), LP.xf(Vector3(base.x, y, z)), c)


# ---------------------------------------------------------------- interior
static func build_interior(parent: Node3D) -> void:
	var b := LP.Builder.new(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var em := LP.Builder.new(true)
	# alfombra
	b.add(LP.cyl(1.55, 1.55, 0.03, 20), LP.xf(Vector3(0, 0.06, 0.6)), Color(0.45, 0.22, 0.58))
	b.add(LP.cyl(1.2, 1.2, 0.035, 20), LP.xf(Vector3(0, 0.065, 0.6)), Color(0.85, 0.68, 0.38))
	b.add(LP.cyl(0.85, 0.85, 0.04, 20), LP.xf(Vector3(0, 0.07, 0.6)), Color(0.30, 0.55, 0.60))
	# mesa y sillas
	b.add(LP.box(Vector3(1.35, 0.08, 0.85)), LP.xf(Vector3(-0.8, 0.78, 0.2)), PLANK)
	for lx in [-1.4, -0.2]:
		for lz in [-0.15, 0.55]:
			b.add(LP.cyl(0.05, 0.06, 0.75, 6), LP.xf(Vector3(lx, 0.38, lz)), DARKWOOD)
	for cz in [1.0, -0.6]:
		b.add(LP.box(Vector3(0.5, 0.06, 0.5)), LP.xf(Vector3(-0.8, 0.45, cz)), PLANK.darkened(0.1))
		b.add(LP.box(Vector3(0.5, 0.55, 0.06)), LP.xf(Vector3(-0.8, 0.78, cz + (0.22 if cz > 0 else -0.22))), PLANK.darkened(0.1))
		for lx in [-1.0, -0.6]:
			b.add(LP.cyl(0.03, 0.03, 0.45, 5), LP.xf(Vector3(lx, 0.22, cz)), DARKWOOD)
	# objetos sobre la mesa: libro abierto, taza, tintero con pluma, planta, vela
	b.add(LP.box(Vector3(0.36, 0.03, 0.26)), LP.xf(Vector3(-0.95, 0.84, 0.2), Vector3(0, 12, 0)), Color(0.40, 0.15, 0.25))
	em.add(LP.box(Vector3(0.16, 0.012, 0.22)), LP.xf(Vector3(-1.03, 0.862, 0.2), Vector3(0, 12, -4)), Color(1.0, 0.95, 0.75))
	em.add(LP.box(Vector3(0.16, 0.012, 0.22)), LP.xf(Vector3(-0.87, 0.862, 0.2), Vector3(0, 12, 4)), Color(1.0, 0.95, 0.75))
	b.add(LP.cyl(0.055, 0.04, 0.09, 8), LP.xf(Vector3(-0.45, 0.87, 0.35)), Color(0.95, 0.9, 0.85))
	b.add(LP.torus(0.012, 0.03, 8, 4), LP.xf(Vector3(-0.39, 0.87, 0.35), Vector3(90, 0, 0)), Color(0.95, 0.9, 0.85))
	b.add(LP.cyl(0.05, 0.06, 0.1, 8), LP.xf(Vector3(-0.6, 0.87, -0.05)), Color(0.15, 0.2, 0.45))
	b.add(LP.capsule(0.01, 0.34, 5, 2), LP.xf(Vector3(-0.58, 0.99, -0.05), Vector3(15, 0, 25)), Color(0.9, 0.35, 0.5))
	b.add(LP.cyl(0.07, 0.055, 0.1, 8), LP.xf(Vector3(-1.25, 0.87, -0.1)), Color(0.75, 0.4, 0.25))
	for k in 4:
		b.add(LP.sphere(0.07, 8, 4), LP.xf(Vector3(-1.25 + sin(float(k) * 1.6) * 0.05, 0.98 + float(k) * 0.02, -0.1 + cos(float(k) * 1.6) * 0.05), Vector3.ZERO, Vector3(1, 0.5, 1)), Color(0.3, 0.7, 0.4))
	b.add(LP.cyl(0.03, 0.035, 0.16, 7), LP.xf(Vector3(-0.35, 0.9, -0.2)), Color(0.98, 0.95, 0.85))
	em.add(LP.cone_flame(), LP.xf(Vector3(-0.35, 1.0, -0.2)), Color(1.0, 0.8, 0.3))
	# estantería con libros y frascos
	b.add(LP.box(Vector3(1.9, 2.2, 0.42)), LP.xf(Vector3(-2.3, 1.1, -2.62)), DARKWOOD)
	for lv in 5:
		var y := 0.15 + float(lv) * 0.46
		b.add(LP.box(Vector3(1.8, 0.05, 0.4)), LP.xf(Vector3(-2.3, y, -2.58)), PLANK)
		var x := -3.15
		while x < -1.5:
			var w := rng.randf_range(0.06, 0.14)
			var h := rng.randf_range(0.22, 0.38)
			if lv == 3 and rng.randf() < 0.18:
				b.add(LP.cyl(0.07, 0.08, 0.2, 8), LP.xf(Vector3(x, y + 0.13, -2.55)), Color(0.5, 0.8, 0.9))
				x += 0.2
				continue
			var col: Color = [Color(0.62, 0.15, 0.2), Color(0.2, 0.32, 0.55), Color(0.25, 0.5, 0.32), Color(0.5, 0.3, 0.62), Color(0.78, 0.55, 0.2)][rng.randi() % 5]
			b.add(LP.box(Vector3(w, h, 0.26)), LP.xf(Vector3(x + w * 0.5, y + 0.025 + h * 0.5, -2.55), Vector3(0, 0, rng.randf_range(-3, 3))), col)
			x += w + 0.01
	# cama con colcha de retazos
	b.add(LP.box(Vector3(1.15, 0.28, 2.1)), LP.xf(Vector3(2.2, 0.2, -1.85)), DARKWOOD)
	b.add(LP.box(Vector3(1.05, 0.2, 1.95)), LP.xf(Vector3(2.2, 0.44, -1.85)), Color(0.96, 0.93, 0.85))
	for gx in 3:
		for gz in 5:
			var cols := [Color(0.55, 0.3, 0.7), Color(0.25, 0.55, 0.6), Color(0.85, 0.5, 0.55), Color(0.9, 0.75, 0.4)]
			b.add(LP.box(Vector3(0.34, 0.05, 0.34)), LP.xf(Vector3(1.88 + float(gx) * 0.32, 0.56, -1.4 - float(gz) * 0.32 + 0.05)), cols[(gx + gz) % 4])
	b.add(LP.capsule(0.12, 0.7, 8, 3), LP.xf(Vector3(2.2, 0.63, -2.7), Vector3(0, 0, 90)), Color(0.98, 0.95, 0.9))
	b.add(LP.box(Vector3(1.2, 0.9, 0.1)), LP.xf(Vector3(2.2, 0.7, -2.88)), DARKWOOD)
	# cofre
	b.add(LP.box(Vector3(0.9, 0.5, 0.55)), LP.xf(Vector3(-2.7, 0.27, 2.25)), Color(0.42, 0.25, 0.14))
	b.add(LP.cyl(0.275, 0.275, 0.9, 10), LP.xf(Vector3(-2.7, 0.52, 2.25), Vector3(0, 0, 90), Vector3(1, 1, 1.0)), Color(0.46, 0.28, 0.15))
	b.add(LP.box(Vector3(0.1, 0.18, 0.06)), LP.xf(Vector3(-2.7, 0.55, 1.97)), Color(0.92, 0.75, 0.3))
	for bx in [-3.0, -2.4]:
		b.add(LP.box(Vector3(0.06, 0.52, 0.58)), LP.xf(Vector3(bx, 0.27, 2.25)), Color(0.35, 0.35, 0.42))
	# repisa con pociones (pared izquierda)
	b.add(LP.box(Vector3(0.3, 0.06, 1.5)), LP.xf(Vector3(-3.28, 1.55, 0.9)), PLANK)
	b.add(LP.box(Vector3(0.3, 0.06, 1.5)), LP.xf(Vector3(-3.28, 1.1, 0.9)), PLANK)
	var potion := [Color(0.9, 0.3, 0.55), Color(0.3, 0.8, 0.9), Color(0.7, 0.4, 1.0), Color(0.95, 0.8, 0.3), Color(0.4, 0.9, 0.5)]
	for k in 5:
		var z := 0.35 + float(k) * 0.28
		em.add(LP.sphere(0.075, 8, 4), LP.xf(Vector3(-3.26, 1.64, z)), potion[k])
		b.add(LP.cyl(0.025, 0.03, 0.08, 6), LP.xf(Vector3(-3.26, 1.74, z)), Color(0.6, 0.45, 0.3))
		b.add(LP.cyl(0.05, 0.06, 0.2, 8), LP.xf(Vector3(-3.26, 1.2, z)), Color(0.95, 0.95, 0.85))
	# planta grande y hierbas colgantes
	b.add(LP.cyl(0.22, 0.17, 0.35, 8), LP.xf(Vector3(2.8, 0.18, 2.3)), Color(0.78, 0.42, 0.28))
	for k in 7:
		var a := float(k) / 7.0 * TAU
		b.add(LP.sphere(0.2, 8, 4), LP.xf(Vector3(2.8 + cos(a) * 0.22, 0.75 + float(k % 3) * 0.2, 2.3 + sin(a) * 0.22), Vector3(0, -a * 57.0, 30), Vector3(1.6, 0.18, 0.7)), Color(0.22, 0.62, 0.35).lerp(Color(0.4, 0.78, 0.4), float(k % 2)))
	for hx in [-2.4, -1.9, 2.6]:
		b.add(LP.cyl(0.01, 0.01, 0.3, 4), LP.xf(Vector3(hx, 2.65, -2.8)), Color(0.4, 0.3, 0.2))
		b.add(LP.cone(0.1, 0.4), LP.xf(Vector3(hx, 2.35, -2.8), Vector3(180, 0, 0)), Color(0.45, 0.62, 0.3))
	# hogar: abertura oscura, troncos y brasas
	b.add(LP.box(Vector3(0.2, 1.0, 1.1)), LP.xf(Vector3(2.52, 0.55, -0.5)), Color(0.08, 0.06, 0.07))
	b.add(LP.capsule(0.07, 0.8, 8, 3), LP.xf(Vector3(2.56, 0.12, -0.5), Vector3(90, 0, 0)), Color(0.35, 0.2, 0.12))
	b.add(LP.capsule(0.07, 0.8, 8, 3), LP.xf(Vector3(2.56, 0.22, -0.3), Vector3(75, 0, 0)), Color(0.3, 0.18, 0.1))
	for k in 3:
		em.add(LP.cone(0.12 - float(k) * 0.02, 0.5 + float(k) * 0.1), LP.xf(Vector3(2.58, 0.4 + float(k) * 0.05, -0.75 + float(k) * 0.25)), Color(1.0, 0.55 - float(k) * 0.1, 0.15))
	b.add(LP.box(Vector3(0.35, 0.08, 1.9)), LP.xf(Vector3(2.7, 1.62, -0.5)), PLANK.darkened(0.1))
	b.add(LP.sphere(0.09, 8, 4), LP.xf(Vector3(2.7, 1.72, -1.1)), Color(0.9, 0.85, 0.7))
	b.add(LP.box(Vector3(0.12, 0.2, 0.16)), LP.xf(Vector3(2.7, 1.76, 0.0)), Color(0.5, 0.2, 0.2))
	# farol colgante del techo
	b.add(LP.cyl(0.01, 0.01, 0.5, 4), LP.xf(Vector3(0, 2.62, 0.4)), Color(0.15, 0.12, 0.1))
	b.add(LP.cyl(0.13, 0.1, 0.26, 6), LP.xf(Vector3(0, 2.25, 0.4)), Color(0.2, 0.17, 0.14))
	em.add(LP.sphere(0.1, 8, 4), LP.xf(Vector3(0, 2.25, 0.4)), Color(1.0, 0.85, 0.5))
	var shell := LP.mesh_instance(b.build(), LP.vmat(0.9, 0.1))
	shell.name = "InteriorProps"
	parent.add_child(shell)
	var glow := LP.mesh_instance(em.build(), LP.emissive(Color(1.0, 0.82, 0.5), 1.3))
	glow.material_override = _vcolor_emissive()
	glow.name = "InteriorGlow"
	parent.add_child(glow)
	# colisiones de muebles
	LP.box_collider(parent, Vector3(-0.8, 0.4, 0.2), Vector3(1.4, 0.9, 0.9))
	LP.box_collider(parent, Vector3(-2.3, 1.1, -2.6), Vector3(1.9, 2.2, 0.45))
	LP.box_collider(parent, Vector3(2.2, 0.35, -1.85), Vector3(1.2, 0.7, 2.1))
	LP.box_collider(parent, Vector3(-2.7, 0.3, 2.25), Vector3(0.95, 0.6, 0.6))
	LP.box_collider(parent, Vector3(2.9, 0.8, -0.5), Vector3(0.8, 1.6, 1.9))
	LP.box_collider(parent, Vector3(2.8, 0.5, 2.3), Vector3(0.5, 1.0, 0.5))


static func _vcolor_emissive() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.emission_enabled = true
	m.emission_energy_multiplier = 1.4
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission = Color(0.55, 0.45, 0.3)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


# ---------------------------------------------------------------- exterior
static func build_exterior(parent: Node3D, n: FastNoiseLite) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var out := {"lights": [], "page_points": [], "trees": []}
	var b := LP.Builder.new(true)
	var em := LP.Builder.new(true)
	# (el camino de piedras ahora son bloques reales: cabin_blocks.gd)
	if DECOR:
		# --- cerca baja a los lados del camino
		for side in [-1.0, 1.0]:
			var fz := 6.0
			while fz < 17.0:
				var fx: float = side * 4.4 + path_x(fz) * 0.2
				b.add(LP.box(Vector3(0.14, 1.0, 0.14)), LP.xf(Vector3(fx, 0.5, fz)), PLANK.darkened(0.15))
				b.add(LP.box(Vector3(0.1, 0.1, 1.95)), LP.xf(Vector3(fx, 0.8, fz + 1.0)), PLANK)
				b.add(LP.box(Vector3(0.1, 0.1, 1.95)), LP.xf(Vector3(fx, 0.45, fz + 1.0)), PLANK)
				LP.box_collider(parent, Vector3(fx, 0.7, fz + 1.0), Vector3(0.3, 1.4, 2.0))
				fz += 2.0
		# --- letrero con flechas
		var sg: Vector3 = POI["sign"]
		b.add(LP.cyl(0.07, 0.08, 1.7, 6), LP.xf(sg + Vector3(0, 0.85, 0)), LOG2)
		b.add(LP.box(Vector3(1.1, 0.3, 0.06)), LP.xf(sg + Vector3(0.3, 1.5, 0), Vector3(0, -6, 3)), PLANK)
		b.add(LP.prism(Vector3(0.3, 0.3, 0.06), 0.5), LP.xf(sg + Vector3(0.95, 1.5, 0), Vector3(0, -6, -90)), PLANK)
		b.add(LP.box(Vector3(0.9, 0.26, 0.06)), LP.xf(sg + Vector3(-0.2, 1.1, 0), Vector3(0, 8, -3)), PLANK.darkened(0.12))
		# --- farolas con luz
		for lp in [Vector3(-1.9, 0, 9.0), Vector3(2.0, 0, 15.0), Vector3(-1.5, 0, 4.6)]:
			b.add(LP.cyl(0.05, 0.07, 2.0, 6), LP.xf(lp + Vector3(0, 1.0, 0)), Color(0.18, 0.14, 0.12))
			b.add(LP.cyl(0.15, 0.09, 0.28, 6), LP.xf(lp + Vector3(0, 2.1, 0)), Color(0.2, 0.17, 0.14))
			em.add(LP.sphere(0.11, 8, 4), LP.xf(lp + Vector3(0, 2.1, 0)), Color(1.0, 0.82, 0.45))
			out["lights"].append({"pos": lp + Vector3(0, 2.1, 0), "range": 8.0, "energy": 0.8, "color": Color(1.0, 0.8, 0.5)})
		# --- fogata con troncos-asiento
		var cf: Vector3 = POI["campfire"]
		for k in 8:
			var a := float(k) / 8.0 * TAU
			b.add(LP.sphere(0.2, 6, 3), LP.xf(cf + Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75), Vector3.ZERO, Vector3(1, 0.7, 1)), Color(0.5, 0.5, 0.56).lerp(Color(0.38, 0.38, 0.44), rng.randf()))
		for k in 3:
			b.add(LP.capsule(0.07, 0.8, 7, 3), LP.xf(cf + Vector3(0, 0.15, 0), Vector3(80, k * 60.0, 0)), Color(0.3, 0.18, 0.1))
		for k in 3:
			em.add(LP.cone(0.18 - float(k) * 0.04, 0.6 + float(k) * 0.1, 6), LP.xf(cf + Vector3(sin(float(k) * 2.0) * 0.05, 0.4 + float(k) * 0.05, cos(float(k) * 2.0) * 0.05)), Color(1.0, 0.55 - float(k) * 0.1, 0.12))
		for a in [0.5, 2.7, 4.4]:
			b.add(LP.cyl(0.22, 0.22, 0.4, 8), LP.xf(cf + Vector3(cos(a) * 2.0, 0.2, sin(a) * 2.0)), LOG.lerp(LOG2, rng.randf()))
			b.add(LP.cyl(0.19, 0.19, 0.04, 8), LP.xf(cf + Vector3(cos(a) * 2.0, 0.41, sin(a) * 2.0)), PLANK)
		out["lights"].append({"pos": cf + Vector3(0, 0.9, 0), "range": 9.0, "energy": 1.6, "color": Color(1.0, 0.6, 0.3), "flicker": true})
		# --- casita de Candy
		var dh: Vector3 = POI["doghouse"]
		b.add(LP.box(Vector3(1.1, 0.8, 1.2)), LP.xf(dh + Vector3(0, 0.4, 0)), Color(0.78, 0.35, 0.35))
		b.add(LP.prism(Vector3(1.4, 0.55, 1.3), 0.5), LP.xf(dh + Vector3(0, 1.07, 0), Vector3(0, 90, 0)), ROOF_A)
		b.add(LP.cyl(0.3, 0.3, 0.1, 10), LP.xf(dh + Vector3(0, 0.3, 0.6), Vector3(90, 0, 0)), Color(0.12, 0.08, 0.1))
		b.add(LP.box(Vector3(0.6, 0.35, 0.1)), LP.xf(dh + Vector3(0, 0.17, 0.6)), Color(0.12, 0.08, 0.1))
		b.add(LP.box(Vector3(0.5, 0.14, 0.05)), LP.xf(dh + Vector3(0, 0.78, 0.63)), Color(0.97, 0.9, 0.7))
		b.add(LP.cyl(0.2, 0.15, 0.1, 10), LP.xf(dh + Vector3(0.9, 0.05, 0.9)), Color(0.45, 0.25, 0.6))
		# --- huerto con calabazas y verduras
		var gd: Vector3 = POI["garden"]
		b.add(LP.box(Vector3(3.0, 0.3, 1.6)), LP.xf(gd + Vector3(0, 0.15, 0)), LOG2)
		b.add(LP.box(Vector3(2.8, 0.1, 1.4)), LP.xf(gd + Vector3(0, 0.3, 0)), Color(0.28, 0.17, 0.12))
		for k in 5:
			b.add(LP.sphere(0.24, 9, 5), LP.xf(gd + Vector3(-1.1 + float(k) * 0.55, 0.5, 0.35 - float(k % 2) * 0.1), Vector3(0, rng.randf() * 90.0, 0), Vector3(1.15, 0.85, 1.15)), Color(0.96, 0.52, 0.12).lerp(Color(0.85, 0.4, 0.1), rng.randf()))
			b.add(LP.cyl(0.03, 0.04, 0.1, 5), LP.xf(gd + Vector3(-1.1 + float(k) * 0.55, 0.74, 0.35 - float(k % 2) * 0.1)), Color(0.3, 0.5, 0.2))
		for k in 5:
			b.add(LP.sphere(0.2, 8, 4), LP.xf(gd + Vector3(-1.1 + float(k) * 0.55, 0.45, -0.35)), Color(0.35, 0.68, 0.34).lerp(Color(0.5, 0.78, 0.4), rng.randf()))
		# --- leña apilada junto a la cabaña, tocón con hacha
		for row in 3:
			for k in (4 - row):
				b.add(LP.cyl(0.14, 0.14, 1.0, 7), LP.xf(Vector3(-4.35, 0.15 + float(row) * 0.27, 0.3 + float(k) * 0.3 + float(row) * 0.15), Vector3(90, 0, 0)), LOG.lerp(PLANK, rng.randf()))
		b.add(LP.cyl(0.35, 0.4, 0.5, 8), LP.xf(Vector3(-5.0, 0.25, 4.3)), LOG2)
		b.add(LP.cyl(0.33, 0.33, 0.03, 8), LP.xf(Vector3(-5.0, 0.51, 4.3)), PLANK)
		b.add(LP.box(Vector3(0.06, 0.75, 0.06)), LP.xf(Vector3(-5.0, 0.8, 4.3), Vector3(0, 0, 20)), LOG)
		b.add(LP.box(Vector3(0.25, 0.18, 0.04)), LP.xf(Vector3(-4.88, 1.1, 4.3), Vector3(0, 0, 20)), Color(0.7, 0.72, 0.78))
		# --- barril, cajas y mecedora en el porche
		b.add(LP.cyl(0.34, 0.3, 0.75, 9), LP.xf(Vector3(1.9, 0.38, 4.6)), Color(0.5, 0.3, 0.17))
		for h in [0.2, 0.55]:
			b.add(LP.cyl(0.355, 0.355, 0.05, 9), LP.xf(Vector3(1.9, h, 4.6)), Color(0.3, 0.3, 0.36))
		b.add(LP.box(Vector3(0.6, 0.5, 0.6)), LP.xf(Vector3(2.3, 0.25, 3.7), Vector3(0, 20, 0)), PLANK)
		b.add(LP.box(Vector3(0.45, 0.4, 0.45)), LP.xf(Vector3(2.4, 0.7, 3.7), Vector3(0, -10, 0)), PLANK.darkened(0.15))
		b.add(LP.box(Vector3(0.6, 0.06, 0.6)), LP.xf(Vector3(-2.2, 0.5, 4.2)), PLANK)
		b.add(LP.box(Vector3(0.6, 0.7, 0.06)), LP.xf(Vector3(-2.2, 0.88, 4.5), Vector3(-12, 0, 0)), PLANK)
		for rx in [-2.45, -1.95]:
			b.add(LP.torus(0.8, 0.86, 14, 4), LP.xf(Vector3(rx, 0.22, 4.2), Vector3(0, 0, 90), Vector3(1, 0.16, 0.6)), DARKWOOD)
	# --- gran árbol de las páginas (detrás de la cabaña)
	var tp: Vector3 = POI["tree"]
	b.add(LP.cyl(0.8, 1.2, 7.0, 9), LP.xf(tp + Vector3(0, 3.5, 0)), Color(0.34, 0.22, 0.2))
	for k in 5:
		var a := float(k) / 5.0 * TAU
		b.add(LP.capsule(0.22, 2.2, 6, 2), LP.xf(tp + Vector3(cos(a) * 1.15, 0.3, sin(a) * 1.15), Vector3(sin(a) * 40.0, 0, -cos(a) * 40.0)), Color(0.30, 0.19, 0.18))
	var canopy := LP.Builder.new(true)
	for k in 12:
		var a := float(k) / 12.0 * TAU
		var r := 2.8 + rng.randf() * 1.6
		canopy.add(LP.sphere(rng.randf_range(2.0, 2.8), 9, 5), LP.xf(tp + Vector3(cos(a) * r, 7.4 + rng.randf() * 2.2, sin(a) * r)), Color(0.14, 0.50, 0.50).lerp(Color(0.40, 0.30, 0.72), rng.randf()))
	canopy.add(LP.sphere(3.2, 10, 5), LP.xf(tp + Vector3(0, 9.3, 0)), Color(0.16, 0.56, 0.52))
	var cm := LP.mesh_instance(canopy.build(), _glow_leaf_material())
	cm.name = "GreatTreeCanopy"
	parent.add_child(cm)
	var pg := LP.Builder.new(true)
	for k in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.5, 5.0)
		var hp := tp + Vector3(cos(a) * r, rng.randf_range(4.5, 7.5), sin(a) * r)
		pg.add(LP.box(Vector3(0.025, rng.randf_range(0.6, 1.8), 0.025)), LP.xf(hp + Vector3(0, 0.4, 0)), Color(0.85, 0.8, 0.65))
		pg.add(LP.box(Vector3(0.26, 0.34, 0.015)), LP.xf(hp - Vector3(0, 0.55, 0), Vector3(0, rng.randf() * 180.0, rng.randf_range(-12, 12))), Color(0.98, 0.94, 0.8))
	parent.add_child(LP.mesh_instance(pg.build(), _vcolor_emissive()))
	LP.box_collider(parent, tp + Vector3(0, 3, 0), Vector3(2.0, 6.0, 2.0))
	# --- bosque (MultiMesh): pinos y árboles redondos
	# árboles: solo se decide DÓNDE van (misma distribución de siempre); los cubos los arma BlockWorld
	var tree_sets := [[0, 18], [1, 12], [2, 5]]
	for set in tree_sets:
		var count := 0
		var tries := 0
		while count < set[1] and tries < 900:
			tries += 1
			var x := rng.randf_range(-38.0, 38.0)
			var zz := rng.randf_range(-38.0, 38.0)
			if not _tree_spot_ok(x, zz):
				continue
			var sc := rng.randf_range(0.85, 1.55)
			var y := terrain_height(x, zz, n) - 0.05
			rng.randf()
			rng.randf_range(0.9, 1.2)
			count += 1
			out["trees"].append({"pos": Vector3(x, y, zz), "kind": set[0], "sc": sc})
	# --- arbustos, rocas, hierba, flores, hongos luminosos
	var bush := LP.Builder.new(true)
	bush.add(LP.box(Vector3(0.9, 0.5, 0.9)), LP.xf(Vector3(0, 0.25, 0)), Color(0.24, 0.55, 0.32))
	bush.add(LP.box(Vector3(0.6, 0.4, 0.6)), LP.xf(Vector3(-0.05, 0.7, 0.05)), Color(0.30, 0.63, 0.34))
	bush.add(LP.box(Vector3(0.4, 0.3, 0.4)), LP.xf(Vector3(0.1, 1.05, -0.05)), Color(0.38, 0.70, 0.36))
	var rock := LP.Builder.new(true)
	rock.add(LP.box(Vector3(0.9, 0.5, 0.9)), LP.xf(Vector3(0, 0.25, 0)), Color(0.55, 0.56, 0.62))
	rock.add(LP.box(Vector3(0.5, 0.35, 0.5)), LP.xf(Vector3(0.05, 0.67, 0.0)), Color(0.46, 0.48, 0.54))
	var grass := LP.Builder.new(true)
	for k in 4:
		var a := float(k) * 1.57
		var gh := 0.35 + float(k % 2) * 0.2
		grass.add(LP.box(Vector3(0.07, gh, 0.07)), LP.xf(Vector3(cos(a) * 0.22, gh * 0.5, sin(a) * 0.22)), Color(0.38, 0.72, 0.32).lerp(Color(0.2, 0.55, 0.3), float(k) / 3.0))
	parent.add_child(_scatter(grass.build(), LP.vmat(0.9), n, rng, 130, CLEAR_R, 40.0, 0.7, 1.4, true))
	var bushes := _scatter(bush.build(), LP.vmat(0.9, 0.1), n, rng, 16, CLEAR_R, 38.0, 0.8, 1.7, true)
	parent.add_child(bushes)
	_collide_scatter(parent, bushes, Vector3(1.5, 1.0, 1.2))
	var rocks := _scatter(rock.build(), LP.vmat(0.9), n, rng, 12, CLEAR_R, 38.0, 0.6, 1.6, true)
	parent.add_child(rocks)
	_collide_scatter(parent, rocks, Vector3(1.4, 0.8, 1.1))
	var flower_cols := [Color(1.0, 0.45, 0.62), Color(1.0, 0.85, 0.35), Color(0.62, 0.52, 1.0), Color(0.5, 0.9, 0.95)]
	for fc in flower_cols:
		var fl := LP.Builder.new(true)
		fl.add(LP.box(Vector3(0.05, 0.32, 0.05)), LP.xf(Vector3(0, 0.16, 0)), Color(0.25, 0.58, 0.3))
		fl.add(LP.box(Vector3(0.2, 0.1, 0.2)), LP.xf(Vector3(0, 0.37, 0)), fc)
		fl.add(LP.box(Vector3(0.08, 0.06, 0.08)), LP.xf(Vector3(0, 0.44, 0)), Color(1.0, 0.95, 0.6))
		parent.add_child(_scatter(fl.build(), LP.vmat(0.8), n, rng, 24, CLEAR_R, 36.0, 0.8, 1.5, false))
	# hongos luminosos
	var caps := LP.Builder.new(true)
	var stems := LP.Builder.new(true)
	var mush_col := [Color(0.35, 0.95, 0.9), Color(0.75, 0.5, 1.0), Color(1.0, 0.6, 0.85)]
	for c in 7:
		var cx := rng.randf_range(-30.0, 30.0)
		var cz := rng.randf_range(-30.0, 30.0)
		if Vector2(cx, cz).length() < CLEAR_R or (cz > 0.0 and cz < 36.0 and absf(cx - path_x(cz)) < 4.5):
			continue
		cx = floorf(cx) + 0.5
		cz = floorf(cz) + 0.5
		var base := Vector3(cx, ground_y(cx, cz, n), cz)
		var col: Color = mush_col[c % 3]
		for k in 3:
			var o := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
			var s := rng.randf_range(0.7, 1.5)
			stems.add(LP.box(Vector3(0.1 * s, 0.3 * s, 0.1 * s)), LP.xf(base + o + Vector3(0, 0.15 * s, 0)), Color(0.92, 0.88, 0.8))
			caps.add(LP.box(Vector3(0.36 * s, 0.14 * s, 0.36 * s)), LP.xf(base + o + Vector3(0, 0.36 * s, 0)), col)
	parent.add_child(LP.mesh_instance(stems.build(), LP.vmat(0.9)))
	parent.add_child(LP.mesh_instance(caps.build(), _vcolor_emissive()))
	# (las montañas decorativas moradas se quitaron: ahora el mundo tiene montañas reales por chunks)
	parent.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9, 0.1)))
	parent.add_child(LP.mesh_instance(em.build(), _vcolor_emissive()))
	return out


static func _tree_spot_ok(x: float, z: float) -> bool:
	if Vector2(x, z).length() < CLEAR_R:
		return false
	if maxf(absf(x), absf(z)) > 29.0 or lake_dist(x, z) < 1.5:
		return false
	if z > -2.0 and z < 38.0 and absf(x - path_x(z)) < 5.0:
		return false
	if Vector2(x, z).distance_to(Vector2(POI["campfire"].x, POI["campfire"].z)) < 4.0:
		return false
	return true


static func _glow_leaf_material() -> StandardMaterial3D:
	var m := LP.vmat(0.8, 0.0)
	m.emission_enabled = true
	m.emission = Color(0.2, 0.7, 0.7)
	m.emission_energy_multiplier = 0.35
	return m


static func _multimesh(mesh: Mesh, mat: Material, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.add_to_group("scatter_mm")
	return inst


## Colisión sólida para cada instancia (arbustos, rocas) para que no se puedan atravesar.
static func _collide_scatter(parent: Node3D, mmi: MultiMeshInstance3D, size: Vector3) -> void:
	var mm := mmi.multimesh
	for i in mm.instance_count:
		var t: Transform3D = mm.get_instance_transform(i)
		var sc: float = t.basis.get_scale().x
		var body := LP.box_collider(parent, t.origin + Vector3(0, size.y * sc * 0.5, 0), size * sc)
		body.rotation.y = t.basis.get_euler().y


static func _scatter(mesh: Mesh, mat: Material, n: FastNoiseLite, rng: RandomNumberGenerator, count: int, rmin: float, rmax: float, smin: float, smax: float, avoid_path: bool) -> MultiMeshInstance3D:
	var xforms: Array = []
	var tries := 0
	while xforms.size() < count and tries < count * 8:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(rmin, rmax)
		var x := cos(a) * r
		var z := sin(a) * r
		if z > -1.0 and z < 36.0 and absf(x - path_x(z)) < 1.4 and avoid_path:
			continue
		if absf(x) < 3.6 and absf(z) < 3.4:
			continue
		var sc := rng.randf_range(smin, smax)
		x = floorf(x) + 0.5
		z = floorf(z) + 0.5
		var yaw := float(rng.randi() % 4) * PI * 0.5
		xforms.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(sc, sc, sc)), Vector3(x, ground_y(x, z, n), z)))
	return _multimesh(mesh, mat, xforms)


# ---------------------------------------------------------------- árboles estilizados
## Altura de la cara superior del bloque de terreno en (x, z): coincide con DigTerrain (suelo de cubos).
static func ground_y(x: float, z: float, n: FastNoiseLite) -> float:
	var fx := floorf(x)
	var fz := floorf(z)
	var m := minf(minf(terrain_height(fx, fz, n), terrain_height(fx + 1.0, fz, n)), minf(terrain_height(fx, fz + 1.0, n), terrain_height(fx + 1.0, fz + 1.0, n)))
	return floorf(m)


static func _make_pine() -> LP.Builder:
	var b := LP.Builder.new(true)
	var bark := Color(0.34, 0.21, 0.15)
	b.add(LP.cyl(0.14, 0.34, 4.2, 7), LP.xf(Vector3(0, 2.1, 0)), bark)
	b.add(LP.cone(0.62, 0.7, 7), LP.xf(Vector3(0, 0.3, 0)), bark.darkened(0.1))
	# [base y, radio, alto]
	var tiers := [[2.0, 2.2, 2.3], [3.4, 1.85, 2.2], [4.7, 1.5, 2.1], [5.9, 1.2, 2.0], [7.0, 0.88, 1.8], [8.0, 0.55, 1.6]]
	for i in tiers.size():
		var t: Array = tiers[i]
		var k := float(i) / float(tiers.size() - 1)
		var col := Color(0.09, 0.33, 0.31).lerp(Color(0.34, 0.70, 0.45), k)
		var off := Vector3(sin(float(i) * 2.1) * 0.07, 0, cos(float(i) * 2.1) * 0.07)
		b.add(LP.cone(t[1], t[2], 8), LP.xf(Vector3(0, t[0] + t[2] * 0.5, 0) + off, Vector3(0, float(i) * 23.0, 0)), col)
		# faldón inferior más claro para dar volumen por niveles
		b.add(LP.cone(t[1] * 1.0, t[2] * 0.35, 8), LP.xf(Vector3(0, t[0] + t[2] * 0.12, 0) + off, Vector3(0, float(i) * 23.0 + 11.0, 0), Vector3(1.0, 1.0, 1.0)), col.lightened(0.1))
	b.add(LP.cone(0.2, 1.1, 6), LP.xf(Vector3(0, 9.3, 0)), Color(0.55, 0.85, 0.55))
	return b


static func _make_round(greens: Array, bark: Color) -> LP.Builder:
	var b := LP.Builder.new(true)
	# tronco robusto con raíces y ramas
	b.add(LP.cyl(0.32, 0.6, 3.6, 7), LP.xf(Vector3(0, 1.8, 0)), bark)
	for r in 4:
		var a := float(r) * 1.57 + 0.4
		b.add(LP.cyl(0.07, 0.2, 1.1, 5), LP.xf(Vector3(cos(a) * 0.5, 0.25, sin(a) * 0.5), Vector3(sin(a) * -52.0, 0, cos(a) * 52.0)), bark.darkened(0.08))
	b.add(LP.cyl(0.1, 0.2, 2.0, 5), LP.xf(Vector3(0.7, 4.0, 0.1), Vector3(0, 0, -38)), bark.lightened(0.05))
	b.add(LP.cyl(0.1, 0.2, 1.8, 5), LP.xf(Vector3(-0.65, 3.9, -0.2), Vector3(0, 0, 40)), bark.lightened(0.05))
	# copa por niveles: [x, y, z, radio, tono]
	var blobs := [
		[0.0, 4.4, 0.0, 2.1, 0], [1.6, 4.2, 0.6, 1.6, 0], [-1.5, 4.3, -0.7, 1.6, 0], [0.3, 4.0, -1.6, 1.5, 0], [-0.4, 4.1, 1.6, 1.5, 0],
		[0.8, 5.6, 0.3, 1.9, 1], [-1.0, 5.5, -0.5, 1.7, 1], [0.1, 5.4, 1.2, 1.4, 1],
		[0.0, 6.8, 0.0, 1.6, 2], [-0.8, 6.5, 0.5, 1.1, 2], [0.7, 6.6, -0.5, 1.0, 2],
		[0.2, 7.7, 0.0, 0.95, 3],
	]
	for bl in blobs:
		var c: Color = greens[bl[4]]
		b.add(LP.sphere(bl[3], 8, 5), LP.xf(Vector3(bl[0], bl[1], bl[2]), Vector3(0, bl[0] * 40.0, 0), Vector3(1.0, 0.82, 1.0)), c.lightened(float(int(bl[0] * 7.0 + bl[2] * 5.0) % 3) * 0.03))
	return b

# ---------------------------------------------------------------- detalles de la etapa 4
static var _halo_tex: GradientTexture2D


static func _halo_material() -> StandardMaterial3D:
	if _halo_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0)])
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = g
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(1.0, 0.5)
		_halo_tex.width = 64
		_halo_tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = _halo_tex
	m.albedo_color = Color(1.0, 0.78, 0.45, 0.85)
	m.no_depth_test = false
	m.disable_receive_shadows = true
	return m


## Halo luminoso falso (sin luz real, barato). Se agrupa en "halos" para atenuarlo de día.
static func add_halo(parent: Node3D, pos: Vector3, size: float, color: Color = Color(1.0, 0.78, 0.45), grouped: bool = true) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := _halo_material()
	m.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false   # los halos falsos se veían como cuadrados amarillos: apagados (las luces reales siguen)
	if grouped:
		mi.add_to_group("halos")
	parent.add_child(mi)
	return mi


static func _lantern(b, em, pos: Vector3, chain: float) -> void:
	b.add(LP.cyl(0.008, 0.008, chain, 4), LP.xf(pos + Vector3(0, 0.2 + chain * 0.5, 0)), Color(0.15, 0.12, 0.1))
	b.add(LP.cyl(0.11, 0.08, 0.05, 6), LP.xf(pos + Vector3(0, 0.17, 0)), Color(0.2, 0.17, 0.14))
	b.add(LP.cyl(0.12, 0.09, 0.05, 6), LP.xf(pos + Vector3(0, -0.15, 0)), Color(0.2, 0.17, 0.14))
	em.add(LP.box(Vector3(0.13, 0.25, 0.13)), LP.xf(pos), Color(1.0, 0.84, 0.5))


## Linternas colgantes, macetas con flores, enredaderas, rocas laterales y libros apilados.
static func build_details(parent: Node3D) -> void:
	var b := LP.Builder.new(true)
	var em := LP.Builder.new(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	# linternas del porche y del interior
	var lamps := [Vector3(-1.4, 2.25, 4.6), Vector3(1.4, 2.25, 4.6), Vector3(-3.1, 2.0, -2.2), Vector3(3.1, 2.0, 2.4)]
	for lp in lamps:
		_lantern(b, em, lp, 0.7 if lp.z < 3.5 else 0.35)
		add_halo(parent, lp, 1.5)
	add_halo(parent, Vector3(0, 2.25, 0.4), 2.0)
	for fp in [Vector3(-1.9, 2.1, 9.0), Vector3(2.0, 2.1, 15.0), Vector3(-1.5, 2.1, 4.6)]:
		add_halo(parent, fp, 1.8)
	# macetas con flores bajo las ventanas del frente
	for wx in [-2.2, 2.2]:
		b.add(LP.box(Vector3(1.4, 0.2, 0.3)), LP.xf(Vector3(wx, 0.88, 3.28)), DARKWOOD)
		b.add(LP.box(Vector3(1.3, 0.06, 0.22)), LP.xf(Vector3(wx, 0.99, 3.28)), Color(0.28, 0.5, 0.22))
		for k in 7:
			var fx: float = wx - 0.55 + float(k) * 0.18
			var fc: Color = [Color(1.0, 0.5, 0.7), Color(1.0, 0.88, 0.35), Color(0.98, 0.98, 0.95), Color(0.75, 0.55, 1.0)][rng.randi() % 4]
			b.add(LP.sphere(0.07, 6, 3), LP.xf(Vector3(fx, 1.07 + rng.randf() * 0.06, 3.3)), fc)
		for k in 4:
			b.add(LP.box(Vector3(0.05, 0.3 + rng.randf() * 0.2, 0.03)), LP.xf(Vector3(wx - 0.5 + float(k) * 0.33, 0.72, 3.4), Vector3(0, 0, rng.randf_range(-8, 8))), Color(0.3, 0.62, 0.28))
	# enredaderas colgando del alero y de la fachada
	for vx in [-3.3, -2.7, -1.2, 1.2, 2.8, 3.4]:
		var vl := 0.5 + rng.randf() * 0.9
		b.add(LP.box(Vector3(0.05, vl, 0.04)), LP.xf(Vector3(vx, 2.85 - vl * 0.5, 3.24)), Color(0.28, 0.58, 0.26))
		for k in int(vl / 0.22):
			var side := 1.0 if k % 2 == 0 else -1.0
			b.add(LP.sphere(0.07, 6, 3), LP.xf(Vector3(vx + side * 0.06, 2.8 - float(k) * 0.22, 3.26), Vector3.ZERO, Vector3(1.0, 0.6, 0.4)), Color(0.4, 0.78, 0.34).lerp(Color(0.25, 0.6, 0.3), rng.randf()))
	# rocas con musgo a los lados y detrás de la cabaña (ladera)
	for rp in [Vector3(-6.2, 0, -3.2), Vector3(6.4, 0, -3.8), Vector3(-4.0, 0, -6.4), Vector3(4.6, 0, -6.8)]:
		var sx := 2.0 + rng.randf() * 1.2
		var sy := 2.2 + rng.randf() * 1.6
		var sz := 1.8 + rng.randf() * 1.0
		b.add(LP.box(Vector3(sx, sy, sz)), LP.xf(rp + Vector3(0, sy * 0.5 - 0.1, 0), Vector3(0, rng.randf_range(-25, 25), rng.randf_range(-4, 4))), STONE.lerp(STONE.darkened(0.25), rng.randf()))
		b.add(LP.box(Vector3(sx * 0.7, sy * 0.6, sz * 0.7)), LP.xf(rp + Vector3(sx * 0.3, sy * 0.3, 0.3), Vector3(0, 18, 0)), STONE.darkened(0.12))
		b.add(LP.box(Vector3(sx * 1.05, 0.22, sz * 1.05)), LP.xf(rp + Vector3(0, sy - 0.02, 0)), Color(0.34, 0.62, 0.26))
		for k in 3:
			var hx: float = rp.x + rng.randf_range(-sx * 0.4, sx * 0.4)
			var hl := 0.6 + rng.randf() * 0.9
			b.add(LP.box(Vector3(0.06, hl, 0.05)), LP.xf(Vector3(hx, sy - hl * 0.5, rp.z + sz * 0.5 + 0.02)), Color(0.3, 0.64, 0.28))
		LP.box_collider(parent, rp + Vector3(0, sy * 0.5, 0), Vector3(sx, sy, sz))
	# libros apilados junto a la estantería y sobre la repisa de la chimenea
	var bk := [Color(0.62, 0.15, 0.2), Color(0.2, 0.32, 0.55), Color(0.25, 0.5, 0.32), Color(0.5, 0.3, 0.62), Color(0.78, 0.55, 0.2)]
	for k in 5:
		b.add(LP.box(Vector3(0.34 - float(k) * 0.02, 0.07, 0.24)), LP.xf(Vector3(-0.95, 0.04 + float(k) * 0.075, -2.5), Vector3(0, rng.randf_range(-15, 15), 0)), bk[k])
	var shell := LP.mesh_instance(b.build(), LP.vmat(0.9, 0.1))
	shell.name = "Etapa4Props"
	parent.add_child(shell)
	var glow := LP.mesh_instance(em.build(), LP.emissive(Color(1.0, 0.82, 0.5), 1.3))
	glow.material_override = _vcolor_emissive()
	glow.name = "Etapa4Glow"
	parent.add_child(glow)
