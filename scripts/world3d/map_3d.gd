extends CanvasLayer
## Mapa del rescate: mundo visto desde arriba, casa como marcador PERMANENTE (no depende de Juli),
## flecha de Juli, ruta hacia donde se llevaron a Candy y brújula. Todo dibujado con polígonos.

const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const N := 96
const SPANS := [400.0, 1000.0]

var st: Node            # story_3d
var s: Node             # survival
var ctl: Control
var is_open := false
var zoom_i := 0
var center_home := true
var _img_key := ""
var _tex: ImageTexture
var _btn_close: Button
var _btn_zoom: Button
var _btn_center: Button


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
	_btn_center = _mk("Centro: Casa", _toggle_center)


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


func _toggle_center() -> void:
	center_home = not center_home
	_btn_center.text = "Centro: Casa" if center_home else "Centro: Juli"
	ctl.queue_redraw()


func _process(_d: float) -> void:
	if st != null and s != null and s.map_btn != null:
		s.map_btn.visible = st.has_map() and not is_open
	if is_open:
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
	_btn_zoom.position = Vector2(x0, y)
	_btn_center.position = Vector2(x0 + w + gap, y)
	_btn_close.position = Vector2(x0 + (w + gap) * 2.0, y)


func _center() -> Vector2:
	if center_home:
		return Vector2(st.home_pos.x, st.home_pos.z)
	var p: Vector3 = s.player.global_position
	return Vector2(p.x, p.z)


func _build_tex(c: Vector2, span: float) -> void:
	var key := "%d_%d_%d" % [zoom_i, int(c.x / 8.0), int(c.y / 8.0)]
	if key == _img_key and _tex != null:
		return
	_img_key = key
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for j in range(N):
		for i in range(N):
			var wx := c.x + ((float(i) + 0.5) / N - 0.5) * span
			var wz := c.y + ((float(j) + 0.5) / N - 0.5) * span
			img.set_pixel(i, j, _col(wx, wz))
	_tex = ImageTexture.create_from_image(img)


func _col(wx: float, wz: float) -> Color:
	var h: float = WorldGen.height(wx, wz, s.terrain.noise)
	var m := maxf(absf(wx), absf(wz))
	if m > 31.0 and m < 41.5 and h < -1.0:
		return Color(0.85, 0.35, 0.1)            # foso de lava de la isla
	if h < -0.8:
		var d := clampf(-h / 6.0, 0.0, 1.0)
		return Color(0.25, 0.5, 0.8).lerp(Color(0.1, 0.2, 0.5), d)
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


func _to_px(w: Vector2, c: Vector2, span: float, r: Rect2) -> Vector2:
	return r.position + Vector2((w.x - c.x) / span + 0.5, (w.y - c.y) / span + 0.5) * r.size.x


func _dir_name(dx: float, dz: float) -> String:
	var names := ["norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste"]
	var a := atan2(dx, -dz)
	var k := int(round(a / (PI / 4.0)))
	return names[((k % 8) + 8) % 8]


func _clip_pt(inside: Vector2, outside: Vector2, r: Rect2) -> Vector2:
	var p := outside
	for _i in range(24):
		if r.has_point(p):
			break
		p = inside.lerp(p, 0.8)
	return p


func _arrow(pos: Vector2, dir: Vector2, size: float, col: Color) -> void:
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var pts := PackedVector2Array([pos + d * size, pos - d * size * 0.7 + n * size * 0.65, pos - d * size * 0.3, pos - d * size * 0.7 - n * size * 0.65])
	ctl.draw_colored_polygon(pts, col)
	ctl.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0, 0, 0, 0.8), 2.0)


func _house(pos: Vector2, size: float) -> void:
	var o := Color(0, 0, 0, 0.85)
	var body := PackedVector2Array([pos + Vector2(-size, 0), pos + Vector2(size, 0), pos + Vector2(size, size * 1.2), pos + Vector2(-size, size * 1.2)])
	ctl.draw_colored_polygon(body, Color(0.95, 0.85, 0.6))
	var roof := PackedVector2Array([pos + Vector2(-size * 1.3, 0), pos + Vector2(0, -size * 1.1), pos + Vector2(size * 1.3, 0)])
	ctl.draw_colored_polygon(roof, Color(0.8, 0.2, 0.2))
	ctl.draw_polyline(PackedVector2Array([body[0], body[3], body[2], body[1]]), o, 2.0)
	ctl.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), o, 2.0)


func _text(pos: Vector2, t: String, size: int, col: Color) -> void:
	var f := ThemeDB.fallback_font
	ctl.draw_string(f, pos + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8))
	ctl.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_map() -> void:
	if not is_open:
		return
	_layout()
	var vs := ctl.size
	ctl.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.08, 0.06, 0.04, 0.92))
	var r := _rect()
	var span: float = SPANS[zoom_i]
	var c := _center()
	_build_tex(c, span)
	ctl.draw_rect(r.grow(8.0), Color(0.45, 0.3, 0.15))
	ctl.draw_texture_rect(_tex, r, false, Color(1.0, 0.95, 0.82))
	ctl.draw_rect(r, Color(0.2, 0.12, 0.05), false, 3.0)
	_text(Vector2(r.position.x, 52.0), "Mapa del rescate", 30, Color(1, 0.92, 0.7))
	# casa (marcador permanente)
	var home := Vector2(st.home_pos.x, st.home_pos.z)
	var hp := _to_px(home, c, span, r)
	var inside := r.grow(-14.0).has_point(hp)
	# ruta hacia donde se llevaron a Candy
	var kd: Vector2 = st.KIDNAP_DIR.normalized()
	var far := home + kd * span * 3.0
	var fp := _to_px(far, c, span, r)
	if inside:
		var ep := _clip_pt(hp, fp, r.grow(-6.0))
		var total := ep.distance_to(hp)
		var d := (ep - hp).normalized()
		var k := 18.0
		while k < total - 22.0:
			ctl.draw_line(hp + d * k, hp + d * minf(k + 12.0, total - 22.0), Color(0.9, 0.1, 0.1), 4.0)
			k += 24.0
		_arrow(ep - d * 12.0, d, 14.0, Color(0.9, 0.1, 0.1))
	if inside:
		_house(hp + Vector2(0, -6), 11.0)
		_text(hp + Vector2(16, 18), "Casa", 20, Color(1, 1, 1))
	else:
		var e := _clip_pt(r.get_center(), hp, r.grow(-22.0))
		_arrow(e, (hp - r.get_center()).normalized(), 16.0, Color(1.0, 0.85, 0.2))
		_house(e + (r.get_center() - e).normalized() * 30.0, 9.0)
	# Juli
	var pl: Vector3 = s.player.global_position
	var pp := _to_px(Vector2(pl.x, pl.z), c, span, r)
	var cam := get_viewport().get_camera_3d()
	var fwd := Vector2(0, -1)
	if cam != null:
		var f3 := -cam.global_transform.basis.z
		if Vector2(f3.x, f3.z).length() > 0.05:
			fwd = Vector2(f3.x, f3.z).normalized()
	if r.has_point(pp):
		_arrow(pp, fwd, 13.0, Color(0.2, 0.9, 1.0))
		_text(pp + Vector2(14, -10), "Juli", 18, Color(0.8, 1, 1))
	# brújula
	var cc := r.position + Vector2(r.size.x - 40.0, 44.0)
	ctl.draw_circle(cc, 28.0, Color(0, 0, 0, 0.55))
	_arrow(cc + Vector2(0, -4), Vector2(0, -1), 14.0, Color(1, 0.3, 0.3))
	_text(cc + Vector2(-6, -30), "N", 18, Color(1, 1, 1))
	# textos de ayuda
	var dh := home - Vector2(pl.x, pl.z)
	var msg := "Casa: %d m al %s" % [int(dh.length()), _dir_name(dh.x, dh.y)]
	_text(Vector2(r.position.x + 12.0, r.end.y - 36.0), msg, 22, Color(1, 1, 1))
	_text(Vector2(r.position.x + 12.0, r.end.y - 10.0), "Se llevaron a Candy hacia el " + _dir_name(kd.x, kd.y) + " (ruta roja)", 20, Color(1, 0.6, 0.55))
