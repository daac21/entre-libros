extends Node2D
## Santuario Olvidado (PROVISIONAL): tres salas de piedra, arcos, antorchas y colisiones.
## Sala 1 (0-1900) Atrio de las sombras | Sala 2 (1900-3650) Murales | Sala 3 (3650-5400) Página final.

const W := 5400.0
const H := 720.0
const FLOOR_Y := 640.0
const ARCHES := [1900.0, 3650.0, 5150.0]
const TORCHES := [150.0, 650.0, 1250.0, 1750.0, 2150.0, 2950.0, 3450.0, 3950.0, 4500.0, 5000.0]
const SOLIDS := [
	{"rect": Rect2(760, 560, 150, 14), "kind": "ledge"},
	{"rect": Rect2(1380, 560, 150, 14), "kind": "ledge"},
]
const ROOM_TINTS := [Color(0.18, 0.16, 0.26), Color(0.22, 0.2, 0.3), Color(0.2, 0.22, 0.32)]
const ROOM_EDGES := [0.0, 1900.0, 3650.0, 5400.0]


func _ready() -> void:
	_add_solid(Rect2(0, FLOOR_Y, W, 120), false)
	_add_solid(Rect2(-60, -200, 60, H + 400), false)
	_add_solid(Rect2(W, -200, 60, H + 400), false)
	for s in SOLIDS:
		_add_solid(s["rect"], true)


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
	rng.seed = 5402026
	for room in 3:
		_room_wall(rng, ROOM_EDGES[room], ROOM_EDGES[room + 1], ROOM_TINTS[room])
	for ax in ARCHES:
		_arch(ax)
	for tx in TORCHES:
		_torch(tx)
	_floor()
	for s in SOLIDS:
		var r: Rect2 = s["rect"]
		draw_rect(r, Color(0.36, 0.36, 0.44))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), Color(0.55, 0.55, 0.64))
		draw_line(Vector2(r.position.x + 20, r.end.y), Vector2(r.position.x + 20, r.end.y + 26), Color(0.25, 0.25, 0.32), 5.0)
		draw_line(Vector2(r.end.x - 20, r.end.y), Vector2(r.end.x - 20, r.end.y + 26), Color(0.25, 0.25, 0.32), 5.0)
	_chamber_door(5300.0)


func _room_wall(rng: RandomNumberGenerator, x0: float, x1: float, tint: Color) -> void:
	draw_rect(Rect2(x0, 0, x1 - x0, FLOOR_Y), tint)
	var row := 0
	var y := 0.0
	while y < FLOOR_Y:
		var off := 45.0 if row % 2 == 1 else 0.0
		var x := x0 - off
		while x < x1:
			var shade := rng.randf_range(-0.04, 0.04)
			draw_rect(Rect2(maxf(x, x0), y, minf(90.0, x1 - maxf(x, x0)) - 2.0, 38.0), Color(tint.r + shade, tint.g + shade, tint.b + shade))
			x += 90.0
		y += 40.0
		row += 1
	# columnas
	var cx := x0 + 150.0
	while cx < x1 - 100.0:
		draw_rect(Rect2(cx - 22, 0, 44, FLOOR_Y), tint.lightened(0.12))
		draw_rect(Rect2(cx - 30, 0, 60, 24), tint.lightened(0.2))
		draw_rect(Rect2(cx - 30, FLOOR_Y - 24, 60, 24), tint.lightened(0.2))
		cx += 520.0


func _arch(x: float) -> void:
	var stone := Color(0.3, 0.3, 0.4)
	draw_rect(Rect2(x - 56, 0, 30, FLOOR_Y), stone)
	draw_rect(Rect2(x + 26, 0, 30, FLOOR_Y), stone)
	draw_rect(Rect2(x - 56, 0, 112, 120), stone.darkened(0.1))
	draw_rect(Rect2(x - 62, 112, 124, 14), stone.lightened(0.15))


func _torch(x: float) -> void:
	draw_rect(Rect2(x - 4, 250, 8, 40), Color(0.25, 0.18, 0.12))
	for i in 4:
		draw_circle(Vector2(x, 236), 56.0 - float(i) * 12.0, Color(1.0, 0.7, 0.3, 0.04 + 0.03 * float(i)))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, 250), Vector2(x + 9, 250), Vector2(x, 216)]), Color(1.0, 0.75, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 250), Vector2(x + 4, 250), Vector2(x, 232)]), Color(1.0, 0.95, 0.7))


func _floor() -> void:
	draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), Color(0.14, 0.13, 0.19))
	draw_line(Vector2(0, FLOOR_Y), Vector2(W, FLOOR_Y), Color(0.4, 0.4, 0.5), 4.0)
	var x := 0.0
	while x < W:
		draw_line(Vector2(x, FLOOR_Y), Vector2(x - 20.0, H), Color(0.08, 0.08, 0.12), 2.0)
		x += 110.0


func _chamber_door(x: float) -> void:
	var stone := Color(0.26, 0.26, 0.34)
	draw_rect(Rect2(x - 70, FLOOR_Y - 280, 140, 280), Color(0.08, 0.05, 0.14))
	draw_circle(Vector2(x, FLOOR_Y - 280), 70.0, Color(0.08, 0.05, 0.14))
	draw_arc(Vector2(x, FLOOR_Y - 280), 70.0, PI, TAU, 28, stone.lightened(0.15), 14.0)
	draw_rect(Rect2(x - 84, FLOOR_Y - 280, 14, 280), stone)
	draw_rect(Rect2(x + 70, FLOOR_Y - 280, 14, 280), stone)
	# huellita de Candy
	var p := Vector2(x, FLOOR_Y - 150)
	var c := Color(0.75, 0.5, 1.0)
	for i in 4:
		draw_circle(p, 70.0 - float(i) * 14.0, Color(c.r, c.g, c.b, 0.05 + 0.03 * float(i)))
	draw_colored_polygon(_ellipse(p + Vector2(0, 8), 16.0, 12.0, 14), c)
	for off in [Vector2(-18, -8), Vector2(-7, -20), Vector2(7, -20), Vector2(18, -8)]:
		draw_circle(p + off, 6.0, c)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
