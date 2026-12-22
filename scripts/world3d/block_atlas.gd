extends RefCounted
## Atlas de texturas de bloques GENERADO POR CÓDIGO (sin archivos, gratis, ligero para Android).
## 12 mosaicos de 32x32 px en una sola imagen -> un solo material -> pocas llamadas de dibujo.

const TILE := 32
const COLS := 4
const ROWS := 16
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
const TABLE_TOP := 20
const TABLE_SIDE := 21
const DOOR := 22
const BIRCH_SIDE := 23
const BAMBOO := 24
const CLAY := 25
const SAND := 26
const GRAVEL := 27
const IRON := 28
const GOLD := 29
const QUARTZ := 30
const EMERALD := 31
const MAGIC_CRYSTAL := 32
const ICE := 33
const GRASS_TUFT := 34
const FERN := 35
const MOSS := 36
const MUSH := 37
const CACTUS := 38
const TROPICAL := 39
const MAGIC_FLOWER := 40
const LUMI := 41
const BERRY := 42
const FARM_DRY := 43
const FARM_WET := 44
const CROP_0 := 45
const CROP_1 := 46
const CROP_2 := 47
const CROP_3 := 48
const CROP_FLOWER := 49
const CROP_FRUIT := 50
const FRIDGE_FRONT := 51
const FREEZER_FRONT := 52
const FREEZER_TOP := 53
const OVEN_FRONT := 54
const STOVE_TOP := 55
const PREP_TOP := 56
const METAL := 57
const VINE := 58
const BLANKET := 59
const SHELF_FRONT := 60
const CRATE := 61
const CORAL_PINK := 62
const CORAL_ORANGE := 63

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
		_mat_torch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR   # sin esto, los píxeles vacíos se veían como un recuadro negro
		_mat_torch.alpha_scissor_threshold = 0.5
		_mat_torch.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	var c := _m(Color(0.58, 0.57, 0.60), 0.84 + 0.3 * v)
	c = c.lerp(Color(0.52, 0.62, 0.42), clampf(n2.get_noise_2d(x * 0.5 + 50.0, y * 0.5) - 0.35, 0.0, 0.4))
	if absf(n2.get_noise_2d(x * 1.7 + 13.0, y * 1.7 + 13.0)) < 0.05:
		c = _m(c, 0.62)
	var r := rng.randf()
	if r < 0.06:
		c = _m(c, 0.8)
	elif r < 0.1:
		c = _m(c, 1.14)
	return c


static func _ore_col(t: int, hi: bool) -> Color:
	match t:
		COAL:
			return Color(0.34, 0.34, 0.40) if hi else Color(0.20, 0.20, 0.23)
		COPPER:
			return Color(0.35, 0.72, 0.58) if hi else Color(0.80, 0.46, 0.25)
		IRON:
			return Color(0.92, 0.80, 0.70) if hi else Color(0.78, 0.58, 0.46)
		GOLD:
			return Color(1.0, 0.95, 0.55) if hi else Color(0.98, 0.80, 0.18)
		QUARTZ:
			return Color(1.0, 1.0, 1.0) if hi else Color(0.94, 0.90, 0.96)
		EMERALD:
			return Color(0.60, 1.0, 0.70) if hi else Color(0.15, 0.78, 0.38)
		MAGIC_CRYSTAL:
			return Color(0.45, 0.95, 1.0) if hi else Color(0.62, 0.38, 0.98)
	return Color(0.85, 1.0, 1.0) if hi else Color(0.35, 0.90, 0.92)


## Hojas finas para los cultivos: lista de [x, alto, inclinación].
static func _blade_px(x: int, y: int, blades: Array) -> Color:
	var out := Color(0, 0, 0, 0)
	for b in blades:
		var btop := float(TILE - 1 - int(b[1]))
		if float(y) < btop:
			continue
		var fr := (float(y) - btop) / float(b[1])
		var bcx := float(b[0]) + float(b[2]) * float(TILE - 1 - y)
		if absf(float(x) - bcx) <= 0.5 + 1.5 * fr:
			out = Color(0.50, 0.82, 0.28).lerp(Color(0.20, 0.50, 0.16), fr)
	return out


static func _gen(t: int) -> Image:
	var im := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + t
	var n1 := _noise(10 + t, 0.16)
	var n2 := _noise(90 + t, 0.35)
	# manchas de mena
	var blobs: Array = []
	if t == COAL or t == COPPER or t == DIAMOND or (t >= IRON and t <= MAGIC_CRYSTAL):
		for i in 7:
			blobs.append(Vector3(rng.randf_range(4, TILE - 4), rng.randf_range(4, TILE - 4), rng.randf_range(1.8, 3.6)))
	for y in TILE:
		for x in TILE:
			var c := Color.MAGENTA
			match t:
				DIRT:
					var v := n1.get_noise_2d(x, y) * 0.5 + 0.5
					var w := n2.get_noise_2d(x + 40.0, y + 40.0) * 0.5 + 0.5
					c = Color(0.55, 0.36, 0.22).lerp(Color(0.40, 0.26, 0.15), v)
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
				COAL, COPPER, DIAMOND, IRON, GOLD, QUARTZ, EMERALD, MAGIC_CRYSTAL:
					c = _stone_px(x, y, n1, n2, rng)
					for b in blobs:
						var dd := Vector2(x - b.x, y - b.y).length() + n2.get_noise_2d(x * 3.0, y * 3.0) * 1.2
						if dd < b.z:
							c = _ore_col(t, rng.randf() < 0.25)
				GLASS:
					c = Color(0.85, 0.95, 1.0, 0.0)
					var edge := x < 2 or y < 2 or x > TILE - 3 or y > TILE - 3
					var cross := (x >= 15 and x <= 16) or (y >= 15 and y <= 16)
					if edge or cross:
						c = _m(Color(0.42, 0.28, 0.16), 0.9 + rng.randf() * 0.2)
					elif (x + y == 9 or x + y == 10 or x + y == 22) and x > 3 and y > 3:
						c = Color(0.92, 0.98, 1.0, 1.0)
				FLOWER_PINK, FLOWER_YELLOW, FLOWER_BLUE, FLOWER_RED, MAGIC_FLOWER:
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
						elif t == MAGIC_FLOWER:
							pcol = Color(0.55, 0.45, 1.0)
						c = _m(pcol, sh)
					elif rr2 <= 2.0:
						c = Color(0.98, 0.80, 0.20) if t != FLOWER_YELLOW else Color(0.85, 0.45, 0.10)
						if t == MAGIC_FLOWER:
							c = Color(0.65, 1.0, 1.0)
				TABLE_TOP:
					var tr := RandomNumberGenerator.new()
					tr.seed = 700 + x / 8
					c = _m(Color(0.70, 0.50, 0.30), 0.88 + tr.randf() * 0.22)
					if x < 3 or y < 3 or x > 28 or y > 28:
						c = _m(Color(0.40, 0.26, 0.14), 0.9 + rng.randf() * 0.2)
					elif x >= 6 and x <= 25 and y >= 6 and y <= 25 and (x % 7 == 6 or y % 7 == 6):
						c = _m(Color(0.30, 0.20, 0.11), 1.0)
				TABLE_SIDE:
					c = _m(Color(0.58, 0.40, 0.24), 0.86 + n2.get_noise_2d(x * 0.3, y * 1.4) * 0.25)
					if y < 7:
						c = _m(Color(0.40, 0.27, 0.15), 0.95 + rng.randf() * 0.1)
					if y == 7:
						c = _m(Color(0.25, 0.16, 0.09), 1.0)
					if x < 2 or x > 29:
						c = _m(Color(0.36, 0.24, 0.13), 1.0)
				DOOR:
					var dr := RandomNumberGenerator.new()
					dr.seed = 800 + x / 8
					c = _m(Color(0.62, 0.43, 0.25), 0.84 + dr.randf() * 0.24)
					if x % 8 == 0:
						c = _m(Color(0.30, 0.20, 0.11), 1.0)
					if x < 3 or x > 28 or y < 2 or y > 29:
						c = _m(Color(0.34, 0.22, 0.12), 0.9 + rng.randf() * 0.2)
					if x >= 23 and x <= 26 and y >= 13 and y <= 18:
						c = Color(0.95, 0.78, 0.25)
				BIRCH_SIDE:
					var sh2 := 0.92 + rng.randf() * 0.08
					c = _m(Color(0.90, 0.89, 0.84), sh2)
					if n2.get_noise_2d(x * 0.6, y * 2.6) > 0.42:
						c = _m(Color(0.16, 0.15, 0.14), 0.9 + rng.randf() * 0.3)
					elif x % 9 == 0:
						c = _m(c, 0.9)
				BAMBOO:
					var stripe := 0.86 + 0.22 * (n2.get_noise_2d(x * 1.6, y * 0.12) * 0.5 + 0.5)
					c = _m(Color(0.52, 0.76, 0.30), stripe)
					if y >= 14 and y <= 17:
						c = _m(Color(0.34, 0.52, 0.20), 0.9 + rng.randf() * 0.15)
						if y == 14:
							c = _m(Color(0.66, 0.84, 0.40), 1.0)
					if x < 2 or x > 29:
						c = _m(c, 0.8)
				CLAY:
					var cv := n1.get_noise_2d(x, y) * 0.5 + 0.5
					c = Color(0.66, 0.58, 0.52).lerp(Color(0.52, 0.46, 0.44), cv)
					c = _m(c, 0.95 + rng.randf() * 0.08)
					if absf(n2.get_noise_2d(x * 0.4, y * 2.0)) < 0.05:
						c = _m(c, 0.82)
				SAND:
					var sv := n1.get_noise_2d(x, y) * 0.5 + 0.5
					c = Color(0.90, 0.81, 0.56).lerp(Color(0.80, 0.70, 0.46), sv)
					c = _m(c, 0.93 + rng.randf() * 0.12)
				GRAVEL:
					var gr := RandomNumberGenerator.new()
					gr.seed = (x / 5) * 31 + (y / 5) * 7 + 900
					var gl := 0.42 + gr.randf() * 0.34
					c = Color(gl, gl * 0.97, gl * 0.92)
					if x % 5 == 0 or y % 5 == 0:
						c = _m(c, 0.6)
					c = _m(c, 0.94 + rng.randf() * 0.1)
				ICE:
					var iv := n1.get_noise_2d(x, y) * 0.5 + 0.5
					c = Color(0.62, 0.84, 0.97).lerp(Color(0.86, 0.96, 1.0), iv)
					if absf(n2.get_noise_2d(x * 1.3, y * 1.3)) < 0.045:
						c = Color(0.97, 1.0, 1.0)
				VINE:
					c = Color(0, 0, 0, 0)
					for sx in [6, 16, 25]:
						var cxs := float(sx) + sin(float(y) * 0.32 + float(sx)) * 1.3
						if absf(float(x) - cxs) < 0.9 and y < 29 - (sx % 5) * 3:
							c = _m(Color(0.62, 0.86, 0.40), 0.75 + rng.randf() * 0.25)
						for ly in [7, 15, 23]:
							var lyy := float(ly) + float(sx % 4) * 2.0
							var dl := Vector2(float(x) - cxs - (3.0 if (ly / 8) % 2 == 0 else -3.0), float(y) - lyy)
							if dl.x * dl.x / 7.0 + dl.y * dl.y / 3.0 < 1.0 and lyy < 29 - (sx % 5) * 3:
								c = _m(Color(0.80, 1.0, 0.60), 0.78 + rng.randf() * 0.3)
				MOSS:
					var mv := n1.get_noise_2d(x * 1.5, y * 1.5) * 0.5 + 0.5
					c = Color(0.20, 0.44, 0.17).lerp(Color(0.36, 0.64, 0.25), mv)
					c = _m(c, 0.92 + rng.randf() * 0.14)
				CACTUS:
					c = _m(Color(0.22, 0.52, 0.26), 0.9 + rng.randf() * 0.14)
					if x % 8 == 0 or x % 8 == 7:
						c = _m(c, 0.72)
					if x % 8 == 4 and y % 6 == 2:
						c = Color(0.92, 0.90, 0.70)
				MUSH:
					c = _m(Color(0.84, 0.17, 0.17), 0.92 + rng.randf() * 0.12)
					for sp in [Vector2(8, 8), Vector2(22, 10), Vector2(14, 22), Vector2(26, 24), Vector2(5, 25)]:
						if Vector2(x, y).distance_to(sp) < 3.2:
							c = Color(1.0, 0.95, 0.88)
				GRASS_TUFT:
					c = Color(0, 0, 0, 0)
					for b in [[5, 22, -0.15], [9, 28, 0.1], [13, 18, -0.05], [16, 30, 0.12], [20, 24, -0.12], [24, 20, 0.15], [27, 26, -0.05], [11, 14, 0.2], [19, 12, -0.2]]:
						var btop := float(TILE - 1 - int(b[1]))
						if float(y) < btop:
							continue
						var fr := (float(y) - btop) / float(b[1])
						var bcx := float(b[0]) + float(b[2]) * float(TILE - 1 - y)
						if absf(float(x) - bcx) <= 0.4 + 1.3 * fr:
							c = Color(0.55, 0.86, 0.30).lerp(Color(0.24, 0.52, 0.18), fr)
				FERN:
					c = Color(0, 0, 0, 0)
					for fa in [-1.25, -0.8, -0.4, 0.0, 0.4, 0.8, 1.25]:
						for si in 21:
							var ft := float(si) / 20.0
							var fl := 27.0 * (1.0 - 0.15 * absf(fa))
							var fpx := 15.5 + sin(fa) * fl * ft + sin(fa) * fl * 0.3 * ft * ft
							var fpy := 31.0 - cos(fa) * fl * ft + absf(sin(fa)) * fl * 0.25 * ft * ft
							var frad := 2.4 * (1.0 - ft * 0.65) + 0.5
							if Vector2(x, y).distance_to(Vector2(fpx, fpy)) < frad:
								c = Color(0.20 + 0.22 * ft, 0.52 + 0.18 * ft, 0.20 + 0.04 * ft)
				TROPICAL:
					c = Color(0, 0, 0, 0)
					if x >= 15 and x <= 16 and y >= 22:
						c = Color(0.20, 0.45, 0.18)
					for lf in [[9.0, 18.0, -0.7, 12.0, 4.6], [23.0, 17.0, 0.7, 12.0, 4.6], [16.0, 12.0, 0.0, 13.0, 4.6], [10.0, 26.0, -1.2, 9.0, 3.6], [22.0, 26.0, 1.2, 9.0, 3.6]]:
						var ldx := float(x) - float(lf[0])
						var ldy := float(y) - float(lf[1])
						var lalong := ldx * sin(float(lf[2])) - ldy * cos(float(lf[2]))
						var lperp := ldx * cos(float(lf[2])) + ldy * sin(float(lf[2]))
						var lq := (lalong / float(lf[3])) * (lalong / float(lf[3])) + (lperp / float(lf[4])) * (lperp / float(lf[4]))
						if lq <= 1.0:
							c = Color(0.16, 0.52, 0.22).lerp(Color(0.34, 0.72, 0.28), clampf(lalong / float(lf[3]) * 0.5 + 0.5, 0.0, 1.0))
							if absf(lperp) < 0.7:
								c = Color(0.62, 0.80, 0.38)
				LUMI:
					c = Color(0, 0, 0, 0)
					if x >= 15 and x <= 16 and y >= 14:
						c = Color(0.15, 0.40, 0.30)
					for bb in [[16.0, 9.0, 5.5], [9.0, 17.0, 4.2], [23.0, 14.0, 4.2]]:
						var bd := Vector2(x, y).distance_to(Vector2(float(bb[0]), float(bb[1])))
						if bd < float(bb[2]):
							c = Color(0.85, 1.0, 0.92).lerp(Color(0.18, 0.88, 0.78), bd / float(bb[2]))
				BERRY:
					var bl := 0.62 + 0.38 * (n2.get_noise_2d(x, y) * 0.5 + 0.5)
					c = Color(0.20 * bl + 0.04, 0.50 * bl + 0.04, 0.18 * bl)
					if n1.get_noise_2d(x * 2.4 + 20.0, y * 2.4 + 20.0) > 0.38:
						c = Color(0, 0, 0, 0)
					for bp in [Vector2(7, 9), Vector2(21, 7), Vector2(14, 18), Vector2(26, 20), Vector2(6, 25), Vector2(18, 27)]:
						var bpd := Vector2(x, y).distance_to(bp)
						if bpd < 2.7:
							c = Color(0.88, 0.10, 0.18) if bpd > 1.0 else Color(1.0, 0.55, 0.55)
				FARM_DRY, FARM_WET:
					var wetf := 0.62 if t == FARM_WET else 1.0
					c = _m(Color(0.42, 0.27, 0.17), wetf * (0.92 + rng.randf() * 0.14))
					if y % 8 == 0 or y % 8 == 1:
						c = _m(c, 0.7)
					elif y % 8 == 4:
						c = _m(c, 1.12)
					if x < 1 or x > 30:
						c = _m(c, 0.8)
				CROP_0:
					c = _blade_px(x, y, [[10, 7, 0.1], [15, 9, 0.0], [21, 7, -0.1]])
				CROP_1:
					c = _blade_px(x, y, [[8, 13, 0.1], [12, 16, 0.0], [16, 18, -0.05], [20, 15, 0.05], [24, 12, -0.1]])
				CROP_2:
					c = _blade_px(x, y, [[6, 18, 0.1], [10, 22, 0.0], [14, 24, 0.05], [18, 25, -0.05], [22, 22, 0.0], [26, 18, -0.1], [12, 14, 0.2], [20, 14, -0.2]])
				CROP_3:
					c = _blade_px(x, y, [[5, 24, 0.1], [9, 28, 0.0], [13, 30, 0.05], [17, 31, 0.0], [21, 29, -0.05], [25, 26, -0.1], [28, 22, -0.1], [11, 18, 0.2], [19, 18, -0.2]])
				CROP_FLOWER:
					c = Color(0, 0, 0, 0)
					for fp in [Vector2(8, 8), Vector2(16, 5), Vector2(24, 9), Vector2(12, 14), Vector2(21, 15), Vector2(6, 19), Vector2(27, 20), Vector2(16, 22)]:
						if Vector2(x, y).distance_to(fp) < 1.9:
							c = Color(1.0, 1.0, 0.95)
				CROP_FRUIT:
					c = Color(0, 0, 0, 0)
					for fb in [Vector2(9, 18), Vector2(20, 16), Vector2(14, 24), Vector2(25, 25), Vector2(7, 27), Vector2(16, 10)]:
						var fd := Vector2(x, y).distance_to(fb)
						if fd < 3.8:
							var fs := 0.8 + 0.2 * clampf((fb.x - float(x) + fb.y - float(y)) / 6.0 + 0.5, 0.0, 1.0)
							c = Color(fs, fs, fs)
				BLANKET:
					var bw := 0.9 + rng.randf() * 0.1
					c = Color(0.85 * bw, 0.25 * bw, 0.32 * bw)
					if (x + y) % 8 < 2:
						c = Color(0.95 * bw, 0.55 * bw, 0.6 * bw)
					if x < 1 or x > 30 or y < 1 or y > 30:
						c = _m(c, 0.8)
				CORAL_PINK, CORAL_ORANGE:
					var cb := Color(1.0, 0.45, 0.62) if t == CORAL_PINK else Color(1.0, 0.6, 0.25)
					var cv := n2.get_noise_2d(x * 1.2, y * 1.2) * 0.5 + 0.5
					c = _m(cb, 0.78 + cv * 0.3)
					if (x % 6 == 3 and y % 6 == 3):
						c = _m(cb, 1.2)
				CRATE:
					c = _m(Color(0.72, 0.52, 0.3), 0.9 + rng.randf() * 0.15)
					if x < 3 or x > 28 or y < 3 or y > 28 or absi(x - y) < 2 or absi(x + y - 31) < 2:
						c = _m(Color(0.5, 0.34, 0.18), 0.95 + rng.randf() * 0.08)
				SHELF_FRONT:
					c = Color(0.52, 0.36, 0.2)
					c = _m(c, 0.92 + rng.randf() * 0.1)
					var sy := y % 11
					if sy >= 2 and sy <= 9 and y < 33 and x >= 2 and x <= 29:
						var bk := (x / 3 + y / 11) % 5
						var bcols := [Color(0.8, 0.2, 0.2), Color(0.2, 0.45, 0.8), Color(0.25, 0.65, 0.35), Color(0.9, 0.75, 0.25), Color(0.6, 0.3, 0.7)]
						c = _m(bcols[bk], 0.85 + float((x * 7 + y) % 3) * 0.06)
						if x % 3 == 2:
							c = _m(c, 0.7)
					if sy == 0 or sy == 1 or sy == 10:
						c = Color(0.4, 0.27, 0.14)
				METAL:
					var mv := 0.84 + 0.10 * (n2.get_noise_2d(x * 0.2, y * 3.0) * 0.5 + 0.5) + rng.randf() * 0.02
					c = Color(mv, mv, mv * 1.03)
				FRIDGE_FRONT:
					var fv := 0.90 + 0.05 * (n2.get_noise_2d(x * 0.2, y * 2.5) * 0.5 + 0.5)
					c = Color(fv, fv * 1.01, fv * 1.03)
					if y == 12 or y == 13:
						c = Color(0.42, 0.44, 0.48)
					if (x == 25 or x == 26) and ((y >= 3 and y <= 9) or (y >= 16 and y <= 28)):
						c = Color(0.33, 0.35, 0.40)
					if x < 1 or x > 30 or y < 1 or y > 30:
						c = _m(c, 0.8)
				FREEZER_FRONT:
					c = Color(0.84, 0.92, 0.97)
					c = _m(c, 0.96 + rng.randf() * 0.05)
					if x >= 13 and x <= 18 and y >= 5 and y <= 9:
						c = Color(0.33, 0.35, 0.40)
					if y == 2:
						c = Color(0.5, 0.55, 0.6)
				FREEZER_TOP:
					c = Color(0.88, 0.94, 0.98)
					c = _m(c, 0.97 + rng.randf() * 0.04)
					if y >= 26 and y <= 28 and x >= 6 and x <= 25:
						c = Color(0.33, 0.35, 0.40)
					if x < 1 or x > 30 or y < 1 or y > 30:
						c = _m(c, 0.8)
				OVEN_FRONT:
					c = _m(Color(0.30, 0.31, 0.34), 0.95 + rng.randf() * 0.06)
					for kx in [6, 12, 20, 26]:
						if Vector2(x, y).distance_to(Vector2(kx, 4.5)) < 2.2:
							c = Color(0.82, 0.82, 0.85)
					if y >= 9 and y <= 10 and x >= 5 and x <= 26:
						c = Color(0.78, 0.79, 0.83)
					if x >= 5 and x <= 26 and y >= 13 and y <= 28:
						var wf := float(y - 13) / 15.0
						c = Color(0.10 + 0.55 * wf * wf, 0.07 + 0.22 * wf * wf, 0.06)
						if x == 5 or x == 26 or y == 13 or y == 28:
							c = Color(0.62, 0.63, 0.68)
				STOVE_TOP:
					c = _m(Color(0.16, 0.16, 0.18), 0.95 + rng.randf() * 0.06)
					for bc in [Vector2(9, 9), Vector2(23, 9), Vector2(9, 23), Vector2(23, 23)]:
						var bd := Vector2(x, y).distance_to(bc)
						if bd < 3.2:
							c = Color(0.08, 0.08, 0.09)
						elif bd < 6.4:
							c = Color(0.88, 0.26, 0.12) if bd > 5.2 else Color(0.24, 0.24, 0.27)
				PREP_TOP:
					var gv := 0.94 + 0.06 * sin(float(y) * 0.9 + n2.get_noise_2d(x * 0.15, y * 0.4) * 3.0)
					c = _m(Color(0.80, 0.60, 0.38), gv)
					if x < 2 or x > 29 or y < 2 or y > 29:
						c = _m(Color(0.62, 0.45, 0.28), 1.0)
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
