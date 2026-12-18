extends RefCounted
## Utilidades para construir mallas low poly con color por vértice (sin assets externos).

class Builder:
	var st := SurfaceTool.new()
	var flat := true

	func _init(is_flat: bool = true) -> void:
		flat = is_flat
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if flat:
			st.set_smooth_group(-1)

	## Añade una primitiva transformada y coloreada.
	func add(mesh: Mesh, xform: Transform3D, color: Color) -> void:
		var arrays := mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var raw = arrays[Mesh.ARRAY_INDEX]
		var idx := PackedInt32Array()
		if raw != null:
			idx = raw
		var count := idx.size() if idx.size() > 0 else verts.size()
		var nb := xform.basis.inverse().transposed()
		for i in count:
			var vi: int = idx[i] if idx.size() > 0 else i
			st.set_color(color)
			if not flat:
				st.set_normal((nb * norms[vi]).normalized())
			st.add_vertex(xform * verts[vi])

	func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
		for p in [a, b, c]:
			st.set_color(color)
			st.add_vertex(p)

	func build() -> ArrayMesh:
		if flat:
			st.generate_normals()
		return st.commit()


static func xf(pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	return Transform3D(b * Basis.from_scale(scl), pos)


static func sphere(r: float, seg: int = 10, rings: int = 5) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func capsule(r: float, h: float, seg: int = 10, rings: int = 4) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = seg
	m.rings = rings
	return m


static func cyl(rt: float, rb: float, h: float, seg: int = 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cone(r: float, h: float, seg: int = 7) -> CylinderMesh:
	return cyl(0.0, r, h, seg)


static func cone_flame() -> CylinderMesh:
	return cyl(0.0, 0.035, 0.14, 5)


static func prism(size: Vector3, left_to_right: float = 0.5) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	m.left_to_right = left_to_right
	return m


static func torus(inner: float, outer: float, seg: int = 12, rings: int = 6) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.ring_segments = rings
	m.rings = seg
	return m


## Material que usa el color por vértice como color base.
static func vmat(rough: float = 0.85, rim: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.4
	return m


static func emissive(color: Color, energy: float = 1.5, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func mesh_instance(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi


static func box_collider(parent: Node, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.position = center
	body.add_child(cs)
	parent.add_child(body)
	return body
