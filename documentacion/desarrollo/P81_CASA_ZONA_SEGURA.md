# P81 - Casa del sepulturero: que parezca una casa y sea zona segura

- Jugando (2026-12-04):
  - por dentro la casa estaba bien (ladrillo, antorchas, hoguera y el Barquero);
  - por fuera, el tejado y las paredes usaban el bloque del exterior (pasto encima, tierra con calaveras): se veía como una loma con un hueco, no como una casa;
  - los enemigos entraban por los huecos de los lados.
- Ahora:
  - el tejado es de tablas en tres hiladas y las paredes sobre las puertas son pilares de madera;
  - hay una puerta de madera a cada lado, que se abre sola al acercarse el Player y no deja pasar a ningún enemigo;
  - dentro es una zona segura: los enemigos no persiguen, no buscan y no hacen daño.
- Sin guardado nuevo. Las celdas sólidas no cambian.

## 1. Tejado y pilares: el estilo de bloques `casa`

- `herramientas/constructor_mapas/atlas_cementerio.py` arma un juego de bloques nuevo en (16,24) del atlas `tileset_cementerio.png` (4x4 piezas, el mismo orden que `cementerio` y `cripta`), con la casa de Gothic Horror (Legacy Collection, CC0, ya en `graficos/terceros/gothicvania/gothic_horror/tiles.png`):
  - esquinas, bordes, interior y tiras: la pieza del tejado de tablas (x 520-535, y 0-15: tablas arriba y la moldura abajo), que se repite cada 16 px de lado; en los extremos, con el canto oscuro;
  - la columna de la derecha (las paredes de una pieza de ancho sobre las puertas): el pilar de madera (x 528-543, y 32-47), arriba con un remate y abajo con el dintel de la puerta;
  - las 16 piezas son macizas: la colisión de cada celda sigue siendo un cuadrado.
- Solo cambia ese hueco del atlas (comprobado píxel a píxel); el resto, igual.
- `baldosas/cementerio.gd` lo declara: `"casa": [Vector2i(16, 24), Vector2i(4, 2)]` (rampas de `verde`).
- `tiles_cementerio.txt`: `bloques_sala: casa 50 18 64 22`, el tejado (filas 18-20) y las paredes (columnas 50 y 64, filas 21-22).
- Base regenerada: en `Terreno` cambian las 37 celdas de la casa, con las mismas posiciones; `Fondo`, `Plataformas`, `Liquidos`, `Decorado` y los nodos, iguales.
- Ojo al regenerar tras cambiar el atlas: antes hay que correr `godot --headless --import`. Si no, el constructor lee la textura importada vieja y las piezas nuevas salen sin dibujo.
- El suelo de la casa sigue con `cripta` (la tierra sin pasto).

## 2. La puerta (`objetos/entorno/puerta_casa.tscn`, `sistemas/entorno/house_door.gd`)

- `UnderkingdomHouseDoor` (StaticBody2D): el nodo va en el centro del hueco, de una pieza de ancho y cuatro de alto (colisión de 16x64).
- Se abre al acercarse el Player (`open_distance`, 28 px desde su borde) y se cierra al alejarse (`close_margin`, 10 px más, para que no tiemble). Cada cuadro dura `frame_time` (0.05 s). Suena `puerta` (más agudo al abrir y más grave al cerrar).
- El Player nunca choca con ella. A los enemigos los para siempre, abierta o cerrada: su colisión va solo en la capa 9, la de las barreras de enemigos (`UnderkingdomSafeZone.ENEMY_BARRIER_LAYER`).
- Dibujo: `graficos/objetos/puerta_casa.png`, de `herramientas/objetos/generar_puerta_casa.py`. Tres cuadros de 16x64: cerrada, entornada y abierta. Puerta de tablas con dos herrajes y una argolla entre dos jambas, con la paleta de la madera de la casa de Gothic Horror. Al abrirse la hoja se estrecha hacia la bisagra.
  - La bisagra está a la derecha (el lado de dentro de la puerta oeste). Con `hinge_right = false` se voltea (la puerta este).

## 3. La zona segura (`sistemas/entorno/zona_segura.tscn`, `sistemas/entorno/safe_zone.gd`)

- `UnderkingdomSafeZone` (Area2D): rectángulo de `area_size`, centrado en el nodo. Lleva la cuenta de qué Player está dentro; `UnderkingdomSafeZone.shelters(cuerpo)` lo consulta.
- En `enemy_base.gd`, con el Player dentro:
  - `_update_aggro` le quita el aggro y la búsqueda: el enemigo vuelve a su patrulla;
  - `_alert_from_hit` no lo pone en alerta (un golpe desde la puerta no lo atrae);
  - no hay daño de contacto ni de un ataque que ya hubiera empezado.
- `enemy_base.gd` añade la capa 9 a la máscara de todo enemigo en `_enter_tree`, antes de que `encounter_visibility.gd` la guarde. El Player (máscara 3) no la tiene: cruza puertas y barreras como si no estuvieran.
- La vista de los enemigos (`SIGHT_BLOCK_MASK`, capa 1) no cambia: la puerta no tapa la vista; es la zona segura la que hace que no lo persigan.

## 4. En el cementerio (`tiles_cementerio_combate.tscn`)

- `Objetos/PuertaCasaOeste` en (808, 400), columna 50, y `Objetos/PuertaCasaEste` en (1032, 400), columna 64 (`hinge_right = false`), en las filas 23-26.
- `SistemasMapa/ZonaSeguraCasa` en (920, 384), de 240x96: x 50-64, filas 21-26, con las puertas incluidas, para que tampoco le peguen al Player en el umbral.
- `SistemasMapa/BarreraEscaleraCasa`: StaticBody2D de 48x16 en la capa 9, en el hueco de x 56-58 de la fila 27. El Player baja por la escalera a la antecripta como siempre; los murciélagos de abajo no suben a la casa.

## 5. Galería (P71)

- Piso H, a la izquierda de las partículas: "CASA SEGURA". Una muestra del tileset del cementerio (`zona_pruebas_muestra_cementerio_casa`, que escribe `galeria.py`) con la casa a escala real, sus puertas, la zona segura y, fuera a la izquierda, un Vanguardia y un murciélago.

## 6. Comprobado

- Prueba sin ventana en el cementerio, 21 comprobaciones bien:
  - el Player entra por la puerta oeste y sale por la este; la puerta ya está abierta del todo al llegar al umbral y se cierra al alejarse;
  - un Vanguardia que lo ve fuera no pasa de la puerta, deja de perseguirlo y de buscarlo, y no le hace daño dentro ni en el umbral;
  - un murciélago empujado contra cada puerta choca con ella; el Player, empujado igual, no;
  - un murciélago en el hueco de la escalera no sube, y el Player baja por ella.
- Capturas de la casa, las puertas cerradas y abiertas, y el cuarto de la galería.
- `verificar_mundo.py`, 0 errores. El Atlas, publicado de nuevo (cambia la nota del cementerio).
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores nuevos.

## 7. Pendiente

- Jugarla a mano: que las puertas se abren a tiempo corriendo y rodando, y que se entiende que dentro no hay peligro.
- Si se quiere, el suelo de la casa de madera (hoy es la tierra de `cripta`).
