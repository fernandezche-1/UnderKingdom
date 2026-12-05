#!/usr/bin/env python3
"""Dibuja la onda de choque del Salto aplastante del Rey Caído (P84).

onda_choque.png: una tira de 4 cuadros de 32x20 que se repite mientras la onda
corre a ras de suelo hacia la derecha (para la izquierda se voltea el sprite).
El suelo es la última fila. Es una cresta de polvo y tierra, baja detrás y alta
delante (unos 14 px), que se revuelve de un cuadro a otro, con piedrecitas que
saltan por delante.

Mismo estilo que el polvo del Player (generar_polvo.py): discos de tres tonos
(luz arriba a la izquierda, sombra abajo y en el borde), sin semitransparencias,
para que la tiña la oscuridad de cada zona. Las piedras van en un cuarto tono
más oscuro.

Uso: python3 herramientas/efectos/generar_onda.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "efectos"

LUZ = (232, 223, 206, 255)
MEDIO = (186, 174, 154, 255)
SOMBRA = (128, 118, 104, 255)
PIEDRA = (84, 76, 68, 255)

ANCHO = 32
ALTO = 20
CUADROS = 4
SUELO = ALTO - 0.5


def _brillo(color: tuple[int, int, int, int]) -> int:
    return color[0] + color[1] + color[2]


def discos(cuadro: int) -> list[tuple[float, float, float]]:
    """La cresta: discos apoyados en el suelo que crecen hacia delante."""
    fase = 2.0 * math.pi * cuadro / CUADROS
    lista = []
    for i, x in enumerate(range(5, 27, 3)):
        k = (x - 5) / 21.0
        r = 1.6 + 5.6 * k ** 1.6 + 0.7 * math.sin(fase + i * 1.7)
        cx = x + 0.6 * math.sin(fase * 2.0 + i)
        # Hundidos en el suelo: la cresta asoma de él.
        cy = SUELO - r * 0.45
        lista.append((cx, cy, r))
    # El frente, que se encrespa un poco hacia delante.
    r = 4.2 + 0.5 * math.cos(fase)
    lista.append((27.0 + 0.5 * math.sin(fase), SUELO - 5.5 - 0.8 * math.sin(fase), r))
    return lista


def piedras(cuadro: int) -> list[tuple[int, int, int]]:
    """(x, y, lado) de las piedrecitas: suben por delante y caen detrás."""
    lista = []
    for j in range(3):
        t = ((cuadro + j * 4 / 3) % CUADROS) / CUADROS
        x = int(round(28 - 10 * t + j))
        y = int(round(9 - 10 * math.sin(math.pi * t) + j * 2))
        lista.append((x, max(y, 0), 2 if j == 0 else 1))
    return lista


def main() -> None:
    hoja = Image.new("RGBA", (ANCHO * CUADROS, ALTO), (0, 0, 0, 0))
    for c in range(CUADROS):
        lista = discos(c)
        for y in range(ALTO):
            for x in range(ANCHO):
                tono = None
                for cx, cy, r in lista:
                    dx = x + 0.5 - cx
                    dy = y + 0.5 - cy
                    d = math.hypot(dx, dy)
                    if d > r:
                        continue
                    if dy < -r * 0.35 and dx < r * 0.5:
                        nuevo = LUZ
                    elif dy > r * 0.4 or d > r - 0.9:
                        nuevo = SOMBRA
                    else:
                        nuevo = MEDIO
                    if tono is None or _brillo(nuevo) > _brillo(tono):
                        tono = nuevo
                if tono is not None:
                    hoja.putpixel((c * ANCHO + x, y), tono)
        for x, y, lado in piedras(c):
            for yy in range(y, min(y + lado, ALTO)):
                for xx in range(x, min(x + lado, ANCHO)):
                    hoja.putpixel((c * ANCHO + xx, yy), PIEDRA)
    DESTINO.mkdir(parents=True, exist_ok=True)
    ruta = DESTINO / "onda_choque.png"
    hoja.save(ruta)
    print(f"{ruta.relative_to(RAIZ)}: {CUADROS} cuadros de {ANCHO}x{ALTO}")


if __name__ == "__main__":
    main()
