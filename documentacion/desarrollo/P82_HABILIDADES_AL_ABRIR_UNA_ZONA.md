# P82 - Habilidades al abrir una zona directo

- Jugando (2026-12-04): al abrir `tiles_cementerio_combate.tscn` con F6, el Player se curaba al golpear (robo de vida). Al abrir un mapa directo `abilities_locked` era falso y `has_ability()` daba todas por buenas: también la Ultimate, el Golpe final, la Agilidad y el dash, que en el cementerio todavía no se tienen. Así no se podía probar una zona como se juega.
- Ahora una zona de la ruta abierta directo se juega como al llegar a ella por el camino obligatorio.
- Sin guardado nuevo: abrir un mapa directo no tiene ranura y no guarda.

## 1. Qué trae el Player

Las de inicio (`STARTING_ABILITIES`: tajo aéreo y parry) más las que dan las zonas de arriba en el camino obligatorio (`GameManager.ZONE_REQUIRED_ABILITIES`, sacado de la tabla "Desbloqueos por zona" de P46, sección 10). Lo que da la propia zona se consigue jugándola, como en una partida.

| Zona | Llega con |
|---|---|
| Calabozo, Castillo | tajo aéreo, parry |
| Cementerio | + Rodar |
| Minas | + Ráfaga |
| Mazmorra | + Golpe final |
| Ruina | + Ultimate |
| Profundidades, Infierno | + dash en el aire |

- Sin robo de vida en ninguna: no se empieza con él desde P75 y todavía no tiene dónde conseguirse.
- Las opcionales no cuentan: la Agilidad (atuendo E3) y la Adrenalina (Crystal Mauler).
- Para tenerlas todas: Modo dev (tecla º), "Desbloquear habilidades".

## 2. Cómo se detecta

- `GameManager._ready()`, antes de que se cargue la escena, busca en `OS.get_cmdline_args()` la escena con la que se lanzó el juego (F6 la pasa así, y también `godot --headless res://mapas/tng/tiles_<zona>_combate.tscn`).
- Si es una de las ocho zonas (`zone_id_for_scene`), `lock_abilities_for_direct_zone()` pone `abilities_locked` y deja en `unlocked_abilities` las de `get_zone_arrival_abilities()`.
- Siguen con todas, como antes: el juego lanzado por el menú (F5) hasta "Nueva partida" o "Continuar", la zona de pruebas, la prisión y los mapas viejos.
- Al cambiar de mapa no se vuelve a calcular: lo ganado en una zona se lleva a la siguiente.
- "Nueva partida" y cargar una ranura reemplazan este estado, como siempre.

## 3. Pruebas

- Sin ventana, con una escena temporal: las ocho zonas dan la tabla de arriba, ninguna el robo de vida; en el Player del cementerio `is_lifesteal_active()` es falso; la Ráfaga se gana con `unlock_ability`.
- Arrancan el juego, la zona de pruebas y las ocho `_combate` sin errores nuevos.
