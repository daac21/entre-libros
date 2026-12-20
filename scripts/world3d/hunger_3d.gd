extends Node
## Hambre de Juli (0-100). Baja con la actividad; sin comida llega al agotamiento (lenta, nunca mata).

const IDLE := 0.008     # por segundo
const WALK := 0.035
const RUN := 0.075
const JUMP_COST := 0.15
const STATES := [[80.0, "Satisfecha"], [60.0, "Bien alimentada"], [40.0, "Hambre"], [20.0, "Mucha hambre"], [1.0, "Hambre crítica"], [0.0, "Agotamiento"]]

var value := 100.0
var player: CharacterBody3D
var survival: Node
var bar: ProgressBar
var label: Label
var vignette: TextureRect
var _level := 5
var _was_floor := true
var _t := 0.0


func setup(p: CharacterBody3D, surv: Node) -> void:
	player = p
	survival = surv
	_build_ui()
	_level = _level_of(value)
	_apply()


func _state_index(v: float) -> int:
	var c := ceilf(v)
	if c >= 80.0:
		return 0
	if c >= 60.0:
		return 1
	if c >= 40.0:
		return 2
	if c >= 20.0:
		return 3
	if c >= 1.0:
		return 4
	return 5


func _level_of(v: float) -> int:
	return _state_index(v)


func state_name() -> String:
	return STATES[_state_index(value)][1]


func set_value(v: float) -> void:
	value = clampf(v, 0.0, 100.0)
	_level = _level_of(value)
	_apply()


## Gasto puntual (minar, golpear, saltar).
func spend(amount: float) -> void:
	set_value_quiet(value - amount)


func set_value_quiet(v: float) -> void:
	var old := _state_index(value)
	value = clampf(v, 0.0, 100.0)
	var now := _state_index(value)
	if now != old:
		_level = now
		if now > old:
			survival._toast(_warn(now))
	_apply()


func _warn(i: int) -> String:
	match i:
		2:
			return "Tienes hambre"
		3:
			return "Tienes mucha hambre"
		4:
			return "Hambre crítica: come algo"
		5:
			return "Estás agotada: come algo"
	return STATES[i][1]


## Come: devuelve false si no hacía falta.
func eat(amount: float) -> bool:
	if value >= 99.5:
		return false
	set_value(value + amount)
	return true


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var on_floor := player.is_on_floor()
	if player.control_enabled:
		var hv := Vector2(player.velocity.x, player.velocity.z).length()
		var rate := IDLE
		if hv > 0.3:
			var run: bool = bool(player.get("running"))
			rate = RUN if run else WALK
		var cost := rate * delta
		if _was_floor and not on_floor and player.velocity.y > 1.0:
			cost += JUMP_COST
		if cost > 0.0:
			spend(cost)
	_was_floor = on_floor
	_t += delta
	if vignette:
		if value < 20.0:
			var base := 0.22 if value >= 1.0 else 0.45
			vignette.modulate.a = base + 0.12 * sin(_t * 3.0)
		else:
			vignette.modulate.a = 0.0


func _apply() -> void:
	if bar:
		bar.value = value
		var i := _state_index(value)
		var col := Color(0.95, 0.75, 0.25)
		if i <= 1:
			col = Color(0.55, 0.85, 0.35)
		elif i == 3:
			col = Color(0.95, 0.5, 0.2)
		elif i >= 4:
			col = Color(0.9, 0.2, 0.2)
		bar.modulate = col
		label.text = "%s  %d" % [state_name(), int(ceilf(value))]
	# efectos en el movimiento (se componen con el agua)
	if player != null and is_instance_valid(player):
		var i2 := _state_index(value)
		var m := 1.0
		var j := 1.0
		if i2 == 4:
			m = 0.85
		elif i2 == 5:
			m = 0.5
			j = 0.6
		player.speed_mods["hambre"] = m
		player.jump_scale = j


func _build_ui() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.8, 0.0, 0.0, 0.0), Color(0.8, 0.0, 0.0, 0.0), Color(0.8, 0.0, 0.0, 0.9)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	vignette = TextureRect.new()
	vignette.texture = tex
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.0
	hud.add_child(vignette)
	bar = ProgressBar.new()
	bar.position = Vector2(24, 18)
	bar.custom_minimum_size = Vector2(230, 20)
	bar.size = Vector2(230, 20)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)
	label = Label.new()
	label.position = Vector2(266, 12)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(label)
