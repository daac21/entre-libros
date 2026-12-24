extends Node
## Inventario con casillas: barra rápida de 9 espacios + cuadrícula ampliada.
## Cada objeto ocupa una casilla (su pila = survival.inv[id]); mover casillas solo cambia de lugar,
## nunca las cantidades, así que no se pueden duplicar ni perder objetos.

const Slot := preload("res://scripts/world3d/inv_slot.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")
const GearDB := preload("res://scripts/world3d/gear_db.gd")
const HOT := 9
const COLS := 9
const MIN_GRID := 27
const GEMS := ["diamante", "esmeralda", "cuarzo", "cristal_magico"]
const SAGE := Color(0.76, 0.86, 0.74)
const SAGE_DARK := Color(0.58, 0.72, 0.56)
const FOREST := Color(0.12, 0.38, 0.22)
const MINT := Color(0.89, 0.96, 0.87)

var s: Node
var slots: Array = []
var hot_sel := 0
var picked := -1
var info_i := -1
var hot_widgets: Array = []
var theme: Theme


func setup(surv: Node) -> void:
	s = surv
	slots.resize(HOT + MIN_GRID)
	slots.fill("")
	theme = _make_theme()


func _make_theme() -> Theme:
	var t := Theme.new()
	var p := StyleBoxFlat.new()
	p.bg_color = SAGE
	p.set_corner_radius_all(18)
	p.set_border_width_all(3)
	p.border_color = SAGE_DARK
	p.shadow_color = Color(0.1, 0.25, 0.12, 0.3)
	p.shadow_size = 8
	p.set_content_margin_all(16)
	p.anti_aliasing = true
	t.set_stylebox("panel", "PanelContainer", p)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(10)
		b.set_border_width_all(2)
		b.border_color = SAGE_DARK
		b.content_margin_left = 12
		b.content_margin_right = 12
		b.content_margin_top = 6
		b.content_margin_bottom = 6
		b.anti_aliasing = true
		match st:
			"normal":
				b.bg_color = MINT
			"hover":
				b.bg_color = Color(0.94, 0.99, 0.92)
			"pressed":
				b.bg_color = Color(0.74, 0.88, 0.72)
			"disabled":
				b.bg_color = Color(0.82, 0.88, 0.8, 0.7)
			_:
				b.bg_color = Color(0, 0, 0, 0)
				b.set_border_width_all(0)
		t.set_stylebox(st, "Button", b)
	t.set_color("font_color", "Button", FOREST)
	t.set_color("font_hover_color", "Button", FOREST)
	t.set_color("font_pressed_color", "Button", FOREST)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.5, 0.42))
	t.set_color("font_color", "Label", FOREST)
	return t


# ───────────────────────── datos ─────────────────────────

func owned(id: String) -> bool:
	return int(s.inv.get(id, 0)) > 0 or bool(s.tools.get(id, false))


func count_of(id: String) -> int:
	if int(s.inv.get(id, 0)) > 0:
		return int(s.inv[id])
	return 1 if bool(s.tools.get(id, false)) else 0


func current_id() -> String:
	return str(slots[hot_sel])


func select_slot(i: int) -> void:
	hot_sel = clampi(i, 0, HOT - 1)


func cycle(d: int) -> void:
	hot_sel = posmod(hot_sel + d, HOT)


## Pone el objeto en la mano: si está en la barra la selecciona; si no, lo intercambia con la casilla elegida.
func select_item(id: String) -> void:
	var i := slots.find(id)
	if i < 0:
		return
	if i < HOT:
		hot_sel = i
	else:
		var t: String = slots[hot_sel]
		slots[hot_sel] = id
		slots[i] = t


func hot_ids() -> Array:
	var out: Array = []
	for i in HOT:
		if str(slots[i]) != "":
			out.append(slots[i])
	return out


func sync() -> void:
	var seen := {}
	for i in slots.size():
		var id: String = str(slots[i])
		if id == "":
			continue
		if not owned(id) or seen.has(id):
			slots[i] = ""
		else:
			seen[id] = true
	var ids: Array = s._all_items()
	ids.append_array(s.inv.keys())
	ids.append_array(s.tools.keys())
	for id in ids:
		var sid: String = str(id)
		if owned(sid) and not seen.has(sid):
			_place_new(sid)
			seen[sid] = true
	while slots.size() > HOT + MIN_GRID:
		var empty := true
		for j in range(slots.size() - COLS, slots.size()):
			if str(slots[j]) != "":
				empty = false
				break
		if not empty:
			break
		slots.resize(slots.size() - COLS)


func _place_new(id: String) -> void:
	for i in slots.size():
		if str(slots[i]) == "":
			slots[i] = id
			return
	var first := slots.size()
	for j in COLS:
		slots.append("")
	slots[first] = id


func _tab(id: String) -> String:
	if s.tools.has(id):
		return "Herramientas"
	return ItemDB.tab_of(id)


func sort_grid() -> void:
	var items: Array = []
	for i in range(HOT, slots.size()):
		if str(slots[i]) != "":
			items.append(str(slots[i]))
	items.sort_custom(func(a, b):
		var ka := "%02d%s" % [ItemDB.CATS.find(_tab(a)), s._iname(a)]
		var kb := "%02d%s" % [ItemDB.CATS.find(_tab(b)), s._iname(b)]
		return ka < kb)
	for i in range(HOT, slots.size()):
		slots[i] = items[i - HOT] if i - HOT < items.size() else ""
	picked = -1


func export() -> Dictionary:
	return {"s": slots, "h": hot_sel}


func import_data(d: Dictionary) -> void:
	var arr = d.get("s", [])
	slots = []
	if arr is Array:
		for e in arr:
			slots.append(str(e))
	while slots.size() < HOT + MIN_GRID:
		slots.append("")
	while (slots.size() - HOT) % COLS != 0:
		slots.append("")
	hot_sel = clampi(int(d.get("h", 0)), 0, HOT - 1)
	picked = -1
	info_i = -1


# ───────────────────────── aspecto ─────────────────────────

func _shape_of(id: String) -> String:
	if GearDB.is_gear(id):
		return GearDB.shape(id)
	if id == "flecha":
		return "arrow"
	if Slot.TILES.has(id):
		return "tblock"
	if id in Slot.INGOTS:
		return "ingot"
	if s.tools.has(id):
		return "tool"
	var t: String = ItemDB.tab_of(id)
	if id in GEMS:
		return "gem"
	if t == "Alimentos":
		return "food"
	if t == "Semillas":
		return "seed"
	if t == "Animales":
		return "egg"
	if t == "Herramientas":
		return "tool"
	if id in s.PLACEABLE or t == "Bloques":
		return "block"
	return "chunk"


func _color_of(id: String) -> Color:
	if GearDB.is_gear(id):
		return GearDB.main_color(id)
	if id == "flecha":
		return Color(0.95, 0.88, 0.75)
	if s.tools.has(id) or ItemDB.tab_of(id) == "Herramientas":
		return Color(0.64, 0.72, 0.8) if "hierro" in id else Color(0.78, 0.66, 0.5)
	if s.DROP_COLOR.has(id):
		var c: Color = s.DROP_COLOR[id]
		return c
	return Color.from_hsv(float(absi(id.hash()) % 360) / 360.0, 0.45, 0.85)


func _apply(w: Slot, i: int) -> void:
	var id: String = str(slots[i])
	w.index = i
	if id == "":
		w.set_item("", 0, "chunk", Color.WHITE)
	else:
		w.set_item(id, count_of(id), _shape_of(id), _color_of(id))
	w.dur = s.durability_fraction(id) if id != "" else -1.0
	w.badge = id != "" and GearDB.is_armor(id) and str(s.equipped.get(GearDB.type_of(id), "")) == id
	w.selected = i < HOT and i == hot_sel
	w.picked = i == picked


# ───────────────────────── barra rápida ─────────────────────────

func build_hotbar(hud: CanvasLayer) -> Control:
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bg.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bg.offset_top = -88
	bg.offset_bottom = -10
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.76, 0.86, 0.74, 0.92)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = SAGE_DARK
	sb.shadow_color = Color(0.1, 0.25, 0.12, 0.3)
	sb.shadow_size = 6
	sb.set_content_margin_all(7)
	sb.anti_aliasing = true
	bg.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for i in HOT:
		var w := Slot.new()
		w.instant = true
		w.mouse_filter = Control.MOUSE_FILTER_STOP
		w.num = i + 1
		w.tapped.connect(_on_hot_tap)
		row.add_child(w)
		hot_widgets.append(w)
	bg.add_child(row)
	hud.add_child(bg)
	return bg


func refresh_hotbar() -> void:
	for i in hot_widgets.size():
		_apply(hot_widgets[i], i)


func _on_hot_tap(i: int) -> void:
	hot_sel = i
	s.sel = current_id()
	s._cancel_ghost()
	s._refresh()


# ───────────────────────── panel «Inventario» ─────────────────────────

func fill_panel(list: VBoxContainer) -> void:
	var idx := info_i
	if idx >= slots.size() or (idx >= 0 and str(slots[idx]) == ""):
		idx = -1
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 19)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(560, 0)
	if picked >= 0:
		info.text = "Toca otra casilla para mover «%s» o intercambiarla." % s._iname(str(slots[picked]))
	elif idx >= 0:
		var id: String = str(slots[idx])
		var t := "%s  ×%d" % [s._iname(id), count_of(id)]
		if ItemDB.is_food(id):
			t += "  (+%d hambre)" % ItemDB.food(id)
		if GearDB.is_gear(id):
			t = "%s\n%s · durabilidad %d/%d" % [s._iname(id), GearDB.describe(id), int(s.dur.get(id, GearDB.max_dur(id))), int(GearDB.max_dur(id))]
		info.text = t
	else:
		info.text = "Toca un objeto para moverlo; toca otra casilla para colocarlo o intercambiarlo."
	list.add_child(info)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 8)
	var sort_b := Button.new()
	sort_b.text = "Ordenar"
	sort_b.focus_mode = Control.FOCUS_NONE
	sort_b.add_theme_font_size_override("font_size", 19)
	sort_b.pressed.connect(func():
		sort_grid()
		s._refresh())
	br.add_child(sort_b)
	if idx >= 0 and picked < 0:
		var id2: String = str(slots[idx])
		var ab := Button.new()
		ab.focus_mode = Control.FOCUS_NONE
		ab.add_theme_font_size_override("font_size", 19)
		if GearDB.is_armor(id2):
			var on: bool = str(s.equipped.get(GearDB.type_of(id2), "")) == id2
			ab.text = "Quitar" if on else "Equipar"
			ab.pressed.connect(func():
				if on:
					s.unequip(GearDB.type_of(id2))
				else:
					s.equip(id2))
		elif ItemDB.is_food(id2):
			ab.text = "Comer"
			ab.pressed.connect(s._eat.bind(id2))
		else:
			ab.text = "En la mano"
			ab.pressed.connect(func():
				select_item(id2)
				s.sel = current_id()
				s._refresh())
		br.add_child(ab)
	list.add_child(br)
	var he := Label.new()
	he.text = "Equipo puesto — defensa %d" % s.armor_total()
	he.add_theme_font_size_override("font_size", 17)
	list.add_child(he)
	var eg := GridContainer.new()
	eg.columns = 4
	eg.add_theme_constant_override("h_separation", 5)
	for sl in GearDB.ARMOR_TYPES:
		var ew := Slot.new()
		ew.custom_minimum_size = Vector2(58, 58)
		var eid: String = str(s.equipped.get(sl, ""))
		if eid == "":
			ew.set_item("", 0, "chunk", Color.WHITE)
		else:
			ew.set_item(eid, 1, _shape_of(eid), _color_of(eid))
			ew.dur = s.durability_fraction(eid)
		ew.tapped.connect(func(_i: int):
			if eid != "":
				s.unequip(sl))
		eg.add_child(ew)
	list.add_child(eg)
	var h1 := Label.new()
	h1.text = "Barra rápida"
	h1.add_theme_font_size_override("font_size", 17)
	list.add_child(h1)
	list.add_child(_grid(0, HOT))
	var h2 := Label.new()
	h2.text = "Espacio extra"
	h2.add_theme_font_size_override("font_size", 17)
	list.add_child(h2)
	list.add_child(_grid(HOT, slots.size()))


func _grid(from: int, to: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = COLS
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	for i in range(from, to):
		var w := Slot.new()
		w.custom_minimum_size = Vector2(58, 58)
		if i < HOT:
			w.num = i + 1
		_apply(w, i)
		w.tapped.connect(_on_panel_tap)
		g.add_child(w)
	return g


func _on_panel_tap(i: int) -> void:
	if picked < 0:
		if str(slots[i]) != "":
			picked = i
			info_i = i
		else:
			info_i = -1
	elif picked == i:
		picked = -1
		info_i = i
	else:
		var t: String = slots[picked]
		slots[picked] = slots[i]
		slots[i] = t
		picked = -1
		info_i = i
	s._refresh()
