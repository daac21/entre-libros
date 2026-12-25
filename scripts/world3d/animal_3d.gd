extends CharacterBody3D
## Animal procedural low poly: modelo, andar/correr/descansar, comportamiento, sonido y productos.
## Frente = -Z. Domésticos: gallina, vaca, oveja, cerdo, cabra. Silvestres: conejo, ciervo, zorro, ardilla, lobo.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const Interactable := preload("res://scripts/world3d/interactable_3d.gd")
const Sfx := preload("res://scripts/world3d/animal_sfx.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")

const WHITE := Color(0.96, 0.95, 0.92)
const DARK := Color(0.13, 0.11, 0.10)
const PINK := Color(0.95, 0.68, 0.68)

# campos: name, dom, legs, body (ancho, alto, largo), col, belly, leg_h, leg_w, leg_col, head_r, head_col, snout [largo, ancho, color],
# ears [tipo, tamaño, color], horns, tail [tipo, tamaño, color, punta], patch, walk, run, flee, wary, home, sound, auto [item, seg], tap [item, seg, texto], hop
const SPECS := {
	"gallina": {"name": "Gallina", "dom": true, "legs": 2, "body": Vector3(0.26, 0.26, 0.34), "col": Color(0.97, 0.95, 0.9), "belly": Color(0.92, 0.88, 0.8),
		"leg_h": 0.15, "leg_w": 0.018, "leg_col": Color(0.95, 0.65, 0.15), "head_r": 0.07, "head_col": Color(0.97, 0.95, 0.9),
		"snout": [0.05, 0.035, Color(0.98, 0.70, 0.15)], "ears": ["comb", 0.05, Color(0.85, 0.1, 0.1)], "horns": "", "tail": ["feathers", 0.16, Color(0.9, 0.86, 0.78), WHITE],
		"walk": 0.8, "run": 2.6, "flee": 0.0, "wary": 0.0, "home": 6.0, "sound": "cluck", "auto": ["huevo", 180.0], "tap": ["pluma", 100.0, "Recoger plumas"]},
	"vaca": {"name": "Vaca", "dom": true, "legs": 4, "body": Vector3(0.62, 0.62, 1.1), "col": WHITE, "belly": Color(0.9, 0.86, 0.82),
		"leg_h": 0.5, "leg_w": 0.05, "leg_col": Color(0.9, 0.88, 0.85), "head_r": 0.16, "head_col": WHITE,
		"snout": [0.12, 0.17, PINK], "ears": ["floppy", 0.1, DARK], "horns": "horn", "tail": ["tuft", 0.1, WHITE, DARK], "patch": DARK,
		"walk": 0.9, "run": 3.2, "flee": 0.0, "wary": 0.0, "home": 8.0, "sound": "moo", "tap": ["leche", 90.0, "Ordeñar"]},
	"oveja": {"name": "Oveja", "dom": true, "legs": 4, "body": Vector3(0.46, 0.42, 0.72), "col": Color(0.95, 0.9, 0.84), "wool": true,
		"leg_h": 0.34, "leg_w": 0.035, "leg_col": DARK, "head_r": 0.1, "head_col": Color(0.2, 0.17, 0.15),
		"snout": [0.06, 0.08, Color(0.25, 0.2, 0.18)], "ears": ["floppy", 0.07, Color(0.2, 0.17, 0.15)], "horns": "", "tail": ["short", 0.07, WHITE, WHITE],
		"walk": 0.9, "run": 3.4, "flee": 0.0, "wary": 0.0, "home": 8.0, "sound": "baa", "tap": ["lana", 120.0, "Esquilar"]},
	"cerdo": {"name": "Cerdo", "dom": true, "legs": 4, "body": Vector3(0.5, 0.45, 0.85), "col": PINK, "belly": Color(0.98, 0.78, 0.78),
		"leg_h": 0.2, "leg_w": 0.05, "leg_col": Color(0.9, 0.6, 0.6), "head_r": 0.14, "head_col": PINK,
		"snout": [0.06, 0.11, Color(0.95, 0.55, 0.6)], "ears": ["floppy", 0.09, Color(0.9, 0.6, 0.62)], "horns": "", "tail": ["curl", 0.06, PINK, PINK],
		"walk": 0.9, "run": 3.0, "flee": 0.0, "wary": 0.0, "home": 7.0, "sound": "oink", "tap": ["trufa", 150.0, "Buscar trufa"]},
	"cabra": {"name": "Cabra", "dom": true, "legs": 4, "body": Vector3(0.36, 0.36, 0.68), "col": Color(0.82, 0.72, 0.58), "belly": Color(0.95, 0.9, 0.82),
		"leg_h": 0.38, "leg_w": 0.03, "leg_col": Color(0.55, 0.45, 0.35), "head_r": 0.095, "head_col": Color(0.85, 0.76, 0.62),
		"snout": [0.07, 0.07, Color(0.6, 0.5, 0.42)], "ears": ["point", 0.07, Color(0.7, 0.6, 0.48)], "horns": "horn", "tail": ["short", 0.06, Color(0.82, 0.72, 0.58), Color(0.82, 0.72, 0.58)],
		"walk": 1.1, "run": 4.0, "flee": 0.0, "wary": 0.0, "home": 8.0, "sound": "baa", "tap": ["leche_cabra", 100.0, "Ordeñar"]},
	"conejo": {"name": "Conejo", "dom": false, "legs": 4, "body": Vector3(0.2, 0.18, 0.3), "col": Color(0.62, 0.52, 0.42), "belly": Color(0.9, 0.86, 0.8),
		"leg_h": 0.07, "leg_w": 0.025, "leg_col": Color(0.55, 0.46, 0.38), "head_r": 0.06, "head_col": Color(0.64, 0.54, 0.44),
		"snout": [0.025, 0.03, Color(0.95, 0.7, 0.7)], "ears": ["long", 0.13, Color(0.6, 0.5, 0.4)], "horns": "", "tail": ["tuft", 0.045, WHITE, WHITE],
		"walk": 0.9, "run": 5.2, "flee": 8.0, "wary": 0.0, "home": 6.0, "sound": "squeak", "hop": true},
	"ciervo": {"name": "Ciervo", "dom": false, "legs": 4, "body": Vector3(0.4, 0.42, 0.9), "col": Color(0.55, 0.36, 0.2), "belly": Color(0.9, 0.8, 0.65),
		"leg_h": 0.62, "leg_w": 0.028, "leg_col": Color(0.42, 0.27, 0.15), "head_r": 0.09, "head_col": Color(0.58, 0.38, 0.22),
		"snout": [0.1, 0.07, Color(0.2, 0.15, 0.12)], "ears": ["point", 0.08, Color(0.5, 0.33, 0.18)], "horns": "antler", "tail": ["short", 0.06, WHITE, WHITE], "patch": Color(0.95, 0.9, 0.8),
		"walk": 1.2, "run": 6.2, "flee": 14.0, "wary": 0.0, "home": 10.0, "sound": "snort"},
	"zorro": {"name": "Zorro", "dom": false, "legs": 4, "body": Vector3(0.22, 0.22, 0.6), "col": Color(0.88, 0.45, 0.15), "belly": WHITE,
		"leg_h": 0.2, "leg_w": 0.025, "leg_col": Color(0.2, 0.14, 0.1), "head_r": 0.08, "head_col": Color(0.9, 0.48, 0.18),
		"snout": [0.09, 0.05, Color(0.3, 0.2, 0.15)], "ears": ["point", 0.07, Color(0.25, 0.15, 0.1)], "horns": "", "tail": ["bushy", 0.2, Color(0.9, 0.46, 0.16), WHITE],
		"walk": 1.3, "run": 5.0, "flee": 0.0, "wary": 10.0, "home": 10.0, "sound": "yip"},
	"ardilla": {"name": "Ardilla", "dom": false, "legs": 4, "body": Vector3(0.14, 0.14, 0.26), "col": Color(0.6, 0.38, 0.2), "belly": Color(0.92, 0.85, 0.72),
		"leg_h": 0.06, "leg_w": 0.02, "leg_col": Color(0.5, 0.32, 0.17), "head_r": 0.05, "head_col": Color(0.62, 0.4, 0.22),
		"snout": [0.02, 0.025, DARK], "ears": ["point", 0.035, Color(0.5, 0.32, 0.17)], "horns": "", "tail": ["bushy", 0.22, Color(0.62, 0.4, 0.2), Color(0.85, 0.7, 0.5)],
		"walk": 1.0, "run": 5.5, "flee": 6.0, "wary": 0.0, "home": 5.0, "sound": "chatter", "hop": true},
	"lobo": {"name": "Lobo", "dom": false, "legs": 4, "body": Vector3(0.36, 0.38, 0.9), "col": Color(0.5, 0.5, 0.52), "belly": Color(0.78, 0.78, 0.78),
		"leg_h": 0.5, "leg_w": 0.04, "leg_col": Color(0.38, 0.38, 0.4), "head_r": 0.11, "head_col": Color(0.55, 0.55, 0.57),
		"snout": [0.14, 0.08, Color(0.3, 0.3, 0.32)], "ears": ["point", 0.09, Color(0.35, 0.35, 0.37)], "horns": "", "tail": ["bushy", 0.3, Color(0.5, 0.5, 0.52), Color(0.3, 0.3, 0.32)],
		"walk": 1.3, "run": 5.6, "flee": 0.0, "wary": 14.0, "home": 14.0, "sound": "howl"},
}

const HP := {"gallina": 4.0, "conejo": 4.0, "ardilla": 3.0, "oveja": 8.0, "cerdo": 10.0, "cabra": 10.0, "vaca": 14.0, "zorro": 8.0, "ciervo": 12.0, "lobo": 14.0}
const MEAT := {"gallina": 1, "conejo": 1, "ardilla": 1, "oveja": 2, "cerdo": 2, "cabra": 2, "vaca": 3, "zorro": 1, "ciervo": 3, "lobo": 2}

enum S { IDLE, WALK, RUN, REST }

var species := "gallina"
var spec: Dictionary
var survival: Node
var fauna: Node
var player: CharacterBody3D
var daynight: Node

var model: Node3D
var body_n: Node3D
var head_n: Node3D
var wool_n: Node3D
var legs: Array[Node3D] = []
var hit: Node3D
var snd: AudioStreamPlayer3D

var st := S.IDLE
var st_t := 2.0
var graze := false
var target := Vector3.ZERO
var home := Vector3.ZERO
var heading := 0.0
var calm := 0.0
var fed := 0
var tamed := false          # domesticado: no desaparece, se queda en su corral y se guarda
var love := 0.0             # ganas de criar (se activa con su comida favorita)
var breed_cd := 0.0
var age := 1.0              # 0 cría · 1 adulto
var _love_t := 0.0
var tap_cd := 0.0
var auto_cd := 0.0
var _phase := 0.0
var _rest := 0.0
var _hs := 0.0
var _snd_t := 6.0
var _prompt_t := 0.0
var _leg_h := 0.3
var _scale := 1.0
var hp := 8.0
var hp_max := 8.0
var _chase := false
var _atk := 0.0
var _lod_acc := 0.0
var _lod_n := 0


func setup(sp: String, surv: Node, fa: Node, pl: CharacterBody3D, dn: Node) -> void:
	species = sp
	spec = SPECS[sp]
	survival = surv
	fauna = fa
	player = pl
	daynight = dn
	collision_layer = 4
	collision_mask = 1
	_scale = randf_range(0.9, 1.1)
	_leg_h = float(spec["leg_h"])
	hp_max = float(HP.get(sp, 8.0))
	hp = hp_max
	add_to_group("fauna3d")
	_build()
	heading = randf() * TAU
	model.rotation.y = heading
	tap_cd = 0.0 if species == "oveja" else randf_range(10.0, 60.0)
	if spec.has("auto"):
		auto_cd = randf_range(30.0, float(spec["auto"][1]))
	_snd_t = randf_range(4.0, 20.0)


## Recibe daño (espada, flecha...). Huye; el lobo contraataca.
func hurt(dmg: float, _from: Node) -> void:
	hp -= dmg
	survival._burst(global_position + Vector3(0, _leg_h + 0.5, 0), Color(1.0, 0.55, 0.65))
	calm = 0.0
	if species == "lobo":
		_chase = true
	else:
		st = S.RUN
		st_t = 3.0
		var away := global_position - player.global_position
		away.y = 0.0
		target = global_position + away.normalized() * 14.0
	if hp <= 0.0:
		_die()


func _die() -> void:
	var meat: int = int(MEAT.get(species, 1)) if age >= 1.0 else 1
	var extra := {"vaca": ["cuero", 2], "cerdo": ["cuero", 1], "oveja": ["lana", 2], "gallina": ["pluma", 2], "cabra": ["cuero", 1]}
	if age >= 1.0 and extra.has(species):
		for k in int(extra[species][1]):
			survival._spawn_drop(str(extra[species][0]), global_position + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3)))
	for i in meat:
		survival._spawn_drop("carne_cruda", global_position + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3)))
	if randf() < 0.3:
		survival._spawn_drop("hueso", global_position + Vector3(0, 0.5, 0.2))
	survival._toast("%s derrotad%s" % [spec["name"], "a" if str(spec["name"]).ends_with("a") else "o"])
	queue_free()


func is_dom() -> bool:
	return bool(spec["dom"])


func _ready() -> void:
	home = global_position


# ---------------------------------------------------------------- modelo
func _build() -> void:
	var s := spec
	var bs: Vector3 = s["body"]
	var col: Color = s["col"]
	var legs_n: int = s["legs"]
	var by := _leg_h + bs.y * 0.42
	model = Node3D.new()
	model.scale = Vector3.ONE * _scale
	add_child(model)
	body_n = Node3D.new()
	model.add_child(body_n)

	var b := LP.Builder.new(false)
	b.add(LP.sphere(0.5, 12, 6), LP.xf(Vector3(0, by, 0), Vector3.ZERO, bs), col)
	if s.has("belly"):
		b.add(LP.sphere(0.5, 10, 5), LP.xf(Vector3(0, by - bs.y * 0.16, -bs.z * 0.03), Vector3.ZERO, Vector3(bs.x * 0.9, bs.y * 0.7, bs.z * 0.9)), s["belly"])
	if s.has("patch"):
		var pc: Color = s["patch"]
		for p in [Vector3(0.45, 0.35, 0.15), Vector3(-0.4, 0.2, -0.2), Vector3(0.3, 0.1, 0.38), Vector3(-0.3, 0.42, 0.3), Vector3(0.0, 0.5, -0.1)]:
			b.add(LP.sphere(0.5, 7, 4), LP.xf(Vector3(p.x * bs.x, by + p.y * bs.y * 0.9, p.z * bs.z * 0.8), Vector3.ZERO, Vector3(bs.x * 0.4, bs.y * 0.3, bs.z * 0.3)), pc)
	if species == "vaca":
		b.add(LP.sphere(0.5, 8, 4), LP.xf(Vector3(0, _leg_h + bs.y * 0.05, bs.z * 0.25), Vector3.ZERO, Vector3(0.18, 0.12, 0.2)), PINK)   # ubre
	_tail(b, s["tail"], bs, by)
	if species == "gallina":
		for sx in [-1.0, 1.0]:
			b.add(LP.sphere(0.5, 7, 4), LP.xf(Vector3(sx * bs.x * 0.5, by + 0.01, 0.02), Vector3(0, 0, sx * 12.0), Vector3(0.05, 0.16, 0.22)), Color(0.9, 0.86, 0.78))
	var bm := LP.mesh_instance(b.build(), LP.vmat(0.85, 0.25))
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_n.add_child(bm)

	if s.has("wool"):
		wool_n = Node3D.new()
		body_n.add_child(wool_n)
		var wb := LP.Builder.new(false)
		var wc := Color(0.97, 0.95, 0.92)
		for p in [Vector3(0, 0.0, 0), Vector3(0.2, 0.05, 0.25), Vector3(-0.2, 0.05, 0.25), Vector3(0.2, 0.05, -0.25), Vector3(-0.2, 0.05, -0.25), Vector3(0, 0.18, 0)]:
			wb.add(LP.sphere(0.5, 8, 4), LP.xf(Vector3(p.x * bs.x * 1.3, by + p.y * bs.y * 1.2 + 0.03, p.z * bs.z * 1.3), Vector3.ZERO, Vector3(bs.x * 0.75, bs.y * 0.95, bs.z * 0.55)), wc)
		var wm := LP.mesh_instance(wb.build(), LP.vmat(0.95, 0.3))
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wool_n.add_child(wm)

	# cabeza
	var r: float = s["head_r"]
	head_n = Node3D.new()
	head_n.position = Vector3(0, _leg_h + bs.y * 0.72, -bs.z * 0.40)
	if species == "gallina":
		head_n.position = Vector3(0, _leg_h + bs.y * 0.95, -bs.z * 0.42)
	body_n.add_child(head_n)
	var hb := LP.Builder.new(false)
	hb.add(LP.sphere(r, 10, 5), LP.xf(Vector3(0, 0.02, -r * 0.7)), s["head_col"])
	var sn: Array = s["snout"]
	hb.add(LP.box(Vector3(float(sn[1]), float(sn[1]) * 0.8, float(sn[0]))), LP.xf(Vector3(0, -r * 0.15, -r * 1.55 - float(sn[0]) * 0.25)), sn[2])
	for ex in [-1.0, 1.0]:
		hb.add(LP.sphere(r * 0.16, 6, 3), LP.xf(Vector3(ex * r * 0.62, r * 0.28, -r * 1.15)), DARK)
	_ears(hb, s["ears"], r)
	_horns(hb, s["horns"], r)
	if species == "gallina":
		hb.add(LP.box(Vector3(0.02, 0.035, 0.03)), LP.xf(Vector3(0, -r * 0.9, -r * 1.2)), Color(0.85, 0.1, 0.1))
	var hm := LP.mesh_instance(hb.build(), LP.vmat(0.85, 0.25))
	hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_n.add_child(hm)

	# patas
	var lpos: Array = []
	if legs_n == 2:
		lpos = [Vector2(-0.2, 0.05), Vector2(0.2, 0.05)]
	else:
		lpos = [Vector2(-0.28, -0.3), Vector2(0.28, -0.3), Vector2(-0.28, 0.3), Vector2(0.28, 0.3)]
	var hip := _leg_h + bs.y * 0.15
	var lw: float = s["leg_w"]
	for lp in lpos:
		var pv := Node3D.new()
		pv.position = Vector3(float(lp.x) * bs.x * (1.0 if legs_n == 4 else 1.4), hip, float(lp.y) * bs.z)
		body_n.add_child(pv)
		var lb := LP.Builder.new(false)
		lb.add(LP.cyl(lw, lw * 0.85, hip, 5), LP.xf(Vector3(0, -hip * 0.5, 0)), s["leg_col"])
		var lm := LP.mesh_instance(lb.build(), LP.vmat(0.9, 0.1))
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pv.add_child(lm)
		legs.append(pv)

	# colisión
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = clampf(maxf(bs.x, bs.z * 0.45) * 0.5, 0.1, 0.32)
	cap.height = maxf(_leg_h + bs.y, cap.radius * 2.0 + 0.02)
	cs.shape = cap
	cs.position = Vector3(0, cap.height * 0.5, 0)
	add_child(cs)

	# interacción (usa el sistema de toque de la mochila)
	var ia := Interactable.new()
	ia.radius = 3.2
	ia.prompt_height = _leg_h + bs.y + 0.45
	ia.set_prompt(_prompt())
	ia.show_label = false
	add_child(ia)
	ia.interacted.connect(_on_interact)
	hit = ia

	snd = AudioStreamPlayer3D.new()
	snd.stream = Sfx.stream(spec["sound"])
	snd.unit_size = 5.0
	snd.max_distance = 32.0
	snd.volume_db = -5.0
	snd.pitch_scale = randf_range(0.85, 1.2) * (1.0 / _scale)
	add_child(snd)


func _tail(b, t: Array, bs: Vector3, by: float) -> void:
	var kind: String = t[0]
	var sz: float = t[1]
	var c: Color = t[2]
	var tip: Color = t[3]
	var base := Vector3(0, by + bs.y * 0.1, bs.z * 0.46)
	match kind:
		"tuft":
			b.add(LP.cyl(0.012, 0.016, sz * 3.0, 5), LP.xf(base + Vector3(0, -sz, 0.02)), c)
			b.add(LP.sphere(sz * 0.7, 6, 3), LP.xf(base + Vector3(0, -sz * 2.6, 0.03)), tip)
		"short":
			b.add(LP.sphere(sz, 6, 3), LP.xf(base + Vector3(0, 0.02, sz * 0.5)), c)
		"curl":
			b.add(LP.torus(sz * 0.4, sz, 8, 4), LP.xf(base + Vector3(0, 0.03, sz), Vector3(90, 0, 0)), c)
		"bushy":
			b.add(LP.sphere(0.5, 8, 4), LP.xf(base + Vector3(0, sz * 0.1, sz * 0.55), Vector3(-25, 0, 0), Vector3(sz * 0.55, sz * 0.55, sz * 1.1)), c)
			b.add(LP.sphere(0.5, 7, 4), LP.xf(base + Vector3(0, sz * 0.3, sz * 1.0), Vector3(-25, 0, 0), Vector3(sz * 0.4, sz * 0.4, sz * 0.5)), tip)
		"feathers":
			for k in 3:
				b.add(LP.box(Vector3(0.02, sz, 0.03)), LP.xf(base + Vector3(0, sz * 0.5, sz * 0.2), Vector3(-30 - 10.0 * float(k), 0, float(k - 1) * 18.0)), c if k != 1 else tip)


func _ears(hb, e: Array, r: float) -> void:
	var kind: String = e[0]
	var sz: float = e[1]
	var c: Color = e[2]
	for sx in [-1.0, 1.0]:
		match kind:
			"point":
				hb.add(LP.cone(sz * 0.5, sz * 1.6, 4), LP.xf(Vector3(sx * r * 0.6, r * 0.95, -r * 0.35), Vector3(0, 0, -sx * 18.0)), c)
			"long":
				hb.add(LP.cyl(sz * 0.18, sz * 0.22, sz, 5), LP.xf(Vector3(sx * r * 0.4, r * 1.2 + sz * 0.4, -r * 0.3), Vector3(0, 0, -sx * 10.0)), c)
			"floppy":
				hb.add(LP.box(Vector3(sz * 0.2, sz * 1.1, sz * 0.8)), LP.xf(Vector3(sx * r * 0.95, r * 0.35, -r * 0.5), Vector3(0, 0, sx * 28.0)), c)
	if kind == "comb":
		hb.add(LP.box(Vector3(0.015, sz, 0.05)), LP.xf(Vector3(0, r * 0.95, -r * 0.5)), c)


func _horns(hb, kind: String, r: float) -> void:
	for sx in [-1.0, 1.0]:
		match kind:
			"horn":
				hb.add(LP.cone(r * 0.2, r * 0.9, 5), LP.xf(Vector3(sx * r * 0.55, r * 1.0, -r * 0.3), Vector3(0, 0, -sx * 35.0)), Color(0.92, 0.88, 0.75))
			"antler":
				var ac := Color(0.82, 0.74, 0.58)
				hb.add(LP.cyl(0.011, 0.016, 0.3, 4), LP.xf(Vector3(sx * r * 0.5, r * 1.0 + 0.15, -r * 0.3), Vector3(0, 0, -sx * 22.0)), ac)
				hb.add(LP.cyl(0.009, 0.012, 0.15, 4), LP.xf(Vector3(sx * (r * 0.5 + 0.09), r * 1.0 + 0.2, -r * 0.3), Vector3(30, 0, -sx * 50.0)), ac)
				hb.add(LP.cyl(0.009, 0.012, 0.12, 4), LP.xf(Vector3(sx * (r * 0.5 + 0.13), r * 1.0 + 0.3, -r * 0.3), Vector3(-30, 0, -sx * 20.0)), ac)


# ---------------------------------------------------------------- interacción
func _is_feed(k: String) -> bool:
	return ItemDB.CROPS.has(k) or k == "manzana" or k == "bayas" or (species == "gallina" and ItemDB.is_seed(k))


## Comida favorita de cada especie: con ella entran en celo y se pueden criar.
func _likes(k: String) -> bool:
	match species:
		"gallina":
			return ItemDB.is_seed(k) or k == "trigo" or k == "maiz"
		"vaca", "oveja", "cabra":
			return k == "trigo" or k == "lechuga" or k == "zanahoria"
		"cerdo":
			return k == "zanahoria" or k == "papa" or k == "calabaza"
	return false


func _tap_ready() -> bool:
	return spec.has("tap") and tap_cd <= 0.0 and age >= 1.0 and tamed


func _prompt() -> String:
	var held: String = survival.sel
	if held != "" and int(survival.inv.get(held, 0)) > 0 and _is_feed(held):
		return "Dar de comer"
	if _tap_ready():
		return spec["tap"][2]
	return "Acariciar"


func _on_interact(_by: Node) -> void:
	var cb = survival.get("combat")
	if cb != null and cb.melee_ready():
		cb.melee_hit(self)
		return
	var held: String = survival.sel
	if held != "" and int(survival.inv.get(held, 0)) > 0 and _is_feed(held):
		survival.inv[held] = int(survival.inv[held]) - 1
		if int(survival.inv[held]) <= 0:
			survival.inv.erase(held)
		fed += 1
		if bool(spec["dom"]):
			tamed = true
			home = global_position          # el corral: donde lo alimentas
			if age >= 1.0 and breed_cd <= 0.0 and _likes(held):
				love = 40.0
				survival._toast("%s quiere criar: junta dos" % spec["name"])
		calm = 60.0
		tap_cd = minf(tap_cd, 12.0)
		auto_cd = auto_cd * 0.5
		survival._burst(global_position + Vector3(0, _leg_h + 0.5, 0), Color(1.0, 0.5, 0.65))
		survival._toast("%s come %s" % [spec["name"], ItemDB.item_name(held).to_lower()])
		survival._refresh()
		_voice()
		return
	if _tap_ready():
		var t: Array = spec["tap"]
		var item: String = t[0]
		tap_cd = float(t[1]) * randf_range(0.9, 1.2)
		survival._spawn_drop(item, global_position + Vector3(0, 0.5, 0) + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)))
		survival._toast("%s: %s" % [spec["name"], ItemDB.item_name(item)])
		if wool_n != null:
			wool_n.visible = false
		_voice()
		return
	survival._burst(global_position + Vector3(0, _leg_h + 0.5, 0), Color(1.0, 0.7, 0.8))
	if spec.has("tap"):
		survival._toast("%s aún no tiene nada. Dale de comer para acelerar." % spec["name"])
	else:
		survival._toast("%s disfruta la caricia" % spec["name"])
	if not bool(spec["dom"]) and calm <= 0.0:
		calm = 4.0


func _voice() -> void:
	if snd != null:
		snd.play()


# ---------------------------------------------------------------- comportamiento
func _is_night() -> bool:
	if daynight == null:
		return false
	var t: float = daynight.t
	return t > 0.62 and t < 0.97


func _pick_state() -> void:
	var r := randf()
	graze = false
	var dom: bool = spec["dom"]
	var rest_p := 0.5 if (dom and _is_night()) else (0.2 if dom else 0.1)
	if r < rest_p:
		st = S.REST
		st_t = randf_range(8.0, 18.0)
	elif r < rest_p + 0.45:
		st = S.WALK
		var a := randf() * TAU
		var d := randf_range(2.0, minf(float(spec["home"]), 4.5 if tamed else 99.0))
		target = home + Vector3(cos(a) * d, 0.0, sin(a) * d)
		st_t = 12.0
	else:
		st = S.IDLE
		graze = randf() < 0.6
		st_t = randf_range(2.0, 6.0)
	var w: float = spec["wary"]
	if w > 0.0 and st == S.WALK:
		var pp := player.global_position
		var a2 := randf() * TAU
		target = pp + Vector3(cos(a2), 0.0, sin(a2)) * w * randf_range(1.0, 1.4)
		home = target


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if global_position.y < -40.0 and not tamed:
		queue_free()
		return
	var fd2: float = (player.global_position - global_position).length_squared()
	if tamed and (fd2 > 2025.0 or not fauna._loaded(global_position.x, global_position.z)):
		velocity = Vector3.ZERO      # corral lejano: se queda quieto hasta que el terreno vuelva a cargar
		model.visible = false
		return
	if tamed and global_position.y < -30.0:
		global_position.y = float(fauna.terrain.column_top(floori(global_position.x), floori(global_position.z))) + 0.8
		velocity = Vector3.ZERO
	_grow_and_breed(delta)
	# LOD: lejos se actualiza 1 de cada 4 cuadros y a más de 70 m el modelo se oculta
	model.visible = fd2 < 4900.0
	if fd2 > 2500.0:
		_lod_acc += delta
		_lod_n += 1
		if _lod_n % 4 != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
		calm = maxf(0.0, calm - delta)
	tap_cd = maxf(0.0, tap_cd - delta)
	st_t -= delta
	var pp := player.global_position
	var to_p := Vector3(pp.x - global_position.x, 0.0, pp.z - global_position.z)
	var d := to_p.length()
	var flee: float = float(spec["flee"])
	var wary: float = float(spec["wary"])
	var dom: bool = spec["dom"]
	var run_now: bool = bool(player.get("running"))

	# decisiones
	_atk -= delta
	var chasing := false
	if species == "lobo" and calm <= 0.0 and hp > hp_max * 0.3 and d < (18.0 if _chase else 9.0):
		chasing = true
		_chase = true
	else:
		_chase = false
	var scared := false
	if flee > 0.0 and calm <= 0.0 and d < flee * (1.3 if run_now else 1.0):
		scared = true
	elif wary > 0.0 and calm <= 0.0 and d < wary * 0.55:
		scared = true
	if chasing:
		st = S.RUN
		st_t = 0.5
		target = pp
		if d < 1.7 and _atk <= 0.0:
			_atk = 1.4
			var hl = survival.get("health")
			if hl != null:
				hl.damage(3.0)
	elif scared:
		st = S.RUN
		st_t = 1.0
		var away := -to_p.normalized()
		target = global_position + away * 12.0
	elif st == S.RUN and st_t <= 0.0:
		st = S.IDLE
		st_t = randf_range(1.0, 3.0)
	elif dom and calm <= 0.0 and d < 10.0 and d > 1.8 and _player_has_feed():
		st = S.WALK
		target = pp
		st_t = 1.0
	elif st_t <= 0.0:
		_pick_state()

	# movimiento
	var spd := 0.0
	var dir := Vector3.ZERO
	if st == S.WALK or st == S.RUN:
		dir = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
		if dir.length() < 0.5:
			st = S.IDLE
			st_t = randf_range(1.5, 4.0)
			dir = Vector3.ZERO
		else:
			dir = dir.normalized()
			spd = float(spec["run"]) if st == S.RUN else float(spec["walk"])
			var ahead := global_position + dir * 0.9
			if not fauna.safe(ahead.x, ahead.z):
				st = S.IDLE
				st_t = 1.5
				target = home
				spd = 0.0
				dir = Vector3.ZERO
	elif wary > 0.0 and d < wary * 1.6:
		heading = lerp_angle(heading, atan2(-to_p.x, -to_p.z), 1.0 - exp(-4.0 * delta))   # los lobos y zorros te observan
	if dir != Vector3.ZERO:
		heading = lerp_angle(heading, atan2(-dir.x, -dir.z), 1.0 - exp(-8.0 * delta))
	var wanted := Vector3(-sin(heading), 0.0, -cos(heading)) * spd if dir != Vector3.ZERO else Vector3.ZERO
	velocity.x = lerpf(velocity.x, wanted.x, 1.0 - exp(-8.0 * delta))
	velocity.z = lerpf(velocity.z, wanted.z, 1.0 - exp(-8.0 * delta))
	if not is_on_floor():
		velocity.y -= 17.0 * delta
	else:
		velocity.y = -1.0
		if is_on_wall() and spd > 0.1 and not tamed:
			velocity.y = 6.0       # los domesticados no saltan vallas
	move_and_slide()

	# productos y sonido
	if spec.has("auto") and tamed and age >= 1.0:
		auto_cd -= delta
		if auto_cd <= 0.0:
			var au: Array = spec["auto"]
			auto_cd = float(au[1]) * randf_range(0.8, 1.2)
			survival._spawn_drop(au[0], global_position + Vector3(0.0, 0.25, 0.1))
	if wool_n != null and tap_cd <= 0.0:
		wool_n.visible = true
	_snd_t -= delta
	if _snd_t <= 0.0:
		_snd_t = randf_range(10.0, 30.0) * (3.0 if species == "lobo" else 1.0)
		if d < 30.0 and st != S.REST:
			_voice()
	_prompt_t -= delta
	if _prompt_t <= 0.0 and d < 6.0:
		_prompt_t = 0.5
		hit.set_prompt(_prompt())
	_animate(delta, spd, d)


func _grow_and_breed(delta: float) -> void:
	if age < 1.0:
		age = minf(1.0, age + delta / 180.0)
		model.scale = Vector3.ONE * _scale * lerpf(0.5, 1.0, age)
	breed_cd = maxf(0.0, breed_cd - delta)
	if love > 0.0:
		love -= delta
		_love_t -= delta
		if _love_t <= 0.0:
			_love_t = 1.0
			for o in get_tree().get_nodes_in_group("fauna3d"):
				if o == self or o.species != species or not o.tamed or o.love <= 0.0 or o.age < 1.0:
					continue
				if o.global_position.distance_to(global_position) < 3.5:
					fauna.breed(self, o)
					break


func _player_has_feed() -> bool:
	var held: String = survival.sel
	return held != "" and int(survival.inv.get(held, 0)) > 0 and _is_feed(held)


# ---------------------------------------------------------------- animación
func _animate(delta: float, spd: float, d: float) -> void:
	model.rotation.y = heading
	var moving := spd > 0.15
	var want_rest := 1.0 if st == S.REST else 0.0
	_rest = lerpf(_rest, want_rest, 1.0 - exp(-3.0 * delta))
	var hop: bool = spec.has("hop")
	var rate := 7.0 if st == S.RUN else 4.5
	if hop:
		rate *= 1.4
	if moving:
		_phase += delta * rate * clampf(spd / maxf(float(spec["walk"]), 0.1), 0.6, 2.2)
	var amp := 0.75 if st == S.RUN else 0.5
	var four := legs.size() == 4
	for i in legs.size():
		var off := 0.0
		if four:
			off = 0.0 if (i == 0 or i == 3) else PI
		else:
			off = 0.0 if i == 0 else PI
		var sw := sin(_phase + off) * amp if moving else 0.0
		if hop:
			sw = sin(_phase) * amp * 1.2 if moving else 0.0
		legs[i].rotation.x = lerpf(legs[i].rotation.x, sw, 1.0 - exp(-14.0 * delta))
		legs[i].scale.y = lerpf(legs[i].scale.y, 1.0 - 0.65 * _rest, 1.0 - exp(-6.0 * delta))
	var bounce := 0.0
	if moving:
		bounce = absf(sin(_phase)) * (0.12 if hop else 0.025)
	body_n.position.y = -_leg_h * 0.62 * _rest + bounce
	# cabeza: pastar, mirar, mirar al jugador
	var want_h := 0.0
	if graze and st == S.IDLE:
		want_h = 0.85
	elif moving:
		want_h = sin(_phase * 0.5) * 0.08
	else:
		want_h = sin(Time.get_ticks_msec() * 0.0013 + float(get_instance_id() % 7)) * 0.12
	_hs = lerpf(_hs, want_h, 1.0 - exp(-5.0 * delta))
	head_n.rotation.x = _hs
	if d < 7.0 and st == S.IDLE and not graze:
		var to := player.global_position - global_position
		var rel := wrapf(atan2(-to.x, -to.z) - heading, -PI, PI)
		head_n.rotation.y = lerpf(head_n.rotation.y, clampf(rel, -0.7, 0.7), 1.0 - exp(-5.0 * delta))
	else:
		head_n.rotation.y = lerpf(head_n.rotation.y, 0.0, 1.0 - exp(-4.0 * delta))
