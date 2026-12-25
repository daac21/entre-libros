extends Node3D
## Efectos del recorrido de rescate (solo cuando ya tienes el mapa): niebla progresiva, antorchas encendidas
## que marcan el camino, cruces de lava intermitentes (daño), cascadas de lava en las paredes y ceniza.

const Route := preload("res://scripts/world3d/adventure_route.gd")
const Skeleton := preload("res://scripts/world3d/skeleton_3d.gd")
## Grupos de esqueletos: [progreso t, desplazamiento lateral, cantidad]. El último es la ciudadela.
const SKEL_GROUPS := [[0.50, 6.0, 2], [0.57, -7.0, 2], [0.66, 6.0, 3], [0.725, -6.0, 2], [0.80, 0.0, 0], [0.9, 0.0, 0]]
const TORCH_FROM := 0.44
const TORCH_TO := 0.985
const TORCH_GAP := 9.0
const LIGHTS := 5
const CYCLE := 8.0
const LAVA_ON := 4.5
const HALF_LEN := 11.0
const HALF_W := 3.2

const LAVA_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform float active = 1.0;
void fragment() {
	float n = sin(UV.x * 14.0 + TIME * 1.6) * sin(UV.y * 10.0 - TIME * 1.2) * 0.5 + 0.5;
	float n2 = sin((UV.x + UV.y) * 22.0 + TIME * 2.3) * 0.5 + 0.5;
	vec3 hot = mix(vec3(1.0, 0.25, 0.02), vec3(1.0, 0.85, 0.2), n * n2);
	vec3 crust = mix(vec3(0.07, 0.05, 0.05), vec3(0.5, 0.13, 0.03), n2 * 0.6);
	vec3 c = mix(crust, hot, clamp(active, 0.0, 1.0));
	ALBEDO = c * 0.35;
	EMISSION = c * (0.35 + 2.0 * active);
	ROUGHNESS = 0.9;
}
"""
const FALL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float s = fract(UV.y * 4.0 - TIME * 0.5 + sin(UV.x * 9.0) * 0.15);
	float n = sin(UV.x * 18.0 + UV.y * 6.0) * 0.5 + 0.5;
	float a = smoothstep(0.1, 0.6, s) * 0.5 + n * 0.35 + 0.15;
	vec3 c = mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.85, 0.25), s * n);
	ALBEDO = c * 1.3;
	ALPHA = clamp(a, 0.0, 1.0) * 0.9;
}
"""

var s: Node
var story: Node
var built := false
var clock := 0.0
var torches: Array = []       # {pos, flame}
var lights: Array = []        # {light, parts}
var streams: Array = []       # {root, mat, light, parts, phase, a, lava}
var ash: CPUParticles3D
var _tick := 0.0
var _dmg_t := 0.0
var _flame_mat: StandardMaterial3D
var checks: Array = []        # {pos, mesh, on}
var cp_idx := -1
var _cp_pos := Vector3.ZERO
var _fall_t := 0.0
var groups: Array = []        # {pos, n, spawned, kids, big}
var _sk_t := 0.0
var _cwait := false


func setup(surv: Node, st: Node) -> void:
	s = surv
	story = st
	visible = false


func _active() -> bool:
	return story != null and int(story.state) >= int(story.MAP_GOT)


func _process(delta: float) -> void:
	if s == null or s.player == null or s.terrain == null:
		return
	if int(story.state) == int(story.RESCUED):
		# misión terminada: se retira todo lo temporal del recorrido (plataformas, lava, antorchas, esqueletos...)
		if built:
			_cleanup()
		return
	if not _active():
		if visible:
			visible = false
			_reset_player()
			_reset_world()
			if s.weather != null:
				s.weather.mist = 0.0
		return
	if not built:
		built = true
		_build()
	visible = true
	clock += delta
	var p: Vector3 = s.player.global_position
	_fog(delta, p)
	_torch_lights(delta, p)
	_flicker()
	_lava(delta, p)
	_ash(p)
	_checkpoints(delta, p)
	_skeletons(delta, p)


func _cleanup() -> void:
	built = false
	visible = false
	for ch in get_children():
		ch.queue_free()
	torches.clear()
	lights.clear()
	streams.clear()
	checks.clear()
	groups.clear()
	ash = null
	cp_idx = -1
	_cwait = false
	_reset_player()
	if s.weather != null:
		s.weather.mist = 0.0


func _reset_world() -> void:
	for g in groups:
		for k in g["kids"]:
			if is_instance_valid(k):
				k.queue_free()
		g["kids"] = []
		g["spawned"] = false
	cp_idx = -1
	_cwait = false
	for ck in checks:
		ck["on"] = false
		var m: StandardMaterial3D = ck["mat"]
		m.albedo_color = Color(0.3, 0.45, 0.5)
		m.emission = Color(0.2, 0.5, 0.6)
		m.emission_energy_multiplier = 0.6


func _reset_player() -> void:
	if s.player != null and s.player.speed_mods.has("lava"):
		s.player.speed_mods["lava"] = 1.0


func _gy(x: float, z: float) -> float:
	return float(s.terrain.column_top(floori(x), floori(z)))


# ---------------------------------------------------------------- construcción
func _build() -> void:
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.albedo_color = Color(1.0, 0.6, 0.15)
	_flame_mat.emission_enabled = true
	_flame_mat.emission = Color(1.0, 0.55, 0.1)
	_flame_mat.emission_energy_multiplier = 2.5
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.36, 0.24, 0.12)
	# antorchas a ambos lados del camino, alternadas
	var total := Route.total_length()
	var n := int((TORCH_TO - TORCH_FROM) * total / TORCH_GAP)
	for i in range(n):
		var t := TORCH_FROM + float(i) * TORCH_GAP / total
		var pt := Route.point_at(t)
		var side := 1.0 if i % 2 == 0 else -1.0
		var q := pt + Route.dir_at(t).orthogonal() * 3.6 * side
		var y := _gy(q.x, q.y)
		var root := Node3D.new()
		root.position = Vector3(q.x, y, q.y)
		add_child(root)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, 1.5, 0.14)
		post.mesh = pm
		post.material_override = post_mat
		post.position = Vector3(0, 0.75, 0)
		root.add_child(post)
		var flame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.26, 0.34, 0.26)
		flame.mesh = fm
		flame.material_override = _flame_mat
		flame.position = Vector3(0, 1.68, 0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(flame)
		torches.append({"pos": root.position + Vector3(0, 1.75, 0), "flame": flame})
	# luces reutilizables (solo las antorchas más cercanas iluminan de verdad)
	for i in range(LIGHTS):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.35)
		l.light_energy = 1.7
		l.omni_range = 10.0
		l.omni_attenuation = 1.3
		l.visible = false
		add_child(l)
		var ps := _embers(10, 1.3, 0.35)
		l.add_child(ps)
		lights.append({"light": l, "parts": ps})
	# cruces de lava
	var sh := Shader.new()
	sh.code = LAVA_SHADER
	var fsh := Shader.new()
	fsh.code = FALL_SHADER
	for i in range(Route.LAVA_T.size()):
		_make_stream(float(Route.LAVA_T[i]), float(i) * 2.7, sh, fsh)
	_build_cliffs(sh)
	_build_checkpoints()
	_build_skeleton_groups()
	# ceniza que cae en la montaña
	ash = CPUParticles3D.new()
	ash.amount = 60
	ash.lifetime = 5.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(14, 1, 14)
	ash.direction = Vector3(0.3, -1, 0.1)
	ash.spread = 20.0
	ash.initial_velocity_min = 0.6
	ash.initial_velocity_max = 1.4
	ash.gravity = Vector3(0, -0.2, 0)
	var am := BoxMesh.new()
	am.size = Vector3(0.05, 0.05, 0.05)
	ash.mesh = am
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.7, 0.65, 0.62)
	ash.material_override = amat
	ash.emitting = false
	add_child(ash)


func _embers(amount: int, life: float, size: float) -> CPUParticles3D:
	var ps := CPUParticles3D.new()
	ps.amount = amount
	ps.lifetime = life
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 25.0
	ps.initial_velocity_min = 0.6
	ps.initial_velocity_max = 1.6
	ps.gravity = Vector3(0, 0.4, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.06) * size * 3.0
	ps.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.6, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.1)
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ps.material_override = m
	ps.emitting = false
	return ps


func _make_stream(t: float, phase: float, sh: Shader, fsh: Shader) -> void:
	var c := Route.point_at(t)
	var d := Route.dir_at(t)
	var nrm := d.orthogonal()
	var root := Node3D.new()
	var cy := _gy(c.x, c.y)
	root.position = Vector3(c.x, cy, c.y)
	root.rotation.y = atan2(-nrm.y, nrm.x)       # el eje X local va a lo ancho del camino
	add_child(root)
	# superficie: cuatro esquinas apoyadas en el terreno
	var corners := [Vector2(-HALF_LEN, -HALF_W), Vector2(HALF_LEN, -HALF_W), Vector2(HALF_LEN, HALF_W), Vector2(-HALF_LEN, HALF_W)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0, 1, 2, 0, 2, 3]:
		var cl: Vector2 = corners[idx]
		var w := c + nrm * cl.x + d * cl.y
		var y := _gy(w.x, w.y) - cy + 0.4
		st.set_normal(Vector3.UP)
		st.set_uv(uvs[idx])
		st.add_vertex(Vector3(cl.x, y, cl.y))
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("active", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.4, 0.1)
	light.omni_range = 20.0
	light.light_energy = 3.0
	light.position = Vector3(0, 1.6, 0)
	root.add_child(light)
	var ps := _embers(30, 1.8, 0.5)
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(HALF_LEN, 0.1, HALF_W)
	ps.position = Vector3(0, 0.6, 0)
	root.add_child(ps)
	# cascadas de lava en las paredes a ambos lados
	for sgn_v in [-1.0, 1.0]:
		var sgn: float = sgn_v
		var wx: Vector2 = c + nrm * (HALF_LEN + 0.5) * sgn
		var by := _gy(wx.x, wx.y) - cy
		var fs := SurfaceTool.new()
		fs.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fx: float = (HALF_LEN + 0.5) * sgn
		var q := [Vector3(fx, by, -2.6), Vector3(fx, by, 2.6), Vector3(fx, by + 34.0, 2.6), Vector3(fx, by + 34.0, -2.6)]
		var qu := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for idx2 in [0, 1, 2, 0, 2, 3]:
			fs.set_normal(Vector3(-sgn, 0, 0))
			fs.set_uv(qu[idx2])
			fs.add_vertex(q[idx2])
		var fmat := ShaderMaterial.new()
		fmat.shader = fsh
		var fmi := MeshInstance3D.new()
		fmi.mesh = fs.commit()
		fmi.material_override = fmat
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fmi)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.35, 0.08)
		fl.omni_range = 16.0
		fl.light_energy = 1.6
		fl.position = Vector3(fx - sgn * 2.0, by + 6.0, 0)
		root.add_child(fl)
	streams.append({"root": root, "mat": mat, "light": light, "parts": ps, "phase": phase, "a": 1.0, "lava": true})


# ---------------------------------------------------------------- niebla
func _fog(delta: float, p: Vector3) -> void:
	if s.weather == null:
		return
	var info := Route.path_info(p.x, p.z)
	var want := 0.0
	if info.y < 260.0:
		want = smoothstep(0.42, 0.9, info.x) * (1.0 - smoothstep(90.0, 260.0, info.y))
	var cur: float = s.weather.mist
	s.weather.mist = lerpf(cur, want, clampf(delta * 0.7, 0.0, 1.0))


# ---------------------------------------------------------------- antorchas
func _flicker() -> void:
	for i in range(torches.size()):
		var f: MeshInstance3D = torches[i]["flame"]
		var k := 1.0 + 0.18 * sin(clock * 13.0 + float(i) * 1.7) + 0.08 * sin(clock * 31.0 + float(i))
		f.scale = Vector3(k, 0.9 + (k - 1.0) * 2.0, k)


func _torch_lights(delta: float, p: Vector3) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	var near: Array = []
	for i in range(torches.size()):
		var d: float = (torches[i]["pos"] as Vector3).distance_to(p)
		if d < 50.0:
			near.append([d, i])
	near.sort_custom(_by_d)
	for k in range(LIGHTS):
		var l: OmniLight3D = lights[k]["light"]
		var ps: CPUParticles3D = lights[k]["parts"]
		if k < near.size():
			l.global_position = torches[int(near[k][1])]["pos"]
			l.visible = true
			ps.emitting = true
		else:
			l.visible = false
			ps.emitting = false


func _by_d(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0])


# ---------------------------------------------------------------- lava
func _lava(delta: float, p: Vector3) -> void:
	_dmg_t -= delta
	var in_lava := false
	for st in streams:
		var root: Node3D = st["root"]
		var near := root.global_position.distance_to(p)
		var ph := fmod(clock + float(st["phase"]), CYCLE)
		var on := ph < LAVA_ON
		var target := 1.0 if on else 0.0
		if not on and ph > CYCLE - 0.9:
			target = 0.3 + 0.25 * sin(clock * 20.0)       # aviso: la lava va a volver
		st["lava"] = on
		var a: float = lerpf(float(st["a"]), target, clampf(delta * 7.0, 0.0, 1.0))
		st["a"] = a
		(st["mat"] as ShaderMaterial).set_shader_parameter("active", a)
		(st["light"] as OmniLight3D).light_energy = 0.5 + 3.0 * a
		(st["parts"] as CPUParticles3D).emitting = near < 90.0 and a > 0.5
		if on and near < 30.0:
			var lp: Vector3 = root.to_local(p)
			if absf(lp.x) < HALF_LEN and absf(lp.z) < HALF_W and lp.y < 1.8 and lp.y > -4.0:
				in_lava = true
	if s.player.speed_mods.has("lava") or in_lava:
		s.player.speed_mods["lava"] = 0.5 if in_lava else 1.0
	if in_lava and _dmg_t <= 0.0 and s.health != null:
		_dmg_t = 0.4
		s.health.damage(2.0)
		s._toast("¡La lava te quema!")


func _ash(p: Vector3) -> void:
	if ash == null:
		return
	var info := Route.path_info(p.x, p.z)
	var on := info.y < 200.0 and info.x > 0.6
	ash.emitting = on
	if on:
		ash.global_position = p + Vector3(0, 6, 0)


# ---------------------------------------------------------------- acantilados y plataformas
func _build_cliffs(lava_sh: Shader) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.38, 0.36)
	stone.roughness = 1.0
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.6, 0.55, 0.5)
	var lm := ShaderMaterial.new()
	lm.shader = lava_sh
	lm.set_shader_parameter("active", 1.0)
	for ci in range(Route.CHASM_T.size()):
		var tc: float = Route.CHASM_T[ci]
		var c := Route.point_at(tc)
		var d := Route.dir_at(tc)
		var nrm := d.orthogonal()
		var pa := c - d * 8.8
		var pb := c + d * 8.8
		var y0 := _gy(pa.x, pa.y)
		var y1 := _gy(pb.x, pb.y)
		# lava en el fondo de la grieta (visual)
		var fy := _gy(c.x, c.y)
		var lq := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		qm.size = Vector2(24, 24)
		lq.mesh = qm
		lq.material_override = lm
		lq.position = Vector3(c.x, fy + 0.4, c.y)
		lq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lq)
		var slab_len := 4.6
		var gap := 1.0
		var start := -(3.0 * slab_len + 2.0 * gap) * 0.5
		for i in range(3):
			var sp := start + slab_len * 0.5 + float(i) * (slab_len + gap)
			var lat := 0.0
			var off := 0.0
			if ci == 1:
				lat = 0.8 * (1.0 if i % 2 == 0 else -1.0)        # zigzag
			if ci == 2:
				off = 0.3 * float(i)                              # escalones hacia arriba
			var top := lerpf(y0, y1, clampf((sp + 8.8) / 17.6, 0.0, 1.0)) + off
			var w := c + d * sp + nrm * lat
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = Vector3(w.x, top - 0.45, w.y)
			body.rotation.y = atan2(d.x, d.y)
			var box := BoxMesh.new()
			box.size = Vector3(5.0, 0.9, slab_len)
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = stone
			body.add_child(mi)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(5.0, 0.9, slab_len)
			cs.shape = bs
			body.add_child(cs)
			var cap := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(5.2, 0.12, slab_len + 0.2)
			cap.mesh = cm
			cap.material_override = trim
			cap.position = Vector3(0, 0.45, 0)
			body.add_child(cap)
			# roca colgante bajo la plataforma
			var under := MeshInstance3D.new()
			var um := BoxMesh.new()
			um.size = Vector3(2.4, 2.2, slab_len * 0.6)
			under.mesh = um
			under.material_override = stone
			under.position = Vector3(0, -1.5, 0)
			body.add_child(under)
			add_child(body)


# ---------------------------------------------------------------- puntos de control
func _build_checkpoints() -> void:
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.45, 0.42, 0.4)
	for i in range(Route.CHECK_T.size()):
		var t: float = Route.CHECK_T[i]
		var c := Route.point_at(t)
		var d := Route.dir_at(t)
		var side := 1.0 if i % 2 == 0 else -1.0
		var q := c + d.orthogonal() * 3.2 * side
		var root := Node3D.new()
		root.position = Vector3(q.x, _gy(q.x, q.y), q.y)
		add_child(root)
		var pil := MeshInstance3D.new()
		var pmh := BoxMesh.new()
		pmh.size = Vector3(0.5, 1.8, 0.5)
		pil.mesh = pmh
		pil.material_override = pm
		pil.position = Vector3(0, 0.9, 0)
		root.add_child(pil)
		var gem := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.38, 0.38, 0.38)
		gem.mesh = gm
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.3, 0.45, 0.5)
		gmat.emission_enabled = true
		gmat.emission = Color(0.2, 0.5, 0.6)
		gmat.emission_energy_multiplier = 0.6
		gem.material_override = gmat
		gem.position = Vector3(0, 2.2, 0)
		gem.rotation = Vector3(0.6, 0.5, 0.0)
		root.add_child(gem)
		checks.append({"pos": Vector3(c.x, _gy(c.x, c.y) + 1.2, c.y), "post": root.position, "gem": gem, "mat": gmat, "on": false})


func _checkpoints(delta: float, p: Vector3) -> void:
	for i in range(checks.size()):
		var ck: Dictionary = checks[i]
		var gem: MeshInstance3D = ck["gem"]
		gem.rotation.y += delta * 1.5
		if not bool(ck["on"]) and (ck["post"] as Vector3).distance_to(p) < 4.5:
			ck["on"] = true
			var m: StandardMaterial3D = ck["mat"]
			m.albedo_color = Color(0.4, 1.0, 0.6)
			m.emission = Color(0.2, 1.0, 0.5)
			m.emission_energy_multiplier = 2.5
			if i > cp_idx:
				cp_idx = i
				_cp_pos = ck["pos"]
				s._toast("Punto de control guardado")
	# caída al vacío: regresa al último punto de control
	if cp_idx < 0:
		return
	_fall_t -= delta
	if p.y < _cp_pos.y - 9.0 and _fall_t <= 0.0:
		_fall_t = 1.5
		s.player.global_position = _cp_pos
		s.player.velocity = Vector3.ZERO
		if s.health != null and s.health.value > 4.0:
			s.health.damage(2.0)
		s._toast("Caíste. Vuelves al último punto de control")


# ---------------------------------------------------------------- esqueletos
func _build_skeleton_groups() -> void:
	for g in SKEL_GROUPS:
		var n: int = g[2]
		if n <= 0:
			continue
		var t: float = g[0]
		var c := Route.point_at(t) + Route.dir_at(t).orthogonal() * float(g[1])
		groups.append({"pos": Vector3(c.x, 0.0, c.y), "n": n, "spawned": false, "kids": [], "big": false})
	# ciudadela: guardia alrededor de Candy y capitán en la entrada
	var dest := Route.DEST
	var back := Route.dir_at(1.0)
	var cit := dest - back * 11.0
	groups.append({"pos": Vector3(cit.x, 0.0, cit.y), "n": 1, "spawned": false, "kids": [], "big": true})
	groups.append({"pos": Vector3(dest.x, 0.0, dest.y), "n": 5, "spawned": false, "kids": [], "big": false, "ring": 9.0})


func _skeletons(delta: float, p: Vector3) -> void:
	_sk_t -= delta
	if _sk_t > 0.0:
		return
	_sk_t = 0.5
	_finale(p)
	for g in groups:
		if bool(g["spawned"]):
			continue
		var gp: Vector3 = g["pos"]
		if Vector2(gp.x - p.x, gp.z - p.z).length() > 75.0:
			continue
		g["spawned"] = true
		var n: int = g["n"]
		var ring: float = float(g.get("ring", 3.0))
		for i in range(n):
			var a := TAU * float(i) / float(maxi(n, 1)) + 0.7
			var off := Vector2(cos(a), sin(a)) * (ring if n > 1 else 0.0)
			var x := gp.x + off.x
			var z := gp.z + off.y
			var sk: CharacterBody3D = Skeleton.new()
			add_child(sk)
			sk.setup(s, s.player, Vector3(x, _gy(x, z), z), bool(g["big"]))
			g["kids"].append(sk)


# ---------------------------------------------------------------- final: rescate de Candy
func _finale(p: Vector3) -> void:
	if int(story.state) >= int(story.RESCUED) or groups.size() < 2:
		return
	var dest := Route.DEST
	var dd := Vector2(p.x - dest.x, p.z - dest.y).length()
	var cit_open := bool(groups[groups.size() - 1]["spawned"])
	if cit_open and not _cwait:
		_cwait = true
		story.candy_wait_at(Vector3(dest.x, _gy(dest.x, dest.y) + 0.3, dest.y))
	if not cit_open or dd > 22.0:
		return
	for gi in [groups.size() - 2, groups.size() - 1]:
		for k in groups[gi]["kids"]:
			if is_instance_valid(k):
				return
	story.play_farewell(Vector3(dest.x, _gy(dest.x, dest.y), dest.y))
