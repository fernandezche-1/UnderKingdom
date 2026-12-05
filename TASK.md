# UnderKingdom: tareas

## Ahora

1. **Jugar las zonas vestidas:** seis zonas están vestidas y comprobadas sin ventana, pero falta jugarlas a mano. Lista "Por jugar", abajo.
2. **Sonido:** poner sonido con ElevenLabs a los eventos que no tienen (P78, tres lotes) y escuchar el `GameAudio` de Francisco jugando. Sección "Sonido", abajo.
3. **Arte de los atuendos:** E3 (caballero de la cripta) y E4 (abrigo), con IA y la receta de P46, sección 10, y las tiras que faltan de E1. E2 (soldado) está hecho (P86); le faltan el ataque aéreo y los prompts.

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

Al abrirla con F6, el Player llega con las habilidades del camino obligatorio, sin robo de vida (P82); para tenerlas todas, Modo dev, "Desbloquear habilidades".

- [ ] **Castillo, el Rey Caído por patrones (P84):** con la espada y sin Rodar, como se llega. Si los avisos se leen (estrella dorada: Tajo y Estocada; roja: Salto), si la Estocada se salta con comodidad, si las ondas del Salto se ven sobre el suelo del trono, si el parry se descubre como la forma de ganarle y cuántos intentos cuesta (la meta, de 1 a 3). La galería tiene su sala en el piso H.
- [ ] **Cementerio:** ver la fosa agrandada y sus oleadas, y la casa del sepulturero (P81): que las puertas se abren a tiempo corriendo y rodando, y que se entiende que dentro no hay peligro. El Capitán por patrones (P83): si los avisos se leen, si las ventanas de castigo bastan, si las plataformas de la sala (filas 84 y 81) sirven para esquivar el Ultimate y cuántos intentos cuesta.
- [ ] **Minas, el Caballero de la Reina por patrones (P85):** con lo que se llega (espada, Rodar, Ráfaga y parry). Si los avisos se leen (estrella dorada: Disparo y Patada; roja: Lluvia y Rayo), si los huecos de la Lluvia se ven a tiempo, si el Rayo se salta con comodidad, si se descubre que el parry a la Patada lo aturde y cuántos intentos cuesta. La galería tiene su sala en el piso I.
- [ ] **Mazmorra:** decidir la pieza del suelo que se hunde, que sigue morada.
- [ ] **Ruina:** decidir la luz ambiente de la `_combate` y ver la densidad de la nieve y la escarcha.
- [ ] **Profundidades:** sin nada que decidir.
- [ ] **Infierno:** sin nada que decidir.

Además, al jugar:
- **El soldado (E2, P86):** recogerlo (en la galería, piso A, o Modo dev, "Siguiente atuendo") y jugar con él: si el arco del tajo encaja con su espada, si la defensa con la espada en vertical se lee, si el ataque aéreo de pie (provisional) desentona, si se nota que las tiras venían a escalas distintas y la Ultimate con su cúpula de fuego.
- **Calabozo:** se empieza sin espada (`prisn.tscn`); con la espada oxidada, rodar y cubrirse usan el arte nuevo de Armando (`roll_1` y `defense`).
- **Castillo, la reja de `[H2]` (P52, sección 6):** que la reja nueva se lee como "se pasa por abajo" (desde el sótano, antes del Rey) y que los avisos al chocar, sin Rodar y con él, se leen bien; probarlo también con mando.
- **Castillo:** la repisa de la palanca (filapli, x 69-74) queda 4 piezas sobre el suelo de la antecámara. Se sube con E1, pero la cabecera dice que ningún escalón pasa de 3.
- **Jefes:** jugar los nuevos y ajustar su dificultad, sobre todo tras el nerfeo de la espada (P75).
- **Estética (P80):** cruzar varias transiciones (el fundido) y ver el título de cada zona la primera vez y al volver; el polvo al saltar, aterrizar, girar y rodar, y la estela al rodar y en el dash, con los harapos y con otro atuendo; recibir daño hasta 1 corazón (franja, temblor y latido) y curarse. Las partículas de ambiente (sección 8) en el calabozo, el exterior y la cripta del cementerio, las minas, las profundidades y el infierno: la densidad, si estorban en las peleas y si el polvo se ve bien solo junto a las luces. Vencer a un jefe de sala (la galería tiene el Crystal Mauler): el nombre y el epíteto al cerrarse, si se leen sobre el fondo y si tapan la pelea; la cámara lenta, el destello, las explosiones y el silencio, y si la espera hasta el botín se hace larga (el Capitán, con su muerte lenta, es la más larga). Revisar los epítetos. Las monedas (sección 11): el salto y el rebote, si se pierden por las cornisas, el alcance del imán, el tono que sube al recoger seguidas y si sobran con una por enemigo. Las fogatas de los checkpoints (sección 12): si las brasas se ven antes de tocarlas, el pico de luz al prender y el avivón al volver a una encendida (Modo dev, "Apagar fogatas", para repetir). La lava y el agua (sección 13): si las crestas y el pulso de la lava distraen, el reflejo del Player en el agua de la mazmorra y la ruina y si sobran destellos. El arco del tajo y las chispas (sección 14): si el arco tapa al enemigo o se queda corto con el soldado, si las chispas se ven sobre enemigos claros y oscuros y el arco en el ataque aéreo. Los detalles (sección 15): si los escombros se ven en las zonas oscuras (la pared de la galería, el calabozo, las profundidades), si el temblor y el polvo de las puertas se notan y no distraen al cerrarse una sala de jefe, el tinte bajando de zona en zona (y si el rojo del infierno tapa a los enemigos rojos) y los menús con teclado, mando y ratón (si la flecha va lenta al bajar deprisa y si los fundidos se notan lentos).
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
- [ ] 3. Recogibles y entorno (5): fragmento de vida, mejora encontrada, llama eterna, escombros y la fogata del checkpoint al prender.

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

- [ ] 0. Que la música y el ambiente de cada zona vuelvan a empezar sin corte y sin siseo de ruido blanco (bucles rehechos el 2026-12-04, `SISTEMA_AUDIO.md`).
- [ ] 1. Con auriculares y con altavoces: que la narración se entienda sobre la música y que el sonido posicional marque de dónde vienen los ataques.
- [ ] 2. Prisión, calabozo y castillo: pasos al cambiar de velocidad, escalera, salto, guardia, rodada y el fundido entre zonas.
- [ ] 3. La Ultimate completa e interrumpida; cruzar el fuego infernal con el Fire Knight; que las colas se corten tras daño y muerte.
- [ ] 4. Contra el Capitán, la Reina y el Caballero: las tres fases; un encuentro con oleadas y uno del infierno.
- [ ] 5. Los seis volúmenes en los dos menús: cerrar desde Salir, volver a abrir y ver que se conservan. Pasar rápido varias líneas con la Reina y el Barquero y ver que no queda una vocalización anterior.

Un sonido de Francisco que no convenza se ajusta con su perfil en `audio/catalogo.gd` (tono por enemigo, voz por hablante). Un mapa o un enemigo nuevo se añade a `MAPAS` o a `ENEMIGOS` de ese catálogo.

---

## Estética (`documentacion/desarrollo/P80_ESTETICA.md`)

Hechos en P80: fundido entre mapas, polvo bajo los pies, estela al rodar y en el dash, vida con daño visible y nombre de la zona al entrar. Lo que queda, en el orden de P80, sección 7 (lo que más se nota por lo que cuesta). Cada pieza nueva se prueba antes en la zona de pruebas (P43) y, si es una pieza que se coloca, con su cuarto en la galería (P71).

- [x] Fundido entre mapas, polvo, estela, vida con daño visible y título de zona (P80, secciones 1 a 5).
- [x] 1. Partículas de ambiente por zona: polvo en el calabozo, niebla y hojas en el cementerio, gotas en las minas, brasas en profundidades e infierno (P80, sección 8). Falta jugarlas a mano.
- [x] 2. Fondos con parallax en el calabozo y el infierno: sala gótica en el calabozo y calavera roja en el infierno (P80, sección 9). Falta verlos en movimiento.
- [x] 3. Jefes: entrada con su nombre en grande al cerrarse la sala y muerte con cámara lenta, destello, explosiones escalonadas y un silencio antes del botín (P80, sección 10). Falta jugarla a mano.
- [x] 4. Monedas que saltan y van al Player, y contador de monedas que sube número a número (P80, sección 11). Cada enemigo suelta 1 moneda (propuesta). Falta jugarlo a mano.
- [x] 5. Checkpoints que se encienden: la fogata está apagada hasta tocarla y prende con luz que crece, chispas y sonido (P80, sección 12). Falta jugarlo a mano.
- [x] 6. Lava y agua animadas con un shader: crestas que recorren la superficie, brillo que late en la lava y reflejo, ondulación y destellos en el agua (P80, sección 13). Falta verlo jugando.
- [x] 7. Arco del tajo y chispas en la dirección del golpe: media luna de 3 cuadros donde la tira no la trae (los harapos y los atuendos que usan su tira; el Fire Knight ya la tiene) y chispas desde el borde del enemigo al conectar (P80, sección 14). Falta jugarlo a mano.
- [x] 8. Detalles: escombros al romper (trozos del dibujo que rebotan), puertas y rejas que tiemblan y sueltan polvo, tinte por zona de frío a rojizo (`ambient_color`, con el mismo brillo) y menús con la flecha que se desliza y pantallas que entran con un fundido (P80, sección 15). Falta jugarlo a mano.

**Plantillas de prompt:**

| Para | Prompt |
|---|---|
| Seguir por el siguiente | `Sigue con la estética: haz el punto 1 de P80, sección 7.` |
| Uno concreto | `Haz el punto 3 de la estética (P80): la entrada y la muerte de los jefes.` |
| Varios de una vez | `Haz los puntos 4 y 5 de la estética de P80.` |
| Ajustar lo hecho | `El polvo de aterrizar se ve muy grande: hazlo más pequeño (P80).` |

---

## Otros pendientes del proyecto

- **Licencias:**
  - Pixel Fantasy Caves: el ZIP no trae licencia; confirmar de dónde se bajó (`graficos/terceros/pixelfantasy_cavernas/ORIGEN.txt`);
  - `Final.zip` (Anokolisa): su nota pide no dar crédito si se cambia el arte; anotarlo en un `ORIGEN.txt` cuando se use.
  - los packs de `graficos/terceros/` cuyo `ORIGEN.txt` dice "por confirmar" (los Elementals, Demon Slime, Cthulhu, Frost Guardian, mino, Lively NPCs, Raou, el Dungeon Tile Set, el esqueleto de Jesse M y las barras de vida): procedencia y licencia (P72).
- **Duplicado:** `graficos/terceros/baldosas_mazmorra/Dungeon Tile Set.png` y `copia_prueba/Dungeon Tile Set.png` son el mismo PNG con dos uids. Unificarlos pide cambiar uids en escenas, no solo rutas (P72, `ORGANIZACION.md`).
- **Arte:**
  - escala del diablillo, que a escala 1 se ve más grande que el Player;
  - enemigos y decorados de Gothicvania (`Legacy Collection/Assets/Gothicvania/`);
  - un tileset propio por tema. Pasos en `mapas/fuentes/LEYENDA.md`, sección 8.
- **Atuendos:** arte con IA de E3 y E4, y terminar las tiras de E1 (P46, sección 10; P68). Del soldado (P86), pedir al compañero el ataque aéreo y los prompts.
- **Llave del Caballero:** `objetos/recogibles/llave_jefe_m1.tscn` se dibuja a escala 1.5, no entera.
- **Ramas:** la integración va en `edwin/integrar-v4-6ex`, con PR hacia `v4-6ex` cuando se pida (`AGENTS.md`). Decidir con el equipo qué pasa con `main` y con la rama `v5`.
