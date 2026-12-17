extends Area2D
## Objeto recogible que se toma al tocarlo (fragmentos de página, monóculo...).
## Recordar qué se recogió: bandera "picked_<item_id>" (no reaparece al volver).

const PickupVisualScript := preload("res://scripts/systems/pickup_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

@export var item_id := ""

var _visual: Node2D
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	if GameState.get_flag("picked_" + item_id):
		queue_free()
		return
	_visual = PickupVisualScript.new()
	_visual.item_id = item_id
	add_child(_visual)
	body_entered.connect(_on_body)
	_lift.call_deferred()


func _lift() -> void:
	if not is_instance_valid(_visual):
		return
	SketchLift.lift(_visual)
	_visual.base = _visual.position


func _on_body(body: Node) -> void:
	if _taken or body.name != "Juli":
		return
	_taken = true
	GameState.set_flag("picked_" + item_id)
	Inventory.add_item(item_id)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_visual, "scale", Vector2(1.8, 1.8), 0.35)
	tw.tween_property(_visual, "modulate:a", 0.0, 0.35)
	await tw.finished
	_visual.queue_free()
	queue_free()
