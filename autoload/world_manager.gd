extends Node
## Mundos (libros). Cada mundo = una escena. Más adelante: JSON en res://data/worlds/.

const WORLD_SCENES := {
	"biblioteca": "res://scenes/library/library.tscn",
	"bosque_paginas_perdidas": "res://scenes/worlds/forest.tscn",
	"santuario_olvidado": "res://scenes/worlds/sanctuary.tscn",
	"camara_candy": "res://scenes/worlds/candy_chamber.tscn",
	"cabana_3d": "res://scenes/worlds3d/cabin_3d.tscn",
}

const WORLD_TITLES := {
	"biblioteca": "La Biblioteca",
	"bosque_paginas_perdidas": "Bosque de las Páginas Perdidas",
	"santuario_olvidado": "Santuario Olvidado",
	"camara_candy": "Cámara de Candy",
	"cabana_3d": "La Cabaña del Libro (3D)",
}
const CHAPTERS_PATH := "res://data/worlds/chapters.json"

var unlocked_worlds: Array = ["biblioteca"]
## true cuando el menú abre el mundo 3D directamente (prueba): no toca la partida guardada.
var direct_test := false


func scene_for(world_id: String) -> String:
	return WORLD_SCENES.get(world_id, WORLD_SCENES["biblioteca"])


func world_title(world_id: String) -> String:
	return WORLD_TITLES.get(world_id, world_id)


## Capítulos del libro (res://data/worlds/chapters.json).
func get_chapters() -> Array:
	if not FileAccess.file_exists(CHAPTERS_PATH):
		return []
	var f := FileAccess.open(CHAPTERS_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_ARRAY else []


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
