extends Control
## Bosque de las Páginas Perdidas — PROVISIONAL hasta la Etapa 4.


func _ready() -> void:
	GameState.current_world = "bosque_paginas_perdidas"
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.14, 0.12)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = "El Bosque de las Páginas Perdidas"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "(Etapa 4: aquí irá el primer bosque)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 24)
	box.add_child(sub)
	var btn := Button.new()
	btn.text = "Volver al menú"
	btn.custom_minimum_size = Vector2(360, 72)
	btn.add_theme_font_size_override("font_size", 30)
	btn.pressed.connect(_on_menu)
	box.add_child(btn)


func _on_menu() -> void:
	SaveSystem.save_game()
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
