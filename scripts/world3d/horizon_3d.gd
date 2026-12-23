extends Node3D
## Montañas gigantes lejanas: malla gruesa del mismo relieve que el terreno real (WorldGen.height),
## 4 m por debajo para que el terreno cargado cubra siempre su parte cercana. Se ve desde lejos.

const WorldGen := preload("res://scripts/world3d/world_gen.gd")
const Route := preload("res://scripts/world3d/adventure_route.gd")
const X0 := -48.0
const Z0 := -504.0
const STEP := 12.0
const NX := 46
const NZ := 48
const DROP := 4.0

var terrain: Node
var built := false


func setup(t: Node) -> void:
	terrain = t


func _process(_d: float) -> void:
	if built or terrain == null or terrain.noise == null:
		return
	built = true
	_build()


func _color(x: float, z: float, h: float, slope: float) -> Color:
	var m := Route.massif(x, z)
	var snow_lo := 15.0 + 32.0 * m
	var rock := Color(0.50, 0.47, 0.43).lerp(Color(0.36, 0.34, 0.33), clampf(slope * 0.6, 0.0, 1.0))
	var c := Color(0.34, 0.54, 0.28).lerp(rock, smoothstep(4.0, 12.0, h))
	return c.lerp(Color(0.95, 0.97, 1.0), smoothstep(snow_lo, snow_lo + 5.0, h) * (1.0 - clampf(slope * 0.35, 0.0, 0.7)))


func _build() -> void:
	var hs := []
	var ms := []
	for j in range(NZ + 1):
		for i in range(NX + 1):
			var x := X0 + float(i) * STEP
			var z := Z0 + float(j) * STEP
			hs.append(WorldGen.height(x, z, terrain.noise))
			ms.append(Route.massif(x, z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for j in range(NZ):
		for i in range(NX):
			var i00 := j * (NX + 1) + i
			var i10 := i00 + 1
			var i01 := i00 + (NX + 1)
			var i11 := i01 + 1
			if maxf(maxf(ms[i00], ms[i10]), maxf(ms[i01], ms[i11])) < 0.015:
				continue
			any = true
			for q in [[i00, i10, i01], [i10, i11, i01]]:
				for idx in q:
					var ci: int = idx % (NX + 1)
					var cj: int = idx / (NX + 1)
					var x2 := X0 + float(ci) * STEP
					var z2 := Z0 + float(cj) * STEP
					var h2: float = hs[idx]
					var hx: float = hs[mini(idx + 1, hs.size() - 1)]
					var hz: float = hs[mini(idx + NX + 1, hs.size() - 1)]
					var slope := (absf(hx - h2) + absf(hz - h2)) / STEP
					st.set_color(_color(x2, z2, h2, slope))
					st.add_vertex(Vector3(x2, h2 - DROP, z2))
	if not any:
		return
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
