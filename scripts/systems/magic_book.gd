extends "res://scripts/systems/interactable.gd"
## El libro misterioso (provisional): atril + libro abierto con brillo pulsante.

const WOOD := Color(0.35, 0.21, 0.11)

var boost := 0.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func flash() -> void:
	var tw := create_tween()
	tw.tween_property(self, "boost", 1.4, 0.5)
	tw.tween_property(self, "boost", 0.5, 1.5)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 2.0)
	var g := clampf(0.35 + boost + pulse * 0.2, 0.0, 2.0)
	var c := Vector2(0, -100)
	for i in 6:
		draw_circle(c, 30.0 + float(i) * 20.0, Color(0.75, 0.55, 1.0, 0.045 * g * float(6 - i) / 6.0 + 0.01))
	# atril
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(34, 0), Vector2(8, -6), Vector2(-8, -6)]), WOOD.darkened(0.2))
	draw_rect(Rect2(-7, -72, 14, 66), WOOD)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, -76), Vector2(44, -76), Vector2(36, -66), Vector2(-36, -66)]), WOOD.lightened(0.1))
	# libro abierto
	draw_colored_polygon(PackedVector2Array([Vector2(-40, -80), Vector2(0, -86), Vector2(0, -122), Vector2(-40, -116)]), Color(0.99, 0.96, 0.86))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -86), Vector2(40, -80), Vector2(40, -116), Vector2(0, -122)]), Color(0.96, 0.92, 0.80))
	draw_line(Vector2(0, -86), Vector2(0, -122), Color(0.4, 0.28, 0.2), 2.0)
	for i in 4:
		var y := -92.0 - float(i) * 6.5
		draw_line(Vector2(-34, y + 1), Vector2(-6, y - 1), Color(0.6, 0.5, 0.4, 0.7), 1.2)
		draw_line(Vector2(6, y - 1), Vector2(34, y + 1), Color(0.6, 0.5, 0.4, 0.7), 1.2)
	# chispas
	for i in 5:
		var a := _t * 1.2 + float(i) * 1.3
		draw_circle(c + Vector2(cos(a) * (40 + i * 6), -20 - fmod(_t * 25.0 + i * 23.0, 70.0)), 2.2, Color(1, 0.95, 0.7, 0.8 * clampf(g, 0, 1)))
