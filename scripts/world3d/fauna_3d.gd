extends Node
## Reparte animales alrededor de Juli: domésticos en praderas y en el prado de la isla, silvestres en bosques y montañas.

const Animal := preload("res://scripts/world3d/animal_3d.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")

const MAX_ANIMALS := 8
const DESPAWN := 75.0

var survival: Node
var terrain: Node3D
var blocks: Node3D
var player: CharacterBody3D
var daynight: Node
var _t := 4.0
var _first := true
var _pending: Array = []
var _pending_t := 0.0


func setup(surv: Node, ter: Node3D, bw: Node3D, pl: CharacterBody3D, dn: Node) -> void:
	survival = surv
	terrain = ter
	blocks = bw
	player = pl
	daynight = dn


## ¿Se puede caminar por ahí? (sin lava, agua ni mar)
func safe(x: float, z: float) -> bool:
	var m := maxf(absf(x), absf(z))
	if m < 46.0:
		if m > 26.5:
			return false
		return CabinBuilder.lake_dist(x, z) >= 2.5
	if WorldGen.river(x, z) > 0.25:
		return false
	return terrain.column_top(floori(x), floori(z)) >= 1


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or player == null:
		return
	_t = 2.5
	var count := 0
	var pp := player.global_position
	for n in get_tree().get_nodes_in_group("fauna3d"):
		var d := Vector2(n.global_position.x - pp.x, n.global_position.z - pp.z).length()
		var home_zone: bool = n.tamed or (n.is_dom() and maxf(absf(n.global_position.x), absf(n.global_position.z)) < 46.0)
		if d > DESPAWN and not home_zone:
			n.queue_free()
		else:
			count += 1
	if not _pending.is_empty():
		_pending_t += 2.5
		var rest: Array = []
		for e in _pending:
			if _loaded(float(e[1]), float(e[2])):
				if e.size() > 4:
					_spawn(str(e[0]), float(e[1]), float(e[2]), float(e[3]), int(e[4]) == 1)
				else:
					_spawn(str(e[0]), float(e[1]), float(e[2]))
			elif _pending_t < 40.0 or (e.size() > 4 and int(e[4]) == 1):
				rest.append(e)       # los domesticados esperan a que cargue su corral
		_pending = rest
	if _first:
		_first = false
		_spawn_island()
		return
	if count < MAX_ANIMALS and randf() < 0.5:
		_try_spawn()


func _loaded(wx: float, wz: float) -> bool:
	var k: Vector2i = terrain.key_of(floori(wx + 42.0), floori(wz + 42.0))
	return terrain.chunks.has(k)


func _spawn_island() -> void:
	# unas gallinas y una oveja en el prado, cerca de la cabaña
	for sp in ["gallina", "gallina", "oveja"]:
		for tries in 12:
			var a := randf() * TAU
			var r := randf_range(22.0, 30.0)
			var x := cos(a) * r
			var z := sin(a) * r
			if safe(x, z) and _loaded(x, z):
				_spawn(sp, x, z)
				break


func _try_spawn() -> void:
	var pp := player.global_position
	var a := randf() * TAU
	var dist := randf_range(24.0, 46.0)
	var x := pp.x + cos(a) * dist
	var z := pp.z + sin(a) * dist
	if not safe(x, z) or not _loaded(x, z):
		return
	var m := maxf(absf(x), absf(z))
	var pool: Array = []
	if m < 46.0:
		if m < 22.0:
			return
		pool = ["gallina", "gallina", "oveja", "cerdo", "cabra", "vaca"]
	else:
		var bio := WorldGen.biome(x, z)
		var tmp := WorldGen.temp(x, z)
		match bio:
			WorldGen.PRADERA:
				pool = ["gallina", "oveja", "oveja", "vaca", "vaca", "cerdo", "cabra", "conejo", "conejo"]
			WorldGen.BOSQUE:
				pool = ["ciervo", "ciervo", "ardilla", "ardilla", "conejo", "zorro"]
				if tmp < -0.1:
					pool.append("lobo")
			WorldGen.MONTANA:
				pool = ["cabra", "lobo", "conejo", "ciervo"]
			_:
				return
	var sp: String = pool[randi() % pool.size()]
	var herd := 1
	if sp in ["vaca", "oveja", "cerdo", "cabra", "gallina", "ciervo"]:
		herd = randi_range(1, 2)
	for i in herd:
		var ox := x + randf_range(-3.0, 3.0)
		var oz := z + randf_range(-3.0, 3.0)
		if safe(ox, oz) and _loaded(ox, oz):
			_spawn(sp, ox, oz)


const MAX_TAMED := 40


func tamed_count() -> int:
	var n := 0
	for a in get_tree().get_nodes_in_group("fauna3d"):
		if a.tamed:
			n += 1
	return n


## Cría: nace un bebé entre los dos padres (con límite de animales en corrales).
func breed(a: Node, b: Node) -> void:
	a.love = 0.0
	b.love = 0.0
	if tamed_count() >= MAX_TAMED:
		survival._toast("Demasiados animales: el corral está lleno")
		return
	a.breed_cd = 240.0
	b.breed_cd = 240.0
	var mid: Vector3 = (a.global_position + b.global_position) * 0.5
	var an := Animal.new()
	an.setup(a.species, survival, self, player, daynight)
	an.position = mid + Vector3(0, 0.3, 0)
	get_parent().add_child(an)
	an.tamed = true
	an.age = 0.0
	an.home = a.home
	an.model.scale = Vector3.ONE * an._scale * 0.5
	survival._burst(mid + Vector3(0, 0.8, 0), Color(1.0, 0.45, 0.65))
	survival._toast("¡Nació una cría de %s!" % str(a.spec["name"]).to_lower())


func _spawn(sp: String, x: float, z: float, age_v: float = 1.0, tamed_v: bool = false) -> void:
	var top: int = terrain.column_top(floori(x), floori(z))
	if blocks.has_block(Vector3i(floori(x), top, floori(z))):
		return
	var an := Animal.new()
	an.setup(sp, survival, self, player, daynight)
	an.position = Vector3(x, float(top) + 0.8, z)
	get_parent().add_child(an)
	an.tamed = tamed_v
	an.age = age_v
	if age_v < 1.0:
		an.model.scale = Vector3.ONE * an._scale * lerpf(0.5, 1.0, age_v)


## Guarda solo los animales domésticos (se conservan los de la isla y los cercanos).
func export() -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("fauna3d"):
		if n.tamed and out.size() < MAX_TAMED:
			out.append([n.species, snappedf(n.global_position.x, 0.1), snappedf(n.global_position.z, 0.1), snappedf(n.age, 0.01), 1])
	for n in get_tree().get_nodes_in_group("fauna3d"):
		if n.is_dom() and not n.tamed and out.size() < MAX_TAMED + 6:
			out.append([n.species, snappedf(n.global_position.x, 0.1), snappedf(n.global_position.z, 0.1)])
	return out


func import_data(arr: Array) -> void:
	for n in get_tree().get_nodes_in_group("fauna3d"):
		n.queue_free()
	_pending = []
	for e in arr:
		if e is Array and e.size() >= 3 and Animal.SPECS.has(str(e[0])):
			_pending.append(e)
	_pending_t = 0.0
	_first = false
