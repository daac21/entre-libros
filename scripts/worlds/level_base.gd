extends Node2D
## Base común de los niveles laterales: HUD (objetivo automático desde las misiones),
## diario, avisos, cámara, diálogos y fundidos.
## Los niveles hijos llaman _build_ui() y _setup_camera() desde su _ready().

const TouchControlsScript := preload("res://scripts/ui/touch_controls.gd")
const DialogueBoxScript := preload("res://scripts/ui/dialogue_box.gd")
const JournalScript := preload("res://scripts/ui/journal_panel.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")
const SKETCH_SHADER := preload("res://assets/shaders/sketch_world.gdshader")
const MENU_SCENE := "res://scenes/menus/main_menu.tscn"

var dialogue_file := ""
var dialogue: CanvasLayer
var touch: CanvasLayer
var journal: CanvasLayer
var objective: Label
var fade: ColorRect
var _toast_label: Label
var _toast_queue: Array = []
var _toast_running := false
var _busy := false
var _cam: Camera2D
var _juli_visual: Node2D
var _sketch_rect: ColorRect
var _mat: ShaderMaterial
var _sketch_start := 0.0
var _sketch_strength := 1.0

@onready var juli: Node = $Juli
@onready var decor: Node = $Decor


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		if journal.visible:
			journal.close()
		else:
			_on_menu()


func _build_ui() -> void:
	touch = TouchControlsScript.new()
	add_child(touch)
	dialogue = DialogueBoxScript.new()
	add_child(dialogue)
	dialogue.opened.connect(touch.hide)
	dialogue.closed.connect(touch.show)
	journal = JournalScript.new()
	add_child(journal)
	journal.closed.connect(_on_journal_closed)

	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	objective = Label.new()
	objective.position = Vector2(24, 16)
	objective.add_theme_font_size_override("font_size", 26)
	objective.add_theme_color_override("font_outline_color", Color.BLACK)
	objective.add_theme_constant_override("outline_size", 8)
	hud.add_child(objective)
	hud.add_child(_hud_button("Menú", -150, -20, _on_menu))
	hud.add_child(_hud_button("Diario", -310, -170, _open_journal))

	var toast_layer := CanvasLayer.new()
	toast_layer.layer = 6
	add_child(toast_layer)
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -400
	_toast_label.offset_right = 400
	_toast_label.offset_top = 90
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 30)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast_label.add_theme_constant_override("outline_size", 10)
	_toast_label.modulate.a = 0.0
	toast_layer.add_child(_toast_label)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 1, 1, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)

	EventBus.flag_changed.connect(_on_state_changed)
	EventBus.inventory_changed.connect(_on_state_changed)
	EventBus.quest_started.connect(_on_quest_started)
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.item_collected.connect(_on_item_collected)


func _hud_button(text: String, left: float, right: float, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = left
	b.offset_right = right
	b.offset_top = 16
	b.offset_bottom = 72
	b.pressed.connect(callback)
	return b


func _setup_camera() -> void:
	var cam: Camera2D = juli.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_right = int(decor.W)
	cam.limit_top = 0
	cam.limit_bottom = int(decor.H)
	cam.make_current()
	_cam = cam


# ---------- Efecto de boceto (mundo "sin escribir") ----------

## Todo lo que esté a la derecha de start_x se ve como boceto a lápiz.
## Juli y los objetos importantes se dibujan encima, a color (SketchLift).
func _build_sketch_layer(start_x: float, strength: float = 1.0) -> void:
	_sketch_start = start_x
	var layer := CanvasLayer.new()
	layer.layer = 1  # sobre el mundo, bajo el HUD y los controles
	add_child(layer)
	_sketch_rect = ColorRect.new()
	_sketch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sketch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SKETCH_SHADER
	_mat.set_shader_parameter("sketch_start", start_x)
	_sketch_rect.material = _mat
	layer.add_child(_sketch_rect)
	var top := CanvasLayer.new()
	top.layer = 2
	top.follow_viewport_enabled = true
	top.add_to_group("above_sketch")
	add_child(top)
	_set_sketch_strength(strength)


func _lift_juli() -> void:
	_juli_visual = juli.get_node("Visual")
	SketchLift.lift(_juli_visual, juli)


func _set_sketch_strength(v: float) -> void:
	_sketch_strength = v
	_mat.set_shader_parameter("strength", v)


## Devuelve el color al mundo poco a poco (to = 0.0) o lo vuelve a dibujar (to = 1.0).
func _tween_sketch(to: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_method(_set_sketch_strength, _sketch_strength, to, duration)
	await tw.finished


func _process(_delta: float) -> void:
	if _cam == null or _mat == null:
		return
	var view_w := get_viewport().get_visible_rect().size.x
	var cam_x := _cam.get_screen_center_position().x
	_mat.set_shader_parameter("cam_x", cam_x)
	_mat.set_shader_parameter("view_w", view_w)
	_sketch_rect.visible = _sketch_strength > 0.001 and cam_x + view_w * 0.5 > _sketch_start - 260.0


# ---------- Objetivo, avisos y diario ----------

func _refresh_objective() -> void:
	var t := QuestManager.current_objective()
	objective.text = ("Objetivo: " + t) if t != "" else ""


func _on_state_changed(_x = null) -> void:
	_refresh_objective()


func _on_quest_started(id: String) -> void:
	_toast("Nueva misión: " + QuestManager.get_title(id))
	_refresh_objective()


func _on_quest_completed(id: String) -> void:
	_toast("Misión completada: " + QuestManager.get_title(id))
	_refresh_objective()


func _on_item_collected(id: String) -> void:
	_toast("Recogiste: " + Inventory.item_name(id))


func _toast(text: String) -> void:
	_toast_queue.append(text)
	if _toast_running:
		return
	_toast_running = true
	while not _toast_queue.is_empty():
		_toast_label.text = _toast_queue.pop_front()
		var tw := create_tween()
		tw.tween_property(_toast_label, "modulate:a", 1.0, 0.25)
		tw.tween_interval(1.7)
		tw.tween_property(_toast_label, "modulate:a", 0.0, 0.3)
		await tw.finished
	_toast_running = false


func _open_journal() -> void:
	if _busy or not juli.control_enabled or dialogue.visible or journal.visible:
		return
	_busy = true
	juli.control_enabled = false
	touch.hide()
	journal.open()


func _on_journal_closed() -> void:
	touch.show()
	juli.control_enabled = true
	_busy = false


# ---------- Utilidades de niveles ----------

func _say(key: String, vars: Dictionary = {}) -> void:
	await dialogue.say(DialogueManager.get_lines(dialogue_file, key, vars))


## Conversación corta con Juli bloqueada (letreros, piedras, etc.).
func _talk(key: String) -> void:
	if _busy:
		return
	_busy = true
	juli.control_enabled = false
	await _say(key)
	juli.control_enabled = true
	_busy = false


func _fade_in_from_white(duration: float) -> void:
	fade.color = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, duration)


func _on_menu() -> void:
	SaveSystem.save_game()
	get_tree().change_scene_to_file(MENU_SCENE)
