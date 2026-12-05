# P85 - El Caballero de la Reina (el arquero) pelea por patrones

- Pedido (2026-12-05): que el jefe de las minas, el elfo arquero, pelee como los anteriores (el Capitán de P83 y el Rey de P84), al estilo de Hollow Knight y con fases.
- Antes usaba `w2_archer_boss.gd`:
  - disparaba sin aviso que se leyera: la flecha salía en el cuadro 8, con la animación acelerada ×1.3, ×1.5 y ×1.8 según la fase, y volvía a disparar a los 0.9, 0.6 y 0.4 s;
  - entre disparos huía corriendo de espaldas y rodaba en cuanto el Player se acercaba, así que no había ventana para pegarle, solo perseguirlo;
  - la flecha quitaba más cuanto más lejos iba (de 0.5 a 0.75), la lluvia caía sin marca y el Ultimate eran tres flechas.
- Ahora pelea por patrones (aviso, golpe y castigo; elige por la situación). Cada fase suma movimientos y cadenas, no velocidad. La dificultad queda cerca de la del Capitán, un poco por encima en la fase 3: es el cuarto jefe.
- **Con qué llega el Player** (P46, sección 10, fila Minas): la espada (E1, o E2 o E3), Rodar, la Ráfaga, el parry y el ataque aéreo. La Agilidad es opcional y nada la pide.
  - Lo dorado se para con el parry. A la Patada la deja aturdida 1.5 s: es la lección del jefe, acercarse en su castigo y castigar su respuesta.
  - A las flechas el parry las para sin aturdirlo, porque salen de lejos.
  - Lo rojo (la Lluvia y el Rayo) hay que esquivarlo; la guardia lo bloquea.
- **La sala** no cambia (`tiles_mineria.txt`, x 4-34, suelo en la fila 87). Las plataformas laterales (fila 83) quedan a 64 px y el salto con espada sube 68 px: se alcanzan, y la central (fila 79) desde ellas. No se tocó ninguna colisión.
- Todo está en `personajes/jefes/archer_boss.gd` (`UnderkingdomArcherBoss`). Los valores son `@export` de categorías "Caballero - …" y se afinan en el inspector de `caballero_reina.tscn`.

## 1. Movimientos

Usan las tiras de la hoja del Leaf Ranger. Cuatro se añadieron a `enemis.tscn`: `patada` (fila 7, que no se usaba), `disparo` (fila 11), `lluvia` (fila 12) y `rayo` (fila 13). Las tres últimas ya iban dentro de `attack inicial` y `ultimate`, pero así no dependen de rangos de cuadros y apoyan los pies a la altura de `idle`.

| Movimiento | Fases | Cuándo | Aviso | Daño | Castigo | Cómo se esquiva |
|---|---|---|---|---|---|---|
| Disparo (`disparo`) | 1-3 | a media distancia o lejos, o con el Player en una plataforma | 0.55 s con la cuerda tensa (cuadro 7), destello dorado | 0.5 | 1.1 s | saltar la flecha, cubrirse, parry (no lo aturde) o ponerse a su espalda |
| Patada de hojas (`patada`) | 1-3 | cerca (empieza a 46 px) | 0.45 s con el arco girando (cuadro 1), destello dorado | 0.5 | 0.9 s | alejarse o parry, que lo aturde 1.5 s |
| Huida (`roll`) | 1-3 | cerca, o tras la Patada en una cadena | — (no daña) | — | sigue un Disparo con 0.45 s de aviso | aprovechar ese Disparo |
| Lluvia (`lluvia`) | 2-3 | a media distancia o lejos, o con el Player en una plataforma | 0.6 s apuntando arriba, rojo; después, 0.6 s de marcas en el suelo | 0.5 | 1.1 s, mientras caen | salir de las marcas: entre las columnas hay hueco |
| Muro de raíces (`defense`) | 2-3 | tras 3 tajos en 1.6 s | tinte verde 0.8 s | contesta con la Patada (dorada, 0.35 s de aviso) | 0.4 s si nadie lo golpea | dejar de pegar o pegarle por la espalda |
| Rayo de la hoja (`rayo`) | 3 | cada 4-5 movimientos | 1.0 s cargando, rojo; invulnerable | 1.0 | 1.3 s | saltarlo, ponerse a su espalda, subir a una plataforma o cubrirse |

- **Castigo:** cuenta el resto de la animación más la pausa (`recovery_*`). No ataca ni daña por contacto.
- **Avisos:** la tira avanza hasta la pose y se queda en ella hasta acabar el aviso (llega al 80 %). Al empezar, la estrella sobre la cabeza, el fogonazo blanco y `jefe_aviso`, como el Capitán y el Rey; mientras dura, parpadea dorado o rojo.
- **Disparo:** apunta al centro del cuerpo del Player al acabar el aviso, a 300 px/s, con daño fijo de 0.5 (se quitó el daño por distancia).
  - Con el Player a su espalda al acabar el aviso, no dispara y empieza el castigo.
  - La flecha choca con las plataformas: desde abajo, una plataforma tapa.
- **Patada:** la caja va donde el remolino de hojas, de 2 a 38 px delante del cuerpo (cuadros 4-7). La dirección se fija al empezar: pasarse a su espalda la hace fallar.
- **Huida:** rueda alejándose a 240 px/s, o a través del Player si no le queda sitio detrás. Es invulnerable la primera mitad, se enfría 3 s y siempre la sigue un Disparo. Sustituye a la huida corriendo de antes.
- **Lluvia:**
  - lanza columnas centradas en el Player, separadas 96 px: 3 en la fase 2 y 5 en la 3;
  - cada columna busca el suelo bajo ella (o la plataforma) y se acorta si el techo está cerca;
  - una columna mide 40 px de ancho, así que entre dos quedan 56 px libres;
  - cada una avisa con una raya roja que late en el suelo, una estrella roja y polvo que cae del techo;
  - después caen las flechas del propio paquete (fila 7 de su hoja de efectos), que dañan una vez a quien esté dentro mientras cruzan.
- **Muro de raíces:** la Guardia del Capitán con el arte de las raíces. Solo para lo que llega de frente: por la espalda entra el daño. Se enfría 4 s.
- **Rayo:**
  - una franja de 12 px, a 28 px sobre sus pies (la altura del rayo del dibujo), desde su cuerpo hasta la pared;
  - daña los 0.15 s del cuadro grueso;
  - se salta pulsando entre 0.35 y 0.15 s antes de que salga (con 0.22 s, la ventana era de 0.15 s y se acortó);
  - el dibujo del elfo solo llega a 144 px: el resto lo pinta la pieza nueva del rayo (sección 4).

## 2. Fases

- **F1** (100-66 %): Disparo, Patada y Huida, de uno en uno, siempre con castigo.
- **F2** (66-33 %):
  - ruge 1 s, invulnerable y parpadeando en rojo, con un temblor de cámara;
  - se suman la Lluvia y el Muro;
  - un 35 % de las veces encadena otro movimiento sin castigo: la Huida tras la Patada (y el Disparo tras ella) o la Lluvia tras el Disparo.
- **F3** (< 33 %):
  - ruge;
  - se suma el Rayo (el primero, tras un movimiento);
  - la Lluvia pasa a 5 columnas;
  - cadenas de hasta 2 (50 %): también Disparo tras Disparo (0.4 s de aviso) y Disparo tras la Lluvia;
  - avisos un 15 % más cortos (nunca menos de 0.35 s) y castigos un 20 % más cortos.
- Elige por la distancia (cerca < 70 px, media < 200 px) y por si el Player está en una plataforma (24 px por encima de sus pies o más): entonces, Disparo o Lluvia.
- No repite tres veces seguidas el mismo. Si va a por la Patada y el Player se aleja, a los 1.2 s dispara.

## 3. Lo que lo frena

- **Súper armadura:** los golpes del Player no lo interrumpen ni lo empujan. Ya no se cubre al azar (`defense_enabled = false`): el Muro lo sustituye.
- **Aturdimiento:** cada 3.0 de daño (6 tajos) queda aturdido 1.2 s (`damage`). Corta la cadena y el Rayo; tras un Rayo cortado, el siguiente tarda dos movimientos.
- **Parry:** para la Patada y la contra del Muro y lo deja aturdido 1.5 s (`parry_stun_time`). Las flechas, la Lluvia y el Rayo no lo aturden.
- **Contacto:** baja de 0.5 a 0.25, como el Rey. No daña por contacto en su castigo, aturdido, rugiendo ni durante sus movimientos.
- **Uno sobre el otro:** se atraviesan y se suelta cuando ya no se tocan, como el Rey.
- **Vida:** 12, como antes; se ajusta jugando.
- **No cambia:** la sala (`SalaCaballero`, con la llave `minas_caballero`, el Golpe final de premio, `boss_title` y `boss_subtitle`) ni la ceremonia de muerte.

## 4. Piezas nuevas

- **`sistemas/proyectiles/lluvia_flechas.gd` (`UnderkingdomArrowRain`):** una columna de la lluvia, con su aviso en el suelo.
  - Se crea con `new()`, se llama a `setup(aviso, daño, alto)` y se pone con el origen en el suelo, en el centro de la columna.
  - Dibuja la fila 7 de `projectiles_and_effects_256x128_SpriteSheet.png` a 12 fps y daña una vez mientras caen las flechas (cuadros 1-9).
  - El daño sale de su posición: el parry no aturde a nadie.
- **`sistemas/proyectiles/rayo_hoja.gd` (`UnderkingdomLeafBeam`):** alarga el rayo del elfo hasta la pared.
  - Usa tramos de 256 px de la fila 8 de la misma hoja y pasa sus 4 cuadros a la vez que los del elfo.
  - Solo dibuja; el daño lo hace el jefe.
- **Animaciones en `enemis.tscn`:** `patada`, `disparo`, `lluvia` y `rayo`, con regiones de 136 de alto desde la fila de la rejilla de 128, para que los pies queden donde los de `idle`. `attack inicial` y `ultimate` siguen ahí para los mapas viejos.
- **`caballero_reina.tscn`:** cambia el script a `archer_boss.gd`, `contact_damage` a 0.25 y quita los `defense_*`.
  - Las exportaciones nuevas no se llaman como las de `w2_archer_boss.gd` (por ejemplo, `rain_column_spacing`, `huida_speed`): al cambiar el script en la escena heredada, Godot conserva los valores de las propiedades del script anterior que se llaman igual. Pasaba con `rain_spacing` (44 en lugar de 96) y con la invulnerabilidad de la rodada.
- **`w2_archer_boss.gd`** se queda: lo usan `enemis.tscn` y, con él, `primer_boss_mundo_1.tscn` (mapas viejos). Las minas de v1 (`tiles_v1/tiles_mineria_combate.tscn`) usa `caballero_reina.tscn` y pelea ya con el nuevo; los dos arrancan sin errores y no se arreglan.
- **Galería (P71):** el cuarto "CABALLERO DE LA REINA" abre el piso I, debajo del H, al que se baja por la escalera de la columna 4.
  - Es una sala de jefe sin premio ni llave, con las medidas de la de las minas: 31 piezas de la puerta a la pared y las mismas plataformas.
  - Se añadió en `herramientas/zona_pruebas/galeria.py` (`ROWS` pasa de 177 a 196). El `.txt` solo cambia en el piso I y en el hueco de la escalera, y la base se regeneró.

## 5. Pruebas

Escenas temporales sin ventana, ya borradas. En la `SalaCaballero` de las minas, con el Player con espada y las habilidades de llegada (P82: parry, ataque aéreo, Rodar y Ráfaga): 37 comprobaciones bien en la pasada completa y 22 de 22 en la última de los movimientos.

- **Pelea libre de 96 s por fase**, con el Player quieto en el suelo a cinco distancias y en las tres plataformas:
  - F1 saca el Disparo (47), la Patada (7) y la Huida (2);
  - F2 ruge, invulnerable, y suma la Lluvia (28 veces);
  - F3 ruge y suma el Rayo (11);
  - cada fase saca solo sus movimientos;
  - avisos mínimos: Disparo 0.47 s (el que sigue a la Huida) y 0.37 s en la fase 3 (en cadena), Patada 0.47 s (0.38 s en la 3), Lluvia 0.60 s (0.52 s) y Rayo 0.85 s;
  - todo el daño en múltiplos de 0.25: 0.5 las flechas, la Patada y la Lluvia, y 1.0 el Rayo;
  - la mayor pausa entre dos movimientos es de 3.1 s.
- **Disparo:** quieto quita 0.5; saltando la flecha, cubriéndose o haciendo parry, nada, y no lo aturde.
- **Patada:** quieto quita 0.5; con parry, nada, y queda aturdido 1.50 s.
- **Lluvia de la fase 3:** salen 5 columnas a 96 px. Quieto quita 0.5; pasándose al hueco tras ver las marcas, nada; en la plataforma, la columna cae sobre ella y quita 0.5.
- **Rayo:** quieto en el suelo quita 1.0; en la plataforma lateral, a su espalda o saltándolo, nada. La ventana del salto se midió pulsando cada 0.05 s.
- **Plataforma lateral:** el salto con espada sube 68.3 px y se queda en ella (está a 64).
- **Muro:** sale tras 3 tajos; para el golpe de frente y contesta con la Patada; por la espalda entra el daño.
- **Aturdimiento:** con 2.5 de daño todavía no; con 3.0, sí.
- **Muerte:** la ceremonia termina, la sala queda vencida, cae la llave del Caballero y se da el Golpe final.
- **Galería:** el cuarto del piso I se cierra al entrar, sale el Caballero y pelea (Disparo, Lluvia y Rayo); la Lluvia y el Rayo caben bajo su techo.
- **Capturas** con la ventana: los avisos del Disparo, la Patada (estrella dorada), la Lluvia (roja) y el Rayo; las marcas de la Lluvia y las flechas cayendo; el Rayo hasta la pared; el Muro de raíces y el rugido.
  - Las capturas sacaron un hueco de 1 px entre el rayo del elfo y la pieza nueva cuando mira a la izquierda. El sprite va 1 px desviado del cuerpo; ahora la pieza empieza donde acaba el cuadro.
- **Arranque:** el juego, la zona de pruebas, las ocho `_combate`, `primer_boss_mundo_1.tscn` y el v1 de las minas, sin errores nuevos.

## 6. Pendiente

- Jugarlo a mano (`TASK.md`, "Por jugar"):
  - si los avisos se leen, sobre todo el de la Lluvia;
  - si los huecos de la Lluvia se ven a tiempo;
  - si el Rayo se salta con comodidad (la ventana es de unos 0.2 s; si cuesta, bajar `rayo_active_time` o `rayo_height`);
  - si la Huida y el Disparo que la sigue no se hacen pesados;
  - cuántos intentos cuesta;
  - si la vida (12) se hace larga.
- Escuchar `jefe_lluvia` y `jefe_ultimate` con el probador (M), ahora que suenan en otros momentos.
- Con tres jefes por patrones en scripts propios (`captain_boss.gd`, `king_boss.gd`, `archer_boss.gd`) se repite mucho: avisos, tinte, `_strike`, aturdimiento, rugido y paso a través. Cuando se hayan jugado, extraer una base común (P84, sección 6).
