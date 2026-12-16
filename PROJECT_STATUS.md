# PROJECT_STATUS — ENTRE LIBROS

Última actualización: 2026-12-16 (Etapa 4)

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
- [x] 3. Biblioteca (arte provisional)
- [~] 4. Primer bosque — jugable; falta probar en PC y teléfono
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

## Etapa 4: qué existe
- Bosque de 4800 px: parallax (cielo, lejano, medio), árboles con hojas-página, flores/hongos luminosos, plataformas (hongos, tronco, piedras, raíces, bloque)
- Huellas moradas de Candy como guía; piedra tallada y letrero (primeras pistas); puente roto con 3 piedras sobre el río
- Río: caer = reaparecer en el último checkpoint (200, 2150, 2950, 3900)
- Pasado el río el mundo se ve como BOCETO a lápiz (shader `assets/shaders/sketch_world.gdshader`); `strength` y `sketch_start` servirán para devolver el color al recuperar páginas
- Puerta del santuario sellada: completa Misión 2 e inicia Misión 3
- `level_base.gd`: HUD, cámara, diálogos y fundidos compartidos por biblioteca y bosque

## Archivos de la Etapa 4
- Nuevos: scenes/worlds/forest.tscn, scripts/worlds/(level_base, forest_level, forest_decor, forest_backdrop, forest_water).gd, assets/shaders/sketch_world.gdshader, data/dialogue/bosque.json
- Reemplazados: scripts/worlds/library_level.gd, autoload/world_manager.gd
- Eliminados: scenes/worlds/forest_placeholder.tscn, scripts/worlds/forest_placeholder.gd

## Siguiente paso
- Probar el bosque en PC y teléfono (rendimiento del shader de boceto)
- Etapa 5: misiones, diálogos, inventario, fragmentos de página y la criatura (búho)
