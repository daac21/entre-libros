extends CanvasLayer
## Mapa ilustrado del rescate de Candy (estilo mapa de aventura). Dibuja la MISMA ruta y geografía
## que define adventure_route.gd: bosque, falda con niebla, montañas gigantes, lava, acantilados y destino.
## Todo con polígonos (sin glifos especiales) y sin recursos externos.

const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const Route := preload("res://scripts/world3d/adventure_route.gd")
const N := 128
const VIEWS := ["Ruta", "Casa", "Juli"]
const SPANS := [400.0, 900.0]
const ROUTE_SPAN := 600.0
const INK := Color(0.22, 0.13, 0.06)

var st: Node            # story_3d
var s: Node             # survival
var ctl: Control
var is_open := false
var view_i := 0
var zoom_i := 0
var _img_key := ""
var _tex: ImageTexture
var _btn_close: Button
var _btn_zoom: Button
var _btn_view: Button
var _mounts: Array = []
var _trees: Array = []
var _icons_built := false
var _clock := 0.0
var _redraw_t := 0.0


func setup(story: Node) -> void:
	st = story
	s = story.s
	layer = 9
	visible = false
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	ctl.draw.connect(_draw_map)
	add_child(ctl)
	_btn_close = _mk("Cerrar", close)
	_btn_zoom = _mk("Zoom: cerca", _toggle_zoom)
	_btn_view = _mk("Vista: Ruta", _cycle_view)


func _mk(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	ctl.add_child(b)
	return b


func open() -> void:
	if is_open or s.panel_open or not s.player.control_enabled:
		return
	is_open = true
	s.panel_open = true
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	visible = true
	_img_key = ""
	view_i = 0
	_btn_view.text = "Vista: Ruta"
	_layout()
	ctl.queue_redraw()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	s.panel_open = false
	s.player.control_enabled = true
	s.level.touch.show_controls()


func _toggle_zoom() -> void:
	zoom_i = 1 - zoom_i
	_btn_zoom.text = "Zoom: lejos" if zoom_i == 1 else "Zoom: cerca"
	ctl.queue_redraw()


func _cycle_view() -> void:
	view_i = (view_i + 1) % 3
	_btn_view.text = "Vista: " + VIEWS[view_i]
	ctl.queue_redraw()


func _process(d: float) -> void:
	if st != null and s != null and s.map_btn != null:
		s.map_btn.visible = st.has_map() and not is_open
	_clock += d
	if is_open:
		_redraw_t += d
		if _redraw_t > 0.2:
			_redraw_t = 0.0
			ctl.queue_redraw()


func _rect() -> Rect2:
	var vs := ctl.size
	var side := minf(vs.x - 40.0, vs.y - 150.0)
	side = maxf(side, 200.0)
	return Rect2(Vector2((vs.x - side) * 0.5, 80.0), Vector2(side, side))


func _layout() -> void:
	var vs := ctl.size
	var y := vs.y - 66.0
	var gap := 12.0
	var w := 170.0
	var x0 := (vs.x - (w * 3.0 + gap * 2.0)) * 0.5
	_btn_view.position = Vector2(x0, y)
	_btn_zoom.position = Vector2(x0 + w + gap, y)
	_btn_close.position = Vector2(x0 + (w + gap) * 2.0, y)
	_btn_zoom.disabled = view_i == 0


func _center_span() -> Dictionary:
	if view_i == 0:
		var mid := (Route.POINTS[0] as Vector2).lerp(Route.DEST, 0.5)
		return {"c": mid + Vector2(-5, 5), "span": ROUTE_SPAN}
	var span: float = SPANS[zoom_i]
	if view_i == 1:
		return {"c": Vector2(st.home_pos.x, st.home_pos.z), "span": span}
	var p: Vector3 = s.player.global_position
	return {"c": Vector2(p.x, p.z), "span": span}


# ---------------------------------------------------------------- terreno
func _hgt(x: float, z: float) -> float:
	return WorldGen.height(x, z, s.terrain.noise)


func _build_tex(c: Vector2, span: float) -> void:
	var key := "%d_%d_%d_%d" % [view_i, zoom_i, int(c.x / 8.0), int(c.y / 8.0)]
	if key == _img_key and _tex != null:
		return
	_img_key = key
	var step := span / float(N)
	var hs := PackedFloat32Array()
	hs.resize((N + 2) * (N + 2))
	for j in range(N + 2):
		for i in range(N + 2):
			var wx := c.x + ((float(i) - 0.5) / N - 0.5) * span
			var wz := c.y + ((float(j) - 0.5) / N - 0.5) * span
			hs[j * (N + 2) + i] = _hgt(wx, wz)
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for j in range(N):
		for i in range(N):
			var wx2 := c.x + ((float(i) + 0.5) / N - 0.5) * span
			var wz2 := c.y + ((float(j) + 0.5) / N - 0.5) * span
			var h := hs[(j + 1) * (N + 2) + i + 1]
			var nw := hs[j * (N + 2) + i]
			var se := hs[(j + 2) * (N + 2) + i + 2]
			var shade := clampf(1.0 + (nw - se) * 0.06 * (step / 4.0), 0.62, 1.35)
			var col := _col(wx2, wz2, h)
			col = Color(col.r * shade, col.g * shade, col.b * shade)
			# pergamino: tinte cálido y un poco desaturado
			var grey := (col.r + col.g + col.b) / 3.0
			col = col.lerp(Color(grey, grey * 0.92, grey * 0.78), 0.28)
			img.set_pixel(i, j, col)
	_tex = ImageTexture.create_from_image(img)


func _col(wx: float, wz: float, h: float) -> Color:
	var m := maxf(absf(wx), absf(wz))
	if m > 31.0 and m < 41.5 and h < -1.0:
		return Color(0.85, 0.35, 0.1)
	if h < -0.8:
		var d := clampf(-h / 6.0, 0.0, 1.0)
		return Color(0.3, 0.55, 0.82).lerp(Color(0.12, 0.25, 0.55), d)
	var mas := Route.massif(wx, wz)
	if mas > 0.12:
		if h > 66.0:
			return Color(0.96, 0.97, 1.0)
		if h > 40.0:
			return Color(0.62, 0.6, 0.58).lerp(Color(0.95, 0.96, 1.0), clampf((h - 40.0) / 26.0, 0.0, 1.0) * 0.6)
		return Color(0.42, 0.40, 0.33).lerp(Color(0.5, 0.5, 0.48), clampf(h / 40.0, 0.0, 1.0))
	var b: int = WorldGen.biome(wx, wz)
	if b == WorldGen.MONTANA:
		if h > 30.0:
			return Color(0.95, 0.96, 1.0)
		var g := clampf(0.45 + h / 80.0, 0.4, 0.8)
		return Color(g, g * 0.97, g * 0.92)
	if b == WorldGen.NIEVE:
		return Color(0.92, 0.95, 0.99)
	if b == WorldGen.ARENA:
		return Color(0.93, 0.85, 0.55)
	if b == WorldGen.BOSQUE:
		return Color(0.2, 0.5, 0.22)
	return Color(0.45, 0.72, 0.3)


# ---------------------------------------------------------------- iconos (se calculan una vez)
func _hash(x: float, z: float) -> float:
	return absf(fmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0))


func _build_icons() -> void:
	if _icons_built:
		return
	_icons_built = true
	var gz := -470.0
	while gz < 90.0:
		var gx := -70.0
		while gx < 430.0:
			var jx := gx + (_hash(gx, gz) - 0.5) * 16.0
			var jz := gz + (_hash(gz, gx) - 0.5) * 16.0
			var m := Route.massif(jx, jz)
			var nr: Dictionary = Route.nearest(Vector2(jx, jz))
			if m > 0.28 and float(nr["dist"]) > 12.0:
				_mounts.append({"p": Vector2(jx, jz), "s": 10.0 + 30.0 * m * (0.6 + _hash(jx, jz) * 0.6), "m": m})
			gx += 17.0
		gz += 17.0
	_mounts.sort_custom(_by_z)
	var tz := -240.0
	while tz < 90.0:
		var tx := -60.0
		while tx < 230.0:
			var kx := tx + (_hash(tx, tz) - 0.5) * 12.0
			var kz := tz + (_hash(tz, tx) - 0.5) * 12.0
			var h := WorldGen.height(kx, kz, s.terrain.noise)
			if h > -0.5 and WorldGen.biome(kx, kz) == WorldGen.BOSQUE and Route.massif(kx, kz) < 0.1:
				var nr2: Dictionary = Route.nearest(Vector2(kx, kz))
				if float(nr2["dist"]) > 7.0 and _trees.size() < 260:
					_trees.append(Vector2(kx, kz))
			tx += 13.0
		tz += 13.0
	_trees.sort_custom(_by_z_v)


func _by_z(a: Dictionary, b: Dictionary) -> bool:
	return (a["p"] as Vector2).y < (b["p"] as Vector2).y


func _by_z_v(a: Vector2, b: Vector2) -> bool:
	return a.y < b.y


# ---------------------------------------------------------------- dibujo
func _to_px(w: Vector2, c: Vector2, span: float, r: Rect2) -> Vector2:
	return r.position + Vector2((w.x - c.x) / span + 0.5, (w.y - c.y) / span + 0.5) * r.size.x


func _dir_name(dx: float, dz: float) -> String:
	var names := ["norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste"]
	var a := atan2(dx, -dz)
	var k := int(round(a / (PI / 4.0)))
	return names[((k % 8) + 8) % 8]


func _text(pos: Vector2, t: String, size: int, col: Color, outline: Color = Color(0, 0, 0, 0.85)) -> void:
	var f := ThemeDB.fallback_font
	for o in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2)]:
		ctl.draw_string(f, pos + o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline)
	ctl.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _text_w(t: String, size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _poly(pts: PackedVector2Array, col: Color, line: Color = INK) -> void:
	ctl.draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ctl.draw_polyline(closed, line, 1.5)


func _mountain(p: Vector2, w: float, h: float, snow: bool) -> void:
	var base_l := p + Vector2(-w * 0.5, 0)
	var base_r := p + Vector2(w * 0.5, 0)
	var top := p + Vector2(w * 0.05, -h)
	var mid := p + Vector2(w * 0.08, 0)
	_poly(PackedVector2Array([base_l, top, mid]), Color(0.62, 0.55, 0.45))
	_poly(PackedVector2Array([mid, top, base_r]), Color(0.36, 0.31, 0.27))
	if snow:
		var k := 0.34
		var a := top.lerp(base_l, k)
		var b := top.lerp(base_r, k)
		var c := top + Vector2(0, h * 0.14)
		ctl.draw_colored_polygon(PackedVector2Array([top, a, c, b]), Color(0.97, 0.98, 1.0))
		ctl.draw_polyline(PackedVector2Array([a, c, b]), Color(0.45, 0.5, 0.6), 1.2)


func _tree(p: Vector2, sz: float) -> void:
	ctl.draw_rect(Rect2(p + Vector2(-sz * 0.12, 0), Vector2(sz * 0.24, sz * 0.4)), Color(0.35, 0.22, 0.1))
	var pts := PackedVector2Array([p + Vector2(0, -sz * 1.1), p + Vector2(-sz * 0.5, 0.02 * sz), p + Vector2(sz * 0.5, 0.02 * sz)])
	_poly(pts, Color(0.16, 0.42, 0.2), Color(0.06, 0.2, 0.08))


func _arrow(pos: Vector2, dir: Vector2, size: float, col: Color) -> void:
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var pts := PackedVector2Array([pos + d * size, pos - d * size * 0.7 + n * size * 0.65, pos - d * size * 0.3, pos - d * size * 0.7 - n * size * 0.65])
	ctl.draw_colored_polygon(pts, col)
	ctl.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0, 0, 0, 0.8), 2.0)


func _house(pos: Vector2, size: float) -> void:
	var body := PackedVector2Array([pos + Vector2(-size, 0), pos + Vector2(size, 0), pos + Vector2(size, size * 1.2), pos + Vector2(-size, size * 1.2)])
	_poly(body, Color(0.95, 0.85, 0.6))
	_poly(PackedVector2Array([pos + Vector2(-size * 1.3, 0), pos + Vector2(0, -size * 1.1), pos + Vector2(size * 1.3, 0)]), Color(0.8, 0.2, 0.2))


func _dog(p: Vector2, sz: float) -> void:
	ctl.draw_colored_polygon(PackedVector2Array([p + Vector2(-sz, -sz * 0.4), p + Vector2(-sz * 1.25, sz * 0.7), p + Vector2(-sz * 0.4, sz * 0.2)]), Color(0.45, 0.28, 0.14))
	ctl.draw_colored_polygon(PackedVector2Array([p + Vector2(sz, -sz * 0.4), p + Vector2(sz * 1.25, sz * 0.7), p + Vector2(sz * 0.4, sz * 0.2)]), Color(0.45, 0.28, 0.14))
	ctl.draw_circle(p, sz, Color(0.86, 0.66, 0.4))
	ctl.draw_arc(p, sz, 0, TAU, 20, INK, 1.5)
	ctl.draw_circle(p + Vector2(-sz * 0.35, -sz * 0.15), sz * 0.14, INK)
	ctl.draw_circle(p + Vector2(sz * 0.35, -sz * 0.15), sz * 0.14, INK)
	ctl.draw_circle(p + Vector2(0, sz * 0.25), sz * 0.2, INK)


func _skull(p: Vector2, sz: float) -> void:
	ctl.draw_circle(p, sz, Color(0.95, 0.94, 0.88))
	ctl.draw_circle(p + Vector2(-sz * 0.38, -sz * 0.1), sz * 0.24, INK)
	ctl.draw_circle(p + Vector2(sz * 0.38, -sz * 0.1), sz * 0.24, INK)
	ctl.draw_rect(Rect2(p + Vector2(-sz * 0.4, sz * 0.5), Vector2(sz * 0.8, sz * 0.5)), Color(0.95, 0.94, 0.88))


func _draw_map() -> void:
	if not is_open:
		return
	_build_icons()
	_layout()
	var vs := ctl.size
	ctl.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.07, 0.05, 0.03, 0.94))
	var r := _rect()
	var cs := _center_span()
	var c: Vector2 = cs["c"]
	var span: float = cs["span"]
	_build_tex(c, span)
	var k := r.size.x / span          # píxeles por metro
	# marco de pergamino
	ctl.draw_rect(r.grow(14.0), Color(0.36, 0.22, 0.1))
	ctl.draw_rect(r.grow(10.0), Color(0.82, 0.7, 0.45))
	ctl.draw_rect(r.grow(6.0), Color(0.5, 0.33, 0.15))
	ctl.draw_texture_rect(_tex, r, false, Color(1.0, 0.97, 0.88))
	# todo lo siguiente se recorta al mapa: se dibuja y luego se tapa con el marco
	# montañas gigantes (de atrás hacia adelante)
	for m in _mounts:
		var p := _to_px(m["p"], c, span, r)
		var ms: float = float(m["s"]) * k
		var w := clampf(ms * 1.5, 9.0, 80.0)
		var h := clampf(ms * 1.25, 9.0, 70.0)
		if r.grow(-w).has_point(p):
			_mountain(p, w, h, float(m["m"]) > 0.55)
	if k > 0.5:
		for tp in _trees:
			var p2 := _to_px(tp, c, span, r)
			if r.grow(-10.0).has_point(p2):
				_tree(p2, clampf(7.0 * k, 6.0, 14.0))
	# niebla en la falda de la montaña
	for q in range(9):
		var tt := 0.40 + float(q) * 0.028
		var fp := Route.point_at(tt)
		var off := Vector2(sin(float(q) * 2.1 + _clock * 0.15) * 22.0, cos(float(q) * 1.7) * 18.0)
		var fpx := _to_px(fp + off, c, span, r)
		if r.has_point(fpx):
			ctl.draw_circle(fpx, clampf(48.0 * k, 16.0, 70.0), Color(1, 1, 1, 0.16))
			ctl.draw_circle(fpx + Vector2(10, -6), clampf(30.0 * k, 10.0, 44.0), Color(1, 1, 1, 0.12))
	# lava con brillo pulsante
	for lv in Route.lava_centers():
		var lp := _to_px(Vector2(lv.x, lv.y), c, span, r)
		if r.has_point(lp):
			var pul := 0.75 + 0.25 * sin(_clock * 3.0 + lv.x)
			ctl.draw_circle(lp, lv.z * k * 2.4, Color(1.0, 0.4, 0.1, 0.20 * pul))
			ctl.draw_circle(lp, lv.z * k * 1.3, Color(1.0, 0.3, 0.05, 0.85))
			ctl.draw_circle(lp + Vector2(2, -2), lv.z * k * 0.7, Color(1.0, 0.8, 0.25, 0.9 * pul))
	# acantilados: bordes dentados y huecos
	var cp0 := _to_px(Route.CLIFF_CENTER, c, span, r)
	if r.has_point(cp0):
		for q2 in range(7):
			var a0 := float(q2) * 0.9 + 0.3
			var b0 := cp0 + Vector2(cos(a0), sin(a0)) * Route.CLIFF_RADIUS * k * 0.85
			ctl.draw_polyline(PackedVector2Array([b0, b0 + Vector2(5, 4), b0 + Vector2(1, 9), b0 + Vector2(7, 13)]), INK, 2.0)
		for q3 in range(5):
			var pp := cp0 + Vector2(cos(float(q3) * 1.3), sin(float(q3) * 1.3)) * Route.CLIFF_RADIUS * k * 0.45
			ctl.draw_rect(Rect2(pp - Vector2(4, 3), Vector2(8, 6)), Color(0.55, 0.52, 0.48))
			ctl.draw_rect(Rect2(pp - Vector2(4, 3), Vector2(8, 6)), INK, false, 1.0)
	# sendero: base clara + borde + línea punteada
	var pts := PackedVector2Array()
	for q4 in range(0, 101):
		pts.append(_to_px(Route.point_at(float(q4) / 100.0), c, span, r))
	ctl.draw_polyline(pts, Color(0.2, 0.1, 0.03, 0.9), 11.0, true)
	ctl.draw_polyline(pts, Color(0.93, 0.82, 0.55), 7.0, true)
	for q5 in range(0, 100):
		if q5 % 3 == 0:
			ctl.draw_line(pts[q5], pts[q5 + 1], Color(0.75, 0.15, 0.1), 3.0)
	for q6 in range(1, 6):
		var tt2 := float(q6) * 0.16
		var ap := _to_px(Route.point_at(tt2), c, span, r)
		if r.has_point(ap):
			_arrow(ap, Route.dir_at(tt2), 9.0, Color(1.0, 0.85, 0.3))
	# antorchas que marcan el camino de la falda hacia las montañas
	for q7 in range(0, 12):
		var tt3 := 0.46 + float(q7) * 0.035
		var tp3 := _to_px(Route.point_at(tt3) + Route.dir_at(tt3).orthogonal() * 4.0, c, span, r)
		if r.has_point(tp3):
			var fl := 0.8 + 0.2 * sin(_clock * 9.0 + float(q7))
			ctl.draw_circle(tp3, 6.0 * fl, Color(1.0, 0.7, 0.2, 0.35))
			ctl.draw_circle(tp3, 2.8, Color(1.0, 0.85, 0.3))
	# esqueletos cerca del destino
	for sk in [Vector2(-22, 18), Vector2(-8, 30), Vector2(20, 26), Vector2(-30, -6)]:
		var sp := _to_px(Route.DEST + sk * 0.8, c, span, r)
		if r.has_point(sp):
			_skull(sp, clampf(6.0 * k + 2.0, 5.0, 9.0))
	# nombres de las regiones
	for z in Route.ZONES:
		var tm := (float(z["t0"]) + float(z["t1"])) * 0.5
		var zp := _to_px(Route.point_at(tm), c, span, r) + Vector2(14, -16)
		if r.grow(-40.0).has_point(zp) and (view_i == 0 or k > 0.9):
			var nm := str(z["name"])
			var tw := _text_w(nm, 18)
			ctl.draw_rect(Rect2(zp + Vector2(-6, -17), Vector2(tw + 12, 24)), Color(0.96, 0.9, 0.7, 0.88))
			ctl.draw_rect(Rect2(zp + Vector2(-6, -17), Vector2(tw + 12, 24)), INK, false, 1.5)
			_text(zp, nm, 18, INK, Color(1, 1, 1, 0.0))
	# destino: Candy
	var dp := _to_px(Route.DEST, c, span, r)
	if r.has_point(dp):
		var pr := 22.0 + 5.0 * sin(_clock * 3.0)
		ctl.draw_arc(dp, pr, 0, TAU, 28, Color(0.9, 0.1, 0.1, 0.8), 3.0)
		ctl.draw_line(dp + Vector2(-16, -16), dp + Vector2(16, 16), Color(0.85, 0.05, 0.05), 6.0)
		ctl.draw_line(dp + Vector2(-16, 16), dp + Vector2(16, -16), Color(0.85, 0.05, 0.05), 6.0)
		_dog(dp + Vector2(0, -34), 13.0)
		_text(dp + Vector2(18, 38), "Candy", 22, Color(1, 0.93, 0.7))
	# casa y Juli
	var home := Vector2(st.home_pos.x, st.home_pos.z)
	var hp := _to_px(home, c, span, r)
	if r.grow(-14.0).has_point(hp):
		_house(hp + Vector2(0, -6), 11.0)
		_text(hp + Vector2(16, 18), "Casa", 20, Color(1, 1, 1))
	else:
		var dir := (hp - r.get_center()).normalized()
		var e := r.get_center() + dir * (r.size.x * 0.5 - 28.0)
		e = Vector2(clampf(e.x, r.position.x + 22.0, r.end.x - 22.0), clampf(e.y, r.position.y + 22.0, r.end.y - 22.0))
		_arrow(e, dir, 16.0, Color(1.0, 0.85, 0.2))
		_text(e + Vector2(-16, -22), "Casa", 18, Color(1, 0.95, 0.6))
	var pl: Vector3 = s.player.global_position
	var pp2 := _to_px(Vector2(pl.x, pl.z), c, span, r)
	var cam := get_viewport().get_camera_3d()
	var fwd := Vector2(0, -1)
	if cam != null:
		var f3 := -cam.global_transform.basis.z
		if Vector2(f3.x, f3.z).length() > 0.05:
			fwd = Vector2(f3.x, f3.z).normalized()
	if r.has_point(pp2):
		ctl.draw_circle(pp2, 15.0, Color(0.2, 0.9, 1.0, 0.25))
		_arrow(pp2, fwd, 13.0, Color(0.2, 0.9, 1.0))
		_text(pp2 + Vector2(14, -10), "Juli", 18, Color(0.8, 1, 1))
	# viñeta: oscurece los bordes
	for q8 in range(10):
		var al := 0.30 * (1.0 - float(q8) / 10.0)
		var ins := float(q8) * 3.0
		ctl.draw_rect(Rect2(r.position + Vector2(ins, ins), r.size - Vector2(ins, ins) * 2.0), Color(0.25, 0.15, 0.05, al), false, 3.0)
	ctl.draw_rect(r, INK, false, 3.0)
	# rosa de los vientos
	var rc := r.position + Vector2(52, 54)
	ctl.draw_circle(rc, 38.0, Color(0.96, 0.9, 0.7, 0.85))
	ctl.draw_arc(rc, 38.0, 0, TAU, 32, INK, 2.0)
	var star := PackedVector2Array()
	for q9 in range(8):
		var an := float(q9) * PI / 4.0 - PI / 2.0
		var rad := 34.0 if q9 % 2 == 0 else 15.0
		star.append(rc + Vector2(cos(an), sin(an)) * rad)
		var an2 := an + PI / 8.0
		star.append(rc + Vector2(cos(an2), sin(an2)) * 8.0)
	ctl.draw_colored_polygon(star, Color(0.75, 0.2, 0.15))
	var star_l := star.duplicate()
	star_l.append(star[0])
	ctl.draw_polyline(star_l, INK, 1.2)
	_text(rc + Vector2(-6, -42), "N", 18, Color(1, 1, 1))
	# título y barra de escala
	var title := "Mapa del rescate de Candy"
	_text(Vector2(vs.x * 0.5 - _text_w(title, 30) * 0.5, 56.0), title, 30, Color(1, 0.92, 0.7))
	var sc_m := 100.0
	var sc_px := sc_m * k
	var sy := r.end.y - 18.0
	ctl.draw_rect(Rect2(Vector2(r.end.x - sc_px - 24.0, sy), Vector2(sc_px, 6.0)), INK)
	_text(Vector2(r.end.x - sc_px - 24.0, sy - 6.0), "100 m", 16, Color(1, 1, 1))
	# progreso e indicaciones
	var nr: Dictionary = Route.nearest(Vector2(pl.x, pl.z))
	var tcur: float = nr["t"]
	var to_c := Route.DEST - Vector2(pl.x, pl.z)
	var l1 := "Región: %s · avance %d%%" % [Route.zone_name(tcur), int(tcur * 100.0)]
	var l2 := "Candy: %d m al %s" % [int(to_c.length()), _dir_name(to_c.x, to_c.y)]
	var dh := home - Vector2(pl.x, pl.z)
	var l3 := "Casa: %d m al %s" % [int(dh.length()), _dir_name(dh.x, dh.y)]
	var ty := r.end.y - 78.0
	ctl.draw_rect(Rect2(Vector2(r.position.x + 8.0, ty - 22.0), Vector2(_text_w(l1, 20) + 20.0, 92.0)), Color(0.96, 0.9, 0.7, 0.82))
	ctl.draw_rect(Rect2(Vector2(r.position.x + 8.0, ty - 22.0), Vector2(_text_w(l1, 20) + 20.0, 92.0)), INK, false, 1.5)
	_text(Vector2(r.position.x + 18.0, ty), l1, 20, INK, Color(1, 1, 1, 0.0))
	_text(Vector2(r.position.x + 18.0, ty + 26.0), l2, 20, Color(0.6, 0.05, 0.05), Color(1, 1, 1, 0.0))
	_text(Vector2(r.position.x + 18.0, ty + 52.0), l3, 20, INK, Color(1, 1, 1, 0.0))
