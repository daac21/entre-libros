# PROJECT_STATUS — ENTRE LIBROS

Última actualización: 2026-12-16 (Etapa 3)

## Proyecto
- Videojuego 2D de aventura fantástica para Android (horizontal 1280x720)
- Motor: Godot 4.8 (renderer Mobile) | GDScript
- Presupuesto: cero | Sin internet | Guardado local
- Personajes: Juli (protagonista) y Candy (perrita)
- Capítulo 1: El Bosque de las Páginas Perdidas

## Documentos (carpeta `docs/`)
- `ENTRE_LIBROS.txt` — documento maestro de diseño
- `ETAPA_1_DISENO.md` — arquitectura, capítulo 1, acertijo, riesgos y plan (APROBADO)
- `juli_ref.png`, `candy_ref.png` — hojas de diseño

## Etapas
- [x] 1. Diseño (aprobado)
- [x] 2. Proyecto base (falta confirmar APK de prueba en Android)
- [~] 3. Biblioteca — jugable con arte provisional; falta probar en tu PC y teléfono
- [ ] 4. Primer bosque
- [ ] 5. Misiones
- [ ] 6. Acertijo
- [ ] 7. Rescate
- [ ] 8. Progreso
- [ ] 9. Android

## Etapa 3: qué existe
- Biblioteca de 2800 px con cámara, parallax estático, lámparas, ventanas, polvo y plataformas (pila de libros obligatoria, mesa y repisa opcionales)
- Juli y Candy PROVISIONALES (dibujadas con formas): caminar, saltar, animación básica
- Controles: teclado (A/D, flechas, ESPACIO, E, ESC) y botones táctiles en pantalla
- Misión 1 completa: intro -> Candy corre al libro y desaparece -> collar -> libro -> portal -> bosque provisional
- Diálogos desde `data/dialogue/biblioteca.json` (se editan sin tocar código)
- Progreso guardado (banderas, inventario, misiones, mundos desbloqueados); "Continuar" vuelve al mundo correcto
- Validado en Godot 4.4.1 headless (flujo completo) y con capturas de pantalla

## Pendiente de verificar por ti
- Botones táctiles multitáctil en teléfono real (caminar + saltar a la vez)
- IMPORTANTE para el APK: Proyecto > Exportar > pestaña Recursos > "Filtros para exportar archivos que no son recursos" -> escribe `*.json`

## Archivos de la Etapa 3
- scenes: library/library.tscn, characters/juli.tscn, characters/candy.tscn, objects/magic_book.tscn, objects/collar.tscn, worlds/forest_placeholder.tscn
- scripts: characters/(character_base, player_controller, placeholder_juli, placeholder_candy), systems/(interactable, magic_book, collar), ui/(touch_controls, dialogue_box), worlds/(library_level, library_decor, forest_placeholder)
- data/dialogue/biblioteca.json
- Modificados: autoload/world_manager.gd, autoload/dialogue_manager.gd, scripts/core/main_menu.gd
- Eliminados: scenes/library/library_placeholder.tscn, scripts/core/library_placeholder.gd

## Siguiente paso
- Probar la biblioteca en PC y en el teléfono; luego Etapa 4 (primer bosque)
