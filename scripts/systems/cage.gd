extends "res://scripts/systems/interactable.gd"
## Jaula de páginas que atrapa a Candy.

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")

var _vis: Node2D


func _on_ready() -> void:
	_vis = PropVisualScript.new()
	_vis.kind = "cage"
	add_child(_vis)
	if GameState.get_flag("candy_freed"):
		_vis.lit = 1.0
		enabled = false


func release() -> void:
	enabled = false
	var tw := create_tween()
	tw.tween_property(_vis, "lit", 1.0, 1.4)
