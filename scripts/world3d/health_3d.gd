extends Node
## Salud de Juli (20 puntos = 10 corazones). La armadura reduce el daño; si llega a 0 se desmaya y despierta en la cabaña.

const MAX := 20.0

var value := 20.0
var player: CharacterBody3D
var survival: Node
var spawn := Vector3.ZERO
var bar: HeartBar
var flash: ColorRect
var _inv_t := 0.0
var _regen := 0.0
var _tw: Tween


func setup(p: CharacterBody3D, surv: Node) -> void:
	player = p
	survival = surv
	spawn = p.global_position
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	flash = ColorRect.new()
	flash.color = Color(1.0, 0.45, 0.6, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	bar = HeartBar.new()
	bar.position = Vector2(24, 44)
	bar.size = Vector2(260, 52)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)
	_sync()


func _process(delta: float) -> void:
	_inv_t = maxf(0.0, _inv_t - delta)
	if value < MAX and value > 0.0 and survival.hunger != null and survival.hunger.value >= 60.0:
		_regen += delta
		if _regen >= 4.0:
			_regen = 0.0
			value = minf(MAX, value + 1.0)
			_sync()


func armor_points() -> int:
	return int(survival.armor_total()) if survival != null else 0


func _sync() -> void:
	if bar:
		bar.value = value
		bar.armor = armor_points()
		bar.queue_redraw()


func refresh_armor() -> void:
	_sync()


func damage(amount: float) -> void:
	if _inv_t > 0.0 or value <= 0.0:
		return
	var red: float = survival.armor_reduction()
	survival.wear_armor()
	value = maxf(0.0, value - amount * (1.0 - red))
	_inv_t = 0.7
	if _tw:
		_tw.kill()
	flash.color.a = 0.35
	_tw = create_tween()
	_tw.tween_property(flash, "color:a", 0.0, 0.5)
	_sync()
	if value <= 0.0:
		_faint()


func heal(amount: float) -> void:
	value = minf(MAX, value + amount)
	_sync()


func set_value(v: float) -> void:
	value = clampf(v, 1.0, MAX)
	_sync()


func _faint() -> void:
	survival._toast("Te desmayaste y despiertas en la cabaña")
	player.global_position = spawn + Vector3(0, 0.6, 0)
	player.velocity = Vector3.ZERO
	value = MAX * 0.5
	_inv_t = 2.0
	if survival.hunger != null and survival.hunger.value < 50.0:
		survival.hunger.set_value(50.0)
	_sync()


class HeartBar extends Control:
	var value := 20.0
	var armor := 0

	func _heart(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var t := float(i) / 24.0 * TAU
			pts.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * (r / 16.0))
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		for i in 10:
			var c := Vector2(13.0 + float(i) * 25.0, 14.0)
			_heart(c + Vector2(0, 1), 11.5, Color(0.62, 0.35, 0.45, 0.45))
			var fill := clampf((value - float(i) * 2.0) / 2.0, 0.0, 1.0)
			if fill >= 1.0:
				_heart(c, 10.5, Color(1.0, 0.62, 0.74))
			elif fill > 0.0:
				_heart(c, 10.5, Color(0.97, 0.88, 0.9))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_heart(c + Vector2(-3, 0), 7.5, Color(1.0, 0.62, 0.74))
		var n := int(ceil(float(armor) / 2.0))
		for k in mini(n, 10):
			var p := Vector2(5.0 + float(k) * 25.0, 34.0)
			var half := (k == n - 1 and armor % 2 == 1)
			var col := Color(0.62, 0.88, 0.75) if not half else Color(0.8, 0.92, 0.84)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, 0), p + Vector2(16, 0), p + Vector2(16, 8), p + Vector2(8, 16), p + Vector2(0, 8)]), col)
			draw_polyline(PackedVector2Array([p + Vector2(0, 0), p + Vector2(16, 0), p + Vector2(16, 8), p + Vector2(8, 16), p + Vector2(0, 8), p + Vector2(0, 0)]), Color(0.3, 0.55, 0.4), 1.5)
