extends Node3D
## Mundo 3D: La Cabaña del Libro (primera zona 3D de ENTRE PÁGINAS).
## Se llega desde la biblioteca 2D (tras la escena con Ángela) o con "Probar mundo 3D (directo)".

const LP := preload("res://scripts/world3d/lowpoly.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const Player3D := preload("res://scripts/world3d/player_3d.gd")
const Companion3D := preload("res://scripts/world3d/companion_3d.gd")
const CameraRig := preload("res://scripts/world3d/camera_rig.gd")
const TouchControls3D := preload("res://scripts/world3d/touch_controls_3d.gd")
const Interactable3D := preload("res://scripts/world3d/interactable_3d.gd")
const DigTerrain := preload("res://scripts/world3d/dig_terrain.gd")
const Horizon := preload("res://scripts/world3d/horizon_3d.gd")
const Liquids := preload("res://scripts/world3d/liquids_3d.gd")
const Save3D := preload("res://scripts/world3d/save_3d.gd")
const CabinBlocks := preload("res://scripts/world3d/cabin_blocks.gd")
const FirstPerson := preload("res://scripts/world3d/first_person_3d.gd")
const Survival3D := preload("res://scripts/world3d/survival_3d.gd")
const Hunger3D := preload("res://scripts/world3d/hunger_3d.gd")
const Farming3D := preload("res://scripts/world3d/farming_3d.gd")
const Fauna3D := preload("res://scripts/world3d/fauna_3d.gd")
const Cooking3D := preload("res://scripts/world3d/cooking_3d.gd")
const Health3D := preload("res://scripts/world3d/health_3d.gd")
const Combat3D := preload("res://scripts/world3d/combat_3d.gd")
const Preserve3D := preload("res://scripts/world3d/preserve_3d.gd")
const BlockWorld := preload("res://scripts/world3d/block_world.gd")
const DayNight := preload("res://scripts/world3d/day_night.gd")
const DialogueBoxScript := preload("res://scripts/ui/dialogue_box.gd")
const MENU_SCENE := "res://scenes/menus/main_menu.tscn"

var player: CharacterBody3D
var candy: CharacterBody3D
var rig: Node3D
var touch: CanvasLayer
var dialogue: CanvasLayer
var fade: ColorRect
var title_label: Label
var hint_label: Label
var story_mode := false
var _door: Node3D
var _door_shape: CollisionShape3D
var _door_open := false
var _door_poi: Node
var _flicker: Array = []
var _halo_t := 0.0
var _pages: MultiMeshInstance3D
var _page_seed: Array = []
var _t := 0.0
var _busy := false
var terrain: Node3D
var survival: Node
var blocks: Node3D
var daynight: Node


func _ready() -> void:
	story_mode = (not WorldManager.direct_test) and GameState.current_world == "cabana_3d"
	WorldManager.direct_test = false
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 5
	noise.frequency = 0.035
	_build_environment()
	terrain = DigTerrain.new()
	terrain.name = "Terrain"
	var hz := Horizon.new()
	hz.name = "Horizon"
	add_child(hz)
	hz.setup(terrain)
	add_child(terrain)
	terrain.setup(noise)
	var cabin := CabinBuilder.build_cabin(self)
	_door = cabin["door"]
	_door_shape = cabin["door_shape"]
	CabinBuilder.build_interior(self)
	if not CabinBuilder.BLOCK_CABIN:
		CabinBuilder.build_details(self)
	var ext := CabinBuilder.build_exterior(self, noise)
	_build_lights(ext["lights"])
	_build_particles()
	_build_characters()
	_build_interactables()
	_build_ui()
	survival = Survival3D.new()
	add_child(survival)
	blocks = BlockWorld.new()
	blocks.name = "Blocks"
	add_child(blocks)
	blocks.setup(terrain, player)
	blocks.populate_trees(ext["trees"])
	survival.setup(self, terrain, blocks)
	CabinBlocks.build(blocks, terrain, survival)
	survival.place_start_table()
	var hunger := Hunger3D.new()
	hunger.name = "Hunger"
	add_child(hunger)
	hunger.setup(player, survival)
	survival.hunger = hunger
	var farming := Farming3D.new()
	farming.name = "Farming"
	add_child(farming)
	farming.setup(survival, blocks, terrain, player)
	survival.farming = farming
	var health := Health3D.new()
	health.name = "Health"
	add_child(health)
	health.setup(player, survival)
	survival.health = health
	var hud3 := Hud3D.new()
	hud3.name = "Hud3D"
	add_child(hud3)
	hud3.setup(survival, health, hunger)
	var combat := Combat3D.new()
	combat.name = "Combat"
	add_child(combat)
	combat.setup(survival, player)
	survival.combat = combat
	var preserve := Preserve3D.new()
	preserve.name = "Preserve"
	add_child(preserve)
	preserve.setup(survival, blocks)
	var cooking := Cooking3D.new()
	cooking.name = "Cooking"
	add_child(cooking)
	cooking.setup(survival)
	survival.cooking = cooking
	var fauna := Fauna3D.new()
	fauna.name = "Fauna"
	add_child(fauna)
	fauna.setup(survival, terrain, blocks, player, daynight)
	survival.fauna = fauna
	var liquids := Liquids.new()
	liquids.name = "Liquids"
	add_child(liquids)
	liquids.setup(player, survival)
	var fpv := FirstPerson.new()
	fpv.name = "FirstPerson"
	add_child(fpv)
	fpv.setup(self, survival)
	survival.fp = fpv
	var saver := Save3D.new()
	saver.name = "Save3D"
	add_child(saver)
	saver.setup(self, terrain, blocks, survival, daynight)
	_apply_quality()
	_intro()


func _process(delta: float) -> void:
	_t += delta
	_halo_t -= delta
	if _halo_t <= 0.0:
		_halo_t = 0.5
		var hv := clampf(0.35 + daynight.night_amount * 0.9, 0.0, 1.0)
		for hn in get_tree().get_nodes_in_group("halos"):
			(hn as MeshInstance3D).transparency = 1.0 - hv
	for f in _flicker:
		f.light_energy = f.get_meta("base") * (0.85 + sin(_t * 11.0) * 0.08 + sin(_t * 23.0 + f.get_meta("ph")) * 0.07)
	if _pages:
		var mm := _pages.multimesh
		for i in mm.instance_count:
			var d: Vector4 = _page_seed[i]
			var p := Vector3(d.x + sin(_t * 0.4 + d.w) * 0.8, d.y + sin(_t * 0.7 + d.w * 2.0) * 0.4, d.z + cos(_t * 0.35 + d.w) * 0.8)
			var b := Basis(Vector3.UP, _t * 0.6 + d.w) * Basis(Vector3.RIGHT, sin(_t * 0.9 + d.w) * 0.5)
			mm.set_instance_transform(i, Transform3D(b, p))


# ---------------------------------------------------------------- calidad (Android)
var _sun: DirectionalLight3D
var _quality := 2   # 2 alta · 1 media · 0 baja
var render_pref := -1   # -1 automático · 0/1/2 elegido por el jugador (desactiva el ajuste automático)


func set_render_pref(p: int) -> void:
	render_pref = p
	if p >= 0:
		_set_quality(p)


func _apply_quality() -> void:
	var vp := get_viewport()
	if OS.has_feature("mobile"):
		vp.scaling_3d_scale = 0.85
		vp.msaa_3d = Viewport.MSAA_2X
		_quality = 1
		_set_quality(1)
	if survival != null and int(survival.get("render_pref")) >= 0:
		set_render_pref(int(survival.get("render_pref")))
	_auto_quality()


## Mide los FPS unos segundos y baja la calidad una vez si el dispositivo va lento.
func _auto_quality() -> void:
	await get_tree().create_timer(7.0).timeout
	var fps := Engine.get_frames_per_second()
	if render_pref >= 0:
		return
	if fps > 0 and fps < 38 and _quality > 0:
		_set_quality(_quality - 1)
		await get_tree().create_timer(5.0).timeout
		if render_pref < 0 and Engine.get_frames_per_second() < 38 and _quality > 0:
			_set_quality(_quality - 1)


func _set_quality(q: int) -> void:
	_quality = q
	var vp := get_viewport()
	var vr: int = [2, 3, 4][clampi(q, 0, 2)]
	if terrain:
		terrain.set_view(vr)
	if blocks:
		blocks.view_dist = float(vr) * 12.0 + 24.0
	match q:
		2:
			vp.scaling_3d_scale = 1.0
		1:
			vp.scaling_3d_scale = 0.85
			if _sun:
				_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				_sun.directional_shadow_max_distance = 38.0
		0:
			vp.scaling_3d_scale = 0.7
			if _sun:
				_sun.shadow_enabled = false
			for n in get_children():
				if n is CPUParticles3D:
					n.amount = maxi(int(n.amount * 0.4), 4)


# ---------------------------------------------------------------- ambiente
func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.15, 0.17, 0.46)
	sky_mat.sky_horizon_color = Color(0.98, 0.66, 0.58)
	sky_mat.sky_curve = 0.2
	sky_mat.ground_horizon_color = Color(0.98, 0.66, 0.58)
	sky_mat.ground_bottom_color = Color(0.28, 0.24, 0.44)
	sky_mat.sun_angle_max = 28.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.78, 0.62)
	env.fog_density = 0.0045
	env.fog_sun_scatter = 0.3
	env.fog_aerial_perspective = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.0
	env.adjustment_brightness = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	_sun = sun
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35.0, 140.0, 0.0)
	fill.light_color = Color(0.55, 0.6, 1.0)
	fill.light_energy = 0.25
	add_child(fill)
	daynight = DayNight.new()
	daynight.name = "DayNight"
	add_child(daynight)
	daynight.setup(sun, fill, env, sky_mat)
	# (viñeta rojiza desactivada: teñía toda la pantalla)


## Viñeta cálida muy suave en los bordes (un solo cuadro de pantalla, casi sin costo).
func _build_vignette() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.3, 0.12, 0.05, 0.0), Color(0.3, 0.12, 0.05, 0.0), Color(0.25, 0.1, 0.06, 0.38)])
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var vl := CanvasLayer.new()
	vl.layer = 1
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vl.add_child(tr)
	add_child(vl)


func _build_lights(list: Array) -> void:
	var all := list.duplicate()
	all.append({"pos": Vector3(0, 2.1, 0.4), "range": 6.5, "energy": 0.9, "color": Color(1.0, 0.8, 0.5)})
	all.append({"pos": Vector3(2.45, 0.7, -0.5), "range": 4.0, "energy": 1.1, "color": Color(1.0, 0.55, 0.25), "flicker": true})
	all.append({"pos": Vector3(0, 2.5, 4.3), "range": 6.0, "energy": 0.6, "color": Color(1.0, 0.85, 0.55)})
	for d in all:
		var l := OmniLight3D.new()
		l.position = d["pos"]
		l.omni_range = d["range"]
		l.light_energy = d["energy"]
		l.light_color = d["color"]
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.set_meta("base", d["energy"])
		l.set_meta("ph", randf() * 6.0)
		add_child(l)
		if d.get("flicker", false):
			_flicker.append(l)


func _build_particles() -> void:
	# luciérnagas
	var ff := CPUParticles3D.new()
	ff.position = Vector3(0, 2.0, 12.0)
	ff.amount = 70
	ff.lifetime = 7.0
	ff.preprocess = 7.0
	ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ff.emission_box_extents = Vector3(24, 2.0, 28)
	ff.direction = Vector3(0, 1, 0)
	ff.spread = 180.0
	ff.gravity = Vector3.ZERO
	ff.initial_velocity_min = 0.2
	ff.initial_velocity_max = 0.7
	ff.mesh = LP.sphere(0.035, 5, 3)
	ff.material_override = LP.emissive(Color(1.0, 0.95, 0.5), 2.0, true)
	add_child(ff)
	# humo de la chimenea
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(4.06, 5.4, -0.5)
	smoke.amount = 16
	smoke.lifetime = 4.5
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 10.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.1
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.4
	smoke.mesh = LP.sphere(0.22, 6, 3)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.material_override = sm
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.85, 0.8, 0.95, 0.55), Color(0.8, 0.75, 0.9, 0.0)])
	smoke.color_ramp = grad
	add_child(smoke)
	# chispas de la fogata
	var sp := CPUParticles3D.new()
	sp.position = CabinBuilder.POI["campfire"] + Vector3(0, 0.7, 0)
	sp.amount = 18
	sp.lifetime = 2.0
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 25.0
	sp.gravity = Vector3(0, 0.3, 0)
	sp.initial_velocity_min = 0.8
	sp.initial_velocity_max = 1.8
	sp.mesh = LP.sphere(0.025, 4, 2)
	sp.material_override = LP.emissive(Color(1.0, 0.65, 0.25), 2.5, true)
	add_child(sp)
	# páginas flotando
	var qm := QuadMesh.new()
	qm.size = Vector2(0.3, 0.4)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.98, 0.94, 0.82)
	pm.emission_enabled = true
	pm.emission = Color(0.9, 0.85, 0.7)
	pm.emission_energy_multiplier = 0.35
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = 26
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(4.0, 20.0)
		_page_seed.append(Vector4(cos(a) * r, rng.randf_range(1.4, 6.0), sin(a) * r + 4.0, rng.randf() * 6.0))
	_pages = MultiMeshInstance3D.new()
	_pages.multimesh = mm
	_pages.material_override = pm
	add_child(_pages)


# ---------------------------------------------------------------- personajes
func _build_characters() -> void:
	player = Player3D.new()
	player.position = Vector3(0, 0.1, 15.0)
	add_child(player)
	rig = CameraRig.new()
	add_child(rig)
	rig.target = player
	rig.yaw = 0.0
	rig.global_position = player.global_position + Vector3(0, 1.25, 0)
	player.cam_rig = rig
	candy = Companion3D.new()
	candy.position = Vector3(1.2, 0.1, 16.6)
	add_child(candy)
	candy.leader = player


# ---------------------------------------------------------------- objetos
func _poi(key: String, pos: Vector3, prompt: String, height: float = 1.6, radius: float = 2.5) -> Node3D:
	var n := Interactable3D.new()
	n.prompt_text = prompt
	n.radius = radius
	n.prompt_height = height
	n.position = pos
	n.interacted.connect(func(_by): _examine(key))
	add_child(n)
	return n


func _build_interactables() -> void:
	var P := CabinBuilder.POI
	_poi("sign", P["sign"], "Leer letrero", 2.1)
	_poi("campfire", P["campfire"], "Calentarse", 1.6, 3.2)
	_poi("doghouse", P["doghouse"], "Casita de Candy", 1.7, 2.8)
	_poi("garden", P["garden"], "Ver huerto", 1.4, 2.8)
	_poi("tree", P["tree"], "Árbol de páginas", 3.2, 4.0)
	_poi("book", Vector3(-0.95, 0.9, 0.2), "Leer libro", 0.7, 2.0)
	_poi("shelf", Vector3(-2.3, 1.3, -2.1), "Revisar estantería", 1.2, 2.4)
	_poi("bed", Vector3(1.9, 0.6, -1.6), "Ver cama", 1.0, 2.4)
	_poi("fireplace", Vector3(2.3, 0.8, -0.5), "Chimenea", 1.1, 2.2)
	_poi("chest", Vector3(-2.7, 0.5, 2.0), "Abrir cofre", 0.9, 2.0)
	_poi("potions", Vector3(-3.0, 1.5, 0.9), "Ver frascos", 0.8, 2.0)
	if CabinBuilder.BLOCK_CABIN:
		return   # la puerta ahora es un bloque: se abre tocándola
	var d := Interactable3D.new()
	d.prompt_text = "Abrir puerta"
	d.radius = 2.6
	d.prompt_height = 2.5
	d.position = Vector3(0, 0, 3.6)
	d.interacted.connect(func(_by): _toggle_door())
	add_child(d)
	_door_poi = d


func _toggle_door() -> void:
	if _busy:
		return
	_door_open = not _door_open
	_door_poi.set_prompt("Cerrar puerta" if _door_open else "Abrir puerta")
	var tw := create_tween()
	tw.tween_property(_door, "rotation_degrees:y", 105.0 if _door_open else 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_door_shape.set_deferred("disabled", _door_open)


func _examine(key: String) -> void:
	await _say(key)


func _say(key: String) -> void:
	if _busy:
		return
	_busy = true
	player.control_enabled = false
	touch.hide_controls()
	await dialogue.say(DialogueManager.get_lines("cabana", key))
	touch.show_controls()
	player.control_enabled = true
	_busy = false


# ---------------------------------------------------------------- interfaz
func _build_ui() -> void:
	touch = TouchControls3D.new()
	add_child(touch)
	touch.look.connect(rig.look)
	player.touch = touch
	dialogue = DialogueBoxScript.new()
	add_child(dialogue)
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.offset_left = -520
	hint_label.offset_right = 520
	hint_label.offset_top = -64
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text = "Joystick: mover · Arrastra a la derecha: mirar · Toca: abrir/usar/colocar · Mantén: romper o recolectar · SALTAR\nPC: WASD · Shift correr · Espacio saltar · clic corto/largo igual que el dedo · C inventario · F vista · 1-9 elegir objeto"
	hint_label.add_theme_font_size_override("font_size", 20)
	hint_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hint_label.add_theme_constant_override("outline_size", 8)
	hud.add_child(hint_label)
	hud.add_child(_hud_button("Menú", -150, -20, _on_menu))
	var tl := CanvasLayer.new()
	tl.layer = 8
	add_child(tl)
	title_label = Label.new()
	title_label.set_anchors_preset(Control.PRESET_CENTER)
	title_label.offset_left = -500
	title_label.offset_right = 500
	title_label.offset_top = -80
	title_label.offset_bottom = 80
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.text = "La Cabaña del Libro\nUn mundo nuevo entre páginas"
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	title_label.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.2))
	title_label.add_theme_constant_override("outline_size", 14)
	title_label.modulate.a = 0.0
	tl.add_child(title_label)
	var fl := CanvasLayer.new()
	fl.layer = 30
	add_child(fl)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 1, 1, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)


func _hud_button(text: String, left: float, right: float, cb: Callable) -> Button:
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		_on_menu()


# ---------------------------------------------------------------- entrada
func _intro() -> void:
	player.control_enabled = false
	touch.hide_controls()
	rig.distance = 10.0
	rig.pitch = -0.55
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fade, "color:a", 0.0, 1.6)
	tw.tween_property(rig, "distance", 4.3, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "pitch", -0.28, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var tt := create_tween()
	tt.tween_property(title_label, "modulate:a", 1.0, 1.0)
	tt.tween_interval(1.8)
	tt.tween_property(title_label, "modulate:a", 0.0, 1.0)
	await get_tree().create_timer(3.4).timeout
	var seen := story_mode and GameState.get_flag("cabin_intro_seen")
	if not seen:
		if story_mode:
			GameState.set_flag("cabin_intro_seen")
		touch.show_controls()
		await _say("intro")
	touch.show_controls()
	player.control_enabled = true
	await get_tree().create_timer(9.0).timeout
	var th := create_tween()
	th.tween_property(hint_label, "modulate:a", 0.0, 1.5)


func _on_menu() -> void:
	if story_mode:
		SaveSystem.save_game()
	get_tree().change_scene_to_file(MENU_SCENE)
