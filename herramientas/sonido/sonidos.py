#!/usr/bin/env python3
"""Sonidos de ElevenLabs para UnderKingdom (P78).

Solo para los eventos que no tenían sonido: los que ya suenan (audio/<carpeta>/)
se quedan como están. La lista está en sonidos.json, junto a este script. Las
tomas van fuera de git, en sonidos_tomas/<carpeta>/<id>/; lo elegido se copia a
audio/elevenlabs/<carpeta>/<id>[_k].wav, donde lo busca GameAudio.

    python3 herramientas/sonido/sonidos.py estado [--lote N]
    python3 herramientas/sonido/sonidos.py procesar [--lote N] [carpeta/id ...]
    python3 herramientas/sonido/sonidos.py integrar carpeta/id TOMA [--variante K]
    python3 herramientas/sonido/sonidos.py quitar carpeta/id [--variante K]
    python3 herramientas/sonido/sonidos.py aplicar      # las elecciones del probador
    python3 herramientas/sonido/sonidos.py verificar
    python3 herramientas/sonido/sonidos.py tabla        # reescribe las tablas de P78

Necesita Python 3.10 y ffmpeg (solo para procesar).
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
import wave
from array import array
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DATOS = Path(__file__).with_name("sonidos.json")
TOMAS = RAIZ / "sonidos_tomas"
NUEVOS = RAIZ / "audio" / "elevenlabs"
ELECCIONES = TOMAS / "elecciones.md"
DOCUMENTO = RAIZ / "documentacion" / "desarrollo" / "P78_SONIDO_ELEVENLABS.md"
RATE = 44100
PICO = 0.891  # -1 dB
UMBRAL_SILENCIO = 0.004  # unos -48 dB
MAX_VARIANTES = 4
MARCA_INICIO = "<!-- tabla:inicio (la genera sonidos.py tabla) -->"
MARCA_FIN = "<!-- tabla:fin -->"
IMPORT_PCM = """[remap]

importer="wav"
type="AudioStreamWAV"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=0
edit/loop_begin=0
edit/loop_end=-1
compress/mode=0
"""


# --- Datos -----------------------------------------------------------------

def cargar() -> dict:
    return json.loads(DATOS.read_text(encoding="utf-8"))


def clave(sonido: dict) -> str:
    return f"{sonido['carpeta']}/{sonido['id']}"


def buscar(datos: dict, texto: str) -> dict:
    for sonido in datos["sonidos"]:
        if clave(sonido) == texto:
            return sonido
    sys.exit(f"No está en sonidos.json: {texto} (se escribe carpeta/id, p. ej. efectos/tajo)")


def ya_suena(sonido: dict) -> bool:
    """Tiene un sonido propio en audio/<carpeta>/: no se le pone otro."""
    return (RAIZ / "audio" / sonido["carpeta"] / f"{sonido['id']}.wav").exists()


def tomas_brutas(sonido: dict) -> list[Path]:
    carpeta = TOMAS / clave(sonido) / "bruto"
    if not carpeta.is_dir():
        return []
    return sorted(p for p in carpeta.iterdir() if p.suffix.lower() in (".mp3", ".wav", ".ogg"))


def tomas(sonido: dict) -> list[Path]:
    carpeta = TOMAS / clave(sonido)
    if not carpeta.is_dir():
        return []
    return sorted(carpeta.glob("toma*.wav"), key=lambda p: numero(p.stem))


def numero(texto: str) -> int:
    hallado = re.search(r"(\d+)$", texto)
    return int(hallado.group(1)) if hallado else 0


def integrados(sonido: dict) -> list[Path]:
    base = NUEVOS / sonido["carpeta"] / sonido["id"]
    if not base.with_suffix(".wav").exists():
        return []
    hallados = [base.with_suffix(".wav")]
    for k in range(2, MAX_VARIANTES + 1):
        ruta = Path(f"{base}_{k}.wav")
        if not ruta.exists():
            break
        hallados.append(ruta)
    return hallados


def estado(sonido: dict) -> str:
    nuevos = integrados(sonido)
    pedidas = int(sonido.get("variantes", 1))
    if nuevos:
        texto = "integrado" if len(nuevos) >= pedidas else f"integrado {len(nuevos)}/{pedidas}"
    elif tomas(sonido):
        texto = f"{len(tomas(sonido))} tomas"
    elif tomas_brutas(sonido):
        texto = "sin procesar"
    else:
        texto = "pendiente"
    if sonido.get("conectado", True) is False:
        texto += ", sin conectar"
    return texto


# --- Audio -----------------------------------------------------------------

def decodificar(origen: Path) -> array:
    if shutil.which("ffmpeg") is None:
        sys.exit("Falta ffmpeg (dnf install ffmpeg).")
    salida = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(origen), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    muestras = array("f")
    muestras.frombytes(salida)
    if sys.byteorder == "big":
        muestras.byteswap()
    return muestras


def guardar(destino: Path, muestras: array) -> None:
    destino.parent.mkdir(parents=True, exist_ok=True)
    # Que Godot no importe las tomas (se escuchan con el probador sin importar).
    if destino.is_relative_to(TOMAS):
        (TOMAS / ".gdignore").touch()
    pcm = array("h", (round(max(-1.0, min(1.0, m)) * 32767) for m in muestras))
    if sys.byteorder == "big":
        pcm.byteswap()
    with wave.open(str(destino), "wb") as archivo:
        archivo.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        archivo.writeframes(pcm.tobytes())


def recortar_silencio(muestras: array) -> array:
    inicio = next((i for i, m in enumerate(muestras) if abs(m) > UMBRAL_SILENCIO), 0)
    fin = next((i for i in range(len(muestras) - 1, -1, -1) if abs(muestras[i]) > UMBRAL_SILENCIO), len(muestras) - 1)
    margen = int(0.005 * RATE)
    return muestras[max(0, inicio - margen):min(len(muestras), fin + margen)]


def fundidos(muestras: array, entrada: float, salida: float) -> None:
    n_in = min(len(muestras), int(entrada * RATE))
    for i in range(n_in):
        muestras[i] *= i / n_in
    n_out = min(len(muestras), int(salida * RATE))
    for i in range(n_out):
        muestras[len(muestras) - 1 - i] *= i / n_out


def cerrar_bucle(muestras: array, segundos: float) -> array:
    """Funde el final con el principio para que el bucle no salte."""
    n = min(int(segundos * RATE), len(muestras) // 3)
    if n <= 0:
        return muestras
    cuerpo = muestras[:len(muestras) - n]
    cola = muestras[len(muestras) - n:]
    for i in range(n):
        t = i / n
        cuerpo[i] = cuerpo[i] * t + cola[i] * (1.0 - t)
    return cuerpo


def normalizar(muestras: array) -> None:
    pico = max((abs(m) for m in muestras), default=0.0)
    if pico > 0:
        factor = PICO / pico
        for i in range(len(muestras)):
            muestras[i] *= factor


def procesar_toma(sonido: dict, origen: Path, destino: Path) -> float:
    muestras = decodificar(origen)
    if sonido.get("bucle"):
        # Los efectos de ElevenLabs con loop ya empalman; la música no.
        if sonido.get("modelo") == "musica":
            muestras = cerrar_bucle(muestras, 2.0)
    else:
        muestras = recortar_silencio(muestras)
        largo = float(sonido.get("recorte", sonido["duracion"] * 1.5))
        cortado = len(muestras) > int(largo * RATE)
        muestras = muestras[:int(largo * RATE)]
        fundidos(muestras, 0.002, 0.03 if cortado else 0.008)
    normalizar(muestras)
    guardar(destino, muestras)
    return len(muestras) / RATE


# --- Órdenes ---------------------------------------------------------------

def orden_estado(datos: dict, args) -> None:
    for lote in datos["lotes"]:
        if args.lote and lote["lote"] != args.lote:
            continue
        print(f"\nLote {lote['lote']}: {lote['nombre']}")
        for sonido in datos["sonidos"]:
            if sonido["lote"] == lote["lote"]:
                print(f"  {clave(sonido):34} {estado(sonido)}")


def orden_procesar(datos: dict, args) -> None:
    elegidos = [buscar(datos, k) for k in args.sonidos] if args.sonidos else [
        s for s in datos["sonidos"] if not args.lote or s["lote"] == args.lote]
    hechos = 0
    for sonido in elegidos:
        for origen in tomas_brutas(sonido):
            destino = TOMAS / clave(sonido) / f"toma{numero(origen.stem) or 1}.wav"
            segundos = procesar_toma(sonido, origen, destino)
            print(f"{clave(sonido)}: {origen.name} -> {destino.name} ({segundos:.2f} s)")
            hechos += 1
    print(f"{hechos} tomas procesadas." if hechos else "No hay tomas en bruto que procesar.")


def integrar(datos: dict, texto: str, toma: int, variante: int) -> Path:
    sonido = buscar(datos, texto)
    if ya_suena(sonido):
        sys.exit(f"{texto} ya tiene sonido en audio/{sonido['carpeta']}/: lo que ya suena no se cambia.")
    origen = TOMAS / clave(sonido) / f"toma{toma}.wav"
    if not origen.exists():
        sys.exit(f"No existe {origen.relative_to(RAIZ)}")
    if variante > 1 and len(integrados(sonido)) < variante - 1:
        sys.exit(f"Falta la variante {variante - 1} de {texto}: las variantes van seguidas.")
    nombre = sonido["id"] if variante <= 1 else f"{sonido['id']}_{variante}"
    destino = NUEVOS / sonido["carpeta"] / f"{nombre}.wav"
    destino.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(origen, destino)
    importacion = destino.with_name(destino.name + ".import")
    if not importacion.exists():
        importacion.write_text(IMPORT_PCM, encoding="utf-8")
    print(f"{texto}: toma {toma} -> {destino.relative_to(RAIZ)}")
    return destino


def orden_integrar(datos: dict, args) -> None:
    integrar(datos, args.sonido, args.toma, args.variante)
    print("Después: godot --headless --import")


def orden_quitar(datos: dict, args) -> None:
    sonido = buscar(datos, args.sonido)
    nuevos = integrados(sonido)
    if not nuevos:
        sys.exit(f"{args.sonido} no tiene sonido integrado.")
    quitar = nuevos if args.variante == 0 else [p for i, p in enumerate(nuevos, 1) if i >= args.variante]
    for ruta in quitar:
        for archivo in (ruta, ruta.with_name(ruta.name + ".import")):
            archivo.unlink(missing_ok=True)
        print(f"Quitado {ruta.relative_to(RAIZ)}")


def orden_aplicar(datos: dict, _args) -> None:
    """Integra las líneas 'elegida' de elecciones.md que no estén hechas."""
    if not ELECCIONES.exists():
        sys.exit("No hay elecciones (sonidos_tomas/elecciones.md).")
    lineas = ELECCIONES.read_text(encoding="utf-8").splitlines()
    patron = re.compile(r"^- elegida: (\S+) · toma (\d+) · variante (\d+)$")
    cambios = 0
    for i, linea in enumerate(lineas):
        hallado = patron.match(linea)
        if hallado:
            integrar(datos, hallado.group(1), int(hallado.group(2)), int(hallado.group(3)))
            lineas[i] = linea + " · integrada"
            cambios += 1
    pendientes = [l for l in lineas if l.startswith("- rehacer:") and "· rehecha" not in l]
    ELECCIONES.write_text("\n".join(lineas) + "\n", encoding="utf-8")
    print(f"{cambios} tomas integradas.")
    for linea in pendientes:
        print("Pendiente de rehacer:", linea[2:])
    if cambios:
        print("Después: godot --headless --import")


def leer_wav(ruta: Path) -> tuple[int, int, int]:
    with wave.open(str(ruta), "rb") as archivo:
        return archivo.getnchannels(), archivo.getsampwidth(), archivo.getframerate()


def orden_verificar(datos: dict, _args) -> None:
    conocidos = {clave(s) for s in datos["sonidos"]}
    errores: list[str] = []
    avisos: list[str] = []
    for ruta in sorted(NUEVOS.rglob("*.wav")) if NUEVOS.exists() else []:
        relativa = ruta.relative_to(NUEVOS)
        carpeta = relativa.parent.as_posix()
        # jefe_fase_2 es un id; tajo_2, la segunda variante de tajo.
        base = ruta.stem
        if f"{carpeta}/{base}" not in conocidos and re.search(r"_[2-9]$", base):
            base = base[:-2]
        if f"{carpeta}/{base}" not in conocidos:
            errores.append(f"{relativa}: no hay ningún sonido {carpeta}/{base} en sonidos.json (¿errata?)")
            continue
        canales, ancho, _ = leer_wav(ruta)
        if canales != 1 or ancho != 2:
            errores.append(f"{relativa}: tiene que ser mono de 16 bit ({canales} canales, {ancho * 8} bit)")
        importacion = ruta.with_name(ruta.name + ".import")
        if not importacion.exists():
            avisos.append(f"{relativa}: sin .import (falta godot --headless --import)")
        elif "compress/mode=0" not in importacion.read_text(encoding="utf-8"):
            errores.append(f"{relativa}: su .import no es PCM (compress/mode=0)")
    for sonido in datos["sonidos"]:
        nuevos = integrados(sonido)
        carpeta = NUEVOS / sonido["carpeta"]
        sueltos = list(carpeta.glob(f"{sonido['id']}_[2-9].wav")) if carpeta.exists() else []
        if len(sueltos) > max(0, len(nuevos) - 1):
            errores.append(f"{clave(sonido)}: las variantes no van seguidas desde {sonido['id']}.wav")
        if ya_suena(sonido):
            errores.append(f"{clave(sonido)}: ya tiene sonido en audio/{sonido['carpeta']}/; "
                           "sonidos.json solo lleva los que faltan")
        if nuevos and sonido.get("conectado", True) is False:
            avisos.append(f"{clave(sonido)}: integrado, pero su script todavía no lo pide")
    for texto in avisos:
        print("Aviso:", texto)
    for texto in errores:
        print("Error:", texto)
    print(f"{len(errores)} errores, {len(avisos)} avisos.")
    sys.exit(1 if errores else 0)


def orden_tabla(datos: dict, _args) -> None:
    partes = [MARCA_INICIO, ""]
    for lote in datos["lotes"]:
        sonidos = [s for s in datos["sonidos"] if s["lote"] == lote["lote"]]
        partes.append(f"### Lote {lote['lote']}: {lote['nombre']} ({len(sonidos)})")
        partes.append("")
        partes.append(f"Se prueba: {lote['prueba']}")
        partes.append("")
        partes.append("| Id | Cuándo suena | Script | Prompt | s | Var. | Estado |")
        partes.append("|---|---|---|---|---|---|---|")
        for s in sonidos:
            duracion = f"{s['duracion']:g}" + (" bucle" if s.get("bucle") else "")
            scripts = ", ".join(f"`{p.strip()}`" for p in s.get("script", "").split(",") if p.strip())
            partes.append(f"| `{clave(s)}` | {s['cuando']} | {scripts} | {s['prompt']} | {duracion} "
                          f"| {s.get('variantes', 1)} | {estado(s)} |")
        partes.append("")
    partes.append(MARCA_FIN)
    texto = DOCUMENTO.read_text(encoding="utf-8")
    if MARCA_INICIO not in texto or MARCA_FIN not in texto:
        sys.exit(f"Faltan las marcas de la tabla en {DOCUMENTO.relative_to(RAIZ)}")
    antes = texto.split(MARCA_INICIO)[0]
    despues = texto.split(MARCA_FIN)[1]
    DOCUMENTO.write_text(antes + "\n".join(partes) + despues, encoding="utf-8")
    print(f"Tablas reescritas en {DOCUMENTO.relative_to(RAIZ)}")


def main() -> None:
    analizador = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ordenes = analizador.add_subparsers(dest="orden", required=True)
    o = ordenes.add_parser("estado")
    o.add_argument("--lote", type=int)
    o.set_defaults(funcion=orden_estado)
    o = ordenes.add_parser("procesar")
    o.add_argument("--lote", type=int)
    o.add_argument("sonidos", nargs="*")
    o.set_defaults(funcion=orden_procesar)
    o = ordenes.add_parser("integrar")
    o.add_argument("sonido")
    o.add_argument("toma", type=int)
    o.add_argument("--variante", type=int, default=1)
    o.set_defaults(funcion=orden_integrar)
    o = ordenes.add_parser("quitar")
    o.add_argument("sonido")
    o.add_argument("--variante", type=int, default=0, help="quita esta variante y las siguientes; 0, todas")
    o.set_defaults(funcion=orden_quitar)
    ordenes.add_parser("aplicar").set_defaults(funcion=orden_aplicar)
    ordenes.add_parser("verificar").set_defaults(funcion=orden_verificar)
    ordenes.add_parser("tabla").set_defaults(funcion=orden_tabla)
    args = analizador.parse_args()
    args.funcion(cargar(), args)


if __name__ == "__main__":
    main()
