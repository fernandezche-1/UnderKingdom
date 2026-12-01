# UnderKingdom: tareas

## Ahora

1. **Jugar las zonas vestidas:** seis zonas están vestidas y comprobadas sin ventana, pero falta jugarlas a mano. Lista "Por jugar", abajo.
2. **Sonido:** poner sonido con ElevenLabs a los eventos que no tienen (P78, tres lotes) y escuchar el `GameAudio` de Francisco jugando. Sección "Sonido", abajo.
3. **Arte de los atuendos:** E2 (soldado), E3 (caballero de la cripta) y E4 (abrigo), con IA y la receta de P46, sección 10, y las tiras que faltan de E1.

## Hecho

- **Fase 1, los ASCII:** hecha el 2026-11-08.
- **Fase 2, las piezas en Godot:** hecha, salvo el arte de los atuendos.
- **Fase 3:** las ocho zonas están generadas, con su `_combate` montada y vestidas (P73). Calabozo y castillo, además, jugados a mano.
- **Integración de v4-2 y v4-6ex** (2026-11-29): la reorganización de carpetas, el sonido de Francisco, y de Armando el arte de rodar y cubrirse de los harapos y la vida que se conserva entre mapas. De nuestra rama siguen P74 y P75. P76 (sonido con ElevenLabs) se descartó y está en `documentacion/historial/`.

Los pasos, las notas de cada zona y las plantillas de prompt están en `documentacion/historial/TASK_FASES_1_A_3.md`.

Las reglas del mundo siguen en `documentacion/desarrollo/P46_MACRO_MAPA.md`: conexiones, desbloqueos por zona y verificador. Si se vuelve a tocar un ASCII o una conexión, se corre `python3 herramientas/macro_mapa/verificar_mundo.py` (0 errores), se regenera el Atlas con `datos_atlas.py` y se vuelve a publicar.

---

## Por jugar

Cada zona se marca al jugarla a mano entera. Los cambios salen de las notas de prueba: tecla N jugando, y después "aplica las notas de prueba".

- [ ] **Cementerio:** ver la fosa agrandada y sus oleadas.
- [ ] **Minas:** sin nada que decidir.
- [ ] **Mazmorra:** decidir la pieza del suelo que se hunde, que sigue morada.
- [ ] **Ruina:** decidir la luz ambiente de la `_combate` y ver la densidad de la nieve y la escarcha.
- [ ] **Profundidades:** sin nada que decidir.
- [ ] **Infierno:** sin nada que decidir.

Además, al jugar:
- **Calabozo:** se empieza sin espada (`prisn.tscn`); con la espada oxidada, rodar y cubrirse usan el arte nuevo de Armando (`roll_1` y `defense`).
- **Castillo:** la repisa de la palanca (filapli, x 69-74) queda 4 piezas sobre el suelo de la antecámara. Se sube con E1, pero la cabecera dice que ningún escalón pasa de 3.
- **Jefes:** jugar los nuevos y ajustar su dificultad, sobre todo tras el nerfeo de la espada (P75).
- **Cofres (P79):** el del calabozo y uno del castillo, con teclado y con mando: el aviso "[E] Abrir" (o el botón), la tapa, la luz y las chispas. En las minas, que el Mimic enseña el mismo aviso y despierta al pulsar E.

---

## Sonido (`SISTEMA_AUDIO.md`)

El sistema es el `GameAudio` de Francisco. Sus 107 WAV son una mezcla provisional sintetizada (`audio/herramientas/generar_audio.py`).

### Sonidos que faltan, con ElevenLabs (`documentacion/desarrollo/P78_SONIDO_ELEVENLABS.md`)

Solo se pone sonido a los eventos que hoy no suenan; los 107 sintetizados se quedan como están. Lo nuevo va a `audio/elevenlabs/`. La lista de cada lote, con su script, prompt y estado, está en P78, sección 4.

Por lote: "genera el lote N" (Claude conecta los scripts y enseña el gasto antes de generar) → escuchar las tomas en el juego con **M** (Modo dev) y elegir con Enter o pedir rehacer con R → "aplica las elecciones de sonido" → jugar donde dice P78 y anotar con N. Estado: `python3 herramientas/sonido/sonidos.py estado`.

- [x] 0. Preparación: carpeta `audio/elevenlabs/` con variantes, `sonidos.py` y el probador (M).
- [ ] 1. Enemigos y combate (5): alerta "!" y búsqueda "?", salir de la tierra, golpear y romper paredes agrietadas.
- [ ] 2. Puertas, sellos y llaves (6): tumbas sello, puerta con llave, velas, hielo de [P6], llave del carcelero.
- [ ] 3. Recogibles y entorno (4): fragmento de vida, mejora encontrada, llama eterna, escombros.

**Plantillas de prompt:**

| Para | Prompt |
|---|---|
| Generar un lote (conecta los scripts y enseña el gasto antes) | `Genera el lote 1 de sonidos (P78).` |
| Solo una parte | `Genera del lote 1 solo efectos/alerta y efectos/alerta_busqueda.` |
| Con tope de gasto | `Genera el lote 2 de sonidos, sin pasar de 1000 créditos.` |
| Con otro estilo (cambia los prompts en `sonidos.json`) | `Genera el lote 1 de sonidos. Quiero la alerta más grave y seca, menos metálica.` |
| Integrar lo elegido con M y rehacer lo pedido con R | `Aplica las elecciones de sonido.` |
| Rehacer uno ya integrado | `Rehaz efectos/romper: suena muy ligero, lo quiero más pesado.` |
| Ver cómo va | `¿Cómo va el sonido? Dime el estado de los lotes.` |

Entre generar y aplicar: ejecutar cualquier escena desde Godot, M, escuchar las tomas (2-9), Enter para elegir y R para rehacer. Después de aplicar, reiniciar el juego para que cargue los sonidos nuevos.

### Pruebas de escucha del sistema

De su documento:

- [ ] 1. Con auriculares y con altavoces: que la narración se entienda sobre la música y que el sonido posicional marque de dónde vienen los ataques.
- [ ] 2. Prisión, calabozo y castillo: pasos al cambiar de velocidad, escalera, salto, guardia, rodada y el fundido entre zonas.
- [ ] 3. La Ultimate completa e interrumpida; cruzar el fuego infernal con el Fire Knight; que las colas se corten tras daño y muerte.
- [ ] 4. Contra el Capitán, la Reina y el Caballero: las tres fases; un encuentro con oleadas y uno del infierno.
- [ ] 5. Los seis volúmenes en los dos menús: cerrar desde Salir, volver a abrir y ver que se conservan. Pasar rápido varias líneas con la Reina y el Barquero y ver que no queda una vocalización anterior.

Un sonido de Francisco que no convenza se ajusta con su perfil en `audio/catalogo.gd` (tono por enemigo, voz por hablante). Un mapa o un enemigo nuevo se añade a `MAPAS` o a `ENEMIGOS` de ese catálogo.

---

## Otros pendientes del proyecto

- **Calabozo:** la Escalera2 lleva `ignore_normal_terrain_while_climbing = true`, puesto a mano en la base (`mapas/tng/tiles_calabozo.tscn`, v4-2). Se pierde al regenerar: antes hay que llevarlo al constructor o a la `_combate`.
- **Licencias:**
  - Pixel Fantasy Caves: el ZIP no trae licencia; confirmar de dónde se bajó (`graficos/terceros/pixelfantasy_cavernas/ORIGEN.txt`);
  - `Final.zip` (Anokolisa): su nota pide no dar crédito si se cambia el arte; anotarlo en un `ORIGEN.txt` cuando se use.
  - los packs de `graficos/terceros/` cuyo `ORIGEN.txt` dice "por confirmar" (los Elementals, Demon Slime, Cthulhu, Frost Guardian, mino, Lively NPCs, Raou, el Dungeon Tile Set, el esqueleto de Jesse M y las barras de vida): procedencia y licencia (P72).
- **Duplicado:** `graficos/terceros/baldosas_mazmorra/Dungeon Tile Set.png` y `copia_prueba/Dungeon Tile Set.png` son el mismo PNG con dos uids. Unificarlos pide cambiar uids en escenas, no solo rutas (P72, `ORGANIZACION.md`).
- **Arte:**
  - escala del diablillo, que a escala 1 se ve más grande que el Player;
  - enemigos y decorados de Gothicvania (`Legacy Collection/Assets/Gothicvania/`);
  - un tileset propio por tema. Pasos en `mapas/fuentes/LEYENDA.md`, sección 8.
- **Atuendos:** arte con IA de E2, E3 y E4, y terminar las tiras de E1 (P46, sección 10; P68).
- **Llave del Caballero:** `objetos/recogibles/llave_jefe_m1.tscn` se dibuja a escala 1.5, no entera.
- **Ramas:** la integración va en `edwin/integrar-v4-6ex`, con PR hacia `v4-6ex` cuando se pida (`AGENTS.md`). Decidir con el equipo qué pasa con `main` y con la rama `v5`.
