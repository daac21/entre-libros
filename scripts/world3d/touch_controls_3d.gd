extends CanvasLayer
## Controles táctiles para 3D: joystick flotante (izquierda), botón SALTAR y la mitad derecha
## de la pantalla como superficie de interacción directa con el mundo:
##   · arrastrar = mirar          · toque corto = tap (usar / abrir / colocar)
##   · mantener quieto = hold (romper / recolectar), el dedo sigue la mira
## En PC, el mouse hace de dedo (emulate_touch_from_mouse).

signal look(rel: Vector2)
signal tap(pos: Vector2)
signal hold_begin(pos: Vector2)
signal hold_update(pos: Vector2)
signal hold_end()

const HOLD_TIME := 0.35
const TAP_SLOP := 14.0

var ui_blockers: Array = []       # Controls de la interfaz: los toques sobre ellos no llegan al mundo
var hold_looks := false           # true (primera persona): mantener + arrastrar también gira la cámara
var _look_start := Vector2.ZERO
var _look_pos := Vector2.ZERO
var _look_t := 0.0
var _look_moved := false
var _hold := false

var move_vector := Vector2.ZERO
var _joy_idx := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_idx := -1
var _btn_idx := {}
var _overlay: Control


class Overlay extends Control:
	var owner_tc

	func _draw() -> void:
		var s: Vector2 = owner_tc.get_size()
		var font := ThemeDB.fallback_font
		var home := Vector2(170, s.y - 170)
		var base: Vector2 = owner_tc._joy_origin if owner_tc._joy_idx != -1 else home
		var knob: Vector2 = base + (owner_tc._joy_pos - owner_tc._joy_origin).limit_length(110.0) if owner_tc._joy_idx != -1 else home
		draw_circle(base, 120.0, Color(1, 1, 1, 0.10))
		draw_arc(base, 120.0, 0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(knob, 52.0, Color(1, 1, 1, 0.30 if owner_tc._joy_idx != -1 else 0.2))
		for b in owner_tc.buttons():
			var down: bool = b["action"] in owner_tc._btn_idx.values()
			draw_circle(b["center"], b["radius"], Color(1, 1, 1, 0.38 if down else 0.18))
			draw_arc(b["center"], b["radius"], 0, TAU, 32, Color(1, 1, 1, 0.45), 3.0)
			draw_string(font, b["center"] + Vector2(-b["radius"], 8), b["label"], HORIZONTAL_ALIGNMENT_CENTER, b["radius"] * 2.0, 22, Color.WHITE)


func _ready() -> void:
	layer = 10
	_overlay = Overlay.new()
	_overlay.owner_tc = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	get_viewport().size_changed.connect(_overlay.queue_redraw)


func get_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func buttons() -> Array:
	var s := get_size()
	return [
		{"action": "jump", "label": "SALTAR", "center": Vector2(s.x - 120, s.y - 130), "radius": 74.0},
	]


func _over_ui(p: Vector2) -> bool:
	for c in ui_blockers:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return true
	return false


func _process(delta: float) -> void:
	if _look_idx == -1:
		return
	_look_t += delta
	if not _hold and not _look_moved and _look_t >= HOLD_TIME:
		_hold = true
		hold_begin.emit(_look_pos)


func _end_look() -> void:
	if _hold:
		hold_end.emit()
	elif not _look_moved and _look_t < HOLD_TIME:
		tap.emit(_look_pos)
	_hold = false
	_look_moved = false
	_look_idx = -1


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var s := get_size()
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if _over_ui(p):
				return
			for b in buttons():
				if p.distance_to(b["center"]) <= b["radius"] + 12.0:
					_btn_idx[event.index] = b["action"]
					Input.action_press(b["action"])
					_overlay.queue_redraw()
					return
			if p.x < s.x * 0.42 and p.y > s.y * 0.3 and _joy_idx == -1:
				_joy_idx = event.index
				_joy_origin = p
				_joy_pos = p
				_overlay.queue_redraw()
			elif p.y < 90.0 and p.x > s.x - 1000.0:
				pass  # botones del HUD
			elif _look_idx == -1 and p.x >= s.x * 0.42:
				_look_idx = event.index
				_look_start = p
				_look_pos = p
				_look_t = 0.0
				_look_moved = false
				_hold = false
		else:
			if event.index == _joy_idx:
				_joy_idx = -1
				move_vector = Vector2.ZERO
			elif event.index == _look_idx:
				_end_look()
			elif _btn_idx.has(event.index):
				Input.action_release(_btn_idx[event.index])
				_btn_idx.erase(event.index)
			_overlay.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _joy_idx:
			_joy_pos = event.position
			move_vector = ((_joy_pos - _joy_origin).limit_length(110.0)) / 110.0
			_overlay.queue_redraw()
		elif event.index == _look_idx:
			_look_pos = event.position
			if _hold:
				hold_update.emit(_look_pos)
				if hold_looks:
					look.emit(event.relative)
			else:
				if not _look_moved and _look_pos.distance_to(_look_start) > TAP_SLOP:
					_look_moved = true
				if _look_moved:
					look.emit(event.relative)


func _exit_tree() -> void:
	for a in _btn_idx.values():
		Input.action_release(a)


func hide_controls() -> void:
	visible = false
	move_vector = Vector2.ZERO
	_joy_idx = -1
	if _hold:
		hold_end.emit()
	_hold = false
	_look_moved = false
	_look_idx = -1
	for a in _btn_idx.values():
		Input.action_release(a)
	_btn_idx.clear()


func show_controls() -> void:
	visible = true
	_overlay.queue_redraw()
