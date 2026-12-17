extends "res://scripts/systems/interactable.gd"
## Palanca de un solo uso. Su estado se recuerda con la bandera indicada.

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

@export var done_flag := "shadows_cleared"

var _vis: Node2D


func _on_ready() -> void:
	_vis = PropVisualScript.new()
	_vis.kind = "lever"
	_vis.lit = 1.0 if GameState.get_flag(done_flag) else 0.0
	add_child(_vis)
	enabled = not GameState.get_flag(done_flag)
	(func(): SketchLift.lift(_vis)).call_deferred()


func pull() -> void:
	enabled = false
	var tw := create_tween()
	tw.tween_property(_vis, "lit", 1.0, 0.4)
