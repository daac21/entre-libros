extends "res://scripts/worlds/level_base.gd"
## Primer bosque (Misiones 2 y 3): puente roto, fragmentos de página, Búho Archivista y santuario.
## Pasado el río, el mundo está "sin escribir": se ve como boceto a lápiz.

const QUEST_ID := "m2_bosque_extrano"
const M3_ID := "m3_recuerdos_perdidos"
const SKETCH_START := 2850.0
const CHECKPOINTS := [200.0, 2150.0, 2950.0, 3900.0]
const FRAGMENTS_TOTAL := 4

@onready var stone: Node = $Stone
@onready var sign_post: Node = $Sign
@onready var gate: Node = $Gate
@onready var owl: Node = $Owl

var _checkpoint := 200.0


func _ready() -> void:
	dialogue_file = "bosque"
	GameState.current_world = "bosque_paginas_perdidas"
	_build_ui()
	_build_sketch_layer(SKETCH_START)
	_setup_camera()
	_lift_juli()
	QuestManager.start_quest(QUEST_ID)
	_refresh_objective()
	stone.interacted.connect(func(_by): _talk("piedra"))
	sign_post.interacted.connect(func(_by): _talk("letrero"))
	owl.interacted.connect(_on_owl)
	gate.interacted.connect(_on_gate)
	_fade_in_from_white(1.2)
	if not GameState.get_flag("forest_intro_seen"):
		GameState.set_flag("forest_intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _physics_process(_delta: float) -> void:
	# Al caer al río, Juli "se hunde" (se oculta bajo el agua).
	var in_gap: bool = juli.position.x > decor.GAP_X0 and juli.position.x < decor.GAP_X1
	_juli_visual.visible = not (in_gap and juli.position.y > decor.WATER_Y + 30.0)
	if juli.is_on_floor():
		for cp in CHECKPOINTS:
			if juli.position.x >= cp:
				_checkpoint = cp
	if juli.position.y > decor.H + 60.0:
		_respawn()


func _respawn() -> void:
	juli.position = Vector2(_checkpoint, decor.FLOOR_Y)
	juli.velocity = Vector2.ZERO
	_juli_visual.visible = true
	fade.color = Color(0.2, 0.5, 0.7, 0.7)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.6)


func _on_owl(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	if GameState.get_flag("owl_helped"):
		await _say("owl_done")
	elif Inventory.has_item("monoculo_buho"):
		Inventory.remove_item("monoculo_buho")
		GameState.set_flag("picked_fragmento_luna")
		Inventory.add_item("fragmento_luna")
		GameState.set_flag("owl_helped")
		await _say("owl_thanks")
	elif GameState.get_flag("owl_met"):
		await _say("owl_waiting")
	else:
		GameState.set_flag("owl_met")
		await _say("owl_intro")
	juli.control_enabled = true
	_busy = false


func _on_gate(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	var first := not GameState.get_flag("forest_gate_seen")
	if first:
		await _say("gate")
		GameState.set_flag("forest_gate_seen")  # completa la misión 2 y arranca la 3
		SaveSystem.save_game()
	if QuestManager.is_completed(M3_ID):
		await _say("gate_open")
		await _enter_sanctuary()
		return
	if not first:
		var missing := FRAGMENTS_TOTAL - Inventory.count_prefix("fragmento_")
		await _say("gate_missing", {"missing": missing})
	juli.control_enabled = true
	_busy = false


func _enter_sanctuary() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.0)
	await tw.finished
	WorldManager.unlock_world("santuario_olvidado")
	GameState.current_world = "santuario_olvidado"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(WorldManager.scene_for("santuario_olvidado"))
