# UnderKingdom

Plataformero de acción 2D en Godot 4.7 (GDScript), pixel art. Repo de Armando Che; colaboradores trabajan en ramas propias. Responder en español.

- **Ramas:** las reglas están en `AGENTS.md`. La base es `v4-2` y no se toca; el desarrollo va a `v4-6ex` (por PR desde una rama propia). Nunca push forzado.
- **Organización:** las carpetas se reorganizaron en `v4-6ex` (`ORGANIZACION.md`). `documentacion/inventario_traslados.tsv` da la ruta nueva de cada archivo viejo.

## El juego que se construye (leer primero)

- **Diseño: el juego se recorre bajando**, de la tierra a los abismos y al infierno, al estilo de Terraria.
  - Cada mundo es un mapa para explorar al estilo Hollow Knight: zonas, atajos, checkpoints, enemigos repartidos y una sala de jefe que se cierra al entrar.
  - Los enemigos cambian conforme se baja: personas y bichos comunes arriba; criaturas y esqueletos en medio (el Aprendis, mago de fuego con calavera, cuenta como esqueleto); demonios al fondo.
  - Cada mundo usa solo los de su profundidad (tabla en `documentacion/desarrollo/P33_ENEMIGOS_POR_PROFUNDIDAD.md`); no se mezclan con los de otro nivel. Excepción: el infierno, la prueba final, mezcla los más duros de todas las profundidades (P46).
  - Un enemigo no se repite entre zonas: los que ya salieron más arriba se quitan al vestir cada zona (P33, 2026-11-12).
- **Qué toca ahora: `TASK.md`**, con el estado, las casillas y las plantillas de prompt. Las tres fases del macro mapa están hechas: las ocho zonas están generadas y vestidas, y falta jugar a mano seis de ellas. Sus pasos están en `documentacion/historial/TASK_FASES_1_A_3.md`.
- **Macro mapa (`documentacion/desarrollo/P46_MACRO_MAPA.md`), el plan de cada zona:** posición, lado de entrada y de salida, cómo se abre la salida y atajos.
  - **El mundo:**
    - castillo y cementerio en la superficie, uno al lado del otro;
    - el cementerio baja a su cripta y la cripta a las minas;
    - las minas siguen de lado a la mazmorra;
    - desde la mazmorra se baja a la ruina, las profundidades y el infierno.
  - **Salidas:**
    - `[L1]` llave del carcelero;
    - `[H2]` rodar bajo la reja del trono;
    - `[S3]` tres tumbas sello del cementerio (la última la guarda el Capitán);
    - `[L4]` llave del Caballero;
    - `[!5]` derrumbe tras la Reina;
    - `[P6]` derretir el hielo con la llama eterna (antorcha que se encuentra en la ruina);
    - `[S7]` altares más el Demon Slime.

    Los atajos `:B:` a `:F:` se abren desde abajo.
  - **Decidido** (sección 6 de P46):
    - el castillo deja la llave `castillo_rey` y sale solo rodando por `[H2]`;
    - el Capitán ya no da llave: guarda la tercera tumba sello y da la Ráfaga;
    - `[P6]` se abre con la llama eterna.
  - **Forma de trabajo** (sección 9 de P46):
    - cada zona es su `mapas/fuentes/tng/tiles_<zona>.txt`, a escala real (un carácter = una pieza de 16 px), con las letras del constructor;
    - no se dibuja una zona nueva sin que se pida.
  - **Progreso del personaje** (sección 10 de P46). Empieza desnudo (E0) y encuentra atuendos con su arma al bajar:
    - E1: los harapos con la espada oxidada (calabozo);
    - E2: el soldado (castillo), opcional; su arte es `objetos/equipo/soldado.tres` (P86);
    - E3: el caballero de la cripta, con la Agilidad (cementerio), opcional;
    - E4: el abrigo (ruina), opcional;
    - E5: el Fire Knight (profundidades), la versión final.
  - **Siempre que se trabaje en una zona** (ASCII, nivel, enemigos, jefe, dificultad), mirar su fila en la tabla "Desbloqueos por zona": con qué llega el jugador, qué consigue allí y qué pide su salida.
    - Un reto obligatorio solo puede pedir lo que el jugador tiene al llegar. Nunca pide un atuendo opcional ni una mejora de la tienda.
    - Si cambia un desbloqueo, se actualiza esa tabla.
    - El arte de los atuendos se hace con IA, con la receta de esa sección.
  - **Conexiones entre zonas:**
    - la fuente de verdad es `mapas/fuentes/macro/conexiones.txt` (lado, posición y ancho de cada apertura) y la posición de cada zona está en `mapas/fuentes/macro/zonas.txt`;
    - antes de tocar el ASCII de una zona se leen las dos tablas, y toda apertura del borde tiene que estar en ellas;
    - al terminar se corre `python3 herramientas/macro_mapa/verificar_mundo.py` (`--unir <archivo>` saca el mundo unido). Una zona no se da por hecha con errores.
  - Si un cambio se aparta del plan, primero se actualizan el documento y su dibujo (`herramientas/macro_mapa/macro_mapa.py`).
- **Lo que no se rehace:**
  - "Nueva partida" empieza en la cinemática inicial (`narrativa/cinematicas/cinematica_inicial.tscn`, P41).
  - Sigue la cinemática de la prisión (`mapas/tog/prologo_prision/camara_sellado_alma.tscn`), que sale al calabozo.
  - El protagonista empieza sin espada: `personajes/jugador/prisn.tscn`, que se pone con la opción `jugador:` del constructor. Sin espada corre y salta menos y recibe 0.25 más por golpe (`unarmed_*` en `player.gd`). La espada oxidada (`objetos/entorno/espada_oxidada.tscn`) da los harapos y la espada; con ellos, rodar y cubrirse usan el arte de `v4-2` (`roll_1` y `defense`).
- **El juego anterior (v1)**, apartado desde P72 (`archivo/README.md`):
  - La ruta activa son las ocho zonas de `mapas/tng/`. Los niveles de v1 están en `mapas/tng/historicos/tiles_v1/` y no se toman como referencia ni se arreglan.
  - La clave de guardado `"res://escenas/mapas/tiles_castillo.tscn|PuertaArmeria"` es un id, no una ruta: no se cambia. `GameManager` traduce las rutas viejas de las partidas guardadas a las nuevas.
  - Los mapas hechos a mano (`mapas/tog/historicos/mapas_viejos/`: `mundo_1` y los demás) no se usan, no se modifican salvo que se pida y no se conectan con la ruta. Tampoco sus scripts (`world1_*`, `story_hidden_actor`…).
- **Zona de pruebas (`mapas/tog/pruebas/zona_pruebas_combate.tscn`):** aquí se prueba todo sprite, animación, enemigo o pieza nueva antes de llevarlo a una zona (P43).
  - Se abre esa escena y se pulsa F6. Hereda de `zona_pruebas.tscn`, generada desde `mapas/fuentes/tog/pruebas/zona_pruebas.txt`.
  - Un enemigo con letra va en el `.txt`; lo que no tiene letra va en la `_combate`, en `Enemigos` u `Objetos`.
  - **Galería (P71):** se llega bajando por la escalera junto al spawn (las bocas van tapadas con "===" y se bajan con S). Tiene un cuarto por pieza, en el orden de la ruta, con un cartel, y un cuarto por tileset con su muestra (qué va en cada piso: P71, sección 6). Está llena hasta el piso I. Se genera con `herramientas/zona_pruebas/galeria.py`: una pieza nueva se añade en ese script, no a mano.
  - El Player es `prisn.tscn`, sin espada. Para tenerla: Modo dev (tecla º), "Dar espada" (0); para quitarla, F6. "Siguiente atuendo" (T) viste el siguiente por encima del que se lleva. Las opciones del Modo dev que pasan de la décima van con letra (T, G, O), no con número. Teclas: R reaparecer, H daño de ¼, J daño de 1, K morir. N abre las notas de prueba (P74) y M el probador de sonidos (P78).
  - No tiene salidas ni forma parte de la ruta. La regla de enemigos por profundidad no aplica aquí.

## Cómo se monta una zona

- La escena base la genera el constructor a partir de `mapas/fuentes/tng/tiles_<zona>.txt`, en `mapas/tng/tiles_<zona>.tscn`. No se edita a mano.
- Jefe, puertas, llaves, objetos y luces van en `tiles_<zona>_combate.tscn`, que hereda de la base. Así se puede regenerar la base sin perderlos.
- Las salidas se cambian en el `.txt` o, para no regenerar, solo en la línea `target_scene_path` del `.tscn`. Si el mapa tiene `_combate`, apuntan a ella.
- **Vestir una zona** (P73): primero se genera y se juega con el arte de hoy. Después, en tres pasos:
  1. ficha aprobada en `documentacion/desarrollo/P73_VESTIR_ZONAS.md`;
  2. piezas probadas en la galería;
  3. cabecera y letras nuevas en el `.txt` y regeneración de la base, comprobando que las celdas sólidas no cambian.
- **Piezas a reutilizar:** `documentacion/desarrollo/PIEZAS.md` tiene la lista (salas de jefe y de oleadas, barreras, puertas, palancas, sellos, rompibles, objetos, atuendos y lo de `GameManager`). Se lee antes de montar algo en una `_combate`, para no rehacer una pieza que ya existe.
- **Sonido (`SISTEMA_AUDIO.md`):** el autoload `GameAudio` (`audio/administrador.gd`), de Francisco.
  - Efectos con `GameAudio.for_actor(&"id", nodo)`. Los WAV están en `audio/efectos/`, `audio/musica/`, `audio/ambiente/`, `audio/dialogos/` e `audio/interfaz/`.
  - `audio/catalogo.gd` asigna la música y el ambiente de cada mapa (`MAPAS`), el perfil de cada enemigo (`ENEMIGOS`) y la voz de cada hablante (`VOCES`). Un mapa o un enemigo nuevo se añade ahí.
  - Seis buses (`audio/buses.tres`) y sus volúmenes en los dos menús, guardados en `user://audio.cfg`.
  - Los WAV son una mezcla provisional sintetizada por `audio/herramientas/generar_audio.py`; las pruebas de escucha pendientes están en `TASK.md`.
  - **ElevenLabs (P78):** solo para los eventos que no tienen sonido; los sintetizados que ya suenan no se cambian. Lo nuevo va a `audio/elevenlabs/<carpeta>/<id>.wav` (variantes `<id>_2.wav`...), donde `GameAudio` lo busca antes que en `audio/<carpeta>/`.
    - La lista, con scripts, prompts y lotes, es `herramientas/sonido/sonidos.json`; las tomas van a `sonidos_tomas/` (fuera de git) y se manejan con `herramientas/sonido/sonidos.py`.
    - "Genera el lote N" y "aplica las elecciones de sonido" siguen la sección 2 de P78: conectar los scripts, enseñar el gasto de créditos antes de generar, elegir con el probador (M).
- **Jefes** (se reutilizan por su `.tscn` en `personajes/jefes/`). Si uno necesita otros valores o su `BossHealthBar`, se le hace una escena heredada ahí, como `caballero_reina.tscn`.

  | Zona | Jefe | Escena |
  |---|---|---|
  | Calabozo | carcelero | `personajes/enemigos/carcelero.tscn` (`sistemas/combate/jailer_key_drop.gd`) |
  | Castillo | Rey Caído | `rey_caido.tscn` |
  | Cementerio | Capitán | `capitan.tscn`, con `counts_as_world1_boss = false` |
  | Minas | Caballero de la Reina | `caballero_reina.tscn` |
  | Minas (gruta de cristal) | Crystal Mauler | `crystal_mauler.tscn` |
  | Mazmorra | Reina | `reina_jefe.tscn` |
  | Ruina | Guardián de hielo | `guardian_hielo.tscn` |
  | Profundidades | Demon Slime | `demon_slime_jefe.tscn` |
  | Profundidades (altares) | Pesadilla de ceniza, Diablillo mayor, Bestia infernal mayor | `pesadilla_ceniza.tscn`, `diablillo_mayor.tscn`, `bestia_mayor.tscn` (heredan de sus enemigos) |
  | Infierno | Cthulhu | `cthulhu_jefe.tscn` |

  Scripts, en `personajes/jefes/`:
  - el Capitán usa `captain_boss.gd`: pelea por patrones, cada movimiento con aviso (un destello: `UnderkingdomCombatFX.attack_glint` y el sonido `jefe_aviso`), golpe y castigo (P83);
  - la Reina, `queen_boss.gd`, que hereda de `duel_boss.gd` (la IA que tenía el Capitán antes de P83);
  - el Rey Caído usa `king_boss.gd`: los mismos patrones del Capitán, más sencillos por ser el primer jefe: Tajo y Estocada (dorados, el parry lo aturde 1.6 s) y, en la fase 2, el Salto con dos ondas de choque (rojo, se salta; `sistemas/proyectiles/onda_choque.tscn`) (P84);
  - el Caballero de la Reina usa `archer_boss.gd`: los mismos patrones, de arquero: Disparo y Patada (dorados; el parry a la Patada lo aturde 1.5 s) y la Huida; en la fase 2, la Lluvia por columnas (roja, con marcas en el suelo; `sistemas/proyectiles/lluvia_flechas.gd`) y el Muro de raíces; en la 3, el Rayo hasta la pared (rojo, se salta; `rayo_hoja.gd`) (P85). `w2_archer_boss.gd`, su IA anterior, queda para los mapas viejos;
  - el Mauler, el Guardián, el Demon Slime y Cthulhu, `simple_boss.gd`.

## Reglas del proyecto

- Las colisiones sólidas de las zonas que ya se validaron jugando no se redibujan ni se eliminan. Si un cambio las afecta, hay que preguntar antes.
- No tocar los ajustes que quitaron el temblor al caminar, salvo que se pida:
  - smoothing de la Camera2D desactivado, con proceso en física;
  - pixel snapping 2D;
  - `floor_snap_length` (4) y `safe_margin` (0.02) del Player.
- La vida se mide en cuartos de corazón; 0.25 es el daño mínimo, y todo daño y toda curación van en múltiplos de 0.25.
  - 4 corazones al empezar;
  - 5 con la mejora de vida máxima de la tienda (un solo nivel, P47);
  - 6 con los 4 fragmentos de vida (P54).
  - La vida se conserva al cambiar de mapa (`v4-2`: `GameManager.set_transition` y `consume_transition_player_state`).
- Colores de las marcas en los mapas:
  - verde: plataforma one-way;
  - rojo o rosado: kill zone;
  - blanco: burn zone;
  - azul: transición al mapa siguiente;
  - morado: transición al mapa anterior;
  - amarillo: puerta interna.
- Las zonas que dependen de marcas visuales las coloca una persona en el editor, o pasa sus coordenadas. No inferir su posición por la forma o el color de una colisión.
- Pixel art: filtro nearest y resolución base 480x270 con escalado entero. Sprites a escala entera (1 o 2), sin escalas no enteras ni sprites estirados.
- Texto: lo viste el tema global `interfaces/tema_underkingdom.tres`, con Pixel Operator 8 y, para títulos, Jacquard 12 (en `graficos/tipografias/`).
  - Solo tamaños 8 o 16 (Jacquard: 21 o 42); otros deforman la letra.
  - Para cambiar el estilo se usan sus variaciones (`Titulo`, `Encabezado`, `TextoTenue`, `BotonMenu`…), no overrides.
  - Detalle en `documentacion/desarrollo/P37_MENUS_Y_TIPOGRAFIA.md`.

## Estructura

Reorganizada en `v4-6ex` (`ORGANIZACION.md`); antes, en P72 (`documentacion/desarrollo/P72_ORGANIZACION_REPO.md`).

- `mapas/`:
  - `tng/`: las bases generadas `tiles_<zona>.tscn` y sus `_combate`; `historicos/`, los niveles de v1;
  - `tog/`: `prologo_prision/`, `fondos/`, `pruebas/` (la zona de pruebas y sus muestras) e `historicos/mapas_viejos/`;
  - `fuentes/`: los `.txt` (`tng/tiles_<zona>.txt`, `tog/pruebas/`), `LEYENDA.md` (guía, colores y letras del constructor; su sección 8 explica cómo integrar un paquete de arte) y `macro/` (`conexiones.txt`, `zonas.txt` y `sugerencias_exploracion.txt`).
  - Cada nivel tiene un nodo `SistemasMapa`, con MapBounds, spawns, escaleras, checkpoints y transiciones.
- `herramientas/`:
  - `constructor_mapas/`: `construir_mapa.tscn` genera la escena desde el `.txt` y elige la familia (`tng` o `tog`) por el prefijo `tiles_`. Cada tileset está en `baldosas/<nombre>.gd`: hoy `mazmorra` (CC0), `cementerio`, `castillo`, `calabozo`, `minas` y `mazmorra_reina`, hechos sobre el atlas de `mazmorra` (`calabozo`, sobre el de `castillo`).
    - La colisión de cada pieza se deduce de la opacidad de sus esquinas, así que un tileset nuevo solo usa piezas macizas en los bloques.
  - `macro_mapa/`: `verificar_mundo.py`, `datos_atlas.py` y `macro_mapa.py`;
  - `efectos/generar_polvo.py`: dibuja las hojas de polvo del Player (`graficos/efectos/`, P80);
  - `fotogramas/`: `tira_ia_a_hoja.py`, `hoja_recortada_a_hoja.py` (hojas ya recortadas, como rodar y cubrirse de `v4-2`) y los generadores del soldado y del Fire Knight;
  - `zona_pruebas/galeria.py`;
  - `sonido/`: `sonidos.json` y `sonidos.py` (P78).
- `personajes/`: `jugador/` (`player.tscn`, `prisn.tscn`, `player.gd`), `enemigos/` (con `enemy_base` en `sistemas/combate/`), `jefes/` (escenas y scripts) y `npc/`.
- `objetos/`: `entorno/` (palancas, sellos, rompibles, cofres, ascensor, el atuendo que se recoge, la espada oxidada…), `recogibles/` y `equipo/` (los SpriteFrames de los atuendos, como `fire_knight.tres`).
- `sistemas/`:
  - `nucleo/`: `game_manager.gd` (el autoload `GameManager`), `dev_mode.gd`, `dev_notes.gd`, `dev_sound_tester.gd`, `input_config.gd` y `display_settings.gd`;
  - `combate/`: `enemy_base.gd` (base de todo enemigo con IA), `boss_arena.gd`, `wave_arena.gd`;
  - `entorno/` (one-way, kill zone, burn zone, climb zone, barreras…), `transiciones/`, `camara/`, `efectos/combat_fx.gd` y `proyectiles/`.
- `interfaces/`: `menu/` (menú principal y de pausa), `hud/`, `dialogos/` y el tema.
  - El menú de pausa es un autoload (`PauseMenu`, con `interfaces/menu/pause_menu_*.gd`). Tiene pestañas de estadísticas, llaves, mejoras (`GameManager.UPGRADE_DEFINITIONS`) y equipo (P70).
  - "Nueva partida" llama a `GameManager.reset_for_new_game()` y crea un perfil en una de las 3 ranuras de `user://saves`.
  - Toda variable de progreso nueva se reinicia en `reset_for_new_game` y se guarda en `_make_save_data` / `_restore_game_state`. Si cambia el formato, se sube `SAVE_FORMAT_VERSION`.
- `narrativa/`: `cinematicas/` y `dialogos/` (JSON de diálogos y lore).
- `audio/`: el sistema de sonido (arriba, en "Sonido"), con `narracion/narracion_reina.mp3`.
- `graficos/`: el arte del protagonista (`personajes/jugador/`, con sus fuentes `*_ia`), cinemáticas, interfaz, objetos, trampas, tipografías y `terceros/<pack>/`.
  - Cada pack de terceros lleva su licencia y un `ORIGEN.txt`. Solo lo que se usa; un pack nuevo va aquí con su `ORIGEN.txt`.
- `rd/` (con `.gdignore`): la reserva, lo que nada referencia (antes `archivo/sin_uso/`).
- `archivo/`: el soporte de los mapas históricos e `INVENTARIO_P72.tsv` (`archivo/README.md`).
- `documentacion/`:
  - `desarrollo/`: una etapa por archivo, de P31 en adelante; la siguiente libre es P87. Es la fuente de verdad de lo decidido y lo pendiente, y las etapas nuevas siguen el mismo formato.
  - `historial/`: las etapas de sistemas reemplazados (como P76, el sonido para ElevenLabs), los changelogs y `FASE2_DECISIONES.md`.

## Combate (resumen)

- Con espada hay dos tajos que se alternan sin fin, uno por pulsación, al estilo de Hollow Knight: `attack` (descendente) y `attack 2` (ascendente).
  - Salen de una misma tira de 6 cuadros, y `ATTACK_PROFILES` en `player.gd` define sus ventanas de golpe.
  - Solo se guarda una pulsación: el siguiente tajo sale al acabar el anterior.
- Los golpes intermedios de una ráfaga usan `take_continuous_damage_from`, sin empuje ni invulnerabilidad. El último usa `take_damage_from`, que empuja.
- Los enemigos (no los jefes; el carcelero sí) solo atacan si ven al Player: delante, sin muro en medio, o a 48 px a la espalda; un golpe también los alerta. Si lo pierden, lo buscan donde lo vieron y vuelven a patrullar. Los de suelo ignoran al Player en otro nivel (trepando o en otro piso): no pueden saltar ni bajar. Tras el "!" esperan 0.4 s (`reaction_time`), todo ataque avisa al menos 0.3 s (`min_attack_windup`) y el escudo solo para golpes de frente y tardan 0.25 s en girarse (`turn_delay`); los jefes, sin cambios. Lo avisan con un "!" al verlo y un "?" al buscarlo (`enemy_alert_mark.gd`) (P77, categoría "IA - Visión" de `enemy_base.gd`).
- Tocar a un enemigo también hace daño: `contact_damage` en `enemy_base.gd` (0.25; jefes, 0.5), que el Player recibe con `take_contact_damage_from` (P44).
  - No cuenta si el enemigo ataca o está aturdido.
  - Tampoco si el Player se cubre, rueda o ataca.
- Los enemigos van en la capa de colisión 3 (valor 4, `collision_layer = 5`): la AttackHitbox del Player solo detecta esa capa.
- La capa 9 (valor 256) es la de las barreras que solo paran a los enemigos: `enemy_base.gd` la pone en su máscara y el Player no la tiene. La usan las puertas de la casa del sepulturero, que es zona segura: dentro los enemigos no persiguen ni hacen daño (P81, `puerta_casa.tscn` y `zona_segura.tscn`).
- Las habilidades del Player se desbloquean con `GameManager.unlock_ability` y se consultan con `has_ability` (P35). Son rodar, las etapas del combo, el ataque aéreo, el parry, la Ultimate, el robo de vida, la adrenalina y el dash en el aire.
  - Solo bloquean en una partida empezada con "Nueva partida" y al abrir directo una de las ocho zonas: el Player llega con las que tendría por el camino obligatorio, sin el robo de vida (P82). La zona de pruebas, la prisión y los mapas viejos, abiertos directo, las tienen todas.
  - Una habilidad nueva se añade a `ABILITY_DEFINITIONS`.
  - Nada necesario para avanzar se vende en la tienda.
- Solo el primer tajo de una cadena empuja y aturde; los siguientes hacen daño sin cortar el ataque del enemigo, para que machacar no lo bloquee (P75).
- El tajo que conecta echa al Player hacia atrás, como en Hollow Knight (`hit_recoil_distance`, P75).
- Ráfaga (`combo_2`) acelera los dos tajos y Golpe final (`combo_3`) hace más fuerte el ascendente.
- Al conectar un golpe, `UnderkingdomCombatFX.hit_stop` y `shake()` de la cámara (solo mueve el `offset`) le dan peso. Sus ajustes están en la categoría "Impacto" del Player (P36).
- **Estética (P80):** fundido entre mapas (`screen_fade.gd`), polvo y estela del Player (`sistemas/efectos/player_motion_fx.gd`, que el Player crea solo; hojas de `herramientas/efectos/generar_polvo.py`), franja de daño, temblor y latido de la vida en el HUD y el nombre de la zona al entrar (`interfaces/hud/zone_title.gd`, zonas en `GameManager.ZONES`). Partículas de ambiente por zona en el nodo `Clima` de cada `_combate` (`sistemas/entorno/particulas_ambiente.tscn`, P80, sección 8). Las ocho zonas tienen parallax; los del calabozo y el infierno los arma `herramientas/constructor_mapas/fondos_parallax.py` (P80, sección 9). Las salas de jefe sacan el nombre del jefe en grande con su epíteto (`boss_title`, `boss_subtitle`) y su muerte va con cámara lenta, destello, explosiones y un silencio antes del botín (`sistemas/efectos/boss_ceremony.gd`; hojas de `herramientas/efectos/generar_explosion.py`; P80, sección 10). Las monedas que sueltan enemigos (`coin_drop_count`, 1; los jefes no), rompibles y cofres saltan y van solas al Player (`UnderkingdomCollectiblePickup.spawn_coin_burst`, imán en `collectible_pickup.gd`); las colocadas en el mapa no se mueven, y el contador del HUD sube número a número (P80, sección 11). Las fogatas de los checkpoints están apagadas hasta tocarlas y prenden con luz, chispas y sonido; quedan encendidas en la partida (`checkpoint.gd`, `GameManager.light_checkpoint`; hoja de `herramientas/efectos/generar_fogata.py`; P80, sección 12). La lava y el agua de la capa `Liquidos` llevan el shader `sistemas/entorno/liquidos.gdshader` (ondas, brillo que late, reflejo y destellos en el agua), que pone el constructor (P80, sección 13). Los tajos con espada sacan una media luna delante del Player si su tira no la trae dibujada (metadato `slash_arcs_drawn` del `SpriteFrames`, que tiene el Fire Knight) y, al conectar, chispas desde el borde del enemigo hacia donde va el golpe (`UnderkingdomCombatFX.slash_arc` y `hit_sparks`; hojas de `herramientas/efectos/generar_tajo.py`; P80, sección 14). Al romper una pared agrietada o un rompible saltan trozos de su dibujo que rebotan (`break_debris`, `sistemas/efectos/debris.gd`); las barreras tiemblan y sueltan polvo al abrirse y dan un golpe al cerrarse (`arena_barrier.gd`, `UnderkingdomCombatFX.dust_fall`); el `ambient_color` de cada `_combate` va de frío arriba a rojizo abajo con el mismo brillo; y en los menús la flecha se desliza y las pantallas entran con un fundido (`interfaces/menu/menu_transition.gd`) (P80, sección 15). Lo que falta jugar a mano está en `TASK.md`.

## Validar cambios

- Arranque sin errores: `godot --headless --quit-after 120` desde la raíz del proyecto. Abre el menú principal, que es la escena principal.
  - Al cerrar así suele salir "2 resources still in use at exit": es la música y el ambiente de `GameAudio`, que siguen sonando al forzar el cierre. No es un fallo de la escena.
- La cinemática inicial: `godot --headless res://narrativa/cinematicas/cinematica_inicial.tscn --quit-after 120`.
- La prisión: `godot --headless res://mapas/tog/prologo_prision/camara_sellado_alma.tscn --quit-after 120` (avisa de que no tiene MapBounds; ya lo hacía).
- Una zona: `godot --headless res://mapas/tng/tiles_<zona>_combate.tscn --quit-after 120`.
- La zona de pruebas: `godot --headless res://mapas/tog/pruebas/zona_pruebas_combate.tscn --quit-after 120`.
- Al tocar un script compartido (Player, enemigos, `GameManager`, jefes), se arrancan la zona de pruebas y las ocho `_combate`.
- Al tocar un ASCII, una conexión o un `tiles_<zona>.txt`: `python3 herramientas/macro_mapa/verificar_mundo.py`, con 0 errores. Después se regenera el Atlas con `datos_atlas.py`.
- Tras crear un script con `class_name` nuevo, se corre `godot --headless --import` para actualizar la caché de clases. Desde una caché vacía, la primera importación puede caerse con un fallo nativo: se repite hasta que salga sin errores.
- `godot --check-only --script <archivo>` da un falso "Identifier not found: GameManager" en los scripts que usan el autoload: no sirve como prueba.
- Para probar lógica sin ventana: una escena temporal con un script que instancia lo necesario, simula entradas con `Input.parse_input_event` y hace `print`. Se borra al terminar.

## Forma de trabajo

- Un commit por cambio que funcione. No hacer push sin que se pida.
- **Notas de prueba (P74):** jugando, la tecla N (Modo dev) pausa el juego para señalar con el ratón y escribir una nota, que va a `notas_prueba/notas.md` (fuera de git), con su celda, su letra del `.txt` o su nodo de la `_combate` y una captura.
  - "Aplica las notas de prueba" quiere decir leer ese archivo y sus capturas, proponer los cambios por zona y, al aplicarlos, marcar cada nota con `- Hecha: <commit>`.
- Al editar un `.tscn`, avisar cuál, para que se recargue en el editor sin guardar encima.
- Siempre con static typing (`var speed: float = 200.0`, `func take_damage(amount: int) -> void:`).
