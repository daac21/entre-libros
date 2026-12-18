extends CanvasLayer
## El Libro: lista de capítulos (completado / desbloqueado / bloqueado).
## Los capítulos salen de res://data/worlds/chapters.json.

signal closed
signal enter_world(world_id: String)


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
	dim.color = Color(0.04, 0.02, 0.08, 0.85)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040, 520)
	panel.add_theme_stylebox_override("panel", _style(Color(0.1, 0.07, 0.15, 0.98), Color(0.55, 0.38, 0.8), 22))
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	panel.add_child(root)
	root.add_child(_label("El Libro", 42, Color(1.0, 0.85, 0.45)))
	root.add_child(_label("Cada página es un mundo.", 22, Color(1, 1, 1, 0.7)))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)
	for ch in WorldManager.get_chapters():
		row.add_child(_card(ch))
	var btn := Button.new()
	btn.text = "Cerrar"
	btn.custom_minimum_size = Vector2(260, 64)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(close)
	root.add_child(btn)


func _card(ch: Dictionary) -> Control:
	var req := str(ch.get("requires_flag", ""))
	var unlocked := req == "" or GameState.get_flag(req)
	var done := GameState.get_flag(str(ch.get("complete_flag", "")))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(450, 300)
	var border := Color(0.5, 0.9, 0.6) if done else (Color(1.0, 0.85, 0.45) if unlocked else Color(0.4, 0.4, 0.5))
	card.add_theme_stylebox_override("panel", _style(Color(0.15, 0.11, 0.22), border, 16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(_label("Capítulo %d" % int(ch.get("number", 0)), 24, Color(0.8, 0.65, 1.0)))
	var title := str(ch.get("title", "???")) if unlocked else "???"
	box.add_child(_label(title, 30, Color.WHITE))
	box.add_child(_label(str(ch.get("teaser", "")) if unlocked else "Esta página sigue sellada.", 20, Color(1, 1, 1, 0.7)))
	var status := "Completado" if done else (("Disponible" if ch.has("world") else "Desbloqueado — próximamente") if unlocked else "Bloqueado")
	box.add_child(_label(status, 24, border))
	if unlocked and ch.has("world"):
		var enter := Button.new()
		enter.text = "Entrar"
		enter.custom_minimum_size = Vector2(220, 56)
		enter.focus_mode = Control.FOCUS_NONE
		enter.add_theme_font_size_override("font_size", 26)
		var wid := str(ch["world"])
		enter.pressed.connect(func(): enter_world.emit(wid))
		box.add_child(enter)
	return card


func _style(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(16)
	st.set_border_width_all(2)
	st.border_color = border
	st.set_content_margin_all(margin)
	return st


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
