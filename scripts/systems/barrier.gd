extends StaticBody2D
## Sello que bloquea el paso. Se abre SOLO cuando la bandera indicada se activa.

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

@export var open_flag := ""
@export var size := Vector2(60, 400)

var _vis: Node2D
var _shape: CollisionShape2D
var _open := false


func _ready() -> void:
	_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	_shape.shape = rs
	_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_shape)
	_vis = PropVisualScript.new()
	_vis.kind = "barrier"
	_vis.size = size
	add_child(_vis)
	(func(): SketchLift.lift(_vis)).call_deferred()
	EventBus.flag_changed.connect(_on_flag)
	if open_flag != "" and GameState.get_flag(open_flag):
		_set_open(false)


func _on_flag(flag: String) -> void:
	if flag == open_flag and not _open:
		_set_open(true)


func _set_open(animated: bool) -> void:
	_open = true
	_shape.set_deferred("disabled", true)
	if animated:
		var tw := create_tween()
		tw.tween_property(_vis, "modulate:a", 0.0, 1.0)
	else:
		_vis.modulate.a = 0.0
