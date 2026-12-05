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
3. **Hecho (sección 10).** **Muerte de los jefes con ceremonia:**
   - cámara lenta;
   - destello blanco;
   - explosiones escalonadas;
   - un silencio antes del botín.

   Y una entrada con el nombre del jefe en grande al cerrarse la sala. `boss_arena.gd` ya espera `boss_intro_delay` (1.2 s) antes de soltar al jefe y el título de zona sirve de modelo.
4. **Hecho (sección 11).** **Monedas que saltan y van al Player** al morir un enemigo o romper algo, con un contador de monedas que sube número a número en el HUD.
5. **Hecho (sección 12).** **Checkpoints que se encienden:** una luz que crece, chispas (`sparkle_burst`) y quizá un sonido de la lista de P78. Hoy solo flota el texto "PUNTO DE CONTROL".
6. **Hecho (sección 13).** **Lava y agua animadas con un shader:** ondas en la superficie, un brillo que late y reflejos sencillos en el agua.
7. **Hecho (sección 14).** **Arco del tajo:** si la tira de ataque no lo trae dibujado, una media luna de 2 o 3 cuadros y chispas en la dirección del golpe cuando conecta.
8. **Hecho (sección 15).** **Detalles finales:**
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

## 10. Entrada y muerte de los jefes (punto 3 de la sección 7)

- Va en las diez salas con `BossArena` (`sistemas/combate/boss_arena.gd`). El carcelero, que no tiene sala, se queda como estaba (decidido el 2026-12-02).
- Sin guardado nuevo y sin tocar colisiones, bases generadas, cámara ni el código del Player.

### El nombre al cerrarse la sala

- `boss_title` y `boss_subtitle` (exports nuevos de la sala). Si `boss_title` está vacío, sale `boss_message` en el `UI/Aviso`, como antes: las salas históricas no cambian.
- Lo saca `UnderkingdomZoneTitle.show_boss(escena, nombre, epíteto)` (`interfaces/hud/zone_title.gd`), el mismo cartel que el título de zona:
  - el nombre en `Titulo` (Jacquard 42) a 64 px de arriba, con la línea que se abre y el rombo;
  - el epíteto debajo, a 128 px, en el `Label` del tema (Pixel Operator 8, crema con sombra);
  - sale a los 0.3 s de cerrarse la sala, entra en 0.7 s, se queda 2.2 s y se va en 0.9 s. El jefe aparece con su nube a los 1.2 s (`boss_intro_delay`), con el nombre aún en pantalla.
- Si el título de la zona sigue en pantalla (una sala junto a la entrada), se retira en 0.2 s (`dismiss()`): los dos títulos grandes se montaban.
- Los tweens del cartel ignoran `Engine.time_scale`; el título de zona tampoco se frena ya con el hitstop.
- `setup(nombre, grande, epíteto, tiempos)` admite tiempos propios; el título de zona sigue con los de la sección 5.
- Medidos en Jacquard 42, el más largo ("Bestia Infernal Mayor") ocupa 358 px de los 480.

| `_combate` | Sala | Nombre | Epíteto |
|---|---|---|---|
| castillo | `SalaRey` | El Rey Caído | Señor del trono vacío |
| cementerio | `SalaCapitan` | El Capitán | Guardián de la última tumba |
| minería | `SalaCaballero` | Caballero de la Reina | Espada de las galerías |
| minería | `SalaMauler` | Crystal Mauler | Bestia de la gruta de cristal |
| mazmorra | `SalaReina` | La Reina | Señora de la mazmorra |
| ruina | `SalaGuardian` | Guardián de Hielo | Centinela de la ruina helada |
| profundidades | `SalaLago` | Diablillo Mayor | Custodio del altar del lago |
| profundidades | `SalaSantuario` | Bestia Infernal Mayor | Custodio del altar del santuario |
| profundidades | `SalaDemonSlime` | Demon Slime | Lo que hierve bajo el abismo |
| infierno | `SalaCthulhu` | Cthulhu | El que sueña en el fondo |

Los epítetos son una propuesta: se cambian en la sala de cada `_combate`.

### La muerte (`sistemas/efectos/boss_ceremony.gd`)

- `UnderkingdomBossCeremony.play(jefe, al_terminar)`. La arranca la sala al recibir `died` del jefe (`death_ceremony`, activo por defecto), y la sala ya no se abre con `death_finished`: se abre cuando la ceremonia llama a `_complete`, que no cambia (`jefe_victoria`, música de la zona, puertas, `victory_message`, llave y reliquia).
- Cuelga de la escena: si el mapa se recarga a medias, desaparece. Sus tiempos son reales (temporizadores y tweens que ignoran `Engine.time_scale`) y se paran con el menú de pausa.
- Mientras dura, el Player tiene `cinematic_invulnerable`, para que un proyectil que quede en el aire no lo mate antes del botín; al terminar vuelve a su valor.

| Momento (s reales desde `died`) | Qué |
|---|---|
| 0 | Cámara lenta con `UnderkingdomCombatFX.hit_stop(1.1, 0.25)`. `died` llega antes que el hitstop del golpe final del Player, que es más corto y se ignora. |
| 0 | Destello blanco: `CanvasLayer` 85 (bajo el fundido, 90) con un `ColorRect` blanco al 80 % que se apaga en 0.3 s. |
| 0 | Temblor de 5 px durante 0.6 s (`shake` de la cámara). |
| 0 | La música se funde a silencio: `GameAudio.hush_music(true)`. El ambiente sigue. |
| 0.15 a 1.23 | 7 explosiones pequeñas, una cada 0.18 s, en puntos al azar del cuerpo del jefe (su `CollisionShape2D`, 4 px hacia dentro), cada una con un temblor de 2 px y `ultimate_explosion` a −14 dB con el tono al azar. |
| Mientras siga muriendo | Si la animación de muerte no ha acabado (la cámara lenta la alarga), salen más cada 0.32 s, hasta 12. |
| Al acabar las explosiones y `death_finished` | Explosión grande en el centro, destello al 45 % y temblor de 6 px. |
| + 1.2 s | Silencio. Después, `_complete` de la sala y la música de la zona. |

- La espera total hasta el botín fue de 3.5 s (Cthulhu), 3.6 s (Mauler), 4.0 s (Caballero) y 4.8 s (Capitán, cuya animación de muerte es la más lenta).
- Los valores están en categorías del nodo ("Cámara lenta", "Destello", "Explosiones", "Temblor", "Silencio").

### Las explosiones (`herramientas/efectos/generar_explosion.py`)

- Mismo estilo que el polvo, del que toma el tramado Bayer 4x4: una bola de lóbulos que se abre deprisa y frena, con el calor de blanco a amarillo, naranja y rojo del centro al borde y con el tiempo, luz arriba a la izquierda y humo granate que sube y se deshace por el centro, sin semitransparencias.
- `graficos/efectos/explosion_jefe.png` (8 cuadros de 32x32, 16 fps) y `explosion_jefe_grande.png` (9 de 64x64, 14 fps), en `SPRITE_FX` como `explosion_jefe` y `explosion_jefe_grande`.
- Van sin sombreado: la oscuridad de la zona no las apaga. Con la cámara lenta, las primeras se ven a cámara lenta también.
- `play_sprite` devuelve ahora el sprite que crea (antes nada), para poder ponerle el material.

### Sonido

- `GameAudio.hush_music(activo)` (`audio/administrador.gd`): mientras está activo, `_refresh_music` pide la pista vacía y el fundido de siempre (1.15 s, ignora la escala de tiempo) la lleva a silencio. Cambiar de mapa lo quita. Anotado en `SISTEMA_AUDIO.md`.

### Galería

- La `SalaMauler` del piso B lleva su nombre y su epíteto y su cartel lo explica (`galeria.py`; se regeneró `zona_pruebas_galeria.tscn`). Con F6 el encuentro vuelve a empezar.

### Pruebas

- Prueba sin ventana, con una escena temporal que pone al Player en el `Activador` y mata al jefe con `die()`: 23 comprobaciones bien en la sala de la galería y en el Mauler y el Caballero de las minas, el Capitán del cementerio y Cthulhu del infierno:
  - sale el nombre con su epíteto, el aviso viejo no, y el título de zona se retira;
  - el jefe aparece;
  - al morir: `time_scale` a 0.25, la capa del destello, la música en silencio y el Player protegido;
  - a 1 s, cinco explosiones o más y ni botín ni sala completada;
  - al terminar: siete o más pequeñas y una grande, sala completada, reliquia (y llave en el Caballero), `time_scale` a 1, la música de la zona, el Player sin protección y la ceremonia borrada.
- Capturas con el Movie Maker en el Mauler de las minas: el nombre y el epíteto, el destello, las explosiones y "HAS VENCIDO".
  - En la primera, el título de "Las Minas", aún en pantalla, se montaba con el del jefe: de ahí `dismiss()`.
- Arrancan sin errores el juego, la zona de pruebas y las ocho `_combate`. Los avisos "ObjectDB instances leaked" y "resources still in use" ya salían antes del cambio (el sonido de `GameAudio` al forzar el cierre).
- Falta jugarla a mano:
  - si el nombre se lee sobre cada fondo y si tapa la pelea al empezar;
  - si la espera hasta el botín se hace larga;
  - el volumen de las explosiones;
  - los epítetos.

## 11. Monedas que saltan y van al Player (punto 4 de la sección 7)

- Al morir un enemigo o romperse un rompible, sus monedas saltan de su cuerpo, rebotan en el suelo y van solas al Player cuando está cerca. Las de un cofre salen como antes y también van a él.
- Las monedas colocadas en el mapa (`$` del constructor) se quedan quietas: algunas son un reto (las dos sobre el foso de pinchos de cada secreto del dash).
- Sin guardado nuevo y sin tocar colisiones, bases generadas, cámara ni el código del Player.

### La moneda (`objetos/recogibles/collectible_pickup.gd`)

- `UnderkingdomCollectiblePickup.spawn_coin_burst(padre, origen, cantidad)` crea las monedas en el centro de quien las suelta y les da su salto (`configure_burst`). Con varias, las reparte a los dos lados.
- **Salto** (grupo "Salto (P80)"): sale a 120-175 px/s hacia arriba y hasta 70 px/s de lado, con gravedad de 560 px/s². Rebota en el suelo conservando el 40 % y se posa por debajo de 45 px/s.
  - No usa física de Godot: cada paso lanza rayos desde el centro de la moneda contra la capa 1 (lo macizo) y, al caer, desde su borde de abajo contra la capa 2 (las plataformas de una vía), que solo la paran desde arriba.
  - Los rayos se saltan los `CharacterBody2D`: enemigos y Player también están en la capa 1, y una moneda se quedaba en la cabeza del enemigo que moría y flotaba al borrarse este.
  - La posición se redondea a píxeles enteros.
  - Puede caer por una cornisa o a un pozo, como el resto del botín. Si sigue en el aire a los 4 s (un foso sin fondo), se borra.
- **Imán** (grupo "Imán (P80)", `magnet`): a los 0.5 s de aparecer, si el Player está a 112 px o menos y la moneda ve su centro o su cabeza sin roca en medio, va hacia él acelerando (1100 px/s², hasta 300 px/s) y se recoge al llegar. No atraviesa paredes: una moneda caída al otro lado de un muro espera a que el Player se acerque.
- **Sonido:** cada moneda recogida en menos de 0.6 s tras la anterior suena un 4 % más aguda, hasta ocho seguidas.

### Quién las suelta

| Quién | Cuántas | Dónde se cambia |
|---|---|---|
| Enemigo (`enemy_base.gd`) | 1 | `coin_drop_count`, categoría "Botín" del enemigo. Salen al emitir `died`, diferidas (puede morir desde la señal de un área) |
| Jefe (grupo `boss`) | ninguna | tienen su botín (llave, reliquia) y la ceremonia de la sección 10 |
| Rompible (`breakable_object.gd`) | `coin_drop_count`, como antes | con `coin_drop_offsets` salen quietas donde digan, como antes |
| Cofre (`chest_interactable.gd`) | `coin_count`, como antes | mismo salto que antes; al posarse, imán |

- **Economía (propuesta):** en la ruta hay unos 190 enemigos, así que una vuelta entera da unas 190 monedas más, además de las de cofres y suelo. La tienda cuesta 103 en total (vida máxima 10; robo de vida 8, 16 y 24; Ultimate 10, 15 y 20) y nada de ella hace falta para avanzar (P35). Los enemigos reaparecen al volver al mapa, así que se pueden juntar monedas. Si sobran, se baja `coin_drop_count` a 0 en los enemigos débiles o se suben los precios.

### El contador (`interfaces/hud/player_hud.gd`)

- Al ganar monedas, el número sube de una en una: una cada 0.06 s, o más deprisa si son muchas, para no tardar más de 0.8 s (los 100 del Modo dev suben en 0.8 s). Cada número nuevo destella en amarillo y el icono salta un píxel.
- Al cargar la partida y al gastar en la tienda, cambia de golpe.
- Va con el tiempo real: la cámara lenta de los jefes no lo frena.
- Ajustes en el grupo "Monedas (P80)" del HUD.

### Pruebas

- Prueba sin ventana con una escena temporal que mata enemigos de suelo con 3 monedas cada uno (6 por mapa) en el cementerio, las minas, la mazmorra, el infierno y la zona de pruebas, con el Player lejos y luego encima:
  - salen 3 monedas por enemigo, se posan apoyadas en el suelo (a 5 px de su centro) y en píxel entero;
  - con el Player cerca van a él y se recogen, y el contador pasa por cada número;
  - una moneda colocada en el mapa no se mueve con el Player a 40 px;
  - gastar baja el número de golpe y 40 monedas suben en menos de 1 s.
  - Las que no se recogieron habían caído por una cornisa o a un pozo (en las minas, el pozo de 3 piezas junto al Kolbo8) o quedaban tras una pared: lo esperado.
- Rompible y cofre de la zona de pruebas, 10 comprobaciones bien: la `LosaGolpeFinal` de la galería suelta sus 2 monedas con salto y van al Player; las del cofre caen donde antes, esperan sin el Player cerca y van a él cuando se acerca.
- **Tinte:** capturas de las ocho zonas en su entrada, antes y después.
- **Menús:** prueba sin ventana con 23 comprobaciones bien: la flecha empieza junto a "Nueva partida", se desliza hasta "Opciones" pasando por posiciones intermedias en píxel entero y da el toque al pulsar; Opciones y la vuelta al menú entran transparentes y desde la izquierda y acaban opacas en su sitio, en píxel entero; en el calabozo, la pausa se abre con fundido y acaba opaca, la pestaña de llaves y las opciones de la pausa entran con fundido y la pausa se cierra en el acto. Capturas del menú principal: la flecha deslizándose y Opciones entrando.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las ocho `_combate`.
- Falta jugarlo a mano:
  - si el salto y el rebote se ven bien y si las monedas se pierden mucho por cornisas;
  - si el imán (112 px) atrae de demasiado lejos o de demasiado cerca;
  - el tono que sube al recoger seguidas;
  - si sobran monedas con una por enemigo (ver "Economía").

## 12. Checkpoints que se encienden (punto 5 de la sección 7)

- La fogata de cada checkpoint está apagada hasta que el Player la toca por primera vez en la partida. Entonces prende: la llama crece, la luz crece y se pasa de largo, saltan chispas y suena `punto_control`. Se queda encendida el resto de la partida, también al volver al mapa y al cargar.
- Sin tocar colisiones, bases generadas, cámara ni el código del Player. Sin cambiar el formato del guardado.

### La fogata (`sistemas/entorno/checkpoint.gd`)

- El constructor sigue dibujando la fogata del atlas (pieza 27,4, la misma en todos los tilesets) en la celda del checkpoint. Al cargar, en `_enter_tree`, el checkpoint busca esa pieza en su columna de `Decorado`, la quita del mapa (solo en el juego; la base no cambia) y pone su `AnimatedSprite2D` `Fogata` en la misma celda y a la misma altura (z de `Decorado`).
  - Va en `_enter_tree` para quitarla antes de que la ambientación busque sus luces en su `_ready`: así la luz de la fogata la lleva el checkpoint y no hay dos.
  - Un checkpoint sin fogata debajo (el `CheckpointFosa` de la mazmorra, puesto a mano) no cambia.
- Tres animaciones:
  - `apagada`: los troncos con brasas que laten y un hilo de humo (2 cuadros, 3 fps);
  - `prende`: las brasas cogen, la llama crece, se pasa de largo con el centro blanco y se asienta (5 cuadros, 12 fps);
  - `encendida`: los cuadros de la pieza animada del atlas del mapa, con su velocidad, así que se ve igual que antes.
- La hoja `graficos/efectos/fogata_checkpoint.png` (7 cuadros de 16x16) la dibuja `herramientas/efectos/generar_fogata.py` con los colores de la pieza; comprueba que los troncos son los del atlas, para que no salten al pasar a `encendida`.

### La luz

- Si el mapa tiene ambientación (`map_ambience.gd`, con `tile_lights_enabled`), el checkpoint pide la luz y el halo con sus ajustes (`make_light`, `make_halo` y `halo_texture`, nuevas) y les hace él el parpadeo con el `flicker_amount` del mapa. Sin ambientación, solo el dibujo.
- Apagada: luz de brasas de 24 px, rojiza, a 0.5 y latiendo despacio; halo a la mitad.
- Al prender (0.35 s): la luz pasa a la de la fogata y crece hasta 1.3 veces su tamaño (72 px) y 1.9 de energía, con el halo creciendo a saltos de 2 px y más brillante. Luego, en 0.7 s, se asienta en la fogata de siempre (72 px, 1.0, parpadeando).
- Chispas (`sparkle_burst`): 18 naranjas al tocarla y 10 amarillas en el pico.
- Ya encendida, si se toca y no era el punto de reaparición: un avivón corto (la luz a 1.5 y vuelve) y 6 chispas, con el aviso y el sonido de siempre.
- Todos los valores son `@export`, en el grupo "Fogata (P80)" del checkpoint.

### Qué se guarda

- `GameManager.light_checkpoint(id)` y `is_checkpoint_lit(id)`, con el id que ya usaba el checkpoint (escena y ruta del nodo). Van en `cinematics_seen` con el prefijo `fogata:`, como el título de zona (sección 5): ya se reinicia en `reset_for_new_game` y se guarda, así que no cambia el formato. Una partida de antes empieza con todas apagadas y prende cada una al tocarla, aunque sea en la que reaparece.
- **Modo dev:** "Apagar fogatas" las deja todas apagadas en el mapa abierto, para ver otra vez cómo prenden.

### Sonido

- Al prender suena `punto_control`, el de siempre. Un sonido de fuego que prende (`efectos/fogata_prende`) queda en la lista de P78, lote 3, sin conectar.

### Pruebas

- Prueba sin ventana, con una escena temporal, en las ocho `_combate` y la zona de pruebas: 253 comprobaciones bien.
  - Cada fogata quita su pieza de `Decorado`, sale apagada, en píxel entero, con su luz de brasas y sin luz de la ambientación encima.
  - Al poner al Player en el checkpoint, prende, queda encendida en `GameManager`, la luz llega a 1.9 y 1.3 veces y se asienta en 1.0 de tamaño.
  - Al recargar el mapa, esa sale encendida (mismo id) y las demás siguen apagadas; "Apagar fogatas" la apaga.
- Capturas con el Movie Maker en el `Checkpoint1` del cementerio: las brasas, la llama que crece, el pico, las chispas y la luz que se asienta. Con el Player en el punto de reaparición, la llama queda detrás de él, como antes; se ven la luz y las chispas.
- Arrancan sin errores el juego, la zona de pruebas, las ocho `_combate` y un nivel histórico.
- Falta jugarlo a mano:
  - si las brasas se ven antes de tocarla (sobre todo con la niebla del cementerio);
  - si el pico de luz es mucho o poco;
  - el avivón al volver a una ya encendida.
- Se ve en la zona de pruebas: la primera fogata está a 48 px del spawn.

## 13. Lava y agua animadas (punto 6 de la sección 7)

- La lava y el agua ya tenían sus piezas animadas (4 cuadros: el chapoteo o las llamas de la superficie y el cuerpo). Ahora, además, la superficie hace ondas, la lava late y el agua refleja lo que tiene encima.
- Sin tocar colisiones, kill zones, cámara ni el código del Player. Las celdas de la capa `Liquidos` no cambian.

### El shader (`sistemas/entorno/liquidos.gdshader`)

- Va en la capa `Liquidos` de cada mapa con el material `sistemas/entorno/liquidos.tres`. Reconoce cada pieza por su sitio en el atlas (lava en 12,8 y 12,9; agua en 0,11 y 0,12, con sus 4 cuadros a la derecha), que es el mismo en todos los tilesets (filas 0-15 de mazmorra). Otra pieza en la capa se dibuja tal cual.
  - Godot dibuja las piezas desde un atlas propio con un borde de 1 px alrededor de cada una (`use_texture_padding`): el shader cuenta 18 px por pieza (`tile_padding`).
- Todo se calcula por píxel del juego y se mueve a píxeles enteros, también con la ventana escalada (`canvas_items`, escala entera).
- **Ondas:** crestas de 1 y 2 px que recorren la superficie (dos senos sumados, 40 px entre crestas). Lo que sube por debajo de la pieza de superficie se pinta del color del borde (naranja claro en la lava, verde azulado en el agua), así que la línea del líquido sube y baja aunque el chapoteo esté en su cuadro casi vacío. En la lava van a 0.45 de la velocidad: es espesa.
- **Lava, el brillo que late:** un pulso que recorre el lago (96 px de largo) más uno lento que respira. En tres escalones: el color de la pieza, uno más caliente y el más claro (amarillo pálido en lo claro, naranja en lo oscuro). Las llamas de la superficie laten con él.
- **Agua:**
  - el cuerpo ondula de lado un píxel, por franjas de unas filas (la lava no, para que no se vea rayada);
  - destellos: rayas de 3 px en las filas 1 y 4 que se deslizan despacio y se encienden a ratos (`glint_amount`, 0.12);
  - el reflejo: en las 9 filas de arriba del cuerpo, el píxel del mundo a la misma distancia por encima de la línea del agua, con la misma ondulación, en pocos colores y en tres escalones que se apagan con la hondura (`reflection_strength`, 0.45). Solo aclara: una pared oscura no cambia el agua, y el Player, una antorcha o un enemigo sí se ven. Lee la pantalla (`hint_screen_texture`), así que se ve lo que se dibujó antes que la capa (z menor que 2).
  - El cuerpo del agua tiene una pieza de hondo en todos los mapas (mazmorra, ruina y zona de pruebas). En una más honda el reflejo se repetiría en cada fila de piezas.
- Los ajustes son `uniform` del shader, agrupados ("Ondas", "Lava", "Agua"); se cambian en el material.

### Dónde va

- El constructor pone el material en la capa `Liquidos` (`LIQUIDS_MATERIAL` en `construir_mapa.gd`).
- Las bases ya generadas (las ocho zonas y `zona_pruebas.tscn`) no se regeneraron: traerían ids nuevos y cambios del constructor ajenos a esto. Se les añadieron a mano las dos líneas que escribe el constructor (el `ext_resource` del material y `material =` en `Liquidos`); en la zona de pruebas se comprobó regenerándola que escribe lo mismo.
- Hay lava en minas, profundidades, infierno y la zona de pruebas, y agua en la mazmorra, la ruina y la zona de pruebas. Las demás zonas llevan el material con la capa vacía.

### Pruebas

- Capturas con el Movie Maker:
  - zona de pruebas (sin oscuridad): las crestas, el pulso de la lava y los destellos y la ondulación del agua;
  - mazmorra, con el Player sobre el estanque de las filas 56-57: su reflejo sale al derecho, ondulando y sin pasarse de fuerte;
  - infierno, el lago de tres piezas de hondo de las filas 61-63: el pulso se ve en todo el lago. Que las filas de abajo se vean lavadas ya pasaba sin el shader.
- **Tinte:** capturas de las ocho zonas en su entrada, antes y después.
- **Menús:** prueba sin ventana con 23 comprobaciones bien: la flecha empieza junto a "Nueva partida", se desliza hasta "Opciones" pasando por posiciones intermedias en píxel entero y da el toque al pulsar; Opciones y la vuelta al menú entran transparentes y desde la izquierda y acaban opacas en su sitio, en píxel entero; en el calabozo, la pausa se abre con fundido y acaba opaca, la pestaña de llaves y las opciones de la pausa entran con fundido y la pausa se cierra en el acto. Capturas del menú principal: la flecha deslizándose y Opciones entrando.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las ocho `_combate`.
- Falta jugarlo a mano:
  - si las crestas y el pulso de la lava distraen o se quedan cortos;
  - el reflejo con el Player y los enemigos junto al agua de la mazmorra y la ruina;
  - si sobran destellos en el agua.
- Se ve en la zona de pruebas: la lava y el agua del fondo, junto a la sala de las partículas de ambiente.

## 14. Arco del tajo y chispas del golpe (punto 7 de la sección 7)

- Los dos tajos y el ataque aéreo sacan una media luna delante del Player, y cuando un tajo conecta saltan chispas hacia donde va el golpe.
- Sin tocar colisiones, cámara, la física del Player ni sus ventanas de golpe (`ATTACK_PROFILES`). Sin guardado nuevo.

### Qué tiras lo traen dibujado

- La tira de los harapos (`graficos/personajes/jugador/espada/ataque_ia/`, la del aéreo igual) no tiene arco: solo el cuerpo y la espada. El soldado, el caballero de la cripta y el abrigo no tienen tira propia todavía y usan esa.
- El Fire Knight (`objetos/equipo/fire_knight.tres`) sí lo trae, en el cuadro del golpe de los tres ataques: lleva el metadato `slash_arcs_drawn = [&"attack", &"attack 2", &"air attack"]` y con él no sale el arco nuevo.
- `_build_outfit_look` junta ese metadato al superponer los atuendos, como las escalas: cada animación sale con el dato del atuendo que la trae. Un atuendo nuevo con el arco dibujado solo necesita ese metadato en su `SpriteFrames`.

### El arco (`UnderkingdomCombatFX.slash_arc`)

- Sale al empezar la ventana de golpe del tajo (el cuadro 1 de `attack`, `attack 2` y `air attack`), a la vez que su sonido, desde `_update_attack_damage_window`.
- Va colgado del Player, para que lo siga con el paso del tajo y el retroceso al conectar, delante de su sprite (`z_index` 1 relativo) y sin sombreado (`LIGHT_MODE_UNSHADED`, como las explosiones de los jefes): se lee en las zonas oscuras.
- El hombro del arco (`slash_arc_pivot`, (4, 34) desde el `AnimatedSprite2D`, mirando a la derecha) se voltea con el Player. Llega a unos 34 px del sprite, por delante de la punta de la espada (24 px), dentro de la caja del tajo.
- Barre de arriba abajo (cola arriba, la punta gruesa abajo). El tajo ascendente usa la misma hoja volteada en vertical.
- Con más alcance (`get_outfit_sword_reach` mayor que 1: el soldado y los que vienen después) sale `tajo_largo`, 8 px más larga, como la caja del tajo, que crece un 25 %. Sin escalar el sprite.
- Va a 18 fps por la velocidad del ataque (`speed_scale` del sprite: la Ráfaga y la adrenalina lo aceleran) y el hitstop lo congela con el golpe, como al Player.

### Las chispas (`UnderkingdomCombatFX.hit_sparks`)

- Salen cuando un tajo con espada hace daño a un enemigo o a un rompible (`_damage_target_once`), además del destello y el impacto de siempre (`hit_flash`). El puñetazo sin espada y la Ultimate no las sacan.
- **Dónde:** donde se tocan la caja del tajo y el cuerpo del objetivo (su `CollisionShape2D`), en el borde que mira al Player (2 px hacia dentro) y a la altura del tajo (`attack_hitbox_offset_y`), en píxel entero. Si el objetivo no tiene forma, en su origen.
- **Hacia dónde:** hacia donde mira el Player; un poco hacia abajo en el tajo descendente y el aéreo, y hacia arriba en el ascendente. Dos variantes de cada una, al azar.
- Colgadas de la escena, delante de todo (`z_index` 20) y sin sombreado.
- Exports en la categoría "Impacto" del Player: `slash_arc_enabled`, `slash_arc_pivot` y `hit_sparks_enabled`.

### Las hojas (`herramientas/efectos/generar_tajo.py`)

- Mismo estilo que el polvo y las explosiones: pocos colores, el tramado Bayer 4x4 para deshacerse y sin semitransparencias. Para cambiarlas se edita el script y se vuelve a correr.
- `tajo.png` (3 cuadros de 34x60) y `tajo_largo.png` (3 de 42x60): una media luna de filo blanco, cuerpo crema y borde de dentro gris cálido; en el segundo cuadro se adelgaza y la cola se deshace, y en el tercero queda el filo. El pivote es el píxel (2, 30).
- `chispas_abajo_1/2.png` y `chispas_arriba_1/2.png` (5 cuadros de 52x32, 20 fps): una estrella en el punto del golpe y siete rayas que salen hacia delante, caen y se enfrían de blanco a amarillo, naranja y rojo. El punto del golpe es el píxel (6, 16).
- Todas lanzan hacia la derecha: para la izquierda se voltea el sprite alrededor de ese píxel (`_anchored_sprite`).

### Pruebas

- Prueba sin ventana en la zona de pruebas, con un esqueleto quieto a 30 px del cuerpo del Player, a los dos lados, con los harapos, el soldado y el Fire Knight y los tres ataques: 211 comprobaciones bien.
  - Los tajos conectan; el arco sale en el cuadro del golpe, volteado solo en el ascendente, hacia donde mira el Player, normal con los harapos y largo con el soldado, y se borra; con el Fire Knight no sale.
  - Las chispas salen en cada golpe, hacia delante, en píxel entero, sobre el cuerpo del esqueleto y en su borde que mira al Player.
- Capturas con el Movie Maker en la zona de pruebas: los dos tajos con los harapos y el soldado sobre el esqueleto. Las primeras chispas se perdían sobre el esqueleto blanco y el impacto azul: se hicieron más largas, más rápidas y amarillas más tiempo.
- **Tinte:** capturas de las ocho zonas en su entrada, antes y después.
- **Menús:** prueba sin ventana con 23 comprobaciones bien: la flecha empieza junto a "Nueva partida", se desliza hasta "Opciones" pasando por posiciones intermedias en píxel entero y da el toque al pulsar; Opciones y la vuelta al menú entran transparentes y desde la izquierda y acaban opacas en su sitio, en píxel entero; en el calabozo, la pausa se abre con fundido y acaba opaca, la pestaña de llaves y las opciones de la pausa entran con fundido y la pausa se cierra en el acto. Capturas del menú principal: la flecha deslizándose y Opciones entrando.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las ocho `_combate`.
- Falta jugarlo a mano:
  - si el arco tapa demasiado al enemigo o se queda corto con el soldado;
  - si las chispas se ven en cada zona (sobre enemigos claros y oscuros) o sobran con el impacto azul que ya había;
  - el aéreo, que barre en el aire con el arco del descendente.
- Se ve en la zona de pruebas: con la espada (Modo dev, "Dar espada"), en los corrales de enemigos; "Siguiente atuendo", pulsado hasta el soldado, da el arco largo y, hasta el Fire Knight, su arco dibujado.

## 15. Detalles finales (punto 8 de la sección 7)

- Cuatro detalles pequeños: escombros al romper, puertas y rejas que tiemblan y sueltan polvo, el tinte de cada zona y los menús.
- Sin tocar colisiones, cámara ni la física del Player. Sin guardado nuevo.

### Escombros al romper (`sistemas/efectos/debris.gd`)

- Al romper una pared agrietada o un rompible saltan trozos del propio dibujo del objeto (`UnderkingdomDebris.burst`), además de la nube y la sacudida de siempre. Solo al romperlo el Player, no al recargar el mapa con él ya roto.
- **Los trozos:** cuadrados de 3 a 6 px recortados del cuadro que se veía antes de romperse, casi todo opacos, con alguna esquina quitada para que parezcan piedra y sin semitransparencias. Llevan el color del sprite (la losa de la cripta, su tinte azul). Sin textura, trozos de piedra gris.
- **Cómo se mueven:** saltan hacia el lado contrario al Player (más lejos los del borde de ese lado; los de arriba saltan menos), caen con gravedad y rebotan en el suelo dos o tres veces, perdiendo velocidad. Quietos, esperan de 0.7 a 1.3 s y se apagan parpadeando. Si no se posan en 2.5 s (cayeron a un foso), se apagan igual.
- **Sin cuerpo físico:** cada cuadro lanzan un rayo contra el terreno (capas 1 y 2) en el paso que van a dar, desde su borde de abajo. Rebotan en el suelo solo al caer (así cruzan las one-way desde abajo) y en las paredes; el techo no los para; el Player y los enemigos no les afectan.
- Derechos (sin girar) y en píxel entero: el nodo va en la esquina de arriba del trozo, así que quietos quedan justo sobre el suelo. Delante del terreno (`z_index` 4) y con sombreado, como la pared de la que salen.
- `breakable_object.gd`: `break_debris` (categoría "Al romperse"), cuántos trozos; 0 = ninguno. Lo llevan la pared agrietada (y la de las profundidades, que la hereda) y el rompible selectivo, con 10. Las cajas y estatuas de los mapas viejos siguen sin él.
- Se ve en la galería, en el cuarto de la pared agrietada, y en el calabozo, las profundidades y el cementerio (la estatua de la Reina y la losa de la cripta, cuyos trozos caen por el hueco).

### Puertas y rejas que tiemblan y sueltan polvo (`sistemas/entorno/arena_barrier.gd`)

- Toda barrera (sala de jefe y de oleadas, atajos, puertas con llave, rejas de palanca y de sellos, la reja baja) tiembla y suelta polvo al abrirse, y da un golpe al cerrarse.
- **Al abrirse:** las piezas tiemblan de lado 1 px (`SHAKE_PATTERN`, un paso cada 0.04 s) durante `open_shake_time` (0.25 s) sin desvanecerse, y luego se desvanecen como antes (`fade_time`). A la vez sale la nube de aterrizaje del Player (`polvo_aterrizaje`) en la base y siete granos que se sueltan de la pieza de arriba y caen.
- **Al cerrarse:** aparecen como antes y, al acabar, el golpe: tiemblan 0.12 s, nube en la base y tres granos. `close_thud` lo quita.
- Una trampilla (más ancha que alta) tiembla de arriba abajo y suelta los granos por debajo, sin nube.
- La colisión cambia en el mismo momento que antes: el temblor es solo dibujo. Solo si de verdad cambia (cerrar lo ya cerrado no hace nada) y solo animado (al cargar el mapa, no).
- Las puertas con otro efecto (`locked_door.gd`: velas e hielo que se derrite) no tiemblan ni sueltan polvo: tienen el suyo (`_rumbles`).
- **Los granos** (`UnderkingdomCombatFX.dust_fall`): cuadrados de 1 o 2 px con los tres colores del polvo del Player (`DUST_COLORS`), que caen acelerando de 24 a 48 px y se apagan.
- Exports, en el grupo "Temblor y polvo": `open_shake_time` (0 = sin temblor ni polvo) y `close_thud`.
- Se ve en la galería, en el cuarto de la palanca y la barrera (y en el de los sellos), y en cada sala de jefe al entrar y al vencerlo.

### El tinte de cada zona (`ambient_color` de cada `_combate`)

- El color del `CanvasModulate` de la ambientación (`map_ambience.gd`, P31) va de frío arriba a cálido y rojizo abajo. Cada zona conserva el brillo que tenía (la misma luminancia, Rec. 709): solo cambia el tono, para que la dificultad de ver no cambie.

| Zona | Antes | Ahora | Tono |
|---|---|---|---|
| Castillo | (0.5, 0.46, 0.6) | (0.44, 0.47, 0.64) | azul frío |
| Cementerio | (0.42, 0.46, 0.6) | igual | azul frío (ya lo era) |
| Calabozo | (0.44, 0.38, 0.56) | (0.38, 0.4, 0.57) | azul frío, menos violeta |
| Minas | (0.3, 0.28, 0.36) | (0.31, 0.28, 0.3) | neutro, algo terroso |
| Mazmorra | (0.44, 0.38, 0.56) | (0.45, 0.38, 0.5) | violeta con menos azul |
| Ruina | (0.5, 0.6, 0.75) | igual | azul hielo: es su tema (`[P6]`), la excepción |
| Profundidades | (0.62, 0.5, 0.5) | (0.66, 0.5, 0.41) | ámbar |
| Infierno | (0.62, 0.5, 0.5) | (0.77, 0.46, 0.42) | rojizo |

- La viñeta de las profundidades y el infierno pasa del violeta casi negro de siempre a rojo oscuro (`vignette_color` (0.05, 0.02, 0.01) y (0.08, 0.01, 0.01)).
- Solo cambian esas líneas de las `_combate`; las bases, las luces y el resto de la ambientación siguen igual.
- Para ajustar una zona se cambia su `ambient_color` en el nodo `Ambientacion` de su `_combate`.

### Menús: cursor que se desliza y pantallas que entran con un fundido

- **El cursor** (`interfaces/menu/menu_selector.gd`), la flecha que ya se balanceaba 1 px: ahora se desliza de un botón a otro en unas 0.15 s (también al cambiar de pantalla, de un botón de la lista que se va al de la que entra) en vez de saltar, y al pulsar un botón da un toque de 3 px hacia él. Al aparecer (sin flecha antes) se pone directamente en su sitio. Siempre en píxel entero.
- **Las pantallas** (`interfaces/menu/menu_transition.gd`, `UnderkingdomMenuTransition`): la que se muestra entra con un fundido de 0.14 s y, si no la coloca un contenedor, deslizándose 6 px desde la izquierda, en píxel entero. La que se va se quita en el acto, para que el menú responda enseguida. `on_show(control)` lo hace cada vez que el control se muestra; `reveal(control)`, una vez.
  - Menú principal: el menú, Opciones, las ranuras y la confirmación (fundido y deslizamiento).
  - Menú de pausa: se abre con un fundido de 0.12 s (también el oscurecido del fondo) y las pestañas y el cambio entre pausa y opciones entran con otro, sin deslizar (los coloca un contenedor). Se cierra en el acto.
- Los tweens van ligados a cada control: en la pausa corren con el juego pausado.

### Pruebas

- **Escombros:** prueba sin ventana con 97 comprobaciones bien: en el calabozo, las profundidades y el cementerio (estatua y losa), salen los 10 trozos dentro del dibujo, van hacia el lado contrario al Player, se posan todos en píxel entero con el borde de abajo justo en el suelo y se borran. Capturas en el calabozo y las profundidades: los trozos salen tras la nube y quedan en el suelo.
- **Puertas:** prueba sin ventana con 21 comprobaciones bien: la reja de la palanca de la galería suelta la nube y siete granos al abrirse, tiembla de lado en píxel entero sin desvanecerse, vuelve a su sitio, se oculta y queda sin colisión; los granos se borran; al cerrarse, nada al empezar y el golpe al final (temblor, nube y tres granos); cerrar lo cerrado y abrir sin animar no sueltan polvo; la puerta de hielo de la ruina se derrite sin temblor ni polvo. Capturas de la reja de la galería al abrirse y al cerrarse.
- **Tinte:** capturas de las ocho zonas en su entrada, antes y después.
- **Menús:** prueba sin ventana con 23 comprobaciones bien: la flecha empieza junto a "Nueva partida", se desliza hasta "Opciones" pasando por posiciones intermedias en píxel entero y da el toque al pulsar; Opciones y la vuelta al menú entran transparentes y desde la izquierda y acaban opacas en su sitio, en píxel entero; en el calabozo, la pausa se abre con fundido y acaba opaca, la pestaña de llaves y las opciones de la pausa entran con fundido y la pausa se cierra en el acto. Capturas del menú principal: la flecha deslizándose y Opciones entrando.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las ocho `_combate`.
- Falta jugarlo a mano:
  - si los trozos se ven en las zonas oscuras y si son pocos o muchos;
  - si el temblor de las puertas se nota y si el polvo de las salas de jefe distrae al empezar la pelea;
  - el tinte al bajar de zona en zona, y si el rojo del infierno cansa o tapa a los enemigos rojos;
  - los menús con teclado, mando y ratón: si la flecha va demasiado lenta al bajar deprisa por una lista y si los fundidos se notan lentos.
