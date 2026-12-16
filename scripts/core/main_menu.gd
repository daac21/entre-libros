extends Control
## Menú principal.

@onready var btn_new: Button = $Center/Box/BtnNew
@onready var btn_continue: Button = $Center/Box/BtnContinue
@onready var btn_quit: Button = $Center/Box/BtnQuit


func _ready() -> void:
	btn_new.pressed.connect(_on_new)
	btn_continue.pressed.connect(_on_continue)
	btn_quit.pressed.connect(func(): get_tree().quit())
	btn_continue.disabled = not SaveSystem.has_save()


func _on_new() -> void:
	SaveSystem.new_game()
	WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


func _on_continue() -> void:
	if SaveSystem.load_game():
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))
