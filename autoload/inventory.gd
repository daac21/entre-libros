extends Node
## Inventario (id -> cantidad). Nombres y descripciones salen de res://data/items/items.json.

const ITEMS_PATH := "res://data/items/items.json"

var items: Dictionary = {}
var _info: Dictionary = {}


func _ready() -> void:
	_info = _load_info()


func add_item(id: String, amount: int = 1) -> void:
	items[id] = items.get(id, 0) + amount
	EventBus.item_collected.emit(id)
	EventBus.inventory_changed.emit()


func remove_item(id: String, amount: int = 1) -> bool:
	if items.get(id, 0) < amount:
		return false
	items[id] -= amount
	if items[id] <= 0:
		items.erase(id)
	EventBus.inventory_changed.emit()
	return true


func has_item(id: String, amount: int = 1) -> bool:
	return items.get(id, 0) >= amount


func count_prefix(prefix: String) -> int:
	var n := 0
	for id in items.keys():
		if str(id).begins_with(prefix):
			n += int(items[id])
	return n


func item_name(id: String) -> String:
	return str(_info.get(id, {}).get("name", id))


func item_description(id: String) -> String:
	return str(_info.get(id, {}).get("description", ""))


func reset() -> void:
	items = {}
	EventBus.inventory_changed.emit()


func to_dict() -> Dictionary:
	return {"items": items}


func from_dict(data: Dictionary) -> void:
	items = {}
	var raw: Dictionary = data.get("items", {})
	for id in raw.keys():
		items[id] = int(raw[id])  # JSON devuelve números como float
	EventBus.inventory_changed.emit()


func _load_info() -> Dictionary:
	if not FileAccess.file_exists(ITEMS_PATH):
		return {}
	var f := FileAccess.open(ITEMS_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}
