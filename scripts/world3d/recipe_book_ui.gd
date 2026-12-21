extends Control
## Libro de recetas: se abre al tocar una estación (Mesa, Fundición, Yunque).
## Muestra solo las recetas de esa estación, con su estado y los materiales.

const RecipeDB := preload("res://scripts/world3d/recipe_db.gd")
const GearDB := preload("res://scripts/world3d/gear_db.gd")
const CREAM := Color(1.0, 0.965, 0.89)
const WOOD := Color(0.90, 0.80, 0.64)
const WOOD_D := Color(0.79, 0.66, 0.46)
const SAGE := Color(0.81, 0.88, 0.78)
const SAGE_D := Color(0.62, 0.72, 0.59)
const ROSE := Color(0.96, 0.79, 0.83)
const ROSE_D := Color(0.85, 0.6, 0.68)
const LAV := Color(0.86, 0.81, 0.95)
const INK := Color(0.35, 0.27, 0.2)
const SOFT := Color(0.42, 0.35, 0.27)

var s: Node
var station := ""
var cat := ""
var sel_id := ""
var frame: PanelContainer
var title_lbl: Label
var cats_box: VBoxContainer
var list_box: VBoxContainer
var detail_box: VBoxContainer
var _icon_big: Control


func setup(surv: Node) -> void:
	s = surv
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	frame = PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -400
	frame.offset_right = 400
	frame.offset_top = -255
	frame.offset_bottom = 255
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_theme_stylebox_override("panel", _box(CREAM, WOOD_D, 6, 26))
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	frame.add_child(root)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", INK)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_lbl)
	var x := _button("Cerrar", ROSE, ROSE_D, 20)
	x.pressed.connect(close)
	head.add_child(x)
	root.add_child(head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	cats_box = VBoxContainer.new()
	cats_box.add_theme_constant_override("separation", 8)
	cats_box.custom_minimum_size = Vector2(150, 0)
	body.add_child(cats_box)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(290, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_box = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 8)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list_box)
	body.add_child(sc)
	var dp := PanelContainer.new()
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dp.add_theme_stylebox_override("panel", _box(Color(1.0, 0.99, 0.96), WOOD, 4, 20))
	detail_box = VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 10)
	dp.add_child(detail_box)
	body.add_child(dp)


func open(st: String) -> void:
	station = st
	cat = ""
	sel_id = ""
	visible = true
	refresh()


func close() -> void:
	visible = false
	s.close_book()


func _recipes_here() -> Array:
	var out: Array = []
	for r in s.RECIPES:
		if RecipeDB.station_of(r) == station:
			out.append(r)
	return out


func _state(r: Dictionary) -> String:
	if not s._recipe_open(r):
		return "locked"
	if r.get("tool", false) and bool(s.tools.get(r["id"], false)):
		return "owned"
	if s._can_craft(r):
		return "ok" if s.recipe_fits(r) else "full"
	return "missing"


func refresh() -> void:
	if not visible:
		return
	title_lbl.text = "Libro de recetas · %s   Barra %s" % [RecipeDB.title_of(station), s.inv_slots_text()]
	var all := _recipes_here()
	var has_cat := {}
	for r in all:
		has_cat[RecipeDB.cat_of(r)] = true
	if cat == "" or not has_cat.has(cat):
		cat = ""
		for c in RecipeDB.CATS:
			if has_cat.has(c):
				cat = c
				break
	for ch in cats_box.get_children():
		ch.queue_free()
	for c in RecipeDB.CATS:
		if not has_cat.has(c):
			continue
		var b := _button(c, SAGE if c == cat else CREAM, SAGE_D if c == cat else WOOD, 19)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(_pick_cat.bind(c))
		cats_box.add_child(b)
	for ch in list_box.get_children():
		ch.queue_free()
	var first_ok := ""
	for r in all:
		if RecipeDB.cat_of(r) != cat:
			continue
		var id := str(r["id"])
		if sel_id == "":
			sel_id = id
		list_box.add_child(_row(r))
	if all.is_empty():
		var e := Label.new()
		e.text = "Aquí aún no hay recetas."
		list_box.add_child(e)
	_fill_detail()


func _pick_cat(c: String) -> void:
	cat = c
	sel_id = ""
	refresh()


func _pick(id: String) -> void:
	sel_id = id
	refresh()


func _row(r: Dictionary) -> Control:
	var id := str(r["id"])
	var st := _state(r)
	var fill := CREAM
	var edge := WOOD
	var tcol := SOFT
	var txt := "Disponible"
	match st:
		"ok":
			fill = Color(0.89, 0.94, 0.87)
			edge = SAGE_D
			tcol = Color(0.18, 0.35, 0.17)
		"missing":
			txt = "Faltan materiales"
			tcol = Color(0.55, 0.29, 0.17)
		"owned":
			txt = "Ya la tienes"
			fill = LAV
			edge = Color(0.7, 0.63, 0.85)
		"locked":
			txt = "Bloqueada"
			fill = Color(0.94, 0.91, 0.85)
		"full":
			txt = "Sin espacio en la barra"
			fill = Color(0.98, 0.88, 0.9)
			edge = ROSE_D
			tcol = Color(0.55, 0.18, 0.3)
	if id == sel_id:
		edge = INK
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 64)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sn in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(sn, _box(fill, edge, 4, 16))
	btn.pressed.connect(_pick.bind(id))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_top = 6
	h.offset_right = -8
	h.offset_bottom = -6
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_icon(id, 44, st == "locked"))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var n := Label.new()
	n.text = "???" if st == "locked" else s._iname(id)
	n.add_theme_font_size_override("font_size", 19)
	n.add_theme_color_override("font_color", INK)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Label.new()
	t.text = txt
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", tcol)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	v.add_child(t)
	h.add_child(v)
	btn.add_child(h)
	return btn


func _fill_detail() -> void:
	for ch in detail_box.get_children():
		ch.queue_free()
	var r := {}
	for q in s.RECIPES:
		if str(q["id"]) == sel_id and RecipeDB.station_of(q) == station:
			r = q
			break
	if r.is_empty():
		return
	var id := str(r["id"])
	var st := _state(r)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_icon_big = _icon(id, 84, st == "locked")
	top.add_child(_icon_big)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := Label.new()
	nm.text = "Receta secreta" if st == "locked" else s._iname(id) + (" x%d" % int(r["gives"]) if r.has("gives") and int(r["gives"]) > 1 else "")
	nm.add_theme_font_size_override("font_size", 24)
	nm.add_theme_color_override("font_color", INK)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(nm)
	var ds := Label.new()
	ds.text = "" if st == "locked" else _describe(r)
	ds.add_theme_font_size_override("font_size", 15)
	ds.add_theme_color_override("font_color", SOFT)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(ds)
	top.add_child(tv)
	detail_box.add_child(top)
	var il := Label.new()
	il.text = "MATERIALES"
	il.add_theme_font_size_override("font_size", 14)
	il.add_theme_color_override("font_color", SOFT)
	detail_box.add_child(il)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	for k in r["need"].keys():
		var have := int(s.inv.get(k, 0))
		var need := int(r["need"][k])
		var enough := have >= need
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color(0.89, 0.94, 0.87) if enough else Color(0.98, 0.88, 0.9), SAGE_D if enough else ROSE_D, 3, 14))
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := _icon(k, 34, false)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ic)
		var cn := Label.new()
		cn.text = s._iname(k)
		cn.add_theme_font_size_override("font_size", 13)
		cn.add_theme_color_override("font_color", INK)
		cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(cn)
		var cc := Label.new()
		cc.text = "%d / %d" % [have, need]
		cc.add_theme_font_size_override("font_size", 17)
		cc.add_theme_color_override("font_color", Color(0.18, 0.35, 0.17) if enough else Color(0.6, 0.2, 0.3))
		cc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(cc)
		card.add_child(cv)
		card.custom_minimum_size = Vector2(92, 0)
		fl.add_child(card)
	detail_box.add_child(fl)
	if r.has("req_type"):
		var rq := Label.new()
		rq.text = "Necesitas tener: %s%s" % [r["req_type"], " de hierro o mejor" if int(r.get("req_tier", 0)) >= 3 else ""]
		rq.add_theme_font_size_override("font_size", 15)
		rq.add_theme_color_override("font_color", Color(0.55, 0.29, 0.17))
		detail_box.add_child(rq)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box.add_child(sp)
	var mk := _button("Fabricar" if st != "owned" else "Ya la tienes", SAGE_D, Color(0.43, 0.56, 0.42), 22)
	mk.custom_minimum_size = Vector2(0, 58)
	mk.disabled = st != "ok"
	mk.pressed.connect(_make.bind(id))
	detail_box.add_child(mk)


func _describe(r: Dictionary) -> String:
	var id := str(r["id"])
	if GearDB.is_gear(id):
		return GearDB.describe(id) + " · durabilidad %d" % int(GearDB.max_dur(id))
	match id:
		"fundicion": return "Funde minerales en lingotes."
		"yunque": return "Forja metal, aparatos y equipo fuerte."
		"mesa": return "Tu mesa de trabajo."
		"cofre": return "Guarda tus cosas."
		"regadera": return "Riega tus cultivos."
	return "Se fabrica en: " + RecipeDB.title_of(station)


func _make(id: String) -> void:
	s._craft(id, station)
	refresh()
	if _icon_big != null and is_instance_valid(_icon_big):
		_icon_big.pivot_offset = _icon_big.size * 0.5
		_icon_big.scale = Vector2(1.3, 1.3)
		var tw := create_tween()
		tw.tween_property(_icon_big, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _icon(id: String, px: int, locked: bool) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(px, px)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = Color(0.8, 0.78, 0.72) if locked else s.invui._color_of(id)
	var sb := _box(col.lightened(0.25), col.darkened(0.2), maxi(2, px / 14), px / 4)
	p.add_theme_stylebox_override("panel", sb)
	if px >= 60 and not locked:
		var l := Label.new()
		l.text = s._iname(id).substr(0, 2).to_upper()
		l.add_theme_font_size_override("font_size", px / 3)
		l.add_theme_color_override("font_color", col.darkened(0.45))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
	return p


func _box(fill: Color, edge: Color, bw: int, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _button(text: String, fill: Color, edge: Color, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.4))
	for sn in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(sn, _box(fill, edge, 4, 16))
	b.add_theme_stylebox_override("disabled", _box(Color(0.93, 0.9, 0.84), Color(0.84, 0.78, 0.68), 4, 16))
	return b
