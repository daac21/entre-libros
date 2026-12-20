extends Node
## Reparte animales alrededor de Juli: domésticos en praderas y en el prado de la isla, silvestres en bosques y montañas.

const Animal := preload("res://scripts/world3d/animal_3d.gd")
const CabinBuilder := preload("res://scripts/world3d/cabin_builder.gd")
const WorldGen := preload("res://scripts/world3d/world_gen.gd")

const MAX_ANIMALS := 14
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
		var home_zone: bool = n.is_dom() and maxf(absf(n.global_position.x), absf(n.global_position.z)) < 46.0
		if d > DESPAWN and not home_zone:
			n.queue_free()
		else:
			count += 1
	if not _pending.is_empty():
		_pending_t += 2.5
		var rest: Array = []
		for e in _pending:
			if _loaded(float(e[1]), float(e[2])):
				_spawn(str(e[0]), float(e[1]), float(e[2]))
			elif _pending_t < 40.0:
				rest.append(e)
		_pending = rest
		return
	if _first:
		_first = false
		_spawn_island()
		return
	if count < MAX_ANIMALS:
		_try_spawn()


func _loaded(wx: float, wz: float) -> bool:
	var k: Vector2i = terrain.key_of(floori(wx + 42.0), floori(wz + 42.0))
	return terrain.chunks.has(k)


func _spawn_island() -> void:
	# unas gallinas y una oveja en el prado, cerca de la cabaña
	for sp in ["gallina", "gallina", "gallina", "oveja"]:
		for tries in 12:
			var a := randf() * TAU
			var r := randf_range(15.0, 24.0)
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
		if m < 14.0:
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
		herd = randi_range(1, 3)
	for i in herd:
		var ox := x + randf_range(-3.0, 3.0)
		var oz := z + randf_range(-3.0, 3.0)
		if safe(ox, oz) and _loaded(ox, oz):
			_spawn(sp, ox, oz)


func _spawn(sp: String, x: float, z: float) -> void:
	var top: int = terrain.column_top(floori(x), floori(z))
	if blocks.has_block(Vector3i(floori(x), top, floori(z))):
		return
	var an := Animal.new()
	an.setup(sp, survival, self, player, daynight)
	an.position = Vector3(x, float(top) + 0.8, z)
	get_parent().add_child(an)


## Guarda solo los animales domésticos (se conservan los de la isla y los cercanos).
func export() -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("fauna3d"):
		if n.is_dom() and out.size() < 12:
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
