# P52 - Reja baja que solo se pasa rodando

- Primera pieza del paso del castillo en la Fase 2 de `TASK.md`: la reja de `[H2]` (columna 104, filas 66-69 del castillo, bajo el trono) y las tres del pasillo del filo del infierno.
- Pieza: `sistemas/entorno/roll_gate.gd` (`UnderkingdomRollGate`), que hereda de `arena_barrier.gd`. No tiene escena propia: se coloca como las demás barreras, un `StaticBody2D` con el script, su `CollisionShape2D` (16 de ancho, alto múltiplo de 16) y las piezas del tileset del nivel.
- Decisiones de `documentacion/historial/FASE2_DECISIONES.md` que aplica: K1, K2 y G4.
- Toca el Player en una sola función: `is_rolling()`, que dice si la acción actual es la rodada.

## 1. Comportamiento (K1)

- Empieza cerrada (`start_closed` por defecto) y la colisión es la de una barrera normal: bloquea al Player y a los enemigos.
- Mientras el Player rueda, la reja y el Player se ignoran (excepción de colisión en las dos direcciones, como el paso a través de enemigos al rodar). Los enemigos nunca la cruzan: no tienen excepción.
- Si la rodada acaba con el Player dentro de la reja, se le empuja al lado por el que llegó (`push_margin` de separación) y se anula su velocidad en x. El lado se recuerda en cada cuadro en que el Player no la toca.
- `process_physics_priority` -10: la reja decide antes que el Player en cada cuadro, así la excepción ya vale el cuadro en que empieza la rodada y se quita antes de que el Player se mueva al acabarla.
- Con `open_on_encounter` (heredado) también se puede abrir del todo; abierta, no hay colisión ni excepciones.
- K2: no aplica. Sin espada no se rueda, y Rodar se consigue en el castillo antes de la reja.
- No guarda estado: es una pieza fija.

| Propiedad | Valor | Qué hace |
|---|---|---|
| `push_margin` | 1.0 | px de separación al empujar al Player fuera de la reja |
| las de `arena_barrier.gd` | | `piece_start`, `piece_middle`, `piece_end`, `fade_time`, `open_on_encounter` |

## 2. Alto de la reja

- En los mapas reales la reja ocupa todo el pasillo (4 piezas: filas 66-69, o las del pasillo del filo) y el techo impide saltarla. El salto del Player llega a unas 4,3 piezas (P45, sección 4), así que una reja de 4 en campo abierto se saltaría.
- En la zona de pruebas no hay techo: la reja mide 6 piezas.

## 3. Arte provisional

- Las piezas de la columna del tileset `castillo` (tope, medio, base), las mismas de las puertas con llave del castillo.
- **Pendiente:** arte propio de reja (barrotes bajos, con un hueco que se vea por debajo) y, si se quiere, un sonido al pasar.
- Sustituido por la sección 6 (2026-12-04). Queda pendiente el sonido al pasar.

## 4. Zona de pruebas

- `zona_pruebas_combate.tscn`, en `Objetos`: `RejaBaja` en `(248, 272)`, columna 15, filas 14-19, en el pasillo de inicio entre el cofre y la armadura.
- **Cierra:** caminando hacia la derecha desde el inicio, el Player se detiene contra la reja. Saltando tampoco la pasa.
- **Abre:** con espada (Modo dev, "Dar espada"), rodando (Shift) contra la reja la cruza.
- Para ver el empuje: rodar tan cerca de la reja que la rodada acabe dentro es difícil a mano; se comprobó por código.

## 5. Pruebas

- Escena temporal sin ventana (borrada al terminar), con el Player con espada:
  - sin rodar, 90 cuadros pulsando derecha: se queda en x 229 (la reja ocupa 240-256);
  - **abre:** rodando desde x 229, acaba en x 321, al otro lado;
  - rodada que acaba dentro (se fuerza `x = 248` y se termina la acción): empujado al lado de entrada, x 228 desde la izquierda y x 266 desde la derecha.
- Arrancan sin errores el juego, la zona de pruebas y `mundo_1` (el aviso de SpawnPoint ya salía antes).

## 6. Que se entienda que se pasa rodando (2026-12-04)

Al jugarlo, no se entendía que la salida `[H2]` del castillo pide rodar. La reja se dibujaba con la columna de piedra del tileset, la misma de las puertas de jefe y con llave, y ocupaba el pasillo entero: se veía como un muro. Al chocar no decía nada, y el aviso de la reliquia de Rodar no hablaba de rejas. No cambia ninguna colisión.

- **Dibujo propio:** `graficos/objetos/reja_baja.png` (16x64), de `herramientas/objetos/generar_reja_baja.py`. Es un rastrillo de hierro que cuelga del techo, con dintel, tres barrotes, dos travesaños y puntas oxidadas, y deja 18 px vacíos sobre el suelo: se ve el hueco y se ve que de pie no se cabe (el Player mide 40 px). Lo pone `gate_texture` (por defecto ese PNG), alineado arriba con la colisión; si se deja vacío, se usan las piezas `piece_*` de siempre. Las rejas del castillo (`RejaH2`) y del infierno (`RejaBaja1` a `RejaBaja3`) ya no llevan piezas en la `_combate`. Con el hierro del castillo valen las dos zonas.
- **Aviso al chocar:** al llegar contra la reja sin rodar sale un texto encima del Player, dentro del pasillo y hacia su lado:
  - sin poder rodar (sin la habilidad o sin espada), `blocked_message`: "DE PIE NO CABES BAJO LA REJA";
  - pudiendo, `roll_message`: "RUEDA (SHIFT) BAJO LA REJA", con la tecla de `roll` o el botón del mando (`InputConfig.roll_glyph()`, nuevo: "B" en Xbox, "A" en Nintendo y "CIRCULO" en PlayStation).
  Sale una vez por llegada (`touch_margin`, 2 px), dura 1,8 s y se desvanece. No sale al acabar una rodada junto a la reja.
- **Reliquia:** el aviso de Rodar (`ABILITY_DEFINITIONS`) pasa a "Shift: rueda bajo las rejas bajas y atraviesa enemigos", para que al conseguirla del Rey se piense en la reja que ya se vio desde el sótano.
- **Galería:** el cuarto de la reja baja (piso A) tiene ahora el pasillo de 4 de alto y la reja de 16x64 de los mapas reales. Sin espada sale el primer aviso; con ella (Modo dev, "Dar espada"), el segundo.

| Propiedad | Valor | Qué hace |
|---|---|---|
| `gate_texture` | `reja_baja.png` | dibujo de la reja; vacío = piezas del tileset |
| `blocked_message` | "DE PIE NO CABES BAJO LA REJA" | aviso sin poder rodar |
| `roll_message` | "RUEDA (%s) BAJO LA REJA" | aviso pudiendo rodar; `%s` es la tecla o el botón |
| `touch_margin` | 2.0 | px a los que cuenta como que el Player choca |

- **Pruebas:** escena temporal sin ventana en el castillo, sin enemigos: sin la habilidad, el aviso sale y el Player no pasa, ni con Shift; con ella sale el segundo aviso, se borra solo y rodando pasa sin aviso nuevo (9 comprobaciones bien). Capturas con ventana de los dos avisos junto a `RejaH2`. Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores nuevos.
