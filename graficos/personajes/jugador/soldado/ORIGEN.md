# Soldado del castillo (E2): origen del arte

- Hecho con IA por un compañero del equipo y entregado en `castillo nuevo.zip` (2026-12-05), en la carpeta `castillo personaje/`.
- En cada carpeta, `original_ia.png` es la tira tal como venía en el ZIP, con otro nombre (la tabla de P86, sección 1, da el nombre original). La hoja de al lado es la que usa el juego.
- Prompts: el ZIP no los trae. Hay que pedírselos al compañero y copiarlos aquí, como pide la receta de P46, sección 10.

## Cómo se regeneran las hojas

Desde esta carpeta, con `T=../../../../herramientas/fotogramas/hoja_recortada_a_hoja.py`:

```
python3 $T reposo_ia/original_ia.png reposo_ia/idle_ia_8_frames_6912x384.png --cuadros 8 --alineado pies
python3 $T correr_ia/original_ia.png correr_ia/run_ia_8_frames_6912x384.png --cuadros 8 --alineado caja --factor 1.2
python3 $T salto_ia/original_ia.png salto_ia/jump_ia_6_frames_5184x384.png --cuadros 6 --alineado caja --factor 0.2411 --aire --en-suelo 0
python3 $T ataque_ia/original_ia.png ataque_ia/attack_ia_6_frames_5184x384.png --cuadros 6 --alineado pies --factor 1.0
python3 $T recibir_golpe_ia/original_ia.png recibir_golpe_ia/take_hit_ia_4_frames_3456x384.png --cuadros 4 --alineado pies --factor 0.2392
python3 $T muerte_ia/original_ia.png muerte_ia/death_ia_6_frames_5184x384.png --cuadros 6 --alineado pies --factor 0.97
python3 $T escaleras_ia/original_ia.png escaleras_ia/escaleras_ia_6_frames_5184x384.png --cuadros 6 --alineado caja --factor 0.2436
python3 $T rodar_ia/original_ia.png rodar_ia/roll_ia_8_frames_6912x384.png --cuadros 8 --alineado caja --factor 0.3084
python3 $T defensa_ia/original_ia.png defensa_ia/defense_ia_8_frames_6912x384.png --cuadros 8 --alineado pies --factor 0.2612
python3 $T ultimate_ia/original_ia.png ultimate_ia/ultimate_ia_12_frames_10368x384.png --cuadros 6 --filas 2 --alineado hoja --factor 0.4022 --colores 48
```

Después, desde la raíz del proyecto, se regenera `objetos/equipo/soldado.tres`:

```
godot --headless res://herramientas/fotogramas/generar_atuendo_soldado.tscn
```
