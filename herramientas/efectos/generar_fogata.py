#!/usr/bin/env python3
"""Dibuja la fogata de los checkpoints apagada y prendiendo (P80, sección 12).

fogata_checkpoint.png: una tira horizontal de cuadros de 16x16, la medida de
una pieza, con los colores de la fogata del atlas (pieza 27,4, la misma en
todos los tilesets):

- cuadros 0 y 1, "apagada": los troncos con unas brasas que laten y un hilo
  de humo que sube;
- cuadros 2 a 6, "prende": las brasas cogen, la llama crece, pasa de largo con
  el centro blanco y se asienta en la forma del primer cuadro de la pieza.

Al acabar de prender, el checkpoint vuelve a poner la pieza animada del atlas,
así que el último cuadro tiene que enlazar con ella.

Sin semitransparencias. Uso: python3 herramientas/efectos/generar_fogata.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "efectos" / "fogata_checkpoint.png"
ATLAS = RAIZ / "graficos" / "terceros" / "plataformas_mazmorra" / "dungeontilesetfull.png"

LADO = 16

# Colores de la fogata del atlas, y tres más para las brasas y el centro.
COLORES = {
    "#": (52, 30, 51, 255),     # tronco oscuro
    "l": (101, 61, 76, 255),    # tronco claro (y el humo)
    "R": (255, 50, 0, 255),     # llama
    "Y": (255, 183, 112, 255),  # centro de la llama
    "W": (255, 244, 224, 255),  # centro blanco, al pasarse de largo
    "e": (128, 26, 16, 255),    # brasa apagada
    "E": (214, 52, 18, 255),    # brasa viva
}

TRONCOS = [
    "...l#####l##....",
    "..l###lllll#ll..",
]


def cuadro(filas: dict[int, str], troncos: list[str] | None = None) -> list[str]:
    """Cuadro de 16 filas: las filas dadas, los troncos abajo y el resto vacío."""
    salida = ["." * LADO for _ in range(LADO)]
    for y, fila in filas.items():
        salida[y] = fila
    salida[14], salida[15] = troncos or TRONCOS
    for fila in salida:
        assert len(fila) == LADO, fila
    return salida


APAGADA = [
    cuadro({
        9: ".........l......",
        11: "........l.......",
        13: "......e.E.......",
    }, ["...l#E##el##....", TRONCOS[1]]),
    cuadro({
        8: "........l.......",
        10: ".........l......",
        13: "......E.e.......",
    }, ["...l#e##El##....", TRONCOS[1]]),
]

PRENDE = [
    # Las brasas cogen.
    cuadro({
        11: "........E.......",
        12: ".......R........",
        13: "......RYR.E.....",
    }, ["...l#E##El##....", TRONCOS[1]]),
    # Llama pequeña.
    cuadro({
        9: "........R.......",
        10: ".......R........",
        11: "......RR........",
        12: "......RYR.......",
        13: ".....RRYYR......",
    }),
    # Llama mediana.
    cuadro({
        6: "..........R.....",
        7: "........R.......",
        8: ".......RR.......",
        9: ".......RRR......",
        10: "......RRYR......",
        11: "......RYYRR.....",
        12: ".....RRYYRR.....",
        13: ".....RYYYYRR....",
    }),
    # Se pasa de largo: alta, ancha y con el centro blanco.
    cuadro({
        0: "...........R....",
        1: ".......R........",
        3: "........R.......",
        4: ".......RR.......",
        5: ".......RRR......",
        6: "......RRYR......",
        7: "......RYYRR.....",
        8: ".....RRYYRR.....",
        9: ".....RYYWYRR....",
        10: "....RRYWWYRR....",
        11: "....RYYWWYYR....",
        12: "....RYYWWYYRR...",
        13: "....RRYYYYYRR...",
    }),
    # Se asienta: casi el primer cuadro de la pieza, con el centro algo mayor.
    cuadro({
        2: "..........R.....",
        4: "........R.......",
        6: ".......R........",
        7: ".......RR.......",
        8: "........RR......",
        9: ".......RRRR.....",
        10: "......RRYRR.....",
        11: ".....RRYYRR.....",
        12: ".....RYYYRR.....",
        13: ".....RRYYRRR....",
    }),
]

CUADROS = APAGADA + PRENDE


def comprobar_troncos() -> None:
    """Los troncos tienen que ser los de la pieza del atlas, para que no salten
    al cambiar del sprite a la pieza."""
    atlas = Image.open(ATLAS).convert("RGBA")
    pieza = atlas.crop((27 * LADO, 4 * LADO, 28 * LADO, 5 * LADO))
    for y in (14, 15):
        for x in range(LADO):
            color = pieza.getpixel((x, y))
            esperado = COLORES.get(TRONCOS[y - 14][x], (0, 0, 0, 0))
            if color[3] == 0 and esperado[3] == 0:
                continue
            assert color == esperado, f"troncos distintos de la pieza en ({x}, {y}): {color} != {esperado}"


def main() -> None:
    comprobar_troncos()
    hoja = Image.new("RGBA", (LADO * len(CUADROS), LADO), (0, 0, 0, 0))
    for indice, filas in enumerate(CUADROS):
        for y, fila in enumerate(filas):
            for x, letra in enumerate(fila):
                if letra != ".":
                    hoja.putpixel((indice * LADO + x, y), COLORES[letra])
    DESTINO.parent.mkdir(parents=True, exist_ok=True)
    hoja.save(DESTINO)
    print(f"{DESTINO.relative_to(RAIZ)}: {len(CUADROS)} cuadros de {LADO}x{LADO} "
          f"({len(APAGADA)} apagada, {len(PRENDE)} prende)")


if __name__ == "__main__":
    main()
