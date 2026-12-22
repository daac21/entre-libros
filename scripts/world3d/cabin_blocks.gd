extends RefCounted
## La cabaña hecha con bloques del propio juego: se puede romper, reconstruir y llevarse los materiales.
## Planta de 10 x 8 bloques: x de -5 a 4, z de -4 a 3 (la puerta mira a +Z, hacia el camino).

const BW := preload("res://scripts/world3d/block_world.gd")

const X0 := -5
const X1 := 4
const Z0 := -4
const Z1 := 3


static func _put(blocks: Node3D, x: int, y: int, z: int, id: int, param: int = 0) -> void:
	var c := Vector3i(x, y, z)
	blocks.set_block(c, id, param, false)
	blocks.base[c] = blocks.blocks[c]


static func build(blocks: Node3D, terrain: Node3D, surv: Node) -> void:
	var b: int = terrain.column_top(0, 0)
	# interior despejado
	for x in range(X0 + 1, X1):
		for z in range(Z0 + 1, Z1):
			for y in range(b, b + 5):
				var c := Vector3i(x, y, z)
				if blocks.has_block(c):
					blocks.remove_block(c, false)
	# piso de tablones finos
	for x in range(X0 + 1, X1):
		for z in range(Z0 + 1, Z1):
			if (x == X0 + 1 or x == X1 - 1) and (z == Z0 + 1 or z == Z1 - 1):
				continue   # rincones: ahí van antorchas
			_put(blocks, x, b, z, BW.BRIDGE)
	# paredes
	for y in range(b, b + 4):
		for x in range(X0, X1 + 1):
			for z in range(Z0, Z1 + 1):
				if x != X0 and x != X1 and z != Z0 and z != Z1:
					continue
				var id := BW.LOG if (y == b or y == b + 3) else BW.PLANK
				if (x == X0 or x == X1) and (z == Z0 or z == Z1):
					id = BW.LOG
				# puerta (2 de alto) al frente
				if z == Z1 and x == 0 and y <= b + 1:
					continue
				# ventanas
				if y == b + 1 or y == b + 2:
					if z == Z1 and (x == -3 or x == -2 or x == 2 or x == 3):
						id = BW.GLASS
					elif z == Z0 and (x == 0 or x == 1):
						id = BW.GLASS
					elif x == X0 and (z == -1 or z == 0):
						id = BW.GLASS
					elif x == X1 and (z == -1 or z == 0):
						id = BW.GLASS
				_put(blocks, x, y, z, id)
	# puerta de bloques (abre y cierra al tocarla)
	_put(blocks, 0, b, Z1, BW.DOOR, 0)
	_put(blocks, 0, b + 1, Z1, BW.DOOR, 0 | 4)
	# techo escalonado
	for layer in 4:
		for x in range(X0 + layer, X1 + 1 - layer):
			for z in range(Z0 + layer, Z1 + 1 - layer):
				_put(blocks, x, b + 4 + layer, z, BW.PLANK)
	# antorchas: rincones interiores y a los lados de la puerta
	for tc in [Vector2i(X0 + 1, Z0 + 1), Vector2i(X1 - 1, Z0 + 1), Vector2i(X0 + 1, Z1 - 1), Vector2i(X1 - 1, Z1 - 1), Vector2i(-2, Z1 + 1), Vector2i(1, Z1 + 1)]:
		_put(blocks, tc.x, b, tc.y, BW.TORCH)
	# cofre dentro de la cabaña
	var cc := Vector3i(X0 + 1, b + 1, 1)
	_put(blocks, cc.x, cc.y, cc.z, BW.CHEST)
	surv.chests[cc] = {}
	# camino de bloques (se pueden romper y recoger) hacia la casa
	var Cb := preload("res://scripts/world3d/cabin_builder.gd")
	for z in range(5, 27):
		var px := roundi(Cb.path_x(float(z)))
		var py: int = terrain.column_top(px, z)
		if not blocks.has_block(Vector3i(px, py, z)):
			_put(blocks, px, py, z, BW.PATH)
	blocks.flush()
