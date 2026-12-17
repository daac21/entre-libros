extends Area2D
## Criatura de las sombras: patrulla. Se EVITA (saltando o esperando), se DISTRAE con una
## lámpara (se queda quieta e inofensiva unos segundos) o se NEUTRALIZA con la palanca.

signal caught

const ShadowVisualScript := preload("res://scripts/systems/shadow_visual.gd")
const SketchLift := preload("res://scripts/systems/sketch_lift.gd")

@export var patrol_a := 0.0
@export var patrol_b := 0.0
@export var speed := 80.0

var dir := 1
var stunned_for := 0.0
var _visual: Node2D
var _dissolved := false
var _harmless := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	add_to_group("shadows")
	if GameState.get_flag("shadows_cleared"):
		queue_free()
		return
	_visual = ShadowVisualScript.new()
	add_child(_visual)
	body_entered.connect(_on_body)
	_lift.call_deferred()


func _lift() -> void:
	if is_instance_valid(_visual):
		SketchLift.lift(_visual, self)


func _physics_process(delta: float) -> void:
	if _dissolved:
		return
	if stunned_for > 0.0:
		stunned_for -= delta
		if not _harmless:
			_harmless = true
			set_deferred("monitoring", false)
	else:
		if _harmless:
			_harmless = false
			set_deferred("monitoring", true)
		position.x += float(dir) * speed * delta
		if position.x >= patrol_b:
			dir = -1
		elif position.x <= patrol_a:
			dir = 1
	_visual.facing = dir
	_visual.stunned = stunned_for > 0.0


func stun(seconds: float) -> void:
	stunned_for = seconds


func dissolve() -> void:
	if _dissolved:
		return
	_dissolved = true
	set_deferred("monitoring", false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_visual, "modulate:a", 0.0, 0.9)
	tw.tween_property(_visual, "scale", Vector2(1.6, 0.2), 0.9)
	await tw.finished
	_visual.queue_free()
	queue_free()


func _on_body(body: Node) -> void:
	if body.name == "Juli" and not _dissolved and stunned_for <= 0.0:
		caught.emit()
