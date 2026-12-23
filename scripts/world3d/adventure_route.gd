extends RefCounted
## Datos ÚNICOS de la ruta de rescate de Candy. El mapa los dibuja y el mundo 3D (partes 2-5)
## se construye con los mismos números, para que mapa y mundo coincidan.

const POINTS := [
	Vector2(0, 14), Vector2(38, -28), Vector2(88, -82), Vector2(126, -150), Vector2(176, -205),
	Vector2(228, -246), Vector2(262, -300), Vector2(292, -338), Vector2(318, -372), Vector2(343, -391),
]
const DEST := Vector2(343, -391)
const ASCENT := 46.0      # altura (m) que alcanza el camino en el destino

## Tramos del recorrido según el progreso t (0 = casa, 1 = Candy)
const ZONES := [
	{"name": "Senderos del bosque", "t0": 0.0, "t1": 0.42},
	{"name": "Falda de las montañas", "t0": 0.42, "t1": 0.60},
	{"name": "Montañas Gigantes", "t0": 0.60, "t1": 0.75},
	{"name": "Ríos de lava", "t0": 0.75, "t1": 0.86},
	{"name": "Acantilados", "t0": 0.86, "t1": 0.95},
	{"name": "Ciudadela de esqueletos", "t0": 0.95, "t1": 1.0},
]
## Cruces de lava sobre el camino (progreso t). Se activan y se enfrían por ciclos.
const LAVA_T := [0.775, 0.805, 0.835]
const LAVA_R := 11.0
## Grietas del acantilado (progreso t): el terreno se hunde y solo hay plataformas de piedra.
const CHASM_T := [0.885, 0.918, 0.951]
const CHASM_HALF := 7.3
const CHASM_DEPTH := 26.0
## Puntos de control a lo largo de la ruta (progreso t).
const CHECK_T := [0.46, 0.62, 0.745, 0.8635, 0.9015, 0.9345]
## Centro de la zona de acantilados y plataformas
const CLIFF_CENTER := Vector2(318, -372)
const CLIFF_RADIUS := 30.0

static var _cum: Array = []


static func _build() -> void:
	if not _cum.is_empty():
		return
	_cum.append(0.0)
	for i in range(1, POINTS.size()):
		_cum.append(float(_cum[i - 1]) + (POINTS[i] as Vector2).distance_to(POINTS[i - 1]))


static func lava_centers() -> Array:
	var out: Array = []
	for lt in LAVA_T:
		var p := point_at(float(lt))
		out.append(Vector3(p.x, p.y, LAVA_R))
	return out


static func total_length() -> float:
	_build()
	return float(_cum[_cum.size() - 1])


static func point_at(t: float) -> Vector2:
	_build()
	var d := clampf(t, 0.0, 1.0) * total_length()
	for i in range(1, POINTS.size()):
		if d <= float(_cum[i]):
			var seg := float(_cum[i]) - float(_cum[i - 1])
			var u := 0.0 if seg <= 0.0 else (d - float(_cum[i - 1])) / seg
			return (POINTS[i - 1] as Vector2).lerp(POINTS[i], u)
	return DEST


static func dir_at(t: float) -> Vector2:
	var a := point_at(maxf(t - 0.01, 0.0))
	var b := point_at(minf(t + 0.01, 1.0))
	return (b - a).normalized()


## Progreso (0..1) del punto de la ruta más cercano a p, y la distancia a la ruta.
static func nearest(p: Vector2) -> Dictionary:
	_build()
	var best_d := 1e9
	var best_t := 0.0
	for i in range(1, POINTS.size()):
		var a: Vector2 = POINTS[i - 1]
		var b: Vector2 = POINTS[i]
		var ab := b - a
		var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var q := a + ab * u
		var d := p.distance_to(q)
		if d < best_d:
			best_d = d
			best_t = (float(_cum[i - 1]) + ab.length() * u) / total_length()
	return {"t": best_t, "dist": best_d}


static func zone_name(t: float) -> String:
	for z in ZONES:
		if t >= float(z["t0"]) and t <= float(z["t1"]):
			return str(z["name"])
	return str(ZONES[ZONES.size() - 1]["name"])


static func _in_box(x: float, z: float) -> bool:
	return x > -60.0 and x < 520.0 and z < 80.0 and z > -560.0


## Progreso t y distancia d al camino (d = 1e9 si el punto está lejos de toda la ruta).
static func path_info(x: float, z: float) -> Vector2:
	if not _in_box(x, z):
		return Vector2(0.0, 1e9)
	var n := nearest(Vector2(x, z))
	return Vector2(float(n["t"]), float(n["dist"]))


## 0..1: cuánto pertenece el punto a la región de montañas gigantes (empieza a mitad del camino).
static func massif(x: float, z: float) -> float:
	if not _in_box(x, z):
		return 0.0
	var n := nearest(Vector2(x, z))
	var t: float = n["t"]
	var d: float = n["dist"]
	return (1.0 - smoothstep(55.0, 230.0, d)) * smoothstep(0.38, 0.64, t)


static func peak_at(x: float, z: float) -> float:
	var ridge := absf(sin(x * 0.021 + z * 0.013)) * absf(cos(z * 0.017 - x * 0.009))
	return 28.0 + 70.0 * ridge + 18.0 * sin(x * 0.07) * cos(z * 0.06)


## Altura extra (m) de las montañas gigantes (sin tocar el camino).
static func massif_height(x: float, z: float) -> float:
	var m := massif(x, z)
	return m * m * peak_at(x, z)


## Altura final del terreno: montañas gigantes, camino que asciende, puentes naturales y meseta de Candy.
static func shape(x: float, z: float, h: float) -> float:
	if not _in_box(x, z):
		return h
	var n := nearest(Vector2(x, z))
	var t: float = n["t"]
	var d: float = n["dist"]
	var res := h
	if d < 6.0 and t > 0.1:
		res = maxf(res, 0.5)                       # el sendero nunca queda bajo el agua
	var along := smoothstep(0.38, 0.64, t)
	if along <= 0.0:
		return res
	var m := (1.0 - smoothstep(55.0, 230.0, d)) * along
	var mh := res + m * m * peak_at(x, z)
	var asc := ASCENT * smoothstep(0.40, 0.98, t) + 1.2
	var target := lerpf(res, asc, along)
	var cw := (1.0 - smoothstep(7.0, 26.0, d)) * smoothstep(0.38, 0.5, t)
	var out := lerpf(mh, target, cw)
	var dd := Vector2(x, z).distance_to(DEST)
	out = lerpf(out, ASCENT + 1.2, 1.0 - smoothstep(16.0, 34.0, dd))   # meseta de la ciudadela
	if t > 0.86 and t < 0.97 and d < 18.0:
		var tl := total_length()
		for ct in CHASM_T:
			var sa := absf((t - float(ct)) * tl)
			if sa < 8.5:
				out -= CHASM_DEPTH * (1.0 - smoothstep(6.0, 8.0, sa)) * (1.0 - smoothstep(9.0, 15.0, d))
	return out
