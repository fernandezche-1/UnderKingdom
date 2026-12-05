#!/usr/bin/env python3
"""Lleva una hoja ya recortada (fondo transparente, cuadros de ancho variable) al formato
de las hojas del Player: 864x384 por cuadro, figura de 120 px de alto, pies en la fila 380
y centro de los pies en la columna 432, como reposo_ia/idle_ia_8_frames_6912x384.png.

Uso: hoja_recortada_a_hoja.py entrada.png salida.png --cortes 0,245,499,...,2172
     [--alineado pies|caja] [--colores 32] [--factor 0.287] [--aire [--en-suelo 0]]
     hoja_recortada_a_hoja.py entrada.png salida.png --cuadros 8 [--filas 2] ...

--cortes son los bordes de cada cuadro en la hoja de entrada (las regiones que tenía
el SpriteFrames). La escala sale del primer cuadro, que debe ser la pose de reposo:
su altura pasa a 120 px. Con --alineado pies (cubrirse) los pies se quedan quietos y
cada cuadro se encaja por ellos con el primero; con --alineado caja (rodar) el cuerpo
se mueve y cada cuadro se centra por su caja, en la columna de la del primero.
Todos los cuadros apoyan en la fila 380. Una paleta común evita que el color parpadee.
--cuadros parte la hoja en casillas iguales, en vez de --cortes; con --filas, la hoja
tiene varias filas de casillas y se leen de izquierda a derecha y de arriba abajo.
--factor fija la escala, cuando el primer cuadro no es la pose de reposo o la tira se
dibujó a otra escala que la de reposo: se elige para que el cuerpo mida como en idle.
Con --aire (saltar), como en tira_ia_a_hoja.py, la subida ya la hace la física: los
cuadros comparten la fila de la cabeza y son las piernas las que suben; --en-suelo da
los que sí apoyan en la fila 380, como el agachado del principio.
Con --alineado hoja (efectos que asoman bajo los pies, como el anillo de la Ultimate)
cada figura queda donde estaba en su casilla, relativa a la del primer cuadro, que
apoya en la fila 380 con los pies en la columna 432. Necesita --cuadros.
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


def recortar(hoja: Image.Image, izquierda: int, derecha: int, arriba: int = 0, abajo: int = -1) -> tuple[Image.Image, tuple[int, int]]:
    """La figura del cuadro, recortada por su caja, y la esquina de esa caja en la casilla."""
    cuadro = hoja.crop((izquierda, arriba, derecha, hoja.height if abajo < 0 else abajo))
    alfa = cuadro.getchannel("A").point(lambda a: 255 if a > 20 else 0)
    caja = alfa.getbbox()
    return cuadro.crop(caja), (caja[0], caja[1])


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
    argumentos.add_argument("--cortes", help="Bordes de los cuadros, separados por comas")
    argumentos.add_argument("--cuadros", type=int, help="Cuadros por fila, en casillas iguales (en vez de --cortes)")
    argumentos.add_argument("--filas", type=int, default=1, help="Con --cuadros, filas de casillas de la hoja")
    argumentos.add_argument("--alineado", choices=["pies", "caja", "hoja"], default="pies")
    argumentos.add_argument("--colores", type=int, default=32)
    argumentos.add_argument("--factor", type=float, help="Escala fija, en vez de dejar el primer cuadro en 120 px")
    argumentos.add_argument("--aire", action="store_true", help="Todos los cuadros con la cabeza a la misma altura")
    argumentos.add_argument("--en-suelo", type=int, nargs="*", default=[], help="Con --aire, cuadros que apoyan en el suelo")
    opciones = argumentos.parse_args()

    hoja = Image.open(opciones.entrada).convert("RGBA")
    if opciones.cuadros:
        alto_fila = hoja.height // opciones.filas
        ancho = hoja.width / opciones.cuadros
        recortes = [
            recortar(hoja, round(c * ancho), round((c + 1) * ancho), f * alto_fila, (f + 1) * alto_fila)
            for f in range(opciones.filas) for c in range(opciones.cuadros)
        ]
    elif opciones.cortes:
        cortes = [int(c) for c in opciones.cortes.split(",")]
        recortes = [recortar(hoja, a, b) for a, b in zip(cortes, cortes[1:])]
    else:
        argumentos.error("hace falta --cortes o --cuadros")
    if opciones.alineado == "hoja" and not opciones.cuadros:
        argumentos.error("--alineado hoja necesita --cuadros: casillas del mismo tamaño")
    figuras = [figura for figura, _ in recortes]
    esquinas = [esquina for _, esquina in recortes]
    factor = opciones.factor if opciones.factor else ALTO_FIGURA / figuras[0].height
    print(f"factor {factor:.4f}")
    reducidas = [reducir(f, factor) for f in figuras]

    # Paleta común: el color de la figura no cambia de un cuadro a otro.
    opacos = np.vstack([r[r[..., 3] > 0.5, :3] for r in reducidas])
    muestra = Image.fromarray((opacos[:, None] * 255.0).round().astype(np.uint8), "RGB")
    paleta = muestra.quantize(opciones.colores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)

    x0 = round(CENTRO_PIES - centro_pies(reducidas[0]))
    centro_caja0 = x0 + reducidas[0].shape[1] / 2.0
    fila_cabeza = FILA_PIES + 1 - max(r.shape[0] for r in reducidas)
    salida = Image.new("RGBA", (ANCHO_CUADRO * len(reducidas), ALTO_CUADRO), (0, 0, 0, 0))
    for i, figura in enumerate(reducidas):
        if i == 0:
            x = x0
        elif opciones.alineado == "pies":
            x = encaje_pies(figura, reducidas[0], x0)
        elif opciones.alineado == "caja":
            x = round(centro_caja0 - figura.shape[1] / 2.0)
        else:  # hoja: el mismo sitio que en su casilla, relativo al primero.
            x = x0 + round((esquinas[i][0] - esquinas[0][0]) * factor)
        y = FILA_PIES + 1 - figura.shape[0]
        if opciones.alineado == "hoja":
            y = FILA_PIES + 1 - reducidas[0].shape[0] + round((esquinas[i][1] - esquinas[0][1]) * factor)
        if opciones.aire and i not in opciones.en_suelo:
            y = fila_cabeza
        rgb = Image.fromarray((figura[..., :3] * 255.0).round().astype(np.uint8), "RGB")
        rgb = rgb.quantize(palette=paleta, dither=Image.Dither.NONE).convert("RGB")
        imagen = Image.merge("RGBA", (*rgb.split(), Image.fromarray((figura[..., 3] * 255).astype(np.uint8), "L")))
        print(f"cuadro {i}: {figura.shape[1]}x{figura.shape[0]} en x={x} y={y}")
        salida.alpha_composite(imagen, (i * ANCHO_CUADRO + x, y))
    salida.save(opciones.salida)


if __name__ == "__main__":
    main()
