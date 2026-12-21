extends RefCounted
## Carga opcional de modelos 3D (.glb/.fbx) hechos en Blender, Mixamo o generadores de IA. Si el archivo NO existe, no pasa nada y el juego usa
## el modelo procedural de siempre (Juli y Candy actuales). Animaciones por nombre: idle, walk, run, jump, sit.

const YAW := 180.0   # los .glb miran a +Z; el juego espera -Z. Si se ve de espaldas, cambia a 0.0

static func _find_file(base: String) -> String:
	for ext in [".glb", ".gltf", ".fbx"]:
		if ResourceLoader.exists(base + ext):
			return base + ext
	return ""


static func _inst(path: String) -> Node3D:
	if path == "":
		return null
	var ps = load(path)
	if not (ps is PackedScene):
		return null
	return (ps as PackedScene).instantiate() as Node3D


## base = ruta sin extensión, p. ej. "res://assets/models/juli". Acepta .glb/.gltf/.fbx.
## Animaciones: dentro del mismo archivo (nombres con idle/walk/run/jump/sit) o en archivos aparte
## con el mismo esqueleto (estilo Mixamo): juli_idle, juli_walk, juli_run, juli_jump, juli_sit.
static func attach(owner: Node3D, base: String) -> Dictionary:
	var inst := _inst(_find_file(base))
	if inst == null:
		return {}
	inst.rotation_degrees.y = YAW
	owner.add_child(inst)
	var ap: AnimationPlayer = _find_player(inst)
	if ap == null:
		ap = AnimationPlayer.new()
		inst.add_child(ap)
	var lib: AnimationLibrary = ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	var names := {}
	for a in ap.get_animation_list():
		var low := String(a).to_lower()
		for key in ["idle", "walk", "run", "jump", "sit"]:
			if low.contains(key) and not names.has(key):
				names[key] = String(a)
	for key in ["idle", "walk", "run", "jump", "sit"]:
		if names.has(key):
			continue
		var extra := _inst(_find_file(base + "_" + key))
		if extra == null:
			continue
		var eap := _find_player(extra)
		if eap != null:
			for an in eap.get_animation_list():
				if String(an) != "RESET":
					lib.add_animation(key, eap.get_animation(an).duplicate())
					names[key] = key
					break
		extra.free()
	for key in names.keys():
		var anim := ap.get_animation(names[key])
		if anim != null and key != "jump":
			anim.loop_mode = Animation.LOOP_LINEAR
	return {"node": inst, "player": ap, "names": names, "cur": ""}


static func _find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var r := _find_player(c)
		if r != null:
			return r
	return null


## Elige la animación según el estado. Devuelve true si hay modelo .glb activo.
static func drive(g: Dictionary, speed: float, on_floor: bool, vy: float, running: bool, idle_time: float = 0.0) -> void:
	var ap: AnimationPlayer = g.get("player")
	if ap == null:
		return
	var names: Dictionary = g["names"]
	var want := "idle"
	if not on_floor:
		want = "jump"
	elif speed > 0.25:
		want = "run" if running else "walk"
	elif idle_time > 2.2 and names.has("sit"):
		want = "sit"
	if not names.has(want):
		want = "walk" if (want == "run" and names.has("walk")) else "idle"
	if not names.has(want):
		return
	if g["cur"] != want:
		g["cur"] = want
		ap.play(names[want], 0.15)
