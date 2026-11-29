# UnderKingdom

Plataformero de acción 2D en Godot 4.7 (GDScript), pixel art. Repo de Armando Che; colaboradores trabajan en ramas propias. Responder en español.

## El juego que se construye (leer primero)

- **Diseño: el juego se recorre bajando**, de la tierra a los abismos y al infierno, al estilo de Terraria.
  - Cada mundo es un mapa para explorar al estilo Hollow Knight: zonas, atajos, checkpoints, enemigos repartidos y una sala de jefe que se cierra al entrar.
  - Los enemigos cambian conforme se baja: personas y bichos comunes arriba; criaturas y esqueletos en medio (el Aprendis, mago de fuego con calavera, cuenta como esqueleto); demonios al fondo.
  - Cada mundo usa solo los de su profundidad (tabla en `docs/P33_ENEMIGOS_POR_PROFUNDIDAD.md`); no se mezclan con los de otro nivel. Excepción: el infierno, la prueba final, mezcla los más duros de todas las profundidades (P46).
  - Un enemigo no se repite entre zonas: los que ya salieron más arriba se quitan al vestir cada zona (P33, 2026-11-12).
- **Qué toca ahora: `TASK.md`**, con el estado, las casillas y las plantillas de prompt. Las tres fases del macro mapa están hechas: las ocho zonas están generadas y vestidas, y falta jugar a mano seis de ellas. Sus pasos están en `docs/historial/TASK_FASES_1_A_3.md`.
- **Macro mapa (`docs/P46_MACRO_MAPA.md`), el plan de cada zona:** posición, lado de entrada y de salida, cómo se abre la salida y atajos.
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
    - cada zona es su `mapas_texto/tiles_<zona>.txt`, a escala real (un carácter = una pieza de 16 px), con las letras del constructor;
    - no se dibuja una zona nueva sin que se pida.
  - **Progreso del personaje** (sección 10 de P46). Empieza desnudo (E0) y encuentra atuendos con su arma al bajar:
    - E1: los harapos con la espada oxidada (calabozo);
    - E2: el soldado (castillo), opcional;
    - E3: el caballero de la cripta, con la Agilidad (cementerio), opcional;
    - E4: el abrigo (ruina), opcional;
    - E5: el Fire Knight (profundidades), la versión final.
  - **Siempre que se trabaje en una zona** (ASCII, nivel, enemigos, jefe, dificultad), mirar su fila en la tabla "Desbloqueos por zona": con qué llega el jugador, qué consigue allí y qué pide su salida.
    - Un reto obligatorio solo puede pedir lo que el jugador tiene al llegar. Nunca pide un atuendo opcional ni una mejora de la tienda.
    - Si cambia un desbloqueo, se actualiza esa tabla.
    - El arte de los atuendos se hace con IA, con la receta de esa sección.
  - **Conexiones entre zonas:**
    - la fuente de verdad es `mapas_texto/macro/conexiones.txt` (lado, posición y ancho de cada apertura) y la posición de cada zona está en `mapas_texto/macro/zonas.txt`;
    - antes de tocar el ASCII de una zona se leen las dos tablas, y toda apertura del borde tiene que estar en ellas;
    - al terminar se corre `python3 herramientas/macro_mapa/verificar_mundo.py` (`--unir <archivo>` saca el mundo unido). Una zona no se da por hecha con errores.
  - Si un cambio se aparta del plan, primero se actualizan el documento y su dibujo (`herramientas/macro_mapa/macro_mapa.py`).
- **Lo que no se rehace:**
  - "Nueva partida" empieza en la cinemática inicial (`escenas/cinematica/cinematica_inicial.tscn`, P41).
  - Sigue la cinemática de la prisión (`escenas/mapas/prologo_prision/camara_sellado_alma.tscn`), que sale al calabozo.
  - El protagonista empieza sin espada: `escenas/prisn.tscn`, que se pone con la opción `jugador:` del constructor. Sin espada corre y salta menos y recibe 0.25 más por golpe (`unarmed_*` en `player.gd`). La espada oxidada (`escenas/objetos/espada_oxidada.tscn`) da los harapos y la espada.
- **El juego anterior (v1)**, apartado en `archivo/` desde P72 (`archivo/README.md`):
  - La ruta ya no pasa por `archivo/tiles_v1/`: las ocho zonas están en `escenas/mapas/`. Los niveles viejos no se toman como referencia ni se arreglan.
  - La clave de guardado `"res://escenas/mapas/tiles_castillo.tscn|PuertaArmeria"` es un id, no una ruta: no se cambia.
  - Los mapas hechos a mano (`archivo/mapas_viejos/`: `mundo_1` y los demás) no se usan, no se modifican salvo que se pida y no se conectan con la ruta. Tampoco sus scripts (`world1_*`, `story_hidden_actor`…).
- **Zona de pruebas (`escenas/mapas/zona_pruebas_combate.tscn`):** aquí se prueba todo sprite, animación, enemigo o pieza nueva antes de llevarlo a una zona (P43).
  - Se abre esa escena y se pulsa F6. Hereda de `zona_pruebas.tscn`, generada desde `mapas_texto/zona_pruebas.txt`.
  - Un enemigo con letra va en el `.txt`; lo que no tiene letra va en la `_combate`, en `Enemigos` u `Objetos`.
  - **Galería (P71):** se llega bajando por la escalera junto al spawn (las bocas van tapadas con "===" y se bajan con S). Tiene un cuarto por pieza, en el orden de la ruta, con un cartel, y un cuarto por tileset con su muestra (qué va en cada piso: P71, sección 6). Está llena hasta el piso G. Se genera con `herramientas/zona_pruebas/galeria.py`: una pieza nueva se añade en ese script, no a mano.
  - El Player es `prisn.tscn`, sin espada. Para tenerla: Modo dev (tecla º), "Dar espada"; para quitarla, F6. Teclas: R reaparecer, H daño de ¼, J daño de 1, K morir. N abre las notas de prueba (P74).
  - No tiene salidas ni forma parte de la ruta. La regla de enemigos por profundidad no aplica aquí.

## Cómo se monta una zona

- La escena base la genera el constructor a partir de `mapas_texto/tiles_<zona>.txt`, en `escenas/mapas/tiles_<zona>.tscn`. No se edita a mano.
- Jefe, puertas, llaves, objetos y luces van en `tiles_<zona>_combate.tscn`, que hereda de la base. Así se puede regenerar la base sin perderlos.
- Las salidas se cambian en el `.txt` o, para no regenerar, solo en la línea `target_scene_path` del `.tscn`. Si el mapa tiene `_combate`, apuntan a ella.
- **Vestir una zona** (P73): primero se genera y se juega con el arte de hoy. Después, en tres pasos:
  1. ficha aprobada en `docs/P73_VESTIR_ZONAS.md`;
  2. piezas probadas en la galería;
  3. cabecera y letras nuevas en el `.txt` y regeneración de la base, comprobando que las celdas sólidas no cambian.
- **Piezas a reutilizar:** `docs/PIEZAS.md` tiene la lista (salas de jefe y de oleadas, barreras, puertas, palancas, sellos, rompibles, objetos, atuendos y lo de `GameManager`). Se lee antes de montar algo en una `_combate`, para no rehacer una pieza que ya existe.
- **Sonido (P76):** `UnderkingdomAudio.play(&"id", posicion)`, con el id en `assets/sonidos/catalogo.json`. Cada enemigo suena por su `sound_family`. Los sonidos se generan y se revisan con la skill `sonidos` (ElevenLabs).
- **Jefes** (se reutilizan por su `.tscn` en `escenas/jefes/`). Si uno necesita otros valores o su `BossHealthBar`, se le hace una escena heredada ahí, como `caballero_reina.tscn`.

  | Zona | Jefe | Escena |
  |---|---|---|
  | Calabozo | carcelero | `escenas/enemigos/carcelero.tscn` (`jailer_key_drop.gd`) |
  | Castillo | Rey Caído | `rey_caido.tscn` |
  | Cementerio | Capitán | `capitan.tscn`, con `counts_as_world1_boss = false` |
  | Minas | Caballero de la Reina | `caballero_reina.tscn` |
  | Minas (gruta de cristal) | Crystal Mauler | `crystal_mauler.tscn` |
  | Mazmorra | Reina | `reina_jefe.tscn` |
  | Ruina | Guardián de hielo | `guardian_hielo.tscn` |
  | Profundidades | Demon Slime | `demon_slime_jefe.tscn` |
  | Profundidades (altares) | Pesadilla de ceniza, Diablillo mayor, Bestia infernal mayor | `pesadilla_ceniza.tscn`, `diablillo_mayor.tscn`, `bestia_mayor.tscn` (heredan de sus enemigos) |
  | Infierno | Cthulhu | `cthulhu_jefe.tscn` |

  Scripts:
  - el Capitán usa `scripts/bosses/captain_boss.gd`;
  - la Reina, `queen_boss.gd`;
  - el Rey, el Mauler, el Guardián, el Demon Slime y Cthulhu, `simple_boss.gd`.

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
- Colores de las marcas en los mapas:
  - verde: plataforma one-way;
  - rojo o rosado: kill zone;
  - blanco: burn zone;
  - azul: transición al mapa siguiente;
  - morado: transición al mapa anterior;
  - amarillo: puerta interna.
- Las zonas que dependen de marcas visuales las coloca una persona en el editor, o pasa sus coordenadas. No inferir su posición por la forma o el color de una colisión.
- Pixel art: filtro nearest y resolución base 480x270 con escalado entero. Sprites a escala entera (1 o 2), sin escalas no enteras ni sprites estirados.
- Texto: lo viste el tema global `escenas/ui/tema_underkingdom.tres`, con Pixel Operator 8 y, para títulos, Jacquard 12 (en `fuentes/`).
  - Solo tamaños 8 o 16 (Jacquard: 21 o 42); otros deforman la letra.
  - Para cambiar el estilo se usan sus variaciones (`Titulo`, `Encabezado`, `TextoTenue`, `BotonMenu`…), no overrides.
  - Detalle en `docs/P37_MENUS_Y_TIPOGRAFIA.md`.

## Estructura

Ordenada en P72 (`docs/P72_ORGANIZACION_REPO.md`).

- `escenas/mapas/`: las ocho zonas (`tiles_<zona>.tscn` y su `_combate`), además de `prologo_prision/`, `fondos/` y la zona de pruebas.
  - Cada nivel tiene un nodo `SistemasMapa`, con MapBounds, spawns, escaleras, checkpoints y transiciones.
- `mapas_texto/`:
  - `macro/`: `zonas/`, los ASCII aún sin generar; `conexiones.txt`, `zonas.txt` y `sugerencias_exploracion.txt`;
  - los `tiles_<zona>.txt` ya generados;
  - `LEYENDA.md`: guía, colores y letras del constructor; su sección 8 explica cómo integrar un paquete de arte.
- `herramientas/`:
  - `constructor_mapas/`: `construir_mapa.tscn` genera la escena desde el `.txt`. Cada tileset está en `tilesets/<nombre>.gd`: hoy `mazmorra` (CC0), `cementerio`, `castillo`, `calabozo`, `minas` y `mazmorra_reina`, hechos sobre el atlas de `mazmorra` (`calabozo`, sobre el de `castillo`).
    - La colisión de cada pieza se deduce de la opacidad de sus esquinas, así que un tileset nuevo solo usa piezas macizas en los bloques.
  - `macro_mapa/`: `verificar_mundo.py`, `datos_atlas.py` y `macro_mapa.py`;
  - `sprites/`: `tira_ia_a_hoja.py` y el generador del Fire Knight;
  - `zona_pruebas/galeria.py`;
  - `sonido/sonidos.py`: procesa, integra y registra los efectos de sonido (P76).
- `archivo/` (`archivo/README.md`):
  - `tiles_v1/`: los niveles de antes, fuera de la ruta;
  - `mapas_viejos/`: los mapas hechos a mano;
  - `sin_uso/`, con `.gdignore`: lo que nada referencia.
- `assets/`:
  - `cinematica/`;
  - `sonidos/`: los efectos de sonido, con `catalogo.json` (fuente de verdad) y `ORIGEN.txt` (P76);
  - `personajes/`: el arte propio del protagonista, con sus fuentes `*_ia`;
  - `prision/`;
  - `terceros/<pack>/`: cada pack con su licencia y un `ORIGEN.txt`. Solo lo que se usa; un pack nuevo va aquí con su `ORIGEN.txt`.
- `sprites/` (monedas, poción, trampas), `fuentes/` y `dialogues/` (JSON de diálogos y lore).
- `escenas/`:
  - `enemigos/`, `jefes/`, `atuendos/`, `objetos/`, `items/`, `sistemas/` (one-way, kill zone, burn zone, climb zone, transición, spawn point), `ui/`;
  - `player.tscn` y `prisn.tscn`.
- `escenas/menu/`: menú principal y menú de pausa.
  - El menú de pausa es un autoload (`PauseMenu`, con `scripts/ui/pause_menu_*.gd`). Tiene pestañas de estadísticas, llaves, mejoras (`GameManager.UPGRADE_DEFINITIONS`) y equipo (P70).
  - "Nueva partida" llama a `GameManager.reset_for_new_game()` y crea un perfil en una de las 3 ranuras de `user://saves`.
  - Toda variable de progreso nueva se reinicia en `reset_for_new_game` y se guarda en `_make_save_data` / `_restore_game_state`. Si cambia el formato, se sube `SAVE_FORMAT_VERSION`.
- `scripts/`:
  - `player/player.gd`;
  - `combat/enemy_base.gd`, base de todo enemigo con IA;
  - `core/game_manager.gd`, el autoload `GameManager`;
  - `bosses/`, `ui/`, `fx/combat_fx.gd`, `transitions/`, `environment/` y `camera/`;
  - `audio/audio_manager.gd`, el autoload `Sonido`, y `audio/registro_sonidos.gd`, generado.
- `docs/`: una etapa por archivo, de P31 en adelante; la siguiente libre es P77. Es la fuente de verdad de lo decidido y lo pendiente, y las etapas nuevas siguen el mismo formato.
  - `docs/historial/` guarda las etapas de sistemas reemplazados, los changelogs y `FASE2_DECISIONES.md`.

## Combate (resumen)

- Con espada hay dos tajos que se alternan sin fin, uno por pulsación, al estilo de Hollow Knight: `attack` (descendente) y `attack 2` (ascendente).
  - Salen de una misma tira de 6 cuadros, y `ATTACK_PROFILES` en `player.gd` define sus ventanas de golpe.
  - Solo se guarda una pulsación: el siguiente tajo sale al acabar el anterior.
- Los golpes intermedios de una ráfaga usan `take_continuous_damage_from`, sin empuje ni invulnerabilidad. El último usa `take_damage_from`, que empuja.
- Tocar a un enemigo también hace daño: `contact_damage` en `enemy_base.gd` (0.25; jefes, 0.5), que el Player recibe con `take_contact_damage_from` (P44).
  - No cuenta si el enemigo ataca o está aturdido.
  - Tampoco si el Player se cubre, rueda o ataca.
- Los enemigos van en la capa de colisión 3 (valor 4, `collision_layer = 5`): la AttackHitbox del Player solo detecta esa capa.
- Las habilidades del Player se desbloquean con `GameManager.unlock_ability` y se consultan con `has_ability` (P35). Son rodar, las etapas del combo, el ataque aéreo, el parry, la Ultimate, el robo de vida, la adrenalina y el dash en el aire.
  - Solo bloquean en una partida empezada con "Nueva partida"; al abrir un mapa directo, el Player las tiene todas.
  - Una habilidad nueva se añade a `ABILITY_DEFINITIONS`.
  - Nada necesario para avanzar se vende en la tienda.
- Solo el primer tajo de una cadena empuja y aturde; los siguientes hacen daño sin cortar el ataque del enemigo, para que machacar no lo bloquee (P75).
- El tajo que conecta echa al Player hacia atrás, como en Hollow Knight (`hit_recoil_distance`, P75).
- Ráfaga (`combo_2`) acelera los dos tajos y Golpe final (`combo_3`) hace más fuerte el ascendente.
- Al conectar un golpe, `UnderkingdomCombatFX.hit_stop` y `shake()` de la cámara (solo mueve el `offset`) le dan peso. Sus ajustes están en la categoría "Impacto" del Player (P36).

## Validar cambios

- Arranque sin errores: `godot --headless --quit-after 120` desde la raíz del proyecto. Abre el menú principal, que es la escena principal.
- La cinemática inicial: `godot --headless res://escenas/cinematica/cinematica_inicial.tscn --quit-after 120`. El aviso de que quedó en uso `narracion_reina.mp3` al salir viene del cierre forzado, no de la escena.
- La prisión: `godot --headless res://escenas/mapas/prologo_prision/camara_sellado_alma.tscn --quit-after 120`.
- Una zona: `godot --headless res://escenas/mapas/tiles_<zona>_combate.tscn --quit-after 120`.
- La zona de pruebas: `godot --headless res://escenas/mapas/zona_pruebas_combate.tscn --quit-after 120`.
- Al tocar un script compartido (Player, enemigos, `GameManager`, jefes), se arrancan la zona de pruebas y las ocho `_combate`.
- Al tocar un ASCII, una conexión o un `tiles_<zona>.txt`: `python3 herramientas/macro_mapa/verificar_mundo.py`, con 0 errores. Después se regenera el Atlas con `datos_atlas.py`.
- Tras crear un script con `class_name` nuevo, se corre `godot --headless --import` para actualizar la caché de clases.
- `godot --check-only --script <archivo>` da un falso "Identifier not found: GameManager" en los scripts que usan el autoload: no sirve como prueba.
- Para probar lógica sin ventana: una escena temporal con un script que instancia lo necesario, simula entradas con `Input.parse_input_event` y hace `print`. Se borra al terminar.

## Forma de trabajo

- Un commit por cambio que funcione. No hacer push sin que se pida.
- **Notas de prueba (P74):** jugando, la tecla N (Modo dev) pausa el juego para señalar con el ratón y escribir una nota, que va a `notas_prueba/notas.md` (fuera de git), con su celda, su letra del `.txt` o su nodo de la `_combate` y una captura.
  - "Aplica las notas de prueba" quiere decir leer ese archivo y sus capturas, proponer los cambios por zona y, al aplicarlos, marcar cada nota con `- Hecha: <commit>`.
- Al editar un `.tscn`, avisar cuál, para que se recargue en el editor sin guardar encima.
- Siempre con static typing (`var speed: float = 200.0`, `func take_damage(amount: int) -> void:`).
