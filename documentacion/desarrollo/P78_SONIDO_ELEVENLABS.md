# P78 - Sonidos que faltan, con ElevenLabs

- El juego suena con los 107 WAV que sintetizó `audio/herramientas/generar_audio.py` (Francisco, `SISTEMA_AUDIO.md`). **Esos se quedan como están.**
- Esta etapa solo pone sonido a los eventos que hoy no suenan: la alerta de los enemigos, las paredes que se rompen, los sellos, las puertas con llave, algunos recogibles... (15, sección 4).
- Los sonidos nuevos se hacen con ElevenLabs. Los genera Claude con el conector; Edwin escucha las tomas dentro del juego, elige y lo prueba jugando.
- Sin guardado nuevo de partida.
- Retoma ideas de P76 (`documentacion/historial/P76_SONIDO.md`), que se descartó al adoptar `GameAudio`: tomas fuera de git, procesado con un script y revisión antes de integrar.

## 1. Dónde va cada cosa

| Qué | Dónde | En git |
|---|---|---|
| La lista de sonidos que faltan: lote, cuándo suena, script, prompt, duración, variantes | `herramientas/sonido/sonidos.json` | sí |
| Las tomas de ElevenLabs sin elegir | `sonidos_tomas/<carpeta>/<id>/bruto/tomaN.mp3` y, procesadas, `sonidos_tomas/<carpeta>/<id>/tomaN.wav` | no |
| Las elecciones del probador | `sonidos_tomas/elecciones.md` | no |
| Los sonidos nuevos elegidos | `audio/elevenlabs/<carpeta>/<id>.wav` y sus variantes `<id>_2.wav`, `<id>_3.wav`... | sí |
| Los sonidos de siempre | `audio/<carpeta>/<id>.wav` | sí, no se tocan |

- `GameAudio` (`_sample` en `audio/administrador.gd`) busca primero en `audio/elevenlabs/` y, si no está, en `audio/<carpeta>/`. Un evento sin archivo en ninguno de los dos calla sin dar error, así que su llamada se puede conectar antes de tener el sonido.
- **Lo que ya suena no se cambia.** `sonidos.py integrar` se niega con un id que ya tiene sonido en `audio/<carpeta>/`, y `verificar` lo marca como error.
- **Variantes:** si hay `<id>_2.wav` (hasta `_4`), cada reproducción elige una al azar, para que un sonido que se repite mucho (`golpe_rompible`) no suene siempre igual. Van seguidas: no hay `_3` sin `_2`.
- El sonido nuevo suena con el bus, volumen, posición y variación de tono que le dé su llamada `GameAudio.for_actor(&"<id>", self)`, como los de Francisco.
- Todo WAV es mono, 44.1 kHz y 16 bit, importado en PCM (`compress/mode=0`).

## 2. Ciclo de un lote

Basta con pedir "genera el lote N" y después "aplica las elecciones de sonido". Las plantillas de prompt están en `TASK.md`, sección "Sonido".

1. **Conectar.** En cada script del lote (columna "Script" de la sección 4) se añade `GameAudio.for_actor(&"<id>", self)` en el momento del evento, y en `sonidos.json` se quita su `"conectado": false`. Mientras no haya sonido, calla. Se comprueba que arrancan la zona de pruebas y las `_combate` que usan esos scripts.
2. **Gasto.** Antes de generar, Claude mira los créditos de la cuenta (`account_get_usage`), estima el gasto del lote y espera el visto bueno. El gasto real del primer sonido se mide con el uso antes y después, y se anota en la sección 3.
3. **Generar.** Una generación por sonido, todas en un mismo flow del lote, con `eleven_text_to_sound_v3`. Prompts en inglés, cortos, un solo sonido, sin palabras visuales (guía del modelo). Los de `sonidos.json` son un punto de partida: si una toma no convence, se cambia el prompt allí.
4. **Descargar** las tomas a `sonidos_tomas/<carpeta>/<id>/bruto/tomaN.mp3`.
5. **Procesar:** `python3 herramientas/sonido/sonidos.py procesar --lote N`. Por cada toma:
   - la pasa a mono, 44.1 kHz y 16 bit;
   - quita el silencio de los bordes;
   - la recorta a 1.5 veces la duración pedida (o a `recorte`, si lo tiene), con un fundido corto;
   - lleva el pico a -1 dB.
6. **Escuchar y elegir en el juego**, con el probador del Modo dev (sección 5).
7. **Integrar:** "aplica las elecciones de sonido" = `sonidos.py aplicar`, que copia las tomas elegidas a `audio/elevenlabs/` con su `.import` en PCM y marca cada línea como integrada. Las pedidas para rehacer se generan de nuevo con la nota de Edwin y vuelven al paso 5. Después:
   - `godot --headless --import`;
   - `sonidos.py verificar`, con 0 errores;
   - `sonidos.py tabla`, que actualiza el estado en la sección 4.
8. **Probar jugando** donde dice la tabla del lote. Lo que no convenza se apunta con la tecla N (P74).
9. **Cerrar:** un commit por lote y su casilla en `TASK.md`.

Otras órdenes de `sonidos.py`: `estado [--lote N]`, `integrar carpeta/id TOMA [--variante K]` (a mano, sin el probador) y `quitar carpeta/id [--variante K]`.

## 3. Lotes

Por lo que más se nota al jugar: primero el combate, después la progresión, al final los recogibles.

1. **Enemigos y combate** (5): la alerta "!" y la búsqueda "?", salir de la tierra (esqueleto de tumba y Barquero), golpear y romper una pared agrietada.
2. **Puertas, sellos y llaves** (6): tumbas sello, puerta con llave abierta y cerrada, velas, hielo de [P6] y la llave del carcelero.
3. **Recogibles y entorno** (5): fragmento de vida, mejora encontrada, llama eterna, escombros y la fogata del checkpoint al prender (P80, sección 12).

Se quedaron fuera porque ya suenan, con un sonido genérico: recoger la espada y los atuendos (`recogible` o `resistencia`), comprar en la tienda (`confirmar`), caer al vacío y quemarse (`dano` o `muerte`). Si alguno se quiere con sonido propio, se decide aparte, porque cambia algo que ya suena.

**Gasto medido** (se rellena con el primer sonido de cada lote):

| Lote | Créditos por generación | Total del lote |
|---|---|---|
| 1 | | |

## 4. Los sonidos

Las tablas las genera `sonidos.py tabla` desde `sonidos.json`, con el estado del momento. No se editan a mano: los cambios van al JSON.

<!-- tabla:inicio (la genera sonidos.py tabla) -->

### Lote 1: Enemigos y combate (5)

Se prueba: Zona de pruebas y su galería (P71): acercarse a un enemigo de frente y por la espalda y escapar (! y ?), el esqueleto de tumba de la galería, golpear y romper una pared agrietada. El Barquero, en su zona.

| Id | Cuándo suena | Script | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|---|
| `efectos/alerta` | El enemigo ve al Player (el "!"). | `sistemas/combate/enemy_alert_mark.gd` | Short sharp alert sting, quick bright metallic tick | 0.5 | 1 | pendiente, sin conectar |
| `efectos/alerta_busqueda` | El enemigo pierde al Player y lo busca (el "?"). | `sistemas/combate/enemy_alert_mark.gd` | Short soft questioning blip, two low muted notes | 0.5 | 1 | pendiente, sin conectar |
| `efectos/surgir` | El esqueleto de tumba sale de la tierra; el Barquero sale de la tierra la primera vez. | `sistemas/combate/rising_enemy.gd`, `personajes/npc/merchant_npc.gd` | Creature clawing out of the ground, dirt and stones breaking with a low rumble | 1 | 1 | pendiente, sin conectar |
| `efectos/golpe_rompible` | Un golpe a una pared agrietada o un rompible que todavía no se rompe. | `sistemas/entorno/breakable_object.gd` | Sword hitting a cracked stone wall, dull stone thud with small crumbles | 0.5 | 2 | pendiente, sin conectar |
| `efectos/romper` | Se rompe una pared agrietada o un rompible. | `sistemas/entorno/breakable_object.gd`, `sistemas/entorno/selective_breakable.gd` | Cracked stone wall crumbling apart, rocks and debris falling | 1 | 1 | pendiente, sin conectar |

### Lote 2: Puertas, sellos y llaves (6)

Se prueba: Galería: puerta con llave con y sin la llave (Modo dev, Dar llaves de jefe), sellos, velas. El carcelero en el calabozo; el hielo de [P6] en la ruina con la llama eterna.

| Id | Cuándo suena | Script | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|---|
| `efectos/sello` | Se activa una tumba sello ([S3] del cementerio, [S7] de las profundidades). Hereda de la palanca pero no usa su sonido. | `sistemas/entorno/seal.gd` | Ancient stone seal activating, deep magical rumble with a resonant chime | 1.5 | 1 | pendiente, sin conectar |
| `efectos/puerta_llave` | Una puerta con llave se abre. | `sistemas/entorno/locked_door.gd` | Heavy key turning in an old iron lock, then a door unlocking clunk | 1 | 1 | pendiente, sin conectar |
| `efectos/puerta_cerrada` | Se intenta abrir una puerta sin la llave. | `sistemas/entorno/locked_door.gd` | Rattling a locked iron door, short metal clunk | 0.6 | 1 | pendiente, sin conectar |
| `efectos/velas` | Se encienden las velas de una puerta (_play_candles). | `sistemas/entorno/locked_door.gd` | Candles igniting one after another, soft flame whooshes | 1 | 1 | pendiente, sin conectar |
| `efectos/hielo_derrite` | La llama eterna derrite el hielo de [P6] (_play_melt). | `sistemas/entorno/locked_door.gd` | Thick ice melting and cracking under fire, steam hiss and dripping water | 2 | 1 | pendiente, sin conectar |
| `efectos/llave_cae` | El carcelero suelta la llave al morir. | `sistemas/combate/jailer_key_drop.gd` | Iron key dropping and bouncing on a stone floor, metallic jingle | 0.6 | 1 | pendiente, sin conectar |

### Lote 3: Recogibles y entorno (5)

Se prueba: Galería: fragmento de vida, mejora encontrada, escombros, la fogata del checkpoint junto al spawn (Modo dev, Apagar fogatas, para volver a prenderla). La llama eterna en la ruina.

| Id | Cuándo suena | Script | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|---|
| `efectos/fragmento_vida` | Se recoge un fragmento de vida. | `objetos/recogibles/life_fragment_pickup.gd` | Warm sparkling chime with a single soft heartbeat | 1.2 | 1 | pendiente, sin conectar |
| `efectos/mejora` | Se recoge una mejora encontrada. | `objetos/recogibles/found_upgrade_pickup.gd` | Bright magical rising chime, item discovered | 1 | 1 | pendiente, sin conectar |
| `efectos/llama_eterna` | Se recoge la llama eterna en la ruina. | `objetos/recogibles/eternal_flame_pickup.gd` | Sacred flame taken from an altar, roaring fire whoosh with a deep magical hum | 1.5 | 1 | pendiente, sin conectar |
| `efectos/escombros` | Caen escombros, al tocar el suelo. | `sistemas/entorno/falling_rubble.gd` | Rocks and rubble crashing onto a stone floor | 1 | 1 | pendiente, sin conectar |
| `efectos/fogata_prende` | Prende la fogata de un checkpoint la primera vez (_ignite; suena con punto_control). | `sistemas/entorno/checkpoint.gd` | Campfire igniting, soft fire whoosh then gentle crackling | 1.2 | 1 | pendiente, sin conectar |

<!-- tabla:fin -->

## 5. El probador de sonidos (Modo dev)

`sistemas/nucleo/dev_sound_tester.gd`, que crea `dev_mode.gd` como las notas de prueba.

- Se abre con **M** en cualquier escena (Modo dev disponible, sin pausa ni menú abierto). Pausa el juego y calla la música y el ambiente de la zona.
- Muestra los sonidos del lote con su estado: `pendiente`, `3 tomas`, `integrado 1/2` (integrados y variantes pedidas) y `sin conectar` (el script todavía no lo pide).

| Tecla | Hace |
|---|---|
| Izquierda / derecha | lote anterior / siguiente |
| Arriba / abajo | sonido anterior / siguiente |
| 1 | suena el integrado; cada pulsación, la variante siguiente |
| 2 a 9 | suenan las tomas 1 a 8, sin importarlas en Godot |
| Espacio | repite lo último |
| Enter | elige la toma que acaba de sonar; la primera elección es la variante 1, la segunda la 2... |
| R | pide rehacer el sonido, con una nota (Enter guarda, Esc cancela) |
| M o Esc | cierra y reanuda |

- Todo suena en el bus y al volumen de efectos, sin posición ni variación de tono: para eso está la prueba jugando.
- Las elecciones van a `sonidos_tomas/elecciones.md`, una por línea (`- elegida: efectos/romper · toma 2 · variante 1` o `- rehacer: efectos/alerta · muy agudo`). Una línea equivocada se borra a mano antes de aplicar.
- Un sonido integrado mientras el juego está abierto no suena hasta reiniciarlo, porque Godot tiene que importarlo.

## 6. Validación de la preparación (2026-12-01)

- Prueba sin ventana con 13 comprobaciones bien:
  - un evento sin sonido (`alerta`) calla sin error; `golpe_rompible` con dos variantes en `audio/elevenlabs/` alterna entre ellas; `tajo` sigue con el sintetizado;
  - el probador abre con M y pausa, lista los tres lotes con su estado, avisa si no hay integrado, toca las dos variantes y una toma sin importar, escribe la elección y cierra reanudando.
- `sonidos.py`, con tomas falsas hechas con ffmpeg: recorte del silencio y de la duración, integración (Godot conserva el PCM al importar), `aplicar`, `quitar` y `verificar` (atrapa un id con errata); `integrar` se niega con un id que ya suena.
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores.
