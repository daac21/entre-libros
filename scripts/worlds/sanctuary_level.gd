extends "res://scripts/worlds/level_base.gd"
## Santuario Olvidado (Misiones 4 y 5): sombras, murales y la página final.
##  Sala 1: sombras (evitar / lámpara / palanca)  ->  Sala 2: murales  ->  Sala 3: acertijo.
## El santuario empieza como boceto; al restaurar la página, el color regresa.

const PagePuzzleScript := preload("res://scripts/ui/page_puzzle.gd")
const CHECKPOINTS := [200.0, 1950.0, 3700.0]
const MURAL_IDS := ["raiz", "arbol", "rio", "luna"]
const FRAGMENT_IDS := ["fragmento_raiz", "fragmento_arbol", "fragmento_rio", "fragmento_luna"]

@onready var lamps: Array = [$Lamp1, $Lamp2]
@onready var lever: Node = $Lever
@onready var altar: Node = $Altar
@onready var chamber: Node = $Chamber
@onready var murals: Array = [$MuralLuna, $MuralRaiz, $MuralRio, $MuralArbol]

var puzzle: CanvasLayer
var _checkpoint := 200.0


func _ready() -> void:
	dialogue_file = "santuario"
	GameState.current_world = "santuario_olvidado"
	_build_ui()
	puzzle = PagePuzzleScript.new()
	add_child(puzzle)
	puzzle.solved.connect(_on_puzzle_solved)
	puzzle.failed.connect(_on_puzzle_failed)
	puzzle.closed.connect(_on_puzzle_closed)
	var restored := GameState.get_flag("page_restored")
	_build_sketch_layer(-1000.0, 0.0 if restored else 1.0)
	_setup_camera()
	_lift_juli()
	QuestManager.start_quest("m4_criaturas_sombras")
	GameState.set_flag("sanctuary_entered")
	_refresh_objective()
	for lamp in lamps:
		lamp.interacted.connect(_on_lamp.bind(lamp))
	lever.interacted.connect(_on_lever)
	for m in murals:
		m.interacted.connect(_on_mural.bind(m))
	altar.interacted.connect(_on_altar)
	chamber.interacted.connect(_on_chamber)
	for s in get_tree().get_nodes_in_group("shadows"):
		s.caught.connect(_on_shadow_caught)
	_fade_in_from_white(1.2)
	if not GameState.get_flag("sanctuary_intro_seen"):
		GameState.set_flag("sanctuary_intro_seen")
		juli.control_enabled = false
		await _say("intro")
		juli.control_enabled = true


func _physics_process(_delta: float) -> void:
	if juli.is_on_floor():
		for cp in CHECKPOINTS:
			if juli.position.x >= cp:
				_checkpoint = cp


# ---------- Sala 1: sombras ----------

func _on_lamp(_by: Node, lamp: Node) -> void:
	lamp.activate()
	var stopped := 0
	for s in get_tree().get_nodes_in_group("shadows"):
		if absf(s.global_position.x - lamp.global_position.x) < lamp.radius:
			s.stun(lamp.duration)
			stopped += 1
	_toast("La luz detiene a las sombras unos segundos" if stopped > 0 else "La lámpara brilla, pero no hay sombras cerca")


func _on_shadow_caught() -> void:
	juli.position = Vector2(_checkpoint, decor.FLOOR_Y)
	juli.velocity = Vector2.ZERO
	fade.color = Color(0.1, 0.0, 0.2, 0.8)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.7)
	_toast("Las sombras te alcanzaron... ¡inténtalo otra vez!")


func _on_lever(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	lever.pull()
	await get_tree().create_timer(0.5).timeout
	fade.color = Color(1, 1, 1, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.8, 0.15)
	tw.tween_property(fade, "color:a", 0.0, 0.6)
	for s in get_tree().get_nodes_in_group("shadows"):
		s.dissolve()
	GameState.set_flag("shadows_cleared")  # completa la misión 4, arranca la 5 y abre el sello
	await _say("lever")
	juli.control_enabled = true
	_busy = false


# ---------- Sala 2: murales ----------

func _on_mural(_by: Node, mural: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	await _say("mural_" + mural.mural_id)
	mural.mark_seen()
	GameState.set_flag("mural_seen_" + mural.mural_id)
	var all_seen := true
	for id in MURAL_IDS:
		if not GameState.get_flag("mural_seen_" + id):
			all_seen = false
	if all_seen and not GameState.get_flag("murals_seen"):
		GameState.set_flag("murals_seen")  # abre el sello de la sala 3
		_toast("Un mecanismo se activa: el sello del fondo se abre")
	juli.control_enabled = true
	_busy = false


# ---------- Sala 3: la página final ----------

func _on_altar(_by: Node) -> void:
	if _busy:
		return
	if GameState.get_flag("page_restored"):
		_talk("altar_done")
		return
	for id in FRAGMENT_IDS:
		if not Inventory.has_item(id):
			_talk("altar_missing")
			return
	_busy = true
	juli.control_enabled = false
	touch.hide()
	puzzle.open()


func _on_puzzle_closed() -> void:
	touch.show()
	juli.control_enabled = true
	_busy = false


func _on_puzzle_failed(_count: int) -> void:
	_toast("Las páginas se agitan...")
	if _cam == null:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(_cam, "offset", Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.05)
	tw.tween_property(_cam, "offset", Vector2.ZERO, 0.05)


func _on_puzzle_solved() -> void:
	puzzle.close()
	_busy = true
	juli.control_enabled = false
	touch.hide()
	for id in FRAGMENT_IDS:
		Inventory.remove_item(id)
	altar.set_restored(true)
	fade.color = Color(1, 1, 1, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.85, 0.5)
	tw.tween_property(fade, "color:a", 0.0, 1.0)
	GameState.set_flag("page_restored")  # completa la misión 5, arranca la 6 y abre la cámara
	await _tween_sketch(0.0, 3.0)
	await _say("solved")
	SaveSystem.save_game()
	touch.show()
	juli.control_enabled = true
	_busy = false


func _on_chamber(_by: Node) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	await _say("chamber")
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.0)
	await tw.finished
	WorldManager.unlock_world("camara_candy")
	GameState.current_world = "camara_candy"
	SaveSystem.save_game()
	get_tree().change_scene_to_file(WorldManager.scene_for("camara_candy"))
