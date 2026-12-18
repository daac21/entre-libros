# ENTRE PÁGINAS

Videojuego de aventura fantástica para Android hecho con **Godot 4** y **GDScript** (presupuesto cero, sin internet, guardado local).
Juli y su perrita Candy viven una aventura 2D entre libros mágicos y, después, descubren un mundo 3D.

> Nombre anterior (por error): *ENTRE LIBROS*. Ver `PROJECT_MASTER_HISTORY.md`.

## Documentos (léelos antes de trabajar)
- `PROJECT_MASTER_HISTORY.md` — historia, decisiones y evolución (2D → 3D).
- `PROJECT_STATUS.md` — estado actual de cada funcionalidad.
- `docs/ETAPA_1_DISENO.md` — arquitectura 2D original.

## Cómo ejecutar
1. Abre la carpeta en Godot 4 (renderer Mobile) y presiona **F5**.
2. Menú principal:
   - **Nueva aventura / Continuar** → aventura 2D completa.
   - **Probar mundo 3D (directo)** → la cabaña 3D sin tocar tu partida guardada.
3. Dentro del 3D: botón **Biblioteca 2D** para volver al 2D y **Menú** para salir.

## Controles
- 2D (PC): A/D o flechas, ESPACIO saltar, E interactuar, ESC menú. En teléfono: botones en pantalla.
- 3D (PC): WASD mover · Shift correr · ESPACIO saltar · E interactuar · arrastrar con el mouse (o Q/R) para girar la cámara · rueda = zoom.
- 3D (teléfono): joystick izquierdo, arrastrar a la derecha para mirar, SALTAR y ACCIÓN.

## Estructura
- `autoload/` sistemas globales · `scenes/` y `scripts/` 2D · `scripts/world3d/` + `scenes/worlds3d/` mundo 3D · `data/` misiones, ítems, diálogos, puzzles, capítulos (JSON) · `assets/shaders/` efectos.

## Git (recomendado)
- Antes de cambios grandes: commit en `main` + etiqueta `v2d-estable` (punto de restauración).
- El trabajo 3D vive en la rama `experiment/3d-cabin` del mismo repositorio. Volver al 2D puro = cambiar a `main`.
