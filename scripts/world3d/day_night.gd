extends Node
## Ciclo de día y noche: mueve el sol, cambia colores del cielo, la niebla y la luz.
## Un día completo dura DAY_SECONDS. Sin texturas ni costo extra: solo cambia valores.

const DAY_SECONDS := 480.0

var sun: DirectionalLight3D
var fill: DirectionalLight3D
var env: Environment
var sky: ProceduralSkyMaterial
var t := 0.12          # 0 amanecer · 0.25 mediodía · 0.5 atardecer · 0.75 medianoche
var night_amount := 0.0


func setup(s: DirectionalLight3D, f: DirectionalLight3D, e: Environment, sk: ProceduralSkyMaterial) -> void:
	sun = s
	fill = f
	env = e
	sky = sk
	_apply()


func _process(delta: float) -> void:
	t = fmod(t + delta / DAY_SECONDS, 1.0)
	_apply()


func _apply() -> void:
	var h := sin(t * TAU)                       # altura del sol: 1 mediodía, -1 medianoche
	var day := smoothstep(-0.05, 0.3, h)        # 0 noche · 1 día
	var dusk := clampf(1.0 - absf(h) / 0.28, 0.0, 1.0)   # cerca del horizonte
	night_amount = clampf(1.0 - day * 1.2, 0.0, 1.0)
	# posición del sol: sale por el este y se pone por el oeste
	var p := clampf(t / 0.5, 0.0, 1.0)
	if t < 0.5:
		sun.rotation_degrees = Vector3(-maxf(sin(p * PI) * 62.0, 3.0), -140.0 + 180.0 * p, 0.0)
	sun.light_energy = clampf(h * 3.0, 0.0, 1.0) * 1.05
	sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.58, 0.32), dusk)
	sun.visible = sun.light_energy > 0.01
	# luna (luz de relleno azulada)
	fill.light_energy = lerpf(0.12, 0.42, night_amount)
	fill.light_color = Color(0.5, 0.58, 1.0)
	# cielo
	var top_night := Color(0.02, 0.03, 0.10)
	var hor_night := Color(0.07, 0.09, 0.20)
	var top_day := Color(0.26, 0.50, 0.92)
	var hor_day := Color(0.76, 0.87, 0.98)
	var top_dusk := Color(0.22, 0.22, 0.50)
	var hor_dusk := Color(1.0, 0.58, 0.38)
	var top := top_night.lerp(top_day, day).lerp(top_dusk, dusk * 0.75)
	var hor := hor_night.lerp(hor_day, day).lerp(hor_dusk, dusk * 0.85)
	sky.sky_top_color = top
	sky.sky_horizon_color = hor
	sky.ground_horizon_color = hor
	sky.ground_bottom_color = hor_night.lerp(Color(0.30, 0.30, 0.42), day)
	env.ambient_light_energy = lerpf(0.30, 0.66, day)
	env.fog_light_color = hor.lerp(Color(0.5, 0.5, 0.6), 0.15)
