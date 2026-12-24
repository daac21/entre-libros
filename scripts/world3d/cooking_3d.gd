extends Node
## Minijuegos de cocina: cada paso es una actividad visual en pantalla completa
## (cortar deslizando, pelar, lavar frotando, batir en círculos, amasar al ritmo, sartén, horno, emplatar).
## La calidad final (0-100) sale del promedio de los pasos y decide cuántos platos salen.

const Kitchen := preload("res://scripts/world3d/kitchen_db.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")
const Stage := preload("res://scripts/world3d/kitchen_stage_3d.gd")

# paso -> [actividad, n, tiempo]
const KINDS := {
	"lavar": ["scrub", 0, 8.0], "pelar": ["peel", 0, 10.0], "cortar": ["cut", 5, 12.0],
	"mezclar": ["stir", 4, 9.0], "batir": ["stir", 6, 9.0], "amasar": ["knead", 4, 0.0],
	"temperatura": ["heat", 0, 7.0], "voltear": ["flip", 3, 0.0], "tiempo": ["done", 0, 6.5],
	"hornear": ["done", 0, 9.0], "emplatar": ["plate", 0, 14.0],
}
const HINTS := {
	"lavar": "Frota con el dedo sobre las manchas hasta limpiar todo",
	"pelar": "Desliza el dedo de lado a lado sobre cada franja para pelarla",
	"cortar": "Desliza el dedo de arriba abajo sobre el alimento para cortarlo en partes parejas",
	"mezclar": "Dibuja círculos con el dedo alrededor del tazón",
	"batir": "Dibuja círculos rápidos alrededor del tazón",
	"amasar": "Toca cuando el aro llegue al borde de la masa",
	"temperatura": "Mantén presionado para subir el fuego y suelta para bajar: quédate en la zona verde",
	"voltear": "Toca la sartén cuando el aro esté verde para voltear",
	"tiempo": "Mira cómo se dora y toca ¡SACAR! en su punto, antes de que se queme",
	"hornear": "Mira cómo se dora en el horno y toca ¡SACAR! en su punto",
	"emplatar": "Arrastra los ingredientes al plato en orden: 1, 2, 3...",
}

var survival: Node
var layer: CanvasLayer
var root: Control
var stage: Control
var title_l: Label
var prog_l: Label
var hint_l: Label
var fb_l: Label
var cancel_btn: Button
var accept_btn: Button

# Progreso de cocina (se guarda)
var xp: float = 0.0
var best := {}
var made := {}

# Estado de la receta en curso
var running := false
var recipe := {}
var station := ""
var idx := 0
var scores: Array = []
var step := {}
var mode := 0          # 0 jugando · 1 pausa entre pasos · 2 resultado
var pause := 0.0


func _lbl(fs: int, outline: bool = true) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	l.add_theme_constant_override("outline_size", 8)
	return l


func setup(surv: Node) -> void:
	survival = surv
	layer = CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	layer.add_child(root)
	stage = Stage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.finished.connect(_on_stage_done)
	root.add_child(stage)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	vb.offset_top = 10
	vb.offset_left = 150
	vb.offset_right = -150
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	root.add_child(vb)
	title_l = _lbl(30)
	vb.add_child(title_l)
	prog_l = _lbl(20)
	vb.add_child(prog_l)
	hint_l = _lbl(20)
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hint_l)
	fb_l = _lbl(26)
	fb_l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	fb_l.offset_top = -120
	fb_l.offset_bottom = -70
	root.add_child(fb_l)
	cancel_btn = Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.add_theme_font_size_override("font_size", 20)
	cancel_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cancel_btn.offset_left = -140
	cancel_btn.offset_right = -12
	cancel_btn.offset_top = 12
	cancel_btn.offset_bottom = 60
	cancel_btn.pressed.connect(_cancel)
	root.add_child(cancel_btn)
	accept_btn = Button.new()
	accept_btn.text = "Aceptar"
	accept_btn.focus_mode = Control.FOCUS_NONE
	accept_btn.add_theme_font_size_override("font_size", 28)
	accept_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	accept_btn.offset_left = -110
	accept_btn.offset_right = 110
	accept_btn.offset_top = -80
	accept_btn.offset_bottom = -16
	accept_btn.visible = false
	accept_btn.pressed.connect(_accept)
	root.add_child(accept_btn)


func level() -> int:
	var l := 0
	for i in range(Kitchen.LEVEL_XP.size()):
		if xp >= float(Kitchen.LEVEL_XP[i]):
			l = i
	return l


func level_name() -> String:
	return str(Kitchen.LEVEL_NAMES[level()])


func _mult() -> float:
	return float(Kitchen.LEVEL_MULT[level()])


func xp_to_next() -> float:
	var l := level()
	if l >= Kitchen.LEVEL_XP.size() - 1:
		return 0.0
	return float(Kitchen.LEVEL_XP[l + 1]) - xp


func best_of(id: String) -> int:
	return int(best.get(id, 0))


# ───────────────────────── flujo de la receta ─────────────────────────

func start(r: Dictionary, kind: String) -> void:
	if running:
		return
	recipe = r
	station = kind
	idx = 0
	scores = []
	running = true
	survival.station_panel.visible = false
	root.visible = true
	cancel_btn.visible = true
	accept_btn.visible = false
	title_l.text = survival._iname(str(r["id"]))
	_show_step()


func _show_step() -> void:
	mode = 0
	fb_l.text = ""
	var names: Array = recipe["steps"]
	var sid: String = str(names[idx])
	step = Kitchen.STEPS[sid]
	var spec: Array = KINDS.get(sid, ["done", 0, 6.0])
	prog_l.text = "Paso %d de %d — %s" % [idx + 1, names.size(), str(step["title"])]
	hint_l.text = str(HINTS.get(sid, step["hint"]))
	var ings: Array = []
	for key in recipe["need"].keys():
		ings.append(str(key))
	var tm: float = float(spec[2])
	if str(spec[0]) == "heat":
		tm = float(step["dur"])
	stage.begin(str(spec[0]), ings, station, _mult(), level(), int(spec[1]), tm)
	if str(spec[0]) == "heat":
		stage.set_band(float(step["lo"]), float(step["hi"]), float(step["raise"]), float(step["fall"]))


func _process(delta: float) -> void:
	if not running:
		return
	if mode == 0:
		if stage.status != "":
			var base := prog_l.text.get_slice("  ·", 0)
			prog_l.text = base + "  ·  " + stage.status
	elif mode == 1:
		pause -= delta
		if pause <= 0.0:
			_advance()


func _rating(sc: float) -> String:
	if sc >= 0.9:
		return "¡Perfecto!"
	if sc >= 0.7:
		return "Bien"
	if sc >= 0.4:
		return "Regular"
	return "Mal"


func _on_stage_done(score: float) -> void:
	if mode != 0:
		return
	var sc: float = clampf(score, 0.0, 1.0)
	scores.append(sc)
	fb_l.text = "%s  (%d%%)" % [_rating(sc), int(round(sc * 100.0))]
	mode = 1
	pause = 1.1


func _advance() -> void:
	idx += 1
	var names: Array = recipe["steps"]
	if idx >= names.size():
		_finish()
	else:
		_show_step()


# ───────────────────────── resultado ─────────────────────────

func _finish() -> void:
	mode = 2
	cancel_btn.visible = false
	var tot := 0.0
	for x in scores:
		tot += float(x)
	var q: float = tot / float(maxi(1, scores.size())) * 100.0
	var qi: int = int(round(q))
	var rid: String = str(recipe["id"])
	var out_id: String = rid
	var cnt := 1
	if qi < 30:
		out_id = "comida_quemada"
	elif qi >= 95:
		cnt = 3
	elif qi >= 85:
		cnt = 2
	var inv: Dictionary = survival.inv
	var need: Dictionary = recipe["need"]
	for key in need.keys():
		inv[key] = int(inv.get(key, 0)) - int(need[key])
		if int(inv[key]) <= 0:
			inv.erase(key)
	inv[out_id] = int(inv.get(out_id, 0)) + cnt
	var old_level := level()
	var gain: float = 3.0 if qi < 30 else 10.0 + q * 0.2
	xp += gain
	if qi > best_of(rid) and qi >= 30:
		best[rid] = qi
	if qi >= 30:
		made[rid] = int(made.get(rid, 0)) + 1
	var stars := "★★★" if qi >= 95 else ("★★☆" if qi >= 85 else ("★☆☆" if qi >= 30 else "☆☆☆"))
	title_l.text = "%s  %s" % [survival._iname(out_id), stars]
	prog_l.text = "Calidad: %d / 100" % qi
	if qi < 30:
		hint_l.text = "Se quemó todo. Se perdieron los ingredientes. Inténtalo otra vez."
	else:
		hint_l.text = "Obtuviste %d × %s.  +%d de experiencia." % [cnt, survival._iname(out_id), int(gain)]
	var extra := ""
	if level() > old_level:
		extra = "¡Subiste a %s!" % level_name()
	elif xp_to_next() > 0.0:
		extra = "%s — faltan %d xp para el siguiente nivel" % [level_name(), int(ceil(xp_to_next()))]
	else:
		extra = level_name() + " (máximo)"
	fb_l.text = extra
	accept_btn.visible = true
	stage.show_result(out_id, cnt, qi)
	survival._refresh()


func _accept() -> void:
	_close()


func _cancel() -> void:
	if mode == 2:
		return
	survival._toast("Cancelaste la receta")
	_close()


func _close() -> void:
	running = false
	mode = 0
	root.visible = false
	if survival.station_open:
		survival.station_panel.visible = true
		survival._refresh_station()
	survival._refresh()


func _accept() -> void:
	_close()


func _cancel() -> void:
	if mode == 2:
		return
	survival._toast("Cancelaste la receta")
	_close()


func _close() -> void:
	running = false
	mode = 0
	stage.active = false
	accept_btn.visible = false
	root.visible = false
	if survival.station_open:
		survival.station_panel.visible = true
		survival._refresh_station()
	survival._refresh()


func export() -> Dictionary:
	return {"xp": xp, "best": best, "made": made}


func import_data(d: Dictionary) -> void:
	xp = float(d.get("xp", 0.0))
	var b = d.get("best", {})
	var m = d.get("made", {})
	best = b if b is Dictionary else {}
	made = m if m is Dictionary else {}
