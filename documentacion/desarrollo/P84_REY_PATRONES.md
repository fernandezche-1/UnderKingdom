# P84 - El Rey Caído pelea por patrones

- Pedido (2026-12-05): que el jefe del castillo siga la lógica del Capitán de P83, pero más sencillo, por ser el primer jefe de verdad (el carcelero es un minijefe).
- Antes usaba `simple_boss.gd`, con el mismo problema que tenía el Capitán:
  - elegía al azar (`pick_random`) entre tres ataques de 0.5, 0.75 y 1.0;
  - golpeaba en el cuadro 2 de 4 a 8 fps: unos 0.25 s de aviso, sin destello;
  - en la fase 2 iba ×1.25 más rápido.
- Ahora pelea como el Capitán (aviso, golpe y castigo, y elige por la situación), con la dificultad de un primer jefe, como el Falso Caballero de Hollow Knight:
  - tres movimientos y dos fases;
  - avisos de 0.6-0.7 s y castigos de 1.0-1.2 s;
  - todo quita 0.5.
- **Con qué llega el Player** (P46, sección 10): la espada (E1), el ataque aéreo y el parry. Sin Rodar, que es el premio del Rey.
  - Todo se esquiva andando o saltando.
  - Lo dorado se para con el parry, que lo deja aturdido más tiempo: es la lección del jefe.
- **Se pelea solo en el suelo.** Las dos plataformas de la sala (fila 58) quedan 5 piezas (80 px) sobre el suelo y con la espada se salta unos 64 px: no se alcanzan, igual que pasaba en la sala del Capitán. Ningún movimiento obliga a subir y no se tocó ninguna colisión; se quedan de decorado.
- Todo está en `personajes/jefes/king_boss.gd` (`UnderkingdomKingBoss`). Los valores son `@export` de categorías "Rey - …" y se afinan en el inspector de `rey_caido.tscn`.

## 1. Movimientos

Solo usan las animaciones que ya tenía el sprite (`rey_medieval_2`); `attack2` (el giro) solo da la pose de agachado.

| Movimiento | Fases | Cuándo | Aviso | Daño | Castigo | Cómo se esquiva |
|---|---|---|---|---|---|---|
| Tajo (`attack`) | 1-2 | cerca; lo lanza al tenerlo a tiro | 0.60 s con la espada en alto (cuadro 0), destello dorado | 0.5 | 1.0 s | alejarse o parry |
| Estocada (`attack3`) | 1-2 | a media distancia o lejos | 0.70 s echado atrás con la espada apuntando a su espalda (cuadro 1), destello dorado | 0.5 | 1.1 s, de espaldas | saltarla o parry |
| Salto aplastante (`jump`, `fall`) | 2 | a media distancia o lejos | 0.60 s agachado (`attack2`, cuadro 0), destello rojo | 0.5 al caer y 0.5 cada onda | 1.2 s | apartarse de donde cae y saltar la onda |

- **Comparado con el Capitán:**

  | | Capitán | Rey |
  |---|---|---|
  | Movimientos | 7 | 3 |
  | Fases | 3 | 2 |
  | Avisos | 0.30-0.50 s | 0.60-0.70 s |
  | Castigos | 0.6-0.8 s | 1.0-1.2 s |
  | Daño | 0.5 a 1.0 | 0.5 |
  | Contacto | 0.5 | 0.25 |
  | Cadenas | hasta 3 | Tajo y Estocada, en fase 2 |

- **Tajo:** empieza con el Player a 48 px o menos (`attack_range` 44 y el margen de 4). Golpea en el cuadro 2.
- **Estocada:**
  - cruza a 240 px/s, sostiene el cuadro 3 (agachado, con la espada por delante a ras de suelo) y se para 48 px después de donde estaba el Player;
  - su caja es baja (22 px), así que con los 64 px de salto se pasa por encima;
  - no hace daño de contacto, atraviesa al Player y se queda de espaldas, donde se le castiga;
  - la dirección se fija al empezar el aviso: si el Player se pasa a su espalda mientras avisa, la Estocada no sale y empieza el castigo.
- **Salto aplastante:**
  - salta 96 px hacia donde está el Player al despegar (más bajo si el techo no deja; si no hay sitio, la Estocada);
  - al caer: la explosión `explosion_suelo`, el temblor de cámara y una caja de 72 × 40 px en el sitio;
  - salen dos ondas de choque a ras de suelo (`sistemas/proyectiles/onda_choque.tscn`), una a cada lado, a 200 px/s y durante 160 px, que se paran en paredes y bordes;
  - es rojo: la caída y las ondas salen del suelo y no del Rey, así que el parry no lo aturde (la guardia y el parry bloquean el golpe).

## 2. Fases

- **F1** (100-50 %): Tajo y Estocada, de uno en uno, siempre con castigo.
- **F2** (< 50 %):
  - ruge 1 s, invulnerable y parpadeando en rojo, con un temblor de cámara;
  - se suma el Salto aplastante;
  - un 25 % de las veces la Estocada sigue al Tajo sin castigo entre los dos.
- Los avisos y la velocidad no cambian entre fases.
- Elige por la distancia (cerca < 90 px, media < 170 px). No repite tres veces seguidas el mismo movimiento.
- Si va a por el Tajo y el Player se aleja, a los 1.5 s elige otra cosa.

## 3. Lo que lo frena

- **Super armadura:** los golpes del Player no lo interrumpen ni lo empujan, como al Capitán.
- **Aturdimiento:** cada 2.5 de daño (5 tajos) queda aturdido 1.4 s (`take hit`) y corta la cadena.
- **Parry, la lección del jefe:** corta el Tajo y la Estocada y lo deja aturdido 1.6 s (`parry_stun_time`), más que el aturdimiento normal. Es la forma más rápida de ganarle.
- **Contacto:** 0.25. No daña por contacto en su castigo, aturdido, rugiendo ni en sus movimientos (avisos, Estocada y Salto).
- **Uno sobre el otro:** si el Player se queda en su cabeza o él cae encima del Player, se atraviesan y se suelta cuando ya no se tocan.
- **Vida:** 10, como antes; se ajusta jugando.
- **No cambia:** la sala (`SalaRey`, con `boss_arena`, Rodar de premio, `boss_title` y `boss_subtitle`), la ceremonia de muerte, la trampilla y la reja de `[H2]`.

## 4. Piezas nuevas

- **La onda de choque:**
  - `sistemas/proyectiles/onda_choque.tscn` y `onda_choque.gd` (`UnderkingdomShockwave`): un Area2D que corre a ras de suelo, daña al Player una vez y se deshace con un poco de polvo;
  - se lanza con `setup(lado, velocidad, recorrido, daño)` antes de añadirla;
  - su hoja, `graficos/efectos/onda_choque.png` (4 cuadros de 32 × 20 que se repiten), sale de `herramientas/efectos/generar_onda.py`, en el estilo del polvo del Player: una cresta de polvo de unos 11 px con piedrecitas que saltan.
- **Galería (P71):** el cuarto "REY CAÍDO", en el piso H, a la izquierda de la casa segura (columnas 11-40). Es una sala de jefe como la del Mauler, sin premio (en la zona de pruebas ya se tiene Rodar). Se añadió en `herramientas/zona_pruebas/galeria.py`; el `.txt` solo cambia en ese cuarto y la base se regeneró.
- `rey_caido.tscn` cambia el script a `king_boss.gd`, quita `attack_profiles` y `blast_*` y baja `attack_range` de 60 a 44. También lo usa el castillo de v1 (`mapas/tng/historicos/tiles_v1/`), que no se arregla; arranca sin errores.

## 5. Pruebas

Escenas temporales sin ventana, ya borradas. En la sala del trono del castillo, con el Player con espada y sin Rodar (las habilidades de llegada, P82): 41 comprobaciones bien.

- **Pelea libre de 150 s,** con el Player quieto a seis distancias en cada fase:
  - la fase 1 saca el Tajo (18) y la Estocada (12), y nunca el Salto;
  - la fase 2 ruge, invulnerable, y saca el Tajo (15), el Salto (9) y la Estocada (9);
  - los avisos más cortos: Tajo 0.60 s, Estocada 0.70 s y Salto 0.60 s;
  - todo el daño va en múltiplos de 0.25: 0.5 de los golpes y 0.25 del contacto;
  - la mayor pausa entre dos movimientos es de 3.9 s (andar hacia el Player y el castigo).
- **Estocada:** quieto quita 0.5; saltándola a tiempo, nada; y el paso a través se suelta al separarse.
- **Salto:** cae donde estaba el Player al despegar (a 2 px) y salen dos ondas. Quedarse donde cae quita 0.5. A 120 px, la caída no le da y la onda quita 0.5; saltándola, nada.
- **Parry:** para el Tajo y la Estocada sin daño y aturde al Rey 1.60 s; en el Salto no lo aturde.
- **Aturdimiento:** con 2.0 de daño todavía no; con 2.5, sí; dura entre 1.0 y 1.6 s, y los golpes le quitan vida sin cortar nada.
- **Muerte:** la ceremonia termina, la sala queda vencida, cae la reliquia de Rodar y se abre la trampilla del trono.
- **Galería:** el cuarto se cierra al entrar, sale el Rey, pelea, ruge en la fase 2 y el Salto cabe bajo su techo.
- **Capturas** con la ventana: el aviso del Tajo y de la Estocada (estrella dorada), la Estocada baja, el aviso del Salto (estrella roja), el Rey en el aire, la caída con las dos ondas y el rugido en rojo.
- **Arranque:** el juego, la zona de pruebas, las ocho `_combate` y el castillo de v1, sin errores nuevos.

## 6. Pendiente

- Jugarlo a mano (`TASK.md`, "Por jugar"):
  - si los avisos se leen;
  - si la Estocada se salta con comodidad;
  - si las ondas se ven sobre el suelo del trono;
  - cuántos intentos cuesta (la meta, de 1 a 3);
  - si la vida (10) se hace larga.
- Si se quiere que las plataformas sirvan, bajarlas a 3 piezas como en el cementerio (regenerar la base del castillo): es una colisión de una zona ya jugada, así que se pregunta antes.
- Si la estructura funciona en los dos jefes, extraer de `captain_boss.gd` y `king_boss.gd` una base común para llevarla a `simple_boss.gd` (P83, sección 8).
