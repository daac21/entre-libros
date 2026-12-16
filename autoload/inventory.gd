extends Node
## Inventario: ítems, fragmentos de página y coleccionables (id -> cantidad).

var items: Dictionary = {}


func add_item(id: String, amount: int = 1) -> void:
	items[id] = items.get(id, 0) + amount
	EventBus.item_collected.emit(id)


func remove_item(id: String, amount: int = 1) -> bool:
	if items.get(id, 0) < amount:
		return false
	items[id] -= amount
	if items[id] <= 0:
		items.erase(id)
	return true


func has_item(id: String, amount: int = 1) -> bool:
	return items.get(id, 0) >= amount


func reset() -> void:
	items = {}


func to_dict() -> Dictionary:
	return {"items": items}


func from_dict(data: Dictionary) -> void:
	items = {}
	for id in data.get("items", {}).keys():
		items[id] = int(data["items"][id])  # JSON devuelve números como float
