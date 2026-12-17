extends Node
## Mundos (libros). Cada mundo = una escena. Más adelante: JSON en res://data/worlds/.

const WORLD_SCENES := {
	"biblioteca": "res://scenes/library/library.tscn",
	"bosque_paginas_perdidas": "res://scenes/worlds/forest.tscn",
	"santuario_olvidado": "res://scenes/worlds/sanctuary.tscn",
	"camara_candy": "res://scenes/worlds/candy_chamber.tscn",
}

var unlocked_worlds: Array = ["biblioteca"]


func scene_for(world_id: String) -> String:
	return WORLD_SCENES.get(world_id, WORLD_SCENES["biblioteca"])


func go_to_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func unlock_world(id: String) -> void:
	if id in unlocked_worlds:
		return
	unlocked_worlds.append(id)
	EventBus.world_unlocked.emit(id)


func is_unlocked(id: String) -> bool:
	return id in unlocked_worlds


func reset() -> void:
	unlocked_worlds = ["biblioteca"]


func to_dict() -> Dictionary:
	return {"unlocked_worlds": unlocked_worlds}


func from_dict(data: Dictionary) -> void:
	unlocked_worlds = data.get("unlocked_worlds", ["biblioteca"])
