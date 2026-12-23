extends CanvasLayer
## Cuadrícula de crafteo (2×2 en cualquier lugar, 3×3 cerca de una mesa de trabajo),
## mano secundaria (antorcha = luz) y accesorio (mochila = +12 espacios).

const BW := preload("res://scripts/world3d/block_world.gd")
const RecipeDB := preload("res://scripts/world3d/recipe_db.gd")

var s: Node
var ctl: Control
var panel: PanelContainer
var content: VBoxContainer
var is_open := false
var tab := 0
var size3 := false
var slot_item: Array = []
var slot_n: Array = []
var offhand := ""
var accessory := ""


func setup(surv: Node) -> void:
	s = surv
	layer = 9
	visible = false
	for i in 9:
		slot_item.append("")
		slot_n.append(0)
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ctl)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.add_child(dim)
	panel = PanelContainer.new()
	if s.get("invui") != null:
		panel.theme = s.invui.theme
	ctl.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)


# ---------------------------------------------------------------- guardado
func export() -> Array:
	return [offhand, accessory]


func import_data(a: Array) -> void:
	if a.size() >= 2:
		offhand = str(a[0])
		accessory = str(a[1])


func cap_bonus() -> int:
	return 12 if accessory == "mochila" else 0


# ---------------------------------------------------------------- abrir / cerrar
func open() -> void:
	if is_open or s.panel_open or not s.player.control_enabled or s.level._busy:
		return
	is_open = true
	s.panel_open = true
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	visible = true
	_render()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	s.panel_open = false
	s.player.control_enabled = true
	s.level.touch.show_controls()


func _near_table() -> bool:
	var p: Vector3 = s.player.global_position
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			for dy in range(-2, 3):
				var q := c + Vector3i(dx, dy, dz)
				if s.blocks.has_block(q) and s.blocks.get_id(q) == BW.TABLE:
					return true
	return false


# ---------------------------------------------------------------- interfaz
func _btn(text: String, cb: Callable, minsize: Vector2 = Vector2(150, 52)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = minsize
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	return b


func _label(text: String, size: int = 20) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	return l


func _render() -> void:
	for c in content.get_children():
		c.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(_btn("Cuadrícula", _set_tab.bind(0)))
	top.add_child(_btn("Extras", _set_tab.bind(1)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_btn("Cerrar", close))
	content.add_child(top)
	if tab == 0:
		_render_grid()
	else:
		_render_extras()
	s._fit_panel.call_deferred(panel)


func _set_tab(t: int) -> void:
	tab = t
	_render()


func _n_slots() -> int:
	return 9 if size3 else 4


func _render_grid() -> void:
	var mode := HBoxContainer.new()
	mode.add_theme_constant_override("separation", 8)
	mode.add_child(_btn("2×2" + (" (activa)" if not size3 else ""), _set_size.bind(false)))
	mode.add_child(_btn("3×3 · mesa" + (" (activa)" if size3 else ""), _set_size.bind(true)))
	mode.add_child(_btn("Vaciar", _clear))
	content.add_child(mode)
	var g := GridContainer.new()
	g.columns = 3 if size3 else 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for i in _n_slots():
		var t := ""
		if slot_item[i] != "":
			t = "%s\n×%d" % [s._iname(slot_item[i]), slot_n[i]]
		g.add_child(_btn(t, _take.bind(i), Vector2(150, 96)))
	content.add_child(g)
	var r := _match()
	var msg := "Toca objetos de abajo para ponerlos. Toca una casilla para quitar uno."
	var can := false
	if size3 and not _near_table():
		msg = "La cuadrícula 3×3 necesita una mesa de trabajo cerca."
	elif not r.is_empty():
		var st := RecipeDB.station_of(r)
		if st != "mesa":
			msg = "Esa receta se hace en: " + RecipeDB.title_of(st)
		elif not size3 and _total(r) > 6:
			msg = "Es muy grande: usa la cuadrícula 3×3."
		elif r.get("tool", false) and s.tools.get(str(r["id"]), false):
			msg = "Ya tienes " + s._iname(str(r["id"]))
		elif not s._can_craft(r):
			msg = "Te faltan materiales o herramienta."
		else:
			msg = "Resultado: %s ×%d" % [s._iname(str(r["id"])), int(r["gives"])]
			can = true
	elif not _tally().is_empty():
		msg = "Esa combinación no hace nada."
	content.add_child(_label(msg))
	var cb := _btn("Fabricar", _do_craft, Vector2(200, 56))
	cb.disabled = not can
	content.add_child(cb)
	content.add_child(_label("Tu inventario:", 18))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 210)
	var ig := GridContainer.new()
	ig.columns = 3
	var keys: Array = s.inv.keys()
	keys.sort()
	for k in keys:
		var q := int(s.inv[k]) - _in_grid(str(k))
		if q > 0:
			ig.add_child(_btn("%s ×%d" % [s._iname(str(k)), q], _put.bind(str(k)), Vector2(176, 48)))
	sc.add_child(ig)
	content.add_child(sc)


func _render_extras() -> void:
	content.add_child(_label("Mano secundaria", 24))
	content.add_child(_label("Actual: " + (s._iname(offhand) if offhand != "" else "vacía") + ". Una antorcha en la mano secundaria da luz siempre."))
	if offhand != "":
		content.add_child(_btn("Quitar", _off_remove, Vector2(200, 52)))
	elif int(s.inv.get("antorcha", 0)) > 0:
		content.add_child(_btn("Poner antorcha", _off_put, Vector2(240, 52)))
	else:
		content.add_child(_label("(necesitas una antorcha en el inventario)", 18))
	content.add_child(_label("Accesorio", 24))
	content.add_child(_label("Actual: " + (s._iname(accessory) if accessory != "" else "ninguno") + ". La mochila da 12 espacios más en el inventario."))
	if accessory != "":
		content.add_child(_btn("Quitar mochila", _acc_remove, Vector2(240, 52)))
	elif int(s.inv.get("mochila", 0)) > 0:
		content.add_child(_btn("Equipar mochila", _acc_put, Vector2(240, 52)))
	else:
		content.add_child(_label("(fabrica una mochila: 10 hilo y 2 pigmento en la mesa)", 18))


# ---------------------------------------------------------------- lógica de la cuadrícula
func _set_size(v: bool) -> void:
	size3 = v
	_clear()


func _clear() -> void:
	for i in 9:
		slot_item[i] = ""
		slot_n[i] = 0
	_render()


func _in_grid(item: String) -> int:
	var n := 0
	for i in 9:
		if slot_item[i] == item:
			n += int(slot_n[i])
	return n


func _put(item: String) -> void:
	if int(s.inv.get(item, 0)) - _in_grid(item) <= 0:
		return
	for i in _n_slots():
		if slot_item[i] == item and slot_n[i] < 64:
			slot_n[i] += 1
			_render()
			return
	for i in _n_slots():
		if slot_item[i] == "":
			slot_item[i] = item
			slot_n[i] = 1
			_render()
			return
	s._toast("No hay casillas libres")


func _take(i: int) -> void:
	if slot_item[i] == "":
		return
	slot_n[i] -= 1
	if slot_n[i] <= 0:
		slot_item[i] = ""
		slot_n[i] = 0
	_render()


func _tally() -> Dictionary:
	var d := {}
	for i in _n_slots():
		if slot_item[i] != "":
			d[slot_item[i]] = int(d.get(slot_item[i], 0)) + int(slot_n[i])
	return d


func _total(r: Dictionary) -> int:
	var n := 0
	for k in r["need"].keys():
		n += int(r["need"][k])
	return n


func _match() -> Dictionary:
	var t := _tally()
	if t.is_empty():
		return {}
	for r in s.RECIPES:
		var need: Dictionary = r["need"]
		if need.size() != t.size():
			continue
		var ok := true
		for k in need.keys():
			if int(t.get(k, 0)) != int(need[k]):
				ok = false
				break
		if ok:
			return r
	return {}


func _do_craft() -> void:
	var r := _match()
	if r.is_empty():
		return
	s._craft(str(r["id"]), "mesa")
	# la cuadrícula se ajusta a lo que queda en el inventario
	for i in 9:
		if slot_item[i] != "":
			var have := int(s.inv.get(slot_item[i], 0))
			if have < slot_n[i]:
				slot_n[i] = have
				if have <= 0:
					slot_item[i] = ""
	_render()


# ---------------------------------------------------------------- extras
func _off_put() -> void:
	s.inv["antorcha"] = int(s.inv.get("antorcha", 0)) - 1
	if int(s.inv["antorcha"]) <= 0:
		s.inv.erase("antorcha")
	offhand = "antorcha"
	s._refresh()
	_render()


func _off_remove() -> void:
	if not s.has_room_for(offhand):
		s._toast("Sin espacio en el inventario")
		return
	s.inv[offhand] = int(s.inv.get(offhand, 0)) + 1
	offhand = ""
	s._refresh()
	_render()


func _acc_put() -> void:
	s.inv["mochila"] = int(s.inv.get("mochila", 0)) - 1
	if int(s.inv["mochila"]) <= 0:
		s.inv.erase("mochila")
	accessory = "mochila"
	s._refresh()
	_render()


func _acc_remove() -> void:
	if s.slots_used(s.inv) > s.CAP_INV:
		s._toast("Vacía espacio antes de quitar la mochila")
		return
	accessory = ""
	s.inv["mochila"] = int(s.inv.get("mochila", 0)) + 1
	s._refresh()
	_render()
