extends Node2D
## Dibujos provisionales de objetos del santuario (lámpara, palanca, altar, sello, mural).
## kind: "lamp" | "lever" | "altar" | "barrier" | "mural" | "cage" | "hearts" | "paw"
## lit: lámpara encendida 0..1 | palanca jalada 0..1 | altar restaurado 0..1 | mural visto 0..1

var kind := ""
var lit := 0.0
var size := Vector2(60, 400)
var tint := Color(0.4, 0.4, 0.6)
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	match kind:
		"lamp": _lamp()
		"lever": _lever()
		"altar": _altar()
		"barrier": _barrier()
		"mural": _mural()
		"cage": _cage()
		"hearts": _hearts()
		"paw": _paw()


func _lamp() -> void:
	draw_line(Vector2(0, 0), Vector2(0, -118), Color(0.12, 0.1, 0.14), 6.0)
	draw_rect(Rect2(-16, -6, 32, 6), Color(0.18, 0.15, 0.2))
	var c := Vector2(0, -140)
	if lit > 0.01:
		for i in 6:
			draw_circle(c, 40.0 + float(i) * 34.0, Color(1.0, 0.8, 0.4, (0.05 + 0.02 * float(6 - i)) * lit))
	draw_rect(Rect2(-14, -158, 28, 36), Color(0.25, 0.2, 0.15))
	var flame := Color(1.0, 0.85, 0.4) if lit > 0.01 else Color(0.35, 0.5, 0.9)
	draw_circle(c, 9.0 + sin(_t * 8.0) * 1.2 * lit, flame)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -158), Vector2(18, -158), Vector2(0, -174)]), Color(0.3, 0.22, 0.14))


func _lever() -> void:
	draw_rect(Rect2(-36, -26, 72, 26), Color(0.3, 0.3, 0.36))
	draw_rect(Rect2(-36, -26, 72, 5), Color(0.5, 0.5, 0.58))
	var a := lerpf(-0.7, 0.7, lit)
	var tip := Vector2(sin(a) * 60.0, -26.0 - cos(a) * 60.0)
	draw_line(Vector2(0, -26), tip, Color(0.55, 0.4, 0.25), 9.0)
	draw_circle(tip, 11.0, Color(0.9, 0.25, 0.25) if lit < 0.5 else Color(0.4, 0.9, 0.5))
	draw_circle(Vector2(0, -26), 8.0, Color(0.2, 0.2, 0.25))


func _altar() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-70, 0), Vector2(70, 0), Vector2(50, -70), Vector2(-50, -70)]), Color(0.3, 0.3, 0.36))
	draw_rect(Rect2(-80, -84, 160, 16), Color(0.4, 0.4, 0.48))
	var c := Vector2(0, -150)
	if lit > 0.01:
		for i in 6:
			draw_circle(c, 40.0 + float(i) * 26.0, Color(1.0, 0.85, 0.5, (0.04 + 0.02 * float(6 - i)) * lit))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-60, -88), Vector2(0, -96), Vector2(0, -190), Vector2(-60, -182)]), Color(0.97, 0.93, 0.8))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -96), Vector2(60, -88), Vector2(60, -182), Vector2(0, -190)]), Color(0.94, 0.9, 0.76))
	for i in 4:
		var p := Vector2(-33.0 + float(i) * 22.0, -138.0)
		if lit > 0.5:
			draw_circle(p, 8.0, Color(0.55, 0.3, 0.8))
		else:
			draw_arc(p, 8.0, 0, TAU, 14, Color(0.4, 0.3, 0.5), 2.0)


func _barrier() -> void:
	var r := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	draw_rect(r, Color(0.45, 0.2, 0.75, 0.22 + 0.06 * sin(_t * 3.0)))
	for i in 6:
		var y := -size.y + float(i) * (size.y / 6.0) + fmod(_t * 30.0, size.y / 6.0)
		draw_line(Vector2(-size.x * 0.5, y), Vector2(size.x * 0.5, y), Color(0.8, 0.55, 1.0, 0.35), 2.0)
	draw_line(Vector2(-size.x * 0.5, -size.y), Vector2(-size.x * 0.5, 0), Color(0.85, 0.6, 1.0, 0.8), 3.0)
	draw_line(Vector2(size.x * 0.5, -size.y), Vector2(size.x * 0.5, 0), Color(0.85, 0.6, 1.0, 0.8), 3.0)
	var c := Vector2(0, -size.y * 0.5)
	draw_arc(c, 18.0, 0, TAU, 20, Color(0.9, 0.7, 1.0, 0.9), 3.0)
	draw_circle(c, 5.0, Color(1, 0.95, 1.0))


func _mural() -> void:
	var c := Vector2(0, -250)
	var panel := Rect2(-84, -370, 168, 240)
	draw_rect(Rect2(panel.position - Vector2(8, 8), panel.size + Vector2(16, 16)), Color(0.55, 0.42, 0.2) if lit < 0.5 else Color(1.0, 0.85, 0.4))
	draw_rect(panel, tint.darkened(0.55))
	draw_rect(Rect2(panel.position + Vector2(8, 8), panel.size - Vector2(16, 16)), tint.darkened(0.3))
	for i in 5:
		draw_circle(c, 80.0 - float(i) * 14.0, Color(tint.r, tint.g, tint.b, 0.12))
	if lit > 0.5:
		draw_circle(Vector2(0, -140), 5.0, Color(1.0, 0.9, 0.5))


func _cage() -> void:
	# lit: 0 = jaula intacta, 1 = disuelta
	var a := 1.0 - lit
	var h := 150.0
	for i in 5:
		draw_circle(Vector2(0, -70), 130.0 - float(i) * 22.0, Color(0.7, 0.4, 1.0, (0.015 + 0.008 * float(i)) * a))
	for i in 7:
		var x := -66.0 + float(i) * 22.0
		draw_rect(Rect2(x - 5, -h, 10, h), Color(0.97, 0.93, 0.8, 0.9 * a))
		draw_line(Vector2(x, -h + 10), Vector2(x, -10), Color(0.8, 0.6, 1.0, 0.6 * a), 2.0)
	draw_rect(Rect2(-76, -h - 8, 152, 10), Color(0.55, 0.4, 0.8, a))
	draw_rect(Rect2(-76, -6, 152, 8), Color(0.55, 0.4, 0.8, a))
	draw_circle(Vector2(0, -h - 3), 8.0, Color(1.0, 0.9, 0.5, a))


func _hearts() -> void:
	# lit: progreso 0..1 (suben y se desvanecen)
	for i in 7:
		var p := Vector2(sin(float(i) * 2.3) * 70.0, -80.0 - lit * 150.0 - float(i) * 14.0)
		_heart(p, 9.0 + float(i % 3) * 3.0, Color(1.0, 0.45, 0.6, clampf(1.4 - lit * 1.4, 0.0, 1.0)))


func _heart(p: Vector2, s: float, c: Color) -> void:
	draw_circle(p + Vector2(-s * 0.5, 0), s * 0.6, c)
	draw_circle(p + Vector2(s * 0.5, 0), s * 0.6, c)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-s * 1.05, s * 0.2), p + Vector2(s * 1.05, s * 0.2), p + Vector2(0, s * 1.4)]), c)


func _paw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 2.5)
	var c := Color(0.75, 0.5, 1.0)
	for i in 5:
		draw_circle(Vector2.ZERO, 90.0 - float(i) * 16.0, Color(c.r, c.g, c.b, 0.05 + 0.03 * float(i) + 0.03 * pulse))
	var pad := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pad.append(Vector2(0, 12) + Vector2(cos(a) * 26.0, sin(a) * 20.0))
	draw_colored_polygon(pad, c)
	for off in [Vector2(-34, -14), Vector2(-13, -34), Vector2(13, -34), Vector2(34, -14)]:
		draw_circle(off, 11.0, c)
