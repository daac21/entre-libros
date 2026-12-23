extends RefCounted
## Generación del mundo fuera de la isla: biomas (pradera, bosque, montaña, arena) y relieve.
## La isla de la cabaña (|x|,|z| < 41) queda EXACTAMENTE igual; después se mezcla con el continente.

const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")

const ISLA := 0
const PRADERA := 1
const BOSQUE := 2
const MONTANA := 3
const Route := preload("res://scripts/world3d/adventure_route.gd")
const ARENA := 4
const NIEVE := 5      # tundra nevada
const OCEANO := 6     # mar profundo con corales y algas

static var _nh: FastNoiseLite
static var _nr: FastNoiseLite
static var _nt: FastNoiseLite
static var _nm: FastNoiseLite
static var _nrv: FastNoiseLite
static var _nrg: FastNoiseLite
static var _nrd: FastNoiseLite


static func _mk(sd: int, fr: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = sd
	n.frequency = fr
	return n


static func _ensure() -> void:
	if _nh != null:
		return
	_nh = _mk(101, 0.006)
	_nr = _mk(202, 0.03)
	_nt = _mk(303, 0.005)
	_nm = _mk(404, 0.006)
	_nrv = _mk(505, 0.008)
	_nrg = _mk(606, 0.012)
	_nrd = _mk(707, 0.02)


static func blend(x: float, z: float) -> float:
	return smoothstep(41.0, 52.0, maxf(absf(x), absf(z)))


static func mount(x: float, z: float) -> float:
	_ensure()
	return smoothstep(0.15, 0.55, _nh.get_noise_2d(x, z))


## 0..1: cuánto es mar profundo (polo opuesto a las montañas).
static func ocean(x: float, z: float) -> float:
	_ensure()
	return (1.0 - smoothstep(-0.42, -0.26, _nh.get_noise_2d(x, z))) * smoothstep(60.0, 95.0, maxf(absf(x), absf(z)))


## 0..1: desierto (para las dunas).
static func desert_w(x: float, z: float) -> float:
	_ensure()
	var t := _nt.get_noise_2d(x, z)
	var w := _nm.get_noise_2d(x, z)
	return smoothstep(0.2, 0.3, t) * (1.0 - smoothstep(0.1, 0.2, w)) * (1.0 - mount(x, z))


static func mainland(x: float, z: float) -> float:
	_ensure()
	var r := _nr.get_noise_2d(x, z) * 1.3 + _nr.get_noise_2d(x * 2.7 + 50.0, z * 2.7) * 0.35
	var peak := 26.0 + 22.0 * (_nr.get_noise_2d(x * 0.4 + 300.0, z * 0.4) * 0.5 + 0.5)
	var m := mount(x, z)
	# crestas: picos afilados dentro de las montañas
	var ridge := 1.0 - absf(_nrd.get_noise_2d(x, z))
	var hh := maxf(1.4 + r + m * peak * (0.7 + 0.5 * ridge * ridge), 0.3)
	hh = lerpf(hh, -3.0, river(x, z))
	hh += desert_w(x, z) * 1.6 * (_nrg.get_noise_2d(x * 1.5, z * 1.5) + 0.3)       # dunas
	hh = lerpf(hh, -4.6 + _nr.get_noise_2d(x, z) * 0.9, ocean(x, z))               # mar
	hh = _crater(x, z, hh)
	hh = _ravine(x, z, hh, m)
	return Route.shape(x, z, hh)       # ruta de rescate: montañas gigantes, camino y meseta


## Cráteres: uno posible por celda de 150 m (borde elevado, fondo hundido).
static func _crater(x: float, z: float, hh: float) -> float:
	var cs := 150.0
	var cx := floori(x / cs)
	var cz := floori(z / cs)
	for oz in range(-1, 2):
		for ox in range(-1, 2):
			var gx := cx + ox
			var gz := cz + oz
			var s := (gx * 73856093) ^ (gz * 19349663) ^ 4242
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			if rng.randf() > 0.55:
				continue
			var px := (float(gx) + 0.2 + 0.6 * rng.randf()) * cs
			var pz := (float(gz) + 0.2 + 0.6 * rng.randf()) * cs
			var rad := 16.0 + 14.0 * rng.randf()
			var d := Vector2(x - px, z - pz).length() / rad
			if d > 1.5:
				continue
			var depth := 9.0 + 6.0 * rng.randf()
			var rim := 3.5 * (1.0 - smoothstep(1.0, 1.5, d)) * smoothstep(0.7, 1.0, d)
			var bowl := (1.0 - smoothstep(0.0, 1.0, d))
			var floor_y := maxf(hh - depth, 0.5)
			hh = lerpf(hh, floor_y, bowl) + rim
	return hh


## Barrancos: grietas largas y estrechas (ruido de cresta), más profundas hacia el centro.
static func _ravine(x: float, z: float, hh: float, m: float) -> float:
	var n := absf(_nrg.get_noise_2d(x, z))
	var w := 1.0 - smoothstep(0.010, 0.032, n)
	if w <= 0.0:
		return hh
	var depth := 8.0 + 8.0 * m
	return lerpf(hh, maxf(hh - depth, 0.4), w)


## 0 = tierra firme · 1 = centro de un río (cauce que serpentea; poco en montañas)
static func river(x: float, z: float) -> float:
	_ensure()
	var rf := 1.0 - smoothstep(0.03, 0.10, absf(_nrv.get_noise_2d(x, z)))
	return rf * (1.0 - mount(x, z) * 0.85)


static func height(x: float, z: float, n: FastNoiseLite) -> float:
	var ih := CabinBuilder.terrain_height(x, z, n)
	var b := blend(x, z)
	if b <= 0.0:
		return ih
	return lerpf(ih, mainland(x, z), b)


## Temperatura y humedad (-1..1) para repartir las familias de árboles.
static func temp(x: float, z: float) -> float:
	_ensure()
	return _nt.get_noise_2d(x, z)


static func moist(x: float, z: float) -> float:
	_ensure()
	return _nm.get_noise_2d(x, z)


static func biome(x: float, z: float) -> int:
	_ensure()
	if mount(x, z) > 0.35 or Route.massif(x, z) > 0.18:
		return MONTANA
	var t := _nt.get_noise_2d(x, z)
	var w := _nm.get_noise_2d(x, z)
	if blend(x, z) > 0.6 and ocean(x, z) > 0.5:
		return OCEANO
	if t < -0.3 and w < 0.25:
		return NIEVE
	if t > 0.25 and w < 0.15:
		return ARENA
	if w > -0.05:
		return BOSQUE
	return PRADERA


static func biome_color(col: Color, a: Vector3, b: Vector3, c: Vector3) -> Color:
	var m := (a + b + c) / 3.0
	var bl := blend(m.x, m.z)
	if bl <= 0.0:
		return col
	_ensure()
	var t := _nr.get_noise_2d(m.x * 1.7, m.z * 1.7) * 0.5 + 0.5
	var target := Color.WHITE
	match biome(m.x, m.z):
		PRADERA:
			target = Color(0.40, 0.70, 0.26).lerp(Color(0.52, 0.78, 0.30), t)
		BOSQUE:
			target = Color(0.16, 0.42, 0.20).lerp(Color(0.24, 0.53, 0.24), t)
		NIEVE:
			target = Color(0.93, 0.96, 0.99).lerp(Color(0.80, 0.86, 0.94), t)
		OCEANO:
			target = Color(0.80, 0.74, 0.52).lerp(Color(0.66, 0.70, 0.62), t)
		ARENA:
			target = Color(0.86, 0.76, 0.50).lerp(Color(0.78, 0.66, 0.42), t)
		_:
			var st := Color(0.52, 0.52, 0.58).lerp(Color(0.42, 0.42, 0.48), t)
			target = Color(0.38, 0.58, 0.30).lerp(st, smoothstep(4.0, 9.0, m.y))
			var snow_lo := 15.0 + 32.0 * Route.massif(m.x, m.z)
			target = target.lerp(Color(0.95, 0.97, 1.0), smoothstep(snow_lo, snow_lo + 4.0, m.y))
	target = target.lerp(Color(0.80, 0.72, 0.48), smoothstep(0.7, -0.3, m.y))   # arena del cauce
	var pi := Route.path_info(m.x, m.z)        # sendero de tierra clara
	if pi.y < 2.8 and pi.x > 0.03:
		target = target.lerp(Color(0.74, 0.62, 0.42), (1.0 - smoothstep(1.4, 2.8, pi.y)) * 0.9)
	return col.lerp(target, bl)
