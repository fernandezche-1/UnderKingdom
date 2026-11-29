# P76 - Efectos de sonido con ElevenLabs

> **Reemplazado (2026-11-29).** Al integrar `v4-6ex` se adoptó el sistema de sonido de Francisco, el autoload `GameAudio` (`SISTEMA_AUDIO.md`). Este sistema (autoload `Sonido`, `catalogo.json`, `sonidos.py` y la skill `sonidos`) se quitó entero sin llegar a tener tomas: solo existió el lote 0, en el commit `f0b45a8` de `edwin/fase-2-auto`. Se guarda como registro.

- El juego no tenía efectos de sonido: solo la narración de la cinemática.
- Los efectos se generan con ElevenLabs (modelo `eleven_text_to_sound_v3`) desde Claude, por el conector. Edwin elige las tomas en una página y las prueba jugando.
- Esta etapa cubre solo los efectos. El ambiente en bucle de cada zona y la música van en otra etapa; sus buses (`Ambiente`, `Musica`) ya existen, vacíos.
- Sin guardado nuevo de partida. Los volúmenes van en `user://ajustes.cfg`, sección `audio`, junto a la pantalla completa.

## 1. El catálogo

- `assets/sonidos/catalogo.json` es la fuente de verdad: un sonido solo existe si está ahí.
- Cada id es lo que pide el código, con `UnderkingdomAudio.play(&"id", posicion)`.
- Campos de cada sonido:

| Campo | Qué es |
|---|---|
| `lote` | Lote de la sección 4. |
| `categoria` | Carpeta de `assets/sonidos/` donde va: `jugador`, `combate`, `interfaz`, `objetos`, `entorno`, `enemigos` o `jefes`. |
| `bus` | `Efectos`, `Interfaz` o `Voz`. Los de `Interfaz` suenan sin posición. |
| `evento` | Cuándo suena, en el juego. Sale en la página de revisión. |
| `prompt` | Lo que se le pide a ElevenLabs, en inglés: corto, un solo sonido, sin palabras visuales. |
| `duracion` | Duración buscada en segundos. Una toma se corta a 1.5 veces esto. |
| `variantes` | Cuántas tomas distintas conviene aprobar; en el juego se alternan al azar. |
| `volumen_db`, `tono_azar` | Volumen del sonido y variación de tono al azar en cada reproducción (0.06 es ±6 %). |
| `estado` | `pendiente`, `generado`, `aprobado`, `rehacer` o `rechazado`. |
| `tomas`, `elegidas`, `nota` | Tomas procesadas con su duración, las tomas aprobadas y la nota de la revisión. |
| `posicional`, `intervalo` | Opcionales: forzar con o sin posición, y el tiempo mínimo entre dos reproducciones (0.04 s por defecto). |

- `scripts/audio/registro_sonidos.gd` lo genera `herramientas/sonido/sonidos.py registro` desde el catálogo y los archivos integrados. No se edita a mano.
- Un id del catálogo sin tomas aprobadas calla. Un id que no está en el catálogo avisa una vez, porque es una errata en el código.

## 2. Ciclo de un lote

Lo hace Claude con la skill `.claude/skills/sonidos/SKILL.md`, que tiene los pasos detallados. Basta con pedir "genera el lote 2" o "aplica las decisiones de la página de sonidos".

1. **Generar:** una generación por sonido pendiente, en un mismo flow por lote, con 3 tomas. Antes se mira el gasto (sección 5).
2. **Descargar:** las tomas van a `sonidos_tomas/<id>/bruto/tomaN.mp3`, fuera de git.
3. **Procesar:** `python3 herramientas/sonido/sonidos.py procesar --lote N`.
   - quita el silencio de los bordes;
   - corta a 1.5 veces `duracion`, con un fundido;
   - pasa a mono, 44.1 kHz, 16 bit;
   - lleva el pico a -1 dB.

   Deja `sonidos_tomas/<id>/tomaN.wav` y el sonido pasa a `generado`.
4. **Revisar en la página "Sonidos UnderKingdom":** una tarjeta por sonido, con un reproductor por toma. Edwin aprueba tomas o pide rehacer con una nota, y Claude pasa sus decisiones al catálogo.
5. **Integrar:** `sonidos.py integrar --lote N` copia las elegidas a `assets/sonidos/<categoria>/<id>_<k>.wav` y regenera el registro. Después se corre `godot --headless --import`.
6. **Probar jugando:** Modo dev (º), "Probar sonido siguiente", que recorre los sonidos aprobados junto al Player, y la ruta normal. Los arreglos se piden con la tecla N (P74).
7. **Cerrar:** un commit por lote.

`sonidos.py estado [--lote N]` lista cada sonido con su estado y sus tomas.

## 3. En Godot

- **Autoload `Sonido`** (`scripts/audio/audio_manager.gd`, `class_name UnderkingdomAudio`):
  - `play` es estático: sirve desde `UnderkingdomCombatFX` y no hace nada si el autoload no está.
  - Tiene 16 voces con posición (`AudioStreamPlayer2D`, alcance de 640 px) y 6 sin posición. Una voz nueva corta la más vieja.
  - Tiene un enfriamiento por id: un mismo sonido pedido 20 veces seguidas suena una vez.
  - Todo `BaseButton` y todo `Slider` que entra al árbol suena a `menu_mover` al recibir el foco y a `menu_aceptar` al pulsarse. Un control con el metadato `sin_sonido` calla, como los botones del Modo dev.
- **Buses** (`default_bus_layout.tres`): `Master`, `Efectos`, `Interfaz`, `Voz`, `Ambiente` y `Musica`. En Opciones, del menú principal y de la pausa, se ajustan Volumen (`Master`), Efectos e Interfaz, y se guardan (`UnderkingdomAudio.make_volume_row`).
- **Ganchos:**

| Dónde | Sonidos |
|---|---|
| `combat_fx.gd` | `golpe_carne` (`hit_flash`), `bloqueo`, `parry`, `guardia_rota`, `curacion`, `aparicion` (`spawn_puff`). Valen para el Player y para los enemigos. |
| `player.gd` | Ataques por animación (`ATTACK_SOUNDS`: `espada_tajo`, `espada_tajo_ascendente`, `espada_tajo_aereo`, `puno`, `ultimate`), `salto`, `aterrizaje`, `rodar`, `dash_aire`, `bola_fuego`, `jugador_dano`, `jugador_muerte`. |
| `enemy_base.gd` | `<familia>_ataque`, `<familia>_dano` y `<familia>_muerte` por las señales `attack_started`, `damaged` y `died`, también en los jefes. La familia es `sound_family`; vacía, `enemigo`. El golpe que mata no suena a daño. |
| Objetos | `moneda`, `pocion_recoger` (`collectible_pickup`), `llave` (`boss_key_pickup`), `fragmento_vida`, `objeto_importante` (reliquia, mejora encontrada, llama eterna, espada y atuendo). |
| Entorno | `puerta_cerrada`, `puerta_abrir` (`locked_door`), `barrera_cerrar`, `barrera_abrir` (`arena_barrier`, solo al cambiar con animación), `palanca` (palanca y sello), `checkpoint` (no al reaparecer en él), `objeto_romper`, `ascensor`, `cofre_abrir`. |
| Salas y menús | `jefe_inicio`, `jefe_derrotado` (`boss_arena`), `menu_pausa`. |

- **Aterrizaje:** señal nueva `landed(fall_speed)` del Player. Se emite al pasar del aire al suelo cayendo a `landing_sound_min_speed` (120 px/s, categoría "Sonido") o más, para que no suenen las escaleras ni los bordes de las rampas. No toca `floor_snap_length`, `safe_margin` ni la cámara.
- **Cambio sobre el plan:** la prueba de sonidos iba a ser un cuarto de la galería. La galería está llena hasta el piso G y un cuarto más obligaba a abrir un piso H y regenerar la base de la zona de pruebas, así que la prueba quedó en el Modo dev, que además sirve en cualquier zona.

## 4. Lotes

| Lote | Contenido | Estado |
|---|---|---|
| 0 | Sistema: buses, autoload, volúmenes, `landed`, ganchos y la prueba del Modo dev. Sin audio. | Hecho |
| 1 | Player y combate: 17 sonidos. | Pendiente |
| 2 | Interfaz, objetos y entorno: 18 sonidos. | Pendiente |
| 3 | Enemigos: los genéricos (`enemigo_*`, `aparicion`) y una familia por tipo (persona, bicho, esqueleto, criatura, demonio), que se añade al catálogo y se pone en `sound_family` de cada escena. | Pendiente |
| 4 | Jefes: `jefe_inicio`, `jefe_derrotado` y una familia propia por jefe. | Pendiente |

## 5. Gasto

- La cuenta es Starter: 40 000 créditos al mes; el 2026-11-19 llevaba 68 gastados.
- La primera generación de un lote se hace con `estimate_only` para saber el precio por sonido.
- Si un lote pasa de la cuarta parte de lo que queda del mes, Claude avisa antes de generar.
- Ninguna generación se repite para reintentar: cada llamada se cobra. Lo rechazado se rehace con el prompt corregido.

## 6. Prueba del lote 0

- Prueba sin ventana con 13 comprobaciones bien:
  - una toma sintética recorre `procesar`, `integrar` y `registro`, y queda mono, a 44.1 kHz, con el pico en -1 dB y cortada a 0.375 s;
  - el id desconocido avisa una vez, y un id sin tomas calla;
  - 20 llamadas seguidas suenan una vez;
  - el volumen se guarda y la fila de Opciones lo cambia;
  - los botones quedan conectados;
  - `landed` se emite una vez al caer, ninguna estando quieto y otra tras saltar.
- Arrancan el juego, la zona de pruebas y las ocho `_combate`, sin avisos nuevos.
