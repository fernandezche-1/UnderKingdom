# Piezas a reutilizar

Lo que ya existe para montar una zona. Las escenas base no se tocan: estas piezas van en su `tiles_<zona>_combate.tscn`. El detalle de cada una está en su etapa, y cada una tiene un cuarto en la galería de la zona de pruebas (P71).

Los jefes están en la tabla de `CLAUDE.md`. El sonido está en P76.

- `scripts/combat/boss_arena.gd`: sala de jefe con `Puertas`, `Atajos`, `PuntosJefe`, `PuntoLlave` y `ability_reward`.
- `scripts/combat/wave_arena.gd`: arena con oleadas (`Oleadas/<n>/*`); al vencer la última marca `encounter_id`, y al morir el jugador se reinicia (P67).
- `scripts/environment/arena_barrier.gd`: puertas, rejas y trampillas, que se abren con `open_on_encounter` (P49) o con `open_on_seal_group` (P55).
- `scripts/environment/roll_gate.gd`: reja baja que solo se pasa rodando (P52).
- `scripts/environment/locked_door.gd`: puerta con llave; con `require_interact`, `open_effect` (`CANDLES`, `MELT`) y `piece_tint` sirve de velas o de hielo (P57).
- `scripts/environment/encounter_visibility.gd`: muestra u oculta su nodo padre según un encuentro (P53).
- `scripts/environment/collapse_sequence.gd`: suelo que se hunde y huida con escombros, para `[!5]` (P64).
- `scripts/environment/dark_zone.gd`: zona oscura que se ilumina con la llama eterna (P65).
- `escenas/sistemas/clima_nieve.tscn` (`snow_area.gd`): escarcha, nieve que cae o ventisca en un rectángulo, sin arte y sin pintarse sobre la roca (P73, ruina). `scripts/environment/map_ambience.gd`: luz ambiente y luces de los decorados.
- `escenas/objetos/palanca.tscn`: palanca que marca un `encounter_id` (P49).
- `escenas/objetos/sello.tscn`: sello de un contador (`seal_group`, `seal_id`, `seal_total`) (P55).
- `escenas/objetos/objeto_lore.tscn`: lore que se lee con E, con un diálogo en JSON (P50).
- `escenas/objetos/pared_agrietada.tscn`: pared falsa que se rompe a golpes (P48); `pared_agrietada_profundidades.tscn` la hereda con la roca de las profundidades.
- `escenas/objetos/rompible_selectivo.tscn`: solo se rompe con el tajo ascendente con Golpe final o con la Ultimate (P56).
- `escenas/objetos/ascensor.tscn`: ascensor minero (`:C:`), con `requires_encounter` (P60).
- `escenas/objetos/atuendo.tscn`: atuendo que se recoge (`outfit_id`) (P69); de él hereda la espada oxidada.
- `escenas/items/mejora_encontrada.tscn`: mejora del mapa (`FOUND_UPGRADE_DEFINITIONS`) (P51, P58).
- `escenas/items/fragmento_vida.tscn`: fragmento de vida; 4 dan un corazón (P54).
- `escenas/items/llama_eterna.tscn`: llama eterna, que da la llave `antorcha` (P65).
- `escenas/items/reliquia_habilidad.tscn`: reliquia que da una habilidad (P35).
- `escenas/sistemas/fuego_infernal.tscn`: fuego que solo se cruza con E5 (P61).
- Dash en el aire (`air_dash`, P66): es una habilidad del Player, no una escena. Se da con `ability_reward` o con una reliquia.
- En `GameManager`:
  - llaves (`grant_key` / `has_key`);
  - `completed_encounters`;
  - habilidades (`unlock_ability` / `has_ability`, `ABILITY_DEFINITIONS`);
  - atuendos (`OUTFIT_DEFINITIONS`, `grant_outfit`; P59, P68).
