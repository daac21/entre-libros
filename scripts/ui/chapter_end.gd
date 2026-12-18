extends CanvasLayer
## Pantalla de fin de capítulo.

signal to_library
signal to_menu

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")


func _ready() -> void:
	layer = 28
	visible = false


func open() -> void:
	for c in get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.03, 0.12, 0.93)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var paw_holder := Control.new()
	paw_holder.custom_minimum_size = Vector2(300, 170)
	paw_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(paw_holder)
	var paw := PropVisualScript.new()
	paw.kind = "paw"
	paw.position = Vector2(150, 95)
	paw_holder.add_child(paw)

	box.add_child(_label("Capítulo 1 completado", 58, Color(1.0, 0.85, 0.45)))
	box.add_child(_label("El Bosque de las Páginas Perdidas", 30, Color(0.85, 0.7, 1.0)))
	box.add_child(_label("Candy está a salvo. Una marca mágica brilla en su pañuelo\ny el libro muestra una página nueva, todavía en blanco.", 24, Color(1, 1, 1, 0.85)))
	box.add_child(_label("Fragmentos de página recuperados: 4/4", 22, Color(0.6, 0.9, 1.0)))
	box.add_child(_label("Libro desbloqueado: Capítulo 2 (próximamente)", 22, Color(1.0, 0.85, 0.45)))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	box.add_child(spacer)
	box.add_child(_button("Volver a la biblioteca", func(): to_library.emit()))
	box.add_child(_button("Menú principal", func(): to_menu.emit()))
	visible = true
	for c in get_children():
		if c is Control:
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, 1.2)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 68)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(cb)
	return b


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
