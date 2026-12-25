# PROJECT_MASTER_HISTORY — ENTRE PÁGINAS

Memoria histórica oficial del proyecto. **No se borran decisiones antiguas**: cuando algo cambia se registra la decisión anterior, la nueva y el motivo.
Se lee junto con `README.md` y `PROJECT_STATUS.md` antes de cualquier tarea.

## 1. Identidad
- **Nombre oficial: ENTRE PÁGINAS.**
- Decisión anterior (reemplazada): el proyecto se llamó por error **ENTRE LIBROS** (nombre del repositorio `entre-libros`, del documento maestro original y de los primeros archivos).
- Motivo: corrección de identidad pedida por la creadora (2026-12-17).
- Pendiente manual: en Godot, *Proyecto > Configuración del proyecto > Aplicación > Config > Name* = `ENTRE PÁGINAS` (y el nombre del paquete al exportar a Android). El nombre del repositorio en GitHub se puede cambiar en *Settings > Repository name* (GitHub redirige el nombre viejo; no se pierde historial).
- El documento maestro original se conserva tal cual en el **Apéndice A** (con su título original).

## 2. Concepto original (2D)
Aventura fantástica 2D para Android, Godot 4 + GDScript, presupuesto cero, sin internet, guardado local.
Personajes: **Juli** (protagonista) y **Candy** (su perrita). Referencias visuales: `docs/juli_ref.png`, `docs/candy_ref.png`.
Capítulo 1: *El Bosque de las Páginas Perdidas* — Candy desaparece dentro de un libro misterioso y Juli la rescata.
Misiones: 1 El libro desconocido · 2 El bosque extraño · 3 Los recuerdos perdidos · 4 Las criaturas de las sombras · 5 El santuario olvidado · 6 El rescate de Candy.
Dirección artística 2D: ilustración estilizada de cuento; zonas "sin escribir" se ven como boceto a lápiz y recuperan el color al restaurar páginas.
Arquitectura 2D: autoloads (EventBus, GameState, Inventory, QuestManager, DialogueManager, WorldManager, AudioManager, SaveSystem, InputSetup), `CharacterBase`, `Interactable`, misiones/ítems/diálogos en JSON, niveles con `level_base.gd`. Ver `docs/ETAPA_1_DISENO.md`.

## 3. Cronología (estado 2D)
| Etapa | Contenido | Estado |
|---|---|---|
| 1 | Diseño y arquitectura | aprobada |
| 2 | Proyecto base, menú, autoloads, guardado | hecha |
| 3 | Biblioteca 2D, Juli, Candy, libro portal, controles táctiles | hecha |
| 4 | Bosque 2D con boceto a lápiz (shader), puente, checkpoints | hecha |
| 5 | Misiones por datos, fragmentos, búho, diario | hecha |
| 6 | Santuario: sombras, murales, acertijo de la página | hecha |
| 7 | Cámara de Candy, rescate, fin del capítulo 1 | hecha |
| 8 | Guardado seguro, autoguardado, El Libro (capítulos) | hecha |
| 9 | Android (optimización, APK, pruebas reales) | pendiente |
Todas validadas con scripts y capturas en Godot 4.4.1 (headless / Xvfb). **No** se han probado aún en un teléfono real ni en Godot 4.8.

## 4. Decisiones sobre el 3D (registro de cambios de dirección)
### 4.1 Propuesta v1 — DESCARTADA (2026-12-17)
- Prueba pequeña: biblioteca 2D → al entrar al libro, transición → cabaña 3D; rama `experiment/3d-cabin`; poder volver al 2D.
- Reemplazada el mismo día por la v2 (más abajo) tras una nueva instrucción de la creadora. Lo que sí se conserva de v1: rama experimental recomendada, opción de volver al 2D y no tocar los sistemas 2D sin necesidad.

### 4.2 Dirección definitiva v2 (2026-12-17) — VIGENTE
1. **La aventura 2D se conserva completa**: biblioteca, libro misterioso, desaparición de Candy, bosque, acertijos, rescate y regreso a la biblioteca. El 3D **no** ocurre al entrar al primer libro.
2. **Ángela** (hermanita de Juli, mucho más pequeña) aparece al regresar a la biblioteca, sentada en un sillón leyendo. Escena cinematográfica sin control del jugador. Diálogos aprobados (resumen): saludo → "mi libro favorito" → "mundos escondidos dentro de los libros" → "esta historia todavía no termina" → Juli se sienta junto a ella y Candy se acomoda → "las mejores historias no se leen… se viven" → el libro se ilumina → "Ven… quiero enseñarte algo" → **«Todo comienza aquí.»** → la cámara entra al libro y empieza la transición.
3. **Primera zona 3D: una cabaña y su entorno** (no un bosque vacío ni un escenario de prueba): cabaña atractiva, puerta y ventanas, interior explorable con muebles y objetos, vegetación, caminos, detalles vivos.
4. **Estilo: LOW POLY ESTILIZADO DE GRAN CALIDAD**: personajes redondeados y expresivos, iluminación cálida, sombras suaves, paleta mágica armoniosa. Nada de "Minecraft", primitivas cuadradas ni escenarios pobres.
5. **Juli y Candy** deben ser los mismos personajes de las hojas de referencia, ahora en 3D, con animaciones (caminar, correr, saltar, detenerse). Candy acompaña a Juli.
6. Jugabilidad: caminar, correr, girar, saltar, cámara en tercera persona fluida, interactuar, abrir la puerta, entrar, ver a Candy acompañando. Sin inventario/construcción/tiendas/pociones/otros mundos por ahora.
7. **Cero gastos**: Godot 4 + GDScript + GitHub (mismo repositorio) + herramientas gratuitas. Sin assets de pago ni servicios externos. Viable en Android (cuidar luces, sombras, texturas, polígonos).
8. Proteger el 2D: no eliminar nada; rama experimental dentro del mismo repositorio.

### 4.3 El 3D es DEFINITIVO (2026-12-17) — VIGENTE
- Decisión anterior (reemplazada): tratar el 3D como *experimento* (rama `experiment/3d-cabin`, opción de abandonarlo y volver al 2D, botón "Biblioteca 2D" dentro del 3D, comparar ambas versiones).
- Nueva decisión: **la cabaña 3D es la continuidad oficial del juego**, no se evaluará para descartarla; se seguirá modificando y ampliando sobre ella.
- Motivo: la creadora aprobó la dirección y quiere avanzar sobre esta base.
- Consecuencias: se quitó el botón "Biblioteca 2D" del 3D; el botón del menú pasa a ser un *atajo de desarrollo* ("Atajo: ir al mundo 3D") para probar el 3D sin rejugar el capítulo 1 (se puede quitar al final); la rama experimental ya no es necesaria: se trabaja en `main`. La etiqueta `v2d-estable` se conserva como punto de restauración del capítulo 1 2D.

## 5. Decisiones técnicas del 3D (implementación)
- **Todo procedural en GDScript** (sin modelos ni texturas externas): mallas low poly con color por vértice (`scripts/world3d/lowpoly.gd`), `MultiMesh` para árboles/hierba/flores, terreno de triángulos planos con colisión trimesh.
- Motivo: cumple "sin costos ni apps nuevas", el repositorio queda ligero y es reproducible. **Limitación honesta**: un modelo hecho a mano en Blender con rig y animaciones de artista se verá mejor que uno procedural; Juli y Candy actuales son una interpretación fiel de las hojas de referencia, no una copia exacta.
- Cámara: `SpringArm3D` (no atraviesa paredes). Controles táctiles propios (joystick flotante + arrastrar para mirar + SALTAR/ACCIÓN) y teclado/mouse en PC.
- Compañera: Candy sigue a Juli con física (no atraviesa objetos), corre si se aleja, salta obstáculos bajos y reaparece cerca si queda muy lejos.
- Rendimiento Android: 1 luz direccional con sombras (2 divisiones), ≤ 8 luces omni sin sombras, geometría fusionada, partículas CPU ligeras.
- Pruebas hechas: carga de escena, movimiento, salto, puerta, interior, menú→3D→menú (Godot 4.4.1 headless) y capturas (Xvfb, renderer Compatibility). **Pendiente**: Godot 4.8, renderer Mobile y un teléfono real.

## 6. Entregas del 3D
- **Parte 1 (2026-12-17)** — mundo 3D de la cabaña jugable desde el menú ("Probar mundo 3D (directo)"): Juli y Candy 3D, cabaña con interior, entorno, controles táctiles/PC. 2D intacto.
- **Parte 2 (2026-12-17)** — escena cinematográfica de Ángela en la biblioteca 2D (diálogos aprobados, Juli se sienta, Candy se acomoda, el libro brilla, «Todo comienza aquí»), acercamiento de cámara, transición en espiral (shader `portal_swirl`) y entrada automática a la cabaña 3D; la cabaña aparece como "Capítulo 2" en El Libro con botón "Entrar". Probado con script (biblioteca → cabaña 3D) y capturas.
- **Parte 3 (2026-12-17)** — pulido: calidad automática para Android (escala 3D, sombras, partículas según FPS), Candy se sienta y entra a la cabaña sin atorarse, Juli mira lo que examina. Falta validar el rendimiento en un teléfono real.

### 6.1 Referencia visual `entre_paginas_referencia_3d.png` (2026-12-20)
Objetivo: acercar el 3D a la imagen de referencia (luz cálida, HUD, cabaña con enredaderas, lago y cascada, Juli y su perro). Se trabaja por etapas en una rama experimental (`experimental-look`, la crea el usuario con GitHub Desktop); cada etapa se prueba antes de pasar a la siguiente. Límite honesto: la imagen usa iluminación por trazado de rayos; en celular se aproxima con luz y color estilizados.
- **Etapa 1 — Luz y color (hora dorada).** `day_night.gd`: el juego empieza por la tarde (t=0.36), la hora dorada dura más (~3×), sol más bajo y más naranja, atardecer más ancho, cielo y niebla más cálidos, luz de relleno fría-verdosa de día. `cabin_level.gd`: saturación 1.32, contraste 1.10, exposición 1.05, brillo (glow) más sensible, niebla ligera con dispersión del sol, sol 1.25 y viñeta cálida de bordes. Sin texturas nuevas ni luces nuevas. **Pendiente de probar** (fps y aspecto).
- **Etapa 2 — Texturas (primera parte).** `dig_terrain.gd`: el terreno pasa de color plano a un shader propio con detalle de pasto procedural (moteado, vetas de hojas, manchas cálidas) que se desvanece a más de ~22–50 m; coste bajo. `block_atlas.gd`: tierra más cálida y piedra con toques de musgo. **Pendiente de probar** (aspecto y fps).
- **Etapa 3 — Follaje y enredaderas.** `block_atlas.gd`: nuevo mosaico VINE (58, hebras con hojitas). `block_world.gd`: ~27% de los bloques de hojas con aire debajo cuelgan una enredadera (1–2 bloques); ~9% de las caras laterales expuestas de piedra llevan enredadera. Usa el mismo material de recorte que la hierba, sin luces ni partículas. **Pendiente de probar** (aspecto y fps; si baja el rendimiento, se reducen los porcentajes).
- **Etapa 4 — Cabaña.** `cabin_builder.gd`: nueva `build_details()` con 4 linternas colgantes (2 en el porche, 2 dentro), halos luminosos falsos (quad aditivo, sin luces reales) en linternas, farolas y lámpara central, macetas con flores bajo las ventanas del frente, enredaderas en el alero, 4 rocas con musgo y enredaderas a los lados/detrás (con colisión) y una pila de libros junto a la estantería. `cabin_level.gd`: llama a `build_details` y atenúa los halos de día (se refuerzan de noche). Sin luces nuevas. **Pendiente de probar.**
- **Etapa 5 — Lago y cascada.** `liquids_3d.gd`: acantilado de roca (con musgo y enredaderas, con colisión) en la orilla oeste del lago, lámina de agua que cae con shader animado (vetas que bajan, espuma al pie) y bruma con 3 halos blancos; sin partículas. `cabin_builder.gd`: `add_halo` devuelve el nodo y acepta `grouped=false`. El shader del agua del lago ya existía (olas, cáusticas, espuma). **Pendiente de probar** (posición de la cascada y fps).
- **Etapa 6 — HUD.** Nuevo `hud_3d.gd`: retrato de Juli dibujado por código (pelo vino, flequillo, ojos grandes, camiseta negra) con su nombre; corazones y barra de hambre se reacomodan a su lado; caja de objetivo arriba a la derecha con logo de libro. El objetivo se calcula con lo que el jugador ya tiene (troncos → antorcha → herramienta de piedra o mejor → carne asada → armadura equipada → exploración libre) y avisa «¡Objetivo cumplido!». `cabin_level.gd`: se quita la etiqueta de texto de arriba a la izquierda y se crea el HUD. El hotbar ya tenía marco verde pastel (etapa de inventario). **Pendiente de probar** (solapes en pantalla pequeña).
- **Etapa 7 — Juli y Candy (preparación).** Sin Blender no se mejora el aspecto del modelo, así que se deja el soporte: nuevo `model_glb.gd` carga `res://assets/models/juli.glb` y `candy.glb` si existen (animaciones por nombre idle/walk/run/jump/sit); si no existen, todo sigue igual con los modelos por código. `juli_3d.gd` y `candy_3d.gd` lo usan. Guía en `docs/GUIA_BLENDER_JULI_CANDY.md`. La mochila no se restituye (se pidió quitarla). Limitación: con un .glb la armadura equipable no se dibuja. 2026-12-20 (ampliación): `model_glb.gd` acepta también .fbx y animaciones en archivos aparte con el mismo esqueleto (juli_idle, juli_walk, juli_run, juli_jump, juli_sit; flujo Mixamo); la guía describe la ruta gratis imagen→3D + Mixamo. **Pendiente de probar** (que el juego siga igual sin .glb).
- Etapas previstas: 2 texturas y bloques · 3 follaje y enredaderas · 4 cabaña (linternas, libros, cofres) · 5 lago y cascada · 6 HUD (retrato, misión) · 7 Juli y Candy (Blender).

## 7. Decisiones pendientes
- Confirmar si el aspecto de Juli/Candy 3D procedural es suficiente o se prefiere modelar a mano en Blender (herramienta gratuita, pero es un flujo nuevo).
- Música/sonido: el proyecto aún no tiene audio; `AudioManager` está listo para recibirlo.
- Rama y GitHub: el asistente no puede ejecutar Git en tu repositorio; los commits y etiquetas los haces tú con GitHub Desktop.
- Ángela: no existe hoja de referencia; su diseño actual (coletas castañas, cárdigan lila, vestido morado) es una propuesta provisional. Falta su modelo 3D si volverá a aparecer en el mundo 3D.
- Música y sonido de la escena cinematográfica: aún no hay audio en el proyecto.

## 8. Registro de cambios
- 2026-12-20: se inicia la referencia visual (6.1); Etapa 1 «Luz y color» entregada, pendiente de prueba.
- 2026-12-20: Etapa 2 (shader de pasto del terreno + tierra/piedra) entregada, pendiente de prueba.
- 2026-12-20: Etapa 3 (enredaderas en hojas y piedra) entregada, pendiente de prueba.
- 2026-12-20: Etapa 4 (detalles de cabaña, halos de linternas, rocas) entregada, pendiente de prueba.
- 2026-12-20: Etapa 5 (cascada y acantilado en el lago) entregada, pendiente de prueba.
- 2026-12-20: Etapa 6 (HUD con retrato y objetivo) entregada, pendiente de prueba.
- 2026-12-20: Fabricación Parte 1 (estaciones Mesa/Fundición/Yunque + Libro de recetas; `recipe_db.gd`, `recipe_book_ui.gd`; mesa inicial) entregada, pendiente de prueba. Faltan Parte 2 (barra/pilas/cofres) y Parte 3 (descubrimiento/objetos nuevos).
- 2026-12-20: Fabricación Parte 2 (botón «Inventario» → «Más espacio ▲», pilas de 64 con tope de 36 casillas, estado «Sin espacio», cofres de 27 casillas, pestaña Equipo para ponerse armadura) entregada, pendiente de prueba. Pendiente: cocina/otras fuentes aún no revisan espacio.
- 2026-12-20: Fabricación Parte 3 (recetas por descubrir con `RecipeDB.DISCOVER`, flecha con pluma, camino con grava, congelador +4 hielo, receta de arena desde grava) y ZIP completo del proyecto entregado, pendiente de prueba. Objetos NUEVO (maceta, cama...) NO hechos: requieren bloques/modelos nuevos.
- 2026-12-20: Correcciones tras prueba en iPad: halos apagados (cuadrados amarillos), viñeta y saturación reducidas, plantas luminosas sin recuadro negro, hojas/arbustos/rocas sólidos, toque con punto exacto también en 1ª persona, joystick solo abajo-izquierda, rescate si Juli queda dentro de un bloque. Pendiente: decidir cómo hacer la cabaña con bloques.
- 2026-12-20: Cabaña de bloques (`cabin_blocks.gd`, `CabinBuilder.BLOCK_CABIN`): la cabaña antigua deja de dibujarse y se levanta con bloques del juego (rompibles, guardados como cambios); puerta de bloque, ventanas de vidrio, techo escalonado, antorchas y cofre. Mesa inicial también en base. Pendiente de prueba; el interior decorativo antiguo sigue sin ser de bloques.
- 2026-12-21: Aventura de Candy, entrega 3 (`story_3d.gd`): secuestro: los soldados la rodean, Candy tiembla/salta/gimotea (sonido procedural), el capitán la carga, la nave se coloca sobre ellos, haz de luz los sube, despega y se pierde en el cielo. Estado CANDY_TAKEN con archivo propio `user://entre_paginas_story.json` (funciona también dentro de PROBAR JUEGO); Candy queda oculta y desactivada pero sin borrar sus datos. Botón 'Reiniciar aventura' (solo en pruebas) la devuelve. Sin probar.
- 2026-12-21: Aventura de Candy, entrega 2 (`enemy_3d.gd` nuevo, `story_3d.gd`): 4 soldados de cubos (espadas, lanza, capitán con capa) bajan por la compuerta, corren hacia Candy y la rodean apuntando; animaciones caminar/correr/atacar/apuntar, colisión real (CharacterBody3D capa 4, grupo `enemy3d`). Al final se desvanecen (el secuestro va en la entrega 3). Sin probar.
- 2026-12-21: Aventura de Candy, entrega 1 (`story_3d.gd`, solo desde PROBAR JUEGO con botón 'Aventura Candy'): estados guardados (no iniciado, en reproducción, Candy secuestrada, cofre, mapa, rescate), casa registrada como punto permanente, cinemática de la llegada de la nave (modelo de cubos, cabina, alas, motores, luces parpadeantes, propulsores con partículas, foco hacia la casa, zumbido procedural, cámara con tweens) y salida. `weather_3d.gd` ganó `cinematic` (oscurece el cielo). Pendiente: enemigos, secuestro, cofre y mapa. Sin probar.
- 2026-12-21: Estaciones y clima (`weather_3d.gd`): primavera/verano/otoño/invierno (2 días de juego c/u), tinte de terreno (uniforms `season_tint`/`snow` en el shader de `dig_terrain.gd`) y hojas (`Atlas.mat_cut().albedo_color`), lluvia/tormenta/nieve con partículas CPU, relámpagos, luz/cielo/niebla; guardado en `save_3d.gd`; botones Estación/Clima en creativo. Natación (`player_3d.swim`, `liquids_3d.gd`): agua profunda, SALTAR/BAJAR, filtro submarino; lagos (-3.4) y ríos (-3.0) más profundos. Pendiente de prueba.
- 2026-12-21: Modo creativo (`creative_3d.gd`): vuelo con SALTAR/BAJAR (tecla C en PC), velocidad x1/x2/x4, romper al instante, bloques x64 infinitos, hora, teletransporte (cabaña / subir 30 m), catálogo por categoría; `player_3d.gd` (`flying`), `touch_controls_3d.gd` (botón BAJAR), `survival_3d.gd` (botones Creativo/Bloques). Sin clima (no existe aún). Decisiones del usuario: cruz de 4 botones (no joystick), hojas/arbustos sólidos. Pendiente de prueba.
- 2026-12-21: Corazones y armadura movidos abajo (`vitals_3d.gd` reubica `health.bar`), XP en barra ancha con nivel dentro; pestaña Equipo con vista previa 3D de Juli (SubViewport propio, se gira arrastrando, se actualiza al ponerse/quitar, botón Quitar todo) en `survival_3d.gd`. Pendiente de prueba.
- 2026-12-21: HUD: `vitals_3d.gd` (barra de experiencia + nivel, 10 muslos de hambre dibujados por código), XP en `survival_3d.gd` (`add_xp`, minar/fabricar/descubrir) guardada en `save_3d.gd`, botón casita (`_go_home`), flechas del D-pad dibujadas (la fuente no tenía ▲▼◀▶). Pendiente de prueba.
- 2026-12-21: Correcciones: bardas con colisión (`cabin_builder.gd`), camino de piedra = bloques PATH reales (`cabin_blocks.gd`), fantasma con contorno brillante, colocación en la arista (`_bridge`), paneles de cocina/cofre centrados y ajustados (`_fit_panel`), fix `river()` en `world_gen.gd`. Pendiente de prueba.
- 2026-12-21: Etapa 8: botón PROBAR JUEGO (`test_mode_3d.gd`): lee todos los ids de ItemDB/GearDB (sin lista manual), cofres por categoría (27 ids x 64) delante del jugador con etiqueta, equipo completo directo a Equipo, todas las recetas desbloqueadas; estado real guardado al entrar y restaurado al salir; `save_3d.gd` no guarda en modo pruebas. Etapas 6 y 7 (inventario/hotbar, fabricación, cocina, cofres) ya existían. Pendiente de prueba.
- 2026-12-21: Etapa 5: colocación por caras (normal del rayo, `place`) ya existía; añadido cubo fantasma vivo en 1ª persona (`_live_ghost`, verde/rojo) y USAR coloca sobre él (`survival_3d.gd`). Pendiente de prueba.
- 2026-12-21: Etapa 4: minado en 1ª persona: resaltado del bloque apuntado siempre visible, anillo de progreso (0/25/50/75/100 %) junto a la mira, grietas progresivas en la cara apuntada, normal de cara (`face`) en la puntería (`survival_3d.gd`). Tiempos por herramienta ya existían (`HP`/`POWER`). Pendiente de prueba.
- 2026-12-21: Etapa 3: controles táctiles tipo Bedrock sin joystick (cruz de 4 botones, CORRER, AUTO salto on/off, SALTAR, PICAR/USAR en 1ª persona), multitoque por índice de dedo, límite de salto de cámara (`touch_controls_3d.gd`, `player_3d.gd`). Pendiente de prueba.
- 2026-12-21: Etapa 2: montañas más altas con crestas, cráteres (`world_gen._crater`), barrancos (`_ravine`), cuevas sinuosas con cámaras (`dig_terrain._gen_region`). Pendiente de prueba.
- 2026-12-21: Expansión voxel · Etapa 1 (mundo de cubos): terreno con tapas planas y paredes de 1 m (`dig_terrain.gd _block_cell/_face_side`), arbustos/rocas/hierba/flores/hongos de cubos alineados a la cuadrícula (`cabin_builder.gd ground_y`), auto-salto (`player_3d.gd`), mira central en 1ª persona, anti-duplicado de toque en Safari. Pendiente de prueba. Siguiente: Etapa 2 (montañas/cráteres/cuevas).
- 2026-12-20: Etapa 7 (soporte .glb para Juli y Candy + guía Blender) entregada, pendiente de prueba.
- 2026-12-17: el 3D pasa a ser definitivo (4.3); Parte 2 entregada (Ángela + transición); Parte 3 entregada (calidad automática, Candy sentada); nombre corregido a ENTRE PÁGINAS; se crea este archivo; instrucción 3D v1 descartada; instrucción 3D v2 adoptada; Parte 1 del 3D entregada.

---
## Apéndice A — Documento maestro original (sin modificar, título original "ENTRE LIBROS")

```
PROYECTO: ENTRE LIBROS

Documento maestro de diseño y desarrollo del videojuego

Historia principal y primer capítulo: El Bosque de las Páginas Perdidas

Quiero que seas el desarrollador principal, diseñador de videojuegos, director artístico y arquitecto de software de ENTRE LIBROS.

Trabajarás con Godot 4 y GDScript para desarrollar un videojuego 2D para Android.

Tu responsabilidad será ayudarme a construir un videojuego real, funcional, atractivo y ampliable, siguiendo esta visión narrativa y técnica.

⸻

1. IDENTIDAD DEL VIDEOJUEGO

Nombre: ENTRE LIBROS.

Género:

* Aventura fantástica.
* Exploración.
* Misterio.
* Resolución de acertijos.
* Coleccionismo.
* Misiones y descubrimientos.

Plataforma principal: Android.

Motor: Godot 4.

Lenguaje: GDScript.

Presupuesto: CERO.

Todo el desarrollo debe utilizar herramientas gratuitas, recursos originales y licencias compatibles con un videojuego comercial futuro.

El juego deberá funcionar sin conexión a internet y guardar el progreso localmente.

Concepto principal

ENTRE LIBROS es una aventura fantástica que transcurre alrededor de una biblioteca mágica cuyos libros contienen mundos completos.

Cada libro representa un universo diferente.

Al entrar en ellos, el jugador podrá descubrir bosques encantados, castillos, pueblos misteriosos, reinos submarinos, mundos de sueños y lugares que esconden secretos.

Pero algo está sucediendo.

Los libros están perdiendo sus páginas, sus habitantes están olvidando sus historias y algunos mundos comienzan a desaparecer.

La protagonista tendrá que descubrir qué está ocurriendo y encontrar la manera de salvar esos universos.

⸻

2. HISTORIA PRINCIPAL

El secreto de los libros perdidos

Existe una biblioteca que no aparece en ningún mapa.

Es un lugar extraordinario donde se conservan libros mágicos capaces de contener mundos enteros.

Cada libro tiene su propia historia, personajes, criaturas, lugares y secretos.

Mientras los libros permanecen completos, sus mundos continúan existiendo.

Sin embargo, algo comienza a alterar su contenido.

Las páginas desaparecen, los recuerdos se borran, los caminos se rompen y algunas criaturas se transforman en seres extraños.

La biblioteca está perdiendo su equilibrio.

Todavía nadie sabe quién está detrás de estos acontecimientos.

La historia deberá desarrollar este misterio progresivamente, sin revelar todas las respuestas desde el principio.

El comienzo de la aventura

Juli descubre un libro extraño dentro de la biblioteca.

No tiene título ni autor.

Cuando lo abre, encuentra la ilustración de un bosque encantado.

En una de las páginas aparece Candy, su pequeña compañera.

De repente, el libro comienza a brillar.

Una fuerza mágica absorbe a Candy y la transporta al interior de sus páginas.

Juli intenta detenerla, pero solamente consigue recuperar un pequeño objeto que Candy llevaba consigo.

Candy ha desaparecido.

Juli descubre que el libro está incompleto y que tendrá que entrar en ese mundo para encontrarla.

Así comienza ENTRE LIBROS.

Objetivo inicial del jugador: rescatar a Candy.

Sin embargo, el rescate será solamente el comienzo de una aventura mucho más grande.

⸻

3. PERSONAJES PRINCIPALES

JULI

Juli será la protagonista inicial.

Su diseño estará inspirado visualmente en una persona real, adaptado al universo fantástico del videojuego.

Características:

* Cabello largo y oscuro.
* Apariencia juvenil.
* Vestimenta de exploradora.
* Tenis deportivos.
* Mochila para guardar objetos.
* Personalidad curiosa, amable y valiente.
* Animaciones expresivas.

Juli podrá:

* Caminar y correr.
* Saltar.
* Interactuar con personajes.
* Recoger objetos.
* Abrir cofres.
* Leer libros y documentos.
* Resolver acertijos.
* Activar mecanismos.
* Descubrir caminos secretos.

Su apariencia debe mantenerse consistente en todos los escenarios y animaciones.

CANDY

Candy será la mascota y compañera de Juli.

No debe tratarse como un simple personaje secundario.

Tendrá personalidad, expresiones, animaciones y habilidades especiales.

Durante la primera parte del juego estará desaparecida y será el objetivo principal de la aventura.

Después de rescatarla, acompañará a Juli.

Candy podrá:

* Detectar rastros mágicos.
* Encontrar objetos escondidos.
* Entrar en espacios pequeños.
* Interactuar con animales.
* Activar determinados mecanismos.
* Descubrir secretos que Juli no puede percibir.

Evolución de Candy

En capítulos posteriores Candy deberá convertirse en un personaje completamente controlable.

Tendrá:

* Movimiento propio.
* Animaciones independientes.
* Habilidades exclusivas.
* Misiones especiales.
* Interacciones diferentes.
* Aventuras donde será protagonista.

IMPORTANTE: La arquitectura debe permitir cambiar entre Juli y Candy sin reconstruir los sistemas principales del videojuego.

⸻

4. EL MISTERIO PRINCIPAL

El antagonista todavía no debe revelarse.

Mi propuesta es que exista un personaje misterioso relacionado con la alteración de los libros.

Su identidad, motivaciones y relación con la biblioteca deberán descubrirse progresivamente.

Quiero que el jugador encuentre pistas a través de:

* Libros antiguos.
* Conversaciones.
* Personajes misteriosos.
* Objetos escondidos.
* Documentos.
* Escenarios alterados.
* Recuerdos recuperados.

No quiero explicar todo mediante diálogos.

El escenario también deberá contar la historia.

El jugador debe sentir curiosidad por descubrir qué sucede realmente.

⸻

5. UNIVERSO Y MUNDOS

La biblioteca será el centro principal de la aventura.

Desde ella se podrá acceder progresivamente a distintos libros y mundos.

Mundos previstos para futuras etapas:

1. Bosque de las Páginas Perdidas.
2. Reino sin Memoria.
3. Reino Sumergido.
4. Mundo de los Sueños.
5. Pueblos Misteriosos.
6. Reinos de los Cuentos.
7. Lugares Secretos.
8. Mundo relacionado con el origen de los libros.

Cada mundo deberá tener:

* Identidad visual propia.
* Personajes únicos.
* Criaturas.
* Misiones.
* Acertijos.
* Objetos coleccionables.
* Secretos.
* Música ambiental.
* Historia independiente conectada con la trama principal.

No desarrollar todos estos mundos ahora.

Solamente preparar una arquitectura que permita incorporarlos posteriormente.

⸻

6. PRIMER CAPÍTULO

EL BOSQUE DE LAS PÁGINAS PERDIDAS

Este será el primer mundo completamente jugable.

Historia del capítulo

Juli entra en el libro donde desapareció Candy.

Descubre un bosque encantado que ha comenzado a deteriorarse porque su historia está incompleta.

Los árboles han perdido sus recuerdos, algunas criaturas están confundidas y ciertos caminos han desaparecido.

Las sombras mágicas protegen determinados lugares e impiden que Juli avance.

Candy se encuentra atrapada dentro de un antiguo santuario.

Para encontrarla, Juli deberá recuperar fragmentos de páginas, ayudar a los habitantes del bosque y resolver un acertijo.

La aventura debe tener un principio, desarrollo y final.

El objetivo es que el jugador consiga rescatar a Candy al terminar este primer capítulo.

7. ESTRUCTURA DE MISIONES DEL PRIMER CAPÍTULO

MISIÓN 1. El libro desconocido

Objetivo:

* Explorar la biblioteca.
* Descubrir el libro sin título.
* Observar la desaparición de Candy.
* Encontrar el objeto que dejó Candy.
* Abrir el portal mágico.

Esta misión funciona como introducción y tutorial.

El jugador aprenderá los controles básicos.

MISIÓN 2. El bosque extraño

Objetivo:

* Entrar al bosque.
* Aprender a caminar y saltar.
* Explorar el escenario.
* Descubrir caminos.
* Encontrar las primeras pistas.
* Evitar los primeros obstáculos.

El jugador debe comenzar a comprender que algo está mal en este mundo.

MISIÓN 3. Los recuerdos perdidos

Objetivo:

* Encontrar fragmentos de páginas.
* Investigar objetos.
* Descubrir qué ocurrió en el bosque.
* Encontrar una criatura que necesita ayuda.
* Ayudarla a recuperar un objeto importante.

Como recompensa, la criatura proporcionará una pista sobre el santuario donde se encuentra Candy.

MISIÓN 4. Las criaturas de las sombras

Objetivo:

* Descubrir qué son las sombras.
* Evitar determinados peligros.
* Aprender a resolver obstáculos.
* Encontrar una ruta hacia el santuario.

Las sombras no deben ser simples enemigos que siempre deban eliminarse.

Algunas podrán evitarse, otras distraerse y otras requerirán resolver algún mecanismo.

MISIÓN 5. El santuario olvidado

Objetivo:

* Encontrar el santuario.
* Explorar sus habitaciones.
* Encontrar símbolos mágicos.
* Descubrir pistas.
* Activar mecanismos.
* Resolver el acertijo principal.

El acertijo deberá exigir observación, memoria y razonamiento.

No quiero que sea una simple secuencia de botones sin sentido.

MISIÓN 6. El rescate de Candy

Juli finalmente encuentra a Candy atrapada dentro de una página mágica.

Para liberarla tendrá que reconstruir la última página del libro.

El jugador deberá utilizar los símbolos y fragmentos recuperados durante el capítulo.

Al completar el acertijo:

* El santuario comienza a iluminarse.
* Las páginas vuelven a su lugar.
* Las sombras desaparecen.
* Candy queda liberada.
* Juli y Candy se reencuentran.

Pero entonces ocurre algo inesperado.

Candy comienza a brillar y aparece una marca mágica sobre ella.

El libro muestra una nueva página que anteriormente estaba vacía.

En ella aparece otro mundo.

Juli descubre que Candy tiene una conexión especial con los libros.

Fin del primer capítulo.

Se desbloquea el siguiente libro, pero su mundo todavía no se desarrolla en esta primera versión.

⸻

8. OBSTÁCULOS Y DESAFÍOS

El juego debe tener diferentes clases de desafíos.

Las sombras

Criaturas creadas por las páginas dañadas.

Podrán:

* Perseguir a Juli.
* Proteger lugares.
* Bloquear caminos.
* Reaccionar a determinados objetos.

Los caminos alterados

Elementos del escenario que impedirán avanzar:

* Puentes rotos.
* Puertas cerradas.
* Árboles mágicos.
* Plataformas.
* Ríos.
* Mecanismos.
* Pasadizos ocultos.

Los acertijos

Deben tener variedad:

* Secuencias de símbolos.
* Memoria visual.
* Orden de objetos.
* Mecanismos.
* Pistas ambientales.
* Rompecabezas.
* Sudoku en actividades opcionales.

Los misterios

El jugador deberá descubrir información mediante la exploración.

No todas las respuestas deben estar disponibles inmediatamente.

⸻

9. MECÁNICAS GENERALES DEL VIDEOJUEGO

El juego deberá incorporar progresivamente:

Exploración

Movimiento libre dentro de los escenarios, rutas alternativas y lugares secretos.

Misiones

Objetivos principales y secundarios.

Diálogos

Conversaciones con personajes, decisiones y pistas.

Inventario

Objetos encontrados, herramientas, coleccionables y elementos necesarios para misiones.

Coleccionismo

Páginas, recuerdos, criaturas, objetos especiales y elementos decorativos.

Acertijos

Desafíos que requieran observación, memoria y razonamiento.

Mascota

Candy tendrá habilidades y personalización.

Juegos adicionales

Memoria, Sudoku y otros minijuegos relacionados con el universo.

Música

Cada mundo tendrá identidad sonora propia.

Guardado

El progreso deberá guardarse localmente.

Mundos desbloqueables

Los libros se irán habilitando conforme se avance en la historia.

⸻

10. ESTILO ARTÍSTICO

Quiero una dirección artística mágica, moderna, colorida y profesional.

No quiero que parezca un juego genérico.

Características:

* Personajes expresivos.
* Ambientes detallados.
* Iluminación ambiental.
* Efectos mágicos.
* Partículas.
* Animaciones fluidas.
* Paletas de colores armoniosas.
* Escenarios con profundidad visual.
* Interfaz elegante.
* Elementos que inviten a explorar.

La biblioteca debe transmitir misterio, calidez y magia.

El primer bosque debe tener:

* Árboles grandes.
* Vegetación abundante.
* Flores luminosas.
* Hongos mágicos.
* Ríos.
* Puentes.
* Ruinas antiguas.
* Elementos interactivos.
* Lugares ocultos.

Los personajes deben tener diseños consistentes.

Antes de crear muchos recursos, establecer una guía visual definitiva para Juli, Candy, la biblioteca y el primer bosque.

⸻

11. EXPERIENCIA DE JUEGO EN ANDROID

La primera versión deberá estar preparada para teléfonos Android.

Controles:

* Joystick táctil o control direccional.
* Botón de salto.
* Botón de interacción.
* Botones adicionales cuando sean necesarios.

Interfaz:

* Indicador de misión.
* Inventario.
* Estado del personaje.
* Acceso al menú.
* Indicadores de objetos importantes.

Los controles deben ser cómodos y no ocupar demasiado espacio.

El juego deberá adaptarse a diferentes resoluciones y relaciones de aspecto.

⸻

12. ARQUITECTURA TÉCNICA

Utilizar Godot 4 y GDScript.

Organizar el proyecto en módulos independientes.

Propuesta inicial:

res://

* assets/
    * characters/
    * environments/
    * objects/
    * effects/
    * ui/
    * audio/
* scenes/
    * main/
    * menus/
    * library/
    * characters/
    * worlds/
    * missions/
    * puzzles/
    * ui/
* scripts/
    * core/
    * characters/
    * systems/
    * inventory/
    * missions/
    * dialogue/
    * save/
    * worlds/
* data/
    * characters/
    * items/
    * missions/
    * dialogue/
    * worlds/
* resources/
* autoload/
* README.md
* PROJECT_STATUS.md
* project.godot

Esta estructura podrá ajustarse después de revisar el proyecto existente.

Preparar sistemas independientes para:

* Control de personajes.
* Cambio entre personajes.
* Administración de mundos.
* Misiones.
* Diálogos.
* Inventario.
* Acertijos.
* Guardado local.
* Progreso.
* Interacciones.
* Audio.

No crear dependencias innecesarias.

No duplicar funcionalidades.

⸻

13. PRESUPUESTO CERO

Es una condición obligatoria.

Herramientas permitidas:

* Godot 4.
* GDScript.
* GitHub gratuito.
* Krita.
* LibreSprite.
* Audacity.
* Blender.
* Recursos originales.
* Recursos con licencias gratuitas compatibles.

No utilizar:

* APIs de pago.
* Servidores de pago.
* Plugins de pago.
* Suscripciones.
* Servicios externos que requieran dinero.
* Recursos con licencias incompatibles.

El juego debe poder ejecutarse sin conexión a internet.

⸻

14. PLAN DE DESARROLLO

No quiero desarrollar todo el juego de golpe.

Trabajaremos por etapas.

ETAPA 1. Diseño

* Historia principal.
* Guía artística.
* Diseño de personajes.
* Arquitectura.
* Diseño del primer capítulo.

ETAPA 2. Proyecto base

* Configuración Godot 4.
* Menú principal.
* Configuración Android.
* Organización de escenas y scripts.

ETAPA 3. Biblioteca

* Escenario principal.
* Personaje Juli.
* Animaciones.
* Interacciones.
* Libro portal.

ETAPA 4. Primer bosque

* Escenario explorable.
* Controles táctiles.
* Movimiento.
* Obstáculos.
* Cámara.

ETAPA 5. Misiones

* Sistema de objetivos.
* Diálogos.
* Objetos.
* Fragmentos de páginas.
* Criaturas.

ETAPA 6. Acertijo

* Mecanismos.
* Símbolos.
* Sistema de resolución.
* Animación de recompensa.

ETAPA 7. Rescate

* Escenario del santuario.
* Candy.
* Secuencia de rescate.
* Final del capítulo.

ETAPA 8. Progreso

* Inventario.
* Guardado.
* Desbloqueo del siguiente libro.
* Pruebas completas.

ETAPA 9. Android

* Optimización.
* Resoluciones.
* Controles táctiles.
* Exportación APK.
* Pruebas reales.

⸻

15. REGLAS DE TRABAJO Y CONTINUIDAD

GitHub será la fuente principal del proyecto.

Antes de modificar cualquier archivo:

1. Revisa el repositorio.
2. Lee README.md.
3. Lee PROJECT_STATUS.md.
4. Identifica las funcionalidades existentes.
5. Comprueba qué está terminado.
6. Evita reconstruir sistemas existentes.

No elimines código funcional sin explicar el motivo.

No sustituyas archivos completos innecesariamente.

Cuando un cambio importante pueda afectar funcionalidades existentes, solicita aprobación antes de realizarlo.

Al terminar cada tarea:

* Actualiza PROJECT_STATUS.md.
* Actualiza README.md cuando sea necesario.
* Enumera los archivos creados.
* Enumera los archivos modificados.
* Explica qué se terminó.
* Explica cómo probarlo.
* Indica errores pendientes.
* Recomienda el siguiente paso.

Nunca afirmes que algo está guardado en GitHub si no se realizó realmente la operación.

⸻

16. TU PRIMER OBJETIVO COMO DESARROLLADOR

Antes de comenzar a programar, quiero que entiendas completamente el concepto de ENTRE LIBROS.

Primero:

1. Revisa el repositorio existente, si está disponible.
2. Analiza los archivos y documentos actuales.
3. Presenta la arquitectura definitiva.
4. Presenta el desarrollo narrativo del primer capítulo.
5. Presenta los diseños conceptuales de Juli y Candy.
6. Presenta el concepto visual de la biblioteca.
7. Presenta el concepto visual del Bosque de las Páginas Perdidas.
8. Explica cómo funcionará el rescate de Candy.
9. Identifica los riesgos técnicos y las dificultades de desarrollo.
10. Presenta un plan realista para completar la primera versión jugable.

NO comiences a desarrollar todos los mundos.

NO generes grandes cantidades de código antes de aprobar el diseño.

Primero quiero revisar y aprobar la propuesta.

⸻

VISIÓN FINAL DEL PROYECTO

Quiero que ENTRE LIBROS sea un videojuego con identidad propia.

Que el jugador comience queriendo rescatar a Candy, pero que después quiera explorar cada libro, descubrir cada secreto y conocer todo lo que esconde la biblioteca.

Quiero que Juli y Candy sean personajes memorables.

Quiero mundos que den ganas de explorar, acertijos que hagan pensar, personajes que tengan historias propias y misterios que se resuelvan poco a poco.

La primera aventura será pequeña, pero debe sentirse como un videojuego completo.

Nuestro primer gran objetivo es terminar una aventura jugable: entrar en la biblioteca, descubrir la desaparición de Candy, explorar el bosque, superar sus pruebas y rescatarla.

A partir de ahí construiremos el resto del universo de ENTRE LIBROS.

No buscamos hacer una demostración visual. Estamos construyendo las bases de un videojuego que podamos ampliar durante mucho tiempo.
```

## Aventura Candy - Entrega 4 (cofre + mapa)
- story_3d.gd: tras el despegue, pausa 2 s, aparece cofre cerca de la casa (celda guardada en entre_paginas_story.json) con "mapa"; estado CHEST_READY; el cofre se recrea si falta; MAP_GOT al tener el mapa; RESCUE al abrirlo.
- map_3d.gd (nuevo): mapa con casa permanente, flecha de Juli, ruta roja hacia el noreste, brujula, zoom y centro Casa/Juli.
- item_db.gd: item "mapa". survival_3d.gd: boton Mapa (visible con mapa) y usar el item abre el mapa.

## Parte 7 - Cama, silla, estante
- block_world.gd: ids BED=27, CHAIR=28, SHELF=29 (OCC ampliado, drops, _emit_furniture con rotacion por param).
- block_atlas.gd: ROWS=16, tiles BLANKET=59, SHELF_FRONT=60.
- furniture_3d.gd (nuevo): dormir de noche (fundido, hora=amanecer, cura), sentarse (boton Levantarse), estante = cofre.
- survival_3d/item_db/recipe_db/hands_view: items cama, silla, estante y recetas (mesa de trabajo).

## Parte 8 - Cofre doble, barril, caja transportable
- Bloques DCHEST=30 (54 espacios), BARREL=31 (18), BOX=32 (9). cap_of() en survival_3d. Tile CRATE=61.
- Caja: al romperla su contenido viaja en survival.carried_boxes (guardado en save_3d "boxes"); al colocarla recupera el contenido.

## Parte 4 - Biomas + arreglo enemigos
- enemy_3d: saltan obstáculos, rompen bloques que estorban (breaker=survival) y si siguen atorados suben de un empujón.
- world_gen: biomas NIEVE (tundra, abetos) y OCEANO (mar profundo >95 m de la isla, arena), dunas en desierto.
- block_world: PLANT 10 alga, 11/12 coral (item "coral"); _gen_cave_life: musgo/helecho/hongo/planta luminosa en suelos de cuevas.
- block_atlas: tiles CORAL_PINK=62, CORAL_ORANGE=63.
- Pendiente: cascadas y cuevas inundadas (dependen del agua con física, Parte 5).

## Parte 5 - Física
- physics_3d.gd (nuevo): agua por celdas (fuentes, caída, flujo hasta 4 celdas, drenado sin fuente), malla translúcida, cubeta/cubeta_agua, manantiales de montaña (cascadas) y charcos en cuevas; arena y grava (BW.SAND=33, GRAVEL=34) que caen sin apoyo.
- Guardado: solo fuentes puestas por el jugador ("water" en save_3d). Naturales se regeneran con el terreno.

## Parte 6 - Guardado/optimización + arreglo cinemática
- story_3d: causa del congelamiento = await de un tween ya terminado (tw_s); ahora se comprueba is_running(). Cámara con rayo anti-oclusión (sube hasta ver el objetivo). Enemigos en modo cinemático (kin) sin física: nunca se atoran.
- Botón "Distancia" (Auto/Cerca/Media/Lejos) guardado en user://entre_paginas_cfg.json; manual desactiva el ajuste automático.
- Objetos del suelo se guardan (save_3d "drops", tope 150).

## Cinemática dramática (v2)
- Barras de cine, luz roja en la nave, cámara que sigue a cada soldado al bajar (contrapicado) con temblor al aterrizar, primer plano de Candy (FOV 42), cámara sigue al capitán al subir por el haz.
- Perro guardián: si un paso tarda >22 s, _rescue() completa la escena (se va la nave, aparece el cofre).

## Parte 9 + controles
- grid_craft_3d.gd (nuevo): cuadrícula 2x2 / 3x3 (cerca de mesa), coincidencia exacta con RECIPES, mano secundaria (antorcha=luz), accesorio mochila (+12 espacios, cap_inv()). Guardado en save_3d "extras". Botón "Crafteo" (14,470).
- Primera persona: botones PICAR/USAR eliminados; tap = usar/colocar/abrir en la "x" del centro, mantener = picar. Mira = "x".
- Juli más rápida: walk 3.9, run 6.7.

## Aventura Candy - Mejora PARTE 1 (mapa ilustrado + ruta completa)
- adventure_route.gd (nuevo): ÚNICA fuente de la ruta (10 puntos casa -> Candy), regiones (bosque, falda con niebla, montañas gigantes, lava, acantilados, ciudadela), zonas de lava, acantilados, massif()/massif_height() para las montañas. Las partes 2-5 del mundo 3D deben leer estos mismos datos.
- map_3d.gd (reescrito): mapa de pergamino con relieve sombreado, montañas ilustradas, bosques, sendero con flechas y antorchas, niebla, lava animada, acantilados, esqueletos, destino con Candy y X pulsante, rosa de vientos, escala, avance y distancias. Vistas: Ruta completa / Casa / Juli.

## Aventura Candy - Mejora PARTE 2 (recorrido 3D y montañas)
- adventure_route.shape(): modifica la altura en world_gen.mainland: montañas gigantes (hasta ~98 m), camino que asciende hasta 46 m, camino siempre sobre el agua, meseta de la ciudadela en el destino. biome()=MONTANA en el massif; sendero de tierra clara en biome_color; línea de nieve más alta en el massif.
- horizon_3d.gd (nuevo): malla gruesa del mismo relieve (4 m bajo el terreno) para ver las montañas desde lejos. camera far 1100.

## Aventura Candy – Parte 3 (niebla, antorchas, lava)
- Nuevo `adventure_fx_3d.gd` (activo desde que tienes el mapa): niebla de montaña progresiva (`weather.mist`), ~60 antorchas alternadas a los lados del camino (t 0.44–0.985; solo 5 luces reales reasignadas a las más cercanas + brasas), 3 cruces de lava (`Route.LAVA_T`) con ciclo de 8 s (4.5 s activa, aviso parpadeante, costra fría), daño por `health.damage` y lentitud, luz y brasas, cascadas de lava en paredes laterales, ceniza.
- `adventure_route.gd`: `LAVA_T`, `lava_centers()`; `map_3d.gd` dibuja la lava en esas posiciones; `weather_3d.gd`: variable `mist`; `survival_3d.gd`: crea `adv_fx`.

## Aventura Candy – Parte 4 (acantilados, plataformas, checkpoints)
- `adventure_route.gd`: `CHASM_T` (3 grietas, t .885/.918/.951; `shape()` hunde el terreno 26 m), `CHECK_T` (6 puntos de control).
- `adventure_fx_3d.gd`: plataformas de piedra con colisión (recta / zigzag / escalones), lava visual en el fondo, pilares con gema que se activan al acercarte, caída (y < checkpoint−9) devuelve al último punto con 2 de daño.

## Aventura Candy – Parte 5 (esqueletos y combate)
- Nuevo `skeleton_3d.gd` (CharacterBody3D cinemático, capa 4, Interactable "Atacar"): persigue (vista 15 m, correa 16 m), golpea con aviso (daño 2 / capitán 3.5 vía `health.damage`), recibe daño por `hurt()` → compatible con `combat.melee_hit`, flechas y puños (1). Suelta huesos. No entra en grietas (rechaza saltos de altura >1.6 m).
- `adventure_fx_3d.gd`: `SKEL_GROUPS` (t .50 .57 .66 .725), ciudadela (capitán + 5 guardias en anillo alrededor de Candy); aparecen al acercarse a 75 m. No se guardan: reaparecen al recargar.

## Aventura Candy – Final (rescate)
- `story_3d.gd`: estado RESCUED=6, `candy_wait_at(pos)` (Candy visible y quieta en la ciudadela al acercarse), `complete_rescue()` (Candy te sigue, cura 20, aviso).
- `adventure_fx_3d.gd`: al derrotar al capitán y los 5 guardias y estar a <22 m del destino se completa el rescate; al reiniciar la aventura se limpian esqueletos y checkpoints.

## Actualización mayor – ETAPA 1 (colocación de bloques)
- `survival_3d.gd`: `_resolve` usa la normal ajustada al eje y coloca en la celda vecina de la cara apuntada (voxel y bloque), sin exigir suelo; `_bridge` ya no redirige; sin previsualización (`_show_ghost`/`_live_ghost` anulados, `quick_place`=true, botón "Colocar" oculto) y sin marcador de contorno (`_update_marker`).

## ETAPA 2 (controles y configuración) + caída de objetos
- `touch_controls_3d.gd`: botón CORRER eliminado; correr = doble toque rápido sobre ▲ (se mantiene mientras sigas presionando; soltar = caminar); `btn_scale` (0.8/1.0/1.25) escala todos los botones.
- `survival_3d.gd`: botón "Ajustes" (tamaño de botones, velocidad al caminar y al correr, guardado en `entre_paginas_cfg.json`); objetos soltados (`drops`) caen por gravedad si se rompe lo que los sostiene (`_drop_gravity`).

## ETAPA 3 (menú organizado) + barras continuas
- `survival_3d.gd`: botón "Pausa" abre un menú con 3 secciones (Configuración / Mundo y partida / Pruebas). Los botones antes sueltos en pantalla (Creativo, Bloques, Distancia, Aventura, Reiniciar, Mapa, Crafteo, Candy, Probar juego, Alcance) se reubican dentro del menú (mismo nodo, misma lógica). Configuración con barras continuas: tamaño de botones, velocidad caminar/correr, salto, sensibilidad de cámara, campo de visión; guardado en `entre_paginas_cfg.json`.
- `camera_rig.gd`: `sens`, `fov_bonus`, `set_fov_bonus()`.

## ETAPA 4 (vista, hambre, HUD limpio) + fix `hud` en `_build_pause_menu`
- `camera_rig.gd`: FOV primera persona 72→84. `hunger_3d.gd`: consumo ~2.5× más lento. `hud_3d.gd`: sin retrato/nombre/caja de objetivo (objetivos siguen internos); corazones y hambre arriba a la izquierda.
- `survival_3d.gd`: `_build_pause_menu(hud)` recibe el CanvasLayer (corrige error de parseo).

## ETAPA 5 (terreno despejado, vegetación y fauna)
- `cabin_level.gd`: ya no se construye la cabaña de bloques (`CabinBlocks`), ni el interior, ni los POI de la cabaña (solo queda el Árbol de páginas).
- `cabin_builder.gd`: `DECOR=false` (cerca, letrero, farolas, fogata, casita, huerto, leña, porche desactivados), `CLEAR_R=20` (terreno plano y sin vegetación en el radio), menos árboles/pasto/arbustos/rocas/flores/hongos.
- `block_world.gd`: flores y plantas por chunk reducidas a la mitad y fuera de radio 20. `fauna_3d.gd`: máx. 8 animales, manadas de 1–2, nada en radio 22.

## ETAPA 6 (animales y granjas)
- `animal_3d.gd`: domesticación (al darles de comer se vuelven `tamed`: su corral = donde los alimentas, no desaparecen, no saltan vallas, rondan ≤4.5 m del corral, se guardan), comida favorita por especie (`_likes`) → celo (`love`) → cría entre dos de la misma especie (`fauna.breed`, bebé que crece en 180 s, enfriamiento 240 s), huevos/lana/leche/trufa/plumas solo de adultos domesticados, al matarlos sueltan carne + cuero/lana/plumas.
- `fauna_3d.gd`: `breed()`, tope 40 domesticados, guardado con edad/estado, los domesticados lejanos esperan quietos a que cargue el terreno (no caen).

## Etapa 7 — Minijuego de cocina rediseñado
- Nuevo `kitchen_stage_3d.gd`: escenario dibujado por código a pantalla completa (pared, mesada, tabla, fregadero, estufa con llamas, horno, plato). Actividades: cortar (deslizar), pelar (franjas), lavar (frotar manchas), mezclar/batir (círculos), amasar (aro al ritmo), temperatura (mantener presionado), voltear (aro verde), tiempo/hornear (dorado, tocar SACAR), emplatar (arrastrar en orden). Resultado con plato y estrellas.
- `cooking_3d.gd` reescrito: misma API (start, level, xp, best, made, export/import) y misma lógica de calidad/XP; UI = escenario + etiquetas superiores + Cancelar/Aceptar.
- Sin probar en Godot.

## Etapa 8 — Menú de fabricación (libro de recetas) rediseñado
- `recipe_book_ui.gd`: marco casi a pantalla completa; categorías como pestañas horizontales arriba; recetas como tarjetas con icono en cuadrícula que se acomoda sola (HFlowContainer); panel de detalle a la derecha con vista previa grande, materiales con icono y cantidad tengo/necesito, botón Fabricar.
- Los iconos reutilizan el dibujo de las casillas del inventario (`inv_slot.gd`), así se ven igual que en la barra.
- API intacta (`open`, `close`, `refresh`, `_make`). Sin probar en Godot.

## Etapa 9 — Saltos del rescate de Candy más fáciles
- `adventure_fx_3d.gd` (`_build_cliffs`): losas más largas (3.6→4.6 m) y anchas (4.2→5.0), hueco entre losas 1.9→1.0 m, zigzag 1.6→0.8 m, escalones 0.45→0.3 m. Mismo diseño (recto / zigzag / ascendente), alcanzable caminando.
- Sin probar en Godot.

## Etapa 10 — Materiales y bloques más reconocibles
- `inv_slot.gd`: nuevo icono "tblock" = cubo isométrico con las MISMAS texturas del atlas del mundo (tronco, tablón, piedra, tierra, arena, grava, mesa, cofre, aparatos, y menas: carbón, cobre, hierro, oro). Nuevo icono "ingot" (lingotes). Tabla `TILES` objeto -> [mosaico arriba, mosaico lados]; filtro NEAREST.
- `inventory_ui_3d.gd`: `_shape_of` usa "tblock"/"ingot" (también lo usa el libro de recetas).
- `block_atlas.gd`: manchas de mena más grandes y numerosas (9 manchas, radio 2.4–4.4) en las texturas de los bloques de mena.
- Gemas (diamante, esmeralda, cuarzo, cristal) siguen como gema facetada.
- Sin probar en Godot.

## Fix Etapa 7 — `cooking_3d.gd`: funciones `_accept/_cancel/_close` duplicadas (error de análisis). Quedó una sola copia.

## Partes 1+2 (nuevo encargo) — Saltos y final cinematográfico del rescate
- `player_3d.gd`: salto más alto (jump_velocity 6.3→7.2), tiempo de coyote 0.12 s, salto memorizado 0.14 s, ayuda en bordes (si choca con un borde bajo de ≤0.6 m en el aire, se impulsa y sube).
- `story_3d.gd`: nueva cinemática `play_farewell(dest)`: la nave (misma de cubos) baja sobre la ciudadela, figura encapuchada sin rostro sostiene a Candy, diálogo con voz grave procedural («Esta vez ganaste… regresaré, Juli. No te olvides de Daac.»), la nave se eleva, suelta a Candy (cae suave, destellos), se pierde en el cielo, cámara vuelve a Juli, Candy corre y salta de alegría con corazones, `complete_rescue()` y banner «¡Candy ha regresado!». Watchdog de 80 s por si se traba. `has_map()` falso tras RESCUED y el mapa ya no se repone.
- `adventure_fx_3d.gd`: al llegar a RESCUED se limpia todo lo temporal (`_cleanup`: plataformas, lava, antorchas, checkpoints, esqueletos, ceniza, niebla); `_finale` ahora llama a `play_farewell`.
- Sin probar en Godot. Pendiente: Partes 3-6 (introducción dedicada).

## Partes 3-6 (nuevo encargo) — Introducción dedicada a Juli
- Nuevos: `scenes/menus/intro.tscn`, `scripts/core/intro_dedication.gd`. `project.godot`: main_scene = intro.tscn (el menú principal sigue existiendo, accesible desde la pantalla final).
- Contenido: biblioteca 3D, recorrido de cámara, título + lema, libro mágico abierto, 6 páginas (texto íntegro, ilustraciones dibujadas por código, vuelta de página, puntos de progreso), Saltar, pantalla final con CONTINUAR, transición cinematográfica, música generada (hilo). Continuar partida / Menú y herramientas como accesos secundarios.
- Sin probar en Godot.
