extends RefCounted
## Atlas de texturas de bloques GENERADO POR CÓDIGO (sin archivos, gratis, ligero para Android).
## 12 mosaicos de 32x32 px en una sola imagen -> un solo material -> pocas llamadas de dibujo.

const TILE := 32
const COLS := 4
const ROWS := 5
const DIRT := 0
const STONE := 1
const LOG_SIDE := 2
const LOG_TOP := 3
const LEAVES := 4
const PLANK := 5
const ROOF := 6
const COAL := 7
const COPPER := 8
const DIAMOND := 9
const GLASS := 10
const TORCH := 11
const CHEST_SIDE := 12
const CHEST_TOP := 13
const FLOWER_PINK := 14
const FLOWER_YELLOW := 15
const FLOWER_BLUE := 16
const FLOWER_RED := 17
const COBBLE := 18
const BRIDGE_TOP := 19

static var _tex: ImageTexture
static var _mat_op: StandardMaterial3D
static var _mat_cut: StandardMaterial3D
static var _mat_torch: StandardMaterial3D


# ---------------------------------------------------------------- materiales
static func texture() -> ImageTexture:
	if _tex == null:
		var img := Image.create(TILE * COLS, TILE * ROWS, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for t in COLS * ROWS:
			var tile := _gen(t)
			img.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i((t % COLS) * TILE, floori(float(t) / float(COLS)) * TILE))
		img.generate_mipmaps()
		_tex = ImageTexture.create_from_image(img)
	return _tex


static func _base_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	m.metallic = 0.0
	return m


static func mat_opaque() -> StandardMaterial3D:
	if _mat_op == null:
		_mat_op = _base_mat()
	return _mat_op


static func mat_cut() -> StandardMaterial3D:
	if _mat_cut == null:
		_mat_cut = _base_mat()
		_mat_cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mat_cut.alpha_scissor_threshold = 0.5
		_mat_cut.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_cut


static func mat_torch() -> StandardMaterial3D:
	if _mat_torch == null:
		_mat_torch = _base_mat()
		_mat_torch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat_torch


## Punto (u, v) dentro de un mosaico, con un margen de medio píxel para que no se "sangre".
static func uv(tile: int, u: float, v: float) -> Vector2:
	var cx := tile % COLS
	var cy := floori(float(tile) / float(COLS))
	var w := float(TILE * COLS)
	var h := float(TILE * ROWS)
	var e := 0.5
	return Vector2((float(cx * TILE) + e + u * (TILE - 2.0 * e)) / w, (float(cy * TILE) + e + v * (TILE - 2.0 * e)) / h)


# ---------------------------------------------------------------- emisión de triángulos
## Emite un triángulo con el sentido de giro correcto (hacia la normal n).
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ca: Color, cb: Color, cc: Color, col: Array = []) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tp := b
		b = c
		c = tp
		var tu := ub
		ub = uc
		uc = tu
		var tc := cb
		cb = cc
		cc = tc
	st.set_normal(n)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	col.append(a)
	col.append(b)
	col.append(c)


## Cuadrilátero p0..p3 (en orden alrededor). flip cambia la diagonal (para la oclusión).
static func quad(st: SurfaceTool, p: Array, n: Vector3, uvs: Array, cols: Array, flip: bool, col: Array = []) -> void:
	if not flip:
		tri(st, p[0], p[1], p[2], n, uvs[0], uvs[1], uvs[2], cols[0], cols[1], cols[2], col)
		tri(st, p[0], p[2], p[3], n, uvs[0], uvs[2], uvs[3], cols[0], cols[2], cols[3], col)
	else:
		tri(st, p[1], p[2], p[3], n, uvs[1], uvs[2], uvs[3], cols[1], cols[2], cols[3], col)
		tri(st, p[1], p[3], p[0], n, uvs[1], uvs[3], uvs[0], cols[1], cols[3], cols[0], col)


# ---------------------------------------------------------------- generación de mosaicos
static func _m(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0), 1.0)


static func _noise(seed_: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed_
	n.frequency = freq
	return n


static func _stone_px(x: int, y: int, n1: FastNoiseLite, n2: FastNoiseLite, rng: RandomNumberGenerator) -> Color:
	var v := n1.get_noise_2d(x, y) * 0.5 + 0.5
	var c := _m(Color(0.52, 0.53, 0.58), 0.82 + 0.3 * v)
	if absf(n2.get_noise_2d(x * 1.7 + 13.0, y * 1.7 + 13.0)) < 0.05:
		c = _m(c, 0.62)
	var r := rng.randf()
	if r < 0.06:
		c = _m(c, 0.8)
	elif r < 0.1:
		c = _m(c, 1.14)
	return c


static func _gen(t: int) -> Image:
	var im := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + t
	var n1 := _noise(10 + t, 0.16)
	var n2 := _noise(90 + t, 0.35)
	# manchas de mena
	var blobs: Array = []
	if t == COAL or t == COPPER or t == DIAMOND:
		for i in 7:
			blobs.append(Vector3(rng.randf_range(4, TILE - 4), rng.randf_range(4, TILE - 4), rng.randf_range(1.8, 3.6)))
	for y in TILE:
		for x in TILE:
			var c := Color.MAGENTA
			match t:
				DIRT:
					var v := n1.get_noise_2d(x, y) * 0.5 + 0.5
					var w := n2.get_noise_2d(x + 40.0, y + 40.0) * 0.5 + 0.5
					c = Color(0.47, 0.31, 0.20).lerp(Color(0.36, 0.23, 0.14), v)
					c = _m(c, 0.9 + 0.2 * w)
					var r := rng.randf()
					if r < 0.05:
						c = _m(c, 0.7)
					elif r < 0.08:
						c = _m(c, 1.22)
				STONE:
					c = _stone_px(x, y, n1, n2, rng)
				LOG_SIDE:
					var s := n2.get_noise_2d(x * 2.2, y * 0.25) * 0.5 + 0.5
					c = Color(0.30, 0.19, 0.11).lerp(Color(0.50, 0.33, 0.19), s)
					if n1.get_noise_2d(x * 2.5 + 3.0, y * 2.5 + 9.0) > 0.5:
						c = _m(c, 0.68)
					if x % 8 == 0:
						c = _m(c, 0.82)
					c = _m(c, 0.94 + rng.randf() * 0.1)
				LOG_TOP:
					var dx := float(x) - 15.5
					var dy := float(y) - 15.5
					var d := sqrt(dx * dx + dy * dy)
					if maxf(absf(dx), absf(dy)) > 13.0:
						c = _m(Color(0.34, 0.22, 0.12), 0.85 + n2.get_noise_2d(x * 2.0, y * 2.0) * 0.2)
					else:
						var l := 0.5 + 0.5 * sin(d * 1.15 + n1.get_noise_2d(x, y) * 3.0)
						c = Color(0.80, 0.60, 0.36).lerp(Color(0.58, 0.40, 0.22), l)
						c = _m(c, 0.96 + rng.randf() * 0.08)
				LEAVES:
					var lum := 0.60 + 0.40 * (n2.get_noise_2d(x, y) * 0.5 + 0.5)
					lum += rng.randf_range(-0.07, 0.07)
					var a := 1.0
					if n1.get_noise_2d(x * 2.4 + 20.0, y * 2.4 + 20.0) > 0.3:
						a = 0.0
					elif lum < 0.7:
						lum *= 0.82
					lum = clampf(lum, 0.0, 1.0)
					c = Color(lum, lum, lum, a)
				PLANK:
					var row := floori(float(y) / 8.0)
					var rr := RandomNumberGenerator.new()
					rr.seed = 77 + row
					var base := Color(0.70, 0.50, 0.30)
					base = _m(base, 0.88 + rr.randf() * 0.22)
					var g := n2.get_noise_2d(x * 0.15 + row * 17.0, y * 1.6) * 0.5 + 0.5
					c = _m(base, 0.86 + 0.24 * g)
					if y % 8 == 0:
						c = _m(Color(0.35, 0.23, 0.13), 1.0)
					elif y % 8 == 7:
						c = _m(c, 0.88)
					var seam := (12 + row * 9) % TILE
					if x == seam and y % 8 != 0:
						c = _m(Color(0.35, 0.23, 0.13), 1.0)
					if (x == 3 or x == 28) and y % 8 == 4:
						c = _m(Color(0.25, 0.17, 0.10), 1.0)
				ROOF:
					var row := floori(float(y) / 8.0)
					var off := (row % 2) * 8
					var sx := floori(float(x + off) / 16.0)
					var rr := RandomNumberGenerator.new()
					rr.seed = 301 + row * 13 + sx * 7
					var pal := [Color(0.33, 0.28, 0.60), Color(0.38, 0.34, 0.66), Color(0.29, 0.26, 0.54), Color(0.34, 0.40, 0.66)]
					c = pal[rr.randi_range(0, 3)]
					var ty := float(y % 8) / 8.0
					c = _m(c, 1.12 - 0.3 * ty)
					if (x + off) % 16 == 0:
						c = _m(c, 0.6)
					if y % 8 == 7:
						c = _m(c, 0.62)
					c = _m(c, 0.95 + rng.randf() * 0.1)
				COAL, COPPER, DIAMOND:
					c = _stone_px(x, y, n1, n2, rng)
					for b in blobs:
						var dd := Vector2(x - b.x, y - b.y).length() + n2.get_noise_2d(x * 3.0, y * 3.0) * 1.2
						if dd < b.z:
							var hi := rng.randf() < 0.25
							if t == COAL:
								c = Color(0.20, 0.20, 0.23) if not hi else Color(0.34, 0.34, 0.40)
							elif t == COPPER:
								c = Color(0.80, 0.46, 0.25) if not hi else Color(0.35, 0.72, 0.58)
							else:
								c = Color(0.35, 0.90, 0.92) if not hi else Color(0.85, 1.0, 1.0)
				GLASS:
					c = Color(0.85, 0.95, 1.0, 0.0)
					var edge := x < 2 or y < 2 or x > TILE - 3 or y > TILE - 3
					var cross := (x >= 15 and x <= 16) or (y >= 15 and y <= 16)
					if edge or cross:
						c = _m(Color(0.42, 0.28, 0.16), 0.9 + rng.randf() * 0.2)
					elif (x + y == 9 or x + y == 10 or x + y == 22) and x > 3 and y > 3:
						c = Color(0.92, 0.98, 1.0, 1.0)
				FLOWER_PINK, FLOWER_YELLOW, FLOWER_BLUE, FLOWER_RED:
					c = Color(0, 0, 0, 0)
					var sh := 0.85 + rng.randf() * 0.25
					if x >= 15 and x <= 16 and y >= 13:
						c = _m(Color(0.25, 0.56, 0.20), sh)
					if Vector2(x, y).distance_to(Vector2(12, 22)) < 3.3 or Vector2(x, y).distance_to(Vector2(19, 19)) < 3.3:
						c = _m(Color(0.30, 0.65, 0.24), sh)
					var dv := Vector2(x, y) - Vector2(15.5, 9.5)
					var rr2 := dv.length()
					if rr2 < 4.6 + 2.0 * cos(5.0 * dv.angle()) and rr2 > 2.0:
						var pcol := Color(1.0, 0.45, 0.70)
						if t == FLOWER_YELLOW:
							pcol = Color(1.0, 0.86, 0.20)
						elif t == FLOWER_BLUE:
							pcol = Color(0.35, 0.55, 1.0)
						elif t == FLOWER_RED:
							pcol = Color(0.92, 0.18, 0.18)
						c = _m(pcol, sh)
					elif rr2 <= 2.0:
						c = Color(0.98, 0.80, 0.20) if t != FLOWER_YELLOW else Color(0.85, 0.45, 0.10)
				COBBLE:
					c = _stone_px(x, y, n1, n2, rng)
					c = Color(c.r * 1.06, c.g * 1.0, c.b * 0.9)
					var crow := floori(float(y) / 8.0)
					var cxx := (x + (crow % 2) * 4) % 8
					if y % 8 == 0 or cxx == 0:
						c = _m(c, 0.55)
					elif y % 8 == 1 or cxx == 1:
						c = _m(c, 1.14)
				BRIDGE_TOP:
					var bcol := floori(float(x) / 8.0)
					var br := RandomNumberGenerator.new()
					br.seed = 500 + bcol
					c = _m(Color(0.66, 0.47, 0.28), 0.86 + br.randf() * 0.26)
					c = _m(c, 0.9 + n2.get_noise_2d(x * 0.6, y * 0.2) * 0.2)
					if x % 8 == 0:
						c = _m(Color(0.35, 0.23, 0.13), 1.0)
					if x < 3 or x > 28:
						c = _m(Color(0.32, 0.21, 0.12), 0.9 + rng.randf() * 0.2)
					if (x == 5 or x == 26) and y % 10 == 4:
						c = _m(Color(0.2, 0.14, 0.08), 1.0)
				CHEST_SIDE, CHEST_TOP:
					var g2 := n2.get_noise_2d(x * 0.2, y * 1.8) * 0.5 + 0.5
					c = Color(0.93, 0.46, 0.66).lerp(Color(0.80, 0.34, 0.54), g2 * 0.6)
					c = _m(c, 0.94 + rng.randf() * 0.1)
					var fr := x < 2 or y < 2 or x > TILE - 3 or y > TILE - 3
					if fr:
						c = _m(Color(0.52, 0.17, 0.33), 0.9 + rng.randf() * 0.2)
					elif t == CHEST_SIDE:
						if y == 10 or y == 11:
							c = _m(Color(0.52, 0.17, 0.33), 1.0)
						elif x >= 14 and x <= 17 and y >= 9 and y <= 15:
							c = Color(1.0, 0.85, 0.30) if x != 14 and y != 9 else Color(0.80, 0.60, 0.15)
							if x >= 15 and x <= 16 and y >= 11 and y <= 12:
								c = Color(0.35, 0.22, 0.05)
					else:
						if x % 8 == 0:
							c = _m(c, 0.82)
				TORCH:
					if y < 11:
						var k := float(y) / 10.0
						c = Color(1.0, 0.95, 0.55).lerp(Color(1.0, 0.45, 0.10), k)
						c = _m(c, 0.9 + rng.randf() * 0.15)
					else:
						c = _m(Color(0.45, 0.29, 0.15), 0.85 + n2.get_noise_2d(x * 3.0, y * 0.5) * 0.25)
			im.set_pixel(x, y, c)
	return im
