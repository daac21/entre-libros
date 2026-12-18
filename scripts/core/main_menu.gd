extends Control
## Menú principal. "Nueva aventura" pide confirmación si ya hay una partida guardada.

@onready var btn_new: Button = $Center/Box/BtnNew
@onready var btn_continue: Button = $Center/Box/BtnContinue
@onready var btn_test3d: Button = $Center/Box/BtnTest3D
@onready var btn_quit: Button = $Center/Box/BtnQuit

var _confirm: Control


func _ready() -> void:
	btn_new.pressed.connect(_on_new)
	btn_continue.pressed.connect(_on_continue)
	btn_test3d.pressed.connect(_on_test_3d)
	btn_quit.pressed.connect(func(): get_tree().quit())
	var has := SaveSystem.has_save()
	btn_continue.disabled = not has
	if has:
		btn_continue.text = "Continuar\n" + SaveSystem.summary()
		btn_continue.custom_minimum_size = Vector2(360, 100)
		btn_continue.add_theme_font_size_override("font_size", 26)


func _on_new() -> void:
	if SaveSystem.has_save():
		_show_confirm()
	else:
		_start_new()


func _start_new() -> void:
	SaveSystem.new_game()
	WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


## Abre el mundo 3D sin tocar la partida guardada (para probarlo rápido).
func _on_test_3d() -> void:
	WorldManager.direct_test = true
	WorldManager.go_to_scene(WorldManager.scene_for("cabana_3d"))


func _on_continue() -> void:
	if SaveSystem.load_game():
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


func _show_confirm() -> void:
	if _confirm:
		return
	_confirm = Control.new()
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.78)
	_confirm.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.15, 0.98)
	style.set_corner_radius_all(18)
	style.set_border_width_all(2)
	style.border_color = Color(0.85, 0.5, 0.4)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	box.add_child(_label("¿Empezar una aventura nueva?", 36, Color(1.0, 0.85, 0.45)))
	box.add_child(_label("Se borrará tu partida guardada (%s)." % SaveSystem.summary(), 24, Color(1, 1, 1, 0.85)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	row.add_child(_button("Cancelar", _hide_confirm))
	row.add_child(_button("Sí, empezar de nuevo", _start_new))


func _hide_confirm() -> void:
	if _confirm:
		_confirm.queue_free()
		_confirm = null


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 68)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	return b


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(620, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
