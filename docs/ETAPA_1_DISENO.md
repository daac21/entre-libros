# ENTRE PÁGINAS — Etapa 1: Diseño (aprobado)

> Nombre usado originalmente por error: ENTRE LIBROS. Ver PROJECT_MASTER_HISTORY.md.

Estado: PROPUESTA. No hay código hasta que se apruebe.

---

## 0. Decisiones técnicas base

| Tema | Decisión |
|---|---|
| Motor | Godot 4.8, renderer Mobile |
| Orientación | Horizontal, 1280x720, stretch `canvas_items`, aspect `expand` |
| Vista de juego | **2D lateral (side-view) con parallax** y plataformas ligeras. Motivo: tu documento pide saltar, puentes, plataformas y "profundidad visual"; las hojas de Juli/Candy están diseñadas de perfil. |
| Arte | Sprites 2D ilustrados (estilo de tus hojas de referencia) |
| Datos | Misiones, ítems y diálogos en archivos `.json` / `.tres`, no dentro del código |

Líneas para `project.godot`, sección `[display]`:

```
window/size/viewport_width=1280
window/size/viewport_height=720
window/handheld/orientation=0
```

---

## 1. Arquitectura definitiva

### Autoloads (singletons)

| Nombre | Función |
|---|---|
| `EventBus` | Señales globales (misión completada, ítem recogido, etc.). Evita dependencias entre sistemas. |
| `GameState` | Personaje activo, mundo actual, banderas de progreso. |
| `SaveSystem` | Guardar/cargar JSON local (`user://`). |
| `Inventory` | Ítems, fragmentos de página, coleccionables. |
| `QuestManager` | Misiones y objetivos (lee `data/missions/`). |
| `DialogueManager` | Diálogos y pistas (lee `data/dialogue/`). |
| `WorldManager` | Carga de mundos/libros, desbloqueos. |
| `AudioManager` | Música por mundo y efectos. |

### Personajes (Juli ⇄ Candy sin reconstruir nada)

```
CharacterBase (CharacterBody2D)   <- movimiento, gravedad, animación
 ├─ Juli  (saltar, abrir, leer, activar)
 └─ Candy (olfatear, espacios pequeños, habilidades propias)

Controller (input táctil/teclado) -> controla al personaje "activo"
```

El controlador no sabe quién es el personaje. Cambiar de Juli a Candy es cambiar a quién apunta `GameState.active_character`.

### Interacciones

Todo objeto interactivo hereda de `Interactable` (área + señal `interacted`). Cofres, puertas, libros, NPCs y mecanismos usan lo mismo.

### Estructura de carpetas

```
res://
 ├─ assets/ (characters, environments, objects, effects, ui, audio)
 ├─ autoload/
 ├─ scenes/ (main, menus, library, characters, worlds, puzzles, ui)
 ├─ scripts/ (core, characters, systems, inventory, missions, dialogue, save, worlds)
 ├─ data/ (items, missions, dialogue, worlds)
 ├─ resources/
 └─ docs/
```

### Mundos como "libros"

Cada mundo es una escena + un archivo `data/worlds/<id>.json` (nombre, escena, requisitos de desbloqueo). Agregar el mundo 2 después = agregar un JSON y una escena.

---

## 2. Capítulo 1 — Desarrollo narrativo

**Idea de diseño:** las partes dañadas del bosque se ven como un **boceto a lápiz sin color**. Al recuperar páginas, el color vuelve. El jugador "ve" el progreso sin texto.

| # | Misión | Qué hace el jugador | Qué aprende |
|---|---|---|---|
| 1 | El libro desconocido | Recorre la biblioteca, ve desaparecer a Candy, recoge su **collar-llavero**, abre el portal | Caminar, interactuar |
| 2 | El bosque extraño | Entra, camina, salta, encuentra primeras pistas y un puente roto | Saltar, plataformas |
| 3 | Los recuerdos perdidos | Reúne **fragmentos de página**; ayuda a una criatura (ej. un búho archivista) a recuperar su objeto; recibe pista del santuario | Inventario, diálogos |
| 4 | Las criaturas de las sombras | Sombras que se **evitan**, se **distraen** (con luz/objeto) o se **neutralizan con un mecanismo** | Sigilo y obstáculos, sin combate |
| 5 | El santuario olvidado | Explora 3 salas, descubre símbolos, activa mecanismos | Observación |
| 6 | El rescate de Candy | Acertijo final, reconstruye la última página, libera a Candy | Todo lo anterior |

**Final:** Candy brilla, aparece una marca mágica y el libro muestra una página nueva (siguiente mundo bloqueado).

---

## 3. Acertijo principal y rescate de Candy

**Diseño pensado para observación + memoria + razonamiento:**

1. **Sala 1 — Murales:** 3 murales cuentan, en imágenes, la historia del bosque en un orden concreto. El jugador la **observa** (no hay texto que lo explique).
2. **Sala 2 — Símbolos:** cada fragmento de página recuperado en el capítulo lleva un símbolo. El jugador debe recordar **dónde** encontró cada uno y asociarlo con el mural correspondiente.
3. **Sala 3 — La página final:** un tablero con huecos. El jugador coloca los fragmentos **en el orden de la historia** que vio en los murales. Si se equivoca, el tablero reinicia y las sombras se agitan (sin castigo grave).
4. **Recompensa:** las páginas vuelan a su lugar, el color vuelve al bosque, las sombras se disuelven, Candy queda liberada.

Un **sistema de pistas opcional** (Candy-recuerdo o el búho) evita que alguien se bloquee.

---

## 4. Conceptos visuales

### Juli y Candy
Se toman de tus hojas de referencia (`docs/juli_ref.png`, `docs/candy_ref.png`):
- **Juli:** cabello largo castaño-vino, playera negra, jeans, tenis blancos con detalle azul marino, mochila café, muñequeras.
- **Candy:** cachorra café y crema, orejas oscuras, **pañuelo morado con huella**.
- **Paleta ancla:** morado (Candy y magia), café cálido (madera/libros), azul marino (Juli).

### La biblioteca
Sala circular de varios niveles, estanterías altas, lámparas cálidas, polvo flotando en haces de luz, una mesa de lectura central. El libro sin título brilla suave. Paleta: ámbar, madera oscura, morado de acento.

### El Bosque de las Páginas Perdidas
Árboles enormes con hojas como páginas, flores y hongos luminosos, río, puentes, ruinas. Paleta: verdes profundos + cian/morado luminoso. Zonas dañadas: boceto sin color.

---

## 5. Riesgos técnicos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| **Animar a Juli y Candy** con arte ilustrado de ese nivel de detalle | Alto | Animación *cutout* (partes separadas + AnimationPlayer) en vez de cuadro por cuadro. Pocas animaciones al inicio: idle, caminar, saltar, interactuar. |
| **Origen y licencia del arte de referencia:** las hojas parecen generadas con IA; esto puede complicar derechos de autor en un juego comercial | Medio-alto | Antes de monetizar, rehacer o repintar los sprites finales en Krita a partir de la referencia. |
| Consistencia visual entre escenas | Medio | Guía visual y paleta fijas antes de crear fondos. |
| Controles táctiles cómodos | Medio | Probar pronto en el teléfono real, no solo en la PC. |
| Rendimiento (partículas, luces) | Medio | Pocas luces 2D, partículas ligeras, probar en un Android modesto. |
| Exportar el APK | Bajo-medio | Configurarlo temprano (Etapa 2), no al final. |
| Alcance | Alto | Solo capítulo 1; los demás mundos son solo la arquitectura. |

---

## 6. Plan realista de la primera versión jugable

Cada etapa termina con algo que se puede **probar en el teléfono**:

| Etapa | Entregable probable |
|---|---|
| 2. Base | Menú principal, pantalla horizontal, APK de prueba que abre |
| 3. Biblioteca | Juli camina por la biblioteca y entra al libro (con arte provisional) |
| 4. Bosque | Escenario recorrible con salto, cámara y controles táctiles |
| 5. Misiones | Misiones, diálogos, inventario, criatura del búho |
| 6. Acertijo | Las 3 salas del santuario funcionando |
| 7. Rescate | Escena final con Candy |
| 8. Progreso | Guardado y desbloqueo del libro siguiente |
| 9. Android | Optimización y APK final |

**Estrategia:** primero todo con **arte provisional** (siluetas y bloques de color) para validar jugabilidad; el arte final se reemplaza al final de cada etapa. Así nunca quedas bloqueado por falta de arte.

---

## 7. Para aprobar

- [ ] Vista lateral 2D con parallax
- [ ] Arquitectura (autoloads, `CharacterBase`, `Interactable`, mundos en JSON)
- [ ] Idea del "boceto sin color" como señal visual de progreso
- [ ] Diseño del acertijo (murales → símbolos → página final)
- [ ] Estrategia de arte provisional primero
