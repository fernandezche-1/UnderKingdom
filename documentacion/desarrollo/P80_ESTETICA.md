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

1. **Hecho (sección 8).** **Partículas de ambiente por zona.** Que cada profundidad tenga su aire:
   - polvo flotando en el calabozo;
   - niebla baja y hojas en el cementerio;
   - gotas que caen del techo en las minas;
   - brasas que suben en profundidades e infierno.

   Cabe en `map_ambience.gd` como un ajuste más, o como una pieza aparte del estilo de `clima_nieve.tscn`. Va con píxeles enteros, sin escalas.
2. **Hecho (sección 9).** **Fondos con parallax en el calabozo y el infierno.** Son las dos zonas sin parallax; las otras seis lo tienen. Pide elegir arte (P73: ficha, galería, cabecera).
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

## 8. Partículas de ambiente (punto 1 de la sección 7)

- Cada zona tiene su aire:
  - polvo que flota en el calabozo;
  - niebla baja y hojas en el exterior del cementerio, y polvo más tenue en la cripta;
  - gotas que caen del techo en las minas;
  - brasas que suben en las profundidades y el infierno.
- Castillo y mazmorra se quedan sin partículas, y la ruina sigue con su nieve (P73).
- Sin guardado nuevo y sin tocar colisiones, bases generadas, cámara ni Player.

### La pieza (`sistemas/entorno/particulas_ambiente.tscn`)

- Script `sistemas/entorno/ambient_particles.gd` (`UnderkingdomAmbientParticles`), en un `Node2D` con `z_index` 4, como la nieve.
- Sigue las reglas de la nieve de la ruina (`snow_area.gd`):
  - sin arte de ningún pack y sin `CPUParticles2D`: cada partícula es un cuadrado de 1 o 2 px del juego dibujado con `draw_rect` en una posición entera;
  - no se pinta sobre la roca de `Terreno` ni dentro de un líquido.
- **No se coloca en rectángulos.** Cubre el mapa entero y solo simula la ventana de la cámara (lo visible más 32 px):
  - nace dentro de la ventana y renace al salir de ella;
  - si la cámara salta (al cargar o al reaparecer), lo reparte todo de nuevo, ya avanzado.
- `area_tiles` (celdas del mapa) la limita a un rectángulo. Lo usa la galería; en las zonas va vacío.
- **Deduce de las capas del constructor dónde nace cada tipo.** Las lee una vez al cargar y las guarda como meta de `Terreno`, para que las piezas del mismo mapa las compartan:
  - `Terreno`: la roca, y de ahí los techos (celda abierta con roca encima) y los suelos (celda abierta con roca debajo);
  - `Plataformas`: donde se posan las hojas y salpican las gotas;
  - `Fondo`: una celda abierta sin pared de fondo es exterior (se ve el parallax). `only_sky` deja la pieza solo en el exterior y `avoid_sky`, solo fuera de él;
  - `Liquidos`: la superficie de la lava (12, 8), que es la de `UnderkingdomMapAmbience.LAVA_SURFACE`, y la del agua (0, 11).
- Tipos (`kind`):

  | Tipo | Nace | Se mueve | Se acaba |
  |---|---|---|---|
  | `DUST`, polvo | en cualquier celda abierta de la ventana | deriva lenta con vaivén; se enciende y se apaga; las motas de 2 px brillan | a los 6-10 s, o al tocar roca |
  | `FOG`, niebla | en un tramo de suelo visible | jirones de 48-96 x 12-20 px que se deslizan a 3-6 px/s apoyados en el suelo | a los 10-16 s (aparece y se va en 2 s), o al salir de su tramo |
  | `LEAVES`, hojas | arriba de la ventana | caen a 10-18 px/s con vaivén y giran (cuatro formas de 2-3 px, dos tonos) | se posan en el suelo o en una plataforma 1-2 s y se apagan |
  | `DRIPS`, gotas | en un techo visible, cada 0.1-1.6 s por gota | cuelgan 0.5-0.9 s (de 1 a 2 px) y caen con gravedad, estirándose a 1x2 y 1x3 | al tocar suelo, plataforma o agua: salpicadura de 3-4 píxeles (uno más en el agua) que saltan y caen |
  | `EMBERS`, brasas | sobre la lava visible y, una parte (`free_ratio`), en el aire de la mitad de abajo de la ventana | suben a 15-34 px/s con vaivén; pasan de amarillo a naranja, rojo y oscuro, y parpadean | a los 2-4 s, o al tocar roca |

- **La niebla** se dibuja con una textura propia por jirón:
  - tres lóbulos que salen del suelo, tramados con Bayer 4x4, más llenos abajo y en dos tonos (núcleo y borde a media opacidad);
  - cuatro variantes por tamaño, guardadas en caché;
  - se recorta al tramo de suelo, así nunca se pinta sobre una pared. Sin escalas.
- **Luz:**
  - el polvo va con sombreado: la oscuridad del mapa lo apaga y solo se ve bien junto a las antorchas y la luz del Player, como polvo en un haz de luz. Se eligió con capturas;
  - niebla, hojas y gotas van sin sombreado (`unshaded`);
  - las brasas, sin sombreado y con mezcla aditiva (`additive`).

### En las zonas (nodo `Clima` de cada `_combate`)

| `_combate` | Nodo | Tipo | A la vez | Notas |
|---|---|---|---|---|
| `tiles_calabozo_combate.tscn` | `Polvo` | polvo | 45 | |
| `tiles_cementerio_combate.tscn` | `Niebla` | niebla | 12 jirones | `only_sky`, gris azulado al 32 % |
| | `Hojas` | hojas | 25 | `only_sky`, marrón y oliva, viento de 6 px/s al este |
| | `PolvoCripta` | polvo | 25 | `avoid_sky`, más tenue |
| `tiles_mineria_combate.tscn` | `Gotas` | gotas | 16 | azul pálido |
| `tiles_profundidades_combate.tscn` | `Brasas` | brasas | 50 | |
| `tiles_infierno_combate.tscn` | `Brasas` | brasas | 70 | más rápidas y la mitad en el aire (`free_ratio` 0.5) |

- Para ajustar la densidad se cambia `amount` del nodo en la `_combate`. Si una pieza estorba en las peleas, se pasa detrás (`z_index` -2), como se dijo para la nieve.

### Galería

- Piso H nuevo (filas 157-176), al que se baja por la derecha del G (columna 141), con su checkpoint.
- Lleva el cuarto "PARTÍCULAS DE AMBIENTE": de derecha a izquierda, polvo, niebla y hojas, gotas sobre un charco de agua y brasas sobre un foso de lava con un puente de una vía.
- Cada tramo está limitado con `area_tiles` y separado por pilares de 3 de alto.
- `galeria.py` lo genera, y se regeneró `zona_pruebas.tscn` con el constructor.

### Pruebas

- Prueba sin ventana con 785 comprobaciones bien:
  - el cuarto de la galería y las cinco `_combate`, con una cámara propia en tres sitios de cada pieza (techos, lava, exterior, cripta), durante 300 frames;
  - ninguna partícula en roca, en líquido ni fuera de la ventana o de su `area_tiles`;
  - hojas y niebla solo en el exterior y el polvo de la cripta solo fuera de él;
  - la base de cada jirón apoya en el suelo y no sale de su tramo;
  - las brasas suben, las gotas caen y salpican y las hojas se posan;
  - lejos de la cámara, las piezas de la galería no tienen nada vivo.
- Capturas con el Movie Maker en el calabozo junto a las antorchas, el exterior y la cripta del cementerio, las minas, las profundidades, el infierno y el cuarto de la galería.
  - La niebla de la primera versión (jirones de 6-10 px de alto, una elipse) se leía como grava: se pasó a lóbulos más altos.
  - Las hojas eran naranjas y se confundían con brasas: se oscurecieron.
- Arrancan sin errores el juego, la zona de pruebas y las ocho `_combate`.
  - El aviso "4 ObjectDB instances leaked" con "2 resources still in use" del cementerio, las minas y las profundidades ya salía antes (es el sonido de `GameAudio` al forzar el cierre).
- Falta jugarlas a mano. Mirar:
  - la densidad;
  - si estorban en las peleas;
  - si el polvo se ve bien solo junto a las luces;
  - las gotas, que en las capturas apenas se ven.

## 9. Parallax del calabozo y el infierno (punto 2 de la sección 7)

- Las dos zonas tenían pared en todo el mapa. Arte elegido el 2026-12-02 con maquetas (la ficha va en P73, en cada zona):
  - **calabozo:** la sala del castillo gótico de la Legacy (Gothic Castle, CC0), teñida al gris azulado de la pared;
  - **infierno:** la calavera con cuernos de la tierra baldía de la Legacy (Junk Wastelands, CC0), teñida a los rojos de la carne. El de lava no se repite: ya sale en las profundidades.
- Sin cambios en el constructor, en las colisiones ni en las `_combate`. Solo cambian la cabecera de cada `.txt` (`fondo_sala` y `parallax`) y la capa `Fondo` de las bases regeneradas.

### Las imágenes (`herramientas/constructor_mapas/fondos_parallax.py`)

- Arma las cuatro imágenes desde las piezas del pack, copiadas sin cambios. Da lo mismo cada vez que se corre. Origen, en `graficos/terceros/gothicvania/ORIGEN.txt`.
- Todas miden 270 px de alto, lo de la pantalla: el constructor las deja quietas en vertical, así lo de dentro sale siempre a la misma altura de la pantalla, en cualquier sala.
- Van a x1, sin escalas.
- Solo cambian los colores, uno por uno: los dos packs tienen paletas cortas (9 y 8 colores), así que no queda ningún tono intermedio.

| Imagen | Qué es | Velocidad |
|---|---|---|
| `castillo_gotico/fondo.png` (480x270) | escalera con araña, ventana, gárgola, ventana y muro con faroles en una tira que se repite cada pantalla. Más oscura que la pared; las luces de ventanas y faroles quedan cálidas, como las antorchas | 0.15 |
| `tierra_baldia/cielo.png` (144x270) | el cielo con lunas, de granate arriba a un resplandor rojo abajo | 0.02 |
| `tierra_baldia/picos.png` (336x270) | la banda de picos | 0.08 |
| `tierra_baldia/calavera.png` (480x270) | la calavera en el centro y la mata de la derecha partida entre los dos bordes. Se repite cada 480 px, así que siempre hay una calavera en pantalla. Ojos y boca, en brasa | 0.15 |

### Dónde se ve

- **Calabozo:**
  - en la galería de los presos (`ninguno 20 20 62 26`) y en la sala larga (`ninguno 25 36 60 45`);
  - quedan pilares de pared (`fondo_sala: calabozo`) donde algo cuelga de ella: las antorchas, las dos rejas de celda de la galería y la escalera del conducto;
  - la sala larga empieza en la columna 25, junto a la escalera de la bajada, para que el corte quede pegado a la pared y no en el aire.
- **Infierno:**
  - en la sima de las ánimas (`ninguno 1 4 33 60`), la caverna del vuelo (`ninguno 2 77 45 106`) y el trono de Cthulhu (`ninguno 45 96 102 116`), donde la calavera queda detrás del jefe;
  - quedan con carne el pie de la escalera 22 y el pozo de la escalera 4;
  - los ojos `r` flotan en el vacío. Se probó un trozo de carne alrededor de cada uno, pegado a su pared, pero en las capturas se veía como un cuadrado oscuro en el cielo;
  - el corte en el aire queda solo en las bocas de los pasillos (el paso de las cadenas y la antesala, en la columna 34).
- Las partículas no cambian: el polvo del calabozo y las brasas del infierno no usan `only_sky` ni `avoid_sky`.

### La Escalera2 del calabozo

- Regenerar la base del calabozo perdía el `ignore_normal_terrain_while_climbing` de la Escalera2, que se había puesto a mano en `v4-2`. Ahora está en `tiles_calabozo_combate.tscn`, como propiedad heredada.
- Se comparó la base guardada con una regenerada desde el mismo `.txt`, nodo a nodo y celda a celda: la Escalera2 era lo único distinto.

### Pruebas

- Prueba sin ventana con 5359 comprobaciones bien:
  - las capas de parallax de cada base: textura, velocidad, repetición y 270 de alto;
  - la capa `Fondo`, vacía en cada celda de las salas abiertas y con pared en los pilares y fuera de ellas;
  - la Escalera2 de la `_combate` con el valor a `true`.
- Volcadas antes y después de regenerar, `Terreno`, `Plataformas`, `Liquidos` y `Decorado` son iguales celda a celda en las dos bases, igual que los demás nodos: solo cambian `Fondo` y los `Parallax`.
- `verificar_mundo.py`, con 0 errores.
- Capturas con una escena temporal en las dos salas del calabozo y en las tres del infierno.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las dos `_combate`.
- La galería no lleva cuarto de parallax: un `Parallax2D` dentro de una muestra taparía la galería (P73, cementerio).
- Falta verlo en movimiento: que los cortes no se noten al pasar y que la calavera no distraiga en las peleas del trono.
