extends Node
## Modo primera persona: cámara en los ojos de Juli, RayCast3D desde el centro de la pantalla,
## solo manos + objeto en pantalla, sin cuerpo, sin mira, sin cursor flotante.
## Tecla F o botón "Vista" para alternar con la tercera persona.

const HandsView := preload("res://scripts/world3d/hands_view_3d.gd")
const REACHES := [3.0, 4.5, 6.0, 8.0]

var level: Node3D
var survival: Node
var rig: Node3D
var player: CharacterBody3D
var active := false
var reach := 4.5            # distancia de interacción (m), configurable
var ray: RayCast3D
var hands: Node3D


func setup(lvl: Node3D, surv: Node) -> void:
	level = lvl
	survival = surv
	rig = lvl.rig
	player = lvl.player
	ray = RayCast3D.new()
	ray.collision_mask = 1 | 8
	ray.collide_with_areas = false
	ray.collide_with_bodies = true
	ray.enabled = false
	ray.target_position = Vector3(0, 0, -reach)
	rig.camera().add_child(ray)
	hands = HandsView.new()
	hands.visible = false
	rig.camera().add_child(hands)
	hands.setup(player, rig)


func set_reach(r: float) -> void:
	reach = clampf(r, 1.5, 12.0)
	ray.target_position = Vector3(0, 0, -reach)


func cycle_reach() -> void:
	var i := 0
	for k in REACHES.size():
		if absf(REACHES[k] - reach) < 0.01:
			i = k
	set_reach(REACHES[(i + 1) % REACHES.size()])


func toggle() -> void:
	set_active(not active)


func set_active(v: bool) -> void:
	if v == active:
		return
	active = v
	rig.set_first_person(v)
	player.model.visible = not v
	hands.visible = v
	ray.enabled = v
	survival.on_view_changed(v)


## Resultado del rayo en el mismo formato que intersect_ray (vacío si no apunta a nada).
func ray_result() -> Dictionary:
	ray.force_raycast_update()
	if not ray.is_colliding():
		return {}
	return {"position": ray.get_collision_point(), "normal": ray.get_collision_normal(), "collider": ray.get_collider()}


func _physics_process(_delta: float) -> void:
	if not active:
		return
	player.model.rotation.y = rig.yaw       # Juli mira hacia donde mira la cámara
	hands.base_held = survival.held_name()
