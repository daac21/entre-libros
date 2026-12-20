extends Node
## Combate: espadas/hachas cuerpo a cuerpo y arcos con flechas. Gasta durabilidad del arma.

const GearDB := preload("res://scripts/world3d/gear_db.gd")

var survival: Node
var player: CharacterBody3D
var cd := 0.0


func setup(surv: Node, p: CharacterBody3D) -> void:
	survival = surv
	player = p


func _process(delta: float) -> void:
	cd = maxf(0.0, cd - delta)


func _selected_gear() -> String:
	var s: String = survival.sel
	if s != "" and survival.tools.get(s, false):
		return s
	return ""


## ¿Lleva en la mano algo con lo que golpear animales (espada o hacha)?
func melee_ready() -> bool:
	var g := _selected_gear()
	return g != "" and GearDB.type_of(g) in ["espada", "hacha"]


func melee_hit(target: Node) -> void:
	if cd > 0.0:
		return
	var g := _selected_gear()
	if g == "":
		return
	cd = 0.45
	survival.swing = 1.0
	if survival.fp != null and survival.fp.active:
		survival.fp.hands.swing(g)
	target.hurt(GearDB.melee_damage(g), player)
	if survival.hunger:
		survival.hunger.spend(0.12)
	survival.wear(g, 1.0)


## Dispara una flecha hacia donde se tocó. true si el arco estaba en la mano (el toque se gasta).
func try_shoot(screen_pos: Vector2) -> bool:
	var g := _selected_gear()
	if g == "" or GearDB.type_of(g) != "arco":
		return false
	if cd > 0.0:
		return true
	if int(survival.inv.get("flecha", 0)) <= 0:
		survival._toast("No tienes flechas")
		return true
	survival.inv["flecha"] = int(survival.inv["flecha"]) - 1
	if int(survival.inv["flecha"]) <= 0:
		survival.inv.erase("flecha")
	cd = GearDB.bow_cooldown(g)
	var cam: Camera3D = survival.rig.camera()
	var o := cam.project_ray_origin(screen_pos)
	var dn := cam.project_ray_normal(screen_pos)
	var start := player.global_position + Vector3(0, 1.4, 0)
	var dir := ((o + dn * 40.0) - start).normalized()
	var a := Arrow.new()
	a.setup(player, start + dir * 0.6, dir * 24.0, GearDB.arrow_damage(g), GearDB.accent_color(g))
	survival.level.add_child(a)
	survival.swing = 1.0
	if survival.fp != null and survival.fp.active:
		survival.fp.hands.swing(g)
	if survival.hunger:
		survival.hunger.spend(0.08)
	survival.wear(g, 1.0)
	survival._refresh()
	return true


class Arrow extends Node3D:
	var vel := Vector3.ZERO
	var dmg := 4.0
	var shooter: CharacterBody3D
	var life := 5.0
	var stuck := false

	func setup(sh: CharacterBody3D, pos: Vector3, v: Vector3, d: float, tip: Color) -> void:
		shooter = sh
		position = pos
		vel = v
		dmg = d
		var shaft := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.025, 0.6)
		shaft.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.88, 0.75)
		shaft.material_override = m
		add_child(shaft)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.06, 0.06, 0.1)
		head.mesh = hm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = tip
		head.material_override = m2
		head.position = Vector3(0, 0, -0.32)
		add_child(head)

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		if stuck:
			return
		vel.y -= 9.0 * delta
		var from := global_position
		var to := from + vel * delta
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8, [shooter.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var col: Object = hit["collider"]
			if col != null and col.has_method("hurt"):
				col.hurt(dmg, shooter)
				queue_free()
			else:
				global_position = hit["position"]
				stuck = true
				life = 3.0
			return
		global_position = to
		if vel.length() > 0.1:
			look_at(to + vel, Vector3.UP)
