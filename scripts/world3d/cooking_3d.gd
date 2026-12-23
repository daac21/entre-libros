extends Node
## Minijuegos de cocina: cada receta es una cadena de pasos (lavar, pelar, cortar...).
## La calidad final (0-100) sale del promedio de los pasos y decide cuántos platos salen.

const Kitchen := preload("res://scripts/world3d/kitchen_db.gd")
const ItemDB := preload("res://scripts/world3d/item_db.gd")
const BAR_W := 560.0
const BAR_H := 44.0

var survival: Node
var layer: CanvasLayer
var root: Control
var title_l: Label
var prog_l: Label
var hint_l: Label
var fb_l: Label
var area: Control
var cancel_btn: Button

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

# Estado del paso en curso
var k := ""
var s_t := 0.0
var s_limit := 0.0
var s_n := 0
var s_round := 0
var zc := 0.5
var zw := 0.2
var m_scores: Array = []
var v := 0.0
var inband := 0.0
var band_lo := 0.0
var band_hi := 0.0
var holding := false
var count := 0
var expect := 0
var pen := 0.0
var seq_next := 1
var seq_btns: Array = []
var alt_btns: Array = []
var bar_zone: ColorRect
var bar_mark: ColorRect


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
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	if survival.get("invui") != null:
		panel.theme = survival.invui.theme
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -250
	panel.offset_bottom = 250
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	title_l = Label.new()
	title_l.add_theme_font_size_override("font_size", 28)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title_l)
	prog_l = Label.new()
	prog_l.add_theme_font_size_override("font_size", 18)
	prog_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(prog_l)
	hint_l = Label.new()
	hint_l.add_theme_font_size_override("font_size", 19)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_l.custom_minimum_size = Vector2(620, 0)
	vb.add_child(hint_l)
	area = Control.new()
	area.custom_minimum_size = Vector2(620, 210)
	vb.add_child(area)
	fb_l = Label.new()
	fb_l.add_theme_font_size_override("font_size", 26)
	fb_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fb_l.custom_minimum_size = Vector2(0, 36)
	vb.add_child(fb_l)
	cancel_btn = Button.new()
	cancel_btn.text = "Cancelar receta"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.add_theme_font_size_override("font_size", 18)
	cancel_btn.pressed.connect(_cancel)
	vb.add_child(cancel_btn)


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
	title_l.text = survival._iname(str(r["id"]))
	_show_step()


func _clear_area() -> void:
	for c in area.get_children():
		c.queue_free()
	seq_btns.clear()
	alt_btns.clear()
	bar_zone = null
	bar_mark = null


func _btn(text: String, pos: Vector2, sz: Vector2, fs: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	area.add_child(b)
	return b


func _make_bar(y: float) -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.17, 0.14)
	bg.position = Vector2(30, y)
	bg.size = Vector2(BAR_W, BAR_H)
	area.add_child(bg)
	bar_zone = ColorRect.new()
	bar_zone.color = Color(0.3, 0.75, 0.35, 0.92)
	bg.add_child(bar_zone)
	bar_mark = ColorRect.new()
	bar_mark.color = Color(1, 1, 1)
	bar_mark.size = Vector2(10, BAR_H + 10)
	bg.add_child(bar_mark)
	_set_zone(zc, zw)
	_set_mark(0.0)


func _set_zone(c: float, w: float) -> void:
	if bar_zone == null:
		return
	bar_zone.position = Vector2((c - w * 0.5) * BAR_W, 0)
	bar_zone.size = Vector2(w * BAR_W, BAR_H)


func _set_mark(m: float) -> void:
	if bar_mark == null:
		return
	bar_mark.position = Vector2(clampf(m, 0.0, 1.0) * BAR_W - 5.0, -5.0)


func _show_step() -> void:
	mode = 0
	_clear_area()
	fb_l.text = ""
	var names: Array = recipe["steps"]
	var sid: String = str(names[idx])
	step = Kitchen.STEPS[sid]
	k = str(step["kind"])
	s_t = 0.0
	s_round = 0
	m_scores = []
	holding = false
	count = 0
	pen = 0.0
	inband = 0.0
	prog_l.text = "Paso %d de %d — %s" % [idx + 1, names.size(), str(step["title"])]
	hint_l.text = str(step["hint"])
	var mult := _mult()
	match k:
		"marcador":
			s_n = int(step["n"])
			_new_zone(float(step["zone"]) * mult)
			_make_bar(30)
			var b := _btn(str(step["btn"]), Vector2(200, 110), Vector2(220, 84), 28)
			b.button_down.connect(_on_mark)
		"medidor":
			var lo: float = float(step["lo"])
			var hi: float = float(step["hi"])
			var c: float = (lo + hi) * 0.5
			var h: float = (hi - lo) * 0.5 * mult
			band_lo = c - h
			band_hi = c + h
			zc = c
			zw = h * 2.0
			s_limit = float(step["dur"])
			if str(step["mode"]) == "hold":
				v = 0.15
			else:
				v = c
			_make_bar(30)
			var b2 := _btn(str(step["btn"]), Vector2(200, 110), Vector2(220, 84), 28)
			if str(step["mode"]) == "hold":
				b2.button_down.connect(func(): holding = true)
				b2.button_up.connect(func(): holding = false)
			else:
				b2.button_down.connect(_on_beat)
		"toques":
			s_n = int(step["n"])
			s_limit = float(step["time"]) * mult
			var b3 := _btn(str(step["btn"]), Vector2(190, 60), Vector2(240, 110), 30)
			b3.button_down.connect(_on_rub)
		"alterna":
			s_n = int(step["n"])
			s_limit = float(step["time"]) * mult
			expect = 0
			var bl := _btn("<", Vector2(70, 50), Vector2(210, 110), 44)
			var br := _btn(">", Vector2(340, 50), Vector2(210, 110), 44)
			bl.button_down.connect(_on_alt.bind(0))
			br.button_down.connect(_on_alt.bind(1))
			alt_btns = [bl, br]
			_update_alt()
		"secuencia":
			s_n = int(step["n"]) + level()
			s_limit = float(step["time"]) * mult + float(level())
			seq_next = 1
			_build_seq()
	_update_progress()


func _new_zone(width: float) -> void:
	zw = width
	zc = randf_range(width * 0.5 + 0.06, 1.0 - width * 0.5 - 0.06)
	_set_zone(zc, zw)


func _spd() -> float:
	return float(step["speed"]) * (1.0 + 0.12 * float(s_round))


func _update_progress() -> void:
	match k:
		"toques", "alterna":
			prog_l.text = prog_l.text.get_slice("  ·", 0) + "  ·  %d/%d  ·  %.0f s" % [count, s_n, maxf(0.0, s_limit - s_t)]
		"medidor":
			prog_l.text = prog_l.text.get_slice("  ·", 0) + "  ·  %.0f s" % maxf(0.0, s_limit - s_t)
		"secuencia":
			prog_l.text = prog_l.text.get_slice("  ·", 0) + "  ·  %.0f s" % maxf(0.0, s_limit - s_t)
		"marcador":
			prog_l.text = prog_l.text.get_slice("  ·", 0) + "  ·  %d/%d" % [s_round, s_n]


func _process(delta: float) -> void:
	if not running:
		return
	if mode == 1:
		pause -= delta
		if pause <= 0.0:
			_advance()
		return
	if mode != 0:
		return
	s_t += delta
	match k:
		"marcador":
			_set_mark(pingpong(s_t * _spd(), 1.0))
		"medidor":
			if str(step["mode"]) == "hold":
				if holding:
					v += float(step["raise"]) * delta
				else:
					v -= float(step["fall"]) * delta
			else:
				v -= float(step["fall"]) * delta
			v = clampf(v, 0.0, 1.0)
			if v >= band_lo and v <= band_hi:
				inband += delta
			_set_mark(v)
			if s_t >= s_limit:
				_end_step(inband / s_limit)
		"toques", "alterna":
			if s_t >= s_limit:
				_end_step(float(count) / float(s_n))
		"secuencia":
			if s_t >= s_limit:
				_end_step(maxf(0.0, float(seq_next - 1) / float(s_n) - pen))
	_update_progress()


# ───────────────────────── mecánicas ─────────────────────────

func _on_mark() -> void:
	if mode != 0:
		return
	var m: float = pingpong(s_t * _spd(), 1.0)
	var d: float = absf(m - zc)
	var half: float = zw * 0.5
	var sc: float = 1.0
	if d > half:
		sc = clampf(1.0 - (d - half) / (zw * 1.5), 0.0, 1.0) * 0.6
	else:
		sc = 1.0 - 0.15 * d / half
	m_scores.append(sc)
	fb_l.text = _rating(sc)
	s_round += 1
	if s_round >= s_n:
		var tot := 0.0
		for x in m_scores:
			tot += float(x)
		_end_step(tot / float(m_scores.size()))
	else:
		_new_zone(float(step["zone"]) * _mult())


func _on_beat() -> void:
	if mode == 0:
		v += float(step["tap"])


func _on_rub() -> void:
	if mode != 0:
		return
	count += 1
	if count >= s_n:
		_end_step(1.0)


func _on_alt(side: int) -> void:
	if mode != 0 or side != expect:
		return
	count += 1
	expect = 1 - expect
	_update_alt()
	if count >= s_n:
		_end_step(1.0)


func _update_alt() -> void:
	for i in range(alt_btns.size()):
		var b: Button = alt_btns[i]
		b.modulate = Color(1, 1, 0.5) if i == expect else Color(0.7, 0.7, 0.7)


func _build_seq() -> void:
	var pts: Array = []
	var tries := 0
	while pts.size() < s_n and tries < 400:
		tries += 1
		var p := Vector2(randf_range(20.0, 540.0), randf_range(5.0, 135.0))
		var ok := true
		for q in pts:
			if p.distance_to(q) < 84.0:
				ok = false
				break
		if ok:
			pts.append(p)
	for i in range(pts.size()):
		var b := _btn(str(i + 1), pts[i], Vector2(70, 70), 30)
		b.button_down.connect(_on_seq.bind(i + 1, b))
		seq_btns.append(b)
	s_n = pts.size()


func _on_seq(n: int, b: Button) -> void:
	if mode != 0:
		return
	if n == seq_next:
		seq_next += 1
		b.disabled = true
		b.modulate = Color(0.4, 1, 0.4)
		if seq_next > s_n:
			_end_step(maxf(0.0, 1.0 - pen))
	else:
		pen += 0.15
		fb_l.text = "¡Orden equivocado!"


func _rating(sc: float) -> String:
	if sc >= 0.9:
		return "¡Perfecto!"
	if sc >= 0.7:
		return "Bien"
	if sc >= 0.4:
		return "Regular"
	return "Mal"


func _end_step(score: float) -> void:
	if mode != 0:
		return
	var sc: float = clampf(score, 0.0, 1.0)
	scores.append(sc)
	fb_l.text = "%s  (%d%%)" % [_rating(sc), int(round(sc * 100.0))]
	holding = false
	mode = 1
	pause = 1.0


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
	_clear_area()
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
	var b := _btn("Aceptar", Vector2(200, 70), Vector2(220, 84), 28)
	b.pressed.connect(_accept)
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
	holding = false
	root.visible = false
	_clear_area()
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
