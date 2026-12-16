extends Node2D
## Base común de los niveles laterales: HUD, cámara, diálogos, fundidos y menú.
## Los niveles hijos llaman _build_ui() y _setup_camera() desde su _ready().

const TouchControlsScript := preload("res://scripts/ui/touch_controls.gd")
const DialogueBoxScript := preload("res://scripts/ui/dialogue_box.gd")
const MENU_SCENE := "res://scenes/menus/main_menu.tscn"

var dialogue_file := ""
var dialogue: CanvasLayer
var touch: CanvasLayer
var objective: Label
var fade: ColorRect
var _busy := false

@onready var juli: Node = $Juli
@onready var decor: Node = $Decor


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		_on_menu()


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


func _set_objective(text: String) -> void:
	objective.text = "Objetivo: " + text


func _say(key: String) -> void:
	await dialogue.say(DialogueManager.get_lines(dialogue_file, key))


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
