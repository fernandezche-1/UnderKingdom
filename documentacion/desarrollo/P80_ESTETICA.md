# P80 - Estética: que el juego se vea y se sienta mejor

- Tras el cofre de P79 se hizo una lista de lo que más luciría el juego, ordenada por lo que se nota frente a lo que cuesta.
- En esta etapa se hacen los cinco primeros, que se ven en todas las zonas:
  - fundido entre mapas;
  - polvo bajo los pies;
  - estela al rodar y en el dash;
  - vida con daño visible;
  - nombre de la zona al entrar.
- El resto queda pendiente en la sección 7, con una casilla cada uno en `TASK.md`.
- Sin guardado nuevo: la zona visitada usa `cinematics_seen`, que ya se guarda. No se sube `SAVE_FORMAT_VERSION`.
- No toca colisiones, cámara (smoothing, snapping) ni el `floor_snap_length` / `safe_margin` del Player.

## 1. Fundido entre mapas (`sistemas/transiciones/screen_fade.gd`)

- Antes, cruzar una `MapTransition` cambiaba de escena en seco.
- Ahora `UnderkingdomScreenFade.change_scene(nodo, ruta)`:
  1. congela el juego (`get_tree().paused`) y funde a negro en 0.2 s;
  2. cambia de escena;
  3. espera en negro 4 frames de física, para que el SpawnController coloque al Player y la cámara;
  4. funde de vuelta en 0.3 s.
- La capa (`FundidoPantalla`, capa 90) cuelga de la raíz del árbol y sobrevive al cambio. Va bajo la pantalla de muerte (100) y sobre el HUD (10).
- Ignora la pausa y el hitstop (`Engine.time_scale`).
- Congelar evita que el Player siga cayendo durante el fundido y muera por debajo de `MapBounds` en una transición hacia abajo.
- Si ya hay un fundido en marcha, una segunda llamada devuelve `false` y no hace nada.
- Lo usa `map_transition.gd`. El ascensor de las minas y la muerte ya tenían su propio fundido y no cambian.

## 2. Polvo bajo los pies (`sistemas/efectos/player_motion_fx.gd`)

- `UnderkingdomPlayerMotionFX` mira al Player cada frame de física, después de que se mueva (`process_physics_priority` 100). No toca su física ni su estado.
- El Player lo crea en `_ready` como hijo `EfectosMovimiento`; no hace falta ponerlo en `player.tscn` ni en `prisn.tscn`. Si se añade a mano a la escena para ajustarlo en el inspector, el Player usa ese.
- Cuándo sale:

  | Momento | Hoja | Cómo se detecta |
  |---|---|---|
  | Saltar desde el suelo | `polvo_salto` | señal nueva `jumped` del Player |
  | Aterrizar cayendo a 140 px/s o más | `polvo_salto` | estaba en el aire y toca suelo |
  | Aterrizar cayendo a 300 px/s o más | `polvo_aterrizaje` | igual |
  | Girar corriendo a 70 px/s o más | `polvo_giro`, hacia donde corría | cambia `flip_h` en el suelo |
  | Empezar a rodar | `polvo_giro`, hacia atrás | `is_rolling()` pasa a verdadero |

- El salto va por señal y no por la velocidad: bajo un techo bajo (la entrada del cementerio) el salto choca enseguida y al terminar el frame la velocidad ya es 0.
- Los primeros 6 frames tras cargar no levantan polvo: el Player cae un poco hasta que lo coloca el SpawnController.
- Entre dos polvos de giro pasa al menos 0.25 s (`turn_cooldown`).
- No hay polvo trepando ni muerto.
- Las hojas (`graficos/efectos/polvo_*.png`) las dibuja `herramientas/efectos/generar_polvo.py`:
  - discos de tres tonos (luz arriba, sombra abajo) que crecen, se separan y se deshacen con un tramado ordenado (Bayer 4x4), sin semitransparencias;
  - el suelo es la última fila de cada cuadro: `UnderkingdomCombatFX.play_dust(nodo, hoja, pies, voltear)` apoya la base en los pies;
  - `polvo_aterrizaje`, 7 cuadros de 48x14; `polvo_salto`, 6 de 32x14; `polvo_giro`, 6 de 24x12 (lanza el polvo a la derecha; para la izquierda se voltea). Todas a 16 fps.
  - Para cambiarlas se edita el script y se vuelve a correr; no se retocan a mano.
- El polvo es gris claro y lo tiñe el `CanvasModulate` de cada zona (`map_ambience.gd`). Junto al Player lo aclara su luz.
- Va con `z_index` 5: delante del terreno (0), del Player y de los líquidos (2).

## 3. Estela al rodar y en el dash (`UnderkingdomCombatFX.afterimage`)

- `afterimage(sprite, color, alfa, duración)` copia el cuadro que muestra el `AnimatedSprite2D`, con su transformada, `offset` y volteo, en un `Sprite2D` de la escena.
  - La tiñe con un shader (75 % del color, azul frío `AFTERIMAGE_COLOR`) y se desvanece en 0.22 s.
  - Va con `z_index` -1 absoluto: detrás del Player y del terreno, delante del fondo y del decorado (que está en -1 pero antes en el árbol).
- `player_motion_fx.gd` saca una copia:
  - cada 0.05 s al rodar, mientras va a 90 px/s o más (el final de la rodada frena y no deja estela);
  - cada 0.03 s en el dash en el aire.
- Los valores están en la categoría "Estela" del nodo.

## 4. Vida con daño visible (`interfaces/hud/player_hud.gd`)

- **Franja de daño:** una copia de la barra (`Raiz/BarraVidaRetraso`) va detrás de la vida, con el relleno aclarado al 70 % hacia el blanco.
  - El fondo de la barra pasa a la copia (`BarraVida.texture_under` queda vacío), para que la franja quede entre el fondo y el relleno.
  - Al perder vida, la franja se queda donde estaba 0.4 s y baja en 0.35 s. Un golpe seguido vuelve a esperar desde lo más alto que enseñaba.
  - Al curarse, la franja sube de golpe con la vida.
- **Temblor:** la fila de vida y Ultimate (`Raiz`) se mueve 2 px a un lado y al otro en 0.2 s, siempre en píxeles enteros, y vuelve a su sitio (5, 5).
- **Destello:** la barra se tiñe de rojo claro al recibir daño y de verde al curarse (`modulate`).
- **Latido:** con 1 corazón o menos (y viva), la barra late en rojo con un latido doble cada ~1.1 s, sobre `self_modulate` para no pisar los destellos. Para al curarse por encima.
- No hay escalas: el pixel art no se estira.
- Valores en la categoría "Vida (P80)" del HUD.

## 5. Nombre de la zona al entrar (`interfaces/hud/zone_title.gd`)

- `UnderkingdomZoneTitle.announce(escena)` lo llama el SpawnController al colocar al Player, antes del autoguardado de entrada.
- No sale:
  - al reaparecer tras morir (el SpawnController sale antes);
  - si se viene de la misma zona;
  - fuera de las ocho zonas: prisión, zona de pruebas y niveles históricos.
- **La primera vez** en la partida, el título en grande (variación `Titulo`, Jacquard 42) a 64 px de arriba.
  - Bajo él, una línea de 1 px que se abre desde el centro hasta 168 px, con sombra y un rombo de 5 px.
  - Sale 0.5 s después de cargar (tras el fundido), entra en 0.7 s, se queda 2.4 s y se va en 0.9 s.
- **Las siguientes**, solo el nombre en `Encabezado` (Jacquard 21) a 20 px de arriba: entra en 0.4 s, se queda 1.4 s y se va en 0.6 s.
- Va en una capa 20, sobre el HUD, colgada de la escena: si se cambia de mapa a medias, desaparece.
- Las zonas, sus nombres y sus títulos están en `GameManager.ZONES`. El id es el de `mapas/fuentes/macro/zonas.txt`.

  | Id | Archivo | Título |
  |---|---|---|
  | calabozo | `tiles_calabozo` | El Calabozo |
  | castillo | `tiles_castillo` | El Castillo |
  | cementerio | `tiles_cementerio` | El Cementerio |
  | minas | `tiles_mineria` | Las Minas |
  | mazmorra | `tiles_mazmorra` | La Mazmorra |
  | ruina | `tiles_ruina` | La Ruina |
  | profundidades | `tiles_profundidades` | Las Profundidades |
  | infierno | `tiles_infierno` | El Infierno |

- Funciones nuevas en `GameManager`:
  - `zone_id_for_scene(ruta)`: el id, o "" si la escena no es una zona;
  - `zone_title(id)`;
  - `mark_zone_visited(id)`: devuelve `true` la primera vez.
- La zona visitada se guarda en `cinematics_seen` como `titulo_zona:<id>`. Ese diccionario ya se guarda y se reinicia con "Nueva partida", así que no cambia el formato.
- `region_name_for_scene` (el lugar que enseñan las ranuras de guardado) usa ahora el nombre corto de `ZONES` ("Minas" en lugar de "Tiles Mineria Combate"). Traduce antes la ruta vieja que guardan los perfiles.

## 6. Pruebas

- Prueba sin ventana con 36 comprobaciones bien:
  - ids de zona de las ocho rutas, la base, un histórico y la zona de pruebas, y el nombre de región desde la ruta vieja;
  - el Player tiene `EfectosMovimiento`;
  - polvo al saltar, al aterrizar (el grande, apoyado en los pies), al girar corriendo y al rodar;
  - estela al rodar, que se borra sola;
  - la franja está detrás de la vida y tiene el fondo, espera tras un golpe y baja, el temblor vuelve a (5, 5), late con poca vida, deja de latir y sube al curarse;
  - el fundido empieza, no se dobla, congela, funde a negro, descongela al cambiar y se borra;
  - el título grande sale la primera vez con "El Cementerio" y la zona queda visitada; al volver desde otra zona sale el pequeño y desde la misma zona no sale.
- Capturas con el Movie Maker de Godot en el cementerio: el fundido, el título con su línea, el polvo de salto, aterrizaje y rodada y la estela.
- Arrancan sin errores el juego, la cinemática inicial, la prisión, la zona de pruebas y las ocho `_combate`.
- Falta jugar a mano:
  - cruzar varias transiciones (y la del ascensor, que tiene su fundido);
  - el título de cada zona la primera vez y al volver;
  - polvo y estela con los harapos y con otro atuendo;
  - recibir daño hasta 1 corazón y curarse.
- Se puede ver en la zona de pruebas (polvo, estela y vida), pero el título no sale allí porque no es una zona: se ve abriendo una `_combate` con F6.

## 7. Pendiente

Ideas para otra sesión, ordenadas por lo que se nota frente a lo que cuesta. Cada una tiene su casilla en `TASK.md` ("Estética").

1. **Partículas de ambiente por zona.** Que cada profundidad tenga su aire:
   - polvo flotando en el calabozo;
   - niebla baja y hojas en el cementerio;
   - gotas que caen del techo en las minas;
   - brasas que suben en profundidades e infierno.

   Cabe en `map_ambience.gd` como un ajuste más, o como una pieza aparte del estilo de `clima_nieve.tscn`. Va con píxeles enteros, sin escalas.
2. **Fondos con parallax en el calabozo y el infierno.** Son las dos zonas sin parallax; las otras seis lo tienen. Pide elegir arte (P73: ficha, galería, cabecera).
3. **Muerte de los jefes con ceremonia:**
   - cámara lenta;
   - destello blanco;
   - explosiones escalonadas;
   - un silencio antes del botín.

   Y una entrada con el nombre del jefe en grande al cerrarse la sala. `boss_arena.gd` ya espera `boss_intro_delay` (1.2 s) antes de soltar al jefe y el título de zona sirve de modelo.
4. **Monedas que saltan y van al Player** al morir un enemigo o romper algo, con un contador de monedas que sube número a número en el HUD.
5. **Checkpoints que se encienden:** una luz que crece, chispas (`sparkle_burst`) y quizá un sonido de la lista de P78. Hoy solo flota el texto "PUNTO DE CONTROL".
6. **Lava y agua animadas con un shader:** ondas en la superficie, un brillo que late y reflejos sencillos en el agua.
7. **Arco del tajo:** si la tira de ataque no lo trae dibujado, una media luna de 2 o 3 cuadros y chispas en la dirección del golpe cuando conecta.
8. **Detalles finales:**
   - escombros que caen y rebotan al romper paredes agrietadas y rompibles;
   - puertas y rejas que tiemblan y sueltan polvo al abrirse (se puede usar `polvo_aterrizaje`);
   - un tinte por zona, frío arriba y cálido y rojizo al llegar al infierno: el `ambient_color` de cada `_combate`;
   - menús con el cursor animado y transiciones suaves entre pantallas.
