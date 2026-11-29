# UnderKingdom: tareas

## Ahora

1. **Sonido (P76):** generar y revisar los lotes 1 a 4 de efectos. Sección "Sonido", abajo.
2. **Jugar las zonas vestidas:** seis zonas están vestidas y comprobadas sin ventana, pero falta jugarlas a mano. Lista "Por jugar", abajo.
3. **Arte de los atuendos:** E2 (soldado), E3 (caballero de la cripta) y E4 (abrigo), con IA y la receta de P46, sección 10, y las tiras que faltan de E1.

## Hecho

- **Fase 1, los ASCII:** hecha el 2026-11-08.
- **Fase 2, las piezas en Godot:** hecha, salvo el arte de los atuendos.
- **Fase 3:** las ocho zonas están generadas, con su `_combate` montada y vestidas (P73). Calabozo y castillo, además, jugados a mano.

Los pasos, las notas de cada zona y las plantillas de prompt están en `docs/historial/TASK_FASES_1_A_3.md`.

Las reglas del mundo siguen en `docs/P46_MACRO_MAPA.md`: conexiones, desbloqueos por zona y verificador. Si se vuelve a tocar un ASCII o una conexión, se corre `python3 herramientas/macro_mapa/verificar_mundo.py` (0 errores), se regenera el Atlas con `datos_atlas.py` y se vuelve a publicar.

---

## Por jugar

Cada zona se marca al jugarla a mano entera. Los cambios salen de las notas de prueba: tecla N jugando, y después "aplica las notas de prueba".

- [ ] **Cementerio:** ver la fosa agrandada y sus oleadas.
- [ ] **Minas:** sin nada que decidir.
- [ ] **Mazmorra:** decidir la pieza del suelo que se hunde, que sigue morada.
- [ ] **Ruina:** decidir la luz ambiente de la `_combate` y ver la densidad de la nieve y la escarcha.
- [ ] **Profundidades:** sin nada que decidir.
- [ ] **Infierno:** sin nada que decidir.

Además, al jugar:
- **Castillo:** la repisa de la palanca (fila 37, x 69-74) queda 4 piezas sobre el suelo de la antecámara. Se sube con E1, pero la cabecera dice que ningún escalón pasa de 3.
- **Jefes:** jugar los nuevos y ajustar su dificultad, sobre todo tras el nerfeo de la espada (P75).

---

## Sonido: efectos con ElevenLabs (P76)

- **Qué es:** cada efecto se genera con ElevenLabs desde Claude, por el conector. Edwin elige las tomas en la página "Sonidos UnderKingdom" y las prueba jugando.
- **Dónde está todo:**
  - `docs/P76_SONIDO.md`: el sistema, los ganchos y el gasto;
  - `assets/sonidos/catalogo.json`: la fuente de verdad, con cada sonido, su prompt y su estado;
  - la skill `.claude/skills/sonidos/SKILL.md`: el ciclo paso a paso.
- **Ver dónde va:** `python3 herramientas/sonido/sonidos.py estado`.
- **Fuera de esta etapa:** el ambiente en bucle de cada zona y la música, que van en una etapa propia. Sus buses ya existen.

**Un lote está hecho cuando:**
- sus tomas están aprobadas en la página e integradas;
- `sonidos.py registro` sale sin AVISO;
- arrancan la zona de pruebas y las `_combate`;
- Edwin lo jugó;
- hay un commit, con la tabla de lotes de P76 al día.

**Lotes** (cada uno con dos sesiones: generar, y aplicar lo decidido en la página):
- [x] 0. Sistema: buses, autoload `Sonido`, volúmenes, señal `landed`, ganchos y la opción "Probar sonido siguiente" del Modo dev (2026-11-19, `f0b45a8`).
- [ ] 1. Player y combate: 17 sonidos.
- [ ] 2. Interfaz, objetos y entorno: 18 sonidos.
- [ ] 3. Enemigos: los genéricos y una familia por tipo, que va en el catálogo y en `sound_family` de cada escena.
- [ ] 4. Jefes: entrada, derrota y una familia propia por jefe.

**Plantilla de prompt** (cambiar `<N>`):

```
Tarea: sonido, lote <N> (TASK.md, "Sonido"). Usa la skill sonidos y lee
docs/P76_SONIDO.md. Genera los sonidos pendientes del lote: antes mira el
gasto y, si pasa de la cuarta parte de lo que queda, avísame. Procésalos y
súbelos a la página "Sonidos UnderKingdom" (su URL está en P76; si todavía no
existe, créala y apunta la URL allí). Dime qué escuchar y espera mis decisiones.
Responde en español.
```

Después de revisar la página: "Aplica las decisiones de la página de sonidos del lote <N>".

---

## Otros pendientes del proyecto

- **Licencias:**
  - Pixel Fantasy Caves: el ZIP no trae licencia; confirmar de dónde se bajó (`assets/terceros/pixelfantasy_caves/ORIGEN.txt`);
  - `Final.zip` (Anokolisa): su nota pide no dar crédito si se cambia el arte; anotarlo en un `ORIGEN.txt` cuando se use.
  - los packs de `assets/terceros/` cuyo `ORIGEN.txt` dice "por confirmar" (los Elementals, Demon Slime, Cthulhu, Frost Guardian, mino, Lively NPCs, Raou, el Dungeon Tile Set, el esqueleto de Jesse M y las barras de vida): procedencia y licencia (P72).
- **Duplicado:** `assets/terceros/dungeon_tile_set/Dungeon Tile Set.png` y `copia_prueba/Dungeon Tile Set.png` son el mismo PNG con dos uids. Unificarlos pide cambiar uids en escenas, no solo rutas (P72).
- **Arte:**
  - escala del diablillo, que a escala 1 se ve más grande que el Player;
  - enemigos y decorados de Gothicvania (`Legacy Collection/Assets/Gothicvania/`);
  - un tileset propio por tema. Pasos en `mapas_texto/LEYENDA.md`, sección 8.
- **Atuendos:** arte con IA de E2, E3 y E4, y terminar las tiras de E1 (P46, sección 10; P68).
- **Llave del Caballero:** `llave_jefe_m1.tscn` se dibuja a escala 1.5, no entera.
- **Ramas:** fusionar esta rama en `main` cuando el equipo lo apruebe, y decidir qué hacer con la rama `v5`.
