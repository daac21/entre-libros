extends Node
## Guardado local del modo 3D (user://entre_paginas_3d.json):
## bloques puestos/quitados (árboles incluidos), tierra excavada, cofres, inventario,
## herramientas, hora del día, posición de Juli y de Candy.
## Se guarda solo cada 30 s, al pausar/cerrar la app y al salir de la escena.

const PATH := "user://entre_paginas_3d.json"
const VERSION := 1

var level: Node3D
var terrain: Node3D
var blocks: Node3D
var survival: Node
var daynight: Node
var _t := 0.0
var _ready_to_save := false


func setup(lvl: Node3D, ter: Node3D, bw: Node3D, surv: Node, dn: Node) -> void:
	level = lvl
	terrain = ter
	blocks = bw
	survival = surv
	daynight = dn
	load_game()
	_ready_to_save = true


static func erase() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _process(delta: float) -> void:
	_t += delta
	if _t >= 30.0:
		_t = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


func _exit_tree() -> void:
	save_game()


func _v3(r: Array) -> Vector3i:
	return Vector3i(int(r[0]), int(r[1]), int(r[2]))


# ---------------------------------------------------------------- guardar
func save_game() -> void:
	if not _ready_to_save or not is_instance_valid(blocks) or not is_instance_valid(level):
		return
	if survival != null and survival.get("test_mode") == true:
		return   # modo pruebas: nunca se guarda
	var add: Array = []
	var rem: Array = []
	for k in blocks.blocks.keys():
		var v: int = blocks.blocks[k]
		if blocks.base.get(k, -1) != v:
			add.append([k.x, k.y, k.z, v])
	for k in blocks.base.keys():
		if not blocks.blocks.has(k):
			rem.append([k.x, k.y, k.z])
	for k in blocks.pending_rem.keys():
		if not blocks.base.has(k):
			rem.append([k.x, k.y, k.z])
	var dug: Array = []
	for k in terrain.dug.keys():
		dug.append([k.x, k.y, k.z])
	var ch := []
	for k in survival.chests.keys():
		ch.append({"p": [k.x, k.y, k.z], "items": survival.chests[k]})
	var dl: Array = []
	for dd in survival.drops:
		if is_instance_valid(dd["node"]) and dl.size() < 150:
			var dp: Vector3 = dd["node"].global_position
			dl.append([str(dd["kind"]), dp.x, dp.y, dp.z])
	var pp: Vector3 = level.player.global_position
	var data := {
		"version": VERSION,
		"add": add, "rem": rem, "dug": dug, "chests": ch, "boxes": survival.carried_boxes, "water": survival.physics.export(), "drops": dl, "extras": survival.extras.export(),
		"inv": survival.inv, "tools": survival.tools, "sel": survival.sel,
		"time": daynight.t if daynight else 0.12,
		"hunger": survival.hunger.value if survival.hunger else 100.0,
		"xp": [survival.xp_points, survival.xp_level],
		"season": survival.weather.export() if survival.weather else {},
		"farm": survival.farming.export() if survival.farming else {},
		"cook": survival.cooking.export() if survival.cooking else {},
		"slots": survival.invui.export() if survival.invui else {},
		"dur": survival.dur, "equipped": survival.equipped,
		"health": survival.health.value if survival.health else 20.0,
		"fauna": survival.fauna.export() if survival.fauna else [],
		"unlocked": survival.unlocked.keys(),
		"player": [pp.x, pp.y, pp.z],
	}
	var c = level.get("candy")
	if c != null:
		var cp: Vector3 = c.global_position
		data["candy"] = {"p": [cp.x, cp.y, cp.z], "stay": c.stay}
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(PATH))


# ---------------------------------------------------------------- cargar
func load_game() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != VERSION:
		return
	blocks.silent = true
	for r in data.get("rem", []):
		var rc := _v3(r)
		if blocks.base.has(rc):
			blocks.remove_block(rc, false)
		else:
			blocks.pending_rem[rc] = true
	for a in data.get("add", []):
		var raw := int(a[3])
		blocks.set_block(_v3(a), raw & 0xff, raw >> 8, false)
	blocks.flush()
	blocks.silent = false
	terrain.load_dug(data.get("dug", []))
	survival.chests.clear()
	for c in data.get("chests", []):
		var items := {}
		for k in c["items"].keys():
			items[k] = int(c["items"][k])
		survival.chests[_v3(c["p"])] = items
	survival.physics.import_data(data.get("water", []))
	survival.extras.import_data(data.get("extras", []))
	for dd in survival.drops:
		if is_instance_valid(dd["node"]):
			dd["node"].queue_free()
	survival.drops.clear()
	for dr in data.get("drops", []):
		survival._spawn_drop(str(dr[0]), Vector3(float(dr[1]), float(dr[2]), float(dr[3])), true)
	survival.carried_boxes.clear()
	for bx in data.get("boxes", []):
		var bi := {}
		for k in bx.keys():
			bi[k] = int(bx[k])
		survival.carried_boxes.append(bi)
	survival.inv.clear()
	for k in data.get("inv", {}).keys():
		survival.inv[k] = int(data["inv"][k])
	for k in data.get("tools", {}).keys():
		survival.tools[k] = bool(data["tools"][k])
	survival.sel = str(data.get("sel", ""))
	survival.unlocked.clear()
	for u in data.get("unlocked", []):
		survival.unlocked[str(u)] = true
	if survival.weather:
		survival.weather.import_data(data.get("season", {}))
	var xd: Array = data.get("xp", [0.0, 1])
	survival.xp_points = float(xd[0])
	survival.xp_level = int(xd[1])
	if survival.hunger:
		survival.hunger.set_value(float(data.get("hunger", 100.0)))
	if survival.farming:
		survival.farming.import_data(data.get("farm", {}))
	survival.dur.clear()
	for k in data.get("dur", {}).keys():
		survival.dur[k] = float(data["dur"][k])
	survival.equipped.clear()
	for k in data.get("equipped", {}).keys():
		survival.equipped[k] = str(data["equipped"][k])
	survival._update_armor_visual()
	if survival.health:
		survival.health.set_value(float(data.get("health", 20.0)))
	if survival.invui:
		survival.invui.import_data(data.get("slots", {}))
	if survival.cooking:
		survival.cooking.import_data(data.get("cook", {}))
	if survival.fauna and data.has("fauna"):
		survival.fauna.import_data(data.get("fauna", []))
	survival._refresh()
	if daynight:
		daynight.t = float(data.get("time", 0.12))
	var pl: Array = data.get("player", [])
	if pl.size() == 3:
		terrain.ensure_around(Vector3(pl[0], pl[1], pl[2]), 1)
		level.player.global_position = Vector3(pl[0], pl[1] + 0.3, pl[2])
		level.player.velocity = Vector3.ZERO
	var cd = data.get("candy", null)
	var cn = level.get("candy")
	if cd != null and cn != null:
		cn.global_position = Vector3(cd["p"][0], cd["p"][1] + 0.3, cd["p"][2])
		cn.set_stay(bool(cd.get("stay", false)))
		if survival.candy_btn:
			survival.candy_btn.text = "Candy: Quieta" if cn.stay else "Candy: Ven"
