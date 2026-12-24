extends Control
## Escenario de cocina: cada paso es una pequeña actividad visual con el dedo
## (cortar deslizando, pelar, lavar frotando, batir en círculos, amasar al ritmo, sartén, horno, emplatar arrastrando).
## Se dibuja todo por código. Emite `finished(score)` con 0..1.

signal finished(score: float)

const ItemDB := preload("res://scripts/world3d/item_db.gd")

var kind := ""
var ings: Array = []
var station := "mesa_prep"
var mult := 1.0
var lvl := 0
var active := false
var status := ""
var t := 0.0
var limit := 10.0
var dragging := false
var pos := Vector2.ZERO
var prev := Vector2.ZERO
var msg := ""
var msg_t := 0.0
var result_mode := false
var res_item := ""
var res_cnt := 1
var res_q := 0
var _clock := 0.0

# estado por actividad
var cuts: Array = []
var cut_n := 5
var _crossed := false
var _sy := 0.0
var band_acc: Array = []
var band_done: Array = []
var curls: Array = []
var spots: Array = []
var bubbles: Array = []
var turns := 0.0
var turn_goal := 4.0
var _last_ang := 0.0
var _have_ang := false
var ring := 1.0
var squash := 0.0
var k_round := 0
var k_n := 4
var k_scores: Array = []
var heat := 0.15
var inband := 0.0
var band_lo := 0.45
var band_hi := 0.66
var heat_raise := 0.5
var heat_fall := 0.38
var f_t := 0.0
var f_round := 0
var f_n := 3
var f_scores: Array = []
var f_flip := -1.0
var d_p := 0.0
var d_dur := 6.5
var d_taken := false
var plate_items: Array = []
var plate_next := 0
var plate_pen := 0.0
var held := -1


func u() -> float:
	return clampf(size.y / 720.0, 0.6, 1.5)


func ctr() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.6)


# ───────────────────────── colores ─────────────────────────
func food_col(id: String) -> Color:
	if ItemDB.CROPS.has(id):
		return ItemDB.CROPS[id][3]
	match id:
		"carne_cruda": return Color(0.86, 0.33, 0.35)
		"huevo": return Color(0.98, 0.95, 0.86)
		"leche", "leche_cabra": return Color(0.97, 0.97, 1.0)
		"trigo": return Color(0.93, 0.78, 0.30)
		"hongo": return Color(0.72, 0.55, 0.42)
		"flor_magica": return Color(0.80, 0.42, 1.0)
		"planta_luminosa": return Color(0.40, 1.0, 0.80)
		"sandia": return Color(0.30, 0.72, 0.35)
	return Color(0.85, 0.65, 0.4)


func dish_col(id: String) -> Color:
	match id:
		"ensalada", "ensalada_completa": return Color(0.45, 0.78, 0.35)
		"jugo_fresa", "smoothie_magico": return Color(0.95, 0.35, 0.5)
		"carne_asada": return Color(0.5, 0.27, 0.15)
		"huevo_frito", "omelette": return Color(0.99, 0.88, 0.45)
		"tortilla", "pan", "galletas": return Color(0.86, 0.66, 0.35)
		"sopa_verduras", "estofado", "sopa_encantada": return Color(0.9, 0.55, 0.2)
		"pizza", "salsa_roja": return Color(0.88, 0.35, 0.2)
		"pastel_calabaza", "pastel_estelar": return Color(0.95, 0.72, 0.3)
		"pure_papa", "papa_horneada": return Color(0.95, 0.85, 0.55)
		"comida_quemada": return Color(0.1, 0.08, 0.07)
	return Color(0.9, 0.7, 0.4)


func cook_col(p: float, raw: Color) -> Color:
	var golden := Color(0.9, 0.65, 0.25)
	var brown := Color(0.45, 0.25, 0.1)
	var black := Color(0.08, 0.06, 0.05)
	if p < 0.55:
		return raw.lerp(golden, p / 0.55)
	if p < 0.8:
		return golden.lerp(brown, (p - 0.55) / 0.25)
	return brown.lerp(black, clampf((p - 0.8) / 0.2, 0.0, 1.0))


func mix_col() -> Color:
	if ings.is_empty():
		return Color(0.9, 0.8, 0.6)
	var c := Color(0, 0, 0)
	for i in ings:
		c += food_col(str(i))
	return c / float(ings.size())


# ───────────────────────── inicio ─────────────────────────
func begin(k: String, list: Array, st: String, m: float, level_i: int, n: int, time_s: float) -> void:
	kind = k
	ings = list
	station = st
	mult = m
	lvl = level_i
	active = true
	result_mode = false
	t = 0.0
	limit = time_s
	dragging = false
	msg = ""
	status = ""
	var c := ctr()
	var uu := u()
	match k:
		"cut":
			cuts = []
			cut_n = n + lvl
			_crossed = false
		"peel":
			band_acc = [0.0, 0.0, 0.0, 0.0, 0.0]
			band_done = [false, false, false, false, false]
			curls = []
		"scrub":
			spots = []
			bubbles = []
			for i in range(8 + lvl):
				var a := randf() * TAU
				var r := randf_range(10.0, 95.0) * uu
				spots.append({"p": Vector2(cos(a), sin(a)) * r, "hp": 1.0})
		"stir":
			turns = 0.0
			turn_goal = float(n) + float(lvl) * 0.5
			_have_ang = false
		"knead":
			k_n = n
			k_round = 0
			k_scores = []
			ring = 1.0
			squash = 0.0
		"heat":
			heat = 0.15
			inband = 0.0
		"flip":
			f_n = n
			f_round = 0
			f_scores = []
			f_t = 0.0
			f_flip = -1.0
		"done":
			d_p = 0.0
			d_dur = time_s
			d_taken = false
		"plate":
			plate_items = []
			plate_next = 0
			plate_pen = 0.0
			held = -1
			var cnt := clampi(maxi(ings.size(), 3), 3, 5)
			for i in range(cnt):
				var id := str(ings[i % maxi(ings.size(), 1)]) if not ings.is_empty() else "trigo"
				var home := Vector2(c.x - 330.0 * uu + float(i) * 105.0 * uu, c.y + 120.0 * uu)
				plate_items.append({"id": id, "home": home, "p": home, "placed": false, "slot": Vector2.ZERO})
	queue_redraw()


func show_result(item: String, cnt: int, q: int) -> void:
	active = false
	result_mode = true
	res_item = item
	res_cnt = cnt
	res_q = q
	queue_redraw()


func set_band(lo: float, hi: float, raise: float, fall: float) -> void:
	band_lo = lo
	band_hi = hi
	heat_raise = raise
	heat_fall = fall


func _finish(score: float) -> void:
	if not active:
		return
	active = false
	dragging = false
	finished.emit(clampf(score, 0.0, 1.0))


func _say(s: String) -> void:
	msg = s
	msg_t = 0.9


# ───────────────────────── entrada ─────────────────────────
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			pos = event.position
			prev = pos
			_press(pos)
		else:
			dragging = false
			_release(event.position)
	elif event is InputEventMouseMotion and dragging:
		prev = pos
		pos = event.position
		_move()


func _press(p: Vector2) -> void:
	if not active:
		return
	var c := ctr()
	var uu := u()
	match kind:
		"cut":
			_sy = p.y
			_crossed = false
		"knead":
			var dist := ring_radius()
			var win := 16.0 * uu * mult
			var err := absf(dist - 78.0 * uu)
			var sc := 0.0
			if err <= win:
				sc = 1.0 - 0.2 * err / win
			elif err < 70.0 * uu:
				sc = clampf(0.6 * (1.0 - (err - win) / (70.0 * uu)), 0.0, 0.6)
			k_scores.append(sc)
			squash = 1.0
			_say("¡Perfecto!" if sc >= 0.9 else ("Bien" if sc >= 0.6 else "Flojo"))
			k_round += 1
			ring = 1.0
			if k_round >= k_n:
				var tot := 0.0
				for s in k_scores:
					tot += float(s)
				_finish(tot / float(k_scores.size()))
		"flip":
			if f_flip < 0.0:
				_do_flip()
		"done":
			if p.y > size.y * 0.74:
				_take_out()
		"plate":
			for i in range(plate_items.size()):
				var it: Dictionary = plate_items[i]
				if not bool(it["placed"]) and p.distance_to(it["p"]) < 56.0 * uu:
					held = i
					break


func _release(p: Vector2) -> void:
	if not active:
		return
	if kind == "plate" and held >= 0:
		var uu := u()
		var c := ctr()
		var pc := Vector2(c.x + 180.0 * uu, c.y)
		var it: Dictionary = plate_items[held]
		if p.distance_to(pc) < 150.0 * uu:
			if held == plate_next:
				it["placed"] = true
				var a := float(plate_next) * 2.1 + 0.4
				it["slot"] = Vector2(cos(a), sin(a)) * 52.0 * uu
				plate_next += 1
				_say("¡Bien!")
				if plate_next >= plate_items.size():
					_finish(maxf(0.0, 1.0 - plate_pen))
			else:
				plate_pen += 0.15
				it["p"] = it["home"]
				_say("¡En orden: 1, 2, 3...!")
		else:
			it["p"] = it["home"]
		held = -1


func _move() -> void:
	if not active:
		return
	var c := ctr()
	var uu := u()
	var mv := pos.distance_to(prev)
	match kind:
		"cut":
			var top := c.y - 45.0 * uu
			var bot := c.y + 45.0 * uu
			if not _crossed and absf(pos.y - _sy) > 110.0 * uu and minf(pos.y, _sy) < top and maxf(pos.y, _sy) > bot:
				if absf(pos.x - c.x) < 190.0 * uu:
					var ok := true
					for x in cuts:
						if absf(float(x) - pos.x) < 20.0 * uu:
							ok = false
					if ok:
						cuts.append(pos.x)
						cuts.sort()
						_crossed = true
						_say("¡Corte!")
						if cuts.size() >= cut_n:
							_finish(_cut_score())
					else:
						_crossed = true
						_say("Muy junto")
		"peel":
			var n := band_acc.size()
			var ry := 100.0 * uu
			var rx := 190.0 * uu
			if absf(pos.x - c.x) < rx and pos.y > c.y - ry and pos.y < c.y + ry:
				var b := clampi(int((pos.y - (c.y - ry)) / (2.0 * ry / float(n))), 0, n - 1)
				if not bool(band_done[b]):
					band_acc[b] = float(band_acc[b]) + absf(pos.x - prev.x)
					if float(band_acc[b]) >= 150.0 * uu / mult:
						band_done[b] = true
						for k in range(4):
							curls.append({"p": Vector2(pos.x + randf_range(-30.0, 30.0), pos.y), "v": Vector2(randf_range(-40.0, 40.0), randf_range(-60.0, -20.0)), "a": 1.0})
						var all := true
						for d in band_done:
							if not bool(d):
								all = false
						if all:
							_finish(1.0)
		"scrub":
			var cc := Vector2(c.x, c.y)
			if pos.distance_to(cc) < 150.0 * uu:
				if randf() < 0.6:
					bubbles.append({"p": pos + Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0)), "r": randf_range(5.0, 12.0) * uu, "a": 1.0})
				var left := 0
				for sp in spots:
					if float(sp["hp"]) > 0.0:
						var wp: Vector2 = cc + sp["p"]
						if pos.distance_to(wp) < 46.0 * uu:
							sp["hp"] = float(sp["hp"]) - mv * 0.0045 * mult
						if float(sp["hp"]) > 0.0:
							left += 1
				if left == 0:
					_finish(1.0)
		"stir":
			var v := pos - c
			var dist := v.length()
			if dist > 25.0 * uu and dist < 200.0 * uu:
				var ang := v.angle()
				if _have_ang:
					var da := angle_difference(_last_ang, ang)
					turns += absf(da) / TAU
					if turns >= turn_goal:
						_finish(1.0)
				_last_ang = ang
				_have_ang = true
			else:
				_have_ang = false


func _cut_score() -> float:
	var n := cuts.size()
	var cnt := minf(float(n) / float(cut_n), 1.0)
	if n < 2:
		return cnt * 0.65
	var x0 := ctr().x - 190.0 * u()
	var x1 := ctr().x + 190.0 * u()
	var b: Array = [x0]
	for x in cuts:
		b.append(float(x))
	b.append(x1)
	var ideal := (x1 - x0) / float(n + 1)
	var sd := 0.0
	for i in range(b.size() - 1):
		var g: float = float(b[i + 1]) - float(b[i])
		sd += (g - ideal) * (g - ideal)
	sd = sqrt(sd / float(b.size() - 1))
	return cnt * 0.65 + (1.0 - clampf(sd / ideal, 0.0, 1.0)) * 0.35


func ring_radius() -> float:
	return lerpf(190.0, 30.0, ring) * u()


func _do_flip() -> void:
	var lo := 2.0
	var hi := 3.2 + 0.3 * (mult - 1.0)
	var sc := 0.0
	if f_t >= lo and f_t <= hi:
		sc = 1.0
		_say("¡En su punto!")
	elif f_t < lo:
		sc = clampf(f_t / lo, 0.0, 1.0) * 0.55
		_say("Muy pronto")
	else:
		sc = clampf(0.55 - (f_t - hi) * 0.3, 0.0, 0.55)
		_say("Tarde")
	f_scores.append(sc)
	f_flip = 0.0


func _take_out() -> void:
	if d_taken:
		return
	d_taken = true
	var lo := 0.5 - 0.03 * (mult - 1.0) * 5.0
	var hi := 0.72 + 0.03 * (mult - 1.0) * 5.0
	var sc := 1.0
	if d_p < lo:
		sc = clampf(1.0 - (lo - d_p) / 0.45, 0.0, 1.0)
	elif d_p > hi:
		sc = clampf(1.0 - (d_p - hi) / 0.3, 0.0, 1.0)
	_say("¡Perfecto!" if sc >= 0.9 else ("Casi" if sc >= 0.6 else "Mal punto"))
	_finish(sc)


# ───────────────────────── proceso ─────────────────────────
func _process(delta: float) -> void:
	_clock += delta
	if msg_t > 0.0:
		msg_t -= delta
	if not visible:
		return
	if active:
		t += delta
		_update(delta)
	queue_redraw()


func _update(delta: float) -> void:
	match kind:
		"cut":
			status = "%d/%d cortes · %.0f s" % [cuts.size(), cut_n, maxf(0.0, limit - t)]
			if t >= limit:
				_finish(_cut_score())
		"peel":
			var n := 0
			for d in band_done:
				if bool(d):
					n += 1
			status = "%d/%d · %.0f s" % [n, band_done.size(), maxf(0.0, limit - t)]
			for cu in curls:
				cu["p"] += cu["v"] * delta
				cu["v"].y += 260.0 * delta
				cu["a"] = float(cu["a"]) - delta * 0.8
			if t >= limit:
				_finish(float(n) / float(band_done.size()))
		"scrub":
			var rem := 0
			for sp in spots:
				if float(sp["hp"]) > 0.0:
					rem += 1
			status = "Manchas: %d · %.0f s" % [rem, maxf(0.0, limit - t)]
			for b in bubbles:
				b["a"] = float(b["a"]) - delta * 1.2
				b["p"].y -= 25.0 * delta
			if t >= limit:
				_finish(1.0 - float(rem) / float(spots.size()))
		"stir":
			status = "Vueltas %.1f/%.0f · %.0f s" % [turns, turn_goal, maxf(0.0, limit - t)]
			if t >= limit:
				_finish(clampf(turns / turn_goal, 0.0, 1.0))
		"knead":
			ring -= delta / (1.5 / mult)
			squash = maxf(0.0, squash - delta * 3.0)
			status = "Amasadas %d/%d" % [k_round, k_n]
			if ring <= 0.0:
				k_scores.append(0.0)
				k_round += 1
				ring = 1.0
				_say("Se pasó")
				if k_round >= k_n:
					var tot := 0.0
					for s in k_scores:
						tot += float(s)
					_finish(tot / float(k_scores.size()))
		"heat":
			if dragging:
				heat += heat_raise * delta
			else:
				heat -= heat_fall * delta
			heat = clampf(heat, 0.0, 1.0)
			var h := (band_hi - band_lo) * 0.5 * mult
			var c := (band_lo + band_hi) * 0.5
			if heat >= c - h and heat <= c + h:
				inband += delta
			status = "%.0f s" % maxf(0.0, limit - t)
			if t >= limit:
				_finish(inband / limit)
		"flip":
			f_t += delta
			status = "Vuelta %d/%d" % [mini(f_round + 1, f_n), f_n]
			if f_flip >= 0.0:
				f_flip += delta / 0.45
				if f_flip >= 1.0:
					f_flip = -1.0
					f_t = 0.0
					f_round += 1
					if f_round >= f_n:
						var tot2 := 0.0
						for s2 in f_scores:
							tot2 += float(s2)
						_finish(tot2 / float(f_scores.size()))
			elif f_t > 4.8:
				f_scores.append(0.0)
				_say("Se quemó")
				f_flip = 0.0
		"done":
			d_p += delta / d_dur
			status = "Toca ¡SACAR! en su punto"
			if d_p >= 1.0 and not d_taken:
				d_taken = true
				_say("Se quemó")
				_finish(0.05)
		"plate":
			status = "%d/%d · %.0f s" % [plate_next, plate_items.size(), maxf(0.0, limit - t)]
			if held >= 0 and dragging:
				plate_items[held]["p"] = pos
			if t >= limit:
				_finish(clampf(float(plate_next) / float(plate_items.size()) - plate_pen, 0.0, 1.0) * 0.8)


# ───────────────────────── dibujo ─────────────────────────
func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(28):
		var a := TAU * float(i) / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	_bg()
	if result_mode:
		_draw_result()
		return
	match kind:
		"cut": _d_cut()
		"peel": _d_peel()
		"scrub": _d_scrub()
		"stir": _d_stir()
		"knead": _d_knead()
		"heat": _d_heat()
		"flip": _d_flip()
		"done": _d_done()
		"plate": _d_plate()
	if msg_t > 0.0 and msg != "":
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(0, size.y * 0.3), msg, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(46.0 * u()), Color(1, 1, 0.7, clampf(msg_t * 2.0, 0.0, 1.0)))


func _bg() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h * 0.5), Color(0.94, 0.88, 0.76))
	var step := 80.0 * u()
	var x := 0.0
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, h * 0.5), Color(0.8, 0.72, 0.6, 0.5), 2.0)
		x += step
	var y := 0.0
	while y < h * 0.5:
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.8, 0.72, 0.6, 0.5), 2.0)
		y += step
	draw_rect(Rect2(0, h * 0.5, w, h * 0.5), Color(0.58, 0.40, 0.25))
	draw_rect(Rect2(0, h * 0.5, w, 12.0 * u()), Color(0.45, 0.30, 0.18))
	var px := 0.0
	while px < w:
		draw_line(Vector2(px, h * 0.5 + 12.0), Vector2(px, h), Color(0.45, 0.3, 0.18, 0.5), 2.0)
		px += 150.0 * u()
	# repisa con frascos (ambiente)
	draw_rect(Rect2(w * 0.08, h * 0.2, w * 0.3, 10.0 * u()), Color(0.45, 0.3, 0.18))
	for i in range(4):
		var jc := Color(0.7, 0.3 + 0.15 * float(i), 0.35, 0.9)
		draw_rect(Rect2(w * 0.1 + float(i) * 70.0 * u(), h * 0.2 - 46.0 * u(), 44.0 * u(), 46.0 * u()), jc)
		draw_rect(Rect2(w * 0.1 + float(i) * 70.0 * u(), h * 0.2 - 54.0 * u(), 44.0 * u(), 8.0 * u()), Color(0.3, 0.2, 0.12))


func _d_cut() -> void:
	var c := ctr()
	var uu := u()
	var bw := 520.0 * uu
	var bh := 300.0 * uu
	draw_rect(Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh), Color(0.86, 0.68, 0.45))
	draw_rect(Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh), Color(0.55, 0.38, 0.2), false, 5.0)
	var col := food_col(str(ings[0])) if not ings.is_empty() else Color(0.9, 0.5, 0.3)
	var x0 := c.x - 190.0 * uu
	var x1 := c.x + 190.0 * uu
	var hh := 45.0 * uu
	for i in range(cut_n):
		var gx := lerpf(x0, x1, float(i + 1) / float(cut_n + 1))
		draw_line(Vector2(gx, c.y - hh - 26.0 * uu), Vector2(gx, c.y - hh - 8.0 * uu), Color(1, 1, 1, 0.55), 3.0)
	if cuts.is_empty():
		_ellipse(Vector2(c.x, c.y), 190.0 * uu, hh, col)
		_ellipse(Vector2(c.x - 30.0 * uu, c.y - 14.0 * uu), 110.0 * uu, 12.0 * uu, col.lightened(0.3))
	else:
		var b: Array = [x0]
		for x in cuts:
			b.append(float(x))
		b.append(x1)
		var mid := float(b.size() - 2) * 0.5
		for i in range(b.size() - 1):
			var g := 5.0 * uu
			var off := (float(i) - mid) * 4.0 * uu
			var rx: float = float(b[i]) + g + off
			var rw: float = float(b[i + 1]) - float(b[i]) - 2.0 * g
			var pc := col.lightened(0.12) if i % 2 == 0 else col
			draw_rect(Rect2(rx, c.y - hh, rw, hh * 2.0), pc)
			draw_rect(Rect2(rx, c.y - hh, rw, 12.0 * uu), pc.lightened(0.3))
			draw_rect(Rect2(rx, c.y + hh - 8.0 * uu, rw, 8.0 * uu), pc.darkened(0.25))
	if dragging:
		# cuchillo
		var k := pos
		draw_colored_polygon(PackedVector2Array([k + Vector2(-14, -10) * uu, k + Vector2(14, -10) * uu, k + Vector2(14, 90) * uu, k + Vector2(-14, 70) * uu]), Color(0.85, 0.88, 0.92))
		draw_rect(Rect2(k.x - 11.0 * uu, k.y - 80.0 * uu, 22.0 * uu, 70.0 * uu), Color(0.3, 0.18, 0.1))


func _hw(y: float, rx: float, ry: float) -> float:
	return rx * sqrt(maxf(0.0, 1.0 - (y / ry) * (y / ry)))


func _d_peel() -> void:
	var c := ctr()
	var uu := u()
	var rx := 190.0 * uu
	var ry := 100.0 * uu
	_ellipse(c + Vector2(8, 16) * uu, rx, ry, Color(0, 0, 0, 0.22))
	var col := food_col(str(ings[0])) if not ings.is_empty() else Color(0.85, 0.7, 0.45)
	var n := band_done.size()
	for i in range(n):
		var y0 := -ry + 2.0 * ry * float(i) / float(n)
		var y1 := -ry + 2.0 * ry * float(i + 1) / float(n)
		var w0 := _hw(y0, rx, ry)
		var w1 := _hw(y1, rx, ry)
		var cc := col.lightened(0.55) if bool(band_done[i]) else col.darkened(0.15)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-w0, y0), c + Vector2(w0, y0), c + Vector2(w1, y1), c + Vector2(-w1, y1)]), cc)
		if not bool(band_done[i]):
			draw_line(c + Vector2(-w0 * 0.6, (y0 + y1) * 0.5), c + Vector2(w0 * 0.6, (y0 + y1) * 0.5), Color(0, 0, 0, 0.12), 3.0)
	for cu in curls:
		var a := clampf(float(cu["a"]), 0.0, 1.0)
		draw_arc(cu["p"], 12.0 * uu, 0.0, 4.5, 10, col.darkened(0.15) * Color(1, 1, 1, a), 5.0)
	if dragging:
		var k := pos
		draw_rect(Rect2(k.x - 12.0 * uu, k.y - 70.0 * uu, 24.0 * uu, 60.0 * uu), Color(0.8, 0.2, 0.2))
		draw_colored_polygon(PackedVector2Array([k + Vector2(-10, -10) * uu, k + Vector2(10, -10) * uu, k + Vector2(4, 30) * uu, k + Vector2(-4, 30) * uu]), Color(0.85, 0.88, 0.92))


func _d_scrub() -> void:
	var c := ctr()
	var uu := u()
	draw_rect(Rect2(c.x - 270.0 * uu, c.y - 190.0 * uu, 540.0 * uu, 380.0 * uu), Color(0.7, 0.72, 0.78))
	draw_rect(Rect2(c.x - 250.0 * uu, c.y - 170.0 * uu, 500.0 * uu, 340.0 * uu), Color(0.5, 0.75, 0.88))
	draw_rect(Rect2(c.x - 14.0 * uu, c.y - 250.0 * uu, 28.0 * uu, 70.0 * uu), Color(0.6, 0.62, 0.68))
	draw_rect(Rect2(c.x - 14.0 * uu, c.y - 250.0 * uu, 90.0 * uu, 22.0 * uu), Color(0.6, 0.62, 0.68))
	var col := food_col(str(ings[0])) if not ings.is_empty() else Color(0.85, 0.5, 0.3)
	draw_circle(c, 120.0 * uu, col)
	draw_circle(c + Vector2(-30, -34) * uu, 36.0 * uu, col.lightened(0.28))
	for sp in spots:
		var hp := float(sp["hp"])
		if hp > 0.0:
			draw_circle(c + sp["p"], 15.0 * uu, Color(0.35, 0.22, 0.12, clampf(hp, 0.0, 1.0)))
	for b in bubbles:
		draw_circle(b["p"], float(b["r"]), Color(1, 1, 1, clampf(float(b["a"]), 0.0, 1.0) * 0.8))
	if dragging:
		draw_rect(Rect2(pos.x - 36.0 * uu, pos.y - 22.0 * uu, 72.0 * uu, 44.0 * uu), Color(0.95, 0.85, 0.25))
		draw_rect(Rect2(pos.x - 36.0 * uu, pos.y - 22.0 * uu, 72.0 * uu, 14.0 * uu), Color(0.3, 0.7, 0.35))


func _d_stir() -> void:
	var c := ctr()
	var uu := u()
	draw_circle(c + Vector2(6, 14) * uu, 180.0 * uu, Color(0, 0, 0, 0.2))
	draw_circle(c, 175.0 * uu, Color(0.88, 0.84, 0.8))
	var mc := mix_col()
	draw_circle(c, 150.0 * uu, mc.darkened(0.1))
	for k in range(4):
		draw_arc(c, (40.0 + 28.0 * float(k)) * uu, turns * TAU * (1.0 + 0.25 * float(k)), turns * TAU * (1.0 + 0.25 * float(k)) + 2.4, 20, mc.lightened(0.25), 9.0 * uu)
	for i in range(ings.size()):
		var a := TAU * float(i) / float(maxi(ings.size(), 1)) + turns * TAU
		draw_circle(c + Vector2(cos(a), sin(a)) * 95.0 * uu, 20.0 * uu, food_col(str(ings[i])))
	draw_arc(c, 110.0 * uu, 0.0, TAU, 40, Color(1, 1, 1, 0.25), 3.0)
	if dragging:
		draw_line(pos, pos + Vector2(70, -130) * uu, Color(0.55, 0.36, 0.18), 12.0 * uu)
		_ellipse(pos, 24.0 * uu, 16.0 * uu, Color(0.6, 0.4, 0.2))


func _d_knead() -> void:
	var c := ctr()
	var uu := u()
	draw_rect(Rect2(c.x - 280.0 * uu, c.y - 150.0 * uu, 560.0 * uu, 300.0 * uu), Color(0.95, 0.93, 0.88))
	var rx := 120.0 * uu * (1.0 + 0.22 * squash)
	var ry := 72.0 * uu * (1.0 - 0.32 * squash)
	_ellipse(c + Vector2(0, 10) * uu, rx, ry, Color(0.82, 0.72, 0.55))
	_ellipse(c, rx, ry, Color(0.96, 0.88, 0.7))
	_ellipse(c + Vector2(-30, -16) * uu, rx * 0.45, ry * 0.4, Color(1, 0.95, 0.82))
	var r := ring_radius()
	var win := 16.0 * uu * mult
	var good := absf(r - 78.0 * uu) <= win
	draw_arc(c, r, 0.0, TAU, 48, Color(0.3, 0.9, 0.4) if good else Color(1, 1, 1, 0.9), 7.0)
	draw_arc(c, 78.0 * uu, 0.0, TAU, 48, Color(0.3, 0.9, 0.4, 0.35), 3.0)


func _stove(c: Vector2, flame: float) -> void:
	var uu := u()
	draw_rect(Rect2(c.x - 300.0 * uu, c.y - 10.0 * uu, 600.0 * uu, 190.0 * uu), Color(0.22, 0.22, 0.25))
	draw_rect(Rect2(c.x - 300.0 * uu, c.y - 10.0 * uu, 600.0 * uu, 14.0 * uu), Color(0.4, 0.4, 0.44))
	draw_circle(c + Vector2(0, 70.0 * uu), 120.0 * uu, Color(0.12, 0.12, 0.14))
	draw_arc(c + Vector2(0, 70.0 * uu), 90.0 * uu, 0.0, TAU, 32, Color(0.3, 0.3, 0.34), 5.0)
	if flame > 0.02:
		for k in range(10):
			var a := TAU * float(k) / 10.0
			var base := c + Vector2(0, 70.0 * uu) + Vector2(cos(a), sin(a)) * 80.0 * uu
			var wob := 0.85 + 0.25 * sin(_clock * 12.0 + float(k) * 1.7)
			var fh := (20.0 + 70.0 * flame) * uu * wob
			var dir := Vector2(cos(a), sin(a)) * 0.35 + Vector2(0, -1)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 0) * uu, base + Vector2(9, 0) * uu, base + dir.normalized() * fh]), Color(1.0, 0.45, 0.1, 0.9))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 0) * uu, base + Vector2(4, 0) * uu, base + dir.normalized() * fh * 0.6]), Color(1.0, 0.85, 0.3, 0.95))


func _pan(c: Vector2, food: Color, lift: float, sx: float) -> void:
	var uu := u()
	var pc := c + Vector2(0, 20.0 * uu)
	draw_circle(pc + Vector2(0, 12) * uu, 135.0 * uu, Color(0, 0, 0, 0.25))
	draw_circle(pc, 135.0 * uu, Color(0.16, 0.16, 0.18))
	draw_circle(pc, 118.0 * uu, Color(0.1, 0.1, 0.12))
	draw_rect(Rect2(pc.x + 120.0 * uu, pc.y - 10.0 * uu, 150.0 * uu, 20.0 * uu), Color(0.35, 0.22, 0.12))
	if food.a > 0.0:
		var fc := pc + Vector2(0, -lift)
		_ellipse(fc, 78.0 * uu * sx, 62.0 * uu, food.darkened(0.2))
		_ellipse(fc + Vector2(0, -4) * uu, 72.0 * uu * sx, 54.0 * uu, food)
		_ellipse(fc + Vector2(-18, -18) * uu, 28.0 * uu * sx, 16.0 * uu, food.lightened(0.25))


func _d_heat() -> void:
	var c := ctr()
	var uu := u()
	_stove(c, heat)
	var raw := food_col(str(ings[0])) if not ings.is_empty() else Color(0.86, 0.35, 0.35)
	var inb := heat >= band_lo and heat <= band_hi
	_pan(c, cook_col(clampf(inband / maxf(limit, 0.1) * 0.8, 0.0, 0.8), raw), 0.0, 1.0)
	if heat > 0.3:
		for k in range(5):
			var ph := fmod(_clock * 1.3 + float(k) * 0.37, 1.0)
			draw_circle(c + Vector2((float(k) - 2.0) * 34.0, 10.0 - ph * 120.0) * uu, (10.0 + 10.0 * ph) * uu, Color(1, 1, 1, (1.0 - ph) * 0.4))
	# termómetro
	var gx := size.x * 0.14
	var gy := c.y - 150.0 * uu
	var gh := 300.0 * uu
	draw_rect(Rect2(gx, gy, 40.0 * uu, gh), Color(0.15, 0.12, 0.1))
	var hc := (band_lo + band_hi) * 0.5
	var hh := (band_hi - band_lo) * 0.5 * mult
	draw_rect(Rect2(gx, gy + gh * (1.0 - (hc + hh)), 40.0 * uu, gh * hh * 2.0), Color(0.3, 0.8, 0.35, 0.9))
	draw_rect(Rect2(gx - 8.0, gy + gh * (1.0 - heat) - 4.0, 56.0 * uu, 8.0), Color(1, 0.4, 0.2) if not inb else Color(1, 1, 1))
	draw_string(ThemeDB.fallback_font, Vector2(gx - 40.0 * uu, gy + gh + 34.0 * uu), "Mantén presionado", HORIZONTAL_ALIGNMENT_LEFT, 200.0 * uu, int(18.0 * uu), Color(1, 1, 1))


func _d_flip() -> void:
	var c := ctr()
	var uu := u()
	_stove(c, 0.55)
	var raw := food_col(str(ings[0])) if not ings.is_empty() else Color(0.86, 0.35, 0.35)
	var p := clampf(f_t / 5.0, 0.0, 1.0) if f_flip < 0.0 else 0.0
	var lift := 0.0
	var sx := 1.0
	if f_flip >= 0.0:
		lift = sin(f_flip * PI) * 110.0 * uu
		sx = maxf(0.1, absf(cos(f_flip * PI)))
	_pan(c, cook_col(p * 0.9, raw), lift, sx)
	# anillo de punto
	if f_flip < 0.0:
		var ready := f_t >= 2.0 and f_t <= 3.2
		var rc := Color(0.3, 0.9, 0.4) if ready else (Color(1, 0.3, 0.2) if f_t > 3.2 else Color(1, 1, 1, 0.7))
		draw_arc(c + Vector2(0, 20.0 * uu), 150.0 * uu, 0.0, TAU * clampf(f_t / 4.8, 0.0, 1.0), 40, rc, 8.0)
		draw_string(ThemeDB.fallback_font, Vector2(0, c.y + 230.0 * uu), "¡Toca para voltear cuando el aro esté verde!", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(24.0 * uu), Color(1, 1, 1))


func _d_done() -> void:
	var c := ctr()
	var uu := u()
	var raw := food_col(str(ings[0])) if not ings.is_empty() else Color(0.9, 0.78, 0.5)
	if station == "horno":
		draw_rect(Rect2(c.x - 300.0 * uu, c.y - 190.0 * uu, 600.0 * uu, 380.0 * uu), Color(0.25, 0.25, 0.28))
		draw_rect(Rect2(c.x - 230.0 * uu, c.y - 130.0 * uu, 460.0 * uu, 220.0 * uu), Color(0.1, 0.06, 0.04))
		var glow := 0.4 + 0.2 * sin(_clock * 3.0)
		draw_rect(Rect2(c.x - 230.0 * uu, c.y + 50.0 * uu, 460.0 * uu, 40.0 * uu), Color(1.0, 0.45, 0.1, glow))
		_ellipse(c + Vector2(0, 20) * uu, 120.0 * uu * (1.0 + 0.2 * d_p), 60.0 * uu * (1.0 + 0.3 * d_p), cook_col(d_p, raw))
		draw_rect(Rect2(c.x - 230.0 * uu, c.y - 130.0 * uu, 460.0 * uu, 220.0 * uu), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(c.x - 120.0 * uu, c.y - 168.0 * uu, 240.0 * uu, 14.0 * uu), Color(0.7, 0.7, 0.75))
	else:
		_stove(c, 0.5)
		_pan(c, cook_col(d_p, raw), 0.0, 1.0)
	if d_p > 0.8:
		for k in range(6):
			var ph := fmod(_clock * 0.9 + float(k) * 0.3, 1.0)
			draw_circle(c + Vector2((float(k) - 2.5) * 40.0, -60.0 - ph * 140.0) * uu, (14.0 + 18.0 * ph) * uu, Color(0.2, 0.2, 0.2, (1.0 - ph) * 0.5))
	# botón SACAR
	var br := Rect2(size.x * 0.5 - 140.0 * uu, size.y - 135.0 * uu, 280.0 * uu, 80.0 * uu)
	draw_rect(br, Color(0.85, 0.3, 0.25))
	draw_rect(br, Color(1, 1, 1, 0.8), false, 4.0)
	draw_string(ThemeDB.fallback_font, Vector2(br.position.x, br.position.y + 54.0 * uu), "¡SACAR!", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, int(38.0 * uu), Color(1, 1, 1))


func _d_plate() -> void:
	var c := ctr()
	var uu := u()
	var pc := Vector2(c.x + 180.0 * uu, c.y)
	draw_circle(pc + Vector2(6, 12) * uu, 160.0 * uu, Color(0, 0, 0, 0.2))
	draw_circle(pc, 158.0 * uu, Color(0.97, 0.97, 0.98))
	draw_circle(pc, 120.0 * uu, Color(0.9, 0.9, 0.93))
	for i in range(plate_items.size()):
		var it: Dictionary = plate_items[i]
		var col := food_col(str(it["id"]))
		if bool(it["placed"]):
			var wp: Vector2 = pc + it["slot"]
			draw_circle(wp, 34.0 * uu, col)
			draw_circle(wp + Vector2(-8, -8) * uu, 12.0 * uu, col.lightened(0.3))
		else:
			var ip: Vector2 = it["p"]
			var rad := 46.0 * uu
			draw_circle(ip + Vector2(3, 5) * uu, rad, Color(0, 0, 0, 0.2))
			draw_circle(ip, rad, col)
			draw_circle(ip + Vector2(-12, -12) * uu, rad * 0.35, col.lightened(0.3))
			draw_circle(ip + Vector2(0, rad + 18.0 * uu), 15.0 * uu, Color(1, 1, 1))
			draw_string(ThemeDB.fallback_font, ip + Vector2(-15.0 * uu, rad + 25.0 * uu), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 30.0 * uu, int(22.0 * uu), Color(0.2, 0.15, 0.1))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + TAU * float(i) / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


func _draw_result() -> void:
	var c := ctr()
	var uu := u()
	var pc := Vector2(c.x, c.y)
	draw_circle(pc + Vector2(6, 12) * uu, 180.0 * uu, Color(0, 0, 0, 0.2))
	draw_circle(pc, 178.0 * uu, Color(0.97, 0.97, 0.98))
	draw_circle(pc, 136.0 * uu, Color(0.9, 0.9, 0.93))
	var col := dish_col(res_item)
	for i in range(res_cnt):
		var off := Vector2(float(i - (res_cnt - 1) * 0) - float(res_cnt - 1) * 0.5, 0.0) * 90.0 * uu
		_ellipse(pc + off + Vector2(0, 8) * uu, 62.0 * uu, 46.0 * uu, col.darkened(0.25))
		_ellipse(pc + off, 62.0 * uu, 44.0 * uu, col)
		_ellipse(pc + off + Vector2(-16, -14) * uu, 24.0 * uu, 12.0 * uu, col.lightened(0.3))
	if res_item != "comida_quemada":
		for k in range(8):
			var a := _clock * 0.8 + TAU * float(k) / 8.0
			_star(pc + Vector2(cos(a), sin(a)) * 215.0 * uu, 8.0 * uu, Color(1, 0.9, 0.4, 0.8))
	var stars := 3 if res_q >= 95 else (2 if res_q >= 85 else (1 if res_q >= 30 else 0))
	for i in range(3):
		var sc := Color(1.0, 0.82, 0.2) if i < stars else Color(0.5, 0.45, 0.4, 0.6)
		_star(Vector2(c.x + float(i - 1) * 70.0 * uu, c.y - 230.0 * uu), 30.0 * uu, sc)
