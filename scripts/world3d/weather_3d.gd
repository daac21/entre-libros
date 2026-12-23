extends Node
## Estaciones (primavera → verano → otoño → invierno) y clima (lluvia, tormenta, nieve).
## Cada estación dura SEASON_DAYS días de juego. Tiñe terreno y hojas, cambia luz, cielo y niebla,
## y en invierno la nieve cubre el suelo. Todo procedural y ligero (partículas CPU, sin texturas).

const SEASONS := ["Primavera", "Verano", "Otoño", "Invierno"]
const SEASON_DAYS := 2
const STATES := ["clear", "rain", "storm", "snow"]
const STATE_NAMES := {"clear": "Despejado", "rain": "Lluvia", "storm": "Tormenta", "snow": "Nieve"}
const OVERCAST := {"clear": 0.0, "rain": 0.6, "storm": 0.9, "snow": 0.45}
# terreno / hojas / energía del sol
const TERRAIN_TINT := [Vector3(1.04, 1.08, 1.0), Vector3(1.08, 1.04, 0.90), Vector3(1.22, 0.92, 0.66), Vector3(0.92, 0.96, 1.06)]
const LEAF_TINT := [Color(1.04, 1.0, 1.04), Color(1.0, 1.02, 0.92), Color(1.4, 0.82, 0.48), Color(0.86, 0.93, 1.1)]
const SUN_MULT := [1.0, 1.1, 0.92, 0.8]
const CHANCE := [
	{"clear": 0.55, "rain": 0.40, "storm": 0.05},
	{"clear": 0.70, "rain": 0.15, "storm": 0.15},
	{"clear": 0.45, "rain": 0.45, "storm": 0.10},
	{"clear": 0.50, "snow": 0.50},
]
const Atlas := preload("res://scripts/world3d/block_atlas.gd")

var s: Node
var ready_ok := false
var day := 0
var state := "clear"
var overcast := 0.0
var cinematic := 0.0       # oscurece el cielo durante escenas
var snow := 0.0
var tint := Vector3.ONE
var leaf := Color.WHITE
var _last_t := -1.0
var _timer := 60.0
var _flash_t := 8.0
var _fog_base := 0.0045
var mist := 0.0            # niebla de montaña de la aventura (0..1), la pone adventure_fx_3d
var _shelter_t := 0.0
var _sheltered := false
var rain: CPUParticles3D
var flakes: CPUParticles3D
var flash: ColorRect
var label: Label
var _tw: Tween


func setup(surv: Node) -> void:
	s = surv
	process_priority = 20      # corre después del ciclo día/noche para componer sus ajustes
	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	label = Label.new()
	label.position = Vector2(14, 278)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_outline_color", Color(0.15, 0.25, 0.2))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(label)
	rain = _make_particles(true)
	flakes = _make_particles(false)
	add_child(rain)
	add_child(flakes)


func _make_particles(is_rain: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 0.5, 14)
	p.direction = Vector3(0, -1, 0)
	var bm := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if is_rain:
		bm.size = Vector3(0.03, 0.6, 0.03)
		m.albedo_color = Color(0.75, 0.86, 1.0, 0.55)
		p.amount = 450
		p.lifetime = 0.75
		p.spread = 3.0
		p.initial_velocity_min = 16.0
		p.initial_velocity_max = 20.0
		p.gravity = Vector3(0, -4, 0)
	else:
		bm.size = Vector3(0.08, 0.08, 0.08)
		m.albedo_color = Color(1, 1, 1, 0.9)
		p.amount = 420
		p.lifetime = 6.5
		p.spread = 30.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.0
		p.gravity = Vector3(0, -0.4, 0)
	bm.material = m
	p.mesh = bm
	return p


func season() -> int:
	return (day / SEASON_DAYS) % 4


func season_name() -> String:
	return SEASONS[season()]


func next_season() -> void:
	day = (day / SEASON_DAYS + 1) * SEASON_DAYS
	_new_weather()
	s._toast("Estación: " + season_name())


func force(st: String) -> void:
	state = st
	_timer = 120.0


func cycle_weather() -> void:
	var i := (STATES.find(state) + 1) % STATES.size()
	force(STATES[i])
	s._toast("Clima: " + STATE_NAMES[state])


func export() -> Dictionary:
	return {"day": day, "state": state}


func import_data(d: Dictionary) -> void:
	day = int(d.get("day", 0))
	state = str(d.get("state", "clear"))


func _new_weather() -> void:
	var table: Dictionary = CHANCE[season()]
	var r := randf()
	var acc := 0.0
	for k in table.keys():
		acc += float(table[k])
		if r <= acc:
			state = k
			break
	_timer = randf_range(90.0, 240.0)
	_flash_t = randf_range(5.0, 12.0)


func _process(delta: float) -> void:
	if s == null or s.player == null:
		return
	var dn = s.level.get("daynight")
	if dn == null or s.terrain == null or s.terrain.get("mat") == null:
		return
	if not ready_ok:
		ready_ok = true
		_fog_base = dn.env.fog_density
	# --- reloj de estaciones
	if _last_t >= 0.0 and dn.t < _last_t - 0.5:
		var old := season()
		day += 1
		if season() != old:
			s._toast("Llegó el %s: %s" % ["otoño" if season() == 2 else ("invierno" if season() == 3 else ("verano" if season() == 1 else "la primavera")), season_name()])
	_last_t = dn.t
	# --- clima
	_timer -= delta
	if _timer <= 0.0:
		_new_weather()
	if season() == 3 and state in ["rain", "storm"]:
		state = "snow"
	elif season() != 3 and state == "snow":
		state = "clear"
	var si := season()
	overcast = move_toward(overcast, float(OVERCAST[state]), delta * 0.15)
	var k := clampf(delta * 0.6, 0.0, 1.0)
	tint = tint.lerp(TERRAIN_TINT[si], k)
	leaf = leaf.lerp(LEAF_TINT[si], k)
	var want_snow := 0.0
	if si == 3:
		want_snow = 1.0 if state == "snow" else 0.75
	snow = move_toward(snow, want_snow, delta * 0.03)
	# terreno (shader) y hojas
	var tm: ShaderMaterial = s.terrain.mat
	tm.set_shader_parameter("season_tint", tint)
	tm.set_shader_parameter("snow", snow)
	Atlas.mat_cut().albedo_color = leaf
	# --- luz, cielo y niebla (encima del ciclo día/noche)
	var oc := maxf(maxf(overcast, cinematic), mist * 0.85)
	var day_f: float = 1.0 - float(dn.night_amount)
	dn.sun.light_energy *= float(SUN_MULT[si]) * (1.0 - 0.55 * oc)
	var grey: Color = Color(0.46, 0.49, 0.55) * (0.2 + 0.8 * day_f)
	if si == 3:
		grey = Color(0.6, 0.64, 0.72) * (0.2 + 0.8 * day_f)
	dn.sky.sky_top_color = dn.sky.sky_top_color.lerp(grey, oc * 0.8)
	dn.sky.sky_horizon_color = dn.sky.sky_horizon_color.lerp(grey * 1.1, oc * 0.85)
	dn.sky.ground_horizon_color = dn.sky.sky_horizon_color
	dn.env.fog_light_color = dn.env.fog_light_color.lerp(grey, oc * 0.7)
	dn.env.fog_density = _fog_base * (1.0 + 2.2 * oc + (0.6 if si == 3 else 0.0) + 5.0 * mist)
	dn.env.fog_light_color = dn.env.fog_light_color.lerp(Color(0.5, 0.48, 0.62), mist * 0.55)
	dn.env.ambient_light_energy *= 1.0 - 0.25 * oc
	# --- partículas: siguen a Juli y se apagan bajo techo / en cuevas
	_shelter_t -= delta
	if _shelter_t <= 0.0:
		_shelter_t = 0.35
		_sheltered = _is_sheltered()
	var pp: Vector3 = s.player.global_position + Vector3(0, 10, 0)
	rain.global_position = pp
	flakes.global_position = pp
	rain.emitting = (state == "rain" or state == "storm") and not _sheltered
	flakes.emitting = state == "snow" and not _sheltered
	# --- relámpagos
	if state == "storm":
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash_t = randf_range(6.0, 14.0)
			if _tw:
				_tw.kill()
			flash.color.a = 0.55
			_tw = create_tween()
			_tw.tween_property(flash, "color:a", 0.0, 0.4)
	label.text = "%s · %s" % [season_name(), STATE_NAMES[state]]


func _is_sheltered() -> bool:
	var p: Vector3 = s.player.global_position
	var c := Vector3i(floori(p.x), floori(p.y + 1.8), floori(p.z))
	for dy in range(0, 14):
		var q := c + Vector3i(0, dy, 0)
		if s.blocks.has_block(q) or s.terrain.solid_world(q):
			return true
	return false
