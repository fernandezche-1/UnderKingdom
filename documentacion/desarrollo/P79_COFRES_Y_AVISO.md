# P79 - Cofres: el mismo en todas las zonas, aviso de tecla y apertura

- Jugando:
  - el calabozo tenía otro cofre que las demás zonas;
  - nada decía que el cofre se podía abrir;
  - se abría de golpe, cambiando de cuadro.
- Ahora:
  - todas las zonas usan el cofre del Mimic;
  - al acercarse sale un aviso con la tecla o el botón del mando;
  - la tapa se abre animada, con luz y chispas.
- Sin guardado nuevo. Un cofre abierto se sigue recordando con la misma clave de `consumed_objects`.

## 1. El calabozo usa el cofre del Mimic

- `herramientas/constructor_mapas/baldosas/calabozo.gd` declara `"cofre": "res://objetos/entorno/cofre_madera.tscn"`, como los otros tilesets.
- `mapas/tng/tiles_calabozo.tscn` no se regeneró, porque se perderían dos ajustes hechos a mano en esa base:
  - el `ignore_normal_terrain_while_climbing` de la `Escalera2`;
  - el `attack_damage` 0.5 de los 10 enemigos (P77).
- En su lugar se cambiaron línea a línea sus dos cofres, `Cofre4` y `Cofre7`: escena, arte, `offset = (-6, 0)` y 1 px más arriba por su alto de 20 px.
- Capas y colisiones, iguales. Al regenerar saldría lo mismo.
- `objetos/entorno/cofre.tscn` (el de la mazmorra CC0) queda solo para la zona de pruebas.

## 2. Aviso de interacción (`sistemas/entorno/interaction_prompt.gd`)

- `UnderkingdomInteractionPrompt` (Node2D) es una placa oscura con una tecla dibujada en pixel art y, al lado, lo que hace ("Abrir").
  - La tecla mide 9 x 9 px. Su letra se dibuja a mano con `MINI_FONT`, una letra de 3 x 5 px para A-Z y 0-9, porque la fuente del tema solo va a 8 o 16 y su negrita (6 x 7) hacía la tecla demasiado grande.
  - Una tecla con nombre (Espacio, Tab...) usa un Label con `TextoFuerte` y una tecla de 11 de alto. El texto ("Abrir") es un Label con la variación por defecto. Sin overrides de fuente.
  - Se dibuja con `_draw`: el borde claro y 1 px de grosor abajo de la tecla.
- Lo que hay que pulsar depende de lo último que se tocó:
  - con teclado o ratón, la tecla de la acción `interact` (hoy E);
  - con mando, un botón redondo: "Y" en Xbox o genérico, "X" en Nintendo o el triángulo en PlayStation (hueco, de 5 x 5).
  - Lo decide `InputConfig` (`sistemas/nucleo/input_config.gd`): `using_gamepad`, la señal `input_device_changed` e `interact_glyph()`. El tipo de mando sale de `Input.get_joy_name`.
- Uso: `place(Vector2i)` (centro de la base de la placa, en coordenadas del padre), `show_prompt()` y `hide_prompt()`.
  - Aparece y se va con un fundido de 0.12 s.
  - Visible, sube y baja 1 px cada 0.5 s, en píxeles enteros.
- Hoy lo usan el cofre y el Mimic. Palancas, puertas, sellos, NPC, ascensor, espada, atuendos y lore siguen con su texto fijo "E  Tirar". Se pueden pasar a este aviso cuando se pida.

## 3. El cofre (`sistemas/entorno/chest_interactable.gd`)

- **Aviso:**
  - con el Player a `interaction_radius` (64 px en `cofre_madera`) sale el aviso 3 px sobre la tapa;
  - mientras se ve, el cofre late en cálido (`PULSE_COLOR`, cada 1.2 s).
- **Apertura** (~0.5 s, sin bloquear al Player):
  1. suena `cofre`;
  2. anima `opening_frames`, con `opening_offset` sumado al `offset`;
  3. en el cuadro `opening_burst_frame`, con la tapa arriba:
     - un destello suave del sprite;
     - un `PointLight2D` cálido que sube y se apaga en `light_time` (0.8 s, `light_energy` 0.8) y se borra;
     - chispas doradas que suben (`UnderkingdomCombatFX.sparkle_burst`, nuevo en `sistemas/efectos/combat_fx.gd`);
  4. queda el cuadro abierto de siempre (frame 1) y sale el botín.
- **Se queda abierto.** Ya no se cierra con E y, abierto, `can_interact` es falso: junto a un cofre vacío, E vuelve a lanzar la Ultimate.
- Un cofre abierto en otra visita aparece abierto, sin efectos.
- Sin `opening_frames` (`cofre.tscn`) pasa al cuadro abierto sin animar, con la luz y las chispas.
- **Dónde cae el botín (2026-12-04):**
  - el rayo que busca el suelo sale de la boca del cofre, no 40 px más arriba: con el techo cerca (el cofre de la biblioteca del castillo, en (3, 9)) empezaba dentro de la roca y el botín acababa en el techo;
  - los rayos no ven las plataformas de un sentido, así que sin colisión el suelo es la base del cofre (antes el botín quedaba 5 px hundido en el estante);
  - `_fit_loot_between_walls` mide la distancia libre a cada lado, a la altura del botín, y lo corre o lo junta para que cada pickup quede a 8 px (`LOOT_WALL_MARGIN`) de la pared.

## 4. La animación (`objetos/entorno/cofre_madera.tscn`)

- `SpriteFrames_abrir` usa los cuadros 1 a 5 de la fila `rise` de `graficos/terceros/criaturas_2/mimico/mimic.png` (84x46 cada uno), con la región común (14, 12) de 46x33. Va a 12 fps, sin bucle:
  - el cofre se encoge (1);
  - la tapa salta arriba (2 y 3, donde salen la luz y las chispas);
  - cae hacia atrás (4);
  - queda abierto (5, idéntico a `idle_open`).
- `opening_offset = (1.5, -6.5)` alinea la base y el centro con el cofre cerrado. Se comprobó cuadro a cuadro con una captura: la base no salta.
- Los mapas generados guardan en cada cofre su copia de `sprite_frames`, `offset` y `script`, pero no `opening_frames`. Así que los cofres de las ocho zonas heredan la animación de la escena sin regenerar nada.

## 5. El Mimic hace de cebo (`sistemas/combate/rising_enemy.gd`)

- El Mimic despierta a 48 px y el aviso del cofre sale a 64. Entre las dos distancias, un cofre de verdad enseñaría "E Abrir" y el Mimic no: lo delataría.
- Por eso `rising_enemy.gd` tiene `bait_prompt_radius` (0 = apagado) y `bait_prompt_position`, en la categoría "Cebo". `mimic.tscn` los pone a 64 y (0, 3).
  - Dormido, enseña el mismo aviso y late igual que el cofre (usa `UnderkingdomChest.PULSE_COLOR` y `PULSE_PERIOD`).
  - Es interactuable: pulsar E a su lado lo despierta, como si se intentara abrir.
  - Al despertar se va el aviso.
- El esqueleto de tumba y el ánima (los otros `rising_enemy`) no cambian.
- El cofre dormido del Mimic (cuadro 0 de `rise`) mide 16 px de alto y el cofre de verdad, 20. El aviso va 3 px sobre cada tapa, así que queda 4 px más bajo en el Mimic. Ya pasaba antes; es su arte.

## 6. Pruebas

- Prueba sin ventana del cofre, con 22 comprobaciones bien:
  - el aviso sale dentro del radio y no fuera;
  - la letra pasa de E a Y con un botón del mando y vuelve a E con el teclado;
  - el cofre late;
  - al abrirlo anima con `opening_frames` y su offset, se va el aviso y no se puede usar;
  - la luz se enciende y se borra;
  - termina en el cuadro abierto con el offset de siempre y suelta 3 monedas y 1 poción;
  - después E ya no hace nada;
  - los cofres de `tiles_calabozo`, `tiles_castillo` y `tiles_infierno` son el del Mimic con la animación.
- Prueba sin ventana del Mimic, con 7 comprobaciones bien:
  - a 56 px enseña el aviso y sigue dormido;
  - E lo despierta y se va el aviso;
  - despierto ya no es interactuable;
  - a 30 px despierta solo, como antes.
- Capturas con el Movie Maker de Godot:
  - la tecla, el botón redondo con Y, X y el triángulo;
  - la apertura cuadro a cuadro;
  - el cofre y el Mimic dormido, uno al lado del otro.
- Arrancan sin errores el juego, la zona de pruebas y las ocho `_combate`.
- Falta jugar a mano:
  - el cofre del calabozo y una sala del castillo con teclado y con mando;
  - el Mimic de las minas.
