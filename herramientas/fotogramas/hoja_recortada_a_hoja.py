#!/usr/bin/env python3
"""Lleva una hoja ya recortada (fondo transparente, cuadros de ancho variable) al formato
de las hojas del Player: 864x384 por cuadro, figura de 120 px de alto, pies en la fila 380
y centro de los pies en la columna 432, como reposo_ia/idle_ia_8_frames_6912x384.png.

Uso: hoja_recortada_a_hoja.py entrada.png salida.png --cortes 0,245,499,...,2172
     [--alineado pies|caja] [--colores 32]

--cortes son los bordes de cada cuadro en la hoja de entrada (las regiones que tenía
el SpriteFrames). La escala sale del primer cuadro, que debe ser la pose de reposo:
su altura pasa a 120 px. Con --alineado pies (cubrirse) los pies se quedan quietos y
cada cuadro se encaja por ellos con el primero; con --alineado caja (rodar) el cuerpo
se mueve y cada cuadro se centra por su caja, en la columna de la del primero.
Todos los cuadros apoyan en la fila 380. Una paleta común evita que el color parpadee.
"""
import argparse

import numpy as np
from PIL import Image

ANCHO_CUADRO = 864
ALTO_CUADRO = 384
FILA_PIES = 380
CENTRO_PIES = 432
ALTO_FIGURA = 120
FILAS_PIES = 18  # Filas desde abajo que cuentan como pies.


def recortar(hoja: Image.Image, izquierda: int, derecha: int) -> Image.Image:
    cuadro = hoja.crop((izquierda, 0, derecha, hoja.height))
    alfa = cuadro.getchannel("A").point(lambda a: 255 if a > 20 else 0)
    return cuadro.crop(alfa.getbbox())


def reducir(figura: Image.Image, factor: float) -> np.ndarray:
    """Reduce con el alfa premultiplicado, para que el borde no se tiña de negro."""
    ancho = max(1, round(figura.width * factor))
    alto = max(1, round(figura.height * factor))
    rgba = np.array(figura).astype(float) / 255.0
    rgba[..., :3] *= rgba[..., 3:4]
    canales = [
        np.array(Image.fromarray((rgba[..., c] * 255.0).astype(np.uint8), "L").resize((ancho, alto), Image.Resampling.LANCZOS)).astype(float) / 255.0
        for c in range(4)
    ]
    reducido = np.dstack(canales)
    alfa = reducido[..., 3]
    reducido[..., :3] /= np.maximum(alfa, 1e-3)[..., None]
    reducido[..., 3] = (alfa > 0.5).astype(float)
    return np.clip(reducido, 0.0, 1.0)


def centro_pies(figura: np.ndarray) -> float:
    columnas = np.where(figura[-FILAS_PIES:, :, 3].max(axis=0) > 0.5)[0]
    return (columnas.min() + columnas.max()) / 2.0


def encaje_pies(figura: np.ndarray, referencia: np.ndarray, x_referencia: int) -> int:
    """Columna en que los pies de la figura mejor tapan los de la referencia."""
    pies_ref = referencia[-FILAS_PIES:, :, 3] > 0.5
    pies = figura[-FILAS_PIES:, :, 3] > 0.5
    mejor, mejor_error = x_referencia, float("inf")
    ancho = ANCHO_CUADRO
    lienzo_ref = np.zeros((FILAS_PIES, ancho), bool)
    lienzo_ref[:, x_referencia:x_referencia + pies_ref.shape[1]] = pies_ref
    base = x_referencia + (referencia.shape[1] - figura.shape[1]) // 2
    for x in range(base - 40, base + 41):
        lienzo = np.zeros((FILAS_PIES, ancho), bool)
        lienzo[:, x:x + pies.shape[1]] = pies
        error = np.logical_xor(lienzo, lienzo_ref).sum()
        if error < mejor_error:
            mejor, mejor_error = x, error
    return mejor


def main() -> None:
    argumentos = argparse.ArgumentParser(description=__doc__)
    argumentos.add_argument("entrada")
    argumentos.add_argument("salida")
    argumentos.add_argument("--cortes", required=True)
    argumentos.add_argument("--alineado", choices=["pies", "caja"], default="pies")
    argumentos.add_argument("--colores", type=int, default=32)
    opciones = argumentos.parse_args()

    hoja = Image.open(opciones.entrada).convert("RGBA")
    cortes = [int(c) for c in opciones.cortes.split(",")]
    figuras = [recortar(hoja, a, b) for a, b in zip(cortes, cortes[1:])]
    factor = ALTO_FIGURA / figuras[0].height
    print(f"factor {factor:.4f}")
    reducidas = [reducir(f, factor) for f in figuras]

    # Paleta común: el color de la figura no cambia de un cuadro a otro.
    opacos = np.vstack([r[r[..., 3] > 0.5, :3] for r in reducidas])
    muestra = Image.fromarray((opacos[:, None] * 255.0).round().astype(np.uint8), "RGB")
    paleta = muestra.quantize(opciones.colores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)

    x0 = round(CENTRO_PIES - centro_pies(reducidas[0]))
    centro_caja0 = x0 + reducidas[0].shape[1] / 2.0
    salida = Image.new("RGBA", (ANCHO_CUADRO * len(reducidas), ALTO_CUADRO), (0, 0, 0, 0))
    for i, figura in enumerate(reducidas):
        if i == 0:
            x = x0
        elif opciones.alineado == "pies":
            x = encaje_pies(figura, reducidas[0], x0)
        else:
            x = round(centro_caja0 - figura.shape[1] / 2.0)
        y = FILA_PIES + 1 - figura.shape[0]
        rgb = Image.fromarray((figura[..., :3] * 255.0).round().astype(np.uint8), "RGB")
        rgb = rgb.quantize(palette=paleta, dither=Image.Dither.NONE).convert("RGB")
        imagen = Image.merge("RGBA", (*rgb.split(), Image.fromarray((figura[..., 3] * 255).astype(np.uint8), "L")))
        print(f"cuadro {i}: {figura.shape[1]}x{figura.shape[0]} en x={x} y={y}")
        salida.alpha_composite(imagen, (i * ANCHO_CUADRO + x, y))
    salida.save(opciones.salida)


if __name__ == "__main__":
    main()
