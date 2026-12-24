extends Control
## Casilla de inventario: fondo verde claro, icono dibujado por código, cantidad y borde de selección.

signal tapped(index: int)

const BG := Color(0.92, 0.97, 0.90)
const BG_EMPTY := Color(0.90, 0.96, 0.88, 0.55)
const EDGE := Color(0.64, 0.76, 0.62)
const FOREST := Color(0.12, 0.38, 0.22)
const BA := preload("res://scripts/world3d/block_atlas.gd")
## Objeto -> [mosaico de arriba, mosaico de los lados]: el icono es el mismo cubo texturizado del mundo.
const TILES := {
	"tronco": [BA.LOG_TOP, BA.LOG_SIDE], "tablon": [BA.PLANK, BA.PLANK], "piedra": [BA.STONE, BA.STONE],
	"tierra": [BA.DIRT, BA.DIRT], "ventana": [BA.GLASS, BA.GLASS], "vidrio_claro": [BA.GLASS, BA.GLASS],
	"mesa": [BA.TABLE_TOP, BA.TABLE_SIDE], "cofre": [BA.CHEST_TOP, BA.CHEST_SIDE], "cofre_doble": [BA.CHEST_TOP, BA.CHEST_SIDE],
	"puente": [BA.BRIDGE_TOP, BA.PLANK], "camino": [BA.COBBLE, BA.COBBLE], "arena": [BA.SAND, BA.SAND],
	"grava": [BA.GRAVEL, BA.GRAVEL], "hielo": [BA.ICE, BA.ICE], "arcilla": [BA.CLAY, BA.CLAY],
	"caja": [BA.CRATE, BA.CRATE], "barril": [BA.CRATE, BA.CRATE], "musgo": [BA.MOSS, BA.MOSS],
	"refrigerador": [BA.METAL, BA.FRIDGE_FRONT], "congelador": [BA.FREEZER_TOP, BA.FREEZER_FRONT],
	"horno": [BA.METAL, BA.OVEN_FRONT], "estufa": [BA.STOVE_TOP, BA.METAL], "mesa_prep": [BA.PREP_TOP, BA.TABLE_SIDE],
	"fundicion": [BA.STONE, BA.OVEN_FRONT], "yunque": [BA.METAL, BA.METAL], "estante": [BA.PLANK, BA.SHELF_FRONT],
	"cama": [BA.BLANKET, BA.PLANK], "puerta": [BA.DOOR, BA.DOOR],
	"carbon": [BA.COAL, BA.COAL], "cobre": [BA.COPPER, BA.COPPER], "hierro": [BA.IRON, BA.IRON], "oro": [BA.GOLD, BA.GOLD],
}
const INGOTS := ["lingote_hierro", "lingote_cobre", "lingote_oro"]

var index := 0
var item := ""
var count := 0
var shape := "chunk"
var color := Color(0.7, 0.8, 0.6)
var selected := false
var picked := false
var num := 0
var dur := -1.0
var badge := false
var instant := false
var _sb := StyleBoxFlat.new()
var _press := Vector2.ZERO
var _down := false


func _init() -> void:
	custom_minimum_size = Vector2(56, 56)
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sb.set_corner_radius_all(10)
	_sb.shadow_color = Color(0.1, 0.25, 0.12, 0.22)
	_sb.shadow_size = 3
	_sb.shadow_offset = Vector2(0, 2)
	_sb.anti_aliasing = true


func set_item(id: String, n: int, shp: String, col: Color) -> void:
	item = id
	count = n
	shape = shp
	color = col
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			if instant:
				accept_event()
				tapped.emit(index)
			else:
				_down = true
		elif _down:
			_down = false
			if event.position.distance_to(_press) < 14.0:
				tapped.emit(index)


func _draw() -> void:
	var r := Rect2(Vector2(3, 2), size - Vector2(6, 6))
	if picked:
		_sb.bg_color = Color(0.99, 0.97, 0.76)
		_sb.border_color = Color(0.80, 0.62, 0.20)
		_sb.set_border_width_all(4)
	elif selected:
		_sb.bg_color = BG
		_sb.border_color = FOREST
		_sb.set_border_width_all(4)
	else:
		_sb.bg_color = BG if item != "" else BG_EMPTY
		_sb.border_color = EDGE
		_sb.set_border_width_all(2)
	_sb.draw(get_canvas_item(), r)
	if item != "":
		_draw_icon()
		if dur >= 0.0:
			var bw := size.x - 20.0
			draw_rect(Rect2(Vector2(10, size.y - 9), Vector2(bw, 4)), Color(0.3, 0.4, 0.32, 0.45))
			draw_rect(Rect2(Vector2(10, size.y - 9), Vector2(bw * dur, 4)), Color(0.55, 0.85, 0.62).lerp(Color(1.0, 0.55, 0.65), 1.0 - dur))
		if badge:
			draw_circle(Vector2(size.x - 12, 13), 6.0, Color(0.45, 0.78, 0.55))
			draw_arc(Vector2(size.x - 12, 13), 6.0, 0.0, TAU, 12, Color(1, 1, 1), 1.5)
		if count > 1:
			var f := ThemeDB.fallback_font
			var txt := str(count)
			draw_string(f, Vector2(1, size.y - 6), txt, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 16, Color(1, 1, 1, 0.95))
			draw_string(f, Vector2(0, size.y - 7), txt, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 16, FOREST)
	if num > 0:
		draw_string(ThemeDB.fallback_font, Vector2(7, 15), str(num), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.35, 0.5, 0.38))


func _draw_icon() -> void:
	var c := size * 0.5 + Vector2(0, -3)
	var u := size.x * 0.27
	var dk := color.darkened(0.32)
	var lt := color.lightened(0.32)
	match shape:
		"tblock":
			var tl: Array = TILES.get(item, [BA.STONE, BA.STONE])
			var tex := BA.texture()
			var uu := u * 1.1
			var cc := c + Vector2(0, u * 0.05)
			var top := PackedVector2Array([cc + Vector2(0, -uu), cc + Vector2(uu * 0.95, -uu * 0.5), cc, cc + Vector2(-uu * 0.95, -uu * 0.5)])
			var lf := PackedVector2Array([cc + Vector2(-uu * 0.95, -uu * 0.5), cc, cc + Vector2(0, uu), cc + Vector2(-uu * 0.95, uu * 0.5)])
			var rt := PackedVector2Array([cc, cc + Vector2(uu * 0.95, -uu * 0.5), cc + Vector2(uu * 0.95, uu * 0.5), cc + Vector2(0, uu)])
			var ft := int(tl[0])
			var fs := int(tl[1])
			var ut := PackedVector2Array([BA.uv(ft, 0.0, 0.0), BA.uv(ft, 1.0, 0.0), BA.uv(ft, 1.0, 1.0), BA.uv(ft, 0.0, 1.0)])
			var us := PackedVector2Array([BA.uv(fs, 0.0, 0.0), BA.uv(fs, 1.0, 0.0), BA.uv(fs, 1.0, 1.0), BA.uv(fs, 0.0, 1.0)])
			var wc := PackedColorArray([Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1)])
			var lc := PackedColorArray([Color(0.78, 0.78, 0.78), Color(0.78, 0.78, 0.78), Color(0.78, 0.78, 0.78), Color(0.78, 0.78, 0.78)])
			var rc := PackedColorArray([Color(0.58, 0.58, 0.58), Color(0.58, 0.58, 0.58), Color(0.58, 0.58, 0.58), Color(0.58, 0.58, 0.58)])
			draw_colored_polygon(lf, Color(0.35, 0.35, 0.35, 0.5))
			draw_polygon(top, wc, ut, tex)
			draw_polygon(lf, lc, us, tex)
			draw_polygon(rt, rc, us, tex)
			var ol := Color(0, 0, 0, 0.35)
			draw_polyline(PackedVector2Array([top[0], top[1], rt[2], rt[3], lf[3], top[3], top[0]]), ol, 1.5)
			draw_line(cc, cc + Vector2(0, uu), ol, 1.5)
			draw_line(top[3], cc, ol, 1.0)
			draw_line(cc, top[1], ol, 1.0)
		"ingot":
			var w2 := u * 1.05
			var h2 := u * 0.55
			draw_colored_polygon(PackedVector2Array([c + Vector2(-w2, u * 0.7), c + Vector2(w2, u * 0.7), c + Vector2(w2 * 0.75, u * 0.1), c + Vector2(-w2 * 0.75, u * 0.1)]), dk)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-w2 * 0.75, u * 0.1), c + Vector2(w2 * 0.75, u * 0.1), c + Vector2(w2 * 0.5, -h2), c + Vector2(-w2 * 0.5, -h2)]), lt)
			draw_line(c + Vector2(-w2 * 0.55, -h2 * 0.4), c + Vector2(w2 * 0.1, -h2 * 0.4), Color(1, 1, 1, 0.7), 2.0)
			draw_polyline(PackedVector2Array([c + Vector2(-w2, u * 0.7), c + Vector2(w2, u * 0.7), c + Vector2(w2 * 0.75, u * 0.1), c + Vector2(w2 * 0.5, -h2), c + Vector2(-w2 * 0.5, -h2), c + Vector2(-w2 * 0.75, u * 0.1), c + Vector2(-w2, u * 0.7)]), dk.darkened(0.3), 1.5)
		"block":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u), c + Vector2(u * 0.95, -u * 0.5), c, c + Vector2(-u * 0.95, -u * 0.5)]), lt)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.95, -u * 0.5), c, c + Vector2(0, u), c + Vector2(-u * 0.95, u * 0.5)]), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.95, -u * 0.5), c + Vector2(u * 0.95, u * 0.5), c + Vector2(0, u), c]), dk)
		"food":
			draw_circle(c + Vector2(0, u * 0.2), u * 0.95, color)
			draw_circle(c + Vector2(-u * 0.32, -u * 0.12), u * 0.28, lt)
			draw_line(c + Vector2(0, -u * 0.7), c + Vector2(u * 0.12, -u * 1.15), Color(0.42, 0.28, 0.15), 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.14, -u * 1.0), c + Vector2(u * 0.75, -u * 1.2), c + Vector2(u * 0.4, -u * 0.72)]), Color(0.4, 0.72, 0.35))
		"seed":
			draw_set_transform(c + Vector2(0, u * 0.35), 0.0, Vector2(0.72, 1.0))
			draw_circle(Vector2.ZERO, u * 0.8, color)
			draw_circle(Vector2(-u * 0.25, -u * 0.2), u * 0.25, lt)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var g := Color(0.4, 0.72, 0.35)
			draw_line(c + Vector2(0, -u * 0.3), c + Vector2(0, -u * 0.85), g.darkened(0.2), 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 0.8), c + Vector2(-u * 0.75, -u * 1.0), c + Vector2(-u * 0.3, -u * 0.55)]), g)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 0.8), c + Vector2(u * 0.75, -u * 1.0), c + Vector2(u * 0.3, -u * 0.55)]), g.lightened(0.15))
		"tool":
			draw_line(c + Vector2(-u * 0.85, u * 1.0), c + Vector2(u * 0.5, -u * 0.7), Color(0.55, 0.37, 0.2), 5.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 1.1), c + Vector2(u * 1.0, -u * 0.55), c + Vector2(u * 0.85, -u * 0.05), c + Vector2(u * 0.25, -u * 0.45)]), color)
			draw_line(c + Vector2(0, -u * 1.1), c + Vector2(u * 1.0, -u * 0.55), lt, 2.0)
		"sword":
			draw_line(c + Vector2(-u * 0.75, u * 0.85), c + Vector2(u * 0.75, -u * 0.85), lt, 7.0)
			draw_line(c + Vector2(-u * 0.75, u * 0.85), c + Vector2(u * 0.75, -u * 0.85), color, 4.5)
			draw_line(c + Vector2(-u * 0.55, -u * 0.05), c + Vector2(u * 0.05, u * 0.55), dk, 3.5)
			draw_line(c + Vector2(-u * 0.95, u * 0.95), c + Vector2(-u * 0.5, u * 0.5), Color(0.62, 0.45, 0.3), 4.0)
		"bow":
			draw_arc(c + Vector2(-u * 0.4, 0), u * 1.05, -1.2, 1.2, 14, color, 4.5)
			draw_line(c + Vector2(-u * 0.4 + cos(1.2) * u * 1.05, sin(1.2) * u * 1.05), c + Vector2(-u * 0.4 + cos(1.2) * u * 1.05, -sin(1.2) * u * 1.05), Color(0.98, 0.95, 0.9), 1.5)
			draw_line(c + Vector2(-u * 0.5, 0), c + Vector2(u * 0.95, 0), Color(0.95, 0.88, 0.75), 2.0)
		"helmet":
			draw_circle(c + Vector2(0, u * 0.1), u * 1.0, color)
			draw_rect(Rect2(c + Vector2(-u * 1.0, u * 0.1), Vector2(u * 2.0, u * 0.9)), color)
			draw_rect(Rect2(c + Vector2(-u * 0.7, u * 0.15), Vector2(u * 1.4, u * 0.35)), dk)
			draw_circle(c + Vector2(0, -u * 1.0), u * 0.25, lt)
		"chest":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.5, -u), c + Vector2(u * 0.5, -u), c + Vector2(u * 1.15, -u * 0.6), c + Vector2(u * 0.8, u * 1.0), c + Vector2(-u * 0.8, u * 1.0), c + Vector2(-u * 1.15, -u * 0.6)]), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.5, -u), c + Vector2(u * 0.5, -u), c + Vector2(0, -u * 0.4)]), lt)
			draw_line(c + Vector2(0, -u * 0.4), c + Vector2(0, u * 1.0), dk, 2.0)
		"legs":
			draw_rect(Rect2(c + Vector2(-u * 0.9, -u), Vector2(u * 1.8, u * 0.6)), lt)
			draw_rect(Rect2(c + Vector2(-u * 0.9, -u * 0.4), Vector2(u * 0.8, u * 1.5)), color)
			draw_rect(Rect2(c + Vector2(u * 0.1, -u * 0.4), Vector2(u * 0.8, u * 1.5)), dk)
		"boots":
			draw_rect(Rect2(c + Vector2(-u * 0.8, -u * 0.9), Vector2(u * 0.9, u * 1.4)), color)
			draw_rect(Rect2(c + Vector2(-u * 0.8, -u * 0.9), Vector2(u * 0.9, u * 0.3)), lt)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.8, u * 0.5), c + Vector2(u * 1.1, u * 0.5), c + Vector2(u * 1.1, u * 0.95), c + Vector2(-u * 0.8, u * 0.95)]), dk)
		"arrow":
			draw_line(c + Vector2(-u * 0.8, u * 0.8), c + Vector2(u * 0.7, -u * 0.7), Color(0.95, 0.88, 0.75), 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.95, -u * 0.95), c + Vector2(u * 0.35, -u * 0.55), c + Vector2(u * 0.55, -u * 0.35)]), Color(1.0, 0.76, 0.86))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.8, u * 0.8), c + Vector2(-u * 0.4, u * 0.3), c + Vector2(-u * 0.3, u * 0.5)]), Color(0.74, 0.88, 0.66))
		"gem":
			var pts := PackedVector2Array([c + Vector2(0, -u * 1.0), c + Vector2(u * 0.95, -u * 0.2), c + Vector2(0, u * 1.05), c + Vector2(-u * 0.95, -u * 0.2)])
			draw_colored_polygon(pts, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 1.0), c + Vector2(u * 0.95, -u * 0.2), c + Vector2(-u * 0.95, -u * 0.2)]), lt)
			draw_line(c + Vector2(0, -u * 0.2), c + Vector2(0, u * 1.05), dk, 2.0)
			draw_line(c + Vector2(-u * 0.95, -u * 0.2), c + Vector2(u * 0.95, -u * 0.2), dk, 2.0)
		"egg":
			draw_set_transform(c + Vector2(0, u * 0.1), 0.0, Vector2(0.8, 1.0))
			draw_circle(Vector2.ZERO, u * 1.0, color)
			draw_circle(Vector2(-u * 0.3, -u * 0.35), u * 0.3, lt)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_:
			var pts2 := PackedVector2Array()
			for i in 8:
				var a := float(i) / 8.0 * TAU
				var rr := u * (0.95 + 0.13 * sin(float(i) * 2.3))
				pts2.append(c + Vector2(cos(a) * rr, sin(a) * rr * 0.85 + u * 0.1))
			draw_colored_polygon(pts2, color)
			var pts3 := PackedVector2Array()
			for i in 8:
				var a2 := float(i) / 8.0 * TAU
				pts3.append(c + Vector2(-u * 0.25 + cos(a2) * u * 0.38, -u * 0.25 + sin(a2) * u * 0.28))
			draw_colored_polygon(pts3, lt)
