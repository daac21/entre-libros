extends CanvasLayer
## Caja de diálogo sencilla. Uso:  await dialogue.say(["Juli: Hola", "Candy: ¡Guau!"])
## Avanza con toque en pantalla, ACCIÓN o SALTAR.

signal opened
signal closed
signal advance_requested

var _name_label: Label
var _text_label: Label


func _ready() -> void:
	layer = 20
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var catcher := Button.new()
	catcher.flat = true
	catcher.focus_mode = Control.FOCUS_NONE
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.pressed.connect(func(): advance_requested.emit())
	root.add_child(catcher)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = -190
	panel.offset_bottom = -24
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.12, 0.93)
	style.set_corner_radius_all(16)
	style.set_border_width_all(2)
	style.border_color = Color(0.55, 0.38, 0.8)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 26)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	box.add_child(_name_label)

	_text_label = Label.new()
	_text_label.add_theme_font_size_override("font_size", 28)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_text_label)

	var hint := Label.new()
	hint.text = "Toca para continuar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	box.add_child(hint)


func say(lines: Array) -> void:
	if lines.is_empty():
		return
	visible = true
	opened.emit()
	for raw in lines:
		var speaker := ""
		var text := str(raw)
		var idx := text.find(": ")
		if idx > 0 and idx < 14:
			speaker = text.substr(0, idx)
			text = text.substr(idx + 2)
		_name_label.text = speaker
		_name_label.visible = speaker != ""
		_text_label.text = text
		await advance_requested
	visible = false
	# Espera 2 frames de física para que la misma pulsación no active otra interacción.
	await get_tree().physics_frame
	await get_tree().physics_frame
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		advance_requested.emit()
		get_viewport().set_input_as_handled()
