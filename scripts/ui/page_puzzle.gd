extends CanvasLayer
## Acertijo de la página final: ordenar los 4 fragmentos según la historia de los murales.
## La solución sale de res://data/puzzles/pagina_final.json (se edita sin tocar código).

signal solved
signal failed(count: int)
signal closed

const PickupVisualScript := preload("res://scripts/systems/pickup_visual.gd")
const PUZZLE_PATH := "res://data/puzzles/pagina_final.json"
const DISPLAY_ORDER := ["fragmento_luna", "fragmento_arbol", "fragmento_raiz", "fragmento_rio"]

var _order: Array = []
var _hint_after := 2
var _placed: Array = []
var _failures := 0
var _hint_on := false
var _locked := false
var _slot_boxes: Array = []
var _buttons := {}
var _msg: Label
var _hint_btn: Button


func _ready() -> void:
	layer = 24
	visible = false
	if FileAccess.file_exists(PUZZLE_PATH):
		var f := FileAccess.open(PUZZLE_PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(d) == TYPE_DICTIONARY:
			_order = d.get("order", [])
			_hint_after = int(d.get("hint_after_failures", 2))


func open() -> void:
	for c in get_children():
		c.queue_free()
	_placed = []
	_hint_on = false
	_locked = false
	_build()
	_refresh()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _build() -> void:
	_slot_boxes = []
	_buttons = {}
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.75)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040, 620)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.15, 0.98)
	style.set_corner_radius_all(18)
	style.set_border_width_all(2)
	style.border_color = Color(0.85, 0.65, 0.3)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)
	root.add_child(_label("La página final", 38, Color(1.0, 0.85, 0.45)))
	root.add_child(_label("Ordena los fragmentos como la historia del bosque (de primero a último).", 22, Color(1, 1, 1, 0.8)))

	var slots := HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 20)
	root.add_child(slots)
	for i in 4:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(150, 150)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.17, 0.12, 0.24)
		st.set_corner_radius_all(12)
		st.set_border_width_all(2)
		st.border_color = Color(0.55, 0.4, 0.75)
		box.add_theme_stylebox_override("panel", st)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(146, 146)
		box.add_child(holder)
		slots.add_child(box)
		_slot_boxes.append(holder)
		var n := _label(str(i + 1), 22, Color(1, 1, 1, 0.35))
		n.position = Vector2(8, 4)
		holder.add_child(n)

	root.add_child(_label("Fragmentos", 24, Color(0.8, 0.65, 1.0)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	root.add_child(row)
	for id in DISPLAY_ORDER:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 150)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_pick.bind(id))
		var v := PickupVisualScript.new()
		v.item_id = id
		v.base = Vector2(75, 75)
		v.scale = Vector2(1.5, 1.5)
		b.add_child(v)
		row.add_child(b)
		_buttons[id] = b

	_msg = _label("", 24, Color(1.0, 0.7, 0.5))
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_msg)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 20)
	root.add_child(actions)
	actions.add_child(_button("Reiniciar", _on_reset))
	_hint_btn = _button("Pista", _on_hint)
	_hint_btn.visible = false
	actions.add_child(_hint_btn)
	actions.add_child(_button("Cerrar", close))


func _refresh() -> void:
	for i in 4:
		var holder: Control = _slot_boxes[i]
		for c in holder.get_children():
			if c is Node2D:
				c.queue_free()
		if i < _placed.size():
			var v := PickupVisualScript.new()
			v.item_id = _placed[i]
			v.base = Vector2(73, 73)
			v.scale = Vector2(1.5, 1.5)
			holder.add_child(v)
	var next_id: String = ""
	if _hint_on and _placed.size() < _order.size():
		next_id = str(_order[_placed.size()])
	for id in _buttons.keys():
		var b: Button = _buttons[id]
		var used: bool = id in _placed
		b.disabled = used
		b.modulate = Color(1, 1, 1, 0.3) if used else (Color(1.5, 1.3, 0.6) if id == next_id else Color.WHITE)
	_hint_btn.visible = _failures >= _hint_after


func _on_pick(id: String) -> void:
	if _locked or id in _placed or _placed.size() >= 4:
		return
	_placed.append(id)
	_msg.text = ""
	_refresh()
	if _placed.size() == 4:
		_check()


func _check() -> void:
	_locked = true
	if _placed == _order:
		_msg.text = "¡Las páginas encajan!"
		_msg.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
		await get_tree().create_timer(0.8).timeout
		solved.emit()
		return
	_failures += 1
	_msg.text = "Las páginas se agitan... ese no es el orden de la historia."
	failed.emit(_failures)
	await get_tree().create_timer(1.3).timeout
	if not visible:
		return
	_placed = []
	_locked = false
	_refresh()


func _on_reset() -> void:
	if _locked:
		return
	_placed = []
	_msg.text = ""
	_refresh()


func _on_hint() -> void:
	_hint_on = true
	_refresh()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 60)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	return b


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
