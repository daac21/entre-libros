extends "res://scripts/systems/interactable.gd"
## Collar de Candy (provisional): aro morado con huellita.


func show_collar(animated: bool = true) -> void:
	visible = true
	enabled = true
	if animated:
		scale = Vector2(0.1, 0.1)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		scale = Vector2.ONE


func hide_collar() -> void:
	visible = false
	enabled = false


func _draw() -> void:
	draw_colored_polygon(_ellipse(Vector2(0, -2), 20.0, 4.0), Color(0, 0, 0, 0.25))
	draw_arc(Vector2(0, -18), 14.0, 0.0, TAU, 24, Color(0.47, 0.27, 0.68), 7.0)
	draw_circle(Vector2(0, -3), 5.0, Color(0.95, 0.85, 0.4))
	draw_circle(Vector2(0, -3), 2.0, Color(0.7, 0.5, 0.15))


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
