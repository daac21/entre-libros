extends Node
## Guardado local en JSON (user://). Funciona sin internet.
## - Escritura segura: archivo temporal + copia de respaldo (si uno se daña, se usa el otro).
## - Autoguardado: al completar misiones, recoger objetos, activar banderas clave y al pausar la app.
## - Solo guarda cuando hay una partida en curso (session_active) para no pisar una partida real.

const SAVE_PATH := "user://savegame.json"
const BACKUP_PATH := "user://savegame.bak"
const TMP_PATH := "user://savegame.tmp"
const SAVE_VERSION := 2
const AUTOSAVE_FLAGS := [
	"candy_vanished", "collar_collected", "portal_opened", "forest_gate_seen", "owl_helped",
	"shadows_cleared", "murals_seen", "page_restored", "candy_freed", "chapter1_complete",
]

var session_active := false
var _autosave_queued := false


func _ready() -> void:
	EventBus.quest_completed.connect(func(_id): _queue_autosave())
	EventBus.item_collected.connect(func(_id): _queue_autosave())
	EventBus.flag_changed.connect(_on_flag)


func _notification(what: int) -> void:
	if session_active and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST):
		save_game()


func _on_flag(flag: String) -> void:
	if flag in AUTOSAVE_FLAGS or flag.begins_with("mural_seen_"):
		_queue_autosave()


func _queue_autosave() -> void:
	if not session_active or _autosave_queued:
		return
	_autosave_queued = true
	_do_autosave.call_deferred()


func _do_autosave() -> void:
	_autosave_queued = false
	save_game()


func has_save() -> bool:
	return not _read_best().is_empty()


func new_game() -> void:
	delete_save()
	GameState.reset()
	Inventory.reset()
	QuestManager.reset()
	WorldManager.reset()
	session_active = true


func save_game() -> bool:
	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"game_state": GameState.to_dict(),
		"inventory": Inventory.to_dict(),
		"quests": QuestManager.to_dict(),
		"worlds": WorldManager.to_dict(),
	}
	var file := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo abrir el archivo de guardado.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	EventBus.game_saved.emit()
	return true


func load_game() -> bool:
	var parsed := _read_best()
	if parsed.is_empty():
		return false
	GameState.from_dict(parsed.get("game_state", {}))
	Inventory.from_dict(parsed.get("inventory", {}))
	QuestManager.from_dict(parsed.get("quests", {}))
	WorldManager.from_dict(parsed.get("worlds", {}))
	session_active = true
	return true


## Texto corto para el botón "Continuar", p. ej. "Santuario Olvidado".
func summary() -> String:
	var parsed := _read_best()
	if parsed.is_empty():
		return ""
	var gs: Dictionary = parsed.get("game_state", {})
	if gs.get("flags", {}).get("chapter1_complete", false):
		return "Capítulo 1 completado"
	return WorldManager.world_title(str(gs.get("current_world", "biblioteca")))


func delete_save() -> void:
	for p in [SAVE_PATH, BACKUP_PATH, TMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Lee el primer archivo válido: principal, respaldo o temporal.
func _read_best() -> Dictionary:
	for p in [SAVE_PATH, BACKUP_PATH, TMP_PATH]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("game_state"):
			return parsed
	return {}
