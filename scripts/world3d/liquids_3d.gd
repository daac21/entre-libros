extends Node3D
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const LP := preload("res://scripts/world3d/lowpoly.gd")
# Lago de agua + foso de lava alrededor de la isla. Todo procedural (shaders), sin texturas.

const LAVA_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 wp;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += vn(p) * a;
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	return s;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = floor(wp.xz * 10.0) / 10.0;
	vec2 dir = normalize(vec2(-p.y, p.x) + vec2(0.0001));
	float t = TIME;
	vec2 q = p * 0.16 - dir * t * 0.22;
	vec2 w = vec2(fbm(q * 2.0 + 3.1 + t * 0.03), fbm(q * 2.0 + 7.7 - t * 0.02));
	float f = fbm(q * 3.0 + w * 1.7 - dir * t * 0.15);
	f += 0.04 * sin(t * 1.6 + p.x * 0.7 + p.y * 0.5);
	f = floor(f * 8.0) / 8.0;
	vec3 yel = vec3(1.0, 0.92, 0.35);
	vec3 org = vec3(1.0, 0.45, 0.06);
	vec3 red = vec3(0.65, 0.10, 0.03);
	vec3 crust = vec3(0.10, 0.035, 0.03);
	vec3 c = mix(yel, org, smoothstep(0.30, 0.42, f));
	c = mix(c, red, smoothstep(0.42, 0.54, f));
	c = mix(c, crust, smoothstep(0.56, 0.66, f));
	ALBEDO = c * 1.25;
}
"""

const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
varying vec3 wp;
varying float edge;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float wh(vec2 p, float t) {
	float h = sin(p.x * 1.3 + t * 1.1) * 0.5 + sin(p.y * 1.7 - t * 0.9 + p.x * 0.4) * 0.5;
	h += vn(p * 1.1 + vec2(t * 0.25, t * 0.12)) * 1.2;
	h += vn(p * 2.3 - vec2(t * 0.18, -t * 0.3)) * 0.6;
	return h * 0.05;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	edge = COLOR.r;
	VERTEX.y += wh(wp.xz, TIME) * 0.8;
}
void fragment() {
	vec2 p = floor(wp.xz * 8.0) / 8.0;
	float t = TIME;
	float e = 0.06;
	float hx = wh(p + vec2(e, 0.0), t) - wh(p - vec2(e, 0.0), t);
	float hz = wh(p + vec2(0.0, e), t) - wh(p - vec2(0.0, e), t);
	vec3 wn = normalize(vec3(-hx * 9.0, 1.0, -hz * 9.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	// lineas de causticas que se mueven
	float c1 = vn(p * 1.6 + vec2(t * 0.20, t * 0.08));
	float c2 = vn(p * 2.1 - vec2(t * 0.12, t * 0.22));
	float ca = 1.0 - smoothstep(0.0, 0.07, abs(c1 - c2));
	float depth = clamp(1.0 - edge, 0.0, 1.0);
	vec3 deep = vec3(0.04, 0.25, 0.42);
	vec3 shallow = vec3(0.18, 0.66, 0.74);
	vec3 col = mix(shallow, deep, smoothstep(0.1, 0.75, depth));
	col += vec3(0.55, 0.85, 0.9) * ca * 0.28;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.62, 0.82, 0.95), fr * 0.55);
	// espuma en la orilla
	float fn = vn(p * 3.0 + vec2(t * 0.5, -t * 0.3));
	float foam = smoothstep(0.80, 0.97, edge + (fn - 0.5) * 0.14);
	foam = floor(foam * 3.0) / 3.0;
	col = mix(col, vec3(0.95, 0.98, 1.0), foam * 0.85);
	ALBEDO = col;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.78, 0.55, depth * 0.0) - (1.0 - smoothstep(0.0, 0.45, depth)) * 0.25 + foam * 0.2, 0.0, 1.0);
}
"""

var player: CharacterBody3D
var survival: Node
var _walk0 := 3.2
var _run0 := 5.8
var _cool := 0.0
var _wade := 0.0


const FALL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float t = TIME;
	float s1 = vn(vec2(UV.x * 10.0, UV.y * 5.0 - t * 3.2));
	float s2 = vn(vec2(UV.x * 21.0 + 3.0, UV.y * 9.0 - t * 4.6));
	float s = s1 * 0.6 + s2 * 0.4;
	vec3 col = mix(vec3(0.42, 0.78, 0.92), vec3(1.0, 1.0, 1.0), smoothstep(0.35, 0.85, s));
	float side = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float foam = smoothstep(0.86, 1.0, UV.y);
	col = mix(col, vec3(1.0), foam * 0.8);
	ALBEDO = col;
	ALPHA = clamp((0.5 + 0.4 * s) * side * smoothstep(0.0, 0.05, UV.y), 0.0, 0.92);
}
"""


func setup(p: CharacterBody3D, surv: Node) -> void:
	player = p
	survival = surv
	_walk0 = p.walk_speed
	_run0 = p.run_speed
	_build_lava()
	_build_water()
	_build_waterfall()


func _build_lava() -> void:
	var sh := Shader.new()
	sh.code = LAVA_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var strips := [
		[Vector3(0, CabinBuilder.LAVA_Y, -35.5), Vector2(84, 13)],
		[Vector3(0, CabinBuilder.LAVA_Y, 35.5), Vector2(84, 13)],
		[Vector3(-35.5, CabinBuilder.LAVA_Y, 0), Vector2(13, 58)],
		[Vector3(35.5, CabinBuilder.LAVA_Y, 0), Vector2(13, 58)],
	]
	for s in strips:
		var pm := PlaneMesh.new()
		pm.size = s[1]
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = mat
		mi.position = s[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		add_child(_embers(s[0], s[1]))


func _embers(pos: Vector3, size: Vector2) -> CPUParticles3D:
	var pt := CPUParticles3D.new()
	pt.position = pos
	pt.amount = 40
	pt.lifetime = 3.5
	pt.preprocess = 3.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pt.emission_box_extents = Vector3(size.x * 0.5, 0.05, size.y * 0.5)
	pt.direction = Vector3(0, 1, 0)
	pt.spread = 25.0
	pt.initial_velocity_min = 0.5
	pt.initial_velocity_max = 1.6
	pt.gravity = Vector3(0, 0.15, 0)
	pt.scale_amount_min = 0.5
	pt.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.3, 1.0))
	g.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	pt.color_ramp = g
	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = m
	pt.mesh = qm
	pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pt


func _build_water() -> void:
	var c := CabinBuilder.LAKE_C
	var half := int(ceil(CabinBuilder.LAKE_R * 1.45))
	var x0 := int(floor(c.x)) - half
	var z0 := int(floor(c.y)) - half
	var n := half * 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			var xs := [float(x0 + i), float(x0 + i + 1)]
			var zs := [float(z0 + j), float(z0 + j + 1)]
			var l00 := CabinBuilder.lake_dist(xs[0], zs[0])
			var l10 := CabinBuilder.lake_dist(xs[1], zs[0])
			var l01 := CabinBuilder.lake_dist(xs[0], zs[1])
			var l11 := CabinBuilder.lake_dist(xs[1], zs[1])
			if minf(minf(l00, l10), minf(l01, l11)) > 1.3:
				continue
			var y := CabinBuilder.WATER_Y
			var a := Vector3(xs[0], y, zs[0])
			var b := Vector3(xs[1], y, zs[0])
			var d := Vector3(xs[0], y, zs[1])
			var e := Vector3(xs[1], y, zs[1])
			_v(st, a, l00)
			_v(st, d, l01)
			_v(st, b, l10)
			_v(st, b, l10)
			_v(st, d, l01)
			_v(st, e, l11)
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Lago"
	add_child(mi)


func _v(st: SurfaceTool, p: Vector3, l: float) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(Color(clampf(l, 0.0, 1.5), 0, 0, 1))
	st.add_vertex(p)


var _uw: ColorRect


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_cool = maxf(0.0, _cool - delta)
	var pos := player.global_position
	var m := maxf(absf(pos.x), absf(pos.z))
	# lava: te devuelve a la cabaña
	if m > 28.0 and m < 43.0 and pos.y < CabinBuilder.LAVA_Y + 0.15 and _cool <= 0.0:
		_cool = 2.0
		player.global_position = Vector3(0, 0.4, 6.5)
		player.velocity = Vector3.ZERO
		if survival and survival.has_method("_toast"):
			survival._toast("¡La lava te devolvió a la cabaña!")
	# agua: vadear (mas lento)
	var wading := pos.y < CabinBuilder.WATER_Y - 0.1 and (CabinBuilder.lake_dist(pos.x, pos.z) < 1.4 or m >= 44.0)
	_wade = move_toward(_wade, 1.0 if wading else 0.0, delta * 4.0)
	var f := lerpf(1.0, 0.55, _wade)
	player.speed_mods["agua"] = f
	# natación: en agua profunda Juli flota; SALTAR sube, BAJAR (o C) baja
	var in_zone := CabinBuilder.lake_dist(pos.x, pos.z) < 1.4 or m >= 44.0
	var wy := CabinBuilder.WATER_Y
	player.water_y = wy
	var was: bool = player.swim
	if in_zone and not player.flying:
		if not was and pos.y < wy - 0.95:
			player.swim = true
		elif was and pos.y >= wy - 0.6:
			player.swim = false
	else:
		player.swim = false
	if player.swim != was and player.touch != null:
		player.touch.fly_buttons = player.swim or (survival != null and bool(survival.get("creative_on")))
	if player.swim:
		player.speed_mods["agua"] = 0.7
	_underwater(in_zone and _cam_y() < wy)


func _cam_y() -> float:
	var cam := get_viewport().get_camera_3d()
	return cam.global_position.y if cam != null else 99.0


func _underwater(on: bool) -> void:
	if _uw == null:
		var cl := CanvasLayer.new()
		cl.layer = 2
		add_child(cl)
		_uw = ColorRect.new()
		_uw.color = Color(0.12, 0.42, 0.68, 0.38)
		_uw.set_anchors_preset(Control.PRESET_FULL_RECT)
		_uw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_uw.visible = false
		cl.add_child(_uw)
	_uw.visible = on


## Cascada: acantilado de roca al oeste del lago + lámina de agua animada + bruma (sin partículas).
func _build_waterfall() -> void:
	var c := CabinBuilder.LAKE_C
	var ex := c.x
	while CabinBuilder.lake_dist(ex, c.y) < 1.0 and ex > c.x - 20.0:
		ex -= 0.1
	var face := ex + 0.2
	var wy := CabinBuilder.WATER_Y
	var top := 5.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var b := LP.Builder.new(true)
	var stone := Color(0.56, 0.56, 0.62)
	for k in 5:
		var zc := c.y - 4.0 + float(k) * 2.0
		var hh := top + rng.randf_range(-0.6, 1.2) if absf(zc - c.y) > 1.5 else top - 0.4
		var wdt := 3.6 + rng.randf() * 1.2
		b.add(LP.box(Vector3(wdt, hh - wy + 1.0, 2.1)), LP.xf(Vector3(face - wdt * 0.5 + 0.0, wy - 1.0 + (hh - wy + 1.0) * 0.5, zc)), stone.lerp(stone.darkened(0.3), rng.randf()))
		b.add(LP.box(Vector3(wdt * 1.04, 0.24, 2.15)), LP.xf(Vector3(face - wdt * 0.5, hh + 0.02, zc)), Color(0.34, 0.62, 0.26))
		if absf(zc - c.y) > 1.5:
			for qi in 3:
				var vl := 0.8 + rng.randf() * 1.6
				b.add(LP.box(Vector3(0.05, vl, 0.06)), LP.xf(Vector3(face + 0.03, hh - vl * 0.5, zc - 0.8 + float(qi) * 0.8), Vector3.ZERO), Color(0.3, 0.64, 0.28))
	var cliff := LP.mesh_instance(b.build(), LP.vmat(0.95))
	cliff.name = "Acantilado"
	add_child(cliff)
	LP.box_collider(self, Vector3(face - 2.1, (top + wy) * 0.5, c.y), Vector3(4.2, top - wy + 1.0, 10.0))
	# lámina de agua que cae
	var q := QuadMesh.new()
	q.size = Vector2(1.9, top - 0.4 - wy)
	var sh := Shader.new()
	sh.code = FALL_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var fall := MeshInstance3D.new()
	fall.mesh = q
	fall.material_override = sm
	fall.position = Vector3(face + 0.06, wy + (top - 0.4 - wy) * 0.5, c.y)
	fall.rotation_degrees = Vector3(0, 90, 0)
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.name = "Cascada"
	add_child(fall)
	# bruma al pie
	for k in 3:
		var mist := CabinBuilder.add_halo(self, Vector3(face + 0.5 + float(k) * 0.5, wy + 0.5 + float(k) * 0.25, c.y + (float(k) - 1.0) * 0.5), 2.6, Color(0.8, 0.95, 1.0), false)
		mist.set_meta("mist", true)
