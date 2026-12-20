extends Node
## Conservación de comida: se echa a perder con el tiempo; el refrigerador y el congelador lo frenan.

const BW := preload("res://scripts/world3d/block_world.gd")
const K := preload("res://scripts/world3d/kitchen_db.gd")

var survival: Node
var blocks: Node3D
var _t := 0.0


func setup(surv: Node, bw: Node3D) -> void:
	survival = surv
	blocks = bw


func _process(delta: float) -> void:
	_t += delta
	if _t < K.SPOIL_TICK:
		return
	_t = 0.0
	var lost := 0
	lost += _spoil(survival.inv, K.FACTOR_INV)
	for cell in survival.chests.keys():
		var id: int = blocks.get_id(cell)
		var f := K.FACTOR_CHEST
		if id == BW.FRIDGE:
			f = K.FACTOR_FRIDGE
		elif id == BW.FREEZER:
			f = K.FACTOR_FREEZER
		_spoil(survival.chests[cell], f)
	if lost > 0:
		survival._toast("Se echó a perder comida de tu inventario")
		survival._refresh()


## Estropea unidades al azar según la vida de cada comida. Devuelve cuántas se perdieron.
func _spoil(store: Dictionary, factor: float) -> int:
	var total := 0
	for k in store.keys():
		var life: float = float(K.LIFE.get(k, 0.0))
		if life <= 0.0:
			continue
		var qty := int(store[k])
		var e := float(qty) * K.SPOIL_TICK / life * factor
		var n := int(e)
		if randf() < e - float(n):
			n += 1
		n = mini(n, qty)
		if n <= 0:
			continue
		store[k] = qty - n
		if int(store[k]) <= 0:
			store.erase(k)
		store["comida_podrida"] = int(store.get("comida_podrida", 0)) + n
		total += n
	return total
