#!/usr/bin/env python3
"""Efectos de sonido (P76): de las tomas de ElevenLabs al juego.

La fuente de verdad es assets/sonidos/catalogo.json. Las tomas en bruto van en
sonidos_tomas/<id>/tomaN.mp3, fuera de git.

    python3 herramientas/sonido/sonidos.py estado [--lote N]
        Lista los sonidos con su estado y sus tomas.
    python3 herramientas/sonido/sonidos.py procesar [--lote N | id ...]
        Cada tomaN.mp3 (o .wav/.ogg) en bruto pasa a tomaN.wav: quita el
        silencio de los bordes, corta a la duración del catálogo con un
        fundido, pasa a mono 44.1 kHz 16 bit y lleva el pico a -1 dB. Anota
        la duración de cada toma en el catálogo y pasa el sonido a "generado".
    python3 herramientas/sonido/sonidos.py integrar [--lote N | id ...]
        Copia las tomas elegidas de cada sonido "aprobado" a
        assets/sonidos/<categoria>/<id>_<k>.wav y regenera el registro.
    python3 herramientas/sonido/sonidos.py registro
        Escribe scripts/audio/registro_sonidos.gd desde el catálogo y los
        archivos de assets/sonidos/. Avisa de lo que no cuadra.

Después de integrar: godot --headless --import.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
CATALOGO = RAIZ / "assets" / "sonidos" / "catalogo.json"
SONIDOS_DIR = RAIZ / "assets" / "sonidos"
TOMAS_DIR = RAIZ / "sonidos_tomas"
REGISTRO = RAIZ / "scripts" / "audio" / "registro_sonidos.gd"

ESTADOS = ("pendiente", "generado", "aprobado", "rehacer", "rechazado")
BUSES = ("Efectos", "Interfaz", "Voz", "Ambiente", "Musica")
CAMPOS = ("lote", "categoria", "bus", "evento", "prompt", "duracion", "variantes",
          "volumen_db", "tono_azar", "estado", "tomas", "elegidas", "nota")
EXT_BRUTO = (".mp3", ".ogg", ".wav", ".flac")
PICO_DB = -1.0
UMBRAL_SILENCIO = "-50dB"
FUNDIDO_ENTRADA = 0.005
FUNDIDO_SALIDA = 0.06
## Una toma puede pasar de la duración del catálogo hasta este factor antes de
## cortarse: el modelo no siempre respeta la duración y la cola suele importar.
MARGEN_DURACION = 1.5


def cargar() -> dict:
    with CATALOGO.open(encoding="utf-8") as f:
        return json.load(f)


def guardar(datos: dict) -> None:
    """Un campo por línea: los diffs del catálogo quedan legibles."""
    lineas = ["{"]
    lineas.append(f'  "_leeme": {json.dumps(datos.get("_leeme", ""), ensure_ascii=False)},')
    lineas.append('  "sonidos": {')
    ids = list(datos["sonidos"].keys())
    for i, sid in enumerate(ids):
        entrada = datos["sonidos"][sid]
        lineas.append(f"    {json.dumps(sid)}: {{")
        claves = [k for k in CAMPOS if k in entrada] + [k for k in entrada if k not in CAMPOS]
        for j, k in enumerate(claves):
            coma = "," if j < len(claves) - 1 else ""
            lineas.append(f"      {json.dumps(k)}: {json.dumps(entrada[k], ensure_ascii=False)}{coma}")
        lineas.append("    }" + ("," if i < len(ids) - 1 else ""))
    lineas.append("  }")
    lineas.append("}")
    CATALOGO.write_text("\n".join(lineas) + "\n", encoding="utf-8")


def elegir_ids(datos: dict, lote: int | None, ids: list[str]) -> list[str]:
    sonidos = datos["sonidos"]
    if ids:
        faltan = [s for s in ids if s not in sonidos]
        if faltan:
            sys.exit(f"No están en el catálogo: {', '.join(faltan)}")
        return ids
    if lote is None:
        return list(sonidos.keys())
    return [s for s, e in sonidos.items() if int(e.get("lote", 0)) == lote]


def ffprobe_duracion(ruta: Path) -> float:
    salida = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(ruta)],
        capture_output=True, text=True, check=True,
    ).stdout.strip()
    return float(salida or 0.0)


def pico_db(ruta: Path) -> float:
    salida = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", str(ruta), "-af", "volumedetect", "-f", "null", "-"],
        capture_output=True, text=True,
    ).stderr
    m = re.search(r"max_volume:\s*(-?[\d.]+) dB", salida)
    return float(m.group(1)) if m else 0.0


def procesar_toma(bruto: Path, destino: Path, duracion: float) -> float:
    """Devuelve la duración final en segundos."""
    recorte = (
        f"silenceremove=start_periods=1:start_threshold={UMBRAL_SILENCIO}:start_silence=0.005,"
        f"areverse,silenceremove=start_periods=1:start_threshold={UMBRAL_SILENCIO}:start_silence=0.005,areverse"
    )
    intermedio = destino.with_suffix(".tmp.wav")
    subprocess.run(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(bruto),
         "-af", recorte, "-ac", "1", "-ar", "44100", "-c:a", "pcm_s16le", str(intermedio)],
        check=True,
    )
    largo = ffprobe_duracion(intermedio)
    limite = duracion * MARGEN_DURACION if duracion > 0 else largo
    final = min(largo, limite)
    ganancia = PICO_DB - pico_db(intermedio)
    filtros = [f"afade=t=in:d={FUNDIDO_ENTRADA}"]
    if final < largo:
        filtros.insert(0, f"atrim=end={final:.3f}")
    filtros.append(f"afade=t=out:st={max(final - FUNDIDO_SALIDA, 0):.3f}:d={FUNDIDO_SALIDA}")
    filtros.append(f"volume={ganancia:.2f}dB")
    filtros.append("alimiter=limit=0.89:level=false")
    subprocess.run(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(intermedio),
         "-af", ",".join(filtros), "-ac", "1", "-ar", "44100", "-c:a", "pcm_s16le", str(destino)],
        check=True,
    )
    intermedio.unlink(missing_ok=True)
    return round(ffprobe_duracion(destino), 3)


def tomas_en_bruto(sid: str) -> list[tuple[int, Path]]:
    carpeta = TOMAS_DIR / sid / "bruto"
    if not carpeta.is_dir():
        return []
    salida = []
    for ruta in sorted(carpeta.iterdir()):
        m = re.fullmatch(r"toma(\d+)", ruta.stem)
        if m and ruta.suffix.lower() in EXT_BRUTO:
            salida.append((int(m.group(1)), ruta))
    return sorted(salida)


def cmd_procesar(datos: dict, ids: list[str]) -> None:
    for sid in ids:
        entrada = datos["sonidos"][sid]
        brutos = tomas_en_bruto(sid)
        if not brutos:
            continue
        tomas = []
        for n, bruto in brutos:
            destino = TOMAS_DIR / sid / f"toma{n}.wav"
            dur = procesar_toma(bruto, destino, float(entrada.get("duracion", 0)))
            tomas.append({"n": n, "duracion": dur})
            print(f"{sid}: toma{n}.wav {dur:.2f} s")
        entrada["tomas"] = tomas
        if entrada.get("estado") in ("pendiente", "rehacer"):
            entrada["estado"] = "generado"
    guardar(datos)


def archivos_integrados(sid: str, categoria: str) -> list[Path]:
    carpeta = SONIDOS_DIR / categoria
    if not carpeta.is_dir():
        return []
    return sorted(p for p in carpeta.glob(f"{sid}_*.wav") if re.fullmatch(rf"{re.escape(sid)}_\d+", p.stem))


def cmd_integrar(datos: dict, ids: list[str]) -> None:
    for sid in ids:
        entrada = datos["sonidos"][sid]
        if entrada.get("estado") != "aprobado":
            continue
        elegidas = [int(n) for n in entrada.get("elegidas", [])]
        origenes = [TOMAS_DIR / sid / f"toma{n}.wav" for n in elegidas]
        faltan = [str(o.relative_to(RAIZ)) for o in origenes if not o.is_file()]
        if not elegidas or faltan:
            print(f"AVISO {sid}: aprobado sin tomas procesadas que copiar ({', '.join(faltan) or 'sin elegidas'})")
            continue
        categoria = entrada["categoria"]
        for viejo in archivos_integrados(sid, categoria):
            viejo.unlink()
            Path(str(viejo) + ".import").unlink(missing_ok=True)
        (SONIDOS_DIR / categoria).mkdir(parents=True, exist_ok=True)
        for k, origen in enumerate(origenes, start=1):
            destino = SONIDOS_DIR / categoria / f"{sid}_{k}.wav"
            shutil.copyfile(origen, destino)
            print(f"{sid}: toma{elegidas[k - 1]} -> {destino.relative_to(RAIZ)}")
    cmd_registro(datos)


def gd_valor(v: object) -> str:
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        return repr(v)
    if isinstance(v, int):
        return f"{v}.0"
    return json.dumps(v, ensure_ascii=False)


def cmd_registro(datos: dict) -> None:
    avisos = []
    lineas = [
        "extends RefCounted",
        "## GENERADO por herramientas/sonido/sonidos.py desde assets/sonidos/catalogo.json.",
        "## No se edita a mano: se cambia el catálogo y se corre `sonidos.py registro`.",
        "## Un id sin rutas existe pero todavía no tiene tomas aprobadas.",
        "",
        "const SONIDOS: Dictionary = {",
    ]
    for sid, e in datos["sonidos"].items():
        faltan = [c for c in CAMPOS if c not in e]
        if faltan:
            avisos.append(f"{sid}: faltan campos {', '.join(faltan)}")
        if e.get("estado") not in ESTADOS:
            avisos.append(f"{sid}: estado desconocido '{e.get('estado')}'")
        if e.get("bus") not in BUSES:
            avisos.append(f"{sid}: bus desconocido '{e.get('bus')}'")
        rutas = []
        if e.get("estado") == "aprobado":
            archivos = archivos_integrados(sid, e.get("categoria", ""))
            rutas = ["res://" + p.relative_to(RAIZ).as_posix() for p in archivos]
            if not rutas:
                avisos.append(f"{sid}: aprobado pero sin archivos en assets/sonidos/{e.get('categoria')}/")
            elif len(rutas) != len(e.get("elegidas", [])):
                avisos.append(f"{sid}: {len(rutas)} archivos y {len(e.get('elegidas', []))} tomas elegidas; falta `integrar`")
        else:
            sobrantes = archivos_integrados(sid, e.get("categoria", ""))
            if sobrantes:
                avisos.append(f"{sid}: '{e.get('estado')}' con archivos integrados que no se usan")
        campos = {
            "rutas": rutas,
            "bus": e.get("bus", "Efectos"),
            "volumen_db": float(e.get("volumen_db", 0.0)),
            "tono_azar": float(e.get("tono_azar", 0.0)),
            "posicional": bool(e.get("posicional", e.get("bus") != "Interfaz")),
        }
        if "intervalo" in e:
            campos["intervalo"] = float(e["intervalo"])
        cuerpo = ", ".join(
            f'"{k}": [{", ".join(json.dumps(r) for r in v)}]' if k == "rutas"
            else (f'"{k}": &{json.dumps(v)}' if k == "bus" else f'"{k}": {gd_valor(v)}')
            for k, v in campos.items()
        )
        lineas.append(f"\t&{json.dumps(sid)}: {{{cuerpo}}},")
    lineas.append("}")
    REGISTRO.parent.mkdir(parents=True, exist_ok=True)
    REGISTRO.write_text("\n".join(lineas) + "\n", encoding="utf-8")
    con_sonido = sum(1 for linea in lineas if '"rutas": ["' in linea)
    print(f"{REGISTRO.relative_to(RAIZ)}: {len(datos['sonidos'])} ids, {con_sonido} con sonido")
    for a in avisos:
        print("AVISO", a)


def cmd_estado(datos: dict, ids: list[str]) -> None:
    for sid in ids:
        e = datos["sonidos"][sid]
        tomas = ", ".join(f"{t['n']}:{t['duracion']:.2f}s" for t in e.get("tomas", []))
        elegidas = e.get("elegidas", [])
        print(f"L{e.get('lote')} {e.get('estado'):<10} {sid:<24} tomas[{tomas}] elegidas{elegidas} {e.get('nota', '')}")


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("orden", choices=("estado", "procesar", "integrar", "registro"))
    p.add_argument("ids", nargs="*")
    p.add_argument("--lote", type=int)
    a = p.parse_args()
    for herramienta in ("ffmpeg", "ffprobe"):
        if a.orden == "procesar" and shutil.which(herramienta) is None:
            sys.exit(f"Falta {herramienta}.")
    datos = cargar()
    ids = elegir_ids(datos, a.lote, a.ids)
    if a.orden == "estado":
        cmd_estado(datos, ids)
    elif a.orden == "procesar":
        cmd_procesar(datos, ids)
    elif a.orden == "integrar":
        cmd_integrar(datos, ids)
    else:
        cmd_registro(datos)


if __name__ == "__main__":
    main()
