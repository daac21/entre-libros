extends Node
## Ciclo de día y noche: mueve el sol, cambia colores del cielo, la niebla y la luz.
## Un día completo dura DAY_SECONDS. Sin texturas ni costo extra: solo cambia valores.

const DAY_SECONDS := 480.0

var sun: DirectionalLight3D
var fill: DirectionalLight3D
var env: Environment
var sky: ProceduralSkyMaterial
var t := 0.36          # 0 amanecer · 0.25 mediodía · 0.5 atardecer · 0.75 medianoche
var night_amount := 0.0


func setup(s: DirectionalLight3D, f: DirectionalLight3D, e: Environment, sk: ProceduralSkyMaterial) -> void:
	sun = s
	fill = f
	env = e
	sky = sk
	_apply()


func _process(delta: float) -> void:
	# la hora dorada (tarde) dura más que el resto del día
	var rate := 0.3 if (t > 0.3 and t < 0.47) else 1.0
	t = fmod(t + delta * rate / DAY_SECONDS, 1.0)
	_apply()


func _apply() -> void:
	var h := sin(t * TAU)                       # altura del sol: 1 mediodía, -1 medianoche
	var day := smoothstep(-0.05, 0.3, h)        # 0 noche · 1 día
	var dusk := clampf(1.0 - absf(h) / 0.6, 0.0, 1.0)   # cerca del horizonte
	night_amount = clampf(1.0 - day * 1.2, 0.0, 1.0)
	# posición del sol: sale por el este y se pone por el oeste
	var p := clampf(t / 0.5, 0.0, 1.0)
	if t < 0.5:
		sun.rotation_degrees = Vector3(-maxf(sin(p * PI) * 55.0, 8.0), -140.0 + 180.0 * p, 0.0)
	sun.light_energy = clampf(h * 3.0, 0.0, 1.0) * 1.3
	sun.light_color = Color(1.0, 0.9, 0.72).lerp(Color(1.0, 0.62, 0.3), dusk)
	sun.visible = sun.light_energy > 0.01
	# luna (luz de relleno azulada)
	fill.light_energy = lerpf(0.2, 0.42, night_amount)
	fill.light_color = Color(0.62, 0.78, 0.9).lerp(Color(0.5, 0.58, 1.0), night_amount)
	# cielo
	var top_night := Color(0.02, 0.03, 0.10)
	var hor_night := Color(0.07, 0.09, 0.20)
	var top_day := Color(0.20, 0.44, 0.90)
	var hor_day := Color(0.88, 0.90, 0.96)
	var top_dusk := Color(0.25, 0.36, 0.78)
	var hor_dusk := Color(1.0, 0.70, 0.45)
	var top := top_night.lerp(top_day, day).lerp(top_dusk, dusk * 0.7)
	var hor := hor_night.lerp(hor_day, day).lerp(hor_dusk, dusk * 0.9)
	sky.sky_top_color = top
	sky.sky_horizon_color = hor
	sky.ground_horizon_color = hor
	sky.ground_bottom_color = hor_night.lerp(Color(0.30, 0.30, 0.42), day)
	env.ambient_light_energy = lerpf(0.30, 0.78, day)
	env.fog_light_color = hor.lerp(Color(1.0, 0.78, 0.6), dusk * 0.4 * day)
