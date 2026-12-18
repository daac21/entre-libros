extends Node2D
## Sillón de dos plazas de la biblioteca (provisional). Origen: centro, a nivel del piso.

func _draw() -> void:
	var velvet := Color(0.42, 0.22, 0.52)
	var dark := velvet.darkened(0.3)
	draw_colored_polygon(_ellipse(Vector2(0, 0), 190.0, 12.0), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-150, -122, 300, 96), dark)                      # respaldo
	draw_rect(Rect2(-150, -122, 300, 12), velvet.lightened(0.15))
	for cx in [-72.0, 72.0]:
		draw_rect(Rect2(cx - 66, -44, 132, 26), velvet)               # cojín del asiento
		draw_rect(Rect2(cx - 66, -44, 132, 5), velvet.lightened(0.2))
		draw_rect(Rect2(cx - 58, -112, 116, 58), velvet.lightened(0.05))
	for ax in [-166.0, 150.0]:
		draw_rect(Rect2(ax, -86, 16, 64), velvet.darkened(0.1))       # brazos
		draw_circle(Vector2(ax + 8, -86), 10.0, velvet.lightened(0.1))
	draw_rect(Rect2(-150, -26, 300, 10), dark)
	for lx in [-140.0, 132.0]:
		draw_rect(Rect2(lx, -16, 10, 16), Color(0.25, 0.15, 0.1))
	draw_rect(Rect2(-18, -96, 36, 30), Color(0.95, 0.75, 0.35))       # almohadón
	draw_rect(Rect2(-18, -96, 36, 5), Color(1, 0.9, 0.55, 0.6))


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
