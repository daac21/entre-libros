extends "res://scripts/systems/interactable.gd"
## NPC Búho Archivista. La lógica de la conversación vive en el nivel.

const OwlVisualScript := preload("res://scripts/systems/owl_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")


func _on_ready() -> void:
	var v := OwlVisualScript.new()
	add_child(v)
	(func(): SketchLift.lift(v)).call_deferred()
