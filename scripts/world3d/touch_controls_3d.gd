extends CanvasLayer
## Controles táctiles para 3D: joystick flotante (izquierda), arrastrar para girar la cámara
## (derecha), botones SALTAR y ACCIÓN. En PC, el mouse hace de dedo (emulate_touch_from_mouse).

signal look(rel: Vector2)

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
		{"action": "interact", "label": "ACCIÓN", "center": Vector2(s.x - 285, s.y - 105), "radius": 62.0},
		{"action": "hit", "label": "GOLPE", "center": Vector2(s.x - 200, s.y - 270), "radius": 62.0},
		{"action": "place", "label": "PONER", "center": Vector2(s.x - 345, s.y - 245), "radius": 56.0},
	]


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var s := get_size()
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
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
		else:
			if event.index == _joy_idx:
				_joy_idx = -1
				move_vector = Vector2.ZERO
			elif event.index == _look_idx:
				_look_idx = -1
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
			look.emit(event.relative)


func _exit_tree() -> void:
	for a in _btn_idx.values():
		Input.action_release(a)


func hide_controls() -> void:
	visible = false
	move_vector = Vector2.ZERO
	_joy_idx = -1
	_look_idx = -1
	for a in _btn_idx.values():
		Input.action_release(a)
	_btn_idx.clear()


func show_controls() -> void:
	visible = true
	_overlay.queue_redraw()
