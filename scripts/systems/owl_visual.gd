extends Node2D
## Búho Archivista (provisional). Lleva el monóculo solo después de ayudarlo.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := 1.0 + sin(_t * 2.0) * 0.015
	# pila de libros (asiento)
	var cols := [Color(0.55, 0.15, 0.18), Color(0.2, 0.3, 0.5), Color(0.25, 0.45, 0.3)]
	for i in 3:
		draw_rect(Rect2(-34 + float(i % 2) * 6.0, -14.0 * float(i + 1), 68 - float(i % 2) * 6.0, 14), cols[i])
		draw_rect(Rect2(-34 + float(i % 2) * 6.0, -14.0 * float(i + 1) + 6, 68 - float(i % 2) * 6.0, 2), Color(1, 0.9, 0.7, 0.5))
	var by := -42.0
	draw_colored_polygon(_ellipse(Vector2(0, by - 36 * s), 34.0, 40.0 * s), Color(0.46, 0.32, 0.2))
	draw_colored_polygon(_ellipse(Vector2(0, by - 28 * s), 22.0, 28.0 * s), Color(0.93, 0.85, 0.7))
	for i in 3:
		draw_arc(Vector2(0, by - 22 * s + float(i) * 9.0), 12.0, 0.4, PI - 0.4, 8, Color(0.6, 0.45, 0.3), 1.5)
	# alas
	draw_colored_polygon(_ellipse(Vector2(-33, by - 34), 10.0, 26.0), Color(0.36, 0.24, 0.14))
	draw_colored_polygon(_ellipse(Vector2(33, by - 34), 10.0, 26.0), Color(0.36, 0.24, 0.14))
	# orejas
	draw_colored_polygon(PackedVector2Array([Vector2(-26, by - 66), Vector2(-14, by - 80), Vector2(-8, by - 66)]), Color(0.36, 0.24, 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(26, by - 66), Vector2(14, by - 80), Vector2(8, by - 66)]), Color(0.36, 0.24, 0.14))
	# ojos
	for ex in [-12.0, 12.0]:
		draw_circle(Vector2(ex, by - 56), 12.0, Color(0.98, 0.96, 0.88))
		draw_circle(Vector2(ex, by - 55), 6.0, Color(0.1, 0.07, 0.05))
		draw_circle(Vector2(ex + 2, by - 57), 2.0, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, by - 48), Vector2(5, by - 48), Vector2(0, by - 38)]), Color(0.95, 0.65, 0.2))
	if GameState.get_flag("owl_helped"):
		draw_arc(Vector2(12, by - 56), 15.0, 0, TAU, 20, Color(0.9, 0.7, 0.2), 3.0)
		draw_line(Vector2(12, by - 41), Vector2(20, by - 20), Color(0.9, 0.7, 0.2), 1.5)
	# patas
	draw_rect(Rect2(-14, by - 2, 8, 6), Color(0.95, 0.65, 0.2))
	draw_rect(Rect2(6, by - 2, 8, 6), Color(0.95, 0.65, 0.2))


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
