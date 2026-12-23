extends CanvasLayer
## Controles táctiles estilo Minecraft Bedrock (sin joystick): cruz de 4 botones a la izquierda,
## SALTAR / PICAR / USAR a la derecha y el resto de la pantalla para mirar. Multitoque real:
## cada dedo se sigue por su índice (caminar + mirar + saltar + picar a la vez).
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
var hold_looks := false:
	set(v):
		hold_looks = v
		if _overlay:
			_overlay.queue_redraw()
#          # true (primera persona): mantener + arrastrar también gira la cámara
var _look_start := Vector2.ZERO
var _look_pos := Vector2.ZERO
var _look_t := 0.0
var _look_moved := false
var _hold := false

var move_vector := Vector2.ZERO
var auto_jump := true
var run_on := false
var btn_scale := 1.0           # 0.8 pequeños · 1.0 medianos · 1.25 grandes
var _last_up := -1000
var fly_buttons := false:
	set(v):
		if fly_buttons != v:
			fly_buttons = v
			if _overlay:
				_overlay.queue_redraw()
var _look_idx := -1
var _btn_idx := {}          # índice de dedo -> acción del botón
var _overlay: Control


class Overlay extends Control:
	var owner_tc

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for b in owner_tc.buttons():
			var down: bool = b["action"] in owner_tc._btn_idx.values()
			var on: bool = down or owner_tc.is_on(b["action"])
			draw_circle(b["center"], b["radius"], Color(1, 1, 1, 0.38 if on else 0.16))
			draw_arc(b["center"], b["radius"], 0, TAU, 32, Color(1, 1, 1, 0.5), 3.0)
			var act: String = b["action"]
			if act in ["up", "down", "left", "right"]:
				var k: float = b["radius"] * 0.42
				var d := Vector2(0, -1) if act == "up" else (Vector2(0, 1) if act == "down" else (Vector2(-1, 0) if act == "left" else Vector2(1, 0)))
				var pr := Vector2(-d.y, d.x)
				var ctr: Vector2 = b["center"]
				draw_colored_polygon(PackedVector2Array([ctr + d * k, ctr - d * k * 0.7 + pr * k, ctr - d * k * 0.7 - pr * k]), Color(1, 1, 1, 0.9))
			else:
				draw_string(font, b["center"] + Vector2(-b["radius"], 8), b["label"], HORIZONTAL_ALIGNMENT_CENTER, b["radius"] * 2.0, b.get("fs", 22), Color.WHITE)


func _ready() -> void:
	layer = 10
	# En pantallas táctiles el dedo ya llega como toque: sin esto Safari lo duplica como ratón y la cámara enloquece
	if DisplayServer.is_touchscreen_available():
		Input.set("emulate_touch_from_mouse", false)
	_overlay = Overlay.new()
	_overlay.owner_tc = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	get_viewport().size_changed.connect(_overlay.queue_redraw)


func get_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func is_on(action: String) -> bool:
	return (action == "auto" and auto_jump) or (action == "up" and run_on)


func set_btn_scale(k: float) -> void:
	btn_scale = k
	if _overlay:
		_overlay.queue_redraw()


func buttons() -> Array:
	var s := get_size()
	var k := btn_scale
	var c := Vector2(80.0 + 110.0 * k, s.y - 80.0 - 110.0 * k)
	var o := 112.0 * k
	var r := 54.0 * k
	var out := [
		{"action": "up", "label": "▲", "center": c + Vector2(0, -o), "radius": r},
		{"action": "down", "label": "▼", "center": c + Vector2(0, o), "radius": r},
		{"action": "left", "label": "◀", "center": c + Vector2(-o, 0), "radius": r},
		{"action": "right", "label": "▶", "center": c + Vector2(o, 0), "radius": r},
		{"action": "auto", "label": "AUTO", "center": Vector2(s.x - 30.0 - 40.0 * k, 110.0 + 40.0 * k), "radius": 40.0 * k, "fs": int(15.0 * k)},
		{"action": "jump", "label": "SALTAR", "center": Vector2(s.x - 50.0 - 70.0 * k, s.y - 60.0 - 70.0 * k), "radius": 70.0 * k, "fs": int(22.0 * k)},
	]
	if fly_buttons:
		out.append({"action": "fly_down", "label": "BAJAR", "center": Vector2(s.x - 190.0 - 100.0 * k, s.y - 170.0 - 100.0 * k), "radius": 50.0 * k, "fs": int(18.0 * k)})
	return out


func _button_at(p: Vector2) -> Dictionary:
	for b in buttons():
		if p.distance_to(b["center"]) <= b["radius"] + 8.0:
			return b
	return {}


func _recalc_move() -> void:
	var v := Vector2.ZERO
	for a in _btn_idx.values():
		match a:
			"up": v.y -= 1.0
			"down": v.y += 1.0
			"left": v.x -= 1.0
			"right": v.x += 1.0
	move_vector = v.limit_length(1.0)
	if not ("up" in _btn_idx.values()):
		run_on = false          # al soltar avanzar, vuelve a caminar


func _press(a: String) -> void:
	match a:
		"jump": Input.action_press("jump")
		"fly_down": Input.action_press("fly_down")
		"auto": auto_jump = not auto_jump
		"up":
			# doble toque rápido sobre avanzar = correr (mantén presionado); un toque = caminar
			var now := Time.get_ticks_msec()
			run_on = (now - _last_up) < 380
			_last_up = now
		"mine": hold_begin.emit(get_size() * 0.5)
		"use": tap.emit(get_size() * 0.5)


func _release(a: String) -> void:
	if a == "jump" or a == "fly_down":
		Input.action_release(a)
	elif a == "mine":
		hold_end.emit()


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
		hold_begin.emit(get_size() * 0.5 if hold_looks else _look_pos)


func _end_look() -> void:
	if _hold:
		hold_end.emit()
	elif not _look_moved and _look_t < HOLD_TIME:
		tap.emit(get_size() * 0.5 if hold_looks else _look_pos)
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
			var b := _button_at(p)
			if not b.is_empty():
				_btn_idx[event.index] = b["action"]
				_press(b["action"])
				_recalc_move()
				_overlay.queue_redraw()
				return
			if p.y < 90.0 and p.x > s.x - 1000.0:
				return  # botones del HUD
			if _look_idx == -1:
				_look_idx = event.index
				_look_start = p
				_look_pos = p
				_look_t = 0.0
				_look_moved = false
				_hold = false
		else:
			if event.index == _look_idx:
				_end_look()
			elif _btn_idx.has(event.index):
				_release(_btn_idx[event.index])
				_btn_idx.erase(event.index)
				_recalc_move()
			_overlay.queue_redraw()
	elif event is InputEventScreenDrag:
		if _btn_idx.has(event.index):
			# deslizar el dedo de una flecha a otra cambia la dirección
			var cur: String = _btn_idx[event.index]
			if cur in ["up", "down", "left", "right"]:
				var nb := _button_at(event.position)
				if not nb.is_empty() and nb["action"] != cur and nb["action"] in ["up", "down", "left", "right"]:
					_btn_idx[event.index] = nb["action"]
					_recalc_move()
					_overlay.queue_redraw()
		elif event.index == _look_idx:
			var rel: Vector2 = event.relative.limit_length(90.0)   # descarta saltos bruscos
			_look_pos = event.position
			if _hold:
				hold_update.emit(get_size() * 0.5 if hold_looks else _look_pos)
				if hold_looks:
					look.emit(rel)
			else:
				if not _look_moved and _look_pos.distance_to(_look_start) > TAP_SLOP:
					_look_moved = true
				if _look_moved:
					look.emit(rel)


func _exit_tree() -> void:
	Input.action_release("jump")
	Input.action_release("fly_down")


func hide_controls() -> void:
	visible = false
	move_vector = Vector2.ZERO
	if _hold:
		hold_end.emit()
	_hold = false
	_look_moved = false
	_look_idx = -1
	Input.action_release("jump")
	Input.action_release("fly_down")
	_btn_idx.clear()


func show_controls() -> void:
	visible = true
	_overlay.queue_redraw()
