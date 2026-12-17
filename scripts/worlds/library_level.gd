extends "res://scripts/worlds/level_base.gd"
## Biblioteca (Misión 1: "El libro desconocido").
## Flujo: intro -> Juli llega al fondo -> Candy corre al libro y desaparece ->
## Juli recoge el collar -> toca el libro -> portal al bosque.

const QUEST_ID := "m1_libro_desconocido"
const FOREST_SCENE := "res://scenes/worlds/forest.tscn"

@onready var candy: Node = $Candy
@onready var book: Node = $Book
@onready var collar: Node = $Collar
@onready var trigger: Area2D = $CandyTrigger


func _ready() -> void:
	dialogue_file = "biblioteca"
	GameState.current_world = "biblioteca"
	_build_ui()
	_setup_camera()
	QuestManager.start_quest(QUEST_ID)
	_refresh_objective()
	book.interacted.connect(_on_book)
	collar.interacted.connect(_on_collar)
	trigger.body_entered.connect(_on_trigger)
	_restore_state()
	if not GameState.get_flag("intro_seen"):
		GameState.set_flag("intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _restore_state() -> void:
	if GameState.get_flag("chapter1_complete"):
		# Capítulo terminado: Candy vuelve a estar junto a Juli.
		collar.hide_collar()
		candy.position = Vector2(330, decor.FLOOR_Y)
		candy.facing = 1
		return
	if GameState.get_flag("candy_vanished"):
		candy.remove_from_play()
		if GameState.get_flag("collar_collected"):
			collar.hide_collar()
		else:
			collar.show_collar(false)
	else:
		collar.hide_collar()


func _on_trigger(body: Node) -> void:
	if body != juli or GameState.get_flag("candy_vanished"):
		return
	GameState.set_flag("candy_vanished")
	juli.control_enabled = false
	await _say("candy_near_book")

	candy.input_dir = 1.0
	while candy.position.x < book.position.x - 60.0:
		await get_tree().physics_frame
	candy.input_dir = 0.0
	await get_tree().create_timer(0.4).timeout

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
	juli.control_enabled = true
	_busy = false


func _on_book(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	if GameState.get_flag("chapter1_complete"):
		await _say("book_after")
		juli.control_enabled = true
		_busy = false
		return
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
	GameState.set_flag("portal_opened")  # completa la misión 1 y arranca la 2
	GameState.current_world = "bosque_paginas_perdidas"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(FOREST_SCENE)
