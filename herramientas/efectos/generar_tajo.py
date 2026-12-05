#!/usr/bin/env python3
"""Dibuja el arco del tajo y las chispas del golpe del Player (P80, sección 14).

- tajo.png y tajo_largo.png: una media luna de 3 cuadros que barre de arriba
  abajo por delante del Player (el tajo descendente). Para el ascendente se
  voltea en vertical. La larga es para los atuendos con más alcance (el
  soldado y los que vienen después, con sword_reach 1.25).
  El pivote (el hombro) está en PIVOTE de cada hoja: el juego coloca ese
  píxel sobre el Player.
- chispas_abajo_1.png, chispas_abajo_2.png: chispas que saltan hacia delante
  y un poco hacia abajo desde el punto del golpe, para el tajo descendente,
  el aéreo y el puñetazo.
- chispas_arriba_1.png, chispas_arriba_2.png: igual, hacia delante y arriba,
  para el tajo ascendente. Las dos variantes de cada una se eligen al azar.
  El punto del golpe está en ORIGEN_CHISPAS.

Todo lanza hacia la derecha; para la izquierda se voltea el sprite. Mismo
estilo que el polvo y las explosiones: pocos colores, el tramado Bayer 4x4
para deshacerse y sin semitransparencias.

Uso: python3 herramientas/efectos/generar_tajo.py
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "graficos" / "efectos"

BAYER = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]

# Arco: el filo blanco, el cuerpo crema y el borde de dentro gris cálido.
FILO = (255, 252, 240, 255)
CUERPO = (236, 224, 196, 255)
BORDE = (168, 156, 138, 255)

# Chispas: del blanco al rojo según se enfrían.
CHISPA = [
    (255, 250, 220, 255),
    (255, 222, 110, 255),
    (242, 146, 52, 255),
    (176, 66, 38, 255),
]

# Hoja del arco: tamaño del cuadro y píxel del pivote (el hombro).
ARCO_ALTO = 60
PIVOTE = (2, 30)
# Medio ángulo que abarca el arco desde la horizontal (grados).
ARCO_ANGULO = 64.0

CHISPAS_ANCHO = 52
CHISPAS_ALTO = 32
ORIGEN_CHISPAS = (6, 16)


def _deshecho(x: int, y: int, cantidad: float) -> bool:
    """True si el píxel ya se deshizo (cantidad de 0 a 1)."""
    return BAYER[y % 4][x % 4] / 16.0 < cantidad


def dibujar_arco(nombre: str, radio_x: float, radio_y: float) -> None:
    """Media luna que barre de arriba (cola) abajo (cabeza).

    Cada píxel se mide con coordenadas de la elipse del filo: rho (1 en el
    filo) y u, que va de 0 en la punta de arriba a 1 en la de abajo. El grosor
    es mayor hacia la cabeza, por donde pasó la espada lo último.
    """
    ancho = int(math.ceil(PIVOTE[0] + radio_x + 2))
    cuadros = 3
    hoja = Image.new("RGBA", (ancho * cuadros, ARCO_ALTO), (0, 0, 0, 0))
    medio = math.radians(ARCO_ANGULO)
    # Por cuadro: grosor máximo (en fracción del radio), hasta dónde llega la
    # cabeza (u), cuánto se deshizo la cola y cuánto el resto.
    estados = [
        (0.30, 1.00, 0.00, 0.00),
        (0.20, 1.00, 0.55, 0.15),
        (0.09, 0.96, 0.85, 0.45),
    ]
    for c, (grosor, cabeza, cola, resto) in enumerate(estados):
        for y in range(ARCO_ALTO):
            for x in range(ancho):
                dx = (x + 0.5 - PIVOTE[0]) / radio_x
                dy = (y + 0.5 - PIVOTE[1]) / radio_y
                rho = math.hypot(dx, dy)
                if rho > 1.0 or dx <= 0.0:
                    continue
                angulo = math.atan2(dy, dx)
                if abs(angulo) > medio:
                    continue
                u = (angulo + medio) / (2.0 * medio)
                if u > cabeza:
                    continue
                # Grosor: nace fino en la cola, crece y se afila en la cabeza.
                perfil = math.sin(math.pi * min(u / cabeza, 1.0)) ** 0.8 * (0.45 + 0.55 * u)
                g = grosor * perfil
                if g <= 0.0 or rho < 1.0 - g:
                    continue
                # Qué tono: el filo es el último píxel de fuera.
                fuera = (1.0 - rho) * min(radio_x, radio_y)
                dentro = (rho - (1.0 - g)) * min(radio_x, radio_y)
                if fuera < 1.0:
                    tono = FILO
                elif dentro < 1.2:
                    tono = BORDE
                else:
                    tono = CUERPO
                # La cola se deshace antes que la cabeza.
                cantidad = resto + cola * max(0.0, 1.0 - u / 0.6)
                if c > 0 and tono == CUERPO:
                    cantidad += 0.1 * c
                if _deshecho(x, y, min(cantidad, 0.95)):
                    continue
                hoja.putpixel((c * ancho + x, y), tono)
    _guardar(hoja, nombre, f"{cuadros} cuadros de {ancho}x{ARCO_ALTO}, pivote {PIVOTE}")


def dibujar_chispas(nombre: str, hacia_arriba: bool, semilla: int) -> None:
    """Un destello en el punto del golpe y chispas que salen hacia delante.

    Cada chispa es una raya corta que deja atrás el camino del último trozo
    de tiempo; cae con la gravedad y se enfría (cambia de color) al
    alejarse. Las primeras se apagan antes.
    """
    rng = random.Random(semilla)
    cuadros = 5
    hoja = Image.new("RGBA", (CHISPAS_ANCHO * cuadros, CHISPAS_ALTO), (0, 0, 0, 0))
    ox, oy = ORIGEN_CHISPAS
    gravedad = 520.0
    chispas = []
    for i in range(7):
        # Ángulo desde la horizontal (positivo, hacia abajo).
        if hacia_arriba:
            angulo = rng.uniform(-62.0, 14.0)
        else:
            angulo = rng.uniform(-20.0, 48.0)
        velocidad = rng.uniform(130.0, 210.0)
        vida = rng.randint(3, 5)
        chispas.append((math.radians(angulo), velocidad, vida))
    paso = 1.0 / 20.0
    for c in range(cuadros):
        base = c * CHISPAS_ANCHO
        if c == 0:
            # Destello: una estrella con el brazo de delante más largo.
            for dx in range(-2, 6):
                _poner(hoja, base, ox + dx, oy, CHISPA[0] if abs(dx) <= 1 else CHISPA[1])
            for dy in (-3, -2, -1, 1, 2, 3):
                _poner(hoja, base, ox, oy + dy, CHISPA[0] if abs(dy) <= 1 else CHISPA[1])
            for d in (1, 2):
                _poner(hoja, base, ox + d, oy - d, CHISPA[1])
                _poner(hoja, base, ox + d, oy + d, CHISPA[1])
            continue
        if c == 1:
            # Queda la cruz pequeña, ya amarilla.
            for d in (-1, 1):
                _poner(hoja, base, ox + d, oy, CHISPA[1])
                _poner(hoja, base, ox, oy + d, CHISPA[1])
            _poner(hoja, base, ox, oy, CHISPA[0])
        for angulo, velocidad, vida in chispas:
            if c > vida:
                continue
            t1 = c * paso
            t0 = max(t1 - paso * 0.7, 0.0)
            p0 = _posicion(ox, oy, angulo, velocidad, gravedad, t0)
            p1 = _posicion(ox, oy, angulo, velocidad, gravedad, t1)
            edad = c / vida
            if edad <= 0.45:
                cabeza, cola = CHISPA[0], CHISPA[1]
            elif edad <= 0.8:
                cabeza, cola = CHISPA[1], CHISPA[2]
            else:
                cabeza, cola = CHISPA[2], CHISPA[3]
            puntos = _linea(p0, p1)
            for k, (px, py) in enumerate(puntos):
                es_cabeza = k == len(puntos) - 1
                # Al final de su vida la raya se queda en un punto.
                if edad > 0.85 and not es_cabeza:
                    continue
                _poner(hoja, base, px, py, cabeza if es_cabeza else cola)
    _guardar(hoja, nombre, f"{cuadros} cuadros de {CHISPAS_ANCHO}x{CHISPAS_ALTO}, origen {ORIGEN_CHISPAS}")


def _posicion(ox: int, oy: int, angulo: float, velocidad: float, gravedad: float, t: float) -> tuple[float, float]:
    return (
        ox + 0.5 + math.cos(angulo) * velocidad * t,
        oy + 0.5 + math.sin(angulo) * velocidad * t + 0.5 * gravedad * t * t,
    )


def _linea(a: tuple[float, float], b: tuple[float, float]) -> list[tuple[int, int]]:
    """Píxeles de a a b, sin repetir, el último el de b."""
    pasos = max(int(math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1])))), 1)
    puntos: list[tuple[int, int]] = []
    for i in range(pasos + 1):
        t = i / pasos
        p = (int(math.floor(a[0] + (b[0] - a[0]) * t)), int(math.floor(a[1] + (b[1] - a[1]) * t)))
        if not puntos or puntos[-1] != p:
            puntos.append(p)
    return puntos


def _poner(hoja: Image.Image, base: int, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < CHISPAS_ANCHO and 0 <= y < CHISPAS_ALTO:
        hoja.putpixel((base + x, y), color)


def _guardar(hoja: Image.Image, nombre: str, detalle: str) -> None:
    DESTINO.mkdir(parents=True, exist_ok=True)
    ruta = DESTINO / nombre
    hoja.save(ruta)
    print(f"{ruta.relative_to(RAIZ)}: {detalle}")


def main() -> None:
    # La hoja de la espada de los harapos llega a unos 24 px del centro del
    # Player y su caja de golpe a unos 45: el arco, a 30 del hombro.
    dibujar_arco("tajo.png", 30.0, 28.0)
    # sword_reach 1.25: la caja crece un 25 % hacia delante.
    dibujar_arco("tajo_largo.png", 38.0, 28.0)
    dibujar_chispas("chispas_abajo_1.png", False, 11)
    dibujar_chispas("chispas_abajo_2.png", False, 23)
    dibujar_chispas("chispas_arriba_1.png", True, 37)
    dibujar_chispas("chispas_arriba_2.png", True, 41)


if __name__ == "__main__":
    main()
