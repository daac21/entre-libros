extends Node2D
## Ángela, la hermanita de Juli (provisional): niña pequeña sentada leyendo en el sillón.
## Dibujada de perfil hacia la derecha; el nivel la voltea con scale.x = -1.
## Propiedades animables: book_glow (0..1), pointing (bool), smile (0..1).

const SKIN := Color(0.95, 0.76, 0.62)
const HAIR := Color(0.36, 0.20, 0.12)
const CARDI := Color(0.62, 0.50, 0.86)
const DRESS := Color(0.45, 0.30, 0.68)
const SHOE := Color(0.5, 0.25, 0.4)

var book_glow := 0.0
var pointing := false
var smile := 0.6
var _t := 0.0
var _blink := 0.0
var _next := 2.0


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_blink = 0.12
		_next = randf_range(2.0, 4.5)
	_blink = maxf(0.0, _blink - delta)
	queue_redraw()


## Posición global del libro (centro de las páginas).
func book_world() -> Vector2:
	return to_global(Vector2(34, -52))


func _draw() -> void:
	var bob := sin(_t * 1.8) * 0.8
	draw_colored_polygon(_ellipse(Vector2(10, 0), 40.0, 6.0), Color(0, 0, 0, 0.22))
	# piernas
	draw_rect(Rect2(-2, -44 + bob, 32, 9), SKIN)
	draw_rect(Rect2(24, -44 + bob, 9, 42), SKIN)
	draw_rect(Rect2(21, -7, 20, 8), SHOE)
	# falda y torso
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -46 + bob), Vector2(16, -46 + bob), Vector2(24, -34), Vector2(-20, -34)]), DRESS)
	draw_rect(Rect2(-12, -72 + bob, 24, 30), CARDI)
	# coletas
	draw_circle(Vector2(-12, -84 + bob), 8.0, HAIR)
	draw_line(Vector2(-12, -80 + bob), Vector2(-17, -56 + bob), HAIR, 9.0)
	draw_circle(Vector2(-12, -90 + bob), 4.0, Color(0.85, 0.45, 0.75))
	# cabeza
	draw_circle(Vector2(-3, -88 + bob), 17.5, HAIR)
	draw_circle(Vector2(2, -86 + bob), 15.0, SKIN)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -92 + bob), Vector2(-6, -104 + bob), Vector2(8, -104 + bob),
		Vector2(17, -94 + bob), Vector2(8, -96 + bob), Vector2(0, -92 + bob)]), HAIR)
	var open := 1.0 - (1.0 if _blink > 0.0 else 0.0)
	draw_circle(Vector2(9, -86 + bob), 2.8 * maxf(open, 0.2), Color(0.15, 0.08, 0.06))
	draw_circle(Vector2(9.8, -87 + bob), 0.9, Color.WHITE)
	draw_circle(Vector2(12, -80 + bob), 3.4, Color(1.0, 0.55, 0.55, 0.4))
	draw_arc(Vector2(10, -81 + bob), 3.6 + smile * 1.4, 0.3, 2.7, 8, Color(0.6, 0.25, 0.25), 1.4)
	# libro sobre las piernas
	var glow := book_glow
	if glow > 0.0:
		for i in 6:
			draw_circle(Vector2(34, -52), 18.0 + float(i) * 15.0 * (0.6 + glow), Color(1.0, 0.9, 0.55, 0.05 * glow * float(6 - i)))
	draw_colored_polygon(PackedVector2Array([Vector2(18, -50), Vector2(34, -60), Vector2(52, -52), Vector2(34, -44)]), Color(0.38, 0.16, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(20, -52), Vector2(34, -60), Vector2(34, -48)]), Color(0.99, 0.95, 0.82).lerp(Color(1, 1, 0.7), glow))
	draw_colored_polygon(PackedVector2Array([Vector2(34, -60), Vector2(50, -52), Vector2(34, -48)]), Color(0.96, 0.92, 0.78).lerp(Color(1, 1, 0.7), glow))
	if glow > 0.2:
		for i in 5:
			var a := _t * 1.5 + float(i) * 1.2
			draw_circle(Vector2(34, -56) + Vector2(cos(a) * (14.0 + float(i) * 6.0), -fmod(_t * 28.0 + float(i) * 17.0, 60.0)), 2.0, Color(1, 0.95, 0.6, glow))
	# brazo
	var hand := Vector2(26, -56 + bob)
	if pointing:
		hand = Vector2(40, -72 + bob + sin(_t * 4.0) * 1.2)
	draw_line(Vector2(2, -66 + bob), Vector2(14, -52 + bob), CARDI, 7.0)
	draw_line(Vector2(14, -52 + bob), hand, SKIN, 5.5)
	draw_circle(hand, 3.8, SKIN)
	if pointing:
		draw_line(hand, hand + Vector2(10, 12), SKIN, 3.0)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
