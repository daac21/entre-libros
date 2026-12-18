extends Node
## Crea las acciones de entrada (teclado para pruebas en PC).
## Los botones táctiles (Etapa 4) dispararán estas mismas acciones.

const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE],
	"interact": [KEY_E, KEY_F],
	"menu": [KEY_ESCAPE],
	"cam_left": [KEY_Q],
	"cam_right": [KEY_R],
	"run": [KEY_SHIFT],
}


func _ready() -> void:
	for action in ACTIONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
