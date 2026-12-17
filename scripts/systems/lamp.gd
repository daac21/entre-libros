extends "res://scripts/systems/interactable.gd"
## Lámpara: al encenderla, las sombras cercanas se quedan quietas unos segundos.

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

@export var radius := 520.0
@export var duration := 8.0

var _vis: Node2D
var _left := 0.0


func _on_ready() -> void:
	_vis = PropVisualScript.new()
	_vis.kind = "lamp"
	add_child(_vis)
	(func(): SketchLift.lift(_vis)).call_deferred()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_vis.lit = clampf(_left / 1.5, 0.0, 1.0) if _left < 1.5 else 1.0
	elif _vis.lit != 0.0:
		_vis.lit = 0.0


func activate() -> void:
	_left = duration
	_vis.lit = 1.0
