extends Node
## Guardado local en JSON (user://). Funciona sin internet.

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	delete_save()
	GameState.reset()
	Inventory.reset()
	QuestManager.reset()
	WorldManager.reset()


func save_game() -> bool:
	var data := {
		"version": SAVE_VERSION,
		"game_state": GameState.to_dict(),
		"inventory": Inventory.to_dict(),
		"quests": QuestManager.to_dict(),
		"worlds": WorldManager.to_dict(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo abrir el archivo de guardado.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	EventBus.game_saved.emit()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Archivo de guardado dañado.")
		return false
	GameState.from_dict(parsed.get("game_state", {}))
	Inventory.from_dict(parsed.get("inventory", {}))
	QuestManager.from_dict(parsed.get("quests", {}))
	WorldManager.from_dict(parsed.get("worlds", {}))
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
