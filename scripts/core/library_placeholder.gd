extends Control
## Escena provisional de la biblioteca. Se reemplaza en la Etapa 3.
## Sirve para probar guardado/carga desde el teléfono.

@onready var status: Label = $Center/Box/Status
@onready var btn_save: Button = $Center/Box/BtnSave
@onready var btn_menu: Button = $Center/Box/BtnMenu


func _ready() -> void:
	GameState.current_world = "biblioteca"
	btn_save.pressed.connect(_on_save)
	btn_menu.pressed.connect(_on_menu)
	status.text = "Personaje activo: %s" % GameState.active_character


func _on_save() -> void:
	status.text = "Partida guardada" if SaveSystem.save_game() else "Error al guardar"


func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
