extends Node2D
## Biblioteca (Misión 1: "El libro desconocido").
## Flujo: intro -> Juli llega al fondo -> Candy corre al libro y desaparece ->
## Juli recoge el collar -> toca el libro -> portal al bosque.

const QUEST_ID := "m1_libro_desconocido"
const NEXT_QUEST_ID := "m2_bosque_extrano"
const DIALOGUE_FILE := "biblioteca"
const FOREST_SCENE := "res://scenes/worlds/forest_placeholder.tscn"
const MENU_SCENE := "res://scenes/menus/main_menu.tscn"

const TouchControlsScript := preload("res://scripts/ui/touch_controls.gd")
const DialogueBoxScript := preload("res://scripts/ui/dialogue_box.gd")

@onready var juli: Node = $Juli
@onready var candy: Node = $Candy
@onready var book: Node = $Book
@onready var collar: Node = $Collar
@onready var trigger: Area2D = $CandyTrigger
@onready var decor: Node = $Decor

var dialogue: CanvasLayer
var touch: CanvasLayer
var objective: Label
var fade: ColorRect
var _busy := false


func _ready() -> void:
	GameState.current_world = "biblioteca"
	QuestManager.start_quest(QUEST_ID)
	_build_ui()
	_setup_camera()
	book.interacted.connect(_on_book)
	collar.interacted.connect(_on_collar)
	trigger.body_entered.connect(_on_trigger)
	_restore_state()
	if not GameState.get_flag("intro_seen"):
		GameState.set_flag("intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		_on_menu()


# ---------- Construcción ----------

func _build_ui() -> void:
	touch = TouchControlsScript.new()
	add_child(touch)
	dialogue = DialogueBoxScript.new()
	add_child(dialogue)
	dialogue.opened.connect(touch.hide)
	dialogue.closed.connect(touch.show)

	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	objective = Label.new()
	objective.position = Vector2(24, 16)
	objective.add_theme_font_size_override("font_size", 26)
	objective.add_theme_color_override("font_outline_color", Color.BLACK)
	objective.add_theme_constant_override("outline_size", 8)
	hud.add_child(objective)
	var menu_btn := Button.new()
	menu_btn.text = "Menú"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_font_size_override("font_size", 24)
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -150
	menu_btn.offset_right = -20
	menu_btn.offset_top = 16
	menu_btn.offset_bottom = 72
	menu_btn.pressed.connect(_on_menu)
	hud.add_child(menu_btn)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 1, 1, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)


func _setup_camera() -> void:
	var cam: Camera2D = juli.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_right = int(decor.W)
	cam.limit_top = 0
	cam.limit_bottom = int(decor.H)
	cam.make_current()


func _restore_state() -> void:
	if GameState.get_flag("candy_vanished"):
		candy.remove_from_play()
		if GameState.get_flag("collar_collected"):
			collar.hide_collar()
			_set_objective("Toca el libro misterioso")
		else:
			collar.show_collar(false)
			_set_objective("Recoge el collar de Candy")
	else:
		collar.hide_collar()
		_set_objective("Busca a Candy (sigue hacia la derecha)")


func _set_objective(text: String) -> void:
	objective.text = "Objetivo: " + text


func _say(key: String) -> void:
	await dialogue.say(DialogueManager.get_lines(DIALOGUE_FILE, key))


# ---------- Eventos ----------

func _on_trigger(body: Node) -> void:
	if body != juli or GameState.get_flag("candy_vanished"):
		return
	GameState.set_flag("candy_vanished")
	juli.control_enabled = false
	await _say("candy_near_book")

	# Candy corre hacia el libro
	candy.input_dir = 1.0
	while candy.position.x < book.position.x - 60.0:
		await get_tree().physics_frame
	candy.input_dir = 0.0
	await get_tree().create_timer(0.4).timeout

	# El libro la atrapa
	book.flash()
	await get_tree().create_timer(0.5).timeout
	candy.set_physics_process(false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(candy, "position", book.position + Vector2(0, -100), 0.9)
	tw.tween_property(candy, "scale", Vector2(0.1, 0.1), 0.9)
	tw.tween_property(candy, "modulate:a", 0.0, 0.9)
	await tw.finished
	candy.remove_from_play()

	collar.show_collar(true)
	await _say("candy_gone")
	_set_objective("Recoge el collar de Candy")
	juli.control_enabled = true


func _on_collar(_by: Node) -> void:
	if _busy or GameState.get_flag("collar_collected"):
		return
	_busy = true
	GameState.set_flag("collar_collected")
	Inventory.add_item("collar_candy")
	collar.hide_collar()
	juli.control_enabled = false
	await _say("collar")
	_set_objective("Toca el libro misterioso")
	juli.control_enabled = true
	_busy = false


func _on_book(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	if not GameState.get_flag("collar_collected"):
		await _say("book_locked")
		juli.control_enabled = true
		_busy = false
		return
	await _say("book_open")
	book.flash()
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.0)
	await tw.finished
	WorldManager.unlock_world("bosque_paginas_perdidas")
	QuestManager.complete_quest(QUEST_ID)
	QuestManager.start_quest(NEXT_QUEST_ID)
	GameState.current_world = "bosque_paginas_perdidas"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(FOREST_SCENE)


func _on_menu() -> void:
	SaveSystem.save_game()
	get_tree().change_scene_to_file(MENU_SCENE)
