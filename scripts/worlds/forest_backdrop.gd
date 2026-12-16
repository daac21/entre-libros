extends Node2D
## Capas de fondo del bosque (parallax). kind: "sky" | "far" | "mid".
@export var kind := "sky"


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	match kind:
		"sky": _sky(rng)
		"far": _far(rng)
		"mid": _mid(rng)


func _sky(rng: RandomNumberGenerator) -> void:
	for i in 24:
		var k := float(i) / 23.0
		draw_rect(Rect2(-200, i * 30.0, 2800, 31), Color(0.02, 0.06, 0.12).lerp(Color(0.05, 0.22, 0.22), k))
	for i in 90:
		draw_circle(Vector2(rng.randf_range(-100, 2500), rng.randf_range(0, 380)), rng.randf_range(0.8, 1.8), Color(1, 1, 0.9, rng.randf_range(0.3, 0.9)))
	var moon := Vector2(1020, 120)
	for i in 5:
		draw_circle(moon, 150.0 - float(i) * 25.0, Color(0.8, 0.95, 1.0, 0.03 + float(i) * 0.01))
	draw_circle(moon, 46.0, Color(0.93, 0.97, 1.0))
	draw_circle(moon + Vector2(12, -6), 40.0, Color(0.88, 0.94, 0.98))


func _far(rng: RandomNumberGenerator) -> void:
	var pts := PackedVector2Array([Vector2(-200, 720)])
	var x := -200.0
	while x < 3600.0:
		pts.append(Vector2(x, 430.0 + sin(x * 0.004) * 50.0 + rng.randf_range(-12.0, 12.0)))
		x += 60.0
	pts.append(Vector2(3600, 720))
	draw_colored_polygon(pts, Color(0.03, 0.13, 0.15))
	x = 0.0
	while x < 3400.0:
		var w := rng.randf_range(60.0, 90.0)
		draw_rect(Rect2(x, 120, w, 600), Color(0.03, 0.11, 0.13, 0.9))
		draw_circle(Vector2(x + w * 0.5, 120), rng.randf_range(100.0, 150.0), Color(0.03, 0.14, 0.15, 0.9))
		x += rng.randf_range(300.0, 440.0)


func _mid(rng: RandomNumberGenerator) -> void:
	var x := 0.0
	while x < 4800.0:
		var w := rng.randf_range(50.0, 80.0)
		draw_rect(Rect2(x, 90, w, 640), Color(0.05, 0.17, 0.16))
		draw_circle(Vector2(x + w * 0.5, 100), rng.randf_range(80.0, 120.0), Color(0.05, 0.20, 0.17))
		for i in 6:
			var hx := x + rng.randf_range(-70.0, 70.0)
			var hy := rng.randf_range(150.0, 260.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(hx - 5, hy), Vector2(hx + 5, hy - 1), Vector2(hx + 6, hy + 14), Vector2(hx - 4, hy + 15)]), Color(0.9, 0.88, 0.7, 0.35))
		x += rng.randf_range(230.0, 340.0)
	for i in 6:
		draw_rect(Rect2(0, 470.0 + float(i) * 26.0, 4800, 26), Color(0.4, 0.85, 0.85, 0.025))
	for i in 60:
		var p := Vector2(rng.randf_range(0, 4800), rng.randf_range(300, 620))
		draw_circle(p, 6.0, Color(1.0, 0.95, 0.5, 0.08))
		draw_circle(p, 1.8, Color(1.0, 0.95, 0.6, 0.8))
