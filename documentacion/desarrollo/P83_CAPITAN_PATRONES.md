# P83 - El Capitán pelea por patrones

- Jugando (2026-12-04): el Capitán se hacía muy difícil y las plataformas de su sala no se alcanzaban.
  - Las plataformas estaban en la fila 82, 5 piezas (80 px) sobre el suelo. El salto con espada sube unos 64 px: solo se llegaba con la Agilidad, que es opcional.
  - Los golpes daban casi sin aviso. `attack` golpea en el cuadro 2 (0.18 s) y, en fases 2 y 3, la animación se aceleraba ×1.3 y ×1.5. A los jefes no les llega el `min_attack_windup` de P77.
  - El daño era alto para 4 corazones: 0.75 y 1.0 por golpe; el Ultimate, 1.5 e invulnerable de principio a fin.
  - Se cubría al azar (30 %, parando el golpe entero) y tenía una inmunidad anti spam. Machacar no servía, y no había otra cosa que aprender: el ataque salía con `pick_random`.
- Ahora pelea al estilo de Hollow Knight, con una dificultad como la de Hornet 1. Cada movimiento:
  - avisa: se queda en la pose, brilla una estrella sobre su cabeza y parpadea (sección 7);
  - golpea;
  - deja una ventana de castigo, en la que no ataca ni hace daño de contacto.
- Elige el movimiento por la distancia y por si el Player está en una plataforma. Cada fase añade movimientos y cadenas, no velocidad.
- Todo está en `personajes/jefes/captain_boss.gd`. Los valores son `@export` de categorías "Capitán - …" y se afinan en el inspector de `capitan.tscn`.

## 1. La sala, con dos alturas

- Plataformas one-way bajas en la fila 84 (x 28-32 y x 47-51), 3 piezas sobre el suelo.
- Una central en la fila 81 (x 35-43), 3 piezas sobre las bajas, con huecos de 2 piezas entre ellas.
- Sirven para esquivar el barrido del Ultimate y para que el Picado tenga sentido.
- La base se regeneró sin tocar Terreno ni los nodos.

## 2. Movimientos

Solo usan las animaciones que ya tenía el sprite (Wind Hashashin).

| Movimiento | Fases | Cuándo | Aviso | Daño | Castigo |
|---|---|---|---|---|---|
| Tajo (`attack`) | 1-3 | cerca; lo lanza al tenerlo a tiro | 0.40 s | 0.5 | 0.6 s |
| Tajo doble (`attack` y luego `attack2`) | 2-3 | en lugar del tajo suelto | 0.40 s y 0.30 s | 0.5 + 0.5 | 0.6 s |
| Embestida (`attack rapido`) | 1-3 | lejos o a media distancia | 0.50 s, agachado | 0.5 | 0.8 s, de espaldas |
| Picado (`jump`, `fall`) | 1-3 | Player arriba o a media distancia | 0.35 s flotando en lo alto | 0.75 | 0.7 s |
| Rodada y contra (`roll`, `attack`) | 2-3 | cerca o a media distancia | 0.30 s y 0.30 s | 0.5 | 0.6 s |
| Guardia (`defense`) | 2-3 | tras 3 golpes seguidos del Player | tinte azul 0.8 s | contra de 0.5 (golpea a los 0.64 s) | 0.4 s si no la golpean |
| Ultimate "barrido de la tumba" | 3 | cada 4-5 movimientos | 1.0 s parpadeando en rojo | 1.0 | 1.2 s |

- **Embestida:** cruza la sala a 320 px/s, atravesando al Player, y se para 56 px después de donde estaba él. Se castiga por la espalda.
- **Picado:**
  - salta hasta flotar 88 px sobre el suelo del Player (más bajo si el techo no deja) y cae en vertical;
  - si no cabe, sube a la plataforma andando y saltando, como en P38;
  - atraviesa al Player al caer, para no quedarse de pie en su cabeza.
- **Rodada:** pasa a través del Player (invulnerable el 82 % de la rodada), se gira y lanza el tajo.
- **Guardia:**
  - se cubre tras `guard_hits_to_trigger` golpes en `guard_hit_window` (1.6 s), solo estando libre;
  - golpearla no hace daño y la contesta al momento con el ataque rápido, con su destello; golpea a los 0.64 s y se puede parrar;
  - enfriamiento de 4 s;
  - sustituye al bloqueo al azar y a la inmunidad anti spam.
- **Ultimate:**
  - la caja es una franja a ras de suelo de 240 × 40 px, centrada en él (`ultimate_band_size` y `ultimate_band_offset`);
  - un Player en una plataforma baja queda 8 px por encima y no lo toca, aunque el jefe esté justo debajo;
  - solo es invulnerable durante el aviso;
  - el parry lo para sin aturdirlo.

## 3. Fases

- **F1** (100-66 %): Tajo, Embestida y Picado, de uno en uno.
- **F2** (66-33 %):
  - ruge 1 s, invulnerable, al entrar;
  - se suman la Rodada y la Guardia, y el Tajo pasa a doble;
  - un 40 % de los movimientos encadena otro sin castigo entre los dos.
- **F3** (< 33 %):
  - ruge al entrar;
  - se suma el Ultimate (el primero llega tras un movimiento);
  - cadenas de hasta 3 movimientos (60 %);
  - avisos un 15 % más cortos (nunca menos de 0.30 s) y castigos un 20 % más cortos.
- No repite tres veces seguidas el mismo movimiento.

## 4. Lo que lo frena

- **Super armadura:** los golpes del Player no lo interrumpen ni lo empujan (`_resists_stun`). Así no se le puede encadenar.
- **Aturdimiento:**
  - cada 3.0 de daño (`stagger_damage`, 6 tajos) queda aturdido 1.2 s, vulnerable;
  - si estaba a media cadena o a media Ultimate, la corta.
- **Parry:** corta cualquier ataque menos el Ultimate, como antes.
- **Contacto:** sigue siendo de 0.5, salvo durante su castigo, aturdido, rugiendo, en la Guardia y rodando.

## 5. Otros cambios

- `capitan.tscn`: `detection_range` pasa de 260 a 520 px y `lose_aggro_range` de 420 a 560 px.
  - La sala mide 496 px. Antes, si el Player no se acercaba, el Capitán se quedaba quieto en su rincón.
- **Si se atasca** (`stall_time`, 2.5 s sin poder empezar nada) se recoloca: baja de la one-way, salta hacia el Player o rueda.
- **De pie sobre el Player**, o con el Player de pie en su cabeza, se separan:
  - con el Player encima, rueda para quitárselo;
  - encima del Player, lo atraviesa y cae a su lado.

  El paso a través se suelta cuando ya no se solapan.
- **La IA anterior** pasa a `personajes/jefes/duel_boss.gd` (`UnderkingdomDuelBoss`, sin cambios). La Reina (`queen_boss.gd`) hereda de ella y pelea como antes.
- **De P38 se conservan:** subir a la plataforma del Player, bajar de una one-way, el tajo vertical contra el Player en la escalera y caer al morir en el aire.

## 6. Pruebas

Escenas temporales sin ventana, ya borradas:

- **Saltos:** el Player con espada sube del suelo a la fila 84 (48 px) y de ella a la central (96 px).
- **Pelea de 150 s,** con el Player quieto en el suelo cerca, a media distancia, lejos y en las tres plataformas, y las fases forzadas. Repetida 6 veces:
  - cada fase solo saca sus movimientos;
  - todos los avisos duran al menos 0.28 s (los 0.30 s, con el redondeo a cuadros); el Ultimate, 0.98 s;
  - el daño va en múltiplos de 0.25: con espada, 0.5 por golpe y 1.0 el Ultimate;
  - el Ultimate da al Player del suelo y nunca al de la plataforma baja;
  - no pasan más de 5 s sin un movimiento (el Ultimate entero con su castigo).
- **Picado contra el Player quieto:** acierta 8 de 8 y no se queda en su cabeza.
- **Guardia y daño: 17 de 17.**
  - Fase 1: el golpe quita vida sin `take hit` ni guardia, y 3.0 de daño lo aturden.
  - Fases 2 y 3: entra en fase 2 rugiendo e invulnerable, se cubre tras varios golpes, la guardia para el golpe y contraataca con el ataque rápido.
  - Ultimate: es invulnerable en el aviso y vulnerable en el barrido.
  - Muerte: muere, la ceremonia y la sala terminan y el jefe se libera.
- **Arranque:** el juego, la zona de pruebas, las ocho `_combate` y `mundo_1`, sin errores nuevos.

## 7. Alcance y destello (2026-12-05)

Jugando: el alcance era muy amplio (en cuanto el Player se acercaba para atacar, ya le quitaba vida) y costaba ver cuándo iba a atacar.

- **Alcance:** las cajas de golpe pasaban mucho del dibujo. Se miden de centro a centro, contando el cuerpo del Player; su espada llega a 54 px.

  | Golpe | Antes | Ahora | Cuadros activos |
  |---|---|---|---|
  | Tajo (`attack`) | ~92 px | 60 px | 2-5 |
  | Segundo tajo (`attack2`) | ~100 px | 50 px, un giro corto delante y detrás | 3-6 → 2-4 |
  | Ataque rápido | ~110 px | 62 px | 4-14 → 7-11 |

  - El arte de `attack2` apenas pasa de 20 px delante del cuerpo en sus cuadros 3-6, y el del ataque rápido solo llega lejos en los cuadros 7-11.
  - `capitan.tscn`: `attack_range` pasa de 70 a 46. Empieza el tajo con el Player a 52 px o menos (antes, a 76); `attack_hitbox_size` y `attack_hitbox_offset`, como el tajo.
  - Las cajas son `@export` de la categoría "Capitán - Alcance".
- **Destello al empezar cada aviso** (`_announce_attack`):
  - una estrella de cuatro puntas brilla sobre su cabeza (`graficos/efectos/destello_aviso.png`, de `herramientas/efectos/generar_destello.py`; `UnderkingdomCombatFX.attack_glint`);
  - el sprite se enciende en blanco 0.14 s;
  - suena `jefe_aviso`, un "shing" metálico sintetizado en `audio/herramientas/generar_audio.py`.
  - **Colores:** dorado en lo que se esquiva o se para; rojo y más grave en el Ultimate, que no se para.
  - **Cuándo sale:** en cada tajo, contra y contraataque, al agacharse para la Embestida y al quedarse flotando antes del Picado. La Rodada no daña y no lo lleva: avisa el tajo que la sigue.
  - El parpadeo del aviso se aclara (colores por encima de 1): el tinte de antes apenas se veía sobre su arte beige.
  - Se ajusta en "Capitán - Avisos" (`glint_*`, `tell_flash_*`) y se apaga con `glint_enabled`.
- **Prueba sin ventana** en la sala del cementerio:
  - alcances medidos con la caja de cada golpe: tajo 60, segundo tajo 50, rápido 62 y la espada del Player 54;
  - con el Player quieto, los tajos empiezan entre 29 y 50 px;
  - un destello por movimiento y el fogonazo llega a 2.5;
  - arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores.

## 8. Pendiente

- Jugarlo a mano (`TASK.md`, "Por jugar"):
  - si los avisos se leen;
  - si las ventanas de castigo bastan;
  - cuántos intentos cuesta;
  - si la vida (12) se hace larga sin el bloqueo al azar.
- Escuchar `jefe_aviso` (probador de sonidos, M). Es sintetizado; si no convence, una toma de ElevenLabs iría a `herramientas/sonido/sonidos.json` (P78).
- Si el destello funciona, llevarlo a los demás jefes (`simple_boss.gd`, `duel_boss.gd`).
- Si funciona, la misma estructura (aviso, golpe, castigo y selección por situación) puede llevarse a `simple_boss.gd`.
- El Rey Caído ya tiene esa estructura, más sencilla, en su propio script (`king_boss.gd`, P84), con el destello.
