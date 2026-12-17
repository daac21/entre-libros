# PROJECT_STATUS — ENTRE LIBROS

Última actualización: 2026-12-16 (Etapa 7)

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
- [x] 4. Primer bosque
- [x] 5. Misiones
- [x] 6. Acertijo
- [~] 7. Rescate — jugable; falta probar en PC y teléfono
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

## Etapa 5: qué existe
- Misiones por datos (`data/missions/missions.json`): objetivos de tipo bandera o ítems; se completan solas y arrancan la siguiente
- HUD de objetivo automático, avisos ("Recogiste...", "Misión completada...") y botón **Diario** (misiones + mochila)
- Inventario con nombres/descripciones desde `data/items/items.json`
- 4 fragmentos de página (árbol, río, luna, raíz) a color sobre el boceto; el de la luna lo da el Búho
- Búho Archivista: pide su monóculo (entre las raíces), da el fragmento de la luna y la pista de los murales
- Puerta del santuario: cuenta fragmentos faltantes; con la Misión 3 completa se abre (fin de la demo)
- Misión 4 (sombras) existe solo como marcador: se implementa en la Etapa 6 junto al santuario

## Archivos de la Etapa 5
- Nuevos: scripts/systems/(sketch_lift, pickup, pickup_visual, owl, owl_visual).gd, scripts/ui/journal_panel.gd, scenes/objects/pickup.tscn, data/items/items.json, data/missions/missions.json
- Reemplazados: autoload/(event_bus, game_state, inventory, quest_manager, dialogue_manager).gd, scripts/worlds/(level_base, library_level, forest_level).gd, scenes/worlds/forest.tscn, data/dialogue/bosque.json

## Etapa 6: qué existe
- Santuario Olvidado (5400 px, 3 salas) que empieza como boceto a lápiz; al restaurar la página el color regresa
- Sala 1 (misión 4): sombras que patrullan; se esquivan (saltando), se distraen con lámparas (8 s) o se neutralizan con la palanca. Tocarlas = reaparecer en el último punto seguro
- Sala 2 (misión 5): 4 murales fuera de orden; el sello se abre al leerlos todos
- Sala 3: altar con el acertijo de la página final (orden: raíz, árbol, río, luna; editable en `data/puzzles/pagina_final.json`), con pista tras 2 fallos
- Recompensa: fragmentos vuelan a la página, destello, el color regresa y se abre la cámara de Candy
- Puerta de la cámara: fin de la demo (Etapa 7: rescate de Candy)
- Misiones 4, 5 y 6 en `data/missions/missions.json`; la 6 es solo marcador
- Desde el bosque, la puerta del santuario (con la Misión 3 completa) lleva al santuario

## Archivos de la Etapa 6
- Nuevos: scenes/worlds/sanctuary.tscn, scripts/worlds/(sanctuary_level, sanctuary_decor).gd, scripts/systems/(prop_visual, shadow, shadow_visual, lamp, lever, mural, altar, barrier).gd, scripts/ui/page_puzzle.gd, data/dialogue/santuario.json, data/puzzles/pagina_final.json
- Reemplazados: scripts/worlds/(level_base, forest_level).gd, autoload/world_manager.gd, data/missions/missions.json, data/dialogue/bosque.json

## Etapa 7: qué existe
- Cámara de Candy: foso con 2 páginas flotantes (caer = reaparecer), velas y jaula de páginas con Candy dentro
- Liberar a Candy usa el collar de la Misión 1; Candy corre hacia Juli, saltan corazones y se completa la Misión 6
- Pantalla "Capítulo 1 completado" con huella mágica; botones "Volver a la biblioteca" y "Menú principal"
- Al volver, Candy está junto a Juli en la biblioteca y el libro muestra la página nueva en blanco (aún sin mundo)
- Banderas: `candy_freed`, `chapter1_complete`. Ya no quedan misiones activas
- Desde el santuario, la puerta de la cámara lleva a la cámara de Candy

## Archivos de la Etapa 7
- Nuevos: scenes/worlds/candy_chamber.tscn, scripts/worlds/(chamber_level, chamber_decor).gd, scripts/systems/cage.gd, scripts/ui/chapter_end.gd, data/dialogue/camara.json
- Reemplazados: scripts/systems/prop_visual.gd, scripts/worlds/(sanctuary_level, library_level).gd, autoload/world_manager.gd, data/dialogue/(santuario, biblioteca).json, data/missions/missions.json

## Faltan 2 etapas
- 8. Progreso: guardado final, desbloqueo del libro siguiente, pulido de inventario/diario
- 9. Android: optimización, APK final y pruebas en teléfono real
