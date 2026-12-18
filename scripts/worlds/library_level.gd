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

const BookMenuScript := preload("res://scripts/ui/book_menu.gd")
const AngelaScript := preload("res://scripts/worlds/placeholder_angela.gd")
const CouchScript := preload("res://scripts/worlds/library_couch.gd")
const SWIRL_SHADER := preload("res://assets/shaders/portal_swirl.gdshader")
const COUCH_X := 1700.0
var book_menu: CanvasLayer
var couch: Node2D
var angela: Node2D
var _swirl: ColorRect
var _swirl_mat: ShaderMaterial
var _swirl_active := false


func _ready() -> void:
	dialogue_file = "biblioteca"
	GameState.current_world = "biblioteca"
	_build_ui()
	book_menu = BookMenuScript.new()
	add_child(book_menu)
	book_menu.closed.connect(_on_book_menu_closed)
	book_menu.enter_world.connect(_on_enter_world)
	_setup_camera()
	QuestManager.start_quest(QUEST_ID)
	_refresh_objective()
	book.interacted.connect(_on_book)
	collar.interacted.connect(_on_collar)
	trigger.body_entered.connect(_on_trigger)
	_restore_state()
	if GameState.get_flag("chapter1_complete") and not GameState.get_flag("angela_scene_seen"):
		_angela_cinematic()
		return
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
		_setup_angela()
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
		touch.hide()
		book_menu.open()  # sigue ocupado hasta cerrar el libro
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


func _on_book_menu_closed() -> void:
	touch.show()
	juli.control_enabled = true
	_busy = false


# ---------- Capítulo 2: Ángela y el paso al mundo 3D ----------

func _setup_angela() -> void:
	couch = CouchScript.new()
	couch.position = Vector2(COUCH_X, decor.FLOOR_Y)
	add_child(couch)
	move_child(couch, decor.get_index() + 1)
	angela = AngelaScript.new()
	angela.position = Vector2(COUCH_X - 70.0, decor.FLOOR_Y)
	angela.scale.x = -1.0
	add_child(angela)
	move_child(angela, couch.get_index() + 1)


## Mueve a un personaje hacia x durante una escena automática; salta solo si se atora con un obstáculo.
func _step_toward(ch: Node, x: float, state: Dictionary) -> void:
	var dir := signf(x - ch.position.x)
	var jump := false
	if absf(ch.velocity.x) < 25.0 and ch.is_on_floor():
		state["stuck"] = state.get("stuck", 0.0) + get_physics_process_delta_time()
		if state["stuck"] > 0.15:
			jump = true
			state["stuck"] = 0.0
	else:
		state["stuck"] = 0.0
	ch.set_input(dir, jump)


func _walk_juli_to(x: float) -> void:
	var js := {}
	var cs := {}
	while absf(juli.position.x - x) > 6.0:
		_step_toward(juli, x, js)
		var cx: float = juli.position.x - 90.0
		if absf(cx - candy.position.x) > 18.0:
			_step_toward(candy, cx, cs)
		else:
			candy.set_input(0.0, false)
		await get_tree().physics_frame
	juli.set_input(0.0, false)
	candy.set_input(0.0, false)
	await get_tree().physics_frame


func _angela_cinematic() -> void:
	_busy = true
	GameState.set_flag("angela_scene_seen")
	touch.hide()
	objective.get_parent().hide()   # sin HUD durante la escena
	$PlayerController.set_physics_process(false)
	var cam: Camera2D = juli.get_node("Camera2D")
	cam.limit_bottom = int(decor.H) + 160   # deja bajar la cámara sin mostrar el vacío
	create_tween().tween_property(cam, "offset", Vector2(0, 150), 1.5)  # personajes arriba, el diálogo no los tapa
	await get_tree().create_timer(0.8).timeout
	# 1) Juli y Candy se acercan a Ángela
	var zt := create_tween()
	zt.tween_property(cam, "zoom", Vector2(1.2, 1.2), 3.0).set_trans(Tween.TRANS_SINE)
	await _walk_juli_to(COUCH_X - 300.0)
	angela.smile = 1.0
	await _cine_say("angela_1")
	# 2) Juli se sienta junto a Ángela y Candy se acomoda cerca
	await _walk_juli_to(COUCH_X + 62.0)
	juli.facing = -1
	candy.facing = -1
	var jv := juli.get_node("Visual")
	jv.pose = "sit"
	await _walk_candy_to(COUCH_X - 235.0)
	candy.get_node("Visual").pose = "lie"
	await get_tree().create_timer(0.6).timeout
	await _cine_say("angela_2")
	# 3) el libro empieza a iluminarse
	var gt := create_tween()
	gt.tween_property(angela, "book_glow", 1.0, 2.2)
	await get_tree().create_timer(1.4).timeout
	await _cine_say("angela_3")
	angela.pointing = true
	await _cine_say("angela_4")
	# 4) la cámara se acerca al libro y comienza la transición
	var book_w: Vector2 = angela.book_world()
	_build_swirl()
	_swirl_active = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam, "zoom", Vector2(3.6, 3.6), 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "offset", book_w - (juli.global_position + cam.position), 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_swirl_mat, "shader_parameter/amount", 1.0, 2.4).set_delay(1.0)
	await tw.finished
	var fw := create_tween()
	fw.tween_property(fade, "color:a", 1.0, 0.7)
	await fw.finished
	_enter_3d()


func _cine_say(key: String) -> void:
	await _say(key)
	touch.hide()


func _walk_candy_to(x: float) -> void:
	var cs := {}
	while absf(candy.position.x - x) > 8.0:
		_step_toward(candy, x, cs)
		await get_tree().physics_frame
	candy.set_input(0.0, false)


func _build_swirl() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 28
	add_child(layer)
	_swirl = ColorRect.new()
	_swirl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_swirl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swirl_mat = ShaderMaterial.new()
	_swirl_mat.shader = SWIRL_SHADER
	_swirl_mat.set_shader_parameter("amount", 0.0)
	_swirl.material = _swirl_mat
	layer.add_child(_swirl)


func _process(_delta: float) -> void:
	super._process(_delta)
	if _swirl_active and _swirl_mat and angela:
		var vp := get_viewport()
		var size := vp.get_visible_rect().size
		var uv: Vector2 = (vp.get_canvas_transform() * angela.book_world()) / size
		_swirl_mat.set_shader_parameter("center", uv)
		_swirl_mat.set_shader_parameter("aspect", size.x / size.y)


func _enter_3d() -> void:
	WorldManager.unlock_world("cabana_3d")
	GameState.current_world = "cabana_3d"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(WorldManager.scene_for("cabana_3d"))


func _on_enter_world(world_id: String) -> void:
	book_menu.close()
	GameState.current_world = world_id
	SaveSystem.save_game()
	get_tree().change_scene_to_file(WorldManager.scene_for(world_id))
