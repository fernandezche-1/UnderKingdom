# Cómo hacer un nivel con tiles

Un nivel se dibuja como una imagen pequeña en la que **cada píxel es una pieza de 16 x 16 px** del juego, y cada color significa una cosa (suelo, plataforma, enemigo, cofre...). El constructor convierte esa imagen en una escena de Godot con tiles, colisiones, enemigos y sistemas listos para jugar.

También se puede escribir el nivel con letras en un `.txt`, como `zona_pruebas.txt` o los ASCII de `macro/zonas/`: cada letra es una pieza. Las letras y los colores significan lo mismo.

Ejemplo completo con PNG: `mapas/fuentes/tog/historicos/mapas_viejos/ejemplo_nivel.txt` + `ejemplo_nivel.png` (apartado en P72 con `ejemplo_cueva.txt`; su `escena:` apunta a un directorio histórico, así que el constructor no lo regenera en su sitio).

## 1. Dibujar el nivel
1. Crear una imagen nueva en Aseprite, Piskel, GIMP, Krita o Paint.
   - Cada **pantalla del juego son 30 x 17 píxeles** (480 x 270 px).
   - Un nivel de cuatro pantallas a lo ancho mide unos 120 x 17.
   - El nivel tiene que medir **al menos 30 x 17**; si es más pequeño, se ve fuera del mapa.
2. **Cargar la paleta.** `paleta_niveles.gpl` sirve en Aseprite, GIMP, Krita y Piskel. En Paint hay que escribir los colores a mano con la tabla de abajo.
3. **Dibujar con el lápiz de 1 píxel, sin suavizado ni degradados.** El color tiene que ser exactamente el de la paleta. Si no lo es, el constructor dice en qué coordenadas está el píxel equivocado.
4. Blanco o transparente = vacío.
5. Guardar como PNG en esta carpeta (`mapas/fuentes/`).

## 2. Reglas al dibujar
- **Bordes del nivel.** Rodear el nivel de bloques negros, salvo donde haya salidas.
- **Qué se apoya en el suelo.** El Player, los enemigos, el cofre, el fuego y el checkpoint se dibujan en el píxel **justo encima del suelo**. Los pinchos también, encima del bloque sobre el que están.
- **Monedas y pociones** pueden ir flotando.
- **Decorados grandes** (árbol, estantería, tienda): el píxel marca su pieza de **abajo a la izquierda**.
- **Escaleras.** El Player mide 20 px y su caja está corrida 7 px a la izquierda de su origen. Para que suba y salga arriba sin atascarse:
  - libres las dos columnas vecinas (izquierda y derecha) en todo el tramo de la escalera;
  - tres filas libres encima de la escalera;
  - si atraviesa un piso, un hueco de tres piezas en ese piso, con la escalera en la del medio.
- **Salidas.** Una columna de 2 o 3 píxeles azules (siguiente) o morados (anterior) en el borde izquierdo o derecho. El Player llega a cada mapa dos piezas hacia dentro de la salida, así que no vuelve a cruzarla sin querer.
- **Inicio del Player.** Tiene que haber exactamente un píxel de inicio (`P`).

## 3. Crear el archivo del nivel
Un `.txt` con el mismo nombre, con las opciones:

```
escena: res://mapas/tog/mi_nivel.tscn
imagen: mapas/fuentes/mi_nivel.png
tileset: mazmorra
bloques: ladrillo
fondo: cueva
siguiente: res://mapas/tog/otro_nivel.tscn
anterior: res://mapas/tog/nivel_previo.tscn
cofre_monedas: 3
cofre_pociones: 1
```

| Opción | Qué hace |
|---|---|
| `escena` | Destino del nivel. Los nombres `tiles_*` van en `res://mapas/tng/` y los demás en `res://mapas/tog/`. El constructor excluye las carpetas históricas y solo sobrescribe escenas que él mismo generó. |
| `imagen` | El PNG del nivel. Si en vez de imagen se escribe el mapa con letras después de una línea `---`, se omite. |
| `tileset` | Qué juego de piezas usar: `mazmorra`, `cementerio` (el de mazmorra más piezas de Gothicvania Cemetery y de Gothic Horror, P73; en él `T` es una lápida, `g` puntas de pasto, `r` zarzas, `E` calaveras amontonadas 2x3, y las letras del castillo son otras piezas: `K` cruz 2x3, `Q` lápida inclinada 2x3, `D` árbol muerto 11x8, `O` arbusto con cruz 5x5, `A` gárgola 2x3, `n` calaveras en la pared 2x2, `U` arco con calavera 2x3 y `V` nicho con llama 2x4, que da luz; además el estilo de bloques `cripta` y las paredes `tierra` y `ladrillo`) o `castillo` (el de mazmorra más el muro de ladrillo morado de Raou; en él `T` es una armadura 2x2, `h` un estandarte 1x2, `g` una cadena 1x2, `r` una ventana en arco 2x2, `C` una puerta en arco 2x3, `E` una estantería 2x2 y `f` unas rejas de celda 2x2; el estandarte y la cadena cuelgan del techo: su letra va dos piezas debajo de él; además las letras propias `A`, `D`, `O`, `Q`, `w`, `K`, `U`, `l`, `n`, `y` y `V` de la tabla de la sección 5, y las paredes de `fondo_sala`) o `calabozo` (el de castillo más el Dungeon Tile Set de la prisión, P73; en él `t` es la antorcha de Raou, `g` una cadena 1x2, `h` una jaula 2x2, `b` y `x` barril y caja del pack, `r` la rejilla redonda del desagüe 2x2 y `C` una telaraña 4x1; la cadena, la jaula y la telaraña cuelgan del techo; `f`, `E` y `T` son las del castillo; las plataformas `=` son una viga de madera y el cofre `c` es el del castillo, P79) o `minas` (el de mazmorra más la roca, la viga y los muros de PixelFantasy Caves, P73; en él `K` es un entibado 3x3, `U` una boca de galería 3x4, `T` una estalagmita 3x4 e `y` una estalactita 3x4 que cuelga del techo; las plataformas `=` son una viga de madera, la escalera es la de madera del calabozo y el cofre `c` es el del castillo; además las paredes `galeria` y `ladrillo`) o `mazmorra_reina` (el de mazmorra más la piedra verde, la pasarela y las paredes del Old Dark Castle de la Legacy, P73; en él `g` es una cadena 1x4 que cuelga del techo, `U` un arco del desagüe 6x3 y `w` una reja de celda 2x2; las plataformas `=` son una pasarela de madera, la escalera es la de madera del calabozo y el cofre `c` es el del castillo; además las paredes `piedra` y `cloaca`) o `ruina` (el de mazmorra más los cantos y el muro de ladrillo roto de Caverns de la Legacy, teñidos de frío, P73; en él `V` es una hornacina con llama rosa 2x2, que da luz, `U` un contrafuerte 4x3 y `n` unos pedruscos caídos 2x2; las plataformas `=` son una repisa de piedras, la escalera es la de madera del calabozo y el cofre `c` es el del castillo; además la pared `ruina`) o `profundidades` (el de mazmorra más los cantos de Caverns de la Legacy en su morado, el ladrillo y el horno de Gothic Horror teñidos de rojo, P73; en él `r` son las ascuas, `V` un horno con chimenea 2x6, que da luz, `U` un arco con cara de demonio 2x3 y `n` un montón de calaveras 2x3; las plataformas `=` son una repisa de piedras, la escalera es la de madera del calabozo y el cofre `c` es el del castillo; además las paredes `basalto` y `ladrillo`). Cada tileset es un archivo en `herramientas/constructor_mapas/baldosas/`. |
| `bloques` | Estilo de los bloques. En mazmorra: `verde`, `verde_claro`, `ladrillo`, `violeta`, `oro`, `oliva` o `madera`. En cementerio, además, `cementerio` (con pasto, para el exterior) y `cripta` (tierra con calaveras sin pasto; sus plataformas `=` son la repisa de piedra); en castillo, `castillo`; en calabozo, `castillo` y `calabozo`, en minas, `minas` (la roca marrón, sin rampas propias), en mazmorra_reina, `mazmorra_reina` (la piedra verde con el remate de musgo, sin rampas propias), en ruina, `ruina` (los cantos morados teñidos de frío, sin rampas propias), y en profundidades, `profundidades` (los mismos cantos en su morado, sin rampas propias). |
| `fondo` | Pared detrás de todo: `cueva`, `castillo` (ladrillo oscuro, con los tilesets castillo y calabozo), `calabozo` (pared oscura del Dungeon Tile Set, solo con el tileset calabozo), `galeria` (roca con el marco de postes y viga, solo con el tileset minas), `piedra` (ladrillo verde oscuro con pilastra, solo con el tileset mazmorra_reina), `ruina` (muro de ladrillo roto, solo con el tileset ruina), `basalto` (los cantos oscurecidos, solo con el tileset profundidades) o `ninguno`. |
| `fondo_sala` | Otra pared en un rectángulo de piezas, bordes incluidos: `fondo_sala: libros 1 7 35 22` (pared, x0, y0, x1, y1). Se repite, una línea por sala; si dos se pisan, gana la de más abajo. El patrón cuenta desde la esquina del mapa, así una sala hecha con dos rectángulos casa sin costura. `ninguno` deja esas celdas sin pared, para ver el `parallax` solo ahí (las almenas del castillo). Paredes del tileset castillo (P73): `piedra_oscura`, `piedra`, `piedra_clara`, `madera`, `madera_oscura`, `columnas`, `marco`, `arcada` (6x8), `ladrillo` y `libros` (estanterías). Paredes del tileset cementerio (P73): `tierra` (lo excavado) y `ladrillo` (lo construido). Paredes del tileset minas (P73): `galeria` (lo excavado) y `ladrillo` (lo construido). Paredes del tileset mazmorra_reina (P73): `piedra` (celdas, torre y salas) y `cloaca` (la misma, oscurecida: desagües, fosa, huida y pozos). Pared del tileset ruina (P73): `ruina` (lo construido; lo natural va con `ninguno`). Paredes del tileset profundidades (P73): `basalto` (lo excavado) y `ladrillo` (lo construido, teñido de rojo). |
| `bloques_sala` | Otro estilo de bloques en un rectángulo de piezas, bordes incluidos: `bloques_sala: cripta 20 29 119 89` (estilo, x0, y0, x1, y1). Se repite como `fondo_sala` y, si dos se pisan, gana la de más abajo. Cambia los bloques, las rampas y las plataformas `=` de ese rectángulo; las colisiones son las mismas, porque todos los juegos de bloques son macizos. Sin esta opción el constructor genera lo mismo que antes (P73). |
| `parallax` | Imágenes de fondo que se mueven más lento, de la más lejana a la más cercana: `fondos/cielo.png 0.05; fondos/nubes.png 0.2`. El número es la velocidad horizontal (0 = quieta, 1 = como el mapa). Si la imagen es más baja que la pantalla (270 px), se agrega `x2` para dibujarla al doble: `fondos/cielo.png 0.05 x2`. En vertical cada imagen recorre el mapa: se ve su borde de arriba con la cámara arriba del todo y el de abajo con la cámara abajo. Necesita `fondo: ninguno` o un `fondo_sala` con `ninguno`. |
| `siguiente` / `anterior` | Mapa al que llevan las salidas azules / moradas. Por defecto se llega a su spawn `DesdeAnterior` / `DesdeSiguiente`, que el constructor crea solo. Para llegar a otro spawn: `res://mapas/tng/tiles_castillo_combate.tscn#SpawnInicio`. |
| `cofre_monedas`, `cofre_pociones` | Botín de cada cofre del nivel (por defecto 3 y 1). |
| `jugador` | Escena del Player que se pone en la `P`. Por defecto `res://personajes/jugador/player.tscn`; el calabozo usa `res://personajes/jugador/prisn.tscn`, el protagonista sin espada. |
| `depuracion` | `si` activa las teclas de prueba del Player (R reaparecer, H/J daño, K morir) y su panel de depuración. Solo para mapas de prueba como `zona_pruebas`; por defecto `no`. Para probar los niveles de la ruta está el Modo dev (tecla º). |
| `muestra` | `si` genera solo las capas de piezas, las escaleras y las zonas de muerte, sin Player, `MapBounds` ni spawns, y no pide la `P`. Es para las muestras de tileset que la galería de la zona de pruebas instancia en su piso D (P73); las escribe `herramientas/zona_pruebas/galeria.py`. Por defecto `no`. |

## 4. Generar el nivel
Desde la carpeta del proyecto:

```
~/.local/bin/godot --headless res://herramientas/constructor_mapas/construir_mapa.tscn -- mapas/fuentes/mi_nivel.txt
```

Después se abre `mapas/tog/mi_nivel.tscn` en Godot y se juega con F6. Las teclas de prueba (R reaparecer, H/J daño, K morir) están activas en los niveles generados.

Para ajustar el nivel hay dos caminos:
- **Cambiar el PNG y volver a generarlo** (recomendado). Lo que se haya pintado a mano en Godot se pierde.
- **Pintar tiles directamente en Godot.** En ese caso ya no se vuelve a generar desde el PNG.

Otras órdenes:
- `-- --paleta` vuelve a escribir `paleta_niveles.gpl` y `paleta_niveles.png`.
- `-- --a-png mapas/fuentes/mapa.txt` convierte un mapa de letras en PNG para seguir dibujándolo.
- `-- --desde-mapa res://mapas/tog/historicos/mapas_viejos/ruina.tscn mapas/fuentes/mi_nivel.png` calca un mapa hecho a mano (ver sección 7).

## 7. Rehacer con tiles un mapa hecho a mano
Los mapas de `fondos/` (casa, cementerio, ruina...) ya tienen sus colisiones probadas jugando. El constructor puede calcarlas como dibujo de piezas para empezar un nivel con tiles con la misma forma:

```
~/.local/bin/godot --headless res://herramientas/constructor_mapas/construir_mapa.tscn -- --desde-mapa res://mapas/tog/historicos/mapas_viejos/primer_boss_mundo_1.tscn mapas/fuentes/mi_nivel.png
```

- Cada pieza de 16 x 16 que las colisiones sólidas cubren a la mitad o más pasa a bloque. Las orillas en diagonal pasan a rampas.
- Las colisiones one-way pasan a plataformas `=`, las zonas de escalera a `H`, y los enemigos que tienen letra a su letra, sobre el suelo.
- La P sale del `SpawnInicio`, del Player del mapa o del inicio de la ruta de prueba.
- Los escalones de una pieza llevan una rampa delante para subirlos caminando.
- El nivel queda cerrado por los lados y por abajo.
- Los jefes y personajes sin letra no se calcan; el constructor dice cuáles quedaron fuera.

El mapa original no se toca. El PNG es un punto de partida: faltan las salidas, el checkpoint, los cofres, las trampas y los decorados, y conviene revisar que cada zona tenga por dónde entrar y salir. Las escaleras del dibujo del fondo no son colisiones, así que no se calcan.

## 5. Colores y letras

| Letra | Color | RGB | Qué es |
|---|---|---|---|
| `.` | #ffffff | 255, 255, 255 | vacío (también transparente) |
| `#` | #000000 | 0, 0, 0 | bloque sólido (esquinas y bordes automáticos) |
| `/` | #404040 | 64, 64, 64 | rampa que sube a la derecha |
| `\` | #808080 | 128, 128, 128 | rampa que sube a la izquierda |
| `=` | #00ff00 | 0, 255, 0 | plataforma de una vía (se baja con S) |
| `~` | #ff0000 | 255, 0, 0 | lava (mata) |
| `^` | #ff80c0 | 255, 128, 192 | pinchos (matan) |
| `F` | #ff8000 | 255, 128, 0 | trampa de fuego (quema ¼ de corazón cada ½ s) |
| `%` | #0080ff | 0, 128, 255 | agua (decorativa) |
| `H` | #8b4513 | 139, 69, 19 | escalera (se trepa con W/S) |
| `P` | #00ffff | 0, 255, 255 | inicio del Player |
| `>` | #0000ff | 0, 0, 255 | salida al mapa siguiente |
| `<` | #8000ff | 128, 0, 255 | salida al mapa anterior |
| `S` | #007000 | 0, 112, 0 | checkpoint (fogata; al morir se reaparece aquí) |
| `c` | #c06000 | 192, 96, 0 | cofre (se abre con E) |
| `$` | #ffd700 | 255, 215, 0 | moneda |
| `!` | #ff00ff | 255, 0, 255 | poción |
| `v` | #800000 | 128, 0, 0 | Vanguardia |
| `a` | #808000 | 128, 128, 0 | Aprendis |
| `k` | #008080 | 0, 128, 128 | kolbo |
| `j` | #000080 | 0, 0, 128 | kolbo2 (rápido) |
| `q` | #800080 | 128, 0, 128 | kolbo3 (resistente) |
| `d` | #c00060 | 192, 0, 96 | diablillo (vuela y lanza fuego) |
| `M` | #503000 | 80, 48, 0 | mino |
| `m` | #402060 | 64, 32, 96 | murciélago (vuela y embiste; se dibuja donde flota) |
| `e` | #d0d0b0 | 208, 208, 176 | esqueleto (mazmorra, profundidad 3; camina y da un tajo con el hacha) |
| `u` | #706050 | 112, 96, 80 | esqueleto de tumba (enterrado hasta que el Player se acerca) |
| `G` | #b0b0d0 | 176, 176, 208 | Guardia del castillo (se cubre con el escudo) |
| `R` | #b07050 | 176, 112, 80 | rata (calabozo, profundidad 0) |
| `L` | #40c0a0 | 64, 192, 160 | slime (calabozo, profundidad 0; escupe) |
| `B` | #a040a0 | 160, 64, 160 | murciélago grande (calabozo, profundidad 0; embiste; se dibuja donde flota) |
| `o` | #485060 | 72, 80, 96 | cuervo (cementerio, profundidad 1, exterior; vuela y se lanza en picado; se dibuja donde flota) |
| `N` | #a0e0ff | 160, 224, 255 | ánima (cementerio, profundidad 1, cripta honda; duerme como una brizna, aparece al acercarse y embiste; se dibuja donde flota) |
| `p` | #50f0d0 | 80, 240, 208 | ojo volador (minas, profundidad 2; vuela y embiste; se dibuja donde flota) |
| `s` | #608030 | 96, 128, 48 | sapo de la cueva (minas, profundidad 2; avanza a saltos y da un lengüetazo) |
| `i` | #903020 | 144, 48, 32 | Mimic (minas, profundidad 2; duerme como un cofre cerrado y despierta al acercarse) |
| `W` | #507050 | 80, 112, 80 | ogro (mazmorra, profundidad 3; golpe lento de maza) |
| `X` | #ff5030 | 255, 80, 48 | calavera de fuego (mazmorra, profundidad 3; vuela y embiste; se dibuja donde flota) |
| `J` | #587898 | 88, 120, 152 | lobo de la escarcha (ruina, profundidad 4; corre, avisa y se lanza a ras de suelo) |
| `Z` | #e8f4f8 | 232, 244, 248 | ave de las nieves (ruina, profundidad 4; vuela y embiste; se dibuja donde flota) |
| `I` | #e04020 | 224, 64, 32 | bestia infernal (profundidades, profundidad 5; casi quieta en el suelo, escupe una bola de fuego) |
| `Y` | #203040 | 32, 48, 64 | pesadilla (profundidades, profundidad 5; patrulla el suelo, avisa y embiste lejos; se esquiva rodando) |
| `z` | #e0407a | 224, 64, 122 | alma condenada (infierno, solo allí; flota, avisa y embiste; se dibuja donde flota) |
| `t` | #ffc090 | 255, 192, 144 | antorcha |
| `f` | #c03000 | 192, 48, 0 | fogata (decorado) |
| `b` | #a08060 | 160, 128, 96 | barril |
| `x` | #e0b060 | 224, 176, 96 | caja (decorado) |
| `h` | #c0ffc0 | 192, 255, 192 | hongos |
| `g` | #60c060 | 96, 192, 96 | pasto (en `mazmorra_reina`, cadena 1x4; cuelga: su letra va cuatro piezas debajo del techo) |
| `r` | #c0c0ff | 192, 192, 255 | cristales; ojo en la carne (`infierno`, 2x2, da luz verde) |
| `T` | #206020 | 32, 96, 32 | árbol (2x3 piezas); estalagmita (`minas`, 3x4) |
| `E` | #604080 | 96, 64, 128 | estantería (3x3 piezas; en `cementerio`, calaveras amontonadas 2x3) |
| `C` | #e0e0a0 | 224, 224, 160 | tienda de campaña (3x2 piezas) |
| `A` | #7090b0 | 112, 144, 176 | armero (`castillo`, 2x3 piezas); gárgola (`cementerio`, 2x3) |
| `D` | #f0f0f0 | 240, 240, 240 | trofeo de cráneo de dragón (`castillo`, 3x3 piezas); árbol muerto (`cementerio`, 11x8) |
| `O` | #90a040 | 144, 160, 64 | estante con provisiones (`castillo`, 2x3 piezas); arbusto con cruz (`cementerio`, 5x5) |
| `Q` | #d0a070 | 208, 160, 112 | cuadro (`castillo`, 2x2 piezas); lápida inclinada (`cementerio`, 2x3) |
| `w` | #a0c0e0 | 160, 192, 224 | ventana de celosía (`castillo`, 3x3 piezas); reja de celda (`mazmorra_reina`, 2x2) |
| `K` | #8080a0 | 128, 128, 160 | columna alta (`castillo`, 2x7 piezas); cruz de piedra (`cementerio`, 2x3); entibado (`minas`, 3x3) |
| `U` | #b06080 | 176, 96, 128 | tapiz (`castillo`, 2x3 piezas); arco con calavera (`cementerio`, 2x3); boca de galería (`minas`, 3x4); arco del desagüe (`mazmorra_reina`, 6x3); contrafuerte (`ruina`, 4x3); arco con cara de demonio (`profundidades`, 2x3); herida (`infierno`, 3x2) |
| `l` | #805030 | 128, 80, 48 | estantería alta (solo `castillo`, 2x3 piezas) |
| `n` | #a07040 | 160, 112, 64 | mesa con frascos (`castillo`, 2x1 piezas); calaveras en la pared (`cementerio`, 2x2); pedruscos caídos (`ruina`, 2x2); montón de calaveras (`profundidades`, 2x3); pústula (`infierno`, 2x2) |
| `y` | #ffe060 | 255, 224, 96 | lámpara colgante (`castillo`, 1x1; cuelga: su letra va justo debajo del techo); estalactita (`minas`, 3x4; cuelga: su letra va cuatro piezas debajo del techo); colmillos (`infierno`, 3x3; cuelgan: su letra va tres piezas debajo del techo) |
| `V` | #60a0a0 | 96, 160, 160 | mostrador con frascos (`castillo`, 2x2 piezas); nicho con llama (`cementerio`, 2x4, da luz); hornacina con llama rosa (`ruina`, 2x2, da luz); horno con chimenea (`profundidades`, 2x6, da luz) |

La lava (`~`) y el agua (`%`) van en la capa `Liquidos`, con el shader `sistemas/entorno/liquidos.gdshader` (ondas, brillo de la lava, reflejo del agua; P80, sección 13), que el constructor le pone solo. El cuerpo del agua tiene una pieza de hondo: en una más honda el reflejo se repetiría en cada fila.

## 6. Si me pasan un boceto en vez del PNG
Una foto de papel cuadriculado o una captura de un juego de referencia también sirve. Conviene que traiga:
- **Tamaño y piezas:** el tamaño aproximado en pantallas y qué es cada cosa (suelo, plataformas, pozos, escaleras).
- **Conexiones:** dónde empieza el Player y dónde están las salidas, y a qué mapas llevan.
- **Contenido:** qué enemigos van y dónde, y dónde hay cofres, monedas, pociones, checkpoints y trampas.
- **Ambiente:** el tileset o estilo de bloques.
- **Historia:** si hay una escena con diálogo, su guion.

Con eso se pasa a PNG, se genera el nivel y se revisa jugando.

## 8. Integrar un paquete de arte
1. El ZIP se descomprime en una carpeta aparte, nunca encima del proyecto.
2. **Revisar la licencia** y anotarla en un `ORIGEN.txt`, como en `graficos/terceros/plataformas_mazmorra/ORIGEN.txt`. El paquete va a `graficos/terceros/<paquete>/`, con solo lo que se use; el resto, a `rd/graficos/<paquete>/` (P72).
3. **Medir el tamaño de tile.** Si es de 16 px, entra directo. Si es de otro tamaño, el nivel usa esa cuadrícula sin escalar a medias; el constructor toma el tamaño del archivo del tileset.
4. **Crear `herramientas/constructor_mapas/baldosas/<nombre>.gd`** copiando `mazmorra.gd`, y ubicar en el PNG:
   - el juego de bloques de 4x4 (esquinas, bordes e interior en 3x3, columna a la derecha y plataformas abajo) y las rampas;
   - los decorados y las piezas animadas;
   - los líquidos y la escalera;
   - la pieza del checkpoint y el fondo.

   Si el paquete no trae ese juego de 4x4, se arma un atlas nuevo copiando sus piezas, sin dibujar arte nuevo; mejor con un script que lo rehaga, como `herramientas/constructor_mapas/atlas_calabozo.py`.

   Si las plataformas `=` no deben ser la fila de tiras del juego de bloques (una viga fina, por ejemplo), el tileset añade `"plataformas": Vector2i(x, y)`: sus tres piezas en fila (izquierda, medio, derecha) llevan la colisión de una vía aunque sus esquinas no sean opacas. Si solo un estilo de bloques tiene otras plataformas, se ponen como tercer elemento de ese estilo: `"cripta": [juego, rampas, plataformas]` (la repisa del cementerio).

   Si el tema pide otro cofre, el tileset añade `"cofre": "res://objetos/entorno/<cofre>.tscn"` (una escena con `chest_interactable.gd`, como `cofre_madera.tscn` del castillo); sin esa clave, `c` pone `cofre.tscn`. Las letras de decorado que un tileset no define no dibujan nada.
5. **Probarlo** en el piso D de la galería de la zona de pruebas: un cuarto en `herramientas/zona_pruebas/galeria.py` con su muestra (`muestra_tileset`), que se genera con la opción `muestra: si`.
6. **Letras y colores nuevos:** si trae decorados o enemigos sin letra, se agregan a `COLORS` / `ENEMIES` del constructor. Después se regenera la paleta (`-- --paleta`) y se actualiza la tabla de la sección 5.
7. **Enemigos:** escena con `enemy_base.gd` y sus valores (cuadros de golpe, hitbox, `collision_layer = 5`), siguiendo el patrón de `kolbo` y `mino`. Se prueban en la zona de pruebas (`zona_pruebas_combate.tscn`).

## 9. Límites del constructor
- **Pinchos:** son estáticos (un recorte de `spike Trap5.png`) y matan al tocarlos. No hay versión animada ni de daño parcial.
- **Salidas:** si un mapa tiene varias salidas en la misma dirección, todas comparten el mismo spawn de llegada.
- **Enemigos:** siempre a la escala de su escena.
- **Parallax:** se vio en capturas a 480 x 270, pero falta verlo en movimiento.
- **Arte:** no se dibuja pixel art nuevo; los niveles se arman con piezas de los paquetes.
