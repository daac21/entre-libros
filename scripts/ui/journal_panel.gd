extends CanvasLayer
## Diario: misiones activas y mochila. Se reconstruye cada vez que se abre.

signal closed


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
	cols.add_child(_column("Misiones", _quest_lines()))
	cols.add_child(_column("Mochila", _item_lines()))

	var btn := Button.new()
	btn.text = "Cerrar"
	btn.custom_minimum_size = Vector2(260, 64)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(close)
	root.add_child(btn)


func _column(title: String, lines: Array) -> Control:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	box.add_child(_label(title, 30, Color(0.8, 0.65, 1.0)))
	if lines.is_empty():
		box.add_child(_label("(vacío)", 22, Color(1, 1, 1, 0.5)))
	for l in lines:
		box.add_child(_label(l["text"], l.get("size", 22), l.get("color", Color.WHITE)))
	return scroll


func _quest_lines() -> Array:
	var out: Array = []
	for q in QuestManager.get_journal():
		out.append({"text": q["title"], "size": 26, "color": Color(1.0, 0.85, 0.45)})
		for o in q["objectives"]:
			var t: String = "• " + o["text"]
			if o["total"] > 0:
				t += " (%d/%d)" % [o["have"], o["total"]]
			if o["done"]:
				out.append({"text": t + "  — hecho", "color": Color(0.5, 0.9, 0.55)})
			else:
				out.append({"text": t})
	return out


func _item_lines() -> Array:
	var out: Array = []
	for id in Inventory.items.keys():
		var n: int = Inventory.items[id]
		var name := Inventory.item_name(id) + ("  x%d" % n if n > 1 else "")
		out.append({"text": name, "size": 24, "color": Color(0.6, 0.9, 1.0)})
		out.append({"text": Inventory.item_description(id), "size": 18, "color": Color(1, 1, 1, 0.7)})
	return out


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
