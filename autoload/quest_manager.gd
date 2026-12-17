extends Node
## Misiones definidas en res://data/missions/missions.json.
## Tipos de objetivo:  "flag" (bandera de GameState)  |  "items" (tener todos los ítems de la lista).
## Una misión se completa SOLA cuando todos sus objetivos se cumplen, y arranca su "next".

const MISSIONS_PATH := "res://data/missions/missions.json"

var active: Array = []
var completed: Array = []
var _defs: Dictionary = {}


func _ready() -> void:
	_defs = _load_defs()
	EventBus.flag_changed.connect(_on_state_changed)
	EventBus.inventory_changed.connect(_on_state_changed)


func _on_state_changed(_x = null) -> void:
	evaluate()


func start_quest(id: String) -> void:
	if id in active or id in completed:
		return
	active.append(id)
	EventBus.quest_started.emit(id)
	evaluate()


func complete_quest(id: String) -> void:
	if id not in active:
		return
	active.erase(id)
	completed.append(id)
	EventBus.quest_completed.emit(id)
	var next := str(_defs.get(id, {}).get("next", ""))
	if next != "":
		start_quest(next)


func is_completed(id: String) -> bool:
	return id in completed


func evaluate() -> void:
	for id in active.duplicate():
		if _all_done(id):
			complete_quest(id)


func get_title(id: String) -> String:
	return str(_defs.get(id, {}).get("title", id))


## Texto del objetivo actual para el HUD (primer objetivo pendiente de la misión activa).
func current_objective() -> String:
	for id in active:
		var objs: Array = _defs.get(id, {}).get("objectives", [])
		for o in objs:
			if not objective_done(o):
				var t := str(o.get("text", ""))
				if str(o.get("type", "flag")) == "items":
					var p := objective_progress(o)
					t += " (%d/%d)" % [p.x, p.y]
				return t
	return ""


## Para el diario: [{title, objectives:[{text, done, have, total}]}]
func get_journal() -> Array:
	var out: Array = []
	for id in active:
		var entry := {"title": get_title(id), "objectives": []}
		var objs: Array = _defs.get(id, {}).get("objectives", [])
		for o in objs:
			var p := objective_progress(o)
			entry["objectives"].append({
				"text": str(o.get("text", "")),
				"done": objective_done(o),
				"have": p.x,
				"total": p.y if str(o.get("type", "flag")) == "items" else 0,
			})
		out.append(entry)
	return out


func objective_done(o: Dictionary) -> bool:
	var p := objective_progress(o)
	return p.x >= p.y


func objective_progress(o: Dictionary) -> Vector2i:
	if str(o.get("type", "flag")) == "items":
		var arr: Array = o.get("items", [])
		var have := 0
		for item_id in arr:
			if Inventory.has_item(str(item_id)):
				have += 1
		return Vector2i(have, arr.size())
	return Vector2i(1 if GameState.get_flag(str(o.get("flag", ""))) else 0, 1)


func _all_done(id: String) -> bool:
	var objs: Array = _defs.get(id, {}).get("objectives", [])
	if objs.is_empty():
		return false  # misión sin objetivos: se completa a mano
	for o in objs:
		if not objective_done(o):
			return false
	return true


func reset() -> void:
	active = []
	completed = []


func to_dict() -> Dictionary:
	return {"active": active, "completed": completed}


func from_dict(data: Dictionary) -> void:
	active = data.get("active", [])
	completed = data.get("completed", [])


func _load_defs() -> Dictionary:
	if not FileAccess.file_exists(MISSIONS_PATH):
		push_error("No existe " + MISSIONS_PATH)
		return {}
	var f := FileAccess.open(MISSIONS_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}
