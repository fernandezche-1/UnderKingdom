# Piezas a reutilizar

Lo que ya existe para montar una zona. Las escenas base no se tocan: estas piezas van en su `tiles_<zona>_combate.tscn`. El detalle de cada una está en su etapa, y cada una tiene un cuarto en la galería de la zona de pruebas (P71).

Los jefes están en la tabla de `CLAUDE.md`. El sonido está en `SISTEMA_AUDIO.md`.

- `sistemas/combate/boss_arena.gd`: sala de jefe con `Puertas`, `Atajos`, `PuntosJefe`, `PuntoLlave` y `ability_reward`. Con `boss_title` y `boss_subtitle` saca el nombre del jefe en grande con su epíteto al cerrarse; con `death_ceremony` (por defecto), la muerte con ceremonia va antes del botín (P80, sección 10).
- `sistemas/combate/wave_arena.gd`: arena con oleadas (`Oleadas/<n>/*`); al vencer la última marca `encounter_id`, y al morir el jugador se reinicia (P67).
- `sistemas/entorno/arena_barrier.gd`: puertas, rejas y trampillas, que se abren con `open_on_encounter` (P49) o con `open_on_seal_group` (P55).
- `sistemas/entorno/roll_gate.gd`: reja baja que solo se pasa rodando, con su dibujo de rastrillo (`graficos/objetos/reja_baja.png`) y un aviso al chocar (P52, sección 6).
- `objetos/entorno/puerta_casa.tscn` (`house_door.gd`): puerta de madera que se abre sola al acercarse el Player y no deja pasar a ningún enemigo (capa 9). Con `sistemas/entorno/zona_segura.tscn` (`safe_zone.gd`): dentro los enemigos no persiguen, no buscan ni hacen daño. Una barrera solo para enemigos es un StaticBody2D en la capa 9 (`collision_layer = 256`) (P81).
- `sistemas/entorno/locked_door.gd`: puerta con llave; con `require_interact`, `open_effect` (`CANDLES`, `MELT`) y `piece_tint` sirve de velas o de hielo (P57).
- `sistemas/entorno/encounter_visibility.gd`: muestra u oculta su nodo padre según un encuentro (P53).
- `sistemas/entorno/collapse_sequence.gd`: suelo que se hunde y huida con escombros, para `[!5]` (P64).
- `sistemas/entorno/dark_zone.gd`: zona oscura que se ilumina con la llama eterna (P65).
- `sistemas/entorno/clima_nieve.tscn` (`snow_area.gd`): escarcha, nieve que cae o ventisca en un rectángulo, sin arte y sin pintarse sobre la roca (P73, ruina). `sistemas/entorno/particulas_ambiente.tscn` (`ambient_particles.gd`): polvo, niebla baja, hojas, gotas del techo o brasas en todo el mapa, alrededor de la cámara, sin colocarlas a mano (P80, sección 8). `sistemas/entorno/map_ambience.gd`: luz ambiente y luces de los decorados.
- `objetos/entorno/palanca.tscn`: palanca que marca un `encounter_id` (P49).
- `objetos/entorno/sello.tscn`: sello de un contador (`seal_group`, `seal_id`, `seal_total`) (P55).
- `objetos/entorno/objeto_lore.tscn`: lore que se lee con E, con un diálogo en JSON (P50).
- `objetos/entorno/cofre_madera.tscn`: el cofre de todas las zonas (`c`), con aviso de tecla, apertura animada con luz y chispas, y botín (`coin_count`, `potion_count`); abierto no se cierra (P79).
- `sistemas/entorno/interaction_prompt.gd` (`UnderkingdomInteractionPrompt`): aviso "[E] Abrir" con la tecla o el botón del mando según lo último que se tocó; se crea por código con `place()`, `show_prompt()` y `hide_prompt()` (P79). Hoy lo usan el cofre y el Mimic; los demás interactuables siguen con su texto.
- `objetos/entorno/pared_agrietada.tscn`: pared falsa que se rompe a golpes (P48); `pared_agrietada_profundidades.tscn` la hereda con la roca de las profundidades. Un rompible suelta trozos de su dibujo con `break_debris` (`sistemas/efectos/debris.gd`, P80, sección 15).
- `objetos/entorno/rompible_selectivo.tscn`: solo se rompe con el tajo ascendente con Golpe final o con la Ultimate (P56).
- `objetos/entorno/ascensor.tscn`: ascensor minero (`:C:`), con `requires_encounter` (P60).
- `objetos/entorno/atuendo.tscn`: atuendo que se recoge (`outfit_id`) (P69); de él hereda la espada oxidada.
- `objetos/recogibles/mejora_encontrada.tscn`: mejora del mapa (`FOUND_UPGRADE_DEFINITIONS`) (P51, P58).
- `objetos/recogibles/fragmento_vida.tscn`: fragmento de vida; 4 dan un corazón (P54).
- `objetos/recogibles/llama_eterna.tscn`: llama eterna, que da la llave `antorcha` (P65).
- `objetos/recogibles/reliquia_habilidad.tscn`: reliquia que da una habilidad (P35).
- `sistemas/entorno/fuego_infernal.tscn`: fuego que solo se cruza con E5 (P61).
- `sistemas/entorno/fuego_decorado.tscn`: la llama de la trampa de fuego (`trampa_fuego.tscn`, letra `F`) sin daño, solo de decorado; va en la `_combate`. La usan las minas, en el suelo de la veta.
- `sistemas/proyectiles/onda_choque.tscn` (`UnderkingdomShockwave`): onda de choque a ras de suelo, baja, que se salta. Se lanza con `setup(lado, velocidad, recorrido, daño)` antes de añadirla; daña una vez y se para en paredes y bordes. La levanta el Salto del Rey Caído (P84). Para un proyectil en línea recta está `enemy_projectile.gd`.
- `sistemas/proyectiles/lluvia_flechas.gd` (`UnderkingdomArrowRain`): una columna de lluvia de flechas que avisa en el suelo (raya roja que late) y después cae y daña una vez. Se crea con `new()`, `setup(aviso, daño, alto)` y el origen en el suelo. La lanza el Caballero de la Reina (P85).
- `sistemas/proyectiles/rayo_hoja.gd` (`UnderkingdomLeafBeam`): alarga un rayo horizontal hasta la pared con los cuadros del Leaf Ranger; solo dibuja (`setup(lado, largo, fps)`). Lo usa el Rayo del Caballero (P85).
- Efectos para cualquier pieza (P80): `UnderkingdomCombatFX.play_dust(nodo, &"polvo_aterrizaje" | &"polvo_salto" | &"polvo_giro", pies, voltear)` (polvo apoyado en el suelo), `afterimage(sprite)` (estela), `sparkle_burst` (chispas, P79) y `play_sprite` (efectos de `SPRITE_FX`), en `sistemas/efectos/combat_fx.gd`.
- `sistemas/transiciones/screen_fade.gd` (`UnderkingdomScreenFade.change_scene(nodo, ruta)`): cambio de escena con fundido a negro; lo usa `map_transition.gd` (P80).
- `interfaces/hud/zone_title.gd` (`UnderkingdomZoneTitle`): nombre de la zona al entrar; las zonas están en `GameManager.ZONES` (P80). `show_boss(escena, nombre, epíteto)` saca el de un jefe.
- `sistemas/efectos/boss_ceremony.gd` (`UnderkingdomBossCeremony.play(jefe, al_terminar)`): cámara lenta, destello blanco, explosiones escalonadas (`explosion_jefe` y `explosion_jefe_grande` de `SPRITE_FX`, de `herramientas/efectos/generar_explosion.py`) y un silencio (`GameAudio.hush_music`); la usa `boss_arena.gd` (P80, sección 10).
- Dash en el aire (`air_dash`, P66): es una habilidad del Player, no una escena. Se da con `ability_reward` o con una reliquia.
- En `GameManager`:
  - llaves (`grant_key` / `has_key`);
  - `completed_encounters`;
  - habilidades (`unlock_ability` / `has_ability`, `ABILITY_DEFINITIONS`);
  - atuendos (`OUTFIT_DEFINITIONS`, `grant_outfit`; P59, P68). Su aspecto es un `SpriteFrames` en `objetos/equipo/`: `soldado.tres` (E2, P86) y `fire_knight.tres` (E5), cada uno con su generador en `herramientas/fotogramas/`.
