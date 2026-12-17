extends Node2D
## Criatura de sombra (provisional).
var facing := 1
var stunned := false
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := 0.5 if stunned else 1.0
	for i in 3:
		draw_circle(Vector2(0, -30), 62.0 - float(i) * 14.0, Color(0.4, 0.1, 0.6, 0.06 * a))
	var pts := PackedVector2Array()
	for i in 13:
		var ang := PI + PI * float(i) / 12.0
		pts.append(Vector2(cos(ang) * 34.0, -26.0 + sin(ang) * 40.0))
	for i in 8:
		var x := 34.0 - float(i) * (68.0 / 7.0)
		pts.append(Vector2(x, -2.0 + sin(_t * 5.0 + float(i) * 1.5) * 4.0 + (7.0 if i % 2 == 1 else 0.0)))
	draw_colored_polygon(pts, Color(0.06, 0.02, 0.12, 0.92 * a))
	for ex in [-9.0, 9.0]:
		var p := Vector2(ex + float(facing) * 6.0, -38.0)
		if stunned:
			draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color(0.7, 0.8, 1.0, 0.8), 2.0)
		else:
			draw_circle(p, 6.0, Color(1.0, 0.9, 0.3, 0.35))
			draw_circle(p, 3.6, Color(1.0, 0.95, 0.5))
