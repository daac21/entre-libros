extends RefCounted
## Familias de árboles de bloques. Cada una usa BlockWorld._tlog/_tleaf (así se guardan solo los cambios).
## Troncos: param 0 roble · 1 abedul · 2 oscuro · 3 jungla · 4 acacia · 5 palmera · 6 manglar · 7 fantasía · 8 ancestral
## Hojas (tono 0-3 por familia): 0 verde · 4 rosa · 8 pino · 12 abedul · 16 jungla · 20 palmera · 24 acacia · 28 oscuro · 32 fantasía · 36 manglar

const OAK_SMALL := 3
const OAK_MED := 4
const OAK_GIANT := 5
const BIRCH := 6
const DARK := 7
const JUNGLE := 8
const PALM := 9
const MANGROVE := 10
const ACACIA := 11
const FANTASY := 12
const ANCIENT := 13

const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIRS8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


static func build(bw, id: int, bx: int, by: int, bz: int, kind: int, sc: float, rng: RandomNumberGenerator) -> void:
	match kind:
		OAK_SMALL:
			_oak_small(bw, id, bx, by, bz, rng)
		OAK_MED:
			_oak_med(bw, id, bx, by, bz, rng)
		OAK_GIANT:
			_oak_giant(bw, id, bx, by, bz, sc, rng)
		BIRCH:
			_birch(bw, id, bx, by, bz, rng)
		DARK:
			_dark(bw, id, bx, by, bz, rng)
		JUNGLE:
			_jungle(bw, id, bx, by, bz, sc, rng)
		PALM:
			_palm(bw, id, bx, by, bz, rng)
		MANGROVE:
			_mangrove(bw, id, bx, by, bz, rng)
		ACACIA:
			_acacia(bw, id, bx, by, bz, rng)
		FANTASY:
			_fantasy(bw, id, bx, by, bz, rng)
		ANCIENT:
			_ancient(bw, id, bx, by, bz, rng)


# ---------------------------------------------------------------- piezas
static func trunk(bw, id: int, bx: int, by: int, bz: int, h: int, w: int, param: int) -> void:
	for y in range(by, by + h):
		for dx in w:
			for dz in w:
				bw._tlog(id, Vector3i(bx + dx, y, bz + dz), param)


## Copa elipsoidal. flat = un solo tono (param exacto); si no, más oscuro abajo y claro arriba.
static func crown(bw, id: int, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, base: int, rng: RandomNumberGenerator, flat: bool = false, hole: float = 0.12) -> void:
	for x in range(floori(cx - rx), ceili(cx + rx) + 1):
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for z in range(floori(cz - rz), ceili(cz + rz) + 1):
				var dx := (float(x) + 0.5 - cx) / rx
				var dy := (float(y) + 0.5 - cy) / ry
				var dz := (float(z) + 0.5 - cz) / rz
				var d := dx * dx + dy * dy + dz * dz
				if d > 1.0:
					continue
				if d > 0.62 and rng.randf() < hole:
					continue
				var tone := 0
				if not flat:
					tone = clampi(int((dy * 0.5 + 0.5) * 3.99 + rng.randf_range(-0.6, 0.6)), 0, 3)
				bw._tleaf(id, Vector3i(x, y, z), base + tone)


## Rama que sale en diagonal (sube 1 cada 2 pasos). Devuelve la punta.
static func limb(bw, id: int, x: int, y: int, z: int, dx: int, dz: int, n: int, param: int) -> Vector3i:
	var p := Vector3i(x, y, z)
	for i in n:
		p += Vector3i(dx, 0 if i % 2 == 0 else 1, dz)
		bw._tlog(id, p, param)
	return p


static func roots(bw, id: int, bx: int, by: int, bz: int, w: int, chance: float, param: int, rng: RandomNumberGenerator) -> void:
	for x in range(-1, w + 1):
		for z in range(-1, w + 1):
			var inside := x >= 0 and x < w and z >= 0 and z < w
			if inside:
				continue
			var corner := (x == -1 or x == w) and (z == -1 or z == w)
			if corner:
				continue
			if rng.randf() < chance:
				bw._tlog(id, Vector3i(bx + x, by, bz + z), param)
				if rng.randf() < 0.4:
					bw._tlog(id, Vector3i(bx + x, by + 1, bz + z), param)


# ---------------------------------------------------------------- familias
static func _oak_small(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 4 + rng.randi_range(0, 1)
	trunk(bw, id, bx, by, bz, h, 1, 0)
	crown(bw, id, float(bx) + 0.5, float(by + h), float(bz) + 0.5, 2.3, 1.9, 2.3, 0, rng)


static func _oak_med(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 6 + rng.randi_range(0, 1)
	trunk(bw, id, bx, by, bz, h, 1, 0)
	var d: Vector2i = DIRS4[rng.randi_range(0, 3)]
	var tip := limb(bw, id, bx, by + h - 3, bz, d.x, d.y, 3, 0)
	crown(bw, id, float(tip.x) + 0.5, float(tip.y) + 1.0, float(tip.z) + 0.5, 2.0, 1.6, 2.0, 0, rng)
	crown(bw, id, float(bx) + 0.5, float(by + h) + 0.5, float(bz) + 0.5, 3.3, 2.7, 3.3, 0, rng)


static func _oak_giant(bw, id: int, bx: int, by: int, bz: int, sc: float, rng: RandomNumberGenerator) -> void:
	var h := 15 + int(sc * 2.0) + rng.randi_range(0, 2)
	trunk(bw, id, bx, by, bz, h, 2, 0)
	roots(bw, id, bx, by, bz, 2, 0.6, 0, rng)
	for d in DIRS4:
		var sx := bx + (1 if d.x > 0 else (0 if d.x < 0 else rng.randi_range(0, 1)))
		var sz := bz + (1 if d.y > 0 else (0 if d.y < 0 else rng.randi_range(0, 1)))
		var tip := limb(bw, id, sx, by + h - 7 + rng.randi_range(0, 2), sz, d.x, d.y, 4 + rng.randi_range(0, 1), 0)
		crown(bw, id, float(tip.x) + 0.5, float(tip.y) + 1.0, float(tip.z) + 0.5, 3.3, 2.5, 3.3, 0, rng)
	crown(bw, id, float(bx) + 1.0, float(by + h) + 1.0, float(bz) + 1.0, 6.0, 4.2, 6.0, 0, rng)


static func _birch(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 7 + rng.randi_range(0, 3)
	trunk(bw, id, bx, by, bz, h, 1, 1)
	crown(bw, id, float(bx) + 0.5, float(by + h) - 1.0, float(bz) + 0.5, 1.9, 2.7, 1.9, 12, rng)
	crown(bw, id, float(bx) + 0.5, float(by + h) + 1.5, float(bz) + 0.5, 1.4, 1.6, 1.4, 12, rng)
	var d: Vector2i = DIRS4[rng.randi_range(0, 3)]
	crown(bw, id, float(bx) + 0.5 + float(d.x) * 1.6, float(by + h) - 3.0, float(bz) + 0.5 + float(d.y) * 1.6, 1.5, 1.4, 1.5, 12, rng)


static func _dark(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 6 + rng.randi_range(0, 2)
	trunk(bw, id, bx, by, bz, h, 2, 2)
	roots(bw, id, bx, by, bz, 2, 0.35, 2, rng)
	crown(bw, id, float(bx) + 1.0, float(by + h) + 0.5, float(bz) + 1.0, 4.7, 2.6, 4.7, 28, rng, false, 0.04)
	crown(bw, id, float(bx) + 1.0, float(by + h) + 2.6, float(bz) + 1.0, 2.8, 1.8, 2.8, 28, rng, false, 0.04)


static func _jungle(bw, id: int, bx: int, by: int, bz: int, sc: float, rng: RandomNumberGenerator) -> void:
	var h := 14 + int(sc * 3.0) + rng.randi_range(0, 3)
	trunk(bw, id, bx, by, bz, h, 2, 3)
	roots(bw, id, bx, by, bz, 2, 0.7, 3, rng)
	crown(bw, id, float(bx) + 1.0, float(by + h), float(bz) + 1.0, 5.6, 2.0, 5.6, 16, rng)
	crown(bw, id, float(bx) + 1.0, float(by + h) - 5.0, float(bz) + 1.0, 3.6, 1.5, 3.6, 16, rng)
	for i in 8:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(2.5, 5.0)
		var vx := floori(float(bx) + 1.0 + cos(ang) * r)
		var vz := floori(float(bz) + 1.0 + sin(ang) * r)
		var n := rng.randi_range(2, 5)
		for k in n:
			bw._tleaf(id, Vector3i(vx, by + h - 1 - k, vz), 16 + clampi(k, 0, 3))


static func _palm(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 8 + rng.randi_range(0, 3)
	var d: Vector2i = DIRS4[rng.randi_range(0, 3)]
	var sx := 0
	var sz := 0
	for y in h:
		if y >= 3 and y % 3 == 0:
			bw._tlog(id, Vector3i(bx + sx, by + y, bz + sz), 5)
			sx += d.x
			sz += d.y
		bw._tlog(id, Vector3i(bx + sx, by + y, bz + sz), 5)
	var tx := bx + sx
	var tz := bz + sz
	var ty := by + h
	bw._tleaf(id, Vector3i(tx, ty, tz), 23)
	bw._tleaf(id, Vector3i(tx, ty + 1, tz), 22)
	for f in DIRS8:
		var diag: bool = f.x != 0 and f.y != 0
		var n := 3 if diag else 4
		for i in range(1, n + 1):
			var yy := ty + (1 if i <= 2 else 0) - (1 if i >= 4 else 0)
			bw._tleaf(id, Vector3i(tx + f.x * i, yy, tz + f.y * i), 20 + clampi(i - 1, 0, 3))


static func _mangrove(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 6 + rng.randi_range(0, 2)
	trunk(bw, id, bx, by, bz, h, 1, 6)
	for d in DIRS4:
		if rng.randf() < 0.7:
			bw._tlog(id, Vector3i(bx + d.x, by, bz + d.y), 6)
			bw._tlog(id, Vector3i(bx + d.x, by + 1, bz + d.y), 6)
			bw._tlog(id, Vector3i(bx + d.x * 2, by, bz + d.y * 2), 6)
	crown(bw, id, float(bx) + 0.5, float(by + h) + 1.0, float(bz) + 0.5, 3.3, 2.0, 3.3, 36, rng)


static func _acacia(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 6 + rng.randi_range(0, 2)
	var d: Vector2i = DIRS4[rng.randi_range(0, 3)]
	var sx := 0
	var sz := 0
	for y in h:
		if y == h >> 1:
			bw._tlog(id, Vector3i(bx + sx, by + y, bz + sz), 4)
			sx += d.x
			sz += d.y
		bw._tlog(id, Vector3i(bx + sx, by + y, bz + sz), 4)
	var tx := bx + sx
	var tz := bz + sz
	var ty := by + h
	var perp := Vector2i(d.y, d.x)
	for sgn in [1, -1]:
		var tip := limb(bw, id, tx, ty - 1, tz, perp.x * sgn, perp.y * sgn, 3, 4)
		crown(bw, id, float(tip.x) + 0.5, float(tip.y) + 1.2, float(tip.z) + 0.5, 3.7, 1.0, 3.7, 24, rng)
	crown(bw, id, float(tx) + 0.5, float(ty) + 1.4, float(tz) + 0.5, 3.2, 1.0, 3.2, 24, rng)


static func _fantasy(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 10 + rng.randi_range(0, 3)
	var prev := 0
	for y in h:
		var ox := roundi(sin(float(y) * 0.4) * 1.4)
		bw._tlog(id, Vector3i(bx + prev, by + y, bz), 7)
		bw._tlog(id, Vector3i(bx + ox, by + y, bz), 7)
		prev = ox
	var tx := bx + prev
	var hue := rng.randi_range(0, 3)
	for i in 4:
		var d: Vector2i = DIRS4[i]
		crown(bw, id, float(tx) + 0.5 + float(d.x) * 2.6, float(by + h) + float(i % 2) * 1.2, float(bz) + 0.5 + float(d.y) * 2.6, 2.6, 2.0, 2.6, 32 + (hue + i) % 4, rng, true, 0.1)
	crown(bw, id, float(tx) + 0.5, float(by + h) + 2.2, float(bz) + 0.5, 2.8, 2.2, 2.8, 32 + hue, rng, true, 0.08)
	for k in 2:
		var a := rng.randf() * TAU
		crown(bw, id, float(tx) + 0.5 + cos(a) * 6.0, float(by + h) + 3.0 + float(k) * 1.5, float(bz) + 0.5 + sin(a) * 6.0, 1.4, 1.2, 1.4, 32 + (hue + k + 1) % 4, rng, true, 0.0)


static func _ancient(bw, id: int, bx: int, by: int, bz: int, rng: RandomNumberGenerator) -> void:
	var h := 26 + rng.randi_range(0, 6)
	trunk(bw, id, bx, by, bz, h, 3, 8)
	roots(bw, id, bx, by, bz, 3, 0.65, 8, rng)
	for d in DIRS4:
		var sx := bx + (3 if d.x > 0 else (-1 if d.x < 0 else 1))
		var sz := bz + (3 if d.y > 0 else (-1 if d.y < 0 else 1))
		var tip := limb(bw, id, sx - d.x, by + h - 9 + rng.randi_range(0, 3), sz - d.y, d.x, d.y, 6, 8)
		crown(bw, id, float(tip.x) + 0.5, float(tip.y) + 1.0, float(tip.z) + 0.5, 4.8, 3.4, 4.8, 0, rng, false, 0.1)
	crown(bw, id, float(bx) + 1.5, float(by + h) + 1.5, float(bz) + 1.5, 8.0, 5.0, 8.0, 0, rng, false, 0.1)
