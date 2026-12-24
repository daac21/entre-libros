class_name Hud3D
extends Node
## HUD del mundo 3D: retrato de Juli (dibujado por código) con nombre, corazones y hambre; caja de objetivo con el logo del libro.
## El objetivo se calcula con lo que ya tienes (inventario, herramientas, armadura), así que nunca es decorativo.

const GearDB := preload("res://scripts/world3d/gear_db.gd")

const SAGE := Color(0.76, 0.86, 0.74)
const SAGE_DARK := Color(0.58, 0.72, 0.56)
const MINT := Color(0.89, 0.96, 0.87)
const INK := Color(0.30, 0.20, 0.10)

const STEPS := [
	"Junta 3 troncos de un árbol",
	"Fabrica una antorcha",
	"Mejora tu herramienta: hazla de piedra",
	"Cocina carne asada en la estufa",
	"Equípate una pieza de armadura",
	"¡Explora libremente el mundo!",
]

var survival: Node
var _step := 0
var _first := true
var _t := 0.0
var _lbl: Label


func setup(surv: Node, health: Node, hunger: Node) -> void:
	survival = surv
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var pp := Portrait.new()
	pp.position = Vector2(16, 12)
	pp.size = Vector2(84, 84)
	pp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pp.visible = false          # sin cuadro de Juli
	hud.add_child(pp)
	var nm := Label.new()
	nm.text = "Juli"
	nm.position = Vector2(110, 8)
	nm.add_theme_font_size_override("font_size", 26)
	nm.add_theme_color_override("font_color", Color(1, 1, 1))
	nm.add_theme_color_override("font_outline_color", Color(0.2, 0.32, 0.2))
	nm.add_theme_constant_override("outline_size", 8)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nm.visible = false
	hud.add_child(nm)
	if health != null and health.get("bar") != null:
		health.bar.position = Vector2(16, 12)
	if hunger != null and hunger.get("bar") != null:
		hunger.bar.position = Vector2(16, 56)
		hunger.bar.size = Vector2(200, 16)
		hunger.bar.custom_minimum_size = Vector2(200, 16)
		hunger.label.position = Vector2(226, 50)
		hunger.label.add_theme_font_size_override("font_size", 18)
	# caja de objetivo (arriba a la derecha, debajo de los botones)
	var box := PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_left = -316
	box.offset_right = -16
	box.offset_top = 88
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.95, 0.84, 0.92)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.55, 0.38, 0.20)
	sb.shadow_color = Color(0.1, 0.07, 0.03, 0.3)
	sb.shadow_size = 6
	sb.set_content_margin_all(10)
	sb.anti_aliasing = true
	box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := BookLogo.new()
	logo.custom_minimum_size = Vector2(46, 56)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(logo)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size = Vector2(214, 0)
	var t1 := Label.new()
	t1.text = "Objetivo · La Cabaña del Libro"
	t1.add_theme_font_size_override("font_size", 16)
	t1.add_theme_color_override("font_color", Color(0.55, 0.38, 0.20))
	t1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t1)
	_lbl = Label.new()
	_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl.custom_minimum_size = Vector2(214, 0)
	_lbl.add_theme_font_size_override("font_size", 19)
	_lbl.add_theme_color_override("font_color", INK)
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_lbl)
	row.add_child(col)
	box.add_child(row)
	box.visible = false         # el objetivo sigue calculándose, pero no se muestra
	hud.add_child(box)
	_update(true)


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.6:
		_t = 0.0
		_update(false)


func _done(i: int) -> bool:
	var inv: Dictionary = survival.inv
	var tools: Dictionary = survival.tools
	match i:
		0:
			return int(inv.get("tronco", 0)) >= 3 or int(inv.get("tablon", 0)) >= 1
		1:
			return int(inv.get("antorcha", 0)) >= 1
		2:
			for k in tools.keys():
				if bool(tools[k]) and not GearDB.tier_of(str(k)) in ["", "madera"]:
					return true
			return false
		3:
			return int(inv.get("carne_asada", 0)) >= 1
		4:
			for k in survival.equipped.keys():
				if str(survival.equipped[k]) != "" and GearDB.is_armor(str(survival.equipped[k])):
					return true
			return false
	return false


func _update(silent: bool) -> void:
	var cur := STEPS.size() - 1
	for i in STEPS.size() - 1:
		var later := false
		for j in range(i, STEPS.size() - 1):
			if _done(j):
				later = true
		if not later:
			cur = i
			break
	if cur != _step:
		if cur > _step and not _first and not silent and survival.has_method("_toast"):
			survival._toast("¡Objetivo cumplido!")
		_step = cur
	_first = false
	_lbl.text = STEPS[_step]


# ───────────────────────── dibujo ─────────────────────────
class Portrait extends Control:
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.89, 0.96, 0.87)
		sb.set_corner_radius_all(18)
		sb.set_border_width_all(3)
		sb.border_color = Color(0.58, 0.72, 0.56)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var hair := Color(0.30, 0.12, 0.16)
		var hair2 := Color(0.45, 0.16, 0.26)
		draw_circle(Vector2(42, 42), 28.0, hair)
		draw_colored_polygon(PackedVector2Array([Vector2(14, 44), Vector2(70, 44), Vector2(74, 78), Vector2(10, 78)]), hair)
		draw_colored_polygon(PackedVector2Array([Vector2(24, 70), Vector2(60, 70), Vector2(66, 79), Vector2(18, 79)]), hair2)
		draw_colored_polygon(PackedVector2Array([Vector2(24, 80), Vector2(60, 80), Vector2(56, 68), Vector2(28, 68)]), Color(0.1, 0.1, 0.12))
		draw_circle(Vector2(42, 46), 19.0, Color(0.98, 0.80, 0.66))
		var pts := PackedVector2Array()
		for k in 13:
			var a := PI + float(k) / 12.0 * PI
			pts.append(Vector2(42, 44) + Vector2(cos(a), sin(a)) * 22.0)
		pts.append(Vector2(60, 44))
		pts.append(Vector2(54, 36))
		pts.append(Vector2(48, 43))
		pts.append(Vector2(42, 34))
		pts.append(Vector2(36, 43))
		pts.append(Vector2(30, 36))
		pts.append(Vector2(24, 44))
		draw_colored_polygon(pts, hair)
		for ex in [33.5, 50.5]:
			draw_circle(Vector2(ex, 49), 4.4, Color(0.25, 0.12, 0.08))
			draw_circle(Vector2(ex + 1.4, 47.4), 1.5, Color(1, 1, 1))
		draw_circle(Vector2(27, 55), 3.2, Color(1.0, 0.6, 0.62, 0.55))
		draw_circle(Vector2(57, 55), 3.2, Color(1.0, 0.6, 0.62, 0.55))
		draw_arc(Vector2(42, 55.5), 3.6, PI * 0.15, PI * 0.85, 8, Color(0.6, 0.25, 0.25), 1.6)


class BookLogo extends Control:
	func _draw() -> void:
		var cover := StyleBoxFlat.new()
		cover.bg_color = Color(0.45, 0.27, 0.15)
		cover.set_corner_radius_all(5)
		cover.set_border_width_all(2)
		cover.border_color = Color(0.28, 0.16, 0.08)
		cover.anti_aliasing = true
		draw_style_box(cover, Rect2(Vector2(2, 2), Vector2(42, 52)))
		draw_rect(Rect2(Vector2(6, 2), Vector2(4, 52)), Color(0.32, 0.18, 0.1))
		draw_rect(Rect2(Vector2(10, 52), Vector2(32, 3)), Color(0.96, 0.92, 0.78))
		var g := Color(0.95, 0.78, 0.25)
		draw_colored_polygon(PackedVector2Array([Vector2(28, 14), Vector2(38, 32), Vector2(18, 32)]), g)
		draw_colored_polygon(PackedVector2Array([Vector2(28, 36), Vector2(30, 40), Vector2(26, 40)]), g)
