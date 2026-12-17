extends "res://scripts/systems/interactable.gd"
## Altar de la página final.

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

var _vis: Node2D


func _on_ready() -> void:
	_vis = PropVisualScript.new()
	_vis.kind = "altar"
	_vis.lit = 1.0 if GameState.get_flag("page_restored") else 0.0
	add_child(_vis)
	(func(): SketchLift.lift(_vis)).call_deferred()


func set_restored(animated: bool = true) -> void:
	if animated:
		var tw := create_tween()
		tw.tween_property(_vis, "lit", 1.0, 1.2)
	else:
		_vis.lit = 1.0
