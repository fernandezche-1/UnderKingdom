# P86 - El arte del soldado del castillo (E2)

- Pedido (2026-12-05): integrar el arte del soldado que un compañero pasó en un ZIP (`castillo nuevo.zip`).
- El ZIP era una copia de `integracion-nuevo` en el commit `c3602405`, idéntica salvo por dos cosas nuevas:
  - la carpeta `castillo personaje/`, con 16 PNG;
  - `armadura castillo.tscn`, un `CharacterBody2D` de prueba con esas tiras.

  No traía cambios de código, mapas ni documentación.
- E2 es el atuendo opcional del castillo (P46, sección 10): cota, sobreveste azul con el castillo y espada de guardia. `GameManager` ya lo tenía (P59), con un 25 % más de alcance en el tajo, y el objeto para recogerlo existía (P69). Le faltaba el arte: hasta ahora se veía con los harapos.
- Ahora el Player se viste de soldado al recogerlo. Como E3 y E4 todavía no tienen arte, con ellos sigue viéndose el soldado (A3).

## 1. Qué traía el ZIP y qué se usó

Las tiras llegaron recortadas sobre fondo transparente, a escalas distintas, sin la paleta común y sin los pies en la fila 380. Las cuatro que el compañero ya había llevado a 864x384 tampoco servían tal cual:
- tenían miles de colores;
- la muerte flotaba (pies en la fila 319);
- la defensa medía 53 px de alto.

Por eso se procesaron todas otra vez desde la tira más grande de cada animación.

| Animación | Original (`<carpeta>/original_ia.png`) | Cuadros | Escala | Opciones |
|---|---|---|---|---|
| `idle` | `Sprite de Caballero en Reposo.png` → `reposo_ia/` | 8 | 0.286 (el primer cuadro a 120 px) | `--alineado pies` |
| `run` | `run_armadura_separado_8_frames.png` → `correr_ia/` | 8 | 1.2 | `--alineado caja` |
| `jump up` / `jump down` | `Hoja de sprites_ salto del caballero.png` → `salto_ia/` | 6 | 0.2411 | `--alineado caja --aire --en-suelo 0` |
| `attack` / `attack 2` | `attack_armadura_6_frames_transparente.png` → `ataque_ia/` | 6 | 1.0 | `--alineado pies` |
| `take hit` | `take_hit_castillo_4_frames_sin_reducir.png` → `recibir_golpe_ia/` | 4 | 0.2392 | `--alineado pies` |
| `death` | `death_armadura_6_frames_separados.png` → `muerte_ia/` | 6 | 0.97 | `--alineado pies` |
| `escaleras` | `Secuencia pixelada de caballero trepando.png` → `escaleras_ia/` | 6 | 0.2436 | `--alineado caja` |
| `roll` | `Animación de caballero blindado rodando.png` → `rodar_ia/` | 8 | 0.3084 | `--alineado caja` |
| `defende` | `defense_castillo_8_frames_sin_reducir.png` → `defensa_ia/` | 8 | 0.2612 | `--alineado pies` |
| `attack ultimate` | `ulti.png` (2 filas de 6) → `ultimate_ia/` | 12 | 0.4022 | `--filas 2 --alineado hoja --colores 48` |

- **La escala:**
  - Cada tira de la IA salió a un tamaño distinto: en reposo, el soldado mide 418 px en una y 272 en otra.
  - Se tomó un cuadro de pie de cada tira y se escogió el factor que deja su área como la de `idle` a 120 px. El alto no servía, porque la espada alzada o la pose agachada lo cambian. Medir la cabeza tampoco: la empuñadura y el cinto se confundían con el pelo.
  - Al lado de `idle`, cabezas y cuerpos quedan del mismo tamaño, y en pantalla mide lo mismo que los harapos.
- **No se usó:**
  - `Hoja de Sprite de Caballero Acorazado.png`: es la misma defensa, pero con el fondo pintado;
  - `Secuencia de retroceso del caballero acorazado.png`: el mismo golpe recibido, con los cuadros invadiendo la casilla vecina;
  - `defensa_armadura_8_frames_separados.png`, `defense_castillo_separado_8_frames.png` (y su copia `(1)`) y `take_hit_castillo_4_frames_1024x113.png`: reducciones demasiado pequeñas;
  - `armadura castillo.tscn`: era solo una prueba.

  Siguen en el ZIP del compañero; al repo solo se trae lo que se usa.
- **El ataque:** la tira tiene 6 cuadros, como la de los harapos: los 0-2 son el tajo descendente y los 3-5 el ascendente.

## 2. La herramienta

`herramientas/fotogramas/hoja_recortada_a_hoja.py`, la de las tiras ya recortadas (P42), suma cuatro opciones:
- `--cuadros N` y `--filas R`: parte la hoja en casillas iguales, en lugar de `--cortes`. Con varias filas, se leen de izquierda a derecha y de arriba abajo.
- `--factor`: fija la escala. Sirve cuando el primer cuadro no es la pose de reposo o la tira está dibujada a otra escala.
- `--aire` y `--en-suelo`: lo mismo que en `tira_ia_a_hoja.py`. Los cuadros en el aire comparten la fila de la cabeza y son las piernas las que suben.
- `--alineado hoja`: cada figura queda donde estaba en su casilla, relativa a la del primer cuadro. Lo necesita la Ultimate: el anillo de fuego asoma bajo los pies, y apoyar cada cuadro por su punto más bajo hacía subir y bajar al soldado.

Sin estas opciones, la herramienta hace lo de antes.

## 3. El `SpriteFrames`

- Está en `objetos/equipo/soldado.tres`, generado por `herramientas/fotogramas/generar_atuendo_soldado.tscn` (`godot --headless res://herramientas/fotogramas/generar_atuendo_soldado.tscn`).
- `OUTFIT_DEFINITIONS["soldado"].sprite_frames` apunta a él.
- Cada animación copia de la de los harapos la velocidad, el bucle y la duración de cada cuadro. Así lleva los mismos cuadros, los tajos golpean en el cuadro de `ATTACK_PROFILES` y las acciones que esperan la animación duran lo mismo.
- `roll` y `defende` se igualan a `roll_1` y `defense`: son los nombres que usa el Player con cualquier atuendo que no sean los harapos.
- Todas se dibujan a 1/3 (metadato `animation_scales`). `slash_arcs_drawn` va vacío: el arco del tajo lo pone `UnderkingdomCombatFX`.
- **Dos animaciones provisionales:**
  - `air attack`: la tira no la trae, así que se arma con el tajo descendente de pie (cuadros 0, 1, 1, 2 y 2). Así el Player no cambia de personaje en el aire.
  - `attack ultimate`: estira los 12 cuadros de la tira a los 18 de los harapos. Quedan 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7, 7, 8, 9, 10 y 11, y la cúpula de fuego cae en los cuadros 10-14, los que golpean.
- **El Fire Knight:**
  - Al llevar E5 no cambia nada, salvo `escaleras`: su paquete no la trae y ahora la toma del soldado, si el jugador lo encontró.
  - Sin el soldado, la escalera sigue siendo la de los harapos.

## 4. Zona de pruebas

- La galería tiene el maniquí del soldado (`ManiquiSoldado`, su `idle`) en el cuarto "ATUENDO SOLDADO (E2)" del piso A, junto al objeto para recogerlo, y se cambió el cartel. Se hizo en `galeria.py`: el `.txt` no cambia y solo se reescribió `zona_pruebas_galeria.tscn`.
- **Abre:** "Dar espada" (Modo dev, tecla 0) da los harapos. Al tomar el soldado con E, o con "Siguiente atuendo" (tecla T), el Player cambia a sus sprites en el momento.
- **Modo dev:** el panel tiene 13 opciones y solo había teclas para diez. "Siguiente atuendo", "Apagar fogatas" y "Mostrar coordenadas" mostraban 1, 2 y 3 y esas teclas activaban las tres primeras (la vida infinita, en lugar del atuendo). Ahora van con T, G y O, que no usa el juego, y la etiqueta muestra la letra. Además, "Siguiente atuendo" salta los que no están por encima del que se lleva: con la espada recién dada ya se llevan los harapos, y antes la primera pulsación los daba sin cambiar nada. Prueba sin ventana: 9 de 9.

## 5. Pruebas

- **Escena temporal sin ventana (borrada), en la zona de pruebas: 32 de 32 comprobaciones.**
  - Con el soldado, las 13 animaciones salen de sus hojas y duran lo mismo que las de los harapos, a la misma escala en pantalla.
  - El `SpriteFrames` de los harapos queda intacto.
  - Las acciones salen con su arte: el tajo descendente y, pulsando durante él, el ascendente; rodar; cubrirse, con la pose fija del cuadro 5; la Ultimate; la subida y la bajada del salto; el ataque aéreo y recibir un golpe.
  - Con E3 y E4 se sigue viendo el soldado. El Fire Knight lo tapa y toma su escalera.
- **Capturas con ventana** de cada pose en la zona de pruebas: mide como los harapos, apoya en el suelo y la cúpula de la Ultimate cabe en pantalla.
- Arrancan sin errores nuevos el juego, la zona de pruebas y las ocho `_combate`. Los avisos de "4 ObjectDB instances were leaked" del calabozo, el castillo, el cementerio y la ruina ya salían sin este cambio.

## 6. Pendiente

- **Pedir al compañero las tiras que faltan**, con la receta de P46, sección 10, y a partir de su `idle`:
  - el ataque aéreo;
  - la Ultimate con los 18 cuadros de los harapos, o confirmar que basta con estirarla;
  - el salto, si se quiere con el aire separado.
- **Los prompts:** se piden al compañero para `graficos/personajes/jugador/soldado/ORIGEN.md`. La receta pide guardarlos.
- **Al jugar:**
  - si el arco del tajo encaja con la espada del soldado (P80, sección 14);
  - si la defensa se lee con la espada en vertical;
  - si el ataque aéreo de pie desentona;
  - si las escalas por tira se notan.
- **Dibujo del objeto para recoger:** `atuendo.tscn` sigue con la ropa del preso. Se le puede poner un dibujo del soldado en una escena heredada (P69).
