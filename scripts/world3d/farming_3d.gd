extends Node
## Agricultura: azada (arar), regadera (riego), fertilizante, 15 cultivos con 5 etapas de crecimiento y cosecha.
## Los bancales y cultivos son bloques (se guardan con el resto); aquí viven los tiempos de crecimiento y de riego.

const BW := preload("res://scripts/world3d/block_world.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")

const WATER_MAX := 10
const WET_TIME := 240.0

var survival: Node
var blocks: Node3D
var terrain: Node3D
var player: CharacterBody3D
var crops := {}      # Vector3i -> segundos de crecimiento acumulados
var wet := {}        # Vector3i del bancal -> segundos de riego que quedan
var water := 0       # agua en la regadera
var _t := 0.0


func setup(surv: Node, bw: Node3D, ter: Node3D, pl: CharacterBody3D) -> void:
	survival = surv
	blocks = bw
	terrain = ter
	player = pl


func handles(k: String) -> bool:
	return k in ItemDB.FARM_TOOLS or ItemDB.is_seed(k)


func use(k: String, tgt: Dictionary) -> bool:
	match k:
		"azada":
			return _till(tgt)
		"regadera":
			return _water(tgt)
		"fertilizante", "abono":
			return _fertilize(tgt, k)
	if ItemDB.is_seed(k):
		return _plant(k, tgt)
	return false


func _swing(kind: String) -> void:
	if survival.fp != null and survival.fp.active:
		survival.fp.hands.swing(kind)


## Celda del bancal a partir de lo que se apunta (bancal o cultivo). null si no hay.
func _farm_of(tgt: Dictionary) -> Variant:
	if tgt.is_empty() or tgt["type"] != "block":
		return null
	var c: Vector3i = tgt["cell"]
	var id: int = blocks.get_id(c)
	if id == BW.FARM:
		return c
	if id == BW.CROP:
		return c + Vector3i(0, -1, 0)
	return null


func _till(tgt: Dictionary) -> bool:
	if tgt.is_empty():
		return false
	var cell: Vector3i = tgt["place"]
	var ok := false
	if tgt["type"] == "voxel":
		var kind: String = terrain.kind_of(tgt["voxel"])
		ok = kind == "tierra" or kind == "arcilla"
		if ok and not terrain.solid_world(cell + Vector3i(0, -1, 0)):
			ok = false
	else:
		var hc: Vector3i = tgt["cell"]
		ok = blocks.get_id(hc) == BW.DIRT and cell == hc + Vector3i(0, 1, 0)
	if not ok:
		survival._toast("La azada solo ara tierra (apunta al suelo)")
		return false
	if blocks.has_block(cell) or terrain.solid_world(cell):
		survival._toast("Ahí no se puede arar")
		return false
	blocks.set_block(cell, BW.FARM, 0)
	_swing("pala")
	survival._toast("Bancal listo · riégalo y siembra")
	return true


func _near_water() -> bool:
	var pp := player.global_position
	var m := maxf(absf(pp.x), absf(pp.z))
	if pp.y > CabinBuilder.WATER_Y + 1.2:
		return false
	return CabinBuilder.lake_dist(pp.x, pp.z) < 3.5 or WorldGen.river(pp.x, pp.z) > 0.15 or m >= 44.0


func _water(tgt: Dictionary) -> bool:
	var f = _farm_of(tgt)
	if f == null:
		if _near_water():
			water = WATER_MAX
			survival._toast("Regadera llena (%d)" % water)
			_swing("place")
			return true
		survival._toast("Apunta a un bancal · llénala cerca del agua")
		return false
	if water <= 0:
		survival._toast("Regadera vacía: llénala cerca del agua")
		return false
	var fc: Vector3i = f
	water -= 1
	wet[fc] = WET_TIME
	blocks.set_block(fc, BW.FARM, 1)
	_swing("place")
	survival._toast("Regado (%d)" % water)
	return true


func _fertilize(tgt: Dictionary, k: String) -> bool:
	var f = _farm_of(tgt)
	if f == null:
		survival._toast("Apunta a un cultivo")
		return false
	var cc: Vector3i = f
	cc += Vector3i(0, 1, 0)
	if blocks.get_id(cc) != BW.CROP:
		survival._toast("Primero siembra algo")
		return false
	var par: int = blocks.get_param(cc)
	if (par & 128) != 0:
		survival._toast("Ya tiene fertilizante")
		return false
	if ((par >> 4) & 7) >= 4:
		survival._toast("Ya está listo para cosechar")
		return false
	blocks.set_block(cc, BW.CROP, par | 128)
	survival.inv[k] = int(survival.inv.get(k, 0)) - 1
	if int(survival.inv[k]) <= 0:
		survival.inv.erase(k)
	_swing("place")
	survival._toast("Fertilizado: crece al doble y rinde más")
	survival._refresh()
	return true


func _plant(k: String, tgt: Dictionary) -> bool:
	if tgt.is_empty() or tgt["type"] != "block":
		survival._toast("Siembra sobre un bancal (usa la azada)")
		return false
	var hc: Vector3i = tgt["cell"]
	if blocks.get_id(hc) != BW.FARM:
		survival._toast("Siembra sobre un bancal (usa la azada)")
		return false
	var cell := hc + Vector3i(0, 1, 0)
	if blocks.has_block(cell):
		survival._toast("Ya hay algo plantado")
		return false
	var crop := ItemDB.seed_crop(k)
	var idx := ItemDB.CROP_IDS.find(crop)
	if idx < 0:
		return false
	blocks.set_block(cell, BW.CROP, idx)
	crops[cell] = 0.0
	survival.inv[k] = int(survival.inv.get(k, 0)) - 1
	if int(survival.inv[k]) <= 0:
		survival.inv.erase(k)
	_swing("place")
	survival._toast("Sembrado: " + ItemDB.item_name(crop))
	survival._refresh()
	return true


## Toque sobre un cultivo: si está maduro se cosecha. Devuelve true si cosechó.
func tap_crop(c: Vector3i) -> bool:
	var par: int = blocks.get_param(c)
	if ((par >> 4) & 7) < 4:
		return false
	harvest(c)
	return true


func harvest(c: Vector3i) -> void:
	var par: int = blocks.get_param(c)
	var idx := par & 15
	var crop: String = ItemDB.CROP_IDS[mini(idx, ItemDB.CROP_IDS.size() - 1)]
	var info: Array = ItemDB.CROPS[crop]
	var ctr := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	var n := 2 + (1 if (par & 128) != 0 else 0)
	for i in n:
		survival._spawn_drop(crop, ctr + Vector3(randf_range(-0.2, 0.2), 0.1 * float(i), randf_range(-0.2, 0.2)))
	for i in 1 + randi() % 2:
		survival._spawn_drop("semilla_" + crop, ctr + Vector3(0.1, 0.3, 0.0))
	survival._burst(ctr, info[3])
	if bool(info[5]):
		var total: float = float(info[2])
		blocks.set_block(c, BW.CROP, idx | (2 << 4))
		crops[c] = total * 0.5
	else:
		blocks.remove_block(c)
		crops.erase(c)
	_swing("pala")
	survival._toast("Cosecha: " + ItemDB.item_name(crop))


## Se rompe un cultivo con el golpe: maduro se cosecha; si no, solo recuperas una semilla a veces.
func break_crop(c: Vector3i) -> void:
	var par: int = blocks.get_param(c)
	if ((par >> 4) & 7) >= 4:
		harvest(c)
		return
	var crop: String = ItemDB.CROP_IDS[mini(par & 15, ItemDB.CROP_IDS.size() - 1)]
	blocks.remove_block(c)
	crops.erase(c)
	if randf() < 0.5:
		survival._spawn_drop("semilla_" + crop, Vector3(c) + Vector3(0.5, 0.4, 0.5))


## Al romper el bancal se pierde lo plantado encima.
func on_farm_removed(c: Vector3i) -> void:
	var up := c + Vector3i(0, 1, 0)
	if blocks.get_id(up) == BW.CROP:
		blocks.remove_block(up, false)
	crops.erase(up)
	wet.erase(c)


func _process(delta: float) -> void:
	_t += delta
	if _t < 3.0:
		return
	var dt := _t
	_t = 0.0
	_step(dt)


func _step(dt: float) -> void:
	var changed := false
	for k in wet.keys():
		var fc: Vector3i = k
		wet[fc] = float(wet[fc]) - dt
		if float(wet[fc]) <= 0.0:
			wet.erase(fc)
			if blocks.get_id(fc) == BW.FARM:
				blocks.set_block(fc, BW.FARM, 0, false)
				changed = true
	for k in crops.keys():
		var c: Vector3i = k
		if blocks.get_id(c) != BW.CROP:
			crops.erase(c)
			continue
		if not wet.has(c + Vector3i(0, -1, 0)):
			continue
		var par: int = blocks.get_param(c)
		var stage := (par >> 4) & 7
		if stage >= 4:
			continue
		var crop: String = ItemDB.CROP_IDS[mini(par & 15, ItemDB.CROP_IDS.size() - 1)]
		var total: float = float(ItemDB.CROPS[crop][2])
		var rate := 2.0 if (par & 128) != 0 else 1.0
		crops[c] = float(crops[c]) + dt * rate
		var ns := mini(4, int(float(crops[c]) / (total / 4.0)))
		if ns != stage:
			blocks.set_block(c, BW.CROP, (par & 0x8F) | (ns << 4), false)
			changed = true
	if changed:
		blocks.flush()


# ---------------------------------------------------------------- guardado
func export() -> Dictionary:
	var cl: Array = []
	for k in crops.keys():
		var c: Vector3i = k
		cl.append([c.x, c.y, c.z, float(crops[c])])
	var wl: Array = []
	for k in wet.keys():
		var c2: Vector3i = k
		wl.append([c2.x, c2.y, c2.z, float(wet[c2])])
	return {"crops": cl, "wet": wl, "water": water}


func import_data(d: Dictionary) -> void:
	crops.clear()
	wet.clear()
	for r in d.get("crops", []):
		crops[Vector3i(int(r[0]), int(r[1]), int(r[2]))] = float(r[3])
	for r in d.get("wet", []):
		wet[Vector3i(int(r[0]), int(r[1]), int(r[2]))] = float(r[3])
	water = int(d.get("water", 0))
