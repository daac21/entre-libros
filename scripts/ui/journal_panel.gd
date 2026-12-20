extends CanvasLayer
## Diario: misiones activas y completadas, y el inventario con iconos. Se reconstruye al abrirse.

signal closed

const PickupVisualScript := preload("res://scripts/systems/pickup_visual.gd")


func _ready() -> void:
	layer = 25
	visible = false


func open() -> void:
	for c in get_children():
		c.queue_free()
	_build()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.7)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040, 600)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.15, 0.98)
	style.set_corner_radius_all(18)
	style.set_border_width_all(2)
	style.border_color = Color(0.55, 0.38, 0.8)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)
	root.add_child(_label("Diario", 38, Color(1.0, 0.85, 0.45)))

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 30)
	root.add_child(cols)
	cols.add_child(_column("Misiones", _quest_rows()))
	cols.add_child(_column("Inventario", _item_rows()))

	var btn := Button.new()
	btn.text = "Cerrar"
	btn.custom_minimum_size = Vector2(260, 64)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(close)
	root.add_child(btn)


func _column(title: String, rows: Array) -> Control:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	box.add_child(_label(title, 30, Color(0.8, 0.65, 1.0)))
	if rows.is_empty():
		box.add_child(_label("(vacío)", 22, Color(1, 1, 1, 0.5)))
	for r in rows:
		box.add_child(r)
	return scroll


func _quest_rows() -> Array:
	var rows: Array = []
	for q in QuestManager.get_journal():
		rows.append(_label(q["title"], 26, Color(1.0, 0.85, 0.45)))
		for o in q["objectives"]:
			var t: String = "• " + o["text"]
			if o["total"] > 0:
				t += " (%d/%d)" % [o["have"], o["total"]]
			if o["done"]:
				rows.append(_label(t + "  — hecho", 22, Color(0.5, 0.9, 0.55)))
			else:
				rows.append(_label(t, 22, Color.WHITE))
	if not QuestManager.completed.is_empty():
		rows.append(_label("Completadas", 24, Color(0.8, 0.65, 1.0)))
		for id in QuestManager.completed:
			rows.append(_label("• " + QuestManager.get_title(id), 20, Color(0.5, 0.9, 0.55, 0.85)))
	return rows


func _item_rows() -> Array:
	var rows: Array = []
	for id in Inventory.items.keys():
		var n: int = Inventory.items[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(92, 70)
		var icon := PickupVisualScript.new()
		icon.item_id = id
		icon.base = Vector2(46, 35)
		icon.scale = Vector2(1.1, 1.1)
		holder.add_child(icon)
		row.add_child(holder)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name := Inventory.item_name(id) + ("  x%d" % n if n > 1 else "")
		texts.add_child(_label(name, 24, Color(0.6, 0.9, 1.0), 320))
		texts.add_child(_label(Inventory.item_description(id), 18, Color(1, 1, 1, 0.7), 320))
		row.add_child(texts)
		rows.append(row)
	return rows


func _label(text: String, size: int, color: Color, min_w: int = 400) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min_w, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
