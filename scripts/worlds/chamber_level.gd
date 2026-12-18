extends "res://scripts/worlds/level_base.gd"
## Cámara de Candy (Misión 6): cruzar el foso, liberar a Candy y cerrar el capítulo.

const ChapterEndScript := preload("res://scripts/ui/chapter_end.gd")
const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const QUEST_ID := "m6_rescate_candy"
const CHECKPOINTS := [200.0, 1150.0]

@onready var candy: Node = $Candy
@onready var cage: Node = $Cage

var chapter_end: CanvasLayer
var _checkpoint := 200.0


func _ready() -> void:
	dialogue_file = "camara"
	GameState.current_world = "camara_candy"
	_build_ui()
	chapter_end = ChapterEndScript.new()
	add_child(chapter_end)
	chapter_end.to_library.connect(_to_library)
	chapter_end.to_menu.connect(_on_menu)
	_setup_camera()
	QuestManager.start_quest(QUEST_ID)
	_refresh_objective()
	candy.facing = -1
	cage.interacted.connect(_on_cage)
	if GameState.get_flag("candy_freed"):
		# Se salió justo antes de cerrar el capítulo.
		candy.position.x = juli.position.x + 90.0
		_show_end()
		return
	_fade_in_from_white(1.2)
	if not GameState.get_flag("chamber_intro_seen"):
		GameState.set_flag("chamber_intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _physics_process(_delta: float) -> void:
	if juli.is_on_floor():
		for cp in CHECKPOINTS:
			if juli.position.x >= cp:
				_checkpoint = cp
	if juli.position.y > decor.H + 60.0:
		juli.position = Vector2(_checkpoint, decor.FLOOR_Y)
		juli.velocity = Vector2.ZERO
		fade.color = Color(0.3, 0.1, 0.5, 0.7)
		var tw := create_tween()
		tw.tween_property(fade, "color:a", 0.0, 0.6)


func _on_cage(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	if Inventory.has_item("collar_candy"):
		await _say("cage_collar")
		Inventory.remove_item("collar_candy")
	else:
		await _say("cage_nocollar")
	cage.release()
	await get_tree().create_timer(1.6).timeout
	GameState.set_flag("candy_freed")  # completa la misión 6

	# Candy corre hacia Juli y salta de alegría
	candy.input_dir = -1.0
	while candy.position.x > juli.position.x + 80.0:
		await get_tree().physics_frame
	candy.input_dir = 0.0
	candy.set_input(0.0, true)
	var hearts := PropVisualScript.new()
	hearts.kind = "hearts"
	hearts.position = juli.position + Vector2(45, 0)
	add_child(hearts)
	var tw := create_tween()
	tw.tween_property(hearts, "lit", 1.0, 2.2)
	await _say("reunion")
	hearts.queue_free()
	await _show_end()


func _show_end() -> void:
	GameState.set_flag("chapter1_complete")
	WorldManager.unlock_world("capitulo_2")
	GameState.current_world = "biblioteca"
	SaveSystem.save_game()
	juli.control_enabled = false
	touch.hide()
	chapter_end.open()


func _to_library() -> void:
	GameState.current_world = "biblioteca"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(WorldManager.scene_for("biblioteca"))
