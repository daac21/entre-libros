extends Node
## Modo CREATIVO: volar (subir/bajar), velocidad de vuelo, romper al instante, bloques infinitos,
## cambio de hora, teletransporte y catálogo de bloques por categoría. No toca el guardado:
## lo que construyas se conserva. Estación y clima se cambian desde su panel.

const ItemDB := preload("res://scripts/world3d/item_db.gd")
const SPEEDS := [1.0, 2.0, 4.0]
const HOURS := [["Amanecer", 0.0], ["Día", 0.25], ["Tarde", 0.5], ["Noche", 0.75]]

var s: Node
var active := false
var speed_i := 0
var layer: CanvasLayer
var panel: PanelContainer
var grid_box: VBoxContainer
var tab := "Bloques"
var speed_btn: Button
var _open := false


func setup(surv: Node, hud: CanvasLayer) -> void:
	s = surv
	layer = CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	panel = PanelContainer.new()
	if s.invui != null:
		panel.theme = s.invui.theme
	panel.visible = false
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "Creativo"
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)
	# hora
	var hr := HBoxContainer.new()
	for h in HOURS:
		hr.add_child(_btn(h[0], _set_hour.bind(float(h[1])), 18))
	vb.add_child(hr)
	# vuelo y teletransporte
	var fr := HBoxContainer.new()
	speed_btn = _btn("Vuelo x1", _cycle_speed, 18)
	fr.add_child(speed_btn)
	fr.add_child(_btn("Cabaña", _tp_home, 18))
	fr.add_child(_btn("Subir 30 m", _tp_up, 18))
	vb.add_child(fr)
	var wr := HBoxContainer.new()
	wr.add_child(_btn("Cambiar estación", _next_season, 18))
	wr.add_child(_btn("Cambiar clima", _next_weather, 18))
	vb.add_child(wr)
	# categorías
	var tabs := HBoxContainer.new()
	for c in _cats():
		tabs.add_child(_btn(c, _set_tab.bind(c), 17))
	vb.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 240)
	grid_box = VBoxContainer.new()
	sc.add_child(grid_box)
	vb.add_child(sc)
	vb.add_child(_btn("Cerrar", close, 20))
	layer.add_child(panel)
	_fill()


func _btn(text: String, cb: Callable, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.pressed.connect(cb)
	return b


func _cats() -> Array:
	var out: Array = []
	for id in s.PLACEABLE:
		var c: String = ItemDB.cat(str(id))
		if not (c in out):
			out.append(c)
	return out


func set_active(v: bool) -> void:
	active = v
	s.creative_on = v
	s.player.flying = v
	s.player.fly_mul = SPEEDS[speed_i]
	s.level.touch.fly_buttons = v or s.player.swim
	s.level.touch.show_controls()
	s._toast("Modo creativo: vuela con SALTAR / BAJAR" if v else "Modo supervivencia")
	if not v:
		close()


func toggle() -> void:
	set_active(not active)


func open() -> void:
	if not active or _open or s.panel_open or not s.player.control_enabled:
		return
	_open = true
	s.panel_open = true
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	panel.visible = true
	_fill()
	s._fit_panel(panel)


func close() -> void:
	if not _open:
		return
	_open = false
	panel.visible = false
	s.panel_open = false
	s.player.control_enabled = true
	s.level.touch.show_controls()


func _process(_d: float) -> void:
	if not active:
		return
	if s.hunger != null and s.hunger.value < 100.0:
		s.hunger.set_value(100.0)
	if s.health != null and s.health.value < s.health.MAX:
		s.health.heal(20.0)
	var k: String = s.sel
	if k != "" and (k in s.PLACEABLE) and int(s.inv.get(k, 0)) > 0 and int(s.inv.get(k, 0)) < 32:
		s.inv[k] = 64
		s._refresh()
	if _open:
		s._fit_panel(panel)


func _set_hour(t: float) -> void:
	var dn = s.level.get("daynight")
	if dn != null:
		dn.t = t


func _next_season() -> void:
	if s.weather:
		s.weather.next_season()


func _next_weather() -> void:
	if s.weather:
		s.weather.cycle_weather()


func _cycle_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()
	s.player.fly_mul = SPEEDS[speed_i]
	speed_btn.text = "Vuelo x%d" % int(SPEEDS[speed_i])


func _tp_home() -> void:
	close()
	s._go_home()


func _tp_up() -> void:
	s.player.global_position += Vector3(0, 30, 0)
	s.player.velocity = Vector3.ZERO


func _set_tab(c: String) -> void:
	tab = c
	_fill()


func _fill() -> void:
	if grid_box == null:
		return
	for c in grid_box.get_children():
		c.queue_free()
	var row: HBoxContainer = null
	var n := 0
	for id in s.PLACEABLE:
		var sid := str(id)
		if ItemDB.cat(sid) != tab:
			continue
		if n % 3 == 0:
			row = HBoxContainer.new()
			grid_box.add_child(row)
		var b := _btn(s._iname(sid), _give.bind(sid), 18)
		b.custom_minimum_size = Vector2(170, 44)
		row.add_child(b)
		n += 1


func _give(id: String) -> void:
	var have := int(s.inv.get(id, 0))
	if have < 64:
		if not s.has_room_for(id, 64 - have):
			s._toast("Sin espacio en la barra")
			return
		s.inv[id] = 64
	if s.invui:
		s.invui.sync()
		s.invui.select_item(id)
	s._select(id)
	s._toast("%s x64 (infinito en creativo)" % s._iname(id))
	close()
