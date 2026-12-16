extends Node2D
## Río del Puente de las Palabras (animado). Se dibuja ENCIMA de Juli para "hundirla".
@export var size := Vector2(600, 120)
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.28, 0.38, 0.86))
	for row in 4:
		var y := 6.0 + float(row) * 24.0
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= size.x:
			pts.append(Vector2(x, y + sin(x * 0.04 + _t * 2.0 + float(row)) * 3.0))
			x += 12.0
		draw_polyline(pts, Color(0.6, 0.9, 1.0, 0.25 - float(row) * 0.04), 2.0)
	draw_rect(Rect2(0, 0, size.x, 4), Color(0.7, 0.95, 1.0, 0.45))
