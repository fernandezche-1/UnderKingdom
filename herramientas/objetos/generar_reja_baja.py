#!/usr/bin/env python3
"""Dibuja la reja baja (roll_gate.gd): [H2] del castillo y el pasillo del filo
del infierno.

graficos/objetos/reja_baja.png, 16x64, una pieza por cada reja (su colisión
mide 16x64, cuatro piezas de alto). Antes se dibujaba con las columnas de piedra
del tileset y se veía como un muro: nadie entendía que se pasaba rodando.

Es un rastrillo de hierro que cuelga del techo: un dintel con remaches, tres
barrotes con dos travesaños y puntas abajo. Entre las puntas y el suelo quedan
18 px a la vista (algo más de una pieza): de pie no se cabe (el Player mide
40 px), pero se ve que por abajo hay paso. La colisión no cambia; el hueco solo
se dibuja.

Colores de la paleta del tileset del castillo (los de sus columnas), con un
óxido rojizo en las puntas y bajo los travesaños.

Da lo mismo cada vez que se corre. Para cambiarla se edita este script y se
vuelve a correr; no se retoca a mano.

Uso: python3 herramientas/objetos/generar_reja_baja.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "objetos" / "reja_baja.png"

ANCHO = 16
ALTO = 64

NEGRO = (6, 6, 6, 255)
SOMBRA = (33, 30, 44, 255)
OSCURO = (63, 50, 82, 255)
HIERRO = (84, 83, 125, 255)
LUZ = (133, 123, 164, 255)
BRILLO = (172, 185, 208, 255)
OXIDO = (120, 62, 52, 255)
OXIDO_OSCURO = (78, 40, 40, 255)

# Barrotes de 2 px (columna izquierda en sombra, derecha con luz).
BARROTES = (1, 7, 13)
# Filas de los dos travesaños (2 px de alto cada uno).
TRAVESANOS = (17, 33)
# El dintel ocupa las filas 0-4; los barrotes llegan hasta FIN_BARROTE y
# las puntas acaban en PUNTA. Debajo, hasta la fila 63, queda vacío.
DINTEL = 5
FIN_BARROTE = 41
PUNTA = 45


def pintar(img: Image.Image, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < ANCHO and 0 <= y < ALTO:
        img.putpixel((x, y), color)


def dibujar() -> Image.Image:
    img = Image.new("RGBA", (ANCHO, ALTO), (0, 0, 0, 0))

    # Barrotes, del dintel a la punta.
    for bx in BARROTES:
        for y in range(DINTEL, FIN_BARROTE + 1):
            pintar(img, bx, y, HIERRO)
            pintar(img, bx + 1, y, LUZ)
        # Reflejo cada pocas filas, para que no sea una franja plana.
        for y in range(DINTEL + 3, FIN_BARROTE, 7):
            pintar(img, bx + 1, y, BRILLO)
        # Contorno oscuro a los lados.
        for y in range(DINTEL, FIN_BARROTE + 1):
            pintar(img, bx - 1, y, SOMBRA)
            pintar(img, bx + 2, y, SOMBRA)
        # Punta: se estrecha a 1 px y acaba en óxido.
        pintar(img, bx, FIN_BARROTE + 1, HIERRO)
        pintar(img, bx + 1, FIN_BARROTE + 1, OXIDO)
        pintar(img, bx - 1, FIN_BARROTE + 1, NEGRO)
        pintar(img, bx + 2, FIN_BARROTE + 1, NEGRO)
        pintar(img, bx, FIN_BARROTE + 2, OXIDO)
        pintar(img, bx + 1, FIN_BARROTE + 2, OXIDO_OSCURO)
        pintar(img, bx, FIN_BARROTE + 3, OXIDO)
        pintar(img, bx + 1, FIN_BARROTE + 3, NEGRO)
        pintar(img, bx, PUNTA, OXIDO_OSCURO)

    # Travesaños: cruzan todo el ancho, por encima de los barrotes.
    for ty in TRAVESANOS:
        for x in range(ANCHO):
            pintar(img, x, ty, LUZ)
            pintar(img, x, ty + 1, HIERRO)
            pintar(img, x, ty + 2, SOMBRA)
        # Remaches donde cruzan los barrotes.
        for bx in BARROTES:
            pintar(img, bx + 1, ty, BRILLO)
        # Óxido que chorrea bajo el travesaño.
        pintar(img, 4, ty + 3, OXIDO_OSCURO)
        pintar(img, 10, ty + 3, OXIDO_OSCURO)
        pintar(img, 10, ty + 4, OXIDO_OSCURO)

    # Dintel: la viga de la que cuelga, pegada al techo.
    for x in range(ANCHO):
        pintar(img, x, 0, NEGRO)
        pintar(img, x, 1, OSCURO)
        pintar(img, x, 2, HIERRO)
        pintar(img, x, 3, OSCURO)
        pintar(img, x, 4, NEGRO)
    for x in (2, 8, 14):
        pintar(img, x, 2, BRILLO)
    pintar(img, 0, 2, SOMBRA)
    pintar(img, ANCHO - 1, 2, SOMBRA)

    return img


def main() -> None:
    DESTINO.parent.mkdir(parents=True, exist_ok=True)
    dibujar().save(DESTINO)
    print(f"Escrita {DESTINO.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
