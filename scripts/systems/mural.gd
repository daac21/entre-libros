extends "res://scripts/systems/interactable.gd"
## Mural del santuario: cuenta un momento de la historia del bosque. El símbolo es el mismo
## que el de un fragmento de página (mural_id: raiz | arbol | rio | luna).

const PropVisualScript := preload("res://scripts/systems/prop_visual.gd")
const PickupVisualScript := preload("res://scripts/systems/pickup_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")
const TINTS := {
	"raiz": Color(0.55, 0.38, 0.2), "arbol": Color(0.25, 0.55, 0.3),
	"rio": Color(0.25, 0.45, 0.7), "luna": Color(0.35, 0.3, 0.65),
}

@export var mural_id := ""

var _vis: Node2D


func _on_ready() -> void:
	_vis = PropVisualScript.new()
	_vis.kind = "mural"
	_vis.tint = TINTS.get(mural_id, Color(0.4, 0.4, 0.5))
	_vis.lit = 1.0 if GameState.get_flag("mural_seen_" + mural_id) else 0.0
	add_child(_vis)
	var icon := PickupVisualScript.new()
	icon.item_id = "fragmento_" + mural_id
	icon.scale = Vector2(2.2, 2.2)
	icon.position = Vector2(0, -250)
	icon.base = icon.position
	_vis.add_child(icon)
	(func(): SketchLift.lift(_vis)).call_deferred()


func mark_seen() -> void:
	_vis.lit = 1.0
