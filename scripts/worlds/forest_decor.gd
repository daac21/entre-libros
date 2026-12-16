extends Node2D
## Bosque de las Páginas Perdidas (PROVISIONAL): suelo, árboles, flores, plataformas
## y colisiones. SOLIDS/GROUND son la fuente de verdad de lo que se pisa.

const W := 4800.0
const H := 720.0
const FLOOR_Y := 640.0
const GAP_X0 := 2300.0   # río (agujero): de GAP_X0 a GAP_X1
const GAP_X1 := 2900.0
const WATER_Y := 600.0

# kind: "mush" (hongo, una vía) | "log" | "stone" | "root" (una vía) | "block"
const SOLIDS := [
	{"rect": Rect2(640, 560, 160, 14), "kind": "mush"},
	{"rect": Rect2(1000, 480, 160, 14), "kind": "mush"},
	{"rect": Rect2(1380, 560, 160, 14), "kind": "mush"},
	{"rect": Rect2(1700, 570, 170, 70), "kind": "log"},
	{"rect": Rect2(2400, 585, 120, 55), "kind": "stone"},
	{"rect": Rect2(2590, 525, 120, 40), "kind": "stone"},
	{"rect": Rect2(2770, 590, 80, 50), "kind": "stone"},
	{"rect": Rect2(3250, 555, 150, 14), "kind": "root"},
	{"rect": Rect2(3480, 470, 160, 14), "kind": "root"},
	{"rect": Rect2(3760, 555, 140, 14), "kind": "root"},
	{"rect": Rect2(4000, 570, 110, 70), "kind": "block"},
]
const TREES := [150.0, 520.0, 930.0, 1300.0, 1830.0, 2080.0, 3080.0, 3420.0, 3960.0, 4300.0]
const STONE_X := 900.0
const SIGN_X := 2150.0
const GATE_X := 4560.0
const GLOW := [Color(0.35, 0.95, 0.9), Color(0.75, 0.5, 1.0), Color(1.0, 0.6, 0.8)]


func _ready() -> void:
	_add_solid(Rect2(0, FLOOR_Y, GAP_X0, 120), false)
	_add_solid(Rect2(GAP_X1, FLOOR_Y, W - GAP_X1, 120), false)
	_add_solid(Rect2(-60, -200, 60, H + 400), false)
	_add_solid(Rect2(W, -200, 60, H + 400), false)
	for s in SOLIDS:
		_add_solid(s["rect"], s["kind"] == "mush" or s["kind"] == "root")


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
	rng.seed = 7312026
	for tx in TREES:
		_tree(rng, tx)
	_ground(rng, 0.0, GAP_X0)
	_ground(rng, GAP_X1, W)
	_bridge_stubs()
	_paw_trail()
	_flowers(rng)
	for s in SOLIDS:
		match s["kind"]:
			"mush": _mushroom(rng, s["rect"])
			"log": _log(s["rect"])
			"stone": _stone(rng, s["rect"])
			"root": _root(s["rect"])
			"block": _block(s["rect"])
	_carved_stone(STONE_X)
	_sign(SIGN_X)
	_gate(GATE_X)


# ---------- Árboles ----------

func _tree(rng: RandomNumberGenerator, x: float) -> void:
	var w := rng.randf_range(70.0, 100.0)
	var bark := Color(0.16, 0.10, 0.09)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - w * 0.5 - 22, FLOOR_Y), Vector2(x - w * 0.5, FLOOR_Y - 40),
		Vector2(x - w * 0.38, 420), Vector2(x - w * 0.3, 120),
		Vector2(x + w * 0.3, 120), Vector2(x + w * 0.38, 420),
		Vector2(x + w * 0.5, FLOOR_Y - 40), Vector2(x + w * 0.5 + 22, FLOOR_Y)]), bark)
	for i in 4:
		var bx := x + rng.randf_range(-w * 0.3, w * 0.3)
		draw_line(Vector2(bx, rng.randf_range(160, 260)), Vector2(bx + rng.randf_range(-6, 6), rng.randf_range(480, 600)), bark.darkened(0.4), 3.0)
	# copa
	for i in 9:
		var cx := x + rng.randf_range(-150.0, 150.0)
		var cy := rng.randf_range(40.0, 170.0)
		var r := rng.randf_range(80.0, 130.0)
		var g := rng.randf_range(0.17, 0.28)
		draw_circle(Vector2(cx, cy), r, Color(0.04, g, 0.16, 0.96))
	for i in 3:
		draw_circle(Vector2(x + rng.randf_range(-120, 120), rng.randf_range(60, 150)), 60.0, Color(0.3, 0.9, 0.85, 0.07))
	# hojas-página colgando
	for i in 10:
		var hx := x + rng.randf_range(-140.0, 140.0)
		var hy := rng.randf_range(150.0, 230.0)
		var len := rng.randf_range(30.0, 110.0)
		draw_line(Vector2(hx, hy), Vector2(hx, hy + len), Color(0.8, 0.75, 0.6, 0.35), 1.5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(hx - 7, hy + len), Vector2(hx + 7, hy + len - 2),
			Vector2(hx + 8, hy + len + 18), Vector2(hx - 6, hy + len + 20)]), Color(0.95, 0.9, 0.75, 0.75))


# ---------- Suelo ----------

func _ground(rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	draw_rect(Rect2(x0, FLOOR_Y, x1 - x0, H - FLOOR_Y), Color(0.09, 0.07, 0.07))
	draw_rect(Rect2(x0, FLOOR_Y - 6, x1 - x0, 14), Color(0.11, 0.34, 0.22))
	var x := x0
	while x < x1:
		var h := rng.randf_range(8.0, 22.0)
		var shade := rng.randf_range(0.28, 0.5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, FLOOR_Y - 4), Vector2(x + 4, FLOOR_Y - 4 - h), Vector2(x + 9, FLOOR_Y - 4)]), Color(0.1, shade, 0.2))
		x += rng.randf_range(9.0, 18.0)
	for i in int((x1 - x0) / 140.0):
		var rx := rng.randf_range(x0 + 20, x1 - 20)
		draw_circle(Vector2(rx, rng.randf_range(670.0, 710.0)), rng.randf_range(4.0, 9.0), Color(0.16, 0.13, 0.12))


func _bridge_stubs() -> void:
	var wood := Color(0.36, 0.22, 0.12)
	for i in 4:
		draw_rect(Rect2(GAP_X0 - 90.0 + float(i) * 24.0, FLOOR_Y - 12, 21, 8), wood.lightened(0.05 * float(i % 2)))
	draw_rect(Rect2(GAP_X0 - 94, FLOOR_Y - 60, 10, 52), wood.darkened(0.2))
	draw_line(Vector2(GAP_X0 - 90, FLOOR_Y - 56), Vector2(GAP_X0 - 20, FLOOR_Y - 20), Color(0.6, 0.5, 0.3, 0.8), 2.0)
	draw_rect(Rect2(GAP_X1 + 8, FLOOR_Y - 12, 21, 8), wood)
	draw_rect(Rect2(GAP_X1 + 34, FLOOR_Y - 12, 21, 8), wood.darkened(0.1))
	draw_rect(Rect2(GAP_X1 + 70, FLOOR_Y - 70, 10, 62), wood.darkened(0.2))
	draw_line(Vector2(GAP_X1 + 75, FLOOR_Y - 66), Vector2(GAP_X1 + 20, FLOOR_Y - 14), Color(0.6, 0.5, 0.3, 0.8), 2.0)


# ---------- Huellas de Candy ----------

func _paw_trail() -> void:
	var x := 420.0
	var i := 0
	while x < GAP_X0 - 120.0:
		_paw(Vector2(x, 596.0 - float(i % 2) * 10.0), 1.0)
		x += 170.0
		i += 1


func _paw(p: Vector2, s: float) -> void:
	var c := Color(0.7, 0.45, 1.0)
	draw_circle(p, 22.0 * s, Color(c.r, c.g, c.b, 0.10))
	draw_circle(p, 12.0 * s, Color(c.r, c.g, c.b, 0.16))
	draw_colored_polygon(_ellipse(p + Vector2(0, 3) * s, 6.5 * s, 5.0 * s, 12), Color(c.r, c.g, c.b, 0.9))
	for off in [Vector2(-8, -5), Vector2(-3, -10), Vector2(3, -10), Vector2(8, -5)]:
		draw_circle(p + off * s, 2.6 * s, Color(c.r, c.g, c.b, 0.9))


# ---------- Flores y hongos ----------

func _flowers(rng: RandomNumberGenerator) -> void:
	for i in 70:
		var x := rng.randf_range(30.0, W - 30.0)
		if x > GAP_X0 - 30.0 and x < GAP_X1 + 30.0:
			continue
		var h := rng.randf_range(14.0, 34.0)
		var col: Color = GLOW[rng.randi() % GLOW.size()]
		draw_line(Vector2(x, FLOOR_Y - 2), Vector2(x, FLOOR_Y - h), Color(0.1, 0.4, 0.25), 2.0)
		draw_circle(Vector2(x, FLOOR_Y - h), 16.0, Color(col.r, col.g, col.b, 0.10))
		draw_circle(Vector2(x, FLOOR_Y - h), 5.0, col)
		draw_circle(Vector2(x, FLOOR_Y - h), 2.0, Color(1, 1, 1, 0.85))


func _mushroom(rng: RandomNumberGenerator, r: Rect2) -> void:
	var col: Color = GLOW[rng.randi() % 2]
	var cx := r.position.x + r.size.x * 0.5
	draw_rect(Rect2(cx - 10, r.position.y + 8, 20, FLOOR_Y - r.position.y - 8), Color(0.85, 0.8, 0.7))
	draw_circle(Vector2(cx, r.position.y - 6), r.size.x * 0.75, Color(col.r, col.g, col.b, 0.06))
	draw_colored_polygon(_ellipse(Vector2(cx, r.position.y + 12), r.size.x * 0.5, 30.0, 24), col.darkened(0.45))
	draw_colored_polygon(_ellipse(Vector2(cx, r.position.y + 8), r.size.x * 0.5, 22.0, 24), col.darkened(0.25))
	draw_rect(Rect2(r.position.x, r.position.y + 8, r.size.x, 4), col.lightened(0.2))
	for i in 4:
		draw_circle(Vector2(r.position.x + 24.0 + float(i) * 36.0, r.position.y + 6.0 + float(i % 2) * 5.0), 4.0, Color(1, 1, 1, 0.7))


func _log(r: Rect2) -> void:
	draw_rect(r, Color(0.30, 0.18, 0.10))
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 8), Color(0.12, 0.38, 0.2))
	for i in 3:
		draw_line(Vector2(r.position.x + 12, r.position.y + 20 + float(i) * 18), Vector2(r.end.x - 12, r.position.y + 20 + float(i) * 18), Color(0.2, 0.12, 0.07), 2.0)
	draw_colored_polygon(_ellipse(Vector2(r.end.x, r.position.y + r.size.y * 0.5), 14.0, r.size.y * 0.5, 14), Color(0.55, 0.38, 0.22))
	draw_arc(Vector2(r.end.x, r.position.y + r.size.y * 0.5), 8.0, 0, TAU, 12, Color(0.35, 0.22, 0.12), 2.0)


func _stone(rng: RandomNumberGenerator, r: Rect2) -> void:
	var col := Color(0.30, 0.36, 0.42)
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x - 4, r.end.y + 12), Vector2(r.position.x + 6, r.position.y + 6),
		Vector2(r.position.x + 24, r.position.y), Vector2(r.end.x - 24, r.position.y),
		Vector2(r.end.x - 6, r.position.y + 6), Vector2(r.end.x + 4, r.end.y + 12)]), col)
	draw_rect(Rect2(r.position.x + 20, r.position.y, r.size.x - 40, 5), col.lightened(0.3))
	draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.6), 5.0, Color(0.5, 0.9, 1.0, 0.7))


func _root(r: Rect2) -> void:
	var wood := Color(0.28, 0.17, 0.10)
	draw_colored_polygon(_ellipse(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 8), r.size.x * 0.5, 14.0, 20), wood)
	draw_rect(Rect2(r.position.x + 10, r.position.y, r.size.x - 20, 5), Color(0.14, 0.4, 0.24))
	draw_line(Vector2(r.position.x + 30, r.position.y + 14), Vector2(r.position.x + 20, r.position.y + 60), wood, 5.0)
	draw_line(Vector2(r.end.x - 30, r.position.y + 14), Vector2(r.end.x - 20, r.position.y + 50), wood, 5.0)


func _block(r: Rect2) -> void:
	var col := Color(0.32, 0.34, 0.38)
	draw_rect(r, col)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 6), col.lightened(0.25))
	draw_line(Vector2(r.position.x, r.position.y + 34), Vector2(r.end.x, r.position.y + 34), col.darkened(0.4), 2.0)
	draw_line(Vector2(r.position.x + 50, r.position.y + 6), Vector2(r.position.x + 50, r.position.y + 34), col.darkened(0.4), 2.0)
	draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 52), 6.0, Color(0.75, 0.5, 1.0, 0.8))


# ---------- Puntos de interés ----------

func _carved_stone(x: float) -> void:
	var col := Color(0.34, 0.37, 0.42)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 40, FLOOR_Y), Vector2(x - 34, FLOOR_Y - 70), Vector2(x - 14, FLOOR_Y - 104),
		Vector2(x + 18, FLOOR_Y - 100), Vector2(x + 38, FLOOR_Y - 60), Vector2(x + 44, FLOOR_Y)]), col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 34, FLOOR_Y - 70), Vector2(x - 14, FLOOR_Y - 104), Vector2(x + 18, FLOOR_Y - 100), Vector2(x, FLOOR_Y - 80)]), col.lightened(0.2))
	var g := Color(0.5, 0.95, 1.0, 0.9)
	draw_circle(Vector2(x, FLOOR_Y - 55), 34.0, Color(0.4, 0.9, 1.0, 0.10))
	# símbolo: libro abierto con tres líneas
	draw_line(Vector2(x - 18, FLOOR_Y - 62), Vector2(x, FLOOR_Y - 56), g, 2.5)
	draw_line(Vector2(x, FLOOR_Y - 56), Vector2(x + 18, FLOOR_Y - 62), g, 2.5)
	draw_line(Vector2(x - 18, FLOOR_Y - 62), Vector2(x - 18, FLOOR_Y - 42), g, 2.5)
	draw_line(Vector2(x + 18, FLOOR_Y - 62), Vector2(x + 18, FLOOR_Y - 42), g, 2.5)
	draw_line(Vector2(x - 18, FLOOR_Y - 42), Vector2(x, FLOOR_Y - 36), g, 2.5)
	draw_line(Vector2(x, FLOOR_Y - 36), Vector2(x + 18, FLOOR_Y - 42), g, 2.5)
	for i in 3:
		draw_line(Vector2(x - 8, FLOOR_Y - 26 + float(i) * 6), Vector2(x + 8, FLOOR_Y - 26 + float(i) * 6), g, 2.0)


func _sign(x: float) -> void:
	var wood := Color(0.40, 0.25, 0.13)
	draw_rect(Rect2(x - 5, FLOOR_Y - 90, 10, 90), wood.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 56, FLOOR_Y - 88), Vector2(x + 30, FLOOR_Y - 92), Vector2(x + 52, FLOOR_Y - 76),
		Vector2(x + 28, FLOOR_Y - 58), Vector2(x - 56, FLOOR_Y - 62)]), wood)
	draw_line(Vector2(x - 40, FLOOR_Y - 78), Vector2(x + 30, FLOOR_Y - 82), Color(0.9, 0.8, 0.55, 0.8), 3.0)
	draw_line(Vector2(x - 40, FLOOR_Y - 70), Vector2(x + 10, FLOOR_Y - 72), Color(0.9, 0.8, 0.55, 0.8), 3.0)
	draw_line(Vector2(x + 52, FLOOR_Y - 76), Vector2(x + 70, FLOOR_Y - 44), wood.darkened(0.3), 5.0)  # tabla rota


func _gate(x: float) -> void:
	var stone := Color(0.26, 0.28, 0.33)
	draw_rect(Rect2(x - 108, FLOOR_Y - 330, 44, 330), stone)
	draw_rect(Rect2(x + 64, FLOOR_Y - 330, 44, 330), stone)
	draw_rect(Rect2(x - 108, FLOOR_Y - 330, 5, 330), stone.lightened(0.2))
	draw_rect(Rect2(x + 64, FLOOR_Y - 330, 5, 330), stone.lightened(0.2))
	# puerta
	draw_rect(Rect2(x - 64, FLOOR_Y - 270, 128, 270), Color(0.07, 0.05, 0.12))
	draw_circle(Vector2(x, FLOOR_Y - 270), 64.0, Color(0.07, 0.05, 0.12))
	draw_arc(Vector2(x, FLOOR_Y - 270), 64.0, PI, TAU, 28, stone.lightened(0.1), 14.0)
	draw_rect(Rect2(x - 118, FLOOR_Y - 348, 236, 24), stone.darkened(0.1))
	# sello brillante
	var c := Vector2(x, FLOOR_Y - 150)
	for i in 5:
		draw_circle(c, 120.0 - float(i) * 20.0, Color(0.7, 0.45, 1.0, 0.03 + float(i) * 0.012))
	draw_arc(c, 52.0, 0, TAU, 32, Color(0.8, 0.55, 1.0, 0.95), 4.0)
	draw_arc(c, 36.0, 0, TAU, 28, Color(0.8, 0.55, 1.0, 0.7), 2.0)
	for i in 6:
		var a := TAU * float(i) / 6.0
		draw_line(c + Vector2(cos(a), sin(a)) * 36.0, c + Vector2(cos(a), sin(a)) * 52.0, Color(0.9, 0.7, 1.0), 3.0)
	draw_circle(c, 8.0, Color(1, 0.95, 1.0))


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
