#!/usr/bin/env python3
"""Dibuja la puerta de madera de las zonas seguras (house_door.gd, P81): la
casa del sepulturero del cementerio.

graficos/objetos/puerta_casa.png, 48x64: tres cuadros de 16x64 (una pieza de
ancho y cuatro de alto, el hueco de las puertas de la casa), de izquierda a
derecha cerrada, entornada y abierta. La bisagra va a la derecha (el lado de
dentro de la puerta oeste); la puerta este se voltea.

Es una puerta de tablas con dos herrajes y una argolla, entre dos jambas. Al
abrirse, la hoja gira hacia dentro y se ve cada vez más estrecha, pegada a la
bisagra; el hueco que deja queda transparente (se ve lo de detrás). Colores de
la madera de la casa de Gothic Horror (los del tejado y los pilares de
atlas_cementerio.py) y el hierro de la reja baja.

Da lo mismo cada vez que se corre. Para cambiarla se edita este script y se
vuelve a correr; no se retoca a mano.

Uso: python3 herramientas/objetos/generar_puerta_casa.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "objetos" / "puerta_casa.png"

ANCHO = 16
ALTO = 64
CUADROS = 3

LUZ = (126, 94, 63, 255)
MADERA = (102, 75, 51, 255)
ROJIZO = (82, 46, 50, 255)
SOMBRA = (50, 32, 44, 255)
NEGRO = (24, 16, 24, 255)
HIERRO = (63, 50, 82, 255)
HIERRO_LUZ = (133, 123, 164, 255)

# Jambas: las dos columnas de cada lado, siempre a la vista.
JAMBA = 2
# Herrajes (2 px de alto) y argolla.
HERRAJES = (9, 50)
ARGOLLA_Y = 30


def pintar(img: Image.Image, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def jambas(img: Image.Image, ox: int) -> None:
    for y in range(ALTO):
        pintar(img, ox, y, SOMBRA)
        pintar(img, ox + 1, y, ROJIZO)
        pintar(img, ox + ANCHO - 2, y, ROJIZO)
        pintar(img, ox + ANCHO - 1, y, SOMBRA)
    # Umbral: una tabla oscura en el suelo.
    for x in range(ANCHO):
        pintar(img, ox + x, ALTO - 1, SOMBRA)


def hoja(img: Image.Image, ox: int, ancho: int, sombra: int) -> None:
    """Hoja de `ancho` px pegada a la bisagra (a la derecha, junto a la jamba).
    `sombra` oscurece las tablas al girar (0, 1 o 2 pasos)."""
    tonos = [LUZ, MADERA, ROJIZO, SOMBRA]
    x1 = ANCHO - JAMBA          # primera columna de la jamba derecha
    x0 = x1 - ancho
    y0, y1 = 1, ALTO - 2
    for x in range(x0, x1):
        # Tablas de 4 px a lo ancho de la hoja cerrada; al girar se estrechan.
        pos = (x - x0) * 12 // ancho
        borde = pos % 4 == 3
        tono = tonos[min(sombra + (2 if borde else 1 if pos % 4 == 0 else 0), 3)]
        if pos % 4 == 1 and sombra == 0:
            tono = MADERA
        for y in range(y0, y1):
            pintar(img, ox + x, y, tono)
        # Vetas sueltas, siempre en el mismo sitio.
        for y in range(y0 + 5 + (pos * 7) % 11, y1 - 3, 17):
            pintar(img, ox + x, y, tonos[min(sombra + 2, 3)])
    # Contorno de la hoja.
    for y in range(y0, y1):
        pintar(img, ox + x0, y, SOMBRA)
    for x in range(x0, x1):
        pintar(img, ox + x, y0, SOMBRA)
        pintar(img, ox + x, y1 - 1, SOMBRA)
    # Herrajes de hierro con remaches.
    for hy in HERRAJES:
        for x in range(x0 + 1, x1):
            pintar(img, ox + x, hy, HIERRO_LUZ if sombra == 0 else HIERRO)
            pintar(img, ox + x, hy + 1, HIERRO)
        for x in range(x0 + 2, x1, 4):
            pintar(img, ox + x, hy, NEGRO)
    # Argolla, del lado de la cerradura (lejos de la bisagra).
    if ancho >= 8:
        ax = x0 + 2
        for dx, dy in ((1, 0), (0, 1), (2, 1), (0, 2), (2, 2), (1, 3)):
            pintar(img, ox + ax + dx, ARGOLLA_Y + dy, HIERRO_LUZ if sombra == 0 else HIERRO)
        pintar(img, ox + ax + 1, ARGOLLA_Y - 1, NEGRO)


def dibujar() -> Image.Image:
    img = Image.new("RGBA", (ANCHO * CUADROS, ALTO), (0, 0, 0, 0))
    hueco = ANCHO - 2 * JAMBA
    for cuadro, (ancho, sombra) in enumerate(((hueco, 0), (7, 1), (3, 2))):
        ox = cuadro * ANCHO
        hoja(img, ox, ancho, sombra)
        jambas(img, ox)
    return img


def main() -> None:
    DESTINO.parent.mkdir(parents=True, exist_ok=True)
    dibujar().save(DESTINO)
    print(f"Escrita {DESTINO.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
