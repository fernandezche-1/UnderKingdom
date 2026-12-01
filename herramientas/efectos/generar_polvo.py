#!/usr/bin/env python3
"""Dibuja las hojas de polvo del Player (P80) en pixel art.

Cada hoja es una tira horizontal de cuadros del mismo tamaño, con el suelo en la
última fila: el efecto se coloca con la base en los pies del Player.

- polvo_aterrizaje.png: dos nubes que salen a los lados al caer.
- polvo_salto.png: una nube pequeña que se abre bajo los pies al saltar.
- polvo_giro.png: polvo que salta hacia delante (a la derecha) al frenar en
  seco, girar o empezar a rodar. Para el otro lado se voltea el sprite.

Las nubes son discos de tres tonos (luz arriba, sombra abajo) que crecen, se
separan y se deshacen con un tramado ordenado (Bayer 4x4), sin semitransparencias:
así el polvo sigue siendo pixel art y lo tiñe la oscuridad de cada zona.

Uso: python3 herramientas/efectos/generar_polvo.py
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

BAYER = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


class Nube:
    """Un disco que va de (x0, y0, r0) a (x1, y1, r1) a lo largo del efecto."""

    def __init__(self, x0: float, y0: float, r0: float, x1: float, y1: float, r1: float, retraso: float = 0.0):
        self.x0, self.y0, self.r0 = x0, y0, r0
        self.x1, self.y1, self.r1 = x1, y1, r1
        self.retraso = retraso

    def en(self, t: float) -> tuple[float, float, float] | None:
        if t < self.retraso:
            return None
        u = (t - self.retraso) / max(1.0 - self.retraso, 0.001)
        # Sale rápido y frena, como el polvo de verdad.
        e = 1.0 - (1.0 - u) ** 2
        return (
            self.x0 + (self.x1 - self.x0) * e,
            self.y0 + (self.y1 - self.y0) * e,
            self.r0 + (self.r1 - self.r0) * e,
        )


def dibujar_hoja(nombre: str, ancho: int, alto: int, cuadros: int, nubes: list[Nube], inicio_deshacer: float) -> None:
    hoja = Image.new("RGBA", (ancho * cuadros, alto), (0, 0, 0, 0))
    for c in range(cuadros):
        t = c / max(cuadros - 1, 1)
        # Fracción de píxeles que ya se deshizo (0 al principio, casi 1 al final).
        deshecho = 0.0
        if t > inicio_deshacer:
            deshecho = (t - inicio_deshacer) / (1.0 - inicio_deshacer) * 0.85
        for y in range(alto):
            for x in range(ancho):
                tono = None
                for nube in nubes:
                    estado = nube.en(t)
                    if estado is None:
                        continue
                    cx, cy, r = estado
                    if r < 0.6:
                        continue
                    dx = x + 0.5 - cx
                    dy = y + 0.5 - cy
                    d = math.hypot(dx, dy)
                    if d > r:
                        continue
                    # Luz arriba a la izquierda, sombra abajo y en el borde.
                    if dy < -r * 0.35 and dx < r * 0.5:
                        nuevo = LUZ
                    elif dy > r * 0.4 or d > r - 0.9:
                        nuevo = SOMBRA
                    else:
                        nuevo = MEDIO
                    # La nube más clara gana: las de delante tapan sombras.
                    if tono is None or _brillo(nuevo) > _brillo(tono):
                        tono = nuevo
                if tono is None:
                    continue
                if BAYER[y % 4][x % 4] / 16.0 < deshecho:
                    continue
                hoja.putpixel((c * ancho + x, y), tono)
    DESTINO.mkdir(parents=True, exist_ok=True)
    ruta = DESTINO / nombre
    hoja.save(ruta)
    print(f"{ruta.relative_to(RAIZ)}: {cuadros} cuadros de {ancho}x{alto}")


def _brillo(color: tuple[int, int, int, int]) -> int:
    return color[0] + color[1] + color[2]


def main() -> None:
    # Aterrizaje: 48x14, el centro (24) bajo los pies.
    suelo = 13.5
    aterrizaje = []
    for lado in (-1, 1):
        aterrizaje += [
            Nube(24 + lado * 4, suelo - 2, 3.0, 24 + lado * 15, suelo - 4, 5.2),
            Nube(24 + lado * 2, suelo - 1, 2.4, 24 + lado * 9, suelo - 5, 4.2, 0.08),
            Nube(24 + lado * 6, suelo - 1, 2.0, 24 + lado * 20, suelo - 2, 3.4, 0.12),
        ]
    dibujar_hoja("polvo_aterrizaje.png", 48, 14, 7, aterrizaje, 0.5)

    # Salto: 32x14, una nube que se abre a los lados y un poco hacia arriba.
    salto = [
        Nube(16, suelo - 2, 2.6, 16, suelo - 5, 4.4),
        Nube(14, suelo - 1, 2.0, 7, suelo - 2, 3.6, 0.1),
        Nube(18, suelo - 1, 2.0, 25, suelo - 2, 3.6, 0.1),
    ]
    dibujar_hoja("polvo_salto.png", 32, 14, 6, salto, 0.5)

    # Giro, frenada y rodar: 24x12, el polvo salta a la derecha desde x 6.
    suelo = 11.5
    giro = [
        Nube(7, suelo - 2, 2.4, 14, suelo - 4, 3.8),
        Nube(6, suelo - 1, 1.8, 19, suelo - 2, 3.0, 0.1),
        Nube(8, suelo - 2, 1.4, 11, suelo - 7, 2.6, 0.18),
    ]
    dibujar_hoja("polvo_giro.png", 24, 12, 6, giro, 0.5)


if __name__ == "__main__":
    main()
