extends Node2D
## Candy PROVISIONAL dibujada con formas. Se reemplazará por arte final.

const BROWN := Color(0.55, 0.28, 0.12)
const CREAM := Color(0.96, 0.88, 0.72)
const EAR := Color(0.20, 0.10, 0.07)
const PURPLE := Color(0.47, 0.27, 0.68)

var _t := 0.0
var _walk := 0.0
var _vel := Vector2.ZERO
var _on_floor := true
var pose := "stand"   # "stand" | "lie"


func animate(delta: float, vel: Vector2, on_floor: bool, facing: int) -> void:
	scale.x = float(facing)
	_t += delta
	_vel = vel
	_on_floor = on_floor
	if on_floor and absf(vel.x) > 20.0:
		_walk += delta * 16.0
	queue_redraw()


func _draw() -> void:
	var moving := _on_floor and absf(_vel.x) > 20.0
	var bob := (-absf(sin(_walk)) * 3.0) if moving else (sin(_t * 2.5) * 0.8)
	var swing := (sin(_walk) * 9.0) if moving else 0.0
	var wag := sin(_t * (14.0 if moving else 6.0)) * 0.6

	if pose == "lie":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		moving = false
	draw_colored_polygon(_ellipse(Vector2.ZERO, 30.0, 5.0), Color(0, 0, 0, 0.25))
	# cola
	var tail_base := Vector2(-26, -36 + bob)
	var tail_tip := tail_base + Vector2(-14.0 * cos(wag), -16.0 - 6.0 * sin(wag))
	draw_line(tail_base, tail_tip, CREAM, 9.0)
	# patas traseras / delanteras
	draw_rect(Rect2(-22 - swing, -20, 11, 20), BROWN.darkened(0.15))
	draw_rect(Rect2(8 + swing, -20, 11, 20), BROWN.darkened(0.15))
	# cuerpo
	draw_colored_polygon(_ellipse(Vector2(0, -32 + bob), 30.0, 21.0), BROWN)
	draw_colored_polygon(_ellipse(Vector2(4, -26 + bob), 22.0, 12.0), CREAM)
	draw_rect(Rect2(-12 + swing, -20, 11, 20), CREAM)
	draw_rect(Rect2(16 - swing, -20, 11, 20), CREAM)
	# pañuelo morado
	draw_colored_polygon(PackedVector2Array([
		Vector2(12, -44 + bob), Vector2(30, -42 + bob), Vector2(22, -24 + bob)]), PURPLE)
	draw_circle(Vector2(22, -36 + bob), 2.6, Color(1, 1, 1, 0.9))
	# cabeza
	var head := Vector2(30, -52 + bob)
	draw_colored_polygon(_ellipse(head + Vector2(-8, -2), 11.0, 17.0, 14), EAR)  # oreja
	draw_circle(head, 17.0, CREAM)
	draw_colored_polygon(_ellipse(head + Vector2(-6, -6), 9.0, 10.0, 14), BROWN)  # mancha
	draw_colored_polygon(_ellipse(head + Vector2(11, 5), 9.0, 7.0, 14), CREAM.lightened(0.1))  # hocico
	draw_circle(head + Vector2(18, 2), 4.0, Color(0.08, 0.06, 0.06))  # nariz
	draw_circle(head + Vector2(6, -4), 3.4, Color(0.15, 0.08, 0.06))  # ojo
	draw_circle(head + Vector2(7, -5.2), 1.1, Color.WHITE)
	draw_colored_polygon(_ellipse(head + Vector2(-2, -12), 8.0, 13.0, 14), EAR)  # oreja frontal
	if moving:
		draw_colored_polygon(_ellipse(head + Vector2(14, 11), 3.5, 5.0, 10), Color(0.95, 0.45, 0.5))  # lengua


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
