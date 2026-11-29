# P74 - Notas de prueba dentro del juego

- Al jugar a mano las zonas vestidas hace falta apuntar cosas como "quitar este enemigo", "poner un ogro aquí" o "mover esto de A a B", con las coordenadas que usan el ASCII y la `_combate`.
- En el juego no se veían ni las celdas en piezas ni qué nodo o letra del `.txt` es cada cosa.
- Ahora, con la tecla N del Modo dev, se pausa el juego, se señala con el ratón y se escribe una nota. La nota queda en `notas_prueba/notas.md` con todo lo necesario para pedir después los cambios.
- Cambian:
  - `sistemas/nucleo/dev_mode.gd`: la tecla N y la opción "Mostrar coordenadas";
  - `.gitignore`: `notas_prueba/`.
- Nuevo: `sistemas/nucleo/dev_notes.gd` (`UnderkingdomDevNotes`), hijo del autoload `DevMode`.
- Sin guardado nuevo. Como el Modo dev, solo funciona en builds de depuración.

## 1. Cómo se usa

- **N** abre el modo notas. No se abre sobre el menú de pausa ni sobre la tienda (con el árbol ya en pausa).
  - El juego se pausa y sale una caja de texto abajo.
  - La celda bajo el ratón se recuadra en blanco. A su lado van su `x, y` en piezas, el nombre de lo que hay debajo y su letra del `.txt`.
- **Clic izquierdo:** señala lo que hay bajo el ratón (en amarillo).
  - Puede ser un enemigo, un objeto, un cofre, una puerta, un spawn…
  - Si no hay nada, señala la celda.
- **Clic derecho:** marca una celda de destino (en cian), para "mover aquí" o "agregar aquí".
- **Enter** guarda la nota y reanuda el juego. **Esc** cancela sin guardar y no abre el menú de pausa.
- Con el modo abierto, todas las teclas van a la caja de texto: la N, la º y las de juego no hacen nada más.
- **"Mostrar coordenadas"** (opción 12 del panel º, con clic) deja a la vista, abajo a la izquierda, la celda del Player y la del ratón mientras se juega.

## 2. Formato de una nota

Cada nota se añade al final de `notas_prueba/notas.md`:

```
## 3 · 2026-11-18 21:04 · tiles_infierno_combate
quitar este diablillo, sobra con las calaveras
- Player: (50, 12)
- Señalado: Diablillo1 (res://personajes/enemigos/diablillo.tscn) en (38, 9), de la base: letra `d` en (38, 9) de mapas/fuentes/tng/tiles_infierno.txt
- Destino: (70, 22), letra `#`
- Dentro de: SistemasMapa/ArenaColiseo/Activador
- Escena: res://mapas/tng/tiles_infierno_combate.tscn
- Captura: capturas/0003.png
```

- **Celdas** en piezas (columna, fila), desde 0, como en el ASCII.
- **Lo que sale de la base** lleva la letra y la celda del `.txt`.
  - La celda sale de la posición guardada en la escena, no de la de ahora: un enemigo que se movió da la celda de su letra.
  - Se calcula como el constructor: `x` por el centro y `y` por los pies (el borde de abajo de su `CollisionShape2D`).
  - Si esa celda no tiene letra, se prueba la de abajo y la de arriba (cofres, checkpoints y objetos se colocan con otros desplazamientos).
- **Lo que está en la `_combate`** lleva su ruta de nodo y su posición en px.
- **Dentro de:** las áreas de más de 6 piezas que contienen el punto (activadores de arenas, zonas oscuras, clima).
- **Captura:** se hace al pulsar Enter, con las marcas y sin la caja, en `notas_prueba/capturas/`. Sin ventana no hay captura.
- **Destino:** se escribe solo si se marcó.

## 3. Dónde se guardan

- Al jugar desde el editor, en `res://notas_prueba/`, la carpeta del proyecto. En un export de depuración, en `user://notas_prueba/`.
- Está en `.gitignore`: son notas de trabajo locales.
- El script crea `notas_prueba/.gdignore` para que Godot no importe las capturas.
- El número de cada nota sigue al último `## n` del archivo. Se puede editar o borrar a mano.

## 4. Cómo se aplican

- Se pide "aplica las notas de prueba". Claude lee `notas_prueba/notas.md` y mira las capturas.
- Propone los cambios agrupados por zona:
  - lo de la base, en el `.txt`, con regeneración;
  - lo de la `_combate`, en su `.tscn`.
- Al aplicar se siguen las reglas de siempre:
  - colisiones iguales al vestir;
  - enemigos por profundidad (P33);
  - verificador con 0 errores.
- Al terminar, cada nota aplicada se marca en el archivo con una línea `- Hecha: <commit>`. Las que no se aplican llevan el motivo.

## 5. Cómo funciona

- **Qué hay bajo el ratón:**
  - una consulta física de punto, con áreas y cuerpos en todas las capas;
  - de cada colisionador se sube hasta la primera escena instanciada; no cuentan el Player ni los `TileMapLayer`, y gana la más pequeña;
  - sin colisión, la escena instanciada más cercana a menos de 12 px (spawns, marcadores).
- **"Dentro de":** se recorren las `Area2D` de la escena, porque los activadores de las arenas no tienen capa ni son `monitorable` y la consulta no los ve.
- **Base o `_combate`:**
  - de `tiles_<zona>_combate.tscn` se lee la base `tiles_<zona>.tscn`;
  - las rutas de nodo de la base y las posiciones guardadas salen de `PackedScene.get_state()`;
  - el `.txt` es `mapas/fuentes/tng/<base>.txt` (la zona de pruebas, `mapas/fuentes/tog/pruebas/`), con la rejilla tras `---`;
  - vale para la zona de pruebas (`zona_pruebas.txt`) y para `tiles_mineria`.
- Prueba sin ventana (2026-11-18), en el infierno: 18 comprobaciones bien.
  - un diablillo de la base con su letra `d` en (38, 9), aunque ya se había movido;
  - `FuegoCadenas` de la `_combate`;
  - un punto del coliseo dentro de `ArenaColiseo/Activador`;
  - el spawn `DesdeProfundidades` por cercanía;
  - n y º en la caja sin abrir el panel;
  - Esc sin abrir el menú de pausa;
  - la opción de coordenadas.
