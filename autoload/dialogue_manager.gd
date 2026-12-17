extends Node
## Diálogos desde JSON: res://data/dialogue/<archivo>.json  ->  { "clave": ["Quien: texto", ...] }
## Para editar textos NO hace falta tocar código.

var _cache := {}


## vars: reemplaza {clave} en el texto, p. ej. {"missing": 2} cambia "{missing}" por "2".
func get_lines(file: String, key: String, vars: Dictionary = {}) -> Array:
	if not _cache.has(file):
		_cache[file] = _load(file)
	var lines: Array = _cache[file].get(key, [])
	if lines.is_empty():
		push_warning("Diálogo no encontrado: %s / %s" % [file, key])
	if vars.is_empty():
		return lines
	var out: Array = []
	for line in lines:
		var t := str(line)
		for k in vars.keys():
			t = t.replace("{%s}" % str(k), str(vars[k]))
		out.append(t)
	return out


func start_dialogue(id: String) -> void:
	EventBus.dialogue_requested.emit(id)


func _load(file: String) -> Dictionary:
	var path := "res://data/dialogue/%s.json" % file
	if not FileAccess.file_exists(path):
		push_error("No existe " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON inválido: " + path)
		return {}
	return parsed
