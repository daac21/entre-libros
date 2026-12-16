extends Node2D
## Decorado PROVISIONAL de la biblioteca + colisiones (piso, paredes, plataformas).
## Una sola fuente de verdad: SOLIDS define lo que se ve y lo que se pisa.

const W := 2800.0
const H := 720.0
const FLOOR_Y := 640.0

const SOLIDS := [
	{"rect": Rect2(900, 550, 170, 90), "kind": "stack"},
	{"rect": Rect2(1330, 550, 320, 18), "kind": "table"},
	{"rect": Rect2(1560, 460, 230, 16), "kind": "shelf"},
]
const BOOK_COLORS := [
	Color(0.55, 0.15, 0.18), Color(0.20, 0.30, 0.50), Color(0.25, 0.45, 0.30),
	Color(0.45, 0.30, 0.60), Color(0.70, 0.50, 0.20), Color(0.40, 0.25, 0.15),
	Color(0.60, 0.35, 0.35),
]
const LAMPS := [300.0, 820.0, 1420.0, 2020.0, 2560.0]
const WINDOWS := [620.0, 1260.0, 2180.0]


func _ready() -> void:
	_add_solid(Rect2(0, FLOOR_Y, W, 120), false)
	_add_solid(Rect2(-60, -200, 60, H + 400), false)
	_add_solid(Rect2(W, -200, 60, H + 400), false)
	for s in SOLIDS:
		_add_solid(s["rect"], s["kind"] != "stack")
	_add_dust()


func _add_solid(r: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	shape.shape = rs
	shape.position = r.position + r.size / 2.0
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)


func _add_dust() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(W / 2.0, H / 2.0)
	p.amount = 70
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(W / 2.0, H / 2.0)
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 10.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(1.0, 0.9, 0.6, 0.35)
	add_child(p)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	# pared
	for i in 12:
		var k := float(i) / 11.0
		draw_rect(Rect2(0, i * 60.0, W, 60.0), Color(0.12, 0.08, 0.07).lerp(Color(0.22, 0.14, 0.10), k))
	# estanterías de fondo
	var x := 0.0
	while x < W:
		_shelf_unit(rng, Rect2(x + 16.0, 50.0, 288.0, 580.0), 0.6)
		x += 320.0
	for wx in WINDOWS:
		_window(wx)
	for lx in LAMPS:
		_lamp(lx)
	_floor()
	for s in SOLIDS:
		match s["kind"]:
			"stack": _stack(rng, s["rect"])
			"table": _table(s["rect"])
			"shelf": _shelf(s["rect"])


func _shelf_unit(rng: RandomNumberGenerator, r: Rect2, dark: float) -> void:
	draw_rect(r, Color(0.30, 0.18, 0.10).darkened(1.0 - dark))
	var rows := 5
	var row_h := r.size.y / float(rows)
	for row in rows:
		var plank_y := r.position.y + float(row + 1) * row_h - 8.0
		var bx := r.position.x + 8.0
		while bx < r.end.x - 24.0:
			if rng.randf() < 0.06:
				bx += 14.0
				continue
			var bw := rng.randf_range(10.0, 22.0)
			var bh := rng.randf_range(row_h * 0.5, row_h * 0.8)
			var col: Color = BOOK_COLORS[rng.randi() % BOOK_COLORS.size()]
			draw_rect(Rect2(bx, plank_y - bh, bw, bh), col.darkened(1.0 - dark))
			draw_line(Vector2(bx + 2, plank_y - bh + 6), Vector2(bx + bw - 2, plank_y - bh + 6), Color(1, 0.9, 0.6, 0.25 * dark), 2.0)
			bx += bw + 1.0
		draw_rect(Rect2(r.position.x, plank_y, r.size.x, 8.0), Color(0.40, 0.25, 0.14).darkened(1.0 - dark))


func _window(wx: float) -> void:
	draw_circle(Vector2(wx, 110), 55.0, Color(0.22, 0.30, 0.50))
	draw_rect(Rect2(wx - 55, 110, 110, 240), Color(0.22, 0.30, 0.50))
	draw_circle(Vector2(wx + 15, 150), 18.0, Color(0.85, 0.9, 1.0, 0.55))  # luna
	var frame := Color(0.12, 0.08, 0.06)
	draw_arc(Vector2(wx, 110), 55.0, PI, TAU, 24, frame, 8.0)
	draw_rect(Rect2(wx - 59, 110, 8, 244), frame)
	draw_rect(Rect2(wx + 51, 110, 8, 244), frame)
	draw_rect(Rect2(wx - 59, 346, 118, 10), frame)
	draw_line(Vector2(wx, 55), Vector2(wx, 350), frame, 5.0)
	draw_line(Vector2(wx - 55, 200), Vector2(wx + 55, 200), frame, 5.0)
	draw_line(Vector2(wx - 55, 280), Vector2(wx + 55, 280), frame, 5.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(wx - 50, 350), Vector2(wx + 50, 350),
		Vector2(wx + 330, FLOOR_Y), Vector2(wx + 130, FLOOR_Y)]), Color(0.6, 0.7, 1.0, 0.07))


func _lamp(lx: float) -> void:
	draw_line(Vector2(lx, 0), Vector2(lx, 100), Color(0.1, 0.07, 0.05), 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 12, 92), Vector2(lx + 12, 92), Vector2(lx + 28, 122), Vector2(lx - 28, 122)]), Color(0.72, 0.5, 0.2))
	var radii := [150.0, 110.0, 70.0, 40.0]
	var alphas := [0.04, 0.06, 0.09, 0.22]
	for i in radii.size():
		draw_circle(Vector2(lx, 126), radii[i], Color(1.0, 0.78, 0.4, alphas[i]))
	draw_colored_polygon(_ellipse(Vector2(lx, FLOOR_Y), 170.0, 14.0), Color(1.0, 0.8, 0.4, 0.10))


func _floor() -> void:
	draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), Color(0.20, 0.12, 0.08))
	draw_line(Vector2(0, FLOOR_Y), Vector2(W, FLOOR_Y), Color(0.38, 0.24, 0.15), 4.0)
	var px := 0.0
	while px < W:
		draw_line(Vector2(px, FLOOR_Y), Vector2(px - 30.0, H), Color(0.12, 0.07, 0.05), 2.0)
		px += 90.0
	draw_rect(Rect2(1050, FLOOR_Y - 3, 800, 9), Color(0.35, 0.15, 0.38))
	draw_rect(Rect2(1060, FLOOR_Y - 1, 780, 3), Color(0.85, 0.7, 0.3, 0.7))


func _stack(rng: RandomNumberGenerator, r: Rect2) -> void:
	var layer_h := r.size.y / 5.0
	for i in 5:
		var off := rng.randf_range(0.0, 22.0)
		var lw := r.size.x - rng.randf_range(0.0, 22.0)
		var y := r.end.y - float(i + 1) * layer_h
		var col: Color = BOOK_COLORS[rng.randi() % BOOK_COLORS.size()]
		draw_rect(Rect2(r.position.x + off * 0.5, y, lw, layer_h), col)
		draw_rect(Rect2(r.position.x + off * 0.5, y + layer_h * 0.5 - 1.0, lw, 3.0), Color(1, 0.92, 0.7, 0.55))
		draw_line(Vector2(r.position.x + off * 0.5, y), Vector2(r.position.x + off * 0.5 + lw, y), Color(0, 0, 0, 0.3), 1.5)


func _table(r: Rect2) -> void:
	var wood := Color(0.45, 0.28, 0.15)
	draw_rect(Rect2(r.position.x + 24, r.end.y, 14, FLOOR_Y - r.end.y), wood.darkened(0.3))
	draw_rect(Rect2(r.end.x - 38, r.end.y, 14, FLOOR_Y - r.end.y), wood.darkened(0.3))
	draw_rect(r, wood)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), wood.lightened(0.2))


func _shelf(r: Rect2) -> void:
	var wood := Color(0.42, 0.26, 0.14)
	draw_rect(r, wood)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), wood.lightened(0.2))
	draw_line(Vector2(r.position.x + 30, r.end.y), Vector2(r.position.x + 30, r.end.y + 30), wood.darkened(0.3), 6.0)
	draw_line(Vector2(r.end.x - 30, r.end.y), Vector2(r.end.x - 30, r.end.y + 30), wood.darkened(0.3), 6.0)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
