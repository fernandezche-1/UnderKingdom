#!/usr/bin/env python3
"""Dibuja las explosiones de la muerte de los jefes (P80, sección 10).

- explosion_jefe.png: 8 cuadros de 32x32. Las explosiones escalonadas que
  salen sobre el cuerpo del jefe mientras muere.
- explosion_jefe_grande.png: 9 cuadros de 64x64. La final, en el centro.

Cada explosión es una bola de varios lóbulos que se abre deprisa y frena. Su
calor baja del centro al borde y con el tiempo: blanco, amarillo, naranja,
rojo y, al final, humo granate que sube un poco y se deshace con el mismo
tramado ordenado (Bayer 4x4) que el polvo, primero por el centro, sin
semitransparencias. El centro del efecto es el centro del cuadro.

Da lo mismo cada vez que se corre. Para cambiarlas se edita este script y se
vuelve a correr; no se retocan a mano.

Uso: python3 herramientas/efectos/generar_explosion.py
"""

from __future__ import annotations

import math

from PIL import Image

from generar_polvo import BAYER, DESTINO, RAIZ

BLANCO = (255, 248, 222, 255)
AMARILLO = (255, 210, 92, 255)
NARANJA = (238, 124, 42, 255)
ROJO = (172, 50, 34, 255)
HUMO = (96, 38, 44, 255)
HUMO_OSCURO = (54, 26, 36, 255)


class Lobulo:
    """Un disco que sale del centro hacia (dx, dy) y crece hasta radio."""

    def __init__(self, dx: float, dy: float, radio: float, retraso: float = 0.0):
        self.dx, self.dy, self.radio = dx, dy, radio
        self.retraso = retraso

    def en(self, t: float, centro: float, subida: float) -> tuple[float, float, float] | None:
        if t < self.retraso:
            return None
        u = min((t - self.retraso) / max(0.55 - self.retraso, 0.001), 1.0)
        # Se abre deprisa y frena; el humo sube al final.
        e = 1.0 - (1.0 - u) ** 3
        sube = subida * max(t - 0.45, 0.0) / 0.55
        return (
            centro + self.dx * e,
            centro + self.dy * e - sube,
            max(self.radio * (0.5 + 0.5 * e), 0.8),
        )


def _lobulos(lado: int, cantidad: int, alcance: float, radio: float) -> list[Lobulo]:
    lobulos = [Lobulo(0.0, 0.0, radio * 1.15)]
    for i in range(cantidad):
        angulo = i * (2.0 * math.pi / cantidad) + 0.4
        # Alcances y tamaños alternos, para que el borde no salga redondo.
        lejos = alcance * (1.0 if i % 2 == 0 else 0.72)
        r = radio * (0.72 if i % 2 == 0 else 0.86)
        lobulos.append(Lobulo(math.cos(angulo) * lejos, math.sin(angulo) * lejos * 0.9, r, 0.04 * (i % 3)))
    return lobulos


def _color(calor: float) -> tuple[int, int, int, int]:
    if calor > 0.78:
        return BLANCO
    if calor > 0.58:
        return AMARILLO
    if calor > 0.38:
        return NARANJA
    if calor > 0.2:
        return ROJO
    if calor > 0.08:
        return HUMO
    return HUMO_OSCURO


def dibujar_hoja(nombre: str, lado: int, cuadros: int, lobulos: list[Lobulo], subida: float) -> None:
    hoja = Image.new("RGBA", (lado * cuadros, lado), (0, 0, 0, 0))
    centro = lado / 2.0
    for c in range(cuadros):
        t = c / (cuadros - 1)
        # Lo que ya se deshizo: empieza a la mitad y llega casi a todo.
        deshecho = max(t - 0.5, 0.0) / 0.5 * 0.95
        for y in range(lado):
            for x in range(lado):
                cerca = -1.0
                for lobulo in lobulos:
                    estado = lobulo.en(t, centro, subida)
                    if estado is None:
                        continue
                    cx, cy, r = estado
                    d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                    if d <= r:
                        cerca = max(cerca, 1.0 - d / r)
                if cerca < 0.0:
                    continue
                # El calor baja hacia el borde y con el tiempo. El primer cuadro
                # es un fogonazo casi todo blanco.
                # Luz arriba a la izquierda, como el polvo.
                luz = 0.12 * ((centro - y) + (centro - x)) / lado
                calor = (0.3 + 0.7 * cerca + luz) * (1.0 - t) ** 0.8 + (0.3 if c == 0 else 0.0)
                # El humo se deshace antes por dentro, como un anillo que se abre.
                umbral = deshecho * (0.55 + 0.9 * cerca)
                if BAYER[y % 4][x % 4] / 16.0 < umbral:
                    continue
                hoja.putpixel((c * lado + x, y), _color(calor))
    DESTINO.mkdir(parents=True, exist_ok=True)
    ruta = DESTINO / nombre
    hoja.save(ruta)
    print(f"{ruta.relative_to(RAIZ)}: {cuadros} cuadros de {lado}x{lado}")


def main() -> None:
    dibujar_hoja("explosion_jefe.png", 32, 8, _lobulos(32, 5, 6.0, 6.5), 4.0)
    dibujar_hoja("explosion_jefe_grande.png", 64, 9, _lobulos(64, 8, 13.0, 12.0), 8.0)


if __name__ == "__main__":
    main()
