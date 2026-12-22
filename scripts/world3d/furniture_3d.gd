extends Node
## Cama (dormir), silla (sentarse) y estante (guarda cosas, se usa como cofre).

const BW := preload("res://scripts/world3d/block_world.gd")

var s: Node
var seated := false
var seat_cell := Vector3i.ZERO
var stand_btn: Button
var fade: ColorRect
var _sleeping := false


func setup(surv: Node, hud: Node) -> void:
	s = surv
	stand_btn = Button.new()
	stand_btn.text = "Levantarse"
	stand_btn.focus_mode = Control.FOCUS_NONE
	stand_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	stand_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stand_btn.position = Vector2(-90, -300)
	stand_btn.size = Vector2(180, 56)
	stand_btn.offset_left = -90
	stand_btn.offset_right = 90
	stand_btn.offset_top = -330
	stand_btn.offset_bottom = -274
	stand_btn.add_theme_font_size_override("font_size", 22)
	stand_btn.visible = false
	stand_btn.pressed.connect(stand)
	hud.add_child(stand_btn)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.visible = false
	hud.add_child(fade)


func _dir(param: int) -> Vector3:
	return [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][param & 3]


func _process(_d: float) -> void:
	if seated and (not s.blocks.has_block(seat_cell) or s.blocks.get_id(seat_cell) != BW.CHAIR):
		stand()


## Devuelve true si el bloque tiene función de mueble.
func use(cell: Vector3i, id: int) -> bool:
	if id == BW.BED:
		_sleep()
		return true
	if id == BW.CHAIR:
		_sit(cell)
		return true
	if id == BW.SHELF:
		s._open_chest(cell)
		return true
	return false


func _sit(cell: Vector3i) -> void:
	if seated or _sleeping or not s.player.control_enabled or s.panel_open or s.level._busy:
		return
	var d := _dir(s.blocks.get_param(cell))
	seated = true
	seat_cell = cell
	s.player.control_enabled = false
	s.player.velocity = Vector3.ZERO
	s.player.global_position = Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	s.player.model.rotation.y = atan2(-d.x, -d.z)
	stand_btn.visible = true
	s._toast("Sentada · toca Levantarse")


func stand() -> void:
	if not seated:
		return
	seated = false
	stand_btn.visible = false
	var d := _dir(s.blocks.get_param(seat_cell)) if s.blocks.has_block(seat_cell) else Vector3.ZERO
	s.player.global_position = Vector3(seat_cell) + Vector3(0.5, 0.1, 0.5) + d * 0.95
	s.player.velocity = Vector3.ZERO
	s.player.control_enabled = true


func _sleep() -> void:
	if _sleeping or seated or not s.player.control_enabled or s.panel_open or s.level._busy:
		return
	var dn = s.level.get("daynight")
	if dn == null:
		return
	var night: bool = float(dn.t) >= 0.55 or float(dn.t) < 0.02
	if not night and not s.test_mode and not s.creative_on:
		s._toast("Solo puedes dormir de noche")
		return
	_sleeping = true
	s.player.control_enabled = false
	s.level.touch.hide_controls()
	fade.visible = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.2)
	tw.tween_interval(0.6)
	tw.tween_callback(_wake)
	tw.tween_property(fade, "color:a", 0.0, 1.4)
	tw.tween_callback(_end_sleep)


func _wake() -> void:
	var dn = s.level.get("daynight")
	if dn != null:
		dn.t = 0.02
	if s.health != null:
		s.health.heal(20.0)
	s._toast("Buenos días · descansaste")


func _end_sleep() -> void:
	fade.visible = false
	_sleeping = false
	s.player.control_enabled = true
	s.level.touch.show_controls()
