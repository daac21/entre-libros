extends "res://scripts/worlds/level_base.gd"
## Primer bosque (Misión 2: "El bosque extraño").
## Camina, salta, sigue las huellas, cruza el puente roto y llega al santuario sellado.
## Pasado el río, el mundo está "sin escribir": se ve como boceto a lápiz.

const QUEST_ID := "m2_bosque_extrano"
const NEXT_QUEST_ID := "m3_recuerdos_perdidos"
const SKETCH_SHADER := preload("res://assets/shaders/sketch_world.gdshader")
const SKETCH_START := 2850.0
const CHECKPOINTS := [200.0, 2150.0, 2950.0, 3900.0]

@onready var stone: Node = $Stone
@onready var sign_post: Node = $Sign
@onready var gate: Node = $Gate

var _checkpoint := 200.0
var _sketch_rect: ColorRect
var _mat: ShaderMaterial
var _cam: Camera2D
var _juli_visual: Node2D


func _ready() -> void:
	dialogue_file = "bosque"
	GameState.current_world = "bosque_paginas_perdidas"
	QuestManager.start_quest(QUEST_ID)
	_build_ui()
	_build_sketch_layer()
	_setup_camera()
	_cam = juli.get_node("Camera2D")
	_lift_juli_above_sketch()
	stone.interacted.connect(func(_by): _talk("piedra"))
	sign_post.interacted.connect(func(_by): _talk("letrero"))
	gate.interacted.connect(_on_gate)
	if GameState.get_flag("forest_gate_seen"):
		_set_objective("Reúne los fragmentos de página (próxima etapa)")
	else:
		_set_objective("Sigue las huellas de Candy")
	_fade_in_from_white(1.2)
	if not GameState.get_flag("forest_intro_seen"):
		GameState.set_flag("forest_intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _build_sketch_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1  # por encima del mundo, por debajo del HUD y los controles
	add_child(layer)
	_sketch_rect = ColorRect.new()
	_sketch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sketch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SKETCH_SHADER
	_mat.set_shader_parameter("sketch_start", SKETCH_START)
	_sketch_rect.material = _mat
	layer.add_child(_sketch_rect)


## Juli se dibuja en una capa SOBRE el boceto, para conservar su color.
func _lift_juli_above_sketch() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	layer.follow_viewport_enabled = true
	add_child(layer)
	_juli_visual = juli.get_node("Visual")
	_juli_visual.reparent(layer, false)
	var rt := RemoteTransform2D.new()
	rt.update_scale = false
	rt.update_rotation = false
	juli.add_child(rt)
	rt.remote_path = rt.get_path_to(_juli_visual)


func _process(_delta: float) -> void:
	if _cam == null:
		return
	var view_w := get_viewport().get_visible_rect().size.x
	var cam_x := _cam.get_screen_center_position().x
	_mat.set_shader_parameter("cam_x", cam_x)
	_mat.set_shader_parameter("view_w", view_w)
	# Solo se procesa el efecto cuando el boceto puede verse en pantalla.
	_sketch_rect.visible = cam_x + view_w * 0.5 > SKETCH_START - 260.0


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


func _on_gate(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	await _say("gate")
	if not GameState.get_flag("forest_gate_seen"):
		GameState.set_flag("forest_gate_seen")
		QuestManager.complete_quest(QUEST_ID)
		QuestManager.start_quest(NEXT_QUEST_ID)
		SaveSystem.save_game()
	_set_objective("Reúne los fragmentos de página (próxima etapa)")
	juli.control_enabled = true
	_busy = false
