extends Control
## Introducción dedicada a Juli: biblioteca mágica en 3D, 6 páginas de dedicatoria, pantalla final y
## transición al juego 2D. Todo se genera por código (sin imágenes ni sonidos externos).

const LP := preload("res://scripts/world3d/lowpoly.gd")
const MAIN_MENU := "res://scenes/menus/main_menu.tscn"

const CREAM := Color(0.97, 0.95, 0.82)
const OLIVE := Color(0.38, 0.54, 0.25)
const INK := Color(0.27, 0.18, 0.12)
const GOLD := Color(0.98, 0.82, 0.35)
const PLUM := Color(0.30, 0.13, 0.33)

const PAGES := [
	["Hay personas que parecen tener un mundo entero dentro de ellas.",
	"Personas que nunca dejan de aprender, que trabajan por sus sueños, que se esfuerzan incluso cuando el camino no es sencillo y que, poco a poco, van convirtiendo sus metas en realidad."],
	["Juli es una de esas personas.",
	"Entre libros, estudios, días largos y muchos sueños, ha construido una historia llena de esfuerzo.",
	"Hoy, después de tanto trabajo, puede mirar atrás y sentirse orgullosa de todo lo que ha conseguido."],
	["Se ha convertido en doctora, ha cumplido una meta que alguna vez parecía lejana y todavía conserva esa curiosidad por descubrir cosas nuevas.",
	"Le gustan los libros porque cada uno es una puerta a otro mundo.",
	"Los animales porque cada uno tiene algo especial.",
	"Y los juegos porque siempre hay una nueva aventura por descubrir."],
	["Pero hay historias que no se encuentran en las bibliotecas, ni aventuras que vienen escritas en los tableros.",
	"Algunas se construyen viviendo.",
	"Y esta historia está hecha para ella."],
	["Porque hay alguien que la admira profundamente, que está muy orgulloso de cada uno de sus logros, de todo lo que ha conseguido y de la persona maravillosa en la que se ha convertido.",
	"Alguien que la ama muchísimo y que quiere recordarle lo especial que es."],
	["Esta vez, Juli no tendrá que leer una aventura.",
	"Esta vez, será la protagonista.",
	"Y este pequeño universo es una forma de decirle cuánto la amo y lo orgulloso que estoy de ella."],
]

enum Ph { TITLE, PAGES, FINAL, LEAVING }

var phase := Ph.TITLE
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _w: Node3D
var _cam: Camera3D
var _cam_target := Vector3.ZERO
var _sway := 1.0
var _floaters: Array = []
var _butterflies: Array = []
var _book_light: OmniLight3D
var _page_mat: StandardMaterial3D
var _lpage: Node3D
var _rpage: Node3D
var _page_idx := 0
var _busy := false
var _mobile := false
var _mbuf := PackedFloat32Array()
var _mjobs: Array = []
var _mjob_i := 0
var _mrate := 8000
var _music: AudioStreamPlayer
var _music_ready := false
var _music_building := false

var _bar_top: ColorRect
var _bar_bot: ColorRect
var _title_box: VBoxContainer
var _book: Control
var _illus: Control
var _text_box: VBoxContainer
var _next_btn: Button
var _skip_btn: Button
var _final_box: Control
var _cont_btn: Button
var _fade: ColorRect
var _sec_box: HBoxContainer


func _ready() -> void:
	_mobile = OS.has_feature("mobile")
	_rng.seed = 2024
	_build_world()
	_build_ui()
	_start_music()
	_run_title()


func _process(delta: float) -> void:
	_t += delta
	for f in _floaters:
		var n: Node3D = f["n"]
		var ph: float = f["ph"]
		n.position = Vector3(f["x"], float(f["y"]) + sin(_t * 0.9 + ph) * 0.35, f["z"])
		n.rotation.y = _t * 0.35 + ph
		n.rotation.z = sin(_t * 0.7 + ph) * 0.18
		var fl: Node3D = f["flap"]
		fl.rotation.z = -0.15 - (sin(_t * 3.0 + ph) * 0.5 + 0.5) * 0.9
	for bf in _butterflies:
		_fly(bf, delta)
	if _book_light != null and phase != Ph.LEAVING:
		_book_light.light_energy = 2.6 + sin(_t * 2.0) * 0.5
	if _cam != null:
		var sw := Vector3(sin(_t * 0.5) * 0.05, cos(_t * 0.7) * 0.03, 0.0) * _sway
		_cam.look_at(_cam_target + sw * 4.0, Vector3.UP)
	if _music_building:
		_music_step()


# ───────────────────────── mundo 3D ─────────────────────────

func _col_pastel(i: int) -> Color:
	var cs := [Color(0.98, 0.72, 0.80), Color(0.72, 0.86, 0.98), Color(0.80, 0.95, 0.78), Color(0.99, 0.90, 0.62), Color(0.84, 0.76, 0.98),
		Color(0.95, 0.35, 0.40), Color(0.25, 0.55, 0.85), Color(0.30, 0.72, 0.45), Color(0.95, 0.65, 0.20), Color(0.55, 0.35, 0.75),
		Color(0.98, 0.80, 0.70), Color(0.45, 0.80, 0.80)]
	return cs[i % cs.size()]


func _build_world() -> void:
	_w = Node3D.new()
	add_child(_w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.99, 0.86, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.92, 0.9)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = not _mobile
	env.glow_bloom = 0.1
	env.fog_enabled = true
	env.fog_light_color = Color(1.0, 0.9, 0.8)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	_w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 20.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 0.8
	_w.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 120.0
	_w.add_child(_cam)
	_cam.current = true
	_cam.position = Vector3(-9, 2.6, 15)
	_cam_target = Vector3(-6, 6, 0)
	_build_room()
	_build_shelves()
	_build_furniture()
	_build_hero_book()
	_build_flowers()
	_build_floating_books()
	_build_animals()
	_build_butterflies()
	_build_particles()


func _slab(b, pos: Vector3, size: Vector3, col: Color) -> void:
	b.add(LP.box(size), LP.xf(pos), col)


func _build_room() -> void:
	var b := LP.Builder.new(true)
	_slab(b, Vector3(0, -0.15, 0), Vector3(26, 0.3, 40), Color(0.78, 0.58, 0.38))
	for i in range(13):
		_slab(b, Vector3(-12 + float(i) * 2.0, -0.01, 0), Vector3(0.04, 0.04, 40), Color(0.62, 0.44, 0.28))
	_slab(b, Vector3(0, 6.5, -14.2), Vector3(26, 14, 0.4), Color(0.96, 0.86, 0.84))
	_slab(b, Vector3(0, 13.3, 0), Vector3(26, 0.4, 40), Color(0.78, 0.72, 0.9))
	_slab(b, Vector3(-12.2, 6.5, 0), Vector3(0.4, 14, 40), Color(0.90, 0.82, 0.92))
	_slab(b, Vector3(12.2, 6.5, 0), Vector3(0.4, 14, 40), Color(0.90, 0.82, 0.92))
	_slab(b, Vector3(0, 6.5, 17), Vector3(26, 14, 0.4), Color(0.96, 0.86, 0.84))
	# vigas del techo
	for i in range(7):
		_slab(b, Vector3(0, 12.9, -12 + float(i) * 4.0), Vector3(26, 0.5, 0.6), Color(0.55, 0.38, 0.28))
	_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.9)))
	# ventanales cálidos al fondo
	var wb := LP.Builder.new(true)
	for wx in [-7.0, 0.0, 7.0]:
		_slab(wb, Vector3(wx, 6.2, -13.95), Vector3(3.6, 8.0, 0.1), Color(1.0, 0.93, 0.7))
		wb.add(LP.cyl(1.8, 1.8, 0.1, 14), LP.xf(Vector3(wx, 10.2, -13.95), Vector3(90, 0, 0)), Color(1.0, 0.93, 0.7))
	var wm := LP.emissive(Color(1.0, 0.92, 0.68), 1.6, true)
	wm.vertex_color_use_as_albedo = true
	_w.add_child(LP.mesh_instance(wb.build(), wm))
	var fb := LP.Builder.new(true)
	for wx2 in [-7.0, 0.0, 7.0]:
		_slab(fb, Vector3(wx2 - 1.85, 6.5, -13.85), Vector3(0.2, 9.0, 0.3), Color(0.5, 0.33, 0.22))
		_slab(fb, Vector3(wx2 + 1.85, 6.5, -13.85), Vector3(0.2, 9.0, 0.3), Color(0.5, 0.33, 0.22))
		_slab(fb, Vector3(wx2, 2.2, -13.85), Vector3(3.9, 0.25, 0.4), Color(0.5, 0.33, 0.22))
		_slab(fb, Vector3(wx2, 6.2, -13.85), Vector3(0.14, 8.0, 0.2), Color(0.5, 0.33, 0.22))
		_slab(fb, Vector3(wx2, 7.0, -13.85), Vector3(3.6, 0.14, 0.2), Color(0.5, 0.33, 0.22))
	_w.add_child(LP.mesh_instance(fb.build(), LP.vmat(0.8)))
	var wl_list: Array = [0.0] if _mobile else [-7.0, 0.0, 7.0]
	for wx3 in wl_list:
		var l := OmniLight3D.new()
		l.position = Vector3(wx3, 6.0, -11.5)
		l.light_color = Color(1.0, 0.88, 0.62)
		l.light_energy = 1.4
		l.omni_range = 16.0
		_w.add_child(l)
	# rayos de luz (cajas translúcidas)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(1.0, 0.92, 0.65, 0.09)
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for wx4 in ([] if _mobile else [-7.0, 0.0, 7.0]):
		var rb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.05, 15.0)
		rb.mesh = bm
		rb.material_override = rm
		rb.position = Vector3(wx4 * 0.8, 5.0, -6.5)
		rb.rotation_degrees = Vector3(-34, 0, 0)
		rb.scale = Vector3(1, 12, 1)
		_w.add_child(rb)


func _build_shelves() -> void:
	var idx := 0
	for side in [-1.0, 1.0]:
		for zi in range(5 if _mobile else 6):
			var z := 11.0 - float(zi) * 4.0
			var b := LP.Builder.new(true)
			var x0: float = side * 11.2
			var wood := Color(0.52, 0.34, 0.22)
			_slab(b, Vector3(x0 + side * 0.45, 5.6, z), Vector3(0.15, 11.2, 3.9), wood.darkened(0.1))
			for u in range(2):
				_slab(b, Vector3(x0, 5.6, z - 1.9 + float(u) * 3.8), Vector3(1.2, 11.2, 0.12), wood)
			_slab(b, Vector3(x0, 11.2, z), Vector3(1.3, 0.14, 3.9), wood)
			var rows := 7 if _mobile else 9
			var rstep := 11.0 / float(rows)
			for r in range(rows):
				var y := 0.2 + float(r) * rstep
				_slab(b, Vector3(x0, y, z), Vector3(1.2, 0.1, 3.8), wood)
				var zz := z - 1.8
				while zz < z + 1.8:
					var bw := _rng.randf_range(0.12, 0.3)
					var bh := _rng.randf_range(0.65, 1.0)
					var lean := _rng.randf_range(-0.04, 0.04)
					b.add(LP.box(Vector3(0.8, bh, bw)), LP.xf(Vector3(x0 - side * 0.05, y + 0.05 + bh * 0.5, zz + bw * 0.5), Vector3(lean * 57.0, 0, 0)), _col_pastel(idx))
					idx += 1 + _rng.randi() % 3
					zz += bw + 0.015
			_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.85)))


func _build_furniture() -> void:
	var b := LP.Builder.new(true)
	var wood := Color(0.62, 0.42, 0.26)
	# alfombra
	b.add(LP.cyl(5.0, 5.0, 0.04, 28), LP.xf(Vector3(0, 0.02, 3.0)), Color(0.95, 0.72, 0.78))
	b.add(LP.cyl(3.6, 3.6, 0.05, 28), LP.xf(Vector3(0, 0.03, 3.0)), Color(0.99, 0.88, 0.7))
	b.add(LP.cyl(2.2, 2.2, 0.06, 28), LP.xf(Vector3(0, 0.04, 3.0)), Color(0.78, 0.86, 0.98))
	# mesas de lectura con libros y lámparas
	for tx in [-6.5, 6.5]:
		_slab(b, Vector3(tx, 0.85, 5.0), Vector3(2.6, 0.12, 1.5), wood)
		for lx in [-1.1, 1.1]:
			for lz in [-0.6, 0.6]:
				_slab(b, Vector3(tx + lx, 0.4, 5.0 + lz), Vector3(0.12, 0.8, 0.12), wood.darkened(0.2))
		b.add(LP.box(Vector3(0.7, 0.06, 0.5)), LP.xf(Vector3(tx - 0.4, 0.94, 5.0), Vector3(0, 12, 0)), Color(0.98, 0.95, 0.85))
		b.add(LP.box(Vector3(0.5, 0.18, 0.4)), LP.xf(Vector3(tx + 0.5, 1.0, 5.2), Vector3(0, -20, 0)), Color(0.4, 0.6, 0.85))
		b.add(LP.cyl(0.04, 0.04, 0.5, 6), LP.xf(Vector3(tx + 0.9, 1.2, 4.6)), Color(0.7, 0.55, 0.2))
		b.add(LP.cone(0.28, 0.3, 8), LP.xf(Vector3(tx + 0.9, 1.55, 4.6)), Color(1.0, 0.85, 0.5))
		# sillas
		for cz in [3.8, 6.2]:
			_slab(b, Vector3(tx, 0.5, cz), Vector3(0.8, 0.12, 0.8), Color(0.9, 0.55, 0.62))
			_slab(b, Vector3(tx, 0.95, cz + (0.35 if cz > 5.0 else -0.35)), Vector3(0.8, 0.9, 0.1), Color(0.9, 0.55, 0.62))
	# rincón acogedor: sillón + manta + lámpara
	_slab(b, Vector3(-8.0, 0.45, -3.5), Vector3(1.8, 0.5, 1.6), Color(0.72, 0.62, 0.92))
	_slab(b, Vector3(-8.0, 1.0, -4.15), Vector3(1.8, 1.0, 0.35), Color(0.65, 0.55, 0.88))
	_slab(b, Vector3(-8.85, 0.85, -3.5), Vector3(0.3, 0.6, 1.6), Color(0.65, 0.55, 0.88))
	_slab(b, Vector3(-7.15, 0.85, -3.5), Vector3(0.3, 0.6, 1.6), Color(0.65, 0.55, 0.88))
	_slab(b, Vector3(-8.0, 0.75, -3.3), Vector3(1.3, 0.1, 0.8), Color(0.98, 0.78, 0.5))
	b.add(LP.cyl(0.05, 0.05, 2.0, 6), LP.xf(Vector3(-6.6, 1.0, -4.0)), Color(0.55, 0.4, 0.25))
	b.add(LP.cone(0.45, 0.45, 8), LP.xf(Vector3(-6.6, 2.15, -4.0)), Color(1.0, 0.88, 0.6))
	# escalera de biblioteca apoyada en la estantería
	for rz in [-0.35, 0.35]:
		b.add(LP.box(Vector3(0.1, 7.0, 0.1)), LP.xf(Vector3(10.0, 3.4, 2.0 + rz), Vector3(0, 0, -6)), wood.lightened(0.1))
	for i in range(10):
		var ry := 0.5 + float(i) * 0.65
		b.add(LP.box(Vector3(0.08, 0.08, 0.8)), LP.xf(Vector3(10.65 - ry * 0.105, ry, 2.0)), wood.lightened(0.1))
	_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.85)))
	var lamps: Array = [Vector3(-6.6, 1.9, -4.0)] if _mobile else [Vector3(-6.6, 1.9, -4.0), Vector3(-5.6, 1.7, 4.6), Vector3(7.4, 1.7, 4.6)]
	for lp in lamps:
		var l := OmniLight3D.new()
		l.position = lp
		l.light_color = Color(1.0, 0.82, 0.5)
		l.light_energy = 0.9
		l.omni_range = 6.0
		_w.add_child(l)
	# plantas en maceta
	var pb := LP.Builder.new(true)
	for pp in [Vector3(-10.4, 0, 14.0), Vector3(10.4, 0, 14.0), Vector3(-5, 0, -11.5), Vector3(5, 0, -11.5), Vector3(-10.4, 0, -11.5), Vector3(10.4, 0, -11.5)]:
		pb.add(LP.cyl(0.45, 0.35, 0.7, 8), LP.xf(pp + Vector3(0, 0.35, 0)), Color(0.85, 0.5, 0.4))
		for k in range(5):
			var a := float(k) * 1.26
			pb.add(LP.sphere(0.5, 7, 4), LP.xf(pp + Vector3(cos(a) * 0.35, 1.0 + float(k % 2) * 0.35, sin(a) * 0.35)), Color(0.35, 0.72, 0.4).lightened(float(k) * 0.04))
	_w.add_child(LP.mesh_instance(pb.build(), LP.vmat(0.8)))


func _build_hero_book() -> void:
	var b := LP.Builder.new(true)
	b.add(LP.cyl(0.55, 0.75, 1.0, 10), LP.xf(Vector3(0, 0.5, -6.0)), Color(0.70, 0.60, 0.88))
	b.add(LP.cyl(0.9, 0.9, 0.12, 12), LP.xf(Vector3(0, 1.06, -6.0)), Color(0.85, 0.75, 0.98))
	_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.7)))
	var book := Node3D.new()
	book.position = Vector3(0, 1.22, -6.0)
	book.rotation_degrees = Vector3(-18, 0, 0)
	_w.add_child(book)
	var cb := LP.Builder.new(true)
	cb.add(LP.box(Vector3(2.5, 0.08, 1.5)), LP.xf(Vector3(0, -0.06, 0)), Color(0.55, 0.28, 0.45))
	cb.add(LP.box(Vector3(0.12, 0.14, 1.5)), LP.xf(Vector3(0, -0.04, 0)), Color(0.42, 0.2, 0.34))
	book.add_child(LP.mesh_instance(cb.build(), LP.vmat(0.7)))
	_page_mat = LP.emissive(Color(1.0, 0.97, 0.88), 0.55, false)
	_lpage = Node3D.new()
	_rpage = Node3D.new()
	book.add_child(_lpage)
	book.add_child(_rpage)
	for pi in range(2):
		var pn: Node3D = _lpage if pi == 0 else _rpage
		var sgn := -1.0 if pi == 0 else 1.0
		var pm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 0.05, 1.4)
		pm.mesh = bm
		pm.material_override = _page_mat
		pm.position = Vector3(sgn * 0.6, 0.0, 0.0)
		pn.add_child(pm)
		for k in range(6):
			var ln := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.8, 0.012, 0.03)
			ln.mesh = lm
			ln.material_override = LP.vmat(0.9)
			ln.position = Vector3(sgn * 0.6, 0.03, -0.45 + float(k) * 0.17)
			pn.add_child(ln)
		pn.rotation.z = sgn * -0.2 * -1.0
	_lpage.rotation.z = -0.2
	_rpage.rotation.z = 0.2
	# letras mágicas que suben
	_book_light = OmniLight3D.new()
	_book_light.position = Vector3(0, 2.2, -5.7)
	_book_light.light_color = Color(1.0, 0.92, 0.75)
	_book_light.light_energy = 2.6
	_book_light.omni_range = 9.0
	_w.add_child(_book_light)
	var sp := CPUParticles3D.new()
	sp.position = Vector3(0, 1.45, -6.0)
	sp.amount = 30 if _mobile else 60
	sp.lifetime = 3.5
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(1.0, 0.05, 0.5)
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 25.0
	sp.initial_velocity_min = 0.5
	sp.initial_velocity_max = 1.3
	sp.gravity = Vector3(0, 0.05, 0)
	var m := LP.box(Vector3(0.06, 0.06, 0.06))
	m.material = LP.emissive(Color(1.0, 0.9, 0.5), 2.4, true)
	sp.mesh = m
	_w.add_child(sp)


func _build_flowers() -> void:
	var b := LP.Builder.new(true)
	var heads := [Color(1.0, 0.55, 0.75), Color(1.0, 0.88, 0.3), Color(0.55, 0.7, 1.0), Color(0.95, 0.3, 0.35), Color(0.85, 0.6, 1.0), Color(1.0, 1.0, 1.0)]
	for i in range(70):
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.5, 4.2)
		var p := Vector3(cos(a) * r, 0, -6.0 + sin(a) * r * 0.8)
		var h := _rng.randf_range(0.25, 0.6)
		b.add(LP.cyl(0.015, 0.015, h, 4), LP.xf(p + Vector3(0, h * 0.5, 0)), Color(0.3, 0.65, 0.3))
		b.add(LP.sphere(0.09, 6, 3), LP.xf(p + Vector3(0, h, 0)), heads[i % heads.size()])
		if i % 3 == 0:
			b.add(LP.sphere(0.12, 6, 3), LP.xf(p + Vector3(0.05, 0.08, 0.04)), Color(0.35, 0.72, 0.4))
	for i in range(40):
		var a2 := _rng.randf() * TAU
		var r2 := _rng.randf_range(0.0, 11.0)
		var p2 := Vector3(cos(a2) * r2, 0.0, 6.0 + sin(a2) * r2 * 0.9)
		b.add(LP.cone(0.12, 0.35, 5), LP.xf(p2 + Vector3(0, 0.17, 0)), Color(0.4, 0.75, 0.4))
	_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.8)))
	# enredaderas con flores en las estanterías
	var vb := LP.Builder.new(true)
	for side in [-1.0, 1.0]:
		for k in range(14):
			var y := 11.0 - float(k) * 0.55
			var z: float = -9.5 + float(k % 5) * 0.8
			vb.add(LP.sphere(0.28, 6, 3), LP.xf(Vector3(side * 10.45, y, z)), Color(0.32, 0.68, 0.38))
			if k % 3 == 0:
				vb.add(LP.sphere(0.1, 5, 3), LP.xf(Vector3(side * 10.2, y, z + 0.2)), heads[k % heads.size()])
	_w.add_child(LP.mesh_instance(vb.build(), LP.vmat(0.8)))


func _build_floating_books() -> void:
	var nfb := 8 if _mobile else 14
	for i in range(nfb):
		var n := Node3D.new()
		var b := LP.Builder.new(true)
		var col := _col_pastel(i * 3 + 1)
		b.add(LP.box(Vector3(0.7, 0.1, 0.95)), LP.xf(Vector3(-0.38, 0, 0)), col)
		_w.add_child(n)
		n.add_child(LP.mesh_instance(b.build(), LP.vmat(0.7)))
		var flap := Node3D.new()
		flap.position = Vector3(0.0, 0.0, 0.0)
		n.add_child(flap)
		var b2 := LP.Builder.new(true)
		b2.add(LP.box(Vector3(0.7, 0.08, 0.95)), LP.xf(Vector3(0.38, 0.0, 0)), col.lightened(0.15))
		b2.add(LP.box(Vector3(0.6, 0.05, 0.85)), LP.xf(Vector3(0.38, 0.06, 0)), Color(0.99, 0.96, 0.88))
		flap.add_child(LP.mesh_instance(b2.build(), LP.vmat(0.7)))
		var a := float(i) / float(nfb) * TAU
		var rr := 3.0 + float(i % 4) * 1.6
		_floaters.append({"n": n, "flap": flap, "x": cos(a) * rr, "y": 3.0 + float(i % 5) * 1.3, "z": -3.0 + sin(a) * rr * 0.8, "ph": float(i) * 0.9})


func _build_animals() -> void:
	var b := LP.Builder.new(true)
	# gato sobre la mesa
	var cp := Vector3(6.0, 0.9, 5.0)
	var cc := Color(0.55, 0.55, 0.62)
	b.add(LP.box(Vector3(0.55, 0.35, 0.3)), LP.xf(cp + Vector3(0, 0.25, 0)), cc)
	b.add(LP.sphere(0.2, 8, 4), LP.xf(cp + Vector3(0.32, 0.5, 0)), cc)
	b.add(LP.cone(0.07, 0.14, 4), LP.xf(cp + Vector3(0.3, 0.72, 0.1)), cc.darkened(0.2))
	b.add(LP.cone(0.07, 0.14, 4), LP.xf(cp + Vector3(0.3, 0.72, -0.1)), cc.darkened(0.2))
	b.add(LP.box(Vector3(0.4, 0.07, 0.07)), LP.xf(cp + Vector3(-0.45, 0.35, 0), Vector3(0, 0, 25)), cc.darkened(0.1))
	# conejo entre las flores
	var rp := Vector3(2.2, 0, -4.6)
	var rc := Color(0.98, 0.96, 0.94)
	b.add(LP.sphere(0.28, 8, 4), LP.xf(rp + Vector3(0, 0.28, 0)), rc)
	b.add(LP.sphere(0.18, 8, 4), LP.xf(rp + Vector3(0.25, 0.5, 0)), rc)
	b.add(LP.box(Vector3(0.06, 0.32, 0.08)), LP.xf(rp + Vector3(0.25, 0.8, 0.07)), rc)
	b.add(LP.box(Vector3(0.06, 0.32, 0.08)), LP.xf(rp + Vector3(0.25, 0.8, -0.07)), rc)
	b.add(LP.sphere(0.07, 5, 3), LP.xf(rp + Vector3(-0.25, 0.28, 0)), Color(1, 1, 1))
	# búho en la escalera
	var op := Vector3(10.0, 6.6, 2.0)
	var oc := Color(0.62, 0.48, 0.34)
	b.add(LP.sphere(0.4, 8, 4), LP.xf(op), oc)
	b.add(LP.sphere(0.12, 6, 3), LP.xf(op + Vector3(-0.28, 0.12, 0.14)), Color(1.0, 0.95, 0.6))
	b.add(LP.sphere(0.12, 6, 3), LP.xf(op + Vector3(-0.28, 0.12, -0.14)), Color(1.0, 0.95, 0.6))
	b.add(LP.cone(0.06, 0.12, 4), LP.xf(op + Vector3(-0.3, 0.0, 0.0), Vector3(0, 0, 90)), Color(0.95, 0.65, 0.2))
	# pajarito en una ventana
	b.add(LP.sphere(0.16, 6, 3), LP.xf(Vector3(-7.0, 2.5, -13.5)), Color(0.4, 0.65, 0.95))
	b.add(LP.sphere(0.1, 6, 3), LP.xf(Vector3(-6.85, 2.65, -13.5)), Color(0.4, 0.65, 0.95))
	_w.add_child(LP.mesh_instance(b.build(), LP.vmat(0.85)))


func _build_butterflies() -> void:
	var cols := [Color(1, 1, 1), Color(1.0, 0.65, 0.85), Color(1.0, 0.9, 0.4), Color(0.7, 0.85, 1.0)]
	for i in range(4 if _mobile else 8):
		var n := Node3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cols[i % cols.size()]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var wl := Node3D.new()
		var wr := Node3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.2, 0.15)
		qm.orientation = PlaneMesh.FACE_Y
		wl.add_child(LP.mesh_instance(qm, mat, Vector3(-0.1, 0, 0)))
		wr.add_child(LP.mesh_instance(qm, mat, Vector3(0.1, 0, 0)))
		n.add_child(wl)
		n.add_child(wr)
		_w.add_child(n)
		_butterflies.append({"n": n, "wl": wl, "wr": wr, "a": _rng.randf() * TAU, "sp": _rng.randf_range(0.3, 0.6), "r": _rng.randf_range(2.0, 4.5), "c": Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(1.0, 2.2), -5.0 + _rng.randf_range(-1.0, 3.0)), "ph": _rng.randf() * 6.0})


func _fly(bf: Dictionary, delta: float) -> void:
	bf["a"] = float(bf["a"]) + delta * float(bf["sp"])
	var a: float = bf["a"]
	var c: Vector3 = bf["c"]
	var r: float = bf["r"]
	var n: Node3D = bf["n"]
	n.position = c + Vector3(cos(a) * r, sin(a * 1.7 + float(bf["ph"])) * 0.4, sin(a * 0.7) * r * 0.5)
	n.rotation.y = -a + PI * 0.5
	var f := sin(_t * 16.0 + float(bf["ph"])) * 0.9
	var wl: Node3D = bf["wl"]
	var wr: Node3D = bf["wr"]
	wl.rotation.z = f
	wr.rotation.z = -f


func _build_particles() -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 5.0, 0)
	p.amount = 40 if _mobile else 90
	p.lifetime = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(10.0, 5.0, 12.0)
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.2
	p.gravity = Vector3(0, 0.02, 0)
	var m := LP.box(Vector3(0.05, 0.05, 0.05))
	m.material = LP.emissive(Color(1.0, 0.95, 0.7), 2.0, true)
	p.mesh = m
	_w.add_child(p)
	var p2 := CPUParticles3D.new()
	p2.position = Vector3(0, 0.5, -6.0)
	p2.amount = 20 if _mobile else 40
	p2.lifetime = 4.0
	p2.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p2.emission_sphere_radius = 3.0
	p2.direction = Vector3(0, 1, 0)
	p2.spread = 60.0
	p2.initial_velocity_min = 0.3
	p2.initial_velocity_max = 0.8
	p2.gravity = Vector3.ZERO
	var m2 := LP.box(Vector3(0.07, 0.07, 0.07))
	m2.material = LP.emissive(Color(1.0, 0.6, 0.85), 2.2, true)
	p2.mesh = m2
	_w.add_child(p2)


# ───────────────────────── interfaz ─────────────────────────

func _font() -> Font:
	if _mobile:
		return ThemeDB.fallback_font
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Palatino", "Times New Roman", "serif"])
	return f


func _label(text: String, size: int, col: Color, outline: Color = Color(0, 0, 0, 0), osz: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if osz > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", osz)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _box(bg: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 5
	return sb


func _btn(text: String, size: int, hl: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(1, 1, 1) if hl else INK)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.4))
	var bg := OLIVE if hl else CREAM
	var bd := GOLD if hl else Color(0.7, 0.6, 0.4)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, _box(bg if st != "pressed" else bg.darkened(0.15), bd, 18, 4))
	b.add_theme_stylebox_override("disabled", _box(Color(0.9, 0.87, 0.8), Color(0.75, 0.7, 0.6), 18, 3))
	return b


func _build_ui() -> void:
	_bar_top = ColorRect.new()
	_bar_top.color = Color(0, 0, 0, 1)
	_bar_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar_top.offset_bottom = 0
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_top)
	_bar_bot = ColorRect.new()
	_bar_bot.color = Color(0, 0, 0, 1)
	_bar_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar_bot.offset_top = 0
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_bot)
	# título
	_title_box = VBoxContainer.new()
	_title_box.set_anchors_preset(Control.PRESET_CENTER)
	_title_box.offset_left = -560
	_title_box.offset_right = 560
	_title_box.offset_top = -170
	_title_box.offset_bottom = 120
	_title_box.add_theme_constant_override("separation", 14)
	_title_box.modulate.a = 0.0
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_box)
	_title_box.add_child(_label("ENTRE PÁGINAS", 96, Color(1.0, 0.93, 0.7), Color(0.45, 0.2, 0.45), 16))
	_title_box.add_child(_label("«Cada libro es un mundo. Cada mundo, una aventura».", 32, Color(1, 0.97, 0.9), Color(0.3, 0.12, 0.3), 8))
	# libro de páginas
	_book = BookCanvas.new()
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.modulate.a = 0.0
	_book.visible = false
	add_child(_book)
	_illus = Illus.new()
	_illus.position = Vector2(120, 96)
	_illus.size = Vector2(480, 528)
	_illus.clip_contents = true
	_illus.mouse_filter = Control.MOUSE_FILTER_STOP
	_illus.gui_input.connect(_on_illus_input)
	_book.add_child(_illus)
	_text_box = VBoxContainer.new()
	_text_box.position = Vector2(690, 110)
	_text_box.size = Vector2(450, 500)
	_text_box.add_theme_constant_override("separation", 16)
	_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_text_box)
	# botones de lectura
	_next_btn = _btn("Siguiente", 30, true)
	_next_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_next_btn.offset_left = -300
	_next_btn.offset_right = -40
	_next_btn.offset_top = -106
	_next_btn.offset_bottom = -34
	_next_btn.pressed.connect(_on_next)
	_next_btn.visible = false
	add_child(_next_btn)
	_skip_btn = _btn("Saltar", 22, false)
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.offset_left = -170
	_skip_btn.offset_right = -24
	_skip_btn.offset_top = 16
	_skip_btn.offset_bottom = 68
	_skip_btn.pressed.connect(_on_skip)
	add_child(_skip_btn)
	# pantalla final
	_final_box = Control.new()
	_final_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_final_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_final_box.modulate.a = 0.0
	_final_box.visible = false
	add_child(_final_box)
	var fl := _label("Esta historia está hecha para ti, Juli.", 56, Color(1.0, 0.95, 0.75), Color(0.4, 0.15, 0.4), 14)
	fl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fl.offset_top = 54
	fl.offset_bottom = 140
	_final_box.add_child(fl)
	_cont_btn = _btn("CONTINUAR", 44, true)
	_cont_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cont_btn.offset_left = -200
	_cont_btn.offset_right = 200
	_cont_btn.offset_top = -200
	_cont_btn.offset_bottom = -104
	_cont_btn.pressed.connect(_on_continue)
	_final_box.add_child(_cont_btn)
	var sub := _label("Una aventura está por comenzar…", 30, Color(1, 0.97, 0.9), Color(0.3, 0.12, 0.3), 8)
	sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub.offset_left = -400
	sub.offset_right = 400
	sub.offset_top = -92
	sub.offset_bottom = -44
	_final_box.add_child(sub)
	# accesos secundarios (partida guardada y herramientas de desarrollo)
	_sec_box = HBoxContainer.new()
	_sec_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_sec_box.offset_left = 22
	_sec_box.offset_top = -78
	_sec_box.offset_bottom = -20
	_sec_box.add_theme_constant_override("separation", 12)
	_final_box.add_child(_sec_box)
	var bc := _btn("Continuar partida", 20, false)
	bc.disabled = not SaveSystem.has_save()
	bc.pressed.connect(_on_load_save)
	_sec_box.add_child(bc)
	var bm := _btn("Menú y herramientas", 20, false)
	bm.pressed.connect(_on_menu)
	_sec_box.add_child(bm)
	# fundido
	_fade = ColorRect.new()
	_fade.color = Color(1, 1, 1, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	move_child(_fade, get_child_count() - 1)


# ───────────────────────── secuencia ─────────────────────────

func _tw() -> Tween:
	return create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _run_title() -> void:
	phase = Ph.TITLE
	var tb := _tw().set_parallel(true)
	tb.tween_property(_bar_top, "offset_bottom", 70.0, 1.5)
	tb.tween_property(_bar_bot, "offset_top", -70.0, 1.5)
	# recorrido de cámara por la biblioteca
	var t1 := _tw().set_parallel(true)
	t1.tween_property(_cam, "position", Vector3(4.0, 3.2, 10.0), 7.0)
	t1.tween_property(self, "_cam_target", Vector3(0, 3.0, -6.0), 7.0)
	await get_tree().create_timer(1.5).timeout
	if phase != Ph.TITLE:
		return
	_tw().tween_property(_title_box, "modulate:a", 1.0, 2.0)
	await get_tree().create_timer(6.0).timeout
	if phase != Ph.TITLE:
		return
	_tw().tween_property(_title_box, "modulate:a", 0.0, 1.2)
	var t2 := _tw().set_parallel(true)
	t2.tween_property(_cam, "position", Vector3(0, 2.7, -2.6), 4.0)
	t2.tween_property(self, "_cam_target", Vector3(0, 1.4, -6.0), 4.0)
	t2.tween_property(_cam, "fov", 48.0, 4.0)
	await get_tree().create_timer(3.6).timeout
	if phase != Ph.TITLE:
		return
	_start_pages()


func _on_skip() -> void:
	if _busy:
		return
	if phase == Ph.TITLE or phase == Ph.PAGES:
		_title_box.modulate.a = 0.0
		_show_final()


func _start_pages() -> void:
	phase = Ph.PAGES
	_page_idx = 0
	_book.visible = true
	_next_btn.visible = true
	_next_btn.text = "Siguiente"
	var tw := _tw().set_parallel(true)
	tw.tween_property(_book, "modulate:a", 1.0, 1.0)
	_set_page(0)


func _set_page(i: int) -> void:
	_page_idx = i
	_illus.set("page", i)
	_book.set("page", i)
	for c in _text_box.get_children():
		c.queue_free()
	var paras: Array = PAGES[i]
	var d := 0.4
	for p in paras:
		var l := _label(str(p), 25 if str(p).length() < 120 else 23, INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(450, 0)
		l.modulate.a = 0.0
		_text_box.add_child(l)
		var tw := create_tween()
		tw.tween_interval(d)
		tw.tween_property(l, "modulate:a", 1.0, 0.9)
		d += 1.1
	_next_btn.text = "Siguiente" if i < PAGES.size() - 1 else "Terminar"


func _on_illus_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_on_next()


func _on_next() -> void:
	if _busy or phase != Ph.PAGES:
		return
	_busy = true
	# vuelta de página
	var tw := create_tween()
	tw.tween_property(_book, "flip", 1.0, 0.75)
	await get_tree().create_timer(0.38).timeout
	if _page_idx >= PAGES.size() - 1:
		_busy = false
		_show_final()
		return
	_set_page(_page_idx + 1)
	await tw.finished
	_book.set("flip", 0.0)
	_busy = false


func _show_final() -> void:
	if phase == Ph.FINAL or phase == Ph.LEAVING:
		return
	phase = Ph.FINAL
	_busy = false
	_next_btn.visible = false
	_skip_btn.visible = false
	var tw := _tw().set_parallel(true)
	tw.tween_property(_book, "modulate:a", 0.0, 0.8)
	tw.tween_property(_cam, "position", Vector3(0.0, 3.4, -0.6), 3.0)
	tw.tween_property(self, "_cam_target", Vector3(0, 1.3, -6.0), 3.0)
	tw.tween_property(_cam, "fov", 52.0, 3.0)
	tw.tween_property(_bar_top, "offset_bottom", 0.0, 1.5)
	tw.tween_property(_bar_bot, "offset_top", 0.0, 1.5)
	await get_tree().create_timer(1.0).timeout
	_book.visible = false
	_final_box.visible = true
	_tw().tween_property(_final_box, "modulate:a", 1.0, 1.4)


func _on_continue() -> void:
	if phase != Ph.FINAL:
		return
	phase = Ph.LEAVING
	_cont_btn.disabled = true
	_tw().tween_property(_final_box, "modulate:a", 0.0, 0.6)
	# el libro se ilumina y se abre; la cámara entra en sus páginas
	var tw := _tw().set_parallel(true)
	tw.tween_property(_book_light, "light_energy", 40.0, 1.8)
	tw.tween_property(_page_mat, "emission_energy_multiplier", 6.0, 1.8)
	tw.tween_property(_lpage, "rotation:z", -1.2, 1.6)
	tw.tween_property(_rpage, "rotation:z", 1.2, 1.6)
	_sway = 0.0
	await get_tree().create_timer(1.3).timeout
	var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_property(_cam, "position", Vector3(0.0, 1.9, -5.7), 2.4)
	tw2.tween_property(self, "_cam_target", Vector3(0, 1.3, -6.0), 2.4)
	tw2.tween_property(_cam, "fov", 100.0, 2.4)
	await get_tree().create_timer(1.6).timeout
	_tw().tween_property(_fade, "color:a", 1.0, 0.9)
	await get_tree().create_timer(1.1).timeout
	_enter_game()


func _enter_game() -> void:
	if SaveSystem.has_save() and SaveSystem.load_game():
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))
	else:
		SaveSystem.new_game()
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


func _on_load_save() -> void:
	if phase != Ph.FINAL:
		return
	if SaveSystem.load_game():
		WorldManager.go_to_scene(WorldManager.scene_for(GameState.current_world))


func _on_menu() -> void:
	WorldManager.go_to_scene(MAIN_MENU)


# ───────────────────────── música ─────────────────────────

func _start_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	var chord_len := 4.0
	_mbuf.resize(int(float(_mrate) * chord_len * 4.0))
	var chords := [[57, 64, 69, 72, 76], [53, 60, 65, 69, 72], [48, 55, 60, 64, 67], [55, 62, 67, 71, 74]]
	var mel := [[76, 72], [72, 69], [76, 79], [74, 71]]
	for ci in range(4):
		var ch: Array = chords[ci]
		var t0 := float(ci) * chord_len
		for note in ch:
			var f := 440.0 * pow(2.0, (float(note) - 69.0 - 12.0) / 12.0)
			_mjobs.append([t0, chord_len + 0.5, f, 0.035, 0.0, true])
		for k in range(8):
			var note2: int = int(ch[(k if k < 5 else 8 - k) % ch.size()]) + 12
			var f2 := 440.0 * pow(2.0, (float(note2) - 69.0) / 12.0)
			_mjobs.append([t0 + float(k) * 0.5, 1.6, f2, 0.07, 2.4, false])
		var ml: Array = mel[ci]
		for k in range(2):
			var f3 := 440.0 * pow(2.0, (float(ml[k]) - 69.0) / 12.0)
			_mjobs.append([t0 + float(k) * 2.0, 2.4, f3, 0.09, 1.2, false])
	_mjob_i = 0
	_music_building = true


## La música se construye por trocitos (unos milisegundos por cuadro) para no congelar el móvil.
func _music_step() -> void:
	var t_end := Time.get_ticks_usec() + 5000
	while _mjob_i < _mjobs.size() and Time.get_ticks_usec() < t_end:
		var j: Array = _mjobs[_mjob_i]
		_add_tone(float(j[0]), float(j[1]), float(j[2]), float(j[3]), float(j[4]), bool(j[5]))
		_mjob_i += 1
	if _mjob_i >= _mjobs.size():
		_music_building = false
		_music_ready = true
		_music.stream = _finish_music()
		_music.play()


func _finish_music() -> AudioStreamWAV:
	var n := _mbuf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var fade := minf(1.0, minf(float(i), float(n - i)) / 400.0)
		data.encode_s16(i * 2, int(clampf(_mbuf[i] * fade, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = _mrate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _add_tone(start: float, dur: float, freq: float, amp: float, decay: float, pad: bool) -> void:
	var i0 := int(start * float(_mrate))
	var cnt := int(dur * float(_mrate))
	var total := _mbuf.size()
	for i in range(cnt):
		var t := float(i) / float(_mrate)
		var env := 0.0
		if pad:
			env = minf(t / 1.0, 1.0) * minf((dur - t) / 0.8, 1.0)
		else:
			env = exp(-decay * t) * minf(t / 0.01, 1.0)
		if env <= 0.0:
			continue
		var v := sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t)
		_mbuf[(i0 + i) % total] += v * env * amp


# ───────────────────────── libro (marco de páginas) ─────────────────────────

class BookCanvas extends Control:
	var page := 0
	var flip := 0.0:
		set(v):
			flip = v
			queue_redraw()

	func _draw() -> void:
		var cover := Rect2(62, 34, 1156, 652)
		draw_rect(Rect2(cover.position + Vector2(8, 12), cover.size), Color(0, 0, 0, 0.3))
		draw_rect(cover, Color(0.45, 0.22, 0.38))
		draw_rect(cover, Color(0.98, 0.82, 0.35), false, 3.0)
		var lp := Rect2(80, 52, 560, 616)
		var rp := Rect2(640, 52, 560, 616)
		draw_rect(lp, Color(0.99, 0.96, 0.86))
		draw_rect(rp, Color(1.0, 0.97, 0.88))
		for i in range(14):
			var a := 0.16 * (1.0 - float(i) / 14.0)
			draw_rect(Rect2(640 - float(i) * 3.0 - 3.0, 52, 3, 616), Color(0.4, 0.3, 0.2, a))
			draw_rect(Rect2(640 + float(i) * 3.0, 52, 3, 616), Color(0.4, 0.3, 0.2, a))
		for k in range(6):
			draw_line(Vector2(80, 668 + float(k) * 0.0), Vector2(640, 668), Color(0.85, 0.8, 0.65), 1.0)
		# florecillas decorativas en las esquinas de la página derecha
		_flower(Vector2(1160, 100), 14, Color(1.0, 0.6, 0.78))
		_flower(Vector2(1130, 126), 10, Color(1.0, 0.88, 0.4))
		# progreso
		for i in range(6):
			var c := Vector2(640.0 + (float(i) - 2.5) * 34.0, 640)
			if i == page:
				draw_circle(c, 9, Color(0.38, 0.54, 0.25))
				draw_arc(c, 12, 0, TAU, 20, Color(0.98, 0.82, 0.35), 2.0)
			elif i < page:
				draw_circle(c, 7, Color(0.38, 0.54, 0.25, 0.7))
			else:
				draw_circle(c, 6, Color(0.7, 0.62, 0.5, 0.6))
		draw_string(ThemeDB.fallback_font, Vector2(1090, 650), "%d / 6" % (page + 1), HORIZONTAL_ALIGNMENT_RIGHT, 90, 20, Color(0.45, 0.35, 0.25))
		# hoja que se gira
		if flip > 0.0 and flip < 1.0:
			var a2 := flip * PI
			var xe := 640.0 + 560.0 * cos(a2)
			var sh := sin(a2) * 18.0
			var col := Color(1.0, 0.97, 0.88) if flip < 0.5 else Color(0.96, 0.92, 0.8)
			draw_colored_polygon(PackedVector2Array([Vector2(640, 52), Vector2(xe, 52 - sh), Vector2(xe, 668 + sh), Vector2(640, 668)]), col)
			draw_line(Vector2(xe, 52 - sh), Vector2(xe, 668 + sh), Color(0.6, 0.5, 0.35, 0.6), 2.0)

	func _flower(c: Vector2, r: float, col: Color) -> void:
		for k in range(5):
			var a := float(k) / 5.0 * TAU
			draw_circle(c + Vector2(cos(a), sin(a)) * r, r * 0.62, col)
		draw_circle(c, r * 0.5, Color(1.0, 0.92, 0.5))


# ───────────────────────── ilustraciones por página ─────────────────────────

class Illus extends Control:
	var page := 0:
		set(v):
			page = v
			queue_redraw()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _star(c: Vector2, r: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.22, -r * 0.22), c + Vector2(r, 0), c + Vector2(r * 0.22, r * 0.22), c + Vector2(0, r), c + Vector2(-r * 0.22, r * 0.22), c + Vector2(-r, 0), c + Vector2(-r * 0.22, -r * 0.22)]), col)

	func _heart(c: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in range(36):
			var t := float(i) / 36.0 * TAU
			pts.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * s / 16.0)
		draw_colored_polygon(pts, col)

	func _glow(c: Vector2, r: float, col: Color) -> void:
		for i in range(6):
			var k := float(i) / 6.0
			draw_circle(c, r * (1.0 - k * 0.7), Color(col.r, col.g, col.b, 0.06 + 0.07 * k))

	func _book(c: Vector2, w: float, h: float, col: Color) -> void:
		draw_rect(Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), col)
		draw_rect(Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), col.darkened(0.35), false, 2.0)
		draw_rect(Rect2(c + Vector2(-w * 0.5 + 5, -h * 0.5 + 4), Vector2(w - 10, 4)), col.lightened(0.4))

	func _open_book(c: Vector2, w: float) -> void:
		var h := w * 0.5
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 0.5), c + Vector2(-w * 0.5, -h * 0.7), c + Vector2(-w * 0.5, h * 0.4), c + Vector2(0, h * 0.6)]), Color(1.0, 0.97, 0.88))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 0.5), c + Vector2(w * 0.5, -h * 0.7), c + Vector2(w * 0.5, h * 0.4), c + Vector2(0, h * 0.6)]), Color(0.98, 0.94, 0.82))
		draw_line(c + Vector2(0, -h * 0.5), c + Vector2(0, h * 0.6), Color(0.6, 0.45, 0.3), 3.0)
		for k in range(4):
			var y := -h * 0.3 + float(k) * h * 0.2
			draw_line(c + Vector2(-w * 0.42, y), c + Vector2(-w * 0.08, y + 4), Color(0.7, 0.6, 0.5), 2.0)
			draw_line(c + Vector2(w * 0.08, y + 4), c + Vector2(w * 0.42, y), Color(0.7, 0.6, 0.5), 2.0)

	func _juli(c: Vector2, s: float, coat: bool) -> void:
		var hair := Color(0.30, 0.17, 0.12)
		var skin := Color(1.0, 0.85, 0.72)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-34, -160) * s, c + Vector2(34, -160) * s, c + Vector2(44, -70) * s, c + Vector2(-44, -70) * s]), hair)
		draw_circle(c + Vector2(0, -160) * s, 38.0 * s, hair)
		var dress := Color(0.98, 0.98, 1.0) if coat else Color(0.95, 0.58, 0.70)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -118) * s, c + Vector2(26, -118) * s, c + Vector2(44, -14) * s, c + Vector2(-44, -14) * s]), dress)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -118) * s, c + Vector2(12, -118) * s, c + Vector2(6, -60) * s, c + Vector2(-6, -60) * s]), dress.darkened(0.08))
		draw_rect(Rect2(c + Vector2(-16, -14) * s, Vector2(10, 30) * s), skin)
		draw_rect(Rect2(c + Vector2(6, -14) * s, Vector2(10, 30) * s), skin)
		draw_circle(c + Vector2(0, -154) * s, 28.0 * s, skin)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-30, -168) * s, c + Vector2(30, -168) * s, c + Vector2(26, -150) * s, c + Vector2(0, -158) * s, c + Vector2(-26, -150) * s]), hair)
		draw_circle(c + Vector2(-10, -150) * s, 3.4 * s, Color(0.2, 0.12, 0.1))
		draw_circle(c + Vector2(10, -150) * s, 3.4 * s, Color(0.2, 0.12, 0.1))
		draw_arc(c + Vector2(0, -141) * s, 8.0 * s, 0.3, PI - 0.3, 8, Color(0.8, 0.35, 0.4), 2.0)
		draw_circle(c + Vector2(-18, -143) * s, 4.0 * s, Color(1.0, 0.65, 0.65, 0.6))
		draw_circle(c + Vector2(18, -143) * s, 4.0 * s, Color(1.0, 0.65, 0.65, 0.6))
		if coat:
			draw_arc(c + Vector2(0, -112) * s, 22.0 * s, 0.2, PI - 0.2, 12, Color(0.35, 0.4, 0.5), 3.0)
			draw_circle(c + Vector2(0, -88) * s, 6.0 * s, Color(0.35, 0.4, 0.5))

	func _draw() -> void:
		var W := size.x
		var H := size.y
		match page:
			0: _p1(W, H)
			1: _p2(W, H)
			2: _p3(W, H)
			3: _p4(W, H)
			4: _p5(W, H)
			5: _p6(W, H)

	func _sky(top: Color, bot: Color) -> void:
		for i in range(24):
			var k := float(i) / 23.0
			draw_rect(Rect2(0, size.y * float(i) / 24.0, size.x, size.y / 24.0 + 1.0), top.lerp(bot, k))

	func _p1(W: float, H: float) -> void:
		_sky(Color(0.12, 0.10, 0.33), Color(0.55, 0.35, 0.65))
		for i in range(40):
			var p := Vector2(fposmod(float(i) * 97.0, W), fposmod(float(i) * 53.0, H * 0.85))
			draw_circle(p, 1.4 + sin(_t * 2.0 + float(i)) * 0.8, Color(1, 1, 0.85, 0.5 + 0.4 * sin(_t * 2.0 + float(i))))
		var c := Vector2(W * 0.5, H * 0.46)
		_glow(c, 230, Color(1.0, 0.85, 0.5))
		draw_circle(c, 138, Color(0.30, 0.55, 0.85))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-90, -50), c + Vector2(-30, -90), c + Vector2(20, -60), c + Vector2(-10, -10), c + Vector2(-70, 0)]), Color(0.4, 0.75, 0.4))
		draw_colored_polygon(PackedVector2Array([c + Vector2(30, 10), c + Vector2(90, -20), c + Vector2(110, 40), c + Vector2(60, 90), c + Vector2(20, 60)]), Color(0.45, 0.78, 0.42))
		draw_arc(c, 138, 0, TAU, 40, Color(1, 1, 1, 0.5), 3.0)
		_open_book(c + Vector2(0, 14), 120)
		for k in range(5):
			var a := _t * 0.6 + float(k) * TAU / 5.0
			var pc := c + Vector2(cos(a) * 190.0, sin(a) * 70.0 - 20.0)
			draw_circle(pc, 12, [Color(1, 0.7, 0.8), Color(1, 0.9, 0.4), Color(0.6, 0.85, 1), Color(0.8, 0.7, 1), Color(0.7, 1, 0.8)][k])
		for k in range(6):
			_star(Vector2(60 + float(k) * 80, 60 + sin(_t + float(k)) * 12.0), 10 + float(k % 3) * 3, Color(1, 0.95, 0.6, 0.9))
		draw_rect(Rect2(0, H * 0.86, W, H * 0.14), Color(0.15, 0.1, 0.25))

	func _p2(W: float, H: float) -> void:
		draw_rect(Rect2(0, 0, W, H), Color(0.98, 0.88, 0.72))
		draw_rect(Rect2(0, H * 0.72, W, H * 0.28), Color(0.62, 0.42, 0.26))
		# ventana con luna
		draw_rect(Rect2(W * 0.62, 50, 150, 190), Color(0.35, 0.3, 0.6))
		draw_circle(Vector2(W * 0.62 + 90, 120), 30, Color(1.0, 0.97, 0.8))
		draw_circle(Vector2(W * 0.62 + 100, 112), 26, Color(0.35, 0.3, 0.6))
		_star(Vector2(W * 0.62 + 40, 90), 8, Color(1, 1, 0.8))
		_star(Vector2(W * 0.62 + 60, 190), 6, Color(1, 1, 0.8))
		draw_rect(Rect2(W * 0.62, 50, 150, 190), Color(0.5, 0.33, 0.22), false, 8.0)
		draw_line(Vector2(W * 0.62 + 75, 50), Vector2(W * 0.62 + 75, 240), Color(0.5, 0.33, 0.22), 6.0)
		# escritorio
		draw_rect(Rect2(40, H * 0.66, W - 80, 24), Color(0.5, 0.33, 0.2))
		draw_rect(Rect2(70, H * 0.66 + 24, 20, 120), Color(0.45, 0.3, 0.18))
		draw_rect(Rect2(W - 90, H * 0.66 + 24, 20, 120), Color(0.45, 0.3, 0.18))
		var base := Vector2(W * 0.7, H * 0.66)
		for k in range(5):
			_book(base + Vector2(float(k % 2) * 8.0, -22.0 - float(k) * 40.0), 150 - float(k) * 8.0, 36, [Color(0.85, 0.35, 0.4), Color(0.3, 0.55, 0.85), Color(0.4, 0.7, 0.45), Color(0.95, 0.7, 0.25), Color(0.6, 0.4, 0.8)][k])
		_juli(Vector2(W * 0.32, H * 0.66), 1.05, false)
		_open_book(Vector2(W * 0.32, H * 0.66 - 18), 130)
		# lámpara
		draw_line(Vector2(W * 0.13, H * 0.66), Vector2(W * 0.13, H * 0.45), Color(0.5, 0.4, 0.2), 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(W * 0.13 - 32, H * 0.45), Vector2(W * 0.13 + 32, H * 0.45), Vector2(W * 0.13 + 16, H * 0.37), Vector2(W * 0.13 - 16, H * 0.37)]), Color(1.0, 0.85, 0.4))
		_glow(Vector2(W * 0.13, H * 0.5), 130, Color(1.0, 0.9, 0.5))
		for k in range(3):
			_star(Vector2(W * 0.25 + float(k) * 80.0, 100 + sin(_t * 1.5 + float(k)) * 10.0), 9, Color(1.0, 0.8, 0.3, 0.8))

	func _p3(W: float, H: float) -> void:
		_sky(Color(0.75, 0.9, 1.0), Color(1.0, 0.95, 0.85))
		draw_rect(Rect2(0, H * 0.78, W, H * 0.22), Color(0.6, 0.82, 0.5))
		_juli(Vector2(W * 0.5, H * 0.8), 1.45, true)
		_glow(Vector2(W * 0.5, H * 0.42), 230, Color(1.0, 0.95, 0.7))
		# orbitan: libro, huella, dado, corazón con cruz
		var pos := [Vector2(-170, -30), Vector2(170, -30), Vector2(-120, 110), Vector2(130, 110)]
		for k in range(4):
			var c: Vector2 = Vector2(W * 0.5, H * 0.42) + Vector2(pos[k]) + Vector2(cos(_t * 1.2 + float(k)), sin(_t * 1.5 + float(k))) * 8.0
			draw_circle(c, 46, Color(1, 1, 1, 0.9))
			draw_arc(c, 46, 0, TAU, 24, Color(0.85, 0.7, 0.4), 3.0)
			match k:
				0: _open_book(c, 54)
				1:
					draw_circle(c + Vector2(0, 8), 14, Color(0.55, 0.35, 0.25))
					for q in range(4):
						draw_circle(c + Vector2(-20.0 + float(q) * 13.3, -12.0 - sin(float(q) * 1.05) * 6.0), 6, Color(0.55, 0.35, 0.25))
				2:
					draw_rect(Rect2(c - Vector2(22, 22), Vector2(44, 44)), Color(0.98, 0.5, 0.5))
					for q in [Vector2(-10, -10), Vector2(10, 10), Vector2(0, 0), Vector2(10, -10), Vector2(-10, 10)]:
						draw_circle(c + q, 4, Color(1, 1, 1))
				3:
					_heart(c, 46, Color(0.95, 0.35, 0.45))
					draw_rect(Rect2(c + Vector2(-4, -14), Vector2(8, 28)), Color(1, 1, 1))
					draw_rect(Rect2(c + Vector2(-14, -4), Vector2(28, 8)), Color(1, 1, 1))
		for k in range(5):
			_star(Vector2(50 + float(k) * 95.0, 50 + sin(_t + float(k)) * 10.0), 11, Color(1, 0.85, 0.35, 0.9))

	func _p4(W: float, H: float) -> void:
		_sky(Color(0.95, 0.75, 0.6), Color(1.0, 0.93, 0.7))
		draw_circle(Vector2(W * 0.5, H * 0.42), 70, Color(1.0, 0.95, 0.6))
		_glow(Vector2(W * 0.5, H * 0.42), 200, Color(1.0, 0.9, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(0, H * 0.55), Vector2(W * 0.3, H * 0.42), Vector2(W * 0.55, H * 0.55), Vector2(W, H * 0.4), Vector2(W, H), Vector2(0, H)]), Color(0.55, 0.78, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(0, H * 0.7), Vector2(W * 0.4, H * 0.58), Vector2(W, H * 0.72), Vector2(W, H), Vector2(0, H)]), Color(0.45, 0.72, 0.42))
		# camino sinuoso
		draw_colored_polygon(PackedVector2Array([Vector2(W * 0.42, H * 0.52), Vector2(W * 0.5, H * 0.52), Vector2(W * 0.66, H * 0.68), Vector2(W * 0.52, H * 0.8), Vector2(W * 0.78, H), Vector2(W * 0.2, H), Vector2(W * 0.4, H * 0.8), Vector2(W * 0.34, H * 0.68)]), Color(0.95, 0.85, 0.62))
		# estanterías a la izquierda
		for k in range(3):
			var x := 18.0 + float(k) * 58.0
			draw_rect(Rect2(x, H * 0.3 + float(k) * 24.0, 50, H * 0.45 - float(k) * 24.0), Color(0.5, 0.33, 0.22))
			for r in range(5):
				for q in range(3):
					draw_rect(Rect2(x + 4.0 + float(q) * 14.0, H * 0.32 + float(k) * 24.0 + float(r) * 34.0, 11, 28), [Color(0.9, 0.4, 0.5), Color(0.4, 0.6, 0.9), Color(0.5, 0.8, 0.5), Color(0.95, 0.75, 0.3)][(r + q + k) % 4])
		# cartel
		draw_rect(Rect2(W * 0.74, H * 0.58, 8, 90), Color(0.45, 0.3, 0.18))
		draw_rect(Rect2(W * 0.74 - 34, H * 0.55, 76, 34), Color(0.7, 0.5, 0.3))
		_heart(Vector2(W * 0.74 + 4, H * 0.55 + 17), 22, Color(1.0, 0.8, 0.85))
		for k in range(8):
			_star(Vector2(W * 0.3 + float(k) * 36.0, H * 0.36 + sin(_t * 1.4 + float(k)) * 14.0 - float(k % 3) * 20.0), 8, Color(1, 1, 0.8, 0.85))
		_juli(Vector2(W * 0.5, H * 0.86), 0.7, false)

	func _p5(W: float, H: float) -> void:
		_sky(Color(0.35, 0.18, 0.45), Color(0.95, 0.5, 0.6))
		var c := Vector2(W * 0.5, H * 0.42)
		for k in range(12):
			var a := float(k) / 12.0 * TAU + _t * 0.15
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - 0.08), sin(a - 0.08)) * 330.0, c + Vector2(cos(a + 0.08), sin(a + 0.08)) * 330.0]), Color(1.0, 0.9, 0.6, 0.12))
		_glow(c, 250, Color(1.0, 0.7, 0.8))
		var beat := 1.0 + sin(_t * 3.0) * 0.04
		_heart(c, 210.0 * beat, Color(0.92, 0.25, 0.4))
		_heart(c + Vector2(-20, -24), 80.0 * beat, Color(1.0, 0.6, 0.7, 0.7))
		# lazo
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 150), c + Vector2(-60, 120), c + Vector2(-60, 190)]), Color(1.0, 0.85, 0.35))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 150), c + Vector2(60, 120), c + Vector2(60, 190)]), Color(1.0, 0.85, 0.35))
		draw_circle(c + Vector2(0, 150), 14, Color(0.95, 0.7, 0.2))
		for k in range(10):
			var y := fposmod(H - (_t * 40.0 + float(k) * 60.0), H + 40.0)
			_heart(Vector2(30 + float(k) * 46.0, y), 16, Color(1.0, 0.7, 0.8, 0.8))
		for k in range(7):
			_star(Vector2(40 + float(k) * 68.0, 40 + sin(_t * 1.6 + float(k)) * 14.0), 10, Color(1, 0.95, 0.6))

	func _p6(W: float, H: float) -> void:
		_sky(Color(0.6, 0.8, 1.0), Color(1.0, 0.92, 0.85))
		draw_rect(Rect2(0, H * 0.82, W, H * 0.18), Color(0.5, 0.78, 0.45))
		# castillo que sale del libro
		var cx := W * 0.5
		draw_rect(Rect2(cx - 90, H * 0.32, 180, 150), Color(0.88, 0.8, 0.95))
		for k in [-1.0, 1.0]:
			draw_rect(Rect2(cx + k * 100.0 - 24.0, H * 0.24, 48, 220), Color(0.82, 0.74, 0.92))
			draw_colored_polygon(PackedVector2Array([Vector2(cx + k * 100.0 - 32.0, H * 0.24), Vector2(cx + k * 100.0 + 32.0, H * 0.24), Vector2(cx + k * 100.0, H * 0.14)]), Color(0.95, 0.5, 0.6))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 40, H * 0.32), Vector2(cx + 40, H * 0.32), Vector2(cx, H * 0.2)]), Color(0.95, 0.5, 0.6))
		draw_rect(Rect2(cx - 16, H * 0.4, 32, 60), Color(0.5, 0.3, 0.4))
		# arcoíris
		for k in range(5):
			draw_arc(Vector2(cx, H * 0.62), 230.0 - float(k) * 10.0, PI, TAU, 30, [Color(1, 0.4, 0.4), Color(1, 0.7, 0.3), Color(1, 0.95, 0.4), Color(0.5, 0.85, 0.5), Color(0.5, 0.7, 1.0)][k], 9.0)
		_juli(Vector2(cx, H * 0.9), 0.95, false)
		_open_book(Vector2(cx, H * 0.9 - 70), 160)
		_glow(Vector2(cx, H * 0.9 - 80), 120, Color(1, 0.95, 0.6))
		for k in range(9):
			var a := _t * 0.8 + float(k) * 0.7
			_star(Vector2(cx + cos(a) * (60.0 + float(k) * 16.0), H * 0.6 + sin(a * 1.3) * 90.0), 8 + float(k % 3) * 2.0, Color(1, 0.9, 0.5, 0.9))
		for k in range(8):
			var fx := 30.0 + float(k) * 62.0
			draw_line(Vector2(fx, H), Vector2(fx, H * 0.93), Color(0.3, 0.6, 0.3), 3.0)
			draw_circle(Vector2(fx, H * 0.93), 9, [Color(1, 0.6, 0.75), Color(1, 0.9, 0.4), Color(0.7, 0.8, 1)][k % 3])
