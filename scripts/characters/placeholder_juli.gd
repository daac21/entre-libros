extends Node2D
## Juli PROVISIONAL dibujada con formas. Se reemplazará por arte final.
## Contrato con CharacterBase: animate(delta, velocity, on_floor, facing).

const HAIR := Color(0.33, 0.07, 0.17)
const SKIN := Color(0.93, 0.73, 0.60)
const SHIRT := Color(0.08, 0.08, 0.10)
const JEANS := Color(0.17, 0.29, 0.56)
const JEANS_DARK := Color(0.12, 0.21, 0.42)
const SHOE := Color(0.96, 0.96, 0.94)
const SHOE_TRIM := Color(0.12, 0.16, 0.38)
const BAG := Color(0.62, 0.50, 0.34)
const BELT := Color(0.30, 0.20, 0.12)
const EYE := Color(0.15, 0.08, 0.07)

var _t := 0.0
var _walk := 0.0
var _vel := Vector2.ZERO
var _on_floor := true
var pose := "stand"   # "stand" | "sit"


func animate(delta: float, vel: Vector2, on_floor: bool, facing: int) -> void:
	scale.x = float(facing)
	_t += delta
	_vel = vel
	_on_floor = on_floor
	if on_floor and absf(vel.x) > 20.0:
		_walk += delta * 11.0 * clampf(absf(vel.x) / 260.0, 0.3, 1.2)
	queue_redraw()


func _draw() -> void:
	var moving := _on_floor and absf(_vel.x) > 20.0
	var air := not _on_floor
	var bob := (-absf(sin(_walk)) * 3.0) if moving else (sin(_t * 2.0) * 1.2)
	var sway := -clampf(absf(_vel.x) / 260.0, 0.0, 1.0) * 8.0
	var swing := (sin(_walk) * 11.0) if moving else 0.0
	var front_x := swing
	var back_x := -swing
	var front_lift := (maxf(0.0, cos(_walk)) * 5.0) if moving else 0.0
	var back_lift := (maxf(0.0, -cos(_walk)) * 5.0) if moving else 0.0
	if air:
		front_x = 10.0
		back_x = -8.0
		front_lift = 10.0
		back_lift = 4.0

	var sitting := pose == "sit"
	if sitting:
		swing = 0.0
		moving = false
		air = false
		draw_set_transform(Vector2(0, -8))
	# sombra
	draw_colored_polygon(_ellipse(Vector2.ZERO, 26.0, 5.0), Color(0, 0, 0, 0.28))
	# mochila
	draw_rect(Rect2(-31, -72 + bob, 15, 34), BAG)
	draw_rect(Rect2(-31, -72 + bob, 15, 6), BAG.darkened(0.25))
	# cabello largo (detrás)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-22, -96 + bob), Vector2(-36 + sway, -60 + bob),
		Vector2(-34 + sway * 1.4, -34 + bob), Vector2(-16 + sway * 0.6, -38 + bob),
		Vector2(-10, -70 + bob)]), HAIR)
	# piernas
	if not sitting:
		_leg(back_x, back_lift, JEANS_DARK)
		_leg(front_x, front_lift, JEANS)
	# brazo trasero
	var arm_end_back := Vector2(14, -78 + bob) if air else Vector2(2 - swing * 0.6, -38 + bob)
	draw_line(Vector2(2, -62 + bob), arm_end_back, SKIN.darkened(0.12), 8.0)
	# torso
	draw_rect(Rect2(-17, -68 + bob, 34, 36), SHIRT)
	draw_rect(Rect2(-17, -36 + bob, 34, 4), BELT)
	draw_rect(Rect2(-17, -68 + bob, 34, 5), SHIRT.lightened(0.15))
	# brazo delantero
	var arm_end := Vector2(16, -80 + bob) if air else Vector2(4 + swing * 0.6, -38 + bob)
	draw_line(Vector2(4, -62 + bob), arm_end, SKIN, 8.0)
	draw_line(Vector2(4, -62 + bob), Vector2(4, -52 + bob), SHIRT, 11.0)
	draw_rect(Rect2(arm_end.x - 5, arm_end.y - 3, 10, 6), SHIRT)  # muñequera
	# cabeza
	draw_circle(Vector2(-4, -92 + bob), 26.0, HAIR)
	draw_circle(Vector2(0, -88 + bob), 24.0, SKIN)
	draw_circle(Vector2(10, -88 + bob), 3.6, EYE)
	draw_circle(Vector2(11.2, -89.4 + bob), 1.2, Color.WHITE)
	draw_circle(Vector2(16, -80 + bob), 4.0, Color(1.0, 0.5, 0.5, 0.35))
	draw_arc(Vector2(10, -82 + bob), 5.0, 0.3, 2.8, 8, Color(0.5, 0.2, 0.2), 1.6)
	draw_line(Vector2(5, -95 + bob), Vector2(16, -94 + bob), HAIR.darkened(0.2), 2.0)
	# fleco
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -92 + bob), Vector2(-18, -108 + bob), Vector2(0, -114 + bob),
		Vector2(20, -106 + bob), Vector2(26, -90 + bob), Vector2(16, -98 + bob),
		Vector2(4, -93 + bob), Vector2(-6, -100 + bob), Vector2(-16, -90 + bob)]), HAIR)
	if sitting:
		_draw_sit_legs()


func _draw_sit_legs() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -48, 42, 17), JEANS)                    # muslos
	draw_rect(Rect2(30, -48, 16, 46), JEANS)                    # pantorrillas
	draw_rect(Rect2(30, -16, 16, 5), JEANS.lightened(0.18))
	draw_rect(Rect2(28, -9, 26, 9), SHOE)
	draw_rect(Rect2(28, -3, 26, 3), SHOE_TRIM)


func _leg(x: float, lift: float, color: Color) -> void:
	draw_rect(Rect2(x - 8, -36, 16, 30 - lift), color)
	draw_rect(Rect2(x - 9, -14 - lift, 18, 5), color.lightened(0.18))
	draw_rect(Rect2(x - 8, -8 - lift, 24, 8), SHOE)
	draw_rect(Rect2(x - 8, -3 - lift, 24, 3), SHOE_TRIM)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
