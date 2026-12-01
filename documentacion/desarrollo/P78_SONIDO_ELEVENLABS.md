# P78 - Sonido con ElevenLabs

- Los 107 WAV del juego los sintetizó `audio/herramientas/generar_audio.py` (Francisco, `SISTEMA_AUDIO.md`). Son una mezcla provisional.
- Esta etapa los sustituye poco a poco por sonidos hechos con ElevenLabs y añade los que faltan, sin tocar el sistema `GameAudio`: un sonido nuevo va al lado del sintetizado, no encima.
- Lo genera Claude con el conector de ElevenLabs. Edwin escucha las tomas dentro del juego, elige y lo prueba jugando.
- Sin guardado nuevo de partida.
- Retoma ideas de P76 (`documentacion/historial/P76_SONIDO.md`), que se descartó al adoptar `GameAudio`: tomas fuera de git, procesado con un script y revisión antes de integrar.

## 1. Dónde va cada cosa

| Qué | Dónde | En git |
|---|---|---|
| La lista de sonidos: lote, cuándo suena, prompt, duración, variantes | `herramientas/sonido/sonidos.json` | sí |
| Las tomas de ElevenLabs sin elegir | `sonidos_tomas/<carpeta>/<id>/bruto/tomaN.mp3` y, procesadas, `sonidos_tomas/<carpeta>/<id>/tomaN.wav` | no |
| Las elecciones del probador | `sonidos_tomas/elecciones.md` | no |
| Los sonidos elegidos, los que suenan en el juego | `audio/elevenlabs/<carpeta>/<id>.wav` y sus variantes `<id>_2.wav`, `<id>_3.wav`... | sí |
| Los sintetizados de Francisco | `audio/<carpeta>/<id>.wav` | sí, no se tocan |

- `<carpeta>` es la del sintetizado: `efectos`, `efectos/enemigos`, `interfaz`, `dialogos`, `musica` o `ambiente`.
- **Cómo lo elige el juego** (`_sample` en `audio/administrador.gd`): si existe `audio/elevenlabs/<carpeta>/<id>.wav`, suena ese; si no, el sintetizado. Para volver al original basta con borrar el archivo (`sonidos.py quitar`).
- **Variantes:** si hay `<id>_2.wav` (hasta `_4`), cada reproducción elige una al azar. Sirven para que pasos, tajos y monedas no suenen siempre igual. Van seguidas: no hay `_3` sin `_2`. Música y ambiente usan solo la primera.
- El sonido nuevo suena con el mismo bus, volumen, posición y variación de tono que el sintetizado: no hace falta tocar código para sustituir uno.
- `generar_audio.py` se puede seguir corriendo: escribe en `audio/<carpeta>/`, no en `audio/elevenlabs/`.
- Todo WAV es mono, 44.1 kHz y 16 bit, e importado en PCM (`compress/mode=0`), como los de Francisco.

## 2. Ciclo de un lote

Basta con pedir "genera el lote N" y después "aplica las elecciones de sonido".

1. **Gasto.** Antes de generar, Claude mira los créditos de la cuenta (`account_get_usage`), estima el gasto del lote y espera el visto bueno. El gasto real del primer sonido de cada lote se mide con el uso de la cuenta antes y después, y se anota en la sección 4.
2. **Generar.** Una generación por sonido, todas en un mismo flow del lote:
   - efectos y ambientes con `eleven_text_to_sound_v3`; los ambientes y `ultimate_bucle`, con `loop` activado para que empalmen solos;
   - la música con el modelo de música de ElevenLabs;
   - prompts en inglés, cortos, un solo sonido, sin palabras visuales (guía del modelo). Los de `sonidos.json` son un punto de partida: si una toma no convence, se cambia el prompt allí.
3. **Descargar** las tomas a `sonidos_tomas/<carpeta>/<id>/bruto/tomaN.mp3`.
4. **Procesar:** `python3 herramientas/sonido/sonidos.py procesar --lote N`. Por cada toma:
   - la pasa a mono, 44.1 kHz y 16 bit;
   - quita el silencio de los bordes;
   - la recorta a 1.5 veces la duración pedida (o a `recorte`, si lo tiene), con un fundido corto;
   - en la música, funde el final sobre el principio (2 s) para que el bucle no salte;
   - lleva el pico a -1 dB.
5. **Escuchar y elegir en el juego**, con el probador del Modo dev (sección 3).
6. **Integrar:** "aplica las elecciones de sonido" = `sonidos.py aplicar`, que copia las tomas elegidas a `audio/elevenlabs/` con su `.import` en PCM y marca cada línea como integrada. Las pedidas para rehacer se generan de nuevo, con la nota de Edwin, y vuelven al paso 4. Después:
   - `godot --headless --import`;
   - `sonidos.py verificar`, con 0 errores;
   - `sonidos.py tabla`, que actualiza el estado en la sección 5.
7. **Probar jugando** donde dice la tabla del lote. Lo que no convenza se apunta con la tecla N (P74).
8. **Cerrar:** un commit por lote y su casilla en `TASK.md`.

Otras órdenes de `sonidos.py`: `estado [--lote N]` (qué tiene cada sonido), `integrar carpeta/id TOMA [--variante K]` (a mano, sin el probador) y `quitar carpeta/id [--variante K]`.

## 3. El probador de sonidos (Modo dev)

`sistemas/nucleo/dev_sound_tester.gd`, que crea `dev_mode.gd` como las notas de prueba.

- Se abre con **M** en cualquier escena (Modo dev disponible, sin pausa ni menú abierto). Pausa el juego y calla la música y el ambiente de la zona.
- Muestra los sonidos del lote con su estado: `sintetizado`, `nuevo 1/3` (integrados y variantes pedidas), `3 tomas`, `sin sintetizado` y `sin conectar` (los del lote 3, que el juego aún no pide).

| Tecla | Hace |
|---|---|
| Izquierda / derecha | lote anterior / siguiente |
| Arriba / abajo | sonido anterior / siguiente |
| 1 | suena el sintetizado |
| 2 | suena el de ElevenLabs integrado; cada pulsación, la variante siguiente |
| 3 a 9 | suenan las tomas 1 a 7, sin importarlas en Godot |
| Espacio | repite lo último |
| Enter | elige la toma que acaba de sonar; la primera elección es la variante 1, la segunda la 2... |
| R | pide rehacer el sonido, con una nota (Enter guarda, Esc cancela) |
| M o Esc | cierra y reanuda |

- Todo suena en el bus y al volumen que usa `GameAudio` para esa carpeta, pero sin posición ni variación de tono: para eso está la prueba jugando.
- Las elecciones van a `sonidos_tomas/elecciones.md`, una por línea (`- elegida: efectos/tajo · toma 2 · variante 1` o `- rehacer: efectos/paso · muy agudo`). Una línea equivocada se borra a mano antes de aplicar.
- Un sonido integrado mientras el juego está abierto no suena hasta reiniciarlo, porque Godot tiene que importarlo.

## 4. Orden de los lotes

Primero lo que se oye cada segundo y da el tacto del combate; después lo que hoy está en silencio; luego la atmósfera; al final la música, que es lo más caro y lo más subjetivo.

1. **Jugador** (18): pasos, salto, rodar, tajos, guardia, daño. Es lo que más se oye.
2. **Enemigos y proyectiles** (25): las 7 familias (ataque, daño, muerte), que comparten todos sus enemigos con distinto tono (`ENEMIGOS` de `audio/catalogo.gd`), y flechas y bolas de fuego.
3. **Sonidos que faltan** (19): eventos que hoy no suenan o suenan con uno genérico (sección 6).
4. **Ambientes** (9): un bucle de 20 s por zona. El de la zona de pruebas se queda sintetizado.
5. **Mundo e interfaz** (16): cofres, palancas, barreras, checkpoints, monedas, cinemática de la prisión y menús.
6. **Habilidades y jefes** (19): lo que suena menos a menudo.
7. **Música** (15): por orden de cuánto se oye (menú, calabozo, jefe, arena, castillo...). El estilo de los prompts es una propuesta: decidirlo antes de generar.
8. **Voces de diálogo** (4, opcional): los pitidos sobre el texto. Se recortan a 0.08 s porque suenan con cada grupo de letras. Voces habladas de verdad serían otro sistema.

**Gasto medido** (se rellena con el primer sonido de cada lote):

| Lote | Créditos por generación | Total del lote |
|---|---|---|
| 1 | | |

## 5. Los sonidos

Las tablas las genera `sonidos.py tabla` desde `sonidos.json`, con el estado del momento. No se editan a mano: los cambios van al JSON.

<!-- tabla:inicio (la genera sonidos.py tabla) -->

### Lote 1: Jugador (18)

Se prueba: Zona de pruebas: sin espada y con ella (Modo dev, Dar espada); H, J y K para daño y muerte; R para reaparecer.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `efectos/paso` | Cada paso al caminar (cuadros de apoyo de run). | Single footstep on a stone dungeon floor, soft dry leather boot thud, close-mic | 0.5 | 3 | pendiente |
| `efectos/carrera` | Cada paso al correr deprisa. | Single quick running footstep on stone, light scuff and thud, close-mic | 0.5 | 3 | pendiente |
| `efectos/salto` | Al aplicar el impulso del salto. | Light push off a stone floor for a jump, short cloth whoosh, no voice | 0.5 | 1 | pendiente |
| `efectos/aterrizaje` | Al tocar suelo tras una caída (el tono baja con la velocidad). | Landing on a stone floor after a jump, heavy boot thud with light cloth rustle | 0.5 | 1 | pendiente |
| `efectos/rodar` | Al empezar a rodar. | Quick forward roll on a stone floor, cloth and leather tumbling, soft body thump | 0.6 | 1 | pendiente |
| `efectos/escalera` | Cada agarre al trepar una escalera. | Hand grabbing a wooden ladder rung, short creak and grip | 0.5 | 2 | pendiente |
| `efectos/punetazo` | Golpe sin espada. | Bare fist punch swing, short dry air whoosh | 0.5 | 1 | pendiente |
| `efectos/tajo` | Tajo descendente (con Ráfaga suena más agudo). | Fast sword slash through the air, sharp metallic whoosh | 0.5 | 3 | pendiente |
| `efectos/tajo_ascendente` | Tajo ascendente, sin Golpe final. | Upward sword swing, rising metallic whoosh | 0.5 | 2 | pendiente |
| `efectos/golpe_final` | Tajo ascendente con Golpe final (combo_3). | Heavy powerful sword swing, deep whoosh ending in a metallic ring | 0.6 | 1 | pendiente |
| `efectos/tajo_aereo` | Ataque en el aire. | Sword slash in mid-air, airy spinning whoosh | 0.5 | 1 | pendiente |
| `efectos/dano` | El Player recibe un golpe. | Body taking a hit through leather armor, dull heavy thump, no voice | 0.5 | 1 | pendiente |
| `efectos/muerte` | El Player muere. | Knight collapsing onto a stone floor, armor and sword clattering, falling body thud | 1.2 | 1 | pendiente |
| `efectos/defensa` | Al alzar la guardia. | Raising a sword to guard, short leather creak and metal shift | 0.5 | 1 | pendiente |
| `efectos/bloqueo` | La guardia para un golpe. | Sword blade blocking a strike, bright metallic clang with a short ring | 0.6 | 1 | pendiente |
| `efectos/guardia_rota` | Un golpe rompe la guardia. | Guard broken, heavy metallic clang followed by a staggering scrape | 0.8 | 1 | pendiente |
| `efectos/parry` | Parry perfecto. | Perfect sword parry, crisp high metallic ping with a shimmering ring | 0.7 | 1 | pendiente |
| `efectos/reaparicion` | Al reaparecer en el checkpoint. | Soft magical respawn shimmer, rising airy chime | 1 | 1 | pendiente |

### Lote 2: Enemigos y proyectiles (25)

Se prueba: Galería de la zona de pruebas (P71): un cuarto por enemigo, en el orden de la ruta. Cada familia suena en varios enemigos con distinto tono (ENEMIGOS de audio/catalogo.gd).

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `efectos/enemigos/armadura_ataque` | Ataque de guardias, vanguardias, carcelero, Capitán, Rey, Caballero. | Armored soldier swinging a heavy weapon, chainmail rattle and blade whoosh | 0.6 | 1 | pendiente |
| `efectos/enemigos/armadura_dano` | Un enemigo con armadura recibe un golpe. | Sword striking plate armor, dull metallic clank | 0.5 | 1 | pendiente |
| `efectos/enemigos/armadura_muerte` | Muere un enemigo con armadura. | Armored soldier collapsing, plate armor crashing onto a stone floor | 1 | 1 | pendiente |
| `efectos/enemigos/hueso_ataque` | Ataque de esqueletos, Aprendis, calaveras de fuego, Mauler, Guardián. | Skeleton swinging a rusty blade, dry bone rattle and whoosh | 0.6 | 1 | pendiente |
| `efectos/enemigos/hueso_dano` | Un esqueleto recibe un golpe. | Blade striking dry bones, sharp crack and rattle | 0.5 | 1 | pendiente |
| `efectos/enemigos/hueso_muerte` | Muere un esqueleto. | Skeleton falling apart, bones scattering and clattering on stone | 1 | 1 | pendiente |
| `efectos/enemigos/bestia_ataque` | Ataque de ratas, kolbos, lobos, ogro, mino. | Wild beast lunging with a snarl and a claw swipe | 0.6 | 1 | pendiente |
| `efectos/enemigos/bestia_dano` | Una bestia recibe un golpe. | Beast hit, fleshy thump with a short pained yelp | 0.5 | 1 | pendiente |
| `efectos/enemigos/bestia_muerte` | Muere una bestia. | Beast dying, final growl fading out with a body thud | 1 | 1 | pendiente |
| `efectos/enemigos/ala_ataque` | Ataque de murciélagos, cuervos, aves de las nieves. | Bat diving with rapid wing flaps and a high screech | 0.6 | 1 | pendiente |
| `efectos/enemigos/ala_dano` | Un volador recibe un golpe. | Bat struck, sharp squeak and feather flutter | 0.5 | 1 | pendiente |
| `efectos/enemigos/ala_muerte` | Muere un volador. | Bat falling, last screech and wings flapping to a stop | 0.9 | 1 | pendiente |
| `efectos/enemigos/espiritu_ataque` | Ataque de almas, ánimas, ojos voladores, pesadillas, la Reina. | Ghostly spirit lunging, eerie airy whoosh with a faint wail | 0.7 | 1 | pendiente |
| `efectos/enemigos/espiritu_dano` | Un espíritu recibe un golpe. | Spirit struck, hollow ethereal shimmer | 0.5 | 1 | pendiente |
| `efectos/enemigos/espiritu_muerte` | Muere un espíritu. | Spirit fading away, dissipating ghostly sigh | 1.2 | 1 | pendiente |
| `efectos/enemigos/viscoso_ataque` | Ataque de slimes, sapos, mimic, Demon Slime. | Slime lunging forward, wet squelch and stretch | 0.6 | 1 | pendiente |
| `efectos/enemigos/viscoso_dano` | Un viscoso recibe un golpe. | Slime hit, wet splat | 0.5 | 1 | pendiente |
| `efectos/enemigos/viscoso_muerte` | Muere un viscoso. | Slime bursting apart, gooey splash | 0.9 | 1 | pendiente |
| `efectos/enemigos/demonio_ataque` | Ataque de diablillos, bestias infernales, Cthulhu. | Demon claw swipe with a deep guttural snarl | 0.7 | 1 | pendiente |
| `efectos/enemigos/demonio_dano` | Un demonio recibe un golpe. | Demon hit, fleshy thump with a fiery hiss | 0.5 | 1 | pendiente |
| `efectos/enemigos/demonio_muerte` | Muere un demonio. | Demon dying, deep roar dissolving into crackling embers | 1.4 | 1 | pendiente |
| `efectos/flecha_lanza` | Un enemigo dispara una flecha. | Bow string release, arrow whooshing away | 0.5 | 1 | pendiente |
| `efectos/flecha_impacto` | Una flecha choca. | Arrow hitting wood and stone, sharp thunk | 0.5 | 1 | pendiente |
| `efectos/fuego_lanza` | Sale una bola de fuego (del Player o de un enemigo). | Fireball launched, whooshing burst of flame | 0.6 | 1 | pendiente |
| `efectos/fuego_impacto` | Una bola de fuego choca. | Fireball exploding on impact, short fiery burst | 0.7 | 1 | pendiente |

### Lote 3: Sonidos que faltan (19)

Se prueba: Cada pieza en su cuarto de la galería; la espada en el calabozo. Antes hay que conectar la llamada en el script y añadir un sintetizado provisional.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `efectos/alerta` | El enemigo ve al Player (el "!", enemy_alert_mark.gd). Hoy mudo. | Short sharp alert sting, quick bright metallic tick | 0.5 | 1 | pendiente, sin conectar |
| `efectos/alerta_busqueda` | El enemigo busca al Player (el "?"). Hoy mudo. | Short soft questioning blip, two low muted notes | 0.5 | 1 | pendiente, sin conectar |
| `efectos/romper` | Se rompe una pared agrietada o un rompible (breakable_object.gd, selective_breakable.gd). Hoy mudo. | Cracked stone wall crumbling apart, rocks and debris falling | 1 | 2 | pendiente, sin conectar |
| `efectos/sello` | Se activa una tumba sello (seal.gd, [S3] y [S7]). Hoy mudo. | Ancient stone seal activating, deep magical rumble with a resonant chime | 1.5 | 1 | pendiente, sin conectar |
| `efectos/puerta_llave` | Una puerta con llave se abre (locked_door.gd). Hoy mudo. | Heavy key turning in an old iron lock, then a door unlocking clunk | 1 | 1 | pendiente, sin conectar |
| `efectos/puerta_cerrada` | Se intenta abrir una puerta sin la llave. Hoy mudo. | Rattling a locked iron door, short metal clunk | 0.6 | 1 | pendiente, sin conectar |
| `efectos/velas` | Se encienden las velas de una puerta (locked_door.gd, _play_candles). Hoy mudo. | Candles igniting one after another, soft flame whooshes | 1 | 1 | pendiente, sin conectar |
| `efectos/hielo_derrite` | La llama eterna derrite el hielo de [P6] (locked_door.gd, _play_melt). Hoy mudo. | Thick ice melting and cracking under fire, steam hiss and dripping water | 2 | 1 | pendiente, sin conectar |
| `efectos/espada` | Se recoge la espada oxidada (sword_recovery.gd). Hoy suena recogible. | Picking up an old rusty sword from stone, metal scrape and a dull ring | 1 | 1 | pendiente, sin conectar |
| `efectos/atuendo` | Se recoge un atuendo (outfit_pickup.gd). Hoy suena recogible o resistencia. | Putting on armor, leather straps and metal plates fastening | 1 | 1 | pendiente, sin conectar |
| `efectos/fragmento_vida` | Se recoge un fragmento de vida (life_fragment_pickup.gd). Hoy mudo. | Warm sparkling chime with a single soft heartbeat | 1.2 | 1 | pendiente, sin conectar |
| `efectos/mejora` | Se recoge una mejora encontrada (found_upgrade_pickup.gd). Hoy mudo. | Bright magical rising chime, item discovered | 1 | 1 | pendiente, sin conectar |
| `efectos/llama_eterna` | Se recoge la llama eterna en la ruina (eternal_flame_pickup.gd). Hoy mudo. | Sacred flame taken from an altar, roaring fire whoosh with a deep magical hum | 1.5 | 1 | pendiente, sin conectar |
| `efectos/escombros` | Caen escombros (falling_rubble.gd), al tocar el suelo. Hoy mudo. | Rocks and rubble crashing onto a stone floor | 1 | 1 | pendiente, sin conectar |
| `efectos/llave_cae` | El carcelero suelta la llave al morir (jailer_key_drop.gd). Hoy mudo. | Iron key dropping and bouncing on a stone floor, metallic jingle | 0.6 | 1 | pendiente, sin conectar |
| `efectos/compra` | Se compra algo en la tienda. Hoy suena confirmar. | Coins handed over at a shop counter, coin purse jingle | 0.6 | 1 | pendiente, sin conectar |
| `efectos/surgir` | Un esqueleto de tumba sale de la tierra (rising_enemy.gd). Hoy mudo. | Creature clawing out of the ground, dirt and stones breaking with a low rumble | 1 | 1 | pendiente, sin conectar |
| `efectos/caida_vacio` | El Player cae a una kill zone (kill_zone.gd). Hoy solo suena dano o muerte. | Falling into a deep pit, descending wind whoosh fading away | 1 | 1 | pendiente, sin conectar |
| `efectos/quemadura` | El Player toca una burn zone (burn_zone.gd). Hoy solo suena dano. | Short sizzling burn, hot fire hiss | 0.5 | 1 | pendiente, sin conectar |

### Lote 4: Ambientes (9)

Se prueba: Entrar en cada _combate y quedarse quieto 30 s: que el bucle no salte.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `ambiente/prision` | Fondo de la prisión (cinemática del prólogo). | Underground prison cell ambience, distant water drips, faint chains, low stone room tone | 20 bucle | 1 | pendiente |
| `ambiente/calabozo` | Fondo del calabozo. | Damp dungeon ambience, water dripping, distant torch crackle, low stone room tone | 20 bucle | 1 | pendiente |
| `ambiente/castillo` | Fondo del castillo. | Empty stone castle hall ambience, soft wind through high windows, distant torch crackle | 20 bucle | 1 | pendiente |
| `ambiente/cementerio` | Fondo del cementerio (y su cripta). | Graveyard at night ambience, cold wind gusts, rustling dry leaves, distant crow | 20 bucle | 1 | pendiente |
| `ambiente/minas` | Fondo de las minas. | Deep mine tunnel ambience, distant pickaxe echoes, creaking timber supports, dripping water | 20 bucle | 1 | pendiente |
| `ambiente/mazmorra` | Fondo de la mazmorra de la Reina. | Flooded dungeon ambience, steady water trickling, echoing drips, low cavern hum | 20 bucle | 1 | pendiente |
| `ambiente/ruina` | Fondo de la ruina helada. | Frozen ruins ambience, howling icy wind, faint ice crackles, snow blowing | 20 bucle | 1 | pendiente |
| `ambiente/profundidades` | Fondo de las profundidades. | Deep volcanic cavern ambience, low rumble, bubbling lava, distant fire crackle | 20 bucle | 1 | pendiente |
| `ambiente/infierno` | Fondo del infierno. | Hellish inferno ambience, roaring flames, deep ominous rumble, distant tortured moans | 20 bucle | 1 | pendiente |

### Lote 5: Mundo e interfaz (16)

Se prueba: Galería (cofre, palanca, barrera, checkpoint, monedas), la prisión (ritual, cadenas) y los dos menús.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `efectos/cofre` | Se abre un cofre. | Old wooden chest opening, creaking hinges and a heavy lid thud | 1 | 1 | pendiente |
| `efectos/palanca` | Se tira de una palanca. | Pulling a heavy iron lever, metal ratchet clunk | 0.8 | 1 | pendiente |
| `efectos/puerta` | Una barrera de arena se cierra o se abre (el tono cambia). | Heavy iron portcullis slamming down, metal grinding and a deep thud | 1 | 1 | pendiente |
| `efectos/punto_control` | Se activa un checkpoint. | Checkpoint activated, warm magical chime with a soft flame whoosh | 1.2 | 1 | pendiente |
| `efectos/recogible` | Se recoge un objeto, una llave de jefe o un atuendo sin resistencia. | Item picked up, short bright pickup chime | 0.6 | 1 | pendiente |
| `efectos/moneda` | Se recoge una moneda. | Single gold coin pickup, small bright metallic clink | 0.5 | 3 | pendiente |
| `efectos/pocion` | Se bebe una poción. | Drinking a potion from a glass bottle, quick gulp and a soft magical shimmer | 1 | 1 | pendiente |
| `efectos/derrumbe` | El derrumbe tras la Reina y el ascensor de las minas (con otro tono). | Cave collapse, massive rocks crashing down with a deep rumble | 2 | 1 | pendiente |
| `efectos/ritual` | El ritual de la cinemática de la prisión. | Dark magical ritual, rising ominous hum with a soft whoosh | 2 | 1 | pendiente |
| `efectos/cadenas` | Las cadenas del preso en la cinemática de la prisión. | Heavy iron chains rattling and dropping onto stone | 1.2 | 1 | pendiente |
| `interfaz/seleccion` | Foco de un botón o una barra. | Very short soft menu tick, muted wooden click | 0.5 | 1 | pendiente |
| `interfaz/confirmar` | Pulsar un botón. | Short menu confirm sound, crisp metallic click with a small chime | 0.5 | 1 | pendiente |
| `interfaz/cancelar` | Volver, cancelar o salir. | Short menu cancel sound, low muted wooden knock | 0.5 | 1 | pendiente |
| `interfaz/pausa` | Abrir el menú de pausa. | Opening a leather book, soft page rustle and thump | 0.5 | 1 | pendiente |
| `interfaz/reanudar` | Cerrar la pausa. | Closing a leather book softly | 0.5 | 1 | pendiente |
| `interfaz/ajuste` | Muestra al mover una barra de volumen. | Tiny soft wooden tick | 0.5 | 1 | pendiente |

### Lote 6: Habilidades y jefes (19)

Se prueba: Modo dev: Desbloquear habilidades y Ultimate sin enfriamiento; los jefes en sus _combate y una arena de oleadas.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `efectos/habilidad` | Se desbloquea una habilidad. | Ability unlocked, powerful rising magical chime with a deep resonant swell | 1.5 | 1 | pendiente |
| `efectos/adrenalina` | Entra la Adrenalina. | Heartbeat surge, deep pulse with a rising energy whoosh | 1 | 1 | pendiente |
| `efectos/dash` | Dash en el aire. | Fast air dash, sharp wind whoosh | 0.5 | 1 | pendiente |
| `efectos/robo_vida` | El robo de vida cura. | Life drained into the hero, soft dark magical shimmer | 0.7 | 1 | pendiente |
| `efectos/resistencia` | La armadura reduce daño, se cruza fuego con el Fire Knight o se recoge un atuendo con resistencia. | Magical protective ward absorbing a hit, glassy shimmer with a low hum | 0.7 | 1 | pendiente |
| `efectos/fuego_carga` | El Player prepara la bola de fuego. | Charging a fireball in the hand, rising flame hiss | 0.7 | 1 | pendiente |
| `efectos/ultimate_inicio` | Empieza la Ultimate. | Powerful fire attack charging up, deep roaring flame swell | 1.2 | 1 | pendiente |
| `efectos/ultimate_bucle` | Bucle mientras dura la Ultimate. | Sustained roaring fire vortex, steady crackling flames | 3 bucle | 1 | pendiente |
| `efectos/ultimate_golpe` | Cada golpe de la Ultimate. | Flaming sword strike, fiery whoosh with an impact thump | 0.5 | 1 | pendiente |
| `efectos/ultimate_explosion` | Explosiones de la Ultimate y de los jefes. | Fire explosion, deep booming blast with crackling embers | 1 | 1 | pendiente |
| `efectos/ultimate_fin` | Termina la Ultimate. | Large fire dying down, fading whoosh and embers | 1 | 1 | pendiente |
| `efectos/jefe_fase_1` | Empieza un combate de jefe. | Boss encounter start, deep ominous drum hit with a dark swell | 1.5 | 1 | pendiente |
| `efectos/jefe_fase_2` | El jefe pasa a la fase 2. | Boss growing stronger, rising dark rumble with a heavy drum hit | 1.5 | 1 | pendiente |
| `efectos/jefe_fase_3` | El jefe pasa a la fase 3. | Boss enraged, intense distorted roar swell with a massive impact | 1.8 | 1 | pendiente |
| `efectos/jefe_ultimate` | Ultimate del Capitán y del arquero. | Boss unleashing a devastating attack, charging dark energy then a huge blast | 2 | 1 | pendiente |
| `efectos/jefe_lluvia` | Lluvia de proyectiles del Caballero. | Volley of arrows launched into the sky, many whooshes | 1 | 1 | pendiente |
| `efectos/jefe_curacion` | La Reina se cura. | Dark queen healing, eerie magical shimmer rising | 1.2 | 1 | pendiente |
| `efectos/jefe_victoria` | Se vence un jefe o la última oleada. | Victory sting, triumphant short brass and bell hit | 2 | 1 | pendiente |
| `efectos/oleada` | Empieza una oleada (sube de tono en cada una). | War horn short blast, distant and echoing | 1.2 | 1 | pendiente |

### Lote 7: Música (15)

Se prueba: El probador y jugando; la cinemática inicial (la narración tiene que entenderse sobre la música).

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `musica/menu` | Menú principal. | Dark medieval fantasy main theme, slow melancholic, lute and low strings, quiet choir, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/calabozo` | Calabozo. | Tense dungeon exploration music, sparse low strings and soft percussion, dark medieval fantasy, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/jefe` | Combate de jefe. | Intense dark fantasy boss battle music, driving drums, aggressive strings, brass hits, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/arena` | Arena de oleadas. | Fast combat music, pounding war drums and urgent strings, dark medieval fantasy, instrumental, seamless loop | 45 bucle | 1 | pendiente |
| `musica/castillo` | Castillo. | Fallen royal castle music, solemn organ and strings, faded grandeur, dark medieval fantasy, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/cementerio` | Cementerio y cripta. | Haunting graveyard music, music box and low cello, eerie and slow, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/minas` | Minas. | Underground mine exploration music, rhythmic metallic percussion and low brass, dark fantasy, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/mazmorra` | Mazmorra de la Reina. | Mysterious sunken dungeon music, harp and ethereal pads, sad and slow, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/ruina` | Ruina helada. | Frozen ruins music, cold glassy bells and lonely flute, dark fantasy, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/profundidades` | Profundidades. | Deep volcanic abyss music, ominous low drones and slow heavy drums, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/infierno` | Infierno. | Hellish final area music, dark choir, distorted low brass and pounding drums, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/jefe_abismo` | Jefes del abismo (profundidades e infierno). | Epic final boss music, massive choir, thundering drums, dark orchestra, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/prision` | Prisión (prólogo). | Bleak prison prologue music, lonely low cello and distant bell, very slow, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/introduccion` | Cinemática inicial, bajo la narración (-21 dB). | Soft dark fantasy storytelling underscore, gentle strings and harp, calm, instrumental, seamless loop | 60 bucle | 1 | pendiente |
| `musica/pruebas` | Zona de pruebas. | Light calm medieval workshop music, plucked lute, instrumental, seamless loop | 45 bucle | 1 | pendiente |

### Lote 8: Voces de diálogo (opcional) (4)

Se prueba: Hablar con la Reina y el Barquero, pasando rápido varias líneas.

| Id | Cuándo suena | Prompt | s | Var. | Estado |
|---|---|---|---|---|---|
| `dialogos/grave` | Pulso de voz del Player, el narrador, el Rey, el preso. | Very short low muffled vocal blip, single syllable, no words | 0.5 | 1 | pendiente |
| `dialogos/clara` | Pulso de voz de la Reina y sus cartas. | Very short soft high vocal blip, single syllable, no words | 0.5 | 1 | pendiente |
| `dialogos/metalica` | Pulso de voz del Capitán y los soldados. | Very short metallic vocal blip through a helmet, single syllable, no words | 0.5 | 1 | pendiente |
| `dialogos/aire` | Pulso de voz del Barquero, el anciano y las almas. | Very short breathy whispered blip, single syllable, no words | 0.5 | 1 | pendiente |

<!-- tabla:fin -->

## 6. Lote 3: sonidos que faltan

Estos eventos no tienen un sonido propio. Antes de generarlos, cada uno pide:

1. su llamada en el script, `GameAudio.for_actor(&"<id>", self)` en el momento indicado;
2. un sintetizado provisional en `EFFECTS` de `generar_audio.py`, para que el juego no dependa de ElevenLabs;
3. en `sonidos.json`, quitar `"conectado": false`.

| Id | Script | Hoy |
|---|---|---|
| `alerta`, `alerta_busqueda` | `sistemas/combate/enemy_alert_mark.gd` (el "!" y el "?") | mudo |
| `romper` | `sistemas/entorno/breakable_object.gd`, `selective_breakable.gd` | mudo |
| `sello` | `sistemas/entorno/seal.gd` (hereda de la palanca, pero no usa su sonido) | mudo |
| `puerta_llave`, `puerta_cerrada`, `velas`, `hielo_derrite` | `sistemas/entorno/locked_door.gd` | mudo |
| `espada` | `objetos/recogibles/sword_recovery.gd` | `recogible` |
| `atuendo` | `objetos/recogibles/outfit_pickup.gd` (por `GameManager.grant_outfit`) | `recogible` o `resistencia` |
| `fragmento_vida`, `mejora`, `llama_eterna` | `objetos/recogibles/life_fragment_pickup.gd`, `found_upgrade_pickup.gd`, `eternal_flame_pickup.gd` | mudo |
| `escombros` | `sistemas/entorno/falling_rubble.gd` | mudo |
| `llave_cae` | `sistemas/combate/jailer_key_drop.gd` | mudo |
| `compra` | la compra en la tienda (menú de pausa o `merchant_npc.gd`) | `confirmar` |
| `surgir` | `sistemas/combate/rising_enemy.gd` (esqueleto de tumba) | mudo |
| `caida_vacio`, `quemadura` | `sistemas/entorno/kill_zone.gd`, `burn_zone.gd` | solo `dano` o `muerte` |

## 7. Validación del lote 0 (2026-12-01)

- Prueba sin ventana con 18 comprobaciones bien:
  - `tajo` con dos versiones en `audio/elevenlabs/` alterna entre ellas y no usa la sintetizada; `salto` e `interruptor` siguen igual; al quitar los archivos vuelve el original;
  - el probador abre con M y pausa, lista el lote 1 con el estado de cada sonido, toca el sintetizado, las dos variantes y una toma sin importar, escribe la elección, cambia de lote en los dos sentidos y cierra reanudando.
- `sonidos.py`, con tomas falsas hechas con ffmpeg: recorte del silencio y de la duración, bucle de música, integración (Godot conserva el PCM al importar), `aplicar`, `quitar` y `verificar`, que atrapa un id con errata.
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores.
