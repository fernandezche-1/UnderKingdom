#!/usr/bin/env python3
"""Dibuja el destello de aviso de los jefes (P83) en pixel art.

destello_aviso.png: una tira horizontal de cuadros de 32x32 con una estrella de
cuatro puntas que se enciende, crece y se apaga. Sale sobre la cabeza del jefe
justo cuando empieza el aviso de un ataque, como el brillo de los enemigos de
Hollow Knight o Sekiro.

La estrella va en blanco y gris claro, sin semitransparencias: el juego la tiñe
con modulate (dorado para lo que se esquiva o se para, rojo para el Ultimate) y
el blanco del centro queda casi blanco mientras los bordes toman el color.

Uso: python3 herramientas/efectos/generar_destello.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "efectos"

LADO = 32
CENTRO = 15
BLANCO = (255, 255, 255, 255)
GRIS = (176, 176, 176, 255)

# (largo de los brazos rectos, largo de las diagonales) de cada cuadro.
CUADROS = [
    (2, 0),
    (6, 2),
    (11, 4),
    (14, 5),
    (12, 3),
    (8, 0),
    (3, 0),
]


def poner(imagen: Image.Image, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < LADO and 0 <= y < LADO:
        # El blanco gana al gris donde se cruzan.
        if imagen.getpixel((x, y)) != BLANCO:
            imagen.putpixel((x, y), color)


def cuadro(brazo: int, diagonal: int) -> Image.Image:
    imagen = Image.new("RGBA", (LADO, LADO), (0, 0, 0, 0))
    # Núcleo: un rombo de radio 1 (o un punto en el cuadro más pequeño).
    nucleo = 1 if brazo >= 3 else 0
    for dy in range(-nucleo, nucleo + 1):
        for dx in range(-nucleo, nucleo + 1):
            if abs(dx) + abs(dy) <= nucleo:
                poner(imagen, CENTRO + dx, CENTRO + dy, BLANCO)
    # Brazos rectos: gruesos (3 px) cerca del centro y finos en la punta; la
    # mitad interior blanca y la exterior gris.
    for d in range(1, brazo + 1):
        color = BLANCO if d <= brazo * 0.55 else GRIS
        grosor = 1 if d <= brazo * 0.25 and brazo >= 8 else 0
        for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            x = CENTRO + sx * d
            y = CENTRO + sy * d
            poner(imagen, x, y, color)
            for g in range(1, grosor + 1):
                poner(imagen, x + sy * g, y + sx * g, color)
                poner(imagen, x - sy * g, y - sx * g, color)
    # Diagonales cortas, en gris, empezando un poco fuera del núcleo.
    for d in range(2, diagonal + 2):
        for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            poner(imagen, CENTRO + sx * d, CENTRO + sy * d, GRIS)
    return imagen


def main() -> None:
    DESTINO.mkdir(parents=True, exist_ok=True)
    hoja = Image.new("RGBA", (LADO * len(CUADROS), LADO), (0, 0, 0, 0))
    for indice, (brazo, diagonal) in enumerate(CUADROS):
        hoja.paste(cuadro(brazo, diagonal), (indice * LADO, 0))
    ruta = DESTINO / "destello_aviso.png"
    hoja.save(ruta)
    print(ruta.relative_to(RAIZ))


if __name__ == "__main__":
    main()
