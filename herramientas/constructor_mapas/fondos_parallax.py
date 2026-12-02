"""Arma los fondos con parallax del calabozo y del infierno (P80, sección 9).

Calabozo, graficos/terceros/gothicvania/castillo_gotico/fondo.png (480x270):
- una tira de la sala gótica con las cuatro piezas de arriba de
  castillo_gotico/piezas.png (Gothic Castle de la Legacy): escalera con araña,
  ventana, gárgola, ventana y muro con faroles, 480 px de ancho, así se repite
  sin costura cada pantalla;
- 270 px de alto, la pantalla, para que el constructor la deje quieta en
  vertical; la sala va en la banda BANDA_Y y arriba y abajo sigue su negro;
- cada color de la paleta del pack (9 colores) pasa a uno del gris azulado de
  la pared del calabozo, más oscuro que ella (PALETA_CALABOZO); las luces de
  las ventanas y los faroles quedan cálidas, como las antorchas.

Infierno, graficos/terceros/gothicvania/tierra_baldia/ (Junk Wastelands de la
Legacy), tres capas de 270 px de alto:
- cielo.png: cielo_original.png, alargado hacia arriba con su color de arriba;
- picos.png: picos_original.png, alineado abajo;
- calavera.png (480 de ancho, la pantalla): la calavera con cuernos de
  calavera_original.png en el centro y la mata de picos de su derecha partida
  entre los dos bordes, así siempre hay una calavera en pantalla y la capa se
  repite sin costura;
- los seis colores del pack pasan a los rojos y granates de la carne
  (PALETA_INFIERNO), y los ojos y la boca de la calavera, a brasa
  (OJOS_INFIERNO).

Sin escalas: todo va píxel a píxel (x1) y solo cambian los colores. Se puede
correr las veces que haga falta: el resultado es el mismo.

Uso, desde la raíz del proyecto:
  python3 herramientas/constructor_mapas/fondos_parallax.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GOTICO = ROOT / "graficos/terceros/gothicvania/castillo_gotico"
BALDIA = ROOT / "graficos/terceros/gothicvania/tierra_baldia"
PANTALLA = (480, 270)

# --- Calabozo -------------------------------------------------------------

# Piezas de la fila de arriba de piezas.png (caja opaca, en píxeles).
PIEZAS = {
    "escalera": (16, 0, 176, 160),
    "ventana": (192, 0, 272, 160),
    "gargola": (288, 0, 368, 160),
    "faroles": (384, 0, 464, 160),
}
TIRA = ["escalera", "ventana", "gargola", "ventana", "faroles"]  # 480 px
BANDA_Y = 62  # dónde empieza la sala en la imagen de 270

PALETA_CALABOZO = {
    (7, 7, 7): (9, 8, 15),           # el negro del fondo
    (15, 25, 23): (16, 15, 27),
    (16, 38, 33): (22, 23, 40),
    (25, 53, 48): (31, 34, 56),
    (41, 49, 23): (27, 27, 42),      # los dorados, apagados
    (63, 74, 39): (42, 46, 70),
    (108, 116, 73): (66, 72, 102),
    (185, 197, 125): (176, 150, 98),   # luz de ventanas y faroles, cálida
    (231, 240, 186): (226, 204, 150),
}

# --- Infierno -------------------------------------------------------------

PALETA_INFIERNO = {
    (0, 36, 0): (20, 3, 9),          # la masa de la calavera
    (0, 72, 32): (38, 6, 18),        # los picos
    (0, 99, 99): (46, 7, 28),        # el cielo de arriba
    (33, 132, 66): (72, 12, 30),
    (32, 144, 72): (78, 14, 30),
    (66, 165, 33): (96, 18, 28),
    (99, 198, 33): (118, 26, 26),    # el resplandor del horizonte
    (165, 231, 165): (150, 40, 30),
}
OJOS_INFIERNO = {  # solo en la capa de la calavera
    (99, 198, 33): (232, 112, 32),
    (165, 231, 165): (255, 206, 112),
}
CALAVERA_CENTRO = 176  # columna de la calavera en calavera_original.png
MASA = (0, 300)        # columnas de la calavera con su mata
MATA_DERECHA = (316, 488)


def recolorear(im: Image.Image, paleta: dict) -> Image.Image:
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if (r, g, b) not in paleta:
                raise SystemExit(f"color sin pareja en la paleta: {(r, g, b)}")
            px[x, y] = (*paleta[(r, g, b)], a)
    return out


def calabozo() -> None:
    hoja = Image.open(GOTICO / "piezas.png").convert("RGBA")
    out = Image.new("RGBA", PANTALLA, (7, 7, 7, 255))
    x = 0
    for nombre in TIRA:
        pieza = hoja.crop(PIEZAS[nombre])
        out.paste(pieza, (x, BANDA_Y), pieza)
        x += pieza.width
    assert x == PANTALLA[0], x
    recolorear(out, PALETA_CALABOZO).save(GOTICO / "fondo.png")


def infierno() -> None:
    w, h = PANTALLA
    cielo = Image.open(BALDIA / "cielo_original.png").convert("RGBA")
    out = Image.new("RGBA", (cielo.width, h), cielo.getpixel((0, 0)))
    out.paste(cielo, (0, h - cielo.height))
    recolorear(out, PALETA_INFIERNO).save(BALDIA / "cielo.png")

    picos = Image.open(BALDIA / "picos_original.png").convert("RGBA")
    out = Image.new("RGBA", (picos.width, h), (0, 0, 0, 0))
    out.paste(picos, (0, h - picos.height))
    recolorear(out, PALETA_INFIERNO).save(BALDIA / "picos.png")

    near = Image.open(BALDIA / "calavera_original.png").convert("RGBA")
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = h - near.height
    masa = near.crop((MASA[0], 0, MASA[1], near.height))
    x_masa = w // 2 - (CALAVERA_CENTRO - MASA[0])
    out.paste(masa, (x_masa, y), masa)
    # La mata de la derecha, después de la masa y partida en el borde: lo que
    # sale por la derecha entra por la izquierda.
    mata = near.crop((MATA_DERECHA[0], 0, MATA_DERECHA[1], near.height))
    x_mata = x_masa + masa.width + 12
    for dx in (x_mata, x_mata - w):
        out.paste(mata, (dx, y), mata)  # paste recorta lo que sale del borde
    paleta = dict(PALETA_INFIERNO)
    paleta.update(OJOS_INFIERNO)
    recolorear(out, paleta).save(BALDIA / "calavera.png")


if __name__ == "__main__":
    calabozo()
    infierno()
    print("fondos_parallax: castillo_gotico/fondo.png y tierra_baldia/{cielo,picos,calavera}.png")
