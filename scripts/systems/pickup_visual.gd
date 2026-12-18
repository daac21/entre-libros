extends Node2D
## Dibujo de un objeto recogible (provisional): fragmento de página con símbolo, o monóculo.

const INK := Color(0.25, 0.15, 0.32)
const PAPER := Color(0.97, 0.93, 0.80)

var item_id := ""
var base := Vector2.ZERO
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	position = base + Vector2(0, sin(_t * 2.5) * 5.0)
	queue_redraw()


func _glow_color() -> Color:
	match item_id:
		"fragmento_arbol": return Color(0.4, 1.0, 0.6)
		"fragmento_rio": return Color(0.4, 0.8, 1.0)
		"fragmento_luna": return Color(0.9, 0.9, 1.0)
		"fragmento_raiz": return Color(1.0, 0.7, 0.4)
		"collar_candy": return Color(0.75, 0.5, 1.0)
		_: return Color(1.0, 0.9, 0.5)


func _draw() -> void:
	var g := _glow_color()
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	for i in 4:
		draw_circle(Vector2.ZERO, 46.0 - float(i) * 9.0, Color(g.r, g.g, g.b, 0.05 + 0.03 * float(i) + 0.03 * pulse))
	if item_id == "collar_candy":
		draw_arc(Vector2.ZERO, 15.0, 0, TAU, 22, Color(0.47, 0.27, 0.68), 7.0)
		draw_circle(Vector2(0, 16), 6.0, Color(0.95, 0.85, 0.4))
		draw_circle(Vector2(0, 16), 2.5, Color(0.7, 0.5, 0.15))
		return
	if item_id == "monoculo_buho":
		draw_circle(Vector2.ZERO, 13.0, Color(0.7, 0.9, 1.0, 0.3))
		draw_arc(Vector2.ZERO, 14.0, 0, TAU, 24, Color(0.9, 0.7, 0.2), 4.0)
		draw_line(Vector2(0, 14), Vector2(6, 30), Color(0.9, 0.7, 0.2), 2.0)
		return
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14, -18), Vector2(10, -20), Vector2(16, -6),
		Vector2(12, 16), Vector2(-4, 20), Vector2(-16, 6)]), PAPER)
	draw_polyline(PackedVector2Array([
		Vector2(-14, -18), Vector2(10, -20), Vector2(16, -6), Vector2(12, 16),
		Vector2(-4, 20), Vector2(-16, 6), Vector2(-14, -18)]), INK.lightened(0.2), 1.5)
	match item_id:
		"fragmento_arbol":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(-8, 3), Vector2(8, 3)]), INK)
			draw_line(Vector2(0, 3), Vector2(0, 11), INK, 3.0)
		"fragmento_rio":
			for r in 2:
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(Vector2(-8.0 + float(i) * 2.0, -4.0 + float(r) * 9.0 + sin(float(i) * 1.1) * 2.5))
				draw_polyline(pts, INK, 2.0)
		"fragmento_luna":
			draw_circle(Vector2(0, 0), 8.0, INK)
			draw_circle(Vector2(4, -2), 7.0, PAPER)
		"fragmento_raiz":
			draw_line(Vector2(0, -11), Vector2(0, 2), INK, 2.5)
			draw_line(Vector2(0, 2), Vector2(-8, 11), INK, 2.0)
			draw_line(Vector2(0, 2), Vector2(8, 11), INK, 2.0)
			draw_line(Vector2(0, -3), Vector2(-6, 4), INK, 2.0)
		_:
			draw_circle(Vector2.ZERO, 5.0, INK)
