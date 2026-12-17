extends Node2D
## Cámara de Candy (PROVISIONAL): cueva-biblioteca morada con un foso y páginas flotantes.

const W := 2300.0
const H := 720.0
const FLOOR_Y := 640.0
const GAP_X0 := 700.0
const GAP_X1 := 1100.0
const PAGES := [
	{"rect": Rect2(760, 570, 120, 12)},
	{"rect": Rect2(930, 540, 120, 12)},
]


func _ready() -> void:
	_add_solid(Rect2(0, FLOOR_Y, GAP_X0, 120), false)
	_add_solid(Rect2(GAP_X1, FLOOR_Y, W - GAP_X1, 120), false)
	_add_solid(Rect2(-60, -200, 60, H + 400), false)
	_add_solid(Rect2(W, -200, 60, H + 400), false)
	for p in PAGES:
		_add_solid(p["rect"], true)
	var d := CPUParticles2D.new()
	d.position = Vector2(W / 2.0, H / 2.0)
	d.amount = 60
	d.lifetime = 9.0
	d.preprocess = 9.0
	d.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	d.emission_rect_extents = Vector2(W / 2.0, H / 2.0)
	d.direction = Vector2(0, -1)
	d.spread = 180.0
	d.gravity = Vector2.ZERO
	d.initial_velocity_min = 3.0
	d.initial_velocity_max = 12.0
	d.scale_amount_min = 1.5
	d.scale_amount_max = 3.5
	d.color = Color(0.85, 0.7, 1.0, 0.4)
	add_child(d)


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


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7202026
	for i in 24:
		var k := float(i) / 23.0
		draw_rect(Rect2(0, i * 30.0, W, 31), Color(0.07, 0.04, 0.14).lerp(Color(0.2, 0.1, 0.3), k))
	# estalactitas
	var x := 0.0
	while x < W:
		var h := rng.randf_range(60.0, 190.0)
		var w := rng.randf_range(30.0, 60.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w * 0.5, h)]), Color(0.1, 0.06, 0.18))
		x += rng.randf_range(60.0, 150.0)
	# páginas flotantes
	for i in 50:
		var p := Vector2(rng.randf_range(0, W), rng.randf_range(80, 560))
		var a := rng.randf_range(-0.6, 0.6)
		var s := rng.randf_range(8.0, 18.0)
		var rot := Transform2D(a, p)
		var pts := PackedVector2Array([rot * Vector2(-s, -s * 1.3), rot * Vector2(s, -s * 1.2), rot * Vector2(s * 1.1, s * 1.3), rot * Vector2(-s * 0.9, s * 1.2)])
		draw_colored_polygon(pts, Color(0.95, 0.9, 0.78, rng.randf_range(0.25, 0.6)))
	# velas
	for cx in [350.0, 1250.0, 1500.0, 2150.0]:
		draw_rect(Rect2(cx - 6, FLOOR_Y - 40, 12, 40), Color(0.9, 0.85, 0.7))
		for i in 4:
			draw_circle(Vector2(cx, FLOOR_Y - 48), 50.0 - float(i) * 11.0, Color(1.0, 0.75, 0.4, 0.04 + 0.03 * float(i)))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 5, FLOOR_Y - 40), Vector2(cx + 5, FLOOR_Y - 40), Vector2(cx, FLOOR_Y - 60)]), Color(1.0, 0.85, 0.4))
	# suelo y foso
	_ground(0.0, GAP_X0)
	_ground(GAP_X1, W)
	draw_rect(Rect2(GAP_X0, FLOOR_Y, GAP_X1 - GAP_X0, H - FLOOR_Y), Color(0.03, 0.01, 0.07))
	for i in 12:
		draw_circle(Vector2(rng.randf_range(GAP_X0 + 10, GAP_X1 - 10), rng.randf_range(660, 715)), rng.randf_range(2.0, 4.0), Color(0.8, 0.6, 1.0, 0.4))
	# páginas-plataforma
	for p in PAGES:
		var r: Rect2 = p["rect"]
		draw_rect(r, Color(0.96, 0.92, 0.8))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), Color(1, 1, 1, 0.8))
		draw_line(Vector2(r.position.x + 12, r.position.y + 7), Vector2(r.end.x - 12, r.position.y + 7), Color(0.55, 0.4, 0.6, 0.6), 2.0)
	# círculo rúnico bajo la jaula
	var c := Vector2(1960, FLOOR_Y)
	for i in 4:
		draw_colored_polygon(_ellipse(c, 150.0 - float(i) * 28.0, 16.0 - float(i) * 3.0), Color(0.75, 0.5, 1.0, 0.08 + 0.05 * float(i)))


func _ground(x0: float, x1: float) -> void:
	draw_rect(Rect2(x0, FLOOR_Y, x1 - x0, H - FLOOR_Y), Color(0.12, 0.07, 0.2))
	draw_line(Vector2(x0, FLOOR_Y), Vector2(x1, FLOOR_Y), Color(0.45, 0.3, 0.65), 4.0)
	var x := x0
	while x < x1:
		draw_line(Vector2(x, FLOOR_Y), Vector2(x - 20.0, H), Color(0.07, 0.04, 0.12), 2.0)
		x += 110.0


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
