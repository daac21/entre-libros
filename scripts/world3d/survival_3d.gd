extends Node
## Supervivencia básica en la cabaña 3D:
## - Talar árboles (con la mano o con hacha): caen y sueltan varas y semillas.
## - Fabricar hacha, pala y pico desde la mochila.
## - Excavar tierra y piedra con GOLPE (G / X en PC) para meterte bajo el suelo.
## Todo es de esta sesión (no toca el guardado de la historia).

const LP := preload("res://scripts/world3d/lowpoly.gd")

const RECIPES := [
	{"id": "hacha", "name": "Hacha", "need": {"vara": 3, "semilla": 2}},
	{"id": "pala", "name": "Pala", "need": {"vara": 4, "semilla": 2}},
	{"id": "pico", "name": "Pico", "need": {"vara": 5, "semilla": 3}},
]
const NAMES := {"vara": "Varas", "semilla": "Semillas", "tierra": "Tierra", "piedra": "Piedra",
	"hacha": "Hacha", "pala": "Pala", "pico": "Pico", "mano": "Mano"}
# daño por golpe según herramienta y objetivo
const POWER := {
	"mano": {"arbol": 1.0, "tierra": 0.34, "piedra": 0.0},
	"hacha": {"arbol": 3.0, "tierra": 0.6, "piedra": 0.0},
	"pala": {"arbol": 1.0, "tierra": 2.0, "piedra": 0.5},
	"pico": {"arbol": 1.5, "tierra": 1.0, "piedra": 3.0},
}
const HP := {"arbol": 9.0, "tierra": 2.0, "piedra": 3.0}
const HIT_COOLDOWN := 0.42
const REACH := 3.4

var level: Node3D
var terrain: Node3D
var player: CharacterBody3D
var rig: Node3D
var sets: Array = []
var inv := {"vara": 0, "semilla": 0, "tierra": 0, "piedra": 0}
var tools := {"hacha": false, "pala": false, "pico": false}
var tree_hp := {}
var block_prog := {}
var drops: Array = []
var target: Variant = null
var swing := 0.0
var cd := 0.0
var panel_open := false

var inv_label: Label
var tool_label: Label
var toast_label: Label
var panel: PanelContainer
var panel_list: VBoxContainer
var exit_btn: Button
var torch: OmniLight3D
var marker: MeshInstance3D
var _toast_tween: Tween


func setup(lvl: Node3D, ter: Node3D, tree_sets: Array) -> void:
	level = lvl
	terrain = ter
	player = lvl.player
	rig = lvl.rig
	sets = tree_sets
	_ensure_actions()
	_build_hud()
	_build_marker()
	torch = OmniLight3D.new()
	torch.position = Vector3(0, 1.5, 0)
	torch.omni_range = 8.0
	torch.light_energy = 1.5
	torch.light_color = Color(1.0, 0.8, 0.5)
	torch.omni_attenuation = 1.2
	torch.visible = false
	player.add_child(torch)
	_refresh()


func _ensure_actions() -> void:
	var map := {"hit": [KEY_G, KEY_X], "craft": [KEY_C]}
	for a in map.keys():
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			for kc in map[a]:
				var ev := InputEventKey.new()
				ev.physical_keycode = kc
				InputMap.action_add_event(a, ev)


# ---------------------------------------------------------------- bucle
func _physics_process(delta: float) -> void:
	if player == null:
		return
	cd -= delta
	var free: bool = player.control_enabled and not panel_open
	target = _aim_voxel() if free else null
	_update_marker()
	if free and cd <= 0.0 and Input.is_action_pressed("hit"):
		cd = HIT_COOLDOWN
		_do_hit()
	if free and Input.is_action_just_pressed("craft"):
		_toggle_panel()
	elif panel_open and Input.is_action_just_pressed("craft"):
		_toggle_panel()
	_animate_arm(delta)
	_update_drops(delta)
	var under: bool = player.global_position.y < -1.2
	torch.visible = under
	exit_btn.visible = player.global_position.y < -1.6


func _animate_arm(delta: float) -> void:
	swing = maxf(swing - delta * 3.2, 0.0)
	if swing <= 0.0 or player.model == null:
		return
	var arms: Array = player.model._arms
	if arms.size() < 2:
		return
	var a := sin((1.0 - swing) * PI)   # 0 → 1 → 0
	arms[1].rotation.x = -2.1 * a + 0.3
	arms[1].rotation.z = -0.15


# ---------------------------------------------------------------- golpes
func _facing() -> Vector3:
	var r: float = player.model.rotation.y
	return Vector3(-sin(r), 0, -cos(r))


func _best(kind: String) -> Array:
	var best := "mano"
	var bp: float = POWER["mano"][kind]
	for t in tools.keys():
		if tools[t] and POWER[t][kind] > bp:
			best = t
			bp = POWER[t][kind]
	return [best, bp]


func _do_hit() -> void:
	swing = 1.0
	var tf := _find_tree()
	if tf.size() > 0:
		_hit_tree(tf[0], tf[1])
		return
	if target == null:
		return
	_hit_block(target)


func _find_tree() -> Array:
	var f := _facing()
	var pp := player.global_position
	var best := []
	var best_d := 1.9
	for si in sets.size():
		var xf: Array = sets[si]["xforms"]
		for idx in xf.size():
			if tree_hp.get(si * 1000 + idx, 1.0) <= 0.0:
				continue
			var o: Vector3 = xf[idx].origin
			var to := Vector3(o.x - pp.x, 0, o.z - pp.z)
			var d := to.length()
			if d < best_d and (d < 0.6 or to.normalized().dot(f) > 0.35):
				best_d = d
				best = [si, idx]
	return best


func _hit_tree(si: int, idx: int) -> void:
	var key := si * 1000 + idx
	var pick := _best("arbol")
	var hp: float = tree_hp.get(key, HP["arbol"]) - float(pick[1])
	tree_hp[key] = hp
	var xf: Transform3D = sets[si]["xforms"][idx]
	_burst(xf.origin + Vector3(0, 1.1, 0), Color(0.45, 0.28, 0.18))
	if hp <= 0.0:
		_fell_tree(si, idx)
	else:
		_wobble(si, idx)


func _wobble(si: int, idx: int) -> void:
	var mm: MultiMesh = sets[si]["mm"].multimesh
	var xf: Transform3D = sets[si]["xforms"][idx]
	var tw := create_tween()
	tw.tween_method(_wobble_step.bind(si, idx, xf, mm), 0.0, 1.0, 0.28)


func _wobble_step(t: float, si: int, idx: int, xf: Transform3D, mm: MultiMesh) -> void:
	if tree_hp.get(si * 1000 + idx, 1.0) <= 0.0:
		return
	var a := sin(t * PI * 5.0) * 0.045 * (1.0 - t)
	mm.set_instance_transform(idx, Transform3D(xf.basis * Basis(Vector3.RIGHT, a) * Basis(Vector3.FORWARD, a * 0.6), xf.origin))


func _fell_tree(si: int, idx: int) -> void:
	var s: Dictionary = sets[si]
	var xf: Transform3D = s["xforms"][idx]
	var mm: MultiMesh = s["mm"].multimesh
	mm.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -50, 0)))
	(s["shapes"][idx] as CollisionShape3D).set_deferred("disabled", true)
	var away := Vector3(xf.origin.x - player.global_position.x, 0, xf.origin.z - player.global_position.z)
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	var axis := Vector3.UP.cross(away).normalized()
	var root := Node3D.new()
	root.position = xf.origin
	var mi := MeshInstance3D.new()
	mi.mesh = s["mesh"]
	mi.material_override = s["mat"]
	mi.transform = Transform3D(xf.basis, Vector3.ZERO)
	root.add_child(mi)
	level.add_child(root)
	var tw := create_tween()
	tw.tween_method(_fall_step.bind(root, axis), 0.0, 1.5, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _burst(xf.origin + away * 2.2 + Vector3(0, 0.3, 0), Color(0.5, 0.42, 0.3)))
	tw.tween_interval(1.4)
	tw.tween_property(root, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
	tw.tween_callback(root.queue_free)
	# botín
	var base := xf.origin + Vector3(0, 0.6, 0) + away * 0.8
	for _i in randi_range(2, 4):
		_spawn_drop("vara", base)
	for _i in randi_range(1, 2):
		_spawn_drop("semilla", base)


func _fall_step(a: float, root: Node3D, axis: Vector3) -> void:
	if is_instance_valid(root):
		root.basis = Basis(axis, a)


func _hit_block(v: Vector3i) -> void:
	var why: String = terrain.why_not(v)
	if why != "":
		_toast(why)
		return
	var kind: String = terrain.kind_of(v)
	var pick := _best(kind)
	if float(pick[1]) <= 0.0:
		_toast("Necesitas un pico para romper la piedra")
		return
	var prog: float = block_prog.get(v, 0.0) + float(pick[1])
	var c: Vector3 = terrain.block_center(v)
	_burst(c, Color(0.5, 0.34, 0.21) if kind == "tierra" else Color(0.5, 0.5, 0.56))
	if prog >= HP[kind]:
		block_prog.erase(v)
		terrain.dig(v)
		_spawn_drop(kind, c + Vector3(0, 0.3, 0))
	else:
		block_prog[v] = prog


# ---------------------------------------------------------------- puntería
func _aim_voxel() -> Variant:
	var space := level.get_world_3d().direct_space_state
	var cam: Camera3D = rig.camera()
	var chest := player.global_position + Vector3(0, 1.0, 0)
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (rig.distance + 6.0), 1)
	var r := space.intersect_ray(q)
	if r and r["collider"].has_meta("dig") and chest.distance_to(r["position"]) <= REACH:
		return terrain.voxel_from_hit(r["position"], r["normal"])
	# plan B: rayo corto desde Juli, hacia delante y un poco hacia abajo
	var f := _facing()
	var d2 := (f * cos(0.62) + Vector3(0, -sin(0.62), 0)).normalized()
	var q2 := PhysicsRayQueryParameters3D.create(chest, chest + d2 * 2.8, 1)
	var r2 := space.intersect_ray(q2)
	if r2 and r2["collider"].has_meta("dig"):
		return terrain.voxel_from_hit(r2["position"], r2["normal"])
	return null


func _build_marker() -> void:
	var b := LP.Builder.new(true)
	var t := 0.025
	for ax in [-0.5, 0.5]:
		for ay in [-0.5, 0.5]:
			b.add(LP.box(Vector3(t, t, 1.0)), LP.xf(Vector3(ax, ay, 0)), Color.WHITE)
			b.add(LP.box(Vector3(t, 1.0, t)), LP.xf(Vector3(ax, 0, ay)), Color.WHITE)
			b.add(LP.box(Vector3(1.0, t, t)), LP.xf(Vector3(0, ax, ay)), Color.WHITE)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.95, 0.6)
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	marker = MeshInstance3D.new()
	marker.mesh = b.build()
	marker.material_override = m
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.scale = Vector3(1.02, 1.02, 1.02)
	marker.visible = false
	level.add_child(marker)


func _update_marker() -> void:
	if target == null or not _find_tree().is_empty():
		marker.visible = false
		return
	marker.visible = true
	marker.position = terrain.block_center(target)


# ---------------------------------------------------------------- botín
func _ground_at(x: float, z: float, y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 2.5, z), Vector3(x, y - 8.0, z), 1)
	var r := level.get_world_3d().direct_space_state.intersect_ray(q)
	return r["position"].y if r else y


func _spawn_drop(kind: String, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var col: Color
	match kind:
		"vara":
			mi.mesh = LP.cyl(0.03, 0.035, 0.55, 5)
			col = Color(0.50, 0.32, 0.18)
			mi.rotation = Vector3(randf_range(1.2, 1.9), randf() * TAU, randf_range(-0.4, 0.4))
		"semilla":
			mi.mesh = LP.sphere(0.075, 6, 4)
			col = Color(0.78, 0.5, 0.2)
		"piedra":
			mi.mesh = LP.sphere(0.11, 5, 3)
			col = Color(0.55, 0.56, 0.62)
		_:
			mi.mesh = LP.box(Vector3(0.18, 0.14, 0.18))
			col = Color(0.5, 0.34, 0.21)
	var mat := LP.vmat(0.9)
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = col
	mi.material_override = mat
	mi.position = pos
	level.add_child(mi)
	var ang := randf() * TAU
	var rr := randf_range(0.4, 1.2)
	var lx := pos.x + cos(ang) * rr
	var lz := pos.z + sin(ang) * rr
	var ly := _ground_at(lx, lz, pos.y) + 0.1
	var start := pos
	var tw := create_tween()
	tw.tween_method(_drop_step.bind(mi, start, Vector3(lx, ly, lz)), 0.0, 1.0, 0.55)
	drops.append({"node": mi, "kind": kind, "t": 0.7})


func _drop_step(t: float, mi: Node3D, start: Vector3, land: Vector3) -> void:
	if not is_instance_valid(mi):
		return
	var p := start.lerp(land, t)
	p.y += sin(t * PI) * 0.9
	mi.position = p


func _update_drops(delta: float) -> void:
	var chest := player.global_position + Vector3(0, 0.8, 0)
	for d in drops.duplicate():
		var n: Node3D = d["node"]
		if not is_instance_valid(n):
			drops.erase(d)
			continue
		d["t"] -= delta
		if d["t"] > 0.0:
			continue
		var dist := n.global_position.distance_to(chest)
		if dist < 1.7:
			n.global_position = n.global_position.move_toward(chest, 7.0 * delta)
			if dist < 0.5:
				inv[d["kind"]] += 1
				n.queue_free()
				drops.erase(d)
				_toast("+1 " + str(d["kind"]))
				_refresh()


func _burst(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 9
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9.0, 0)
	p.mesh = LP.box(Vector3(0.07, 0.07, 0.07))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	p.material_override = m
	level.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- fabricar
func _can_craft(r: Dictionary) -> bool:
	if tools[r["id"]]:
		return false
	for k in r["need"].keys():
		if inv[k] < r["need"][k]:
			return false
	return true


func _craft(id: String) -> void:
	for r in RECIPES:
		if r["id"] == id and _can_craft(r):
			for k in r["need"].keys():
				inv[k] -= r["need"][k]
			tools[id] = true
			_toast("¡Fabricaste: " + NAMES[id] + "!")
	_refresh()


func _toggle_panel() -> void:
	if not panel_open and level._busy:
		return
	panel_open = not panel_open
	panel.visible = panel_open
	player.control_enabled = not panel_open
	if panel_open:
		level.touch.hide_controls()
	else:
		level.touch.show_controls()
	_refresh()


func _refresh() -> void:
	if inv_label == null:
		return
	inv_label.text = "Varas %d  ·  Semillas %d  ·  Tierra %d  ·  Piedra %d" % [inv["vara"], inv["semilla"], inv["tierra"], inv["piedra"]]
	var have: Array = []
	for t in tools.keys():
		if tools[t]:
			have.append(NAMES[t])
	tool_label.text = "Herramientas: " + (", ".join(have) if have.size() > 0 else "solo las manos")
	if not panel_open:
		return
	for c in panel_list.get_children():
		c.queue_free()
	for r in RECIPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var need: Array = []
		for k in r["need"].keys():
			need.append("%d %s" % [r["need"][k], NAMES[k].to_lower()])
		var l := Label.new()
		l.text = "%s  —  %s" % [r["name"], ", ".join(need)]
		l.custom_minimum_size = Vector2(340, 0)
		l.add_theme_font_size_override("font_size", 22)
		row.add_child(l)
		var b := Button.new()
		b.text = "Ya la tienes" if tools[r["id"]] else "Fabricar"
		b.disabled = not _can_craft(r)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_craft.bind(r["id"]))
		row.add_child(b)
		panel_list.add_child(row)


# ---------------------------------------------------------------- interfaz
func _lbl(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _top_button(text: String, left: float, right: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = left
	b.offset_right = right
	b.offset_top = 16
	b.offset_bottom = 72
	b.pressed.connect(cb)
	return b


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 6
	add_child(hud)
	inv_label = _lbl(22)
	inv_label.position = Vector2(24, 60)
	hud.add_child(inv_label)
	tool_label = _lbl(20)
	tool_label.position = Vector2(24, 92)
	tool_label.modulate = Color(1, 1, 1, 0.85)
	hud.add_child(tool_label)
	var dot := _lbl(30)
	dot.text = "+"
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -10
	dot.offset_top = -22
	dot.modulate = Color(1, 1, 1, 0.45)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dot)
	toast_label = _lbl(28)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -400
	toast_label.offset_right = 400
	toast_label.offset_top = -150
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toast_label)
	hud.add_child(_top_button("Mochila", -310, -170, _toggle_panel))
	exit_btn = _top_button("Salir", -450, -330, _exit_underground)
	exit_btn.visible = false
	hud.add_child(exit_btn)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -170
	panel.offset_bottom = 170
	panel.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "Mochila · Fabricar"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	panel_list = VBoxContainer.new()
	panel_list.add_theme_constant_override("separation", 12)
	box.add_child(panel_list)
	var close := Button.new()
	close.text = "Cerrar"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(_toggle_panel)
	box.add_child(close)
	panel.add_child(box)
	hud.add_child(panel)


func _toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.1)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


func _exit_underground() -> void:
	player.global_position = Vector3(0, 0.4, 6.5)
	player.velocity = Vector3.ZERO
	_toast("De vuelta en la superficie")
