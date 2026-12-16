extends Node
## Misiones. En la Etapa 5 leerá las definiciones desde res://data/missions/.

var active: Array = []
var completed: Array = []


func start_quest(id: String) -> void:
	if id in active or id in completed:
		return
	active.append(id)
	EventBus.quest_started.emit(id)


func complete_quest(id: String) -> void:
	if id not in active:
		return
	active.erase(id)
	completed.append(id)
	EventBus.quest_completed.emit(id)


func is_completed(id: String) -> bool:
	return id in completed


func reset() -> void:
	active = []
	completed = []


func to_dict() -> Dictionary:
	return {"active": active, "completed": completed}


func from_dict(data: Dictionary) -> void:
	active = data.get("active", [])
	completed = data.get("completed", [])
