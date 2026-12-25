# PROJECT_STATUS — ENTRE PÁGINAS

Última actualización: 2026-12-16 (2026-12-17, Parte 3 del 3D)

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
- [x] 7. Rescate
- [~] 8. Progreso — listo; falta probar en PC y teléfono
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

## Etapa 8: qué existe
- Guardado seguro: archivo temporal + copia de respaldo; si el principal se daña, se usa el respaldo
- Autoguardado al completar misiones, recoger objetos, activar banderas clave y al pausar/cerrar la app (solo con una partida en curso)
- Menú: "Continuar" muestra dónde vas; "Nueva aventura" pide confirmación si ya hay partida
- El Libro (en la biblioteca, tras el capítulo 1): lista de capítulos (completado / desbloqueado / bloqueado) desde `data/worlds/chapters.json`
- Capítulo 2 queda desbloqueado como "próximamente"
- Diario: misiones completadas e iconos de objetos en la mochila

## Archivos de la Etapa 8
- Nuevos: scripts/ui/book_menu.gd, data/worlds/chapters.json
- Reemplazados: autoload/(save_system, world_manager).gd, scripts/core/main_menu.gd, scripts/ui/(journal_panel, chapter_end).gd, scripts/systems/pickup_visual.gd, scripts/worlds/(library_level, chamber_level).gd, data/dialogue/biblioteca.json

## Falta 1 etapa
- 9. Android: optimización, APK final y pruebas en teléfono real


## Mundo 3D — Parte 1 (nuevo)
- [x] Cabaña de troncos con puerta que se abre, 5 ventanas, porche, chimenea con humo, interior amueblado (mesa con objetos, estantería, cama, cofre, hogar, pociones, plantas, rugs, faroles)
- [x] Entorno: terreno low poly, camino de piedras, cerca, huerto con calabazas, fogata, casita de Candy, árbol gigante de páginas, bosque, flores, hongos, montañas, luciérnagas, páginas flotantes
- [x] Juli 3D (cabello vino→magenta, playera negra, jeans, tenis, mochila, muñequeras) con caminar, correr, saltar, aterrizar, parpadeo
- [x] Candy 3D (café/crema, orejas oscuras, pañuelo morado) que acompaña a Juli, corre y salta
- [x] Cámara 3.ª persona, joystick táctil, teclado/mouse, 11 objetos para examinar
- [x] Menú: "Atajo: ir al mundo 3D" (no toca la partida)
- [x] Parte 2: escena de Ángela en la biblioteca + transición en espiral + entrada al 3D (probada con script y capturas)
- [x] El 3D es definitivo; el menú tiene un atajo de desarrollo "Atajo: ir al mundo 3D"
- [ ] Parte 3: pulido, rendimiento en teléfono real, ajustes según tu opinión
- Pruebas: Godot 4.4.1 headless + capturas. Sin probar en 4.8, renderer Mobile ni teléfono.

## Archivos nuevos de esta parte
scripts/world3d/ (lowpoly, juli_3d, candy_3d, cabin_builder, cabin_level, camera_rig, companion_3d, interactable_3d, player_3d, touch_controls_3d).gd · scenes/worlds3d/cabin_3d.tscn · data/dialogue/cabana.json
## Archivos reemplazados
autoload/(world_manager, input_setup).gd · scripts/core/main_menu.gd · scenes/menus/main_menu.tscn · README.md · PROJECT_STATUS.md · docs/ETAPA_1_DISENO.md

## Mundo 3D — Parte 2 (nuevo)
- Ángela (provisional, 2D) sentada en un sillón leyendo; escena automática con los diálogos aprobados, Juli se sienta, Candy se echa, el libro brilla, "Todo comienza aquí", zoom al libro, espiral y paso al 3D
- Se dispara una sola vez al volver a la biblioteca con el capítulo 1 completado (bandera `angela_scene_seen`); guarda la partida en la cabaña 3D
- El Libro (biblioteca) muestra la cabaña como Capítulo 2 con botón "Entrar"
- Archivos nuevos: assets/shaders/portal_swirl.gdshader · scripts/worlds/(library_couch, placeholder_angela).gd
- Reemplazados: scripts/worlds/library_level.gd · scripts/ui/book_menu.gd · scripts/characters/(placeholder_juli, placeholder_candy).gd · scripts/world3d/cabin_level.gd · scenes/menus/main_menu.tscn · data/worlds/chapters.json · data/dialogue/biblioteca.json
- Pendiente: música/sonido, modelo 3D de Ángela, pruebas en teléfono real y en Godot 4.8

## Mundo 3D — Parte 3 (nuevo)
- Calidad automática para Android: en móvil renderiza al 85 %, MSAA 2x y sombras más ligeras; si tras ~7 s los FPS < 38 baja la calidad (hasta 70 %, sin sombras y menos partículas)
- Candy se sienta cuando Juli se queda quieta, y entra y sale de la cabaña sin atorarse en la puerta
- Juli se voltea hacia el objeto que examina
- Reemplazados: scripts/world3d/(cabin_level, candy_3d, companion_3d, player_3d).gd · PROJECT_MASTER_HISTORY.md · PROJECT_STATUS.md
- Pendiente: probar en teléfono real y Godot 4.8; música/sonido; modelo 3D de Ángela; más objetos, animaciones y zonas


## Introducción dedicada a Juli (2026-12-25)
- `scenes/menus/intro.tscn` + `scripts/core/intro_dedication.gd` es ahora la escena principal.
- Biblioteca mágica 3D (estanterías, libros flotantes, ventanales, flores, animales, mariposas, partículas), título, 6 páginas de dedicatoria con ilustración propia, indicador de progreso, Saltar, pantalla final «Esta historia está hecha para ti, Juli.», CONTINUAR con transición (libro se ilumina y se abre, cámara entra, fundido) al juego 2D.
- CONTINUAR carga la partida guardada si existe; si no, empieza una nueva. Accesos secundarios en la pantalla final: «Continuar partida» y «Menú y herramientas» (menú principal anterior intacto).
- Música instrumental generada por código en un hilo. Sin probar en Godot.
- Rescate de Candy: final cinematográfico (nave, figura misteriosa, Daac), saltos más fáciles, limpieza del recorrido.
