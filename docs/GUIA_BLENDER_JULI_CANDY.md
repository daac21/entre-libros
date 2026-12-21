# Juli y Candy con modelo 3D real (gratis, sin saber Blender)

El juego carga estos archivos **si existen**; si no, usa los modelos por código:
`assets/models/juli.glb` (o `.fbx`) y `assets/models/candy.glb` (o `.fbx`).

## Ruta fácil (generador + Mixamo, todo gratis)
1. **Modelo desde la hoja de referencia** (`docs/juli_ref.png`, `docs/candy_ref.png`): sube la imagen de frente (recortada, un solo personaje, fondo liso) a un generador de imagen→3D con plan gratis (Tripo, Meshy, Hunyuan3D). Descarga `.glb`. Pide poca geometría (≤ 8 000 triángulos) si lo ofrece.
2. **Esqueleto y animaciones** (solo Juli, humanoide): sube ese `.glb`/`.fbx` a mixamo.com (cuenta Adobe gratis). Se rigea solo. Descarga:
   - el personaje en **T-pose «With Skin»** → `juli.fbx`
   - animaciones **«Without Skin»**: Idle → `juli_idle.fbx`, Walking → `juli_walk.fbx`, Running → `juli_run.fbx`, Jump → `juli_jump.fbx`, Sitting Idle → `juli_sit.fbx`
3. Copia todo a `entre-libros-main/assets/models/` y abre Godot (importa solo). El juego junta las animaciones sueltas con el esqueleto.
4. Candy (cuadrúpedo): Mixamo no rigea perros. Genera su modelo con el paso 1 y, si quieres que se mueva, necesita Blender (esqueleto + acciones `idle`, `walk`, `run`, `jump`, `sit` dentro de un solo `.glb`). Sin rig, mejor deja a Candy como está.

## Ruta Blender
Un solo `.glb` por personaje, 1 unidad = 1 m, pies en el origen, un esqueleto, acciones llamadas `idle`/`walk`/`run`/`jump`/`sit` (con «Fake User»). Exportar glTF 2.0 (.glb) con «Animation» activado.

## Si algo sale mal
- Se ve de espaldas: en `scripts/world3d/model_glb.gd` cambia `YAW := 180.0` por `0.0`.
- Gigante o diminuto: ajusta `scale` del nodo en Godot o la escala en el modelo (Juli ≈ 1.5 m).
- No se mueve: los archivos de animación deben ser del mismo esqueleto (mismo Mixamo) y llamarse `juli_walk` etc.
- Con modelo 3D real, la armadura equipable no se dibuja.
