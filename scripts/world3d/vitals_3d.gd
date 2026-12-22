extends Control
## Indicadores inferiores: barra de experiencia con nivel (izquierda) e iconos de hambre tipo muslo (derecha).
## Se dibuja por código (sin fuentes con símbolos raros). Encima de la barra rápida, sin tapar el escenario.

const MEAT := Color(0.93, 0.62, 0.42)
const MEAT_DARK := Color(0.78, 0.45, 0.30)
const BONE := Color(1.0, 0.96, 0.86)
const EMPTY := Color(1, 1, 1, 0.22)

var s: Node
var _hid := false
var _hh := false
var _last := ""


func setup(surv: Node, parent: Node) -> void:
	s = surv
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = -250
	offset_right = 250
	offset_top = -222
	offset_bottom = -152
	parent.add_child(self)


func _process(_d: float) -> void:
	if not _hid and s.hunger != null and s.hunger.get("bar") != null:
		s.hunger.bar.visible = false
		s.hunger.label.visible = false
		_hid = true
	if not _hh and s.health != null and s.health.get("bar") != null:
		var hb: Control = s.health.bar
		hb.get_parent().remove_child(hb)
		add_child(hb)
		hb.position = Vector2(0, 0)
		_hh = true
	var key := "%d|%d|%d" % [int(ceilf(s.hunger.value)) if s.hunger else 0, s.xp_level, int(s.xp_points * 4.0)]
	if key != _last:
		_last = key
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# --- experiencia (barra ancha bajo corazones y hambre, con el nivel dentro)
	var need: float = s.xp_need()
	var f: float = clampf(s.xp_points / need, 0.0, 1.0)
	var r := Rect2(0, 54, 500, 14)
	draw_rect(r, Color(0.1, 0.2, 0.12, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Color(0.55, 0.9, 0.45, 0.95))
	draw_rect(r, Color(1, 1, 1, 0.5), false, 2.0)
	var lv := str(s.xp_level)
	var w := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
	draw_string_outline(font, Vector2(250.0 - w * 0.5, 66), lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.1, 0.25, 0.1))
	draw_string(font, Vector2(250.0 - w * 0.5, 66), lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 1.0, 0.7))
	# --- hambre (10 muslos, 10 puntos cada uno)
	var hv: float = s.hunger.value if s.hunger else 100.0
	for i in 10:
		var c := Vector2(272.0 + float(i) * 23.0, 16.0)
		var full := hv >= float(i + 1) * 10.0 - 0.01
		var half := not full and hv >= float(i) * 10.0 + 5.0 - 0.01
		_drum(c, 1.0 if full else (0.5 if half else 0.0))


func _drum(c: Vector2, amount: float) -> void:
	# hueso
	draw_line(c + Vector2(3, 3), c + Vector2(8, 8), BONE if amount > 0.0 else EMPTY, 3.0)
	draw_circle(c + Vector2(9, 9), 2.4, BONE if amount > 0.0 else EMPTY)
	# carne
	if amount <= 0.0:
		draw_circle(c, 8.0, EMPTY)
		return
	draw_circle(c, 8.0, MEAT_DARK)
	if amount >= 1.0:
		draw_circle(c, 6.4, MEAT)
	else:
		draw_circle(c, 6.4, Color(1, 1, 1, 0.2))
		draw_rect(Rect2(c + Vector2(-6.4, -6.4), Vector2(6.4, 12.8)), MEAT)
