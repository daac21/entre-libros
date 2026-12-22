extends Node3D
## Manos y objeto en primer plano (solo en primera persona). Todo procedural:
## cada herramienta tiene su modelo y su animación; los bloques se ven como cubos con su textura.

const LP := preload("res://scripts/world3d/lowpoly.gd")
const Atlas := preload("res://scripts/world3d/block_atlas.gd")

const GearDB := preload("res://scripts/world3d/gear_db.gd")
const TOOLS := ["pico", "pala", "hacha", "azada", "espada", "arco"]
const TOOL_DUR := {"pico": 0.34, "hacha": 0.36, "pala": 0.40, "mano": 0.26, "place": 0.24, "espada": 0.30, "arco": 0.35}
const SKIN := Color(0.96, 0.80, 0.68)
const SLEEVE := Color(0.62, 0.34, 0.58)
const WOOD := Color(0.50, 0.33, 0.18)
const STONE_C := Color(0.64, 0.66, 0.72)
const DARK_C := Color(0.34, 0.35, 0.40)
const FLOWER_COL := {"flor_rosa": Color(1.0, 0.45, 0.70), "flor_amarilla": Color(1.0, 0.86, 0.2),
	"flor_azul": Color(0.35, 0.55, 1.0), "flor_roja": Color(0.92, 0.18, 0.18)}
# item -> [tile lateral, tile superior]
const CUBES := {
	"tronco": [Atlas.LOG_SIDE, Atlas.LOG_TOP], "tablon": [Atlas.PLANK, Atlas.PLANK], "rampa": [Atlas.PLANK, Atlas.PLANK],
	"piedra": [Atlas.STONE, Atlas.STONE], "tierra": [Atlas.DIRT, Atlas.DIRT], "camino": [Atlas.COBBLE, Atlas.COBBLE],
	"ventana": [Atlas.GLASS, Atlas.GLASS], "cofre": [Atlas.CHEST_SIDE, Atlas.CHEST_TOP], "casa": [Atlas.ROOF, Atlas.ROOF],
	"puente": [Atlas.PLANK, Atlas.BRIDGE_TOP], "cofre_doble": [Atlas.CHEST_SIDE, Atlas.CHEST_TOP], "barril": [Atlas.PLANK, Atlas.LOG_TOP], "caja": [Atlas.CRATE, Atlas.CRATE], "arena": [Atlas.SAND, Atlas.SAND], "grava": [Atlas.GRAVEL, Atlas.GRAVEL], "cama": [Atlas.BLANKET, Atlas.BLANKET], "silla": [Atlas.PLANK, Atlas.PLANK], "estante": [Atlas.SHELF_FRONT, Atlas.PLANK], "carbon": [Atlas.COAL, Atlas.COAL], "cobre": [Atlas.COPPER, Atlas.COPPER],
	"diamante": [Atlas.DIAMOND, Atlas.DIAMOND],
}

var base_held := "mano"
var player: CharacterBody3D
var rig: Node3D

var _r: Node3D
var _l: Node3D
var _slot: Node3D
var _items := {}          # nombre -> {"node": Node3D, "kind": "tool"|"block"}
var _held := ""
var _last_base := ""
var _tmp := ""
var _kind := ""
var _t := 1.0
var _dur := 0.3
var _phase := 0.0
var _walk := 0.0
var _equip := 1.0
var _sway := Vector2.ZERO
var _lyaw := 0.0
var _lpitch := 0.0
var _clock := 0.0

const R_POS := Vector3(0.30, -0.55, 0.15)
const L_POS := Vector3(-0.30, -0.55, 0.15)
const ARM_LEN := 0.62
const BASE_TILT := 0.35


func setup(p: CharacterBody3D, r: Node3D) -> void:
	player = p
	rig = r
	_lyaw = rig.yaw
	_lpitch = rig.pitch
	_r = _make_arm(true)
	_l = _make_arm(false)
	add_child(_r)
	add_child(_l)
	_slot = Node3D.new()
	_slot.position = Vector3(0.0, 0.05, -ARM_LEN)
	_r.add_child(_slot)
	_apply_held("mano")


func _make_arm(right: bool) -> Node3D:
	var n := Node3D.new()
	n.position = R_POS if right else L_POS
	n.rotation = Vector3(BASE_TILT, -0.10 if right else 0.10, 0.0)
	var b := LP.Builder.new(true)
	b.add(LP.box(Vector3(0.14, 0.14, 0.34)), LP.xf(Vector3(0, 0, -0.17)), SLEEVE)
	b.add(LP.box(Vector3(0.11, 0.11, 0.22)), LP.xf(Vector3(0, 0, -0.45)), SKIN)
	b.add(LP.box(Vector3(0.125, 0.125, 0.125)), LP.xf(Vector3(0, 0, -ARM_LEN)), SKIN.darkened(0.06))
	var m := LP.vmat(0.9)
	var mi := LP.mesh_instance(b.build(), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


# ---------------------------------------------------------------- objetos
func swing(kind: String) -> void:
	var ty := GearDB.type_of(kind)
	_kind = ty if ty != "" else kind
	_t = 0.0
	_dur = TOOL_DUR.get(_kind, 0.3)
	_tmp = kind if (_kind in TOOLS) else ""


func _apply_held(name: String) -> void:
	if name == _held:
		return
	_held = name
	for k in _items.keys():
		_items[k]["node"].visible = false
	if name == "mano":
		return
	if not _items.has(name):
		_items[name] = _build_item(name)
		_slot.add_child(_items[name]["node"])
	var it: Dictionary = _items[name]
	it["node"].visible = true
	_slot.rotation_degrees = Vector3(-55, 0, 0) if it["kind"] == "tool" else Vector3(0, 38, 0)


func _build_item(name: String) -> Dictionary:
	var node := Node3D.new()
	if CUBES.has(name):
		var tiles: Array = CUBES[name]
		var hy := 0.075 if name == "puente" else 0.15
		node.add_child(_cube(tiles[0], tiles[1], 0.15, hy, name == "ventana"))
		node.position = Vector3(0, 0.12, -0.02)
		return {"node": node, "kind": "block"}
	var b := LP.Builder.new(true)
	var extra: MeshInstance3D = null
	var ty := name
	var hc := STONE_C
	var ac := DARK_C
	if GearDB.is_gear(name):
		ty = GearDB.type_of(name)
		hc = GearDB.main_color(name)
		ac = GearDB.accent_color(name)
	match ty:
		"pico":
			b.add(LP.box(Vector3(0.05, 0.52, 0.05)), LP.xf(Vector3(0, 0.26, 0)), WOOD)
			b.add(LP.box(Vector3(0.30, 0.06, 0.08)), LP.xf(Vector3(0, 0.53, 0)), hc)
			b.add(LP.box(Vector3(0.13, 0.05, 0.07)), LP.xf(Vector3(0.18, 0.50, 0), Vector3(0, 0, -28)), hc)
			b.add(LP.box(Vector3(0.13, 0.05, 0.07)), LP.xf(Vector3(-0.18, 0.50, 0), Vector3(0, 0, 28)), hc)
			b.add(LP.box(Vector3(0.07, 0.08, 0.09)), LP.xf(Vector3(0, 0.51, 0)), ac)
		"hacha":
			b.add(LP.box(Vector3(0.05, 0.52, 0.05)), LP.xf(Vector3(0, 0.26, 0)), WOOD)
			b.add(LP.box(Vector3(0.07, 0.17, 0.09)), LP.xf(Vector3(0, 0.46, 0)), ac)
			b.add(LP.box(Vector3(0.16, 0.24, 0.035)), LP.xf(Vector3(0.10, 0.47, 0)), hc)
		"azada":
			b.add(LP.box(Vector3(0.045, 0.50, 0.045)), LP.xf(Vector3(0, 0.25, 0)), WOOD)
			b.add(LP.box(Vector3(0.05, 0.05, 0.05)), LP.xf(Vector3(0, 0.50, 0)), ac)
			b.add(LP.box(Vector3(0.15, 0.20, 0.03)), LP.xf(Vector3(0, 0.55, -0.07), Vector3(-35, 0, 0)), hc)
		"regadera":
			b.add(LP.box(Vector3(0.18, 0.15, 0.12)), LP.xf(Vector3(0, 0.10, 0)), Color(0.45, 0.60, 0.72))
			b.add(LP.box(Vector3(0.035, 0.035, 0.16)), LP.xf(Vector3(0.0, 0.18, -0.13), Vector3(-30, 0, 0)), Color(0.40, 0.52, 0.62))
			b.add(LP.box(Vector3(0.03, 0.14, 0.03)), LP.xf(Vector3(0.0, 0.20, 0.07)), Color(0.40, 0.52, 0.62))
		"pala":
			b.add(LP.box(Vector3(0.045, 0.40, 0.045)), LP.xf(Vector3(0, 0.20, 0)), WOOD)
			b.add(LP.box(Vector3(0.13, 0.035, 0.035)), LP.xf(Vector3(0, -0.01, 0)), WOOD)
			b.add(LP.box(Vector3(0.16, 0.24, 0.035)), LP.xf(Vector3(0, 0.50, 0)), hc)
			b.add(LP.box(Vector3(0.05, 0.05, 0.05)), LP.xf(Vector3(0, 0.39, 0)), ac)
		"espada":
			b.add(LP.box(Vector3(0.035, 0.14, 0.035)), LP.xf(Vector3(0, 0.07, 0)), WOOD)
			b.add(LP.sphere(0.035, 6, 3), LP.xf(Vector3(0, -0.005, 0)), ac)
			b.add(LP.box(Vector3(0.17, 0.03, 0.05)), LP.xf(Vector3(0, 0.15, 0)), ac)
			b.add(LP.box(Vector3(0.055, 0.42, 0.014)), LP.xf(Vector3(0, 0.37, 0)), hc)
			b.add(LP.box(Vector3(0.04, 0.04, 0.014)), LP.xf(Vector3(0, 0.595, 0), Vector3(0, 0, 45)), hc.lightened(0.1))
			b.add(LP.box(Vector3(0.012, 0.40, 0.016)), LP.xf(Vector3(0, 0.37, 0)), hc.lightened(0.25))
		"arco":
			b.add(LP.box(Vector3(0.04, 0.12, 0.04)), LP.xf(Vector3(0, 0.30, 0)), ac)
			b.add(LP.box(Vector3(0.035, 0.28, 0.035)), LP.xf(Vector3(0.05, 0.50, 0), Vector3(0, 0, -16)), hc)
			b.add(LP.box(Vector3(0.035, 0.28, 0.035)), LP.xf(Vector3(0.05, 0.10, 0), Vector3(0, 0, 16)), hc)
			b.add(LP.box(Vector3(0.012, 0.66, 0.012)), LP.xf(Vector3(-0.045, 0.30, 0)), Color(0.98, 0.95, 0.9))
		"flecha":
			b.add(LP.box(Vector3(0.015, 0.34, 0.015)), LP.xf(Vector3(0, 0.17, 0)), Color(0.95, 0.88, 0.75))
			b.add(LP.box(Vector3(0.04, 0.06, 0.04)), LP.xf(Vector3(0, 0.36, 0)), Color(1.0, 0.76, 0.86))
			b.add(LP.box(Vector3(0.05, 0.05, 0.012)), LP.xf(Vector3(0, 0.04, 0)), Color(0.74, 0.88, 0.66))
		"antorcha":
			b.add(LP.box(Vector3(0.06, 0.42, 0.06)), LP.xf(Vector3(0, 0.21, 0)), WOOD)
			b.add(LP.box(Vector3(0.09, 0.06, 0.09)), LP.xf(Vector3(0, 0.44, 0)), DARK_C)
			extra = LP.mesh_instance(LP.box(Vector3(0.10, 0.13, 0.10)), LP.emissive(Color(1.0, 0.62, 0.15), 2.2, true), Vector3(0, 0.54, 0))
		"vara":
			b.add(LP.box(Vector3(0.035, 0.42, 0.035)), LP.xf(Vector3(0, 0.21, 0)), WOOD)
		"semilla":
			b.add(LP.sphere(0.06, 8, 4), LP.xf(Vector3(0, 0.08, 0)), Color(0.35, 0.6, 0.22))
		"pigmento":
			b.add(LP.box(Vector3(0.11, 0.11, 0.11)), LP.xf(Vector3(0, 0.08, 0), Vector3(20, 35, 0)), Color(1.0, 0.45, 0.70))
		_:
			if FLOWER_COL.has(name):
				b.add(LP.box(Vector3(0.025, 0.30, 0.025)), LP.xf(Vector3(0, 0.15, 0)), Color(0.28, 0.58, 0.22))
				b.add(LP.sphere(0.075, 8, 4), LP.xf(Vector3(0, 0.34, 0)), FLOWER_COL[name])
				b.add(LP.sphere(0.03, 6, 3), LP.xf(Vector3(0, 0.34, 0.06)), Color(0.98, 0.8, 0.2))
			else:
				b.add(LP.box(Vector3(0.12, 0.12, 0.12)), LP.xf(Vector3(0, 0.08, 0), Vector3(15, 30, 0)), Color(0.7, 0.7, 0.7))
	var mi := LP.mesh_instance(b.build(), LP.vmat(0.85))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	if extra != null:
		extra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(extra)
	return {"node": node, "kind": "tool" if (ty in TOOLS or name in ["antorcha", "vara", "flecha"]) else "block"}


func _cube(side: int, top: int, hx: float, hy: float, cut: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	]
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var sc := Vector3(hx, hy, hx)
	for fi in 6:
		var n: Vector3 = faces[fi][0]
		var u: Vector3 = faces[fi][1]
		var v: Vector3 = faces[fi][2]
		var tile := top if fi == 4 else side
		var sh := 1.0 if fi == 4 else (0.62 if fi == 5 else (0.86 if fi < 2 else 0.78))
		var c := Color(sh, sh, sh, 1.0)
		var ps := []
		var uvs := []
		for k in 4:
			var cs: Vector2 = corners[k]
			ps.append((n * 1.0 + u * cs.x + v * cs.y) * sc)
			uvs.append(Atlas.uv(tile, (cs.x + 1.0) * 0.5, 1.0 - (cs.y + 1.0) * 0.5))
		Atlas.quad(st, ps, n, uvs, [c, c, c, c], false)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Atlas.mat_cut() if cut else Atlas.mat_opaque()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------------------------------------------------------------- animación
static func _sm(x: float) -> float:
	return smoothstep(0.0, 1.0, clampf(x, 0.0, 1.0))


## Devuelve [posición extra, rotación x extra, rotación z extra, rotación x del objeto, ambas manos]
func _pose(kind: String, t: float) -> Array:
	var w := 0.0
	match kind:
		"pico", "hacha", "espada":
			if t < 0.30:
				w = _sm(t / 0.30)
			elif t < 0.55:
				w = 1.0 - 2.2 * _sm((t - 0.30) / 0.25)
			else:
				w = -1.2 * (1.0 - _sm((t - 0.55) / 0.45))
			var zt := -0.035 * w if kind == "hacha" else 0.0
			return [Vector3(0.0, 0.04 * w, 0.06 * w), 0.55 * w, zt * 8.0, -0.45 * w, false]
		"pala", "azada":
			var d := 0.0
			if t < 0.5:
				d = -0.75 * _sm(t / 0.5)
			else:
				var k := (t - 0.5) / 0.5
				d = -0.75 * (1.0 - _sm(k)) + 0.38 * sin(k * PI)
			return [Vector3(0.0, 0.02 * d, -0.07 * sin(t * PI)), d * 0.7, 0.0, -d * 0.9, false]
		"arco":
			var sb := sin(t * PI)
			return [Vector3(0.0, 0.0, -0.08 * sb), -0.10 * sb, 0.0, 0.12 * sb, true]
		"place":
			var s := sin(t * PI)
			return [Vector3(0.0, -0.05 * s, -0.10 * s), -0.28 * s, 0.0, 0.15 * s, true]
	var s2 := sin(t * PI)   # mano: puñetazo
	return [Vector3(0.0, 0.0, -0.16 * s2), 0.22 * s2, 0.0, 0.0, false]


func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_clock += delta
	if base_held != _last_base:
		_last_base = base_held
		_equip = 0.0
	_equip = minf(_equip + delta * 3.6, 1.0)
	_t = minf(_t + delta / _dur, 1.0)
	var swinging := _t < 1.0
	var want := _tmp if (swinging and _tmp != "") else base_held
	_apply_held(want)

	var spd := Vector2(player.velocity.x, player.velocity.z).length()
	var grounded := player.is_on_floor()
	_walk = lerpf(_walk, clampf(spd / 5.8, 0.0, 1.0) if grounded else 0.0, 1.0 - exp(-8.0 * delta))
	if grounded:
		_phase += spd * delta * 1.9

	var ryaw: float = rig.yaw
	var rpitch: float = rig.pitch
	var rate_y: float = angle_difference(_lyaw, ryaw) / maxf(delta, 0.001)
	var rate_p: float = (rpitch - _lpitch) / maxf(delta, 0.001)
	_lyaw = ryaw
	_lpitch = rpitch
	var tgt := Vector2(clampf(rate_y * 0.03, -0.08, 0.08), -clampf(rate_p * 0.03, -0.06, 0.06))
	_sway = _sway.lerp(tgt, 1.0 - exp(-10.0 * delta))

	var off := Vector3(_sway.x, _sway.y, 0.0)
	off.y += sin(_clock * 1.6) * 0.003 - clampf(player.velocity.y * 0.004, -0.04, 0.04)
	off.y -= (1.0 - _sm(_equip)) * 0.45
	var bob := Vector3(sin(_phase) * 0.020, -absf(sin(_phase)) * 0.030, 0.0) * _walk
	var rp := Vector3.ZERO
	var rrx := 0.0
	var rrz := 0.0
	var irx := 0.0
	var both := false
	if swinging:
		var pz := _pose(_kind, _t)
		rp = pz[0]
		rrx = pz[1]
		rrz = pz[2]
		irx = pz[3]
		both = pz[4]
	_r.position = R_POS + off + bob + rp
	_r.rotation = Vector3(BASE_TILT + rrx, -0.10, rrz)
	var lb := Vector3(-sin(_phase) * 0.020, -absf(cos(_phase)) * 0.030, 0.0) * _walk
	_l.position = L_POS + off + lb + (rp if both else Vector3.ZERO)
	_l.rotation = Vector3(BASE_TILT + (rrx if both else 0.0) + sin(_clock * 1.3) * 0.01, 0.10, 0.0)
	if _items.has(_held) and _held != "mano":
		var base_x := -55.0 if _items[_held]["kind"] == "tool" else 0.0
		_slot.rotation_degrees.x = base_x + rad_to_deg(irx) if _items[_held]["kind"] == "tool" else rad_to_deg(irx) * 0.5
