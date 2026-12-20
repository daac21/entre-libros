extends Control
## Menú principal: escena 3D de cuento con Juli y Candy (sus modelos reales) y botones verde/crema.
## Todo se genera por código: sin imágenes ni sonidos externos.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const JuliScript := preload("res://scripts/world3d/juli_3d.gd")
const CandyScript := preload("res://scripts/world3d/candy_3d.gd")

const CREAM := Color(0.97, 0.95, 0.82)
const OLIVE := Color(0.38, 0.54, 0.25)
const INK := Color(0.20, 0.27, 0.13)
const GOLD := Color(0.98, 0.82, 0.35)
const PLUM := Color(0.30, 0.13, 0.33)

var _cam: Camera3D
var _juli: Node3D
var _candy: Node3D
var _t := 0.0
var _clouds: Array = []
var _islands: Array = []
var _butterflies: Array = []
var _blink := 0.0
var _next_blink := 2.0
var _panel: Control
var _sound_btn: Button
var _sound_icon: MenuIcon
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	_noise.seed = 5
	_noise.frequency = 0.12
	_build_world()
	_build_ui()
	get_viewport().size_changed.connect(_place_camera)


func _process(delta: float) -> void:
	_t += delta
	for c in _clouds:
		var n: Node3D = c
		n.position.x += delta * 0.35
		if n.position.x > 70.0:
			n.position.x = -70.0
	for e in _islands:
		var n2: Node3D = e[0]
		n2.position.y = float(e[1]) + sin(_t * 0.6 + float(e[2])) * 0.35
		n2.rotation.y = sin(_t * 0.2 + float(e[2])) * 0.08
	for bf in _butterflies:
		_fly(bf, delta)
	if _candy:
		_candy.animate(delta, 0.0, true, 0.0, false)
	if _juli:
		_juli._body.scale = Vector3(1.0, 1.0 + sin(_t * 1.8) * 0.006, 1.0)
		_juli._hair.rotation.x = 0.1 + sin(_t * 1.5) * 0.03
		_juli._hair.rotation.z = sin(_t * 1.1) * 0.04
		_juli._head.rotation = Vector3(0.12 + sin(_t * 0.8) * 0.02, -0.35 + sin(_t * 0.5) * 0.05, 0.1)
		_next_blink -= delta
		if _next_blink <= 0.0:
			_blink = 0.14
			_next_blink = randf_range(2.2, 4.8)
		_blink = maxf(0.0, _blink - delta)
		for eye in _juli._eyes:
			eye.scale.y = 0.12 if _blink > 0.0 else 1.0


# ───────────────────────── escena 3D ─────────────────────────

func _place_camera() -> void:
	if _cam == null:
		return
	var vs := get_viewport_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	_cam.position = Vector3(-0.348 * aspect, 1.1, 3.0)
	_cam.rotation_degrees = Vector3(5.0, 0.0, 0.0)


func _ground_h(x: float, z: float) -> float:
	var d := Vector2(x * 0.55, z - 0.4).length()
	var wgt := smoothstep(1.6, 5.5, d)
	var h := _noise.get_noise_2d(x, z) * 1.1 * wgt
	if z < -3.0:
		h += (-z - 3.0) * 0.16
	return h


func _build_world() -> void:
	var w := Node3D.new()
	w.name = "Escena3D"
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.46, 0.88)
	sm.sky_horizon_color = Color(0.86, 0.84, 0.96)
	sm.ground_horizon_color = Color(0.86, 0.84, 0.96)
	sm.ground_bottom_color = Color(0.5, 0.65, 0.5)
	sm.sky_curve = 0.18
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.88)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.86, 0.98)
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 160.0, 0.0)
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 1.25
	w.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.far = 220.0
	w.add_child(_cam)
	_cam.current = true
	_place_camera()
	_build_ground(w)
	_build_props(w)
	_build_backdrop(w)
	_build_cabin(w)
	_build_islands(w)
	_build_clouds(w)
	_build_particles(w)
	_build_butterflies(w)
	_build_characters(w)


func _build_ground(parent: Node3D) -> void:
	var b := LP.Builder.new(true)
	var x0 := -34.0
	var z0 := -46.0
	var step := 1.4
	for iz in 38:
		for ix in 49:
			var xa := x0 + float(ix) * step
			var xb := xa + step
			var za := z0 + float(iz) * step
			var zb := za + step
			var a := Vector3(xa, _ground_h(xa, za), za)
			var bb := Vector3(xb, _ground_h(xb, za), za)
			var c := Vector3(xa, _ground_h(xa, zb), zb)
			var d := Vector3(xb, _ground_h(xb, zb), zb)
			var far := smoothstep(-8.0, -40.0, za)
			for tri in 2:
				var n := _noise.get_noise_2d(xa * 3.1 + float(tri) * 7.0, za * 3.1)
				var col := Color(0.36, 0.66, 0.26).lerp(Color(0.66, 0.86, 0.36), clampf(n * 0.9 + 0.5, 0.0, 1.0))
				col = col.lerp(Color(0.33, 0.58, 0.48), far * 0.6)
				if tri == 0:
					b.tri(a, bb, c, col)
				else:
					b.tri(bb, d, c, col)
	parent.add_child(LP.mesh_instance(b.build(), LP.vmat(0.95)))


func _add_tree(b, pos: Vector3, s: float, kind: int) -> void:
	b.add(LP.cyl(0.09 * s, 0.13 * s, 0.9 * s, 6), LP.xf(pos + Vector3(0, 0.45 * s, 0)), Color(0.45, 0.3, 0.18))
	var g := [Color(0.25, 0.55, 0.28), Color(0.35, 0.66, 0.3), Color(0.3, 0.6, 0.38)]
	var col: Color = g[kind % 3]
	if kind == 7:
		col = Color(0.97, 0.68, 0.80)
	if kind % 2 == 0:
		b.add(LP.sphere(0.75 * s, 7, 4), LP.xf(pos + Vector3(0, 1.45 * s, 0), Vector3.ZERO, Vector3(1.0, 0.9, 1.0)), col)
		b.add(LP.sphere(0.5 * s, 7, 4), LP.xf(pos + Vector3(0.4 * s, 1.1 * s, 0.2 * s)), col.lightened(0.12))
	else:
		b.add(LP.cone(0.8 * s, 1.2 * s, 7), LP.xf(pos + Vector3(0, 1.3 * s, 0)), col)
		b.add(LP.cone(0.6 * s, 1.0 * s, 7), LP.xf(pos + Vector3(0, 1.95 * s, 0)), col.lightened(0.1))


func _build_props(parent: Node3D) -> void:
	var b := LP.Builder.new(true)
	# roca donde se sienta Juli y rocas pequeñas
	b.add(LP.sphere(1.0, 10, 6), LP.xf(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.6, 0.45, 1.25)), Color(0.58, 0.57, 0.62))
	b.add(LP.sphere(1.0, 8, 4), LP.xf(Vector3(-0.2, 0.34, -0.1), Vector3.ZERO, Vector3(1.25, 0.2, 0.95)), Color(0.42, 0.62, 0.3))
	b.add(LP.sphere(0.5, 7, 4), LP.xf(Vector3(-2.0, 0.0, 0.9), Vector3.ZERO, Vector3(1.0, 0.6, 0.8)), Color(0.5, 0.5, 0.56))
	b.add(LP.sphere(0.4, 7, 4), LP.xf(Vector3(2.2, 0.0, -0.4), Vector3.ZERO, Vector3(1.0, 0.6, 0.9)), Color(0.55, 0.54, 0.6))
	# valla de madera
	var wood := Color(0.55, 0.38, 0.22)
	var px := -9.0
	var fz := -1.9
	while px < 3.6:
		var h0 := _ground_h(px, fz)
		var h1 := _ground_h(px + 1.5, fz)
		b.add(LP.box(Vector3(0.14, 1.0, 0.14)), LP.xf(Vector3(px, h0 + 0.45, fz)), wood)
		var ang := rad_to_deg(atan2(h1 - h0, 1.5))
		for ry in [0.4, 0.75]:
			b.add(LP.box(Vector3(1.5, 0.09, 0.07)), LP.xf(Vector3(px + 0.75, (h0 + h1) * 0.5 + float(ry), fz + 0.05), Vector3(0, 0, ang)), wood.lightened(0.08))
		px += 1.5
	b.add(LP.box(Vector3(0.14, 1.0, 0.14)), LP.xf(Vector3(px, _ground_h(px, fz) + 0.45, fz)), wood)
	# farol
	b.add(LP.box(Vector3(0.1, 1.4, 0.1)), LP.xf(Vector3(-2.5, 0.7, -0.8)), Color(0.28, 0.23, 0.2))
	b.add(LP.cone(0.28, 0.25, 4), LP.xf(Vector3(-2.5, 1.72, -0.8)), Color(0.25, 0.2, 0.18))
	b.add(LP.box(Vector3(0.34, 0.05, 0.34)), LP.xf(Vector3(-2.5, 1.38, -0.8)), Color(0.25, 0.2, 0.18))
	# flores y pasto
	var pal := [Color(1.0, 0.55, 0.75), Color(1.0, 0.85, 0.25), Color(1.0, 0.6, 0.2), Color(0.72, 0.52, 0.95), Color(0.97, 0.95, 0.97), Color(0.5, 0.7, 1.0)]
	for i in 190:
		var x := _rng.randf_range(-10.0, 10.0)
		var z := _rng.randf_range(-3.2, 3.6)
		if absf(x) < 1.8 and absf(z) < 1.4:
			continue
		var y := _ground_h(x, z)
		var s := _rng.randf_range(0.7, 1.4)
		b.add(LP.cyl(0.012, 0.012, 0.22 * s, 4), LP.xf(Vector3(x, y + 0.11 * s, z)), Color(0.3, 0.6, 0.25))
		var pc: Color = pal[_rng.randi() % pal.size()]
		b.add(LP.sphere(0.075 * s, 6, 3), LP.xf(Vector3(x, y + 0.24 * s, z)), pc)
		b.add(LP.sphere(0.035 * s, 5, 3), LP.xf(Vector3(x, y + 0.27 * s, z + 0.03)), Color(1.0, 0.9, 0.3))
	for i in 300:
		var gx := _rng.randf_range(-11.0, 11.0)
		var gz := _rng.randf_range(-3.5, 3.8)
		if absf(gx) < 1.6 and absf(gz) < 1.2:
			continue
		var gh := _rng.randf_range(0.2, 0.4)
		var gc := Color(0.3, 0.62, 0.26).lerp(Color(0.6, 0.85, 0.35), _rng.randf())
		b.add(LP.cone(0.07, gh, 4), LP.xf(Vector3(gx, _ground_h(gx, gz) + gh * 0.5, gz), Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-12, 12))), gc)
	# árboles de las colinas
	for i in 70:
		var tx := _rng.randf_range(-32.0, 32.0)
		var tz := _rng.randf_range(-34.0, -5.0)
		if absf(tx - 6.5) < 5.0 and absf(tz + 10.0) < 4.5:
			continue
		if absf(tx + 3.0) < 3.5 and tz < -18.0:
			continue
		var tpos := Vector3(tx, _ground_h(tx, tz) - 0.1, tz)
		_add_tree(b, tpos, _rng.randf_range(1.3, 2.7), _rng.randi() % 9)
	parent.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9)))
	# luz del farol
	var lamp := LP.mesh_instance(LP.box(Vector3(0.26, 0.34, 0.26)), LP.emissive(Color(1.0, 0.78, 0.4), 2.2), Vector3(-2.5, 1.55, -0.8))
	parent.add_child(lamp)
	var ol := OmniLight3D.new()
	ol.position = Vector3(-2.5, 1.55, -0.6)
	ol.light_color = Color(1.0, 0.78, 0.45)
	ol.light_energy = 1.3
	ol.omni_range = 4.0
	parent.add_child(ol)
	# sombras suaves bajo los personajes
	for sd in [[Vector3(0, 0.02, 0), 1.9], [Vector3(0.62, 0.03, 0.55), 0.38]]:
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(sd[1])
		cyl.bottom_radius = float(sd[1])
		cyl.height = 0.01
		cyl.radial_segments = 16
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.05, 0.15, 0.05, 0.3)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := LP.mesh_instance(cyl, mat, sd[0])
		parent.add_child(mi)


func _build_backdrop(parent: Node3D) -> void:
	var b := LP.Builder.new(true)
	var mts := [[-50.0, -62.0, 14.0, 24.0], [-30.0, -58.0, 12.0, 20.0], [-8.0, -64.0, 16.0, 28.0], [14.0, -60.0, 13.0, 22.0], [34.0, -64.0, 15.0, 26.0], [54.0, -58.0, 12.0, 18.0], [-62.0, -50.0, 12.0, 16.0]]
	var i := 0
	for m in mts:
		var tint := Color(0.50, 0.55, 0.72).lerp(Color(0.62, 0.56, 0.74), float(i % 3) / 3.0)
		b.add(LP.cone(float(m[2]), float(m[3]), 7), LP.xf(Vector3(float(m[0]), float(m[3]) * 0.5 - 3.0, float(m[1]))), tint)
		b.add(LP.cone(float(m[2]) * 0.45, float(m[3]) * 0.4, 7), LP.xf(Vector3(float(m[0]) + 1.0, float(m[3]) * 0.8 - 3.0, float(m[1]) + 2.0)), tint.lightened(0.25))
		i += 1
	# acantilado de la cascada
	b.add(LP.box(Vector3(11.0, 13.0, 5.0)), LP.xf(Vector3(-3.0, 4.5, -24.0)), Color(0.58, 0.52, 0.55))
	b.add(LP.box(Vector3(7.0, 6.0, 4.0)), LP.xf(Vector3(-9.5, 1.5, -22.0)), Color(0.52, 0.47, 0.52))
	b.add(LP.sphere(1.0, 8, 4), LP.xf(Vector3(-3.0, 11.0, -24.0), Vector3.ZERO, Vector3(6.0, 1.3, 3.0)), Color(0.38, 0.64, 0.3))
	b.add(LP.sphere(1.0, 8, 4), LP.xf(Vector3(-9.5, 4.5, -22.0), Vector3.ZERO, Vector3(4.0, 1.0, 2.6)), Color(0.4, 0.66, 0.32))
	for k in 8:
		_add_tree(b, Vector3(-7.0 + float(k) * 1.5, 11.6, -24.0 + _rng.randf_range(-1.0, 1.0)), _rng.randf_range(1.4, 2.2), k)
	parent.add_child(LP.mesh_instance(b.build(), LP.vmat(0.95)))
	# cascada animada
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() {\n\tfloat s = sin(UV.x * 24.0 + UV.y * 3.0) * 0.5 + 0.5;\n\tfloat f = fract(UV.y * 7.0 - TIME * 1.3);\n\tALBEDO = mix(vec3(0.62, 0.82, 1.0), vec3(1.0), f * 0.6 + s * 0.2);\n\tALPHA = 0.88;\n}\n"
	var wm := ShaderMaterial.new()
	wm.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 8.6)
	parent.add_child(LP.mesh_instance(q, wm, Vector3(-3.0, 6.9, -21.45)))
	var mist := SphereMesh.new()
	mist.radius = 1.6
	mist.height = 1.6
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 1, 1, 0.55)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	parent.add_child(LP.mesh_instance(mist, mm, Vector3(-3.0, 2.9, -20.8)))


func _build_cabin(parent: Node3D) -> void:
	var cab := Node3D.new()
	var cx := 6.5
	var cz := -10.0
	cab.position = Vector3(cx, _ground_h(cx, cz) - 0.1, cz)
	cab.rotation_degrees.y = -18.0
	parent.add_child(cab)
	var b := LP.Builder.new(true)
	b.add(LP.box(Vector3(5.2, 1.8, 4.0)), LP.xf(Vector3(0, -0.4, 0)), Color(0.5, 0.5, 0.55))
	b.add(LP.box(Vector3(4.6, 2.4, 3.4)), LP.xf(Vector3(0, 1.2, 0)), Color(0.93, 0.87, 0.75))
	b.add(LP.box(Vector3(4.9, 1.7, 3.7)), LP.xf(Vector3(0, 3.25, 0)), Color(0.78, 0.62, 0.44))
	b.add(LP.prism(Vector3(5.6, 2.0, 4.2), 0.5), LP.xf(Vector3(0, 5.1, 0)), Color(0.72, 0.26, 0.28))
	b.add(LP.box(Vector3(0.6, 1.6, 0.6)), LP.xf(Vector3(1.6, 5.4, -0.6)), Color(0.56, 0.54, 0.58))
	var dark := Color(0.36, 0.25, 0.16)
	for sx in [-2.3, 2.3]:
		b.add(LP.box(Vector3(0.16, 2.4, 0.16)), LP.xf(Vector3(float(sx), 1.2, 1.72)), dark)
	b.add(LP.box(Vector3(4.9, 0.14, 0.1)), LP.xf(Vector3(0, 2.4, 1.86)), dark)
	b.add(LP.box(Vector3(1.25, 1.85, 0.08)), LP.xf(Vector3(0, 0.92, 1.72)), dark)
	b.add(LP.box(Vector3(1.0, 1.65, 0.1)), LP.xf(Vector3(0, 0.83, 1.76)), Color(0.5, 0.3, 0.17))
	b.add(LP.box(Vector3(1.7, 0.2, 0.7)), LP.xf(Vector3(0, 0.1, 2.1)), Color(0.62, 0.6, 0.64))
	for sx2 in [-1.45, 1.45]:
		b.add(LP.box(Vector3(0.8, 0.12, 0.3)), LP.xf(Vector3(float(sx2), 0.95, 1.9)), dark)
		for fx in [-0.25, 0.0, 0.25]:
			b.add(LP.sphere(0.1, 6, 3), LP.xf(Vector3(float(sx2) + float(fx), 1.08, 1.92)), Color(1.0, 0.55, 0.75))
	cab.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9)))
	var glow := LP.emissive(Color(1.0, 0.78, 0.42), 1.8)
	for wp in [Vector3(-1.45, 1.55, 1.74), Vector3(1.45, 1.55, 1.74), Vector3(-1.2, 3.3, 1.88), Vector3(1.2, 3.3, 1.88)]:
		cab.add_child(LP.mesh_instance(LP.box(Vector3(0.62, 0.8, 0.08)), glow, wp))
	var ol := OmniLight3D.new()
	ol.position = Vector3(0, 2.0, 3.0)
	ol.light_color = Color(1.0, 0.8, 0.5)
	ol.light_energy = 0.8
	ol.omni_range = 7.0
	cab.add_child(ol)


func _build_islands(parent: Node3D) -> void:
	var defs := [[Vector3(2.0, 8.5, -26.0), 1.0], [Vector3(11.0, 12.5, -34.0), 1.3], [Vector3(-14.0, 10.0, -30.0), 0.9], [Vector3(-2.0, 16.0, -44.0), 1.5]]
	var i := 0
	for d in defs:
		var isl := Node3D.new()
		var b := LP.Builder.new(true)
		b.add(LP.cone(3.0, 3.4, 8), LP.xf(Vector3(0, -1.7, 0), Vector3(180, 0, 0)), Color(0.52, 0.46, 0.5))
		b.add(LP.cone(1.6, 2.2, 6), LP.xf(Vector3(0.8, -3.4, 0.2), Vector3(180, 0, 0)), Color(0.46, 0.4, 0.45))
		b.add(LP.cyl(3.1, 3.0, 0.6, 10), LP.xf(Vector3(0, 0.1, 0)), Color(0.45, 0.72, 0.3))
		b.add(LP.sphere(1.4, 8, 4), LP.xf(Vector3(0.6, 0.4, -0.2), Vector3.ZERO, Vector3(1.0, 0.5, 1.0)), Color(0.55, 0.8, 0.36))
		_add_tree(b, Vector3(-1.4, 0.3, 0.4), 1.2, 7)
		_add_tree(b, Vector3(1.6, 0.35, 0.9), 1.0, 1)
		_add_tree(b, Vector3(-0.2, 0.3, -1.3), 0.9, 2)
		if i == 1:
			b.add(LP.box(Vector3(1.4, 0.9, 1.1)), LP.xf(Vector3(0.7, 0.85, -0.2)), Color(0.93, 0.87, 0.75))
			b.add(LP.prism(Vector3(1.7, 0.7, 1.3), 0.5), LP.xf(Vector3(0.7, 1.65, -0.2)), Color(0.72, 0.26, 0.28))
		isl.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9)))
		isl.position = d[0]
		isl.scale = Vector3.ONE * float(d[1])
		parent.add_child(isl)
		_islands.append([isl, (d[0] as Vector3).y, float(i) * 1.7])
		i += 1


func _build_clouds(parent: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.93)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 8:
		var b := LP.Builder.new(false)
		for k in 6:
			b.add(LP.sphere(1.0, 8, 4), LP.xf(Vector3(float(k) * 1.1 - 2.8, _rng.randf_range(-0.2, 0.4), _rng.randf_range(-0.5, 0.5)), Vector3.ZERO, Vector3(1.4, 0.8, 1.0)), Color.WHITE)
		var n := Node3D.new()
		n.add_child(LP.mesh_instance(b.build(), mat))
		n.position = Vector3(_rng.randf_range(-60.0, 60.0), _rng.randf_range(15.0, 26.0), _rng.randf_range(-70.0, -48.0))
		n.scale = Vector3.ONE * _rng.randf_range(2.5, 4.5)
		parent.add_child(n)
		_clouds.append(n)


func _build_particles(parent: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 1.3, 0.5)
	p.amount = 36
	p.lifetime = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(6.0, 1.2, 3.0)
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.25
	p.gravity = Vector3(0, 0.04, 0)
	var sph := SphereMesh.new()
	sph.radius = 0.025
	sph.height = 0.05
	sph.radial_segments = 6
	sph.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.95, 0.6)
	sph.material = m
	p.mesh = sph
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 0.95, 0.6, 0.0), Color(1, 0.95, 0.6, 1.0), Color(1, 0.95, 0.6, 1.0), Color(1, 0.95, 0.6, 0.0)])
	p.color_ramp = g
	parent.add_child(p)


func _build_butterflies(parent: Node3D) -> void:
	var cols := [Color(1, 1, 1), Color(1.0, 0.65, 0.85), Color(1.0, 0.9, 0.4), Color(0.7, 0.85, 1.0), Color(1, 1, 1)]
	for i in 5:
		var n := Node3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cols[i]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var wl := Node3D.new()
		var wr := Node3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.12, 0.09)
		qm.orientation = PlaneMesh.FACE_Y
		var ml := LP.mesh_instance(qm, mat, Vector3(-0.06, 0, 0))
		var mr := LP.mesh_instance(qm, mat, Vector3(0.06, 0, 0))
		wl.add_child(ml)
		wr.add_child(mr)
		n.add_child(wl)
		n.add_child(wr)
		parent.add_child(n)
		_butterflies.append({"n": n, "wl": wl, "wr": wr, "a": _rng.randf() * TAU, "sp": _rng.randf_range(0.25, 0.5), "r": _rng.randf_range(1.8, 3.4), "c": Vector3(_rng.randf_range(-2.0, 1.5), _rng.randf_range(1.1, 1.9), _rng.randf_range(0.2, 1.4)), "ph": _rng.randf() * 6.0})


func _fly(bf: Dictionary, delta: float) -> void:
	bf["a"] = float(bf["a"]) + delta * float(bf["sp"])
	var a: float = bf["a"]
	var c: Vector3 = bf["c"]
	var r: float = bf["r"]
	var n: Node3D = bf["n"]
	n.position = c + Vector3(cos(a) * r, sin(a * 1.7 + float(bf["ph"])) * 0.3, sin(a * 0.7) * r * 0.5)
	n.rotation.y = -a + PI * 0.5
	var f := sin(_t * 18.0 + float(bf["ph"])) * 0.9
	var wl: Node3D = bf["wl"]
	var wr: Node3D = bf["wr"]
	wl.rotation.z = f
	wr.rotation.z = -f


func _build_characters(parent: Node3D) -> void:
	_juli = JuliScript.new()
	parent.add_child(_juli)
	_juli.position = Vector3(0, 0.47, -0.05)
	_juli.rotation.y = PI - 0.4
	_juli._body.position.y = -0.52
	_juli._legs[0].rotation.x = 1.7
	_juli._legs[1].rotation.x = 1.6
	_juli._legs[0].rotation.z = -0.06
	_juli._legs[1].rotation.z = 0.06
	_juli._arms[0].rotation = Vector3(1.05, 0.0, 0.2)
	_juli._arms[1].rotation = Vector3(1.2, 0.0, -0.5)
	_candy = CandyScript.new()
	parent.add_child(_candy)
	_candy.position = Vector3(0.62, 0.0, 0.55)
	_candy.rotation.y = PI - 0.55
	_candy.scale = Vector3.ONE * 1.25
	_candy._idle = 10.0
	_candy._sit = 1.0


# ───────────────────────── interfaz ─────────────────────────

func _build_ui() -> void:
	var frame := FrameOverlay.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var logo := Logo.new()
	logo.position = Vector2(34, 14)
	logo.size = Vector2(500, 250)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var col := VBoxContainer.new()
	col.position = Vector2(44, 270)
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var has := SaveSystem.has_save()
	var b_cont := _menu_button("Continuar", "play", _on_continue, true)
	b_cont.disabled = not has
	col.add_child(b_cont)
	col.add_child(_menu_button("Nueva Partida", "star", _on_new, false))
	col.add_child(_menu_button("Mundo 3D", "world", _on_test_3d, false))
	col.add_child(_menu_button("Configuración", "gear", _open_settings, false))
	col.add_child(_menu_button("Créditos", "heart", _open_credits, false))
	col.add_child(_menu_button("Salir", "door", func(): get_tree().quit(), false))
	# sonido
	_sound_btn = Button.new()
	_sound_btn.focus_mode = Control.FOCUS_NONE
	_sound_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_sound_btn.offset_left = -88
	_sound_btn.offset_right = -28
	_sound_btn.offset_top = 56
	_sound_btn.offset_bottom = 116
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.33, 0.5, 0.2) if st != "pressed" else Color(0.25, 0.4, 0.16)
		sb.set_corner_radius_all(30)
		sb.set_border_width_all(3)
		sb.border_color = GOLD
		sb.shadow_color = Color(0, 0, 0, 0.3)
		sb.shadow_size = 5
		sb.anti_aliasing = true
		_sound_btn.add_theme_stylebox_override(st, sb)
	_sound_btn.pressed.connect(_toggle_sound)
	add_child(_sound_btn)
	_sound_icon = MenuIcon.new("speaker")
	_sound_icon.col = CREAM
	_sound_icon.position = Vector2(13, 13)
	_sound_btn.add_child(_sound_icon)
	_sync_sound()
	# versión
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	ver.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ver.offset_left = -160
	ver.offset_right = -28
	ver.offset_top = 16
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.add_theme_font_size_override("font_size", 22)
	ver.add_theme_color_override("font_color", CREAM)
	ver.add_theme_color_override("font_outline_color", PLUM)
	ver.add_theme_constant_override("outline_size", 6)
	add_child(ver)
	# lema
	var tag := Label.new()
	tag.text = "Explora · Construye · Cocina · Descubre"
	tag.position = Vector2(40, 662)
	tag.add_theme_font_size_override("font_size", 26)
	tag.add_theme_color_override("font_color", CREAM)
	tag.add_theme_color_override("font_outline_color", PLUM)
	tag.add_theme_constant_override("outline_size", 8)
	tag.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tag.offset_left = 40
	tag.offset_top = -64
	add_child(tag)
	# bienvenida
	var pill := PanelContainer.new()
	pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pill.offset_left = -360
	pill.offset_right = -28
	pill.offset_top = -82
	pill.offset_bottom = -26
	pill.add_theme_stylebox_override("panel", _box(CREAM, OLIVE, 28, 3, 10))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var star := MenuIcon.new("star")
	star.col = Color(0.92, 0.7, 0.15)
	hb.add_child(star)
	var wl := Label.new()
	wl.text = SaveSystem.summary() if has and SaveSystem.summary() != "" else "Bienvenida, Aventurera"
	wl.add_theme_font_size_override("font_size", 21)
	wl.add_theme_color_override("font_color", INK)
	wl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(wl)
	pill.add_child(hb)
	add_child(pill)


func _box(bg: Color, border: Color, radius: int, bw: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.shadow_color = Color(0.1, 0.2, 0.08, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.anti_aliasing = true
	return sb


func _style_button(b: Button, big: bool, hl: bool) -> void:
	var border := GOLD if hl else OLIVE
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := CREAM
		match st:
			"hover":
				bg = Color(1.0, 0.99, 0.9)
			"pressed":
				bg = Color(0.84, 0.9, 0.7)
			"disabled":
				bg = Color(0.84, 0.86, 0.78, 0.85)
		var sb := _box(bg, border if st != "disabled" else Color(0.6, 0.66, 0.55), 27 if big else 18, 4 if hl else 3, 10)
		if big:
			sb.content_margin_left = 66
		if hl and st != "disabled":
			sb.shadow_color = Color(GOLD, 0.55)
			sb.shadow_size = 14
		if st == "focus":
			sb = StyleBoxFlat.new()
			sb.draw_center = false
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.45))


func _menu_button(text: String, icon: String, cb: Callable, hl: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(350, 54)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 26)
	_style_button(b, true, hl)
	var ic := MenuIcon.new(icon)
	ic.col = INK
	ic.position = Vector2(22, 10)
	b.add_child(ic)
	b.pressed.connect(cb)
	return b


func _dialog_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 56)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	_style_button(b, false, false)
	b.pressed.connect(cb)
	return b


func _toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_sync_sound()


func _sync_sound() -> void:
	if _sound_icon:
		_sound_icon.kind = "muted" if AudioServer.is_bus_mute(0) else "speaker"
		_sound_icon.queue_redraw()


func _open_panel(title: String, fill: Callable) -> void:
	if _panel:
		return
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.1, 0.04, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _box(Color(0.82, 0.9, 0.78), OLIVE, 24, 3, 28))
	center.add_child(pc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	pc.add_child(box)
	var tl := Label.new()
	tl.text = title
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 32)
	tl.add_theme_color_override("font_color", INK)
	box.add_child(tl)
	fill.call(box)


func _close_panel() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null


func _text(box: Control, text: String, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(520, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	box.add_child(l)


func _open_settings() -> void:
	_open_panel("Configuración", func(box: VBoxContainer):
		_text(box, "Volumen", 24)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.01
		sl.value = db_to_linear(AudioServer.get_bus_volume_db(0))
		sl.custom_minimum_size = Vector2(420, 36)
		sl.value_changed.connect(func(v: float):
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))))
		box.add_child(sl)
		var mute := CheckButton.new()
		mute.text = "Silenciar todo"
		mute.focus_mode = Control.FOCUS_NONE
		mute.button_pressed = AudioServer.is_bus_mute(0)
		mute.add_theme_font_size_override("font_size", 22)
		mute.add_theme_color_override("font_color", INK)
		mute.toggled.connect(func(on: bool):
			AudioServer.set_bus_mute(0, on)
			_sync_sound())
		box.add_child(mute)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(_dialog_button("Cerrar", _close_panel))
		box.add_child(row))


func _open_credits() -> void:
	_open_panel("Créditos", func(box: VBoxContainer):
		_text(box, "Entre Páginas\nUna aventura de exploración, construcción y cocina.", 24)
		_text(box, "Protagonistas: Juli y Candy\nHecho con Godot Engine 4", 22)
		_text(box, "Gracias por jugar.", 22)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(_dialog_button("Cerrar", _close_panel))
		box.add_child(row))


# ───────────────────────── acciones ─────────────────────────

func _on_new() -> void:
	if SaveSystem.has_save():
		_open_panel("¿Empezar una aventura nueva?", func(box: VBoxContainer):
			_text(box, "Se borrará tu partida guardada (%s)." % SaveSystem.summary(), 22)
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 20)
			row.add_child(_dialog_button("Cancelar", _close_panel))
			row.add_child(_dialog_button("Sí, empezar", _start_new))
			box.add_child(row))
	else:
		_start_new()


func _start_new() -> void:
	SaveSystem.new_game()
	WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


## Abre el mundo 3D sin tocar la partida guardada.
func _on_test_3d() -> void:
	WorldManager.direct_test = true
	WorldManager.go_to_scene(WorldManager.scene_for("cabana_3d"))


func _on_continue() -> void:
	if SaveSystem.load_game():
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


# ───────────────────────── dibujos 2D ─────────────────────────

class MenuIcon extends Control:
	var kind := "play"
	var col := Color(0.2, 0.27, 0.13)

	func _init(k: String = "play") -> void:
		kind = k
		custom_minimum_size = Vector2(34, 34)
		size = Vector2(34, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var u := 12.0
		match kind:
			"play":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.6, -u), c + Vector2(-u * 0.6, u), c + Vector2(u, 0)]), col)
			"star":
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI * 0.5 + float(i) * PI / 5.0
					var r := u if i % 2 == 0 else u * 0.45
					pts.append(c + Vector2(cos(a), sin(a)) * r)
				draw_colored_polygon(pts, col)
			"world":
				draw_arc(c, u, 0.0, TAU, 28, col, 2.5)
				draw_line(c + Vector2(-u, 0), c + Vector2(u, 0), col, 2.0)
				draw_set_transform(c, 0.0, Vector2(0.45, 1.0))
				draw_arc(Vector2.ZERO, u, 0.0, TAU, 24, col, 2.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"gear":
				draw_arc(c, 7.0, 0.0, TAU, 20, col, 5.0)
				for i in 8:
					var d := Vector2(cos(float(i) * PI / 4.0), sin(float(i) * PI / 4.0))
					draw_line(c + d * 8.5, c + d * 12.5, col, 4.0)
			"heart":
				var hp := PackedVector2Array()
				for i in 32:
					var t := float(i) / 32.0 * TAU
					hp.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * (u / 16.0))
				draw_colored_polygon(hp, col)
			"door":
				draw_rect(Rect2(c + Vector2(-u * 0.9, -u), Vector2(u * 1.1, u * 2.0)), col, false, 2.5)
				draw_line(c + Vector2(-u * 0.2, 0), c + Vector2(u, 0), col, 2.5)
				draw_colored_polygon(PackedVector2Array([c + Vector2(u, 0), c + Vector2(u * 0.55, -u * 0.4), c + Vector2(u * 0.55, u * 0.4)]), col)
			"speaker", "muted":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-u, -u * 0.35), c + Vector2(-u * 0.4, -u * 0.35), c + Vector2(u * 0.2, -u * 0.9), c + Vector2(u * 0.2, u * 0.9), c + Vector2(-u * 0.4, u * 0.35), c + Vector2(-u, u * 0.35)]), col)
				if kind == "speaker":
					draw_arc(c + Vector2(u * 0.2, 0), u * 0.6, -0.8, 0.8, 8, col, 2.5)
					draw_arc(c + Vector2(u * 0.2, 0), u * 1.0, -0.8, 0.8, 10, col, 2.5)
				else:
					draw_line(c + Vector2(u * 0.5, -u * 0.45), c + Vector2(u * 1.1, u * 0.45), col, 3.0)
					draw_line(c + Vector2(u * 0.5, u * 0.45), c + Vector2(u * 1.1, -u * 0.45), col, 3.0)


class Logo extends Control:
	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var plum := Color(0.30, 0.13, 0.33)
		var cream := Color(1.0, 0.97, 0.86)
		var gold := Color(0.98, 0.8, 0.3)
		# resplandor
		for i in 5:
			draw_circle(Vector2(250, 120), 150.0 - float(i) * 24.0, Color(1.0, 0.85, 1.0, 0.05))
		# libro abierto
		var page := Color(1.0, 0.97, 0.85)
		var edge := Color(0.85, 0.75, 0.55)
		draw_colored_polygon(PackedVector2Array([Vector2(40, 216), Vector2(150, 200), Vector2(250, 214), Vector2(250, 242), Vector2(150, 228), Vector2(40, 244)]), page)
		draw_colored_polygon(PackedVector2Array([Vector2(460, 216), Vector2(350, 200), Vector2(250, 214), Vector2(250, 242), Vector2(350, 228), Vector2(460, 244)]), page)
		draw_polyline(PackedVector2Array([Vector2(40, 244), Vector2(150, 228), Vector2(250, 242), Vector2(350, 228), Vector2(460, 244)]), edge, 3.0)
		draw_line(Vector2(250, 214), Vector2(250, 242), edge, 2.0)
		for k in 3:
			draw_line(Vector2(70 + k * 4, 222 + k * 4), Vector2(230, 218 + k * 4), Color(0.8, 0.72, 0.55, 0.6), 1.5)
			draw_line(Vector2(270, 218 + k * 4), Vector2(430 - k * 4, 222 + k * 4), Color(0.8, 0.72, 0.55, 0.6), 1.5)
		# título
		var s1 := "ENTRE"
		var s2 := "PÁGINAS"
		draw_string(f, Vector2(123, 83), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0, 0, 0, 0.35))
		draw_string_outline(f, Vector2(120, 78), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, 14, plum)
		draw_string(f, Vector2(120, 78), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, cream)
		draw_string(f, Vector2(33, 183), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, Color(0, 0, 0, 0.35))
		draw_string_outline(f, Vector2(30, 178), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, 18, plum)
		draw_string_outline(f, Vector2(30, 178), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, 6, gold)
		draw_string(f, Vector2(30, 178), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, cream)
		# destellos
		for sp in [Vector2(470, 70), Vector2(20, 120), Vector2(440, 190)]:
			var sc := 10.0
			draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -sc), sp + Vector2(sc * 0.25, -sc * 0.25), sp + Vector2(sc, 0), sp + Vector2(sc * 0.25, sc * 0.25), sp + Vector2(0, sc), sp + Vector2(-sc * 0.25, sc * 0.25), sp + Vector2(-sc, 0), sp + Vector2(-sc * 0.25, -sc * 0.25)]), Color(1.0, 0.95, 0.7, 0.9))


class FrameOverlay extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _leaves(origin: Vector2, dir: float, n: int, spread: float) -> void:
		for i in n:
			var fi := float(i)
			var p := origin + Vector2(dir * fi * 34.0, 10.0 * sin(fi * 1.9) + fi * 1.5)
			var ang := dir * (0.5 + 0.25 * sin(fi * 1.3)) + sin(t * 0.9 + fi) * 0.07 + spread
			var r := 30.0 + 10.0 * sin(fi * 2.3)
			var g := Color(0.28, 0.56, 0.24).lerp(Color(0.5, 0.78, 0.3), 0.5 + 0.5 * sin(fi * 1.7))
			draw_set_transform(p, ang, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, r, g)
			draw_circle(Vector2(-r * 0.25, -r * 0.2), r * 0.45, g.lightened(0.18))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		_leaves(Vector2(-10, -4), 1.0, 14, 0.2)
		_leaves(Vector2(size.x + 10, -4), -1.0, 14, -0.2)
		_leaves(Vector2(-10, size.y + 6), 1.0, 8, -0.4)
		_leaves(Vector2(size.x + 10, size.y + 6), -1.0, 8, 0.4)
