extends Node
## Estado global: personaje activo, mundo actual y banderas de progreso.

var active_character: String = "juli"
var current_world: String = "biblioteca"
var flags: Dictionary = {}


func set_active_character(id: String) -> void:
	active_character = id
	EventBus.character_changed.emit(id)


func set_flag(key: String, value: bool = true) -> void:
	flags[key] = value
	EventBus.flag_changed.emit(key)


func get_flag(key: String, default_value: bool = false) -> bool:
	return flags.get(key, default_value)


func reset() -> void:
	active_character = "juli"
	current_world = "biblioteca"
	flags = {}


func to_dict() -> Dictionary:
	return {
		"active_character": active_character,
		"current_world": current_world,
		"flags": flags,
	}


func from_dict(data: Dictionary) -> void:
	active_character = data.get("active_character", "juli")
	current_world = data.get("current_world", "biblioteca")
	flags = data.get("flags", {})
