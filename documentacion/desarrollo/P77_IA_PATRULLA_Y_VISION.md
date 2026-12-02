# P77 - Enemigos: patrulla, visión y búsqueda

- Jugando, parecía que un enemigo que te veía ya no te soltaba nunca.
  - `_update_aggro` solo miraba la distancia: detectaba a 170-220 px en cualquier dirección, de espaldas y a través de suelos y paredes.
  - Solo soltaba si te alejabas más de `lose_aggro_range` (280-320 px; la pantalla mide 480) o 150-220 px en vertical. Dentro de ese radio te perseguía para siempre.
- Ahora el enemigo tiene que verte para atacar y, si te pierde, te busca un rato y vuelve a patrullar.
- Cambia `sistemas/combate/enemy_base.gd`, así que vale para todos los enemigos con IA. Los rangos de cada escena no se tocan.
- Sin guardado nuevo.

## 1. Estados

1. **Patrulla** (como antes): va y viene `patrol_distance` alrededor de su origen.
   - **Temblor arreglado (2026-12-01).** Ningún enemigo patrullaba de verdad: `return_to_origin` (5 px de tolerancia) lo devolvía al origen en cuanto se alejaba, la patrulla (40-70 px) lo volvía a sacar, y se giraba en cada cuadro, quieto en el sitio (301 giros en 5 s). Al ver al Player la persecución tenía prioridad y el temblor paraba. Ahora la vuelta al origen solo vale tras perseguir o buscar (`_returning_home`); al llegar, o si un muro o un borde no lo dejan, pasa a patrullar. Viene del código anterior a P77.
   - Un enemigo encerrado (muro o borde a los dos lados), o fuera de su tramo sin poder volver, se queda quieto en vez de girarse en cada cuadro.
   - Con esto los enemigos patrullan por primera vez su tramo entero: si alguno se va donde no debe, se le baja `patrol_distance` en su escena o en su instancia.
2. **Ataque** (la persecución de siempre, `_chase_target`). Solo empieza si te ve:
   - estás dentro de `detection_range` y `detection_vertical_range`;
   - estás delante de él, hacia donde mira. A la espalda solo te oye a `hearing_range` (48 px, en horizontal);
   - ningún terreno sólido tapa el rayo entre su cuerpo y el tuyo. Las one-way (capa 2) y otros personajes no tapan.
   - Un golpe (también uno que bloquea) lo pone en alerta y lo gira hacia ti, aunque no te viera.
   - Persiguiendo, te sigue viendo hasta `lose_aggro_range` y mientras no te tape un muro. Hay 0.35 s de margen (`SIGHT_GRACE_TIME`) para que no salte de estado por un instante tapado.
3. **Búsqueda** (`AIState.SEARCH`, nuevo): si te deja de ver (muro, otro piso, fuera de rango):
   - camina hasta donde te vio por última vez, como mucho `lose_sight_time` (2.5 s), a media velocidad entre patrulla y persecución;
   - se queda mirando allí `search_time` (1.2 s) y se gira una vez;
   - después vuelve a su origen (`_return_to_origin`) y retoma la patrulla.
   - Si te vuelve a ver mientras busca, vuelve a atacar.
4. **Otro nivel:** un enemigo de suelo no salta ni se baja de un borde, así que no alcanza al Player si está en otro nivel. Antes se quedaba plantado en el borde de una escalera mirándote subir (por el hueco no hay muro que tape la vista) y no te dejaba salir.
   - Si estás trepando o de pie en otro piso y tus pies quedan a más de `max_level_difference` (20 px) de los suyos, ni te detecta ni te persigue: suelta el aggro sin buscarte (sin "?") y vuelve a su patrulla.
   - Saltando se mantiene lo que había: saltar delante de él no lo despista y saltar desde otro piso no cuenta hasta aterrizar.
   - Al salir de la escalera a su piso te vuelve a ver y pelea normal.
   - Un escalón de una pieza (16 px) sigue contando como el mismo nivel.
   - Los voladores (`use_gravity = false`) no lo usan: te persiguen a cualquier piso. Los de suelo a distancia (la bestia infernal) tampoco te disparan a otro piso.

## 2. Ajustes

En la categoría "IA - Visión" del enemigo:

| Ajuste | Por defecto | Qué hace |
|---|---|---|
| `use_vision` | sí | Sin esto, el enemigo detecta y suelta solo por distancia, como antes de P77. |
| `require_line_of_sight` | sí | La vista no atraviesa el terreno sólido. |
| `vision_only_forward` | sí | Solo ve hacia donde mira. |
| `hearing_range` | 48 px | Distancia horizontal a la que te nota a la espalda. |
| `lose_sight_time` | 2.5 s | Lo que camina hacia el último sitio donde te vio. |
| `search_time` | 1.2 s | Lo que se queda mirando allí. |
| `show_alert_marks` | sí | El "!" y el "?" sobre la cabeza (sección 3). |
| `ignore_other_levels` | sí | Ignora al Player en otro nivel (estado 4). |
| `max_level_difference` | 20 px | Diferencia de altura de los pies a partir de la que es otro nivel. |

- Quedan fuera, con la lógica de distancia de siempre, los jefes (grupo `boss`: Rey, Capitán, Reina, Mauler, Guardián, Demon Slime, Cthulhu, arquero). Sus salas ya los encierran con el Player.
- El carcelero **sí** usa la visión. Al principio se dejó fuera como jefe, pero no tiene sala cerrada: está suelto en el piso de arriba del calabozo, junto a la escalera, y detectaba al Player de espaldas y a través de las paredes (2026-12-01).
  - Su música de pelea (`GameAudio.encounter_started`, P76/Francisco) sigue mientras busca al Player y solo se apaga cuando se rinde (`_on_audio_search`), para no cortarla y reempezarla cada vez que lo pierde. Por eso, al ver al Player se activa el aggro antes de acabar la búsqueda, y al perderlo se empieza a buscar antes de soltar el aggro.
- Los voladores (`fly_toward_target`) buscan también a la altura donde te vieron.
- La señal `aggro_changed` se emite igual que antes.

## 3. Avisos "!" y "?"

- `sistemas/combate/enemy_alert_mark.gd` (`UnderkingdomEnemyAlertMark`), un nodo `MarcaAlerta` que `enemy_base` crea justo encima de la barra de vida (10 px sobre el borde superior del dibujo, con `health_bar_offset_y`).
  - **"!"** ámbar al empezar el ataque (verte o recibir un golpe): sube 3 px y baja en 0.15 s, dura 0.8 s y se desvanece.
  - **"?"** gris claro mientras busca (señal nueva `search_changed`): parpadea y se desvanece al rendirse. Si te vuelve a ver, lo reemplaza el "!".
  - No sale en los jefes ni con `use_vision` o `show_alert_marks` desactivados, y se quita al morir.
- **Letra:** Pixel Operator 8 negrita a tamaño 8, la familia del tema, importada sin antialiasing, sin hinting y sin subpíxel.
  - El contorno es de 1 px del juego: la letra se dibuja desplazada en las 8 direcciones en color oscuro y encima la de color. `draw_string_outline` no sirve: lo traza a la resolución de la pantalla (2 px de pantalla con esquinas redondas).
  - Comprobado en capturas reales a 1440x810 (480x270 ×3): solo 3 colores (fondo, contorno, letra) y ningún bloque de 3x3 mezclado, así que cada píxel del juego es un bloque entero, como el texto del HUD.

## 4. Golpes que se pueden leer

Revisión de lo que podía sentirse injusto (2026-12-01). Se aplican tres cambios; los jefes (grupo `boss`) se quedan como estaban.

1. **Aviso mínimo** (`min_attack_windup`, 0.3 s, categoría "Ataque"). Varios enemigos hacían daño casi al empezar la animación, por debajo de lo que tarda una persona en reaccionar (~0.25 s): vanguardia 0.11 s, kolbo 0.14-0.17, guardia 0.19, reina 0.20.
   - Si la animación avisa menos, el enemigo se queda quieto en el primer cuadro del ataque lo que falte, sin hacer daño. Las animaciones no se tocan.
   - El aviso natural lo da `_natural_attack_windup`: el primer cuadro de daño (`attack_active_start_frame` o la primera de `attack_hit_windows`). La embestida (`lunge_enemy.gd`) usa `lunge_windup` y el proyectil (`ranged_demon.gd`), el cuadro en que suelta la bola.
   - Medido: vanguardia, kolbo y guardia pasan a 0.32 s; el esqueleto (0.5 s) no cambia; el cuervo (0.25) gana 0.05.
2. **Reacción tras el "!"** (`reaction_time`, 0.4 s). Antes atacaba en el mismo instante en que te veía, así que aparecer a su lado (al entrar en una sala o salir de una escalera) era un golpe seguro. Ahora te mira ese tiempo antes de moverse o atacar. Vale también si te ve de nuevo mientras te busca.
3. **El escudo solo para de frente.** El guardia y la reina (enemigo) se cubren al azar y paraban hasta 3 golpes vinieran de donde vinieran. Ahora un golpe por la espalda entra siempre, aunque tenga la guardia alzada (`_hit_from_front`). Un golpe sin origen cuenta como de frente.
4. **Giro lento** (`turn_delay`, 0.25 s). Persiguiendo se giraban hacia el Player en cada fotograma, así que nunca se le podía coger la espalda. Ahora, si el Player pasa detrás (rodando o saltando por encima), el enemigo se queda quieto ese tiempo antes de darse la vuelta, sin atacar. Justo encima o debajo (menos de 4 px) no cambia de lado. Al empezar cada persecución el contador se reinicia.
5. **Calabozo más suave.** Sus tres enemigos normales (rata, slime y murciélago grande, que solo salen allí) tenían armadura (`attack_ignores_hits`) y quitaban 0.75, un corazón entero sin espada, cuando el Player solo pega 0.25 y aún no puede rodar para cruzarlos.
   - Ahora quitan 0.5 y un golpe les corta el ataque. Mantienen `stun_immunity_time` (1 s) para que machacar no los deje sin atacar (P42).
   - Cambian sus escenas y, línea a línea, sus 10 instancias en la base `tiles_calabozo.tscn`, que guarda una copia de sus propiedades. No se regeneró la base: se perdía el ajuste a mano de la Escalera2. Desde P80 (2026-12-02) ese ajuste vive en la `_combate`, así que la base ya se puede regenerar: el constructor copia los valores nuevos de las escenas.

## 5. Prueba

- Prueba sin ventana con un esqueleto y `prisn.tscn` sobre un suelo, con y sin un muro (11 comprobaciones, todas bien):
  - detrás a 150 px no lo ve; delante a 150 px lo persigue; tras un muro no lo ve;
  - con aggro, si el Player se esconde tras un muro pasa a buscar, luego vuelve y acaba en su origen patrullando;
  - un golpe por la espalda le da aggro y lo gira; a 35 px a la espalda lo oye;
  - el Rey Caído lo detecta por distancia de espaldas y tras un muro, como antes.
- Prueba de los avisos (9 comprobaciones, todas bien): sin verlo no hay marca; al verlo sale el "!" y se va solo; al perderlo tras un muro sale el "?" y se quita al rendirse; un golpe por la espalda saca el "!"; el Rey Caído no muestra marca. (Entonces el carcelero tampoco la tenía; desde que usa la visión, sí.)
- Prueba de los niveles (9 comprobaciones, todas bien), con un piso alto y uno bajo sin nada que tape la vista entre ellos:
  - con el Player abajo no lo persigue; si baja mientras lo persigue, lo suelta sin buscarlo y vuelve a su sitio a patrullar;
  - trepando a la altura de su piso lo persigue, 40 px por debajo lo suelta y al salir de la escalera lo vuelve a ver;
  - saltando en su piso lo sigue persiguiendo; el ojo volador lo persigue aunque esté abajo.
- Prueba de los golpes (14 comprobaciones, todas bien): vanguardia, kolbo, guardia, esqueleto y cuervo esperan 0.42 s del "!" al ataque y avisan al menos 0.32 s (0.52 el esqueleto, que ya avisaba); el Rey Caído no recibe pausa; el guardia con 100 % de cubrirse para de frente y recibe por la espalda, también con la guardia alzada y con golpe continuo.
  - El cuervo falla a veces la primera embestida si el Player está muy cerca (a 40 px), con o sin estos cambios: es de cómo apunta la embestida, no de P77.
- Prueba del giro y el calabozo (4 comprobaciones, todas bien): el esqueleto tarda 0.27 s en girarse si el Player pasa a su espalda y el Rey Caído 0.02 s; en `tiles_calabozo_combate` los 10 enemigos tienen 0.5 de daño y sin armadura; un golpe le corta el ataque a la rata.
- Prueba del carcelero (7 comprobaciones, todas bien): no ve al Player por la espalda a 150 px ni tras un muro; de frente lo ve y suena la música de pelea; al perderlo busca y la música sigue; al volver a verlo no se corta; al rendirse se apaga.
- Prueba de la patrulla (2026-12-01): esqueleto, rata y vanguardia solos en un suelo pasan de 301 giros en 5 s a 1-2 y recorren su tramo entero (±45, ±40 y hasta 70 px); un esqueleto llevado a 150 px con la vuelta activa vuelve en 6 s (24 px/s) y luego patrulla ±45 px; uno en una plataforma de 24 px no se gira ninguna vez en 10 s.
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores.

## 6. Pendiente

- Probarlo jugando en la zona de pruebas (F6) y en las zonas, y ajustar `hearing_range`, `lose_sight_time`, `search_time`, `min_attack_windup` y `reaction_time`.
- Ajustar jugando `turn_delay` y ver si el calabozo queda demasiado fácil (se puede devolver la armadura a uno solo, o el daño a 0.75).
- Queda de la revisión, menor: varios enemigos pueden atacar a la vez, sin turnarse.
- Si a algún enemigo de suelo a distancia le conviene disparar a otro piso, se le pone `ignore_other_levels = false` en su escena.
- Si algún enemigo queda demasiado ciego (por ejemplo, uno que vigila un pasillo de espaldas), se ajusta en su escena: `vision_only_forward = false` o más `hearing_range`.
- Ver jugando si el "!" y el "?" se leen bien sobre los fondos de cada zona y con enemigos altos (el ogro, el minotauro).
