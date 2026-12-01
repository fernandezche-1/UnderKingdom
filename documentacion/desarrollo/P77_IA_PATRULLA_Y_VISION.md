# P77 - Enemigos: patrulla, visión y búsqueda

- Jugando, parecía que un enemigo que te veía ya no te soltaba nunca.
  - `_update_aggro` solo miraba la distancia: detectaba a 170-220 px en cualquier dirección, de espaldas y a través de suelos y paredes.
  - Solo soltaba si te alejabas más de `lose_aggro_range` (280-320 px; la pantalla mide 480) o 150-220 px en vertical. Dentro de ese radio te perseguía para siempre.
- Ahora el enemigo tiene que verte para atacar y, si te pierde, te busca un rato y vuelve a patrullar.
- Cambia `sistemas/combate/enemy_base.gd`, así que vale para todos los enemigos con IA. Los rangos de cada escena no se tocan.
- Sin guardado nuevo.

## 1. Estados

1. **Patrulla** (como antes): va y viene `patrol_distance` alrededor de su origen.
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

- Quedan fuera, con la lógica de distancia de siempre, los jefes (grupo `boss`: Rey, Capitán, Reina, Mauler, Guardián, Demon Slime, Cthulhu, arquero) y el carcelero (`jailer_key_drop.gd` pone `use_vision = false`). Sus salas ya los encierran con el Player.
- Los voladores (`fly_toward_target`) buscan también a la altura donde te vieron.
- La señal `aggro_changed` se emite igual que antes.

## 3. Avisos "!" y "?"

- `sistemas/combate/enemy_alert_mark.gd` (`UnderkingdomEnemyAlertMark`), un nodo `MarcaAlerta` que `enemy_base` crea justo encima de la barra de vida (10 px sobre el borde superior del dibujo, con `health_bar_offset_y`).
  - **"!"** ámbar al empezar el ataque (verte o recibir un golpe): sube 3 px y baja en 0.15 s, dura 0.8 s y se desvanece.
  - **"?"** gris claro mientras busca (señal nueva `search_changed`): parpadea y se desvanece al rendirse. Si te vuelve a ver, lo reemplaza el "!".
  - No sale en los jefes, el carcelero ni con `use_vision` o `show_alert_marks` desactivados, y se quita al morir.
- **Letra:** Pixel Operator 8 negrita a tamaño 8, la familia del tema, importada sin antialiasing, sin hinting y sin subpíxel.
  - El contorno es de 1 px del juego: la letra se dibuja desplazada en las 8 direcciones en color oscuro y encima la de color. `draw_string_outline` no sirve: lo traza a la resolución de la pantalla (2 px de pantalla con esquinas redondas).
  - Comprobado en capturas reales a 1440x810 (480x270 ×3): solo 3 colores (fondo, contorno, letra) y ningún bloque de 3x3 mezclado, así que cada píxel del juego es un bloque entero, como el texto del HUD.

## 4. Prueba

- Prueba sin ventana con un esqueleto y `prisn.tscn` sobre un suelo, con y sin un muro (11 comprobaciones, todas bien):
  - detrás a 150 px no lo ve; delante a 150 px lo persigue; tras un muro no lo ve;
  - con aggro, si el Player se esconde tras un muro pasa a buscar, luego vuelve y acaba en su origen patrullando;
  - un golpe por la espalda le da aggro y lo gira; a 35 px a la espalda lo oye;
  - el Rey Caído lo detecta por distancia de espaldas y tras un muro, como antes.
- Prueba de los avisos (9 comprobaciones, todas bien): sin verlo no hay marca; al verlo sale el "!" y se va solo; al perderlo tras un muro sale el "?" y se quita al rendirse; un golpe por la espalda saca el "!"; el Rey Caído no muestra marca y el carcelero no la tiene.
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores.

## 5. Pendiente

- Probarlo jugando en la zona de pruebas (F6) y en las zonas, y ajustar `hearing_range`, `lose_sight_time` y `search_time`.
- Si algún enemigo queda demasiado ciego (por ejemplo, uno que vigila un pasillo de espaldas), se ajusta en su escena: `vision_only_forward = false` o más `hearing_range`.
- Ver jugando si el "!" y el "?" se leen bien sobre los fondos de cada zona y con enemigos altos (el ogro, el minotauro).
