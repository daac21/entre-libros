extends Node
## Modo PROBAR JUEGO: detecta TODOS los objetos del registro (ItemDB + GearDB), los reparte en cofres
## por categoría, entrega el equipo, desbloquea recetas y NO toca la partida real:
## el estado real se guarda al entrar, se restaura al salir y el autoguardado queda suspendido.

const ItemDB := preload("res://scripts/world3d/item_db.gd")
const GearDB := preload("res://scripts/world3d/gear_db.gd")
const BW := preload("res://scripts/world3d/block_world.gd")
const PER_CHEST := 27

var s: Node
var active := false
var _snap := {}
var _cells: Array = []
var _labels: Array = []


func setup(surv: Node) -> void:
	s = surv


func toggle() -> void:
	if active:
		_exit()
	else:
		_enter()


## Categorías -> lista de ids de objetos (sin equipo: el equipo va directo a Equipo).
func catalog() -> Dictionary:
	var out := {}
	for id in ItemDB.ids():
		var sid: String = str(id)
		if GearDB.is_gear(sid):
			continue
		var c: String = ItemDB.cat(sid)
		if not out.has(c):
			out[c] = []
		out[c].append(sid)
	for c in out.keys():
		out[c].sort()
	return out


func _enter() -> void:
	_snap = {
		"inv": s.inv.duplicate(true), "tools": s.tools.duplicate(true), "dur": s.dur.duplicate(true),
		"equipped": s.equipped.duplicate(true), "unlocked": s.unlocked.duplicate(true),
		"chests": s.chests.duplicate(true), "sel": s.sel,
		"slots": s.invui.export() if s.invui else {},
	}
	active = true
	s.test_mode = true
	# equipo completo
	for id in GearDB.ids():
		s.tools[id] = true
		s.dur[id] = GearDB.max_dur(id)
	# todas las recetas
	for r in s.RECIPES:
		s.unlocked[r["id"]] = true
	_place_chests()
	if s.invui:
		s.invui.sync()
	s._refresh()
	s._toast("MODO PRUEBAS · tu partida real no se toca")


func _place_chests() -> void:
	var pp: Vector3 = s.player.global_position
	var f: Vector3 = s._facing()
	var side := Vector3(-f.z, 0, f.x)
	var base := pp + f * 4.0
	var n := 0
	var cat := catalog()
	var names := cat.keys()
	names.sort()
	for cname in names:
		var ids: Array = cat[cname]
		var parts := int(ceil(float(ids.size()) / float(PER_CHEST)))
		for p in parts:
			var w := base + side * (float(n) * 1.5 - 6.0)
			var c := Vector3i(floori(w.x), 0, floori(w.z))
			c.y = s.terrain.column_top(c.x, c.z)
			var store := {}
			for i in range(p * PER_CHEST, mini(ids.size(), (p + 1) * PER_CHEST)):
				store[ids[i]] = 64
			s.blocks.set_block(c, BW.CHEST, 0)
			s.chests[c] = store
			_cells.append(c)
			var lb := Label3D.new()
			lb.text = "%s %d/%d" % [cname, p + 1, parts] if parts > 1 else str(cname)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.pixel_size = 0.008
			lb.font_size = 48
			lb.outline_size = 12
			lb.no_depth_test = true
			lb.position = Vector3(float(c.x) + 0.5, float(c.y) + 1.6, float(c.z) + 0.5)
			s.level.add_child(lb)
			_labels.append(lb)
			n += 1


func _exit() -> void:
	for c in _cells:
		if s.blocks.has_block(c):
			s.blocks.remove_block(c)
		s.chests.erase(c)
	_cells.clear()
	for lb in _labels:
		if is_instance_valid(lb):
			lb.queue_free()
	_labels.clear()
	s.inv = _snap["inv"]
	s.tools = _snap["tools"]
	s.dur = _snap["dur"]
	s.equipped = _snap["equipped"]
	s.unlocked = _snap["unlocked"]
	s.chests = _snap["chests"]
	s.sel = _snap["sel"]
	if s.invui:
		s.invui.import_data(_snap["slots"])
		s.invui.sync()
	_snap = {}
	active = false
	s.test_mode = false
	s._refresh()
	s._toast("Saliste del modo pruebas · partida real restaurada")
