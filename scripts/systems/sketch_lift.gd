extends RefCounted
## Saca un dibujo de la capa del mundo y lo pone SOBRE el efecto de boceto,
## para que conserve su color (Juli, objetos, criaturas).
## follower: si el dibujo debe seguir a un nodo que se mueve (Juli), se pasa aquí.


static func lift(visual: Node2D, follower: Node2D = null) -> void:
	var layer := visual.get_tree().get_first_node_in_group("above_sketch")
	if layer == null:
		return
	visual.reparent(layer, true)
	if follower:
		var rt := RemoteTransform2D.new()
		rt.update_scale = false
		rt.update_rotation = false
		follower.add_child(rt)
		rt.remote_path = rt.get_path_to(visual)
