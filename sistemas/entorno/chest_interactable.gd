extends AnimatedSprite2D
class_name UnderkingdomChest

## Cofre de dos estados: frame 0 cerrado, frame 1 abierto.
## Al acercarse sale el aviso de la tecla o el botón (interaction_prompt.gd)
## y el cofre late en cálido. Con E se abre una sola vez y se queda abierto:
## anima la tapa (opening_frames), enciende una luz, suelta chispas y después
## el botín. Abierto ya no se puede usar, así que E vuelve a ser la Ultimate.

const COIN_SCENE: PackedScene = preload("res://objetos/entorno/coin_pickup.tscn")
const POTION_SCENE: PackedScene = preload("res://objetos/entorno/potion_pickup.tscn")

## Latido del cofre mientras se ve el aviso.
const PULSE_COLOR := Color(1.15, 1.08, 0.95)
const PULSE_PERIOD: float = 1.2
## Destello del sprite, luz y chispas al levantarse la tapa.
const FLASH_COLOR := Color(1.2, 1.12, 1.0)
const LIGHT_COLOR := Color(1.0, 0.78, 0.42)
const SPARK_COLOR := Color(1.0, 0.92, 0.55)
## Altura de la boca del cofre sobre su centro, en píxeles.
const MOUTH_HEIGHT: float = 8.0
## Distancia mínima del centro de cada pickup a una pared: su radio y 1 px.
const LOOT_WALL_MARGIN: float = 8.0

@export_category("Interaccion")
@export_range(16.0, 160.0, 1.0) var interaction_radius: float = 54.0
## Texto del aviso, al lado de la tecla.
@export var prompt_text: String = "Abrir"

@export_category("Apertura")
## Animación de la tapa ("default", sin bucle), con el cofre abierto en el
## último cuadro. Vacía: pasa del cuadro cerrado al abierto sin animar.
@export var opening_frames: SpriteFrames
## Cuánto se mueve el sprite durante la animación para que su base y su
## centro coincidan con los del cofre (se suma a offset).
@export var opening_offset: Vector2 = Vector2.ZERO
## Cuadro de opening_frames con la tapa arriba: ahí salen la luz y las chispas.
@export_range(0, 20, 1) var opening_burst_frame: int = 1
@export_range(0.0, 3.0, 0.05) var light_energy: float = 0.8
@export_range(0.1, 3.0, 0.05) var light_time: float = 0.8

@export_category("Loot")
@export_range(0, 20, 1) var coin_count: int = 0
@export_range(0, 20, 1) var potion_count: int = 0
@export var coin_offsets: PackedVector2Array = PackedVector2Array()
@export var potion_offsets: PackedVector2Array = PackedVector2Array()

static var _light_texture: GradientTexture2D = null

var is_open: bool = false
var loot_given: bool = false
var _opening: bool = false
var _burst_done: bool = false
var _pulse_time: float = 0.0
var _prompt: UnderkingdomInteractionPrompt = null
var _used_loot_x: Array[float] = []


func _ready() -> void:
    # Si ya se abrió, conserva el frame y vuelve a mostrar solo el botín pendiente.
    var chest_key := _persistent_chest_key()
    loot_given = GameManager.consumed_objects.has(chest_key) if not chest_key.is_empty() else GameManager.is_object_consumed(self)
    is_open = loot_given
    _set_frame(1 if is_open else 0)
    add_to_group("interactable")
    _build_prompt()
    if loot_given:
        call_deferred("_spawn_loot")


func _process(delta: float) -> void:
    if _prompt == null or _opening:
        return
    var player := get_tree().get_first_node_in_group("player") as Node2D
    var near := player != null and can_interact(player)
    if near:
        _prompt.show_prompt()
        _pulse_time = fmod(_pulse_time + delta, PULSE_PERIOD)
        var glow := 0.5 - 0.5 * cos(_pulse_time / PULSE_PERIOD * TAU)
        self_modulate = Color.WHITE.lerp(PULSE_COLOR, glow)
    elif _prompt.is_shown():
        _prompt.hide_prompt()
        _pulse_time = 0.0
        self_modulate = Color.WHITE


func can_interact(player: Node) -> bool:
    if is_open or _opening or not (player is Node2D):
        return false
    return global_position.distance_to((player as Node2D).global_position) <= interaction_radius


func interact(player: Node) -> bool:
    if not can_interact(player):
        return false
    _open_chest()
    return true


func _open_chest() -> void:
    is_open = true
    _opening = true
    _burst_done = false
    _pulse_time = 0.0
    self_modulate = Color.WHITE
    _prompt.hide_prompt()
    GameAudio.for_actor(&"cofre", self)

    loot_given = true
    var chest_key := _persistent_chest_key()
    if chest_key.is_empty():
        GameManager.mark_object_consumed(self)
    else:
        GameManager.consumed_objects[chest_key] = true
        GameManager.request_autosave()

    await _play_opening()
    _set_frame(1)
    _opening = false
    _spawn_loot()


## Anima la tapa con opening_frames y deja el SpriteFrames y el offset de
## siempre. Sin animación, solo cambia al cuadro abierto.
func _play_opening() -> void:
    var frames := opening_frames
    if frames == null or not frames.has_animation(&"default") or frames.get_frame_count(&"default") < 2:
        _set_frame(1)
        _opening_burst()
        return

    var closed_frames := sprite_frames
    var closed_animation := animation
    var closed_offset := offset
    sprite_frames = frames
    offset = closed_offset + opening_offset
    frame_changed.connect(_on_opening_frame_changed)
    play(&"default")
    await animation_finished
    frame_changed.disconnect(_on_opening_frame_changed)
    stop()
    sprite_frames = closed_frames
    animation = closed_animation
    offset = closed_offset
    _opening_burst()


func _on_opening_frame_changed() -> void:
    if frame >= opening_burst_frame:
        _opening_burst()


## Destello, luz cálida y chispas en la boca del cofre. Una vez por apertura.
func _opening_burst() -> void:
    if _burst_done:
        return
    _burst_done = true
    var mouth := to_global(Vector2(0.0, -MOUTH_HEIGHT))

    self_modulate = FLASH_COLOR
    var flash := create_tween()
    flash.tween_property(self, "self_modulate", Color.WHITE, 0.3)

    var light := PointLight2D.new()
    light.name = "LuzApertura"
    light.texture = _glow_texture()
    light.color = LIGHT_COLOR
    light.energy = 0.0
    light.position = Vector2(0.0, -MOUTH_HEIGHT)
    add_child(light)
    var fade := light.create_tween()
    fade.tween_property(light, "energy", light_energy, light_time * 0.15)
    fade.tween_property(light, "energy", 0.0, light_time * 0.85).set_ease(Tween.EASE_IN)
    fade.tween_callback(light.queue_free)

    UnderkingdomCombatFX.sparkle_burst(self, mouth, SPARK_COLOR, 16)


static func _glow_texture() -> GradientTexture2D:
    if _light_texture != null:
        return _light_texture
    var gradient := Gradient.new()
    gradient.set_color(0, Color.WHITE)
    gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
    gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.6))
    _light_texture = GradientTexture2D.new()
    _light_texture.gradient = gradient
    _light_texture.fill = GradientTexture2D.FILL_RADIAL
    _light_texture.fill_from = Vector2(0.5, 0.5)
    _light_texture.fill_to = Vector2(1.0, 0.5)
    _light_texture.width = 112
    _light_texture.height = 112
    return _light_texture


func _build_prompt() -> void:
    _prompt = UnderkingdomInteractionPrompt.new()
    _prompt.name = "Aviso"
    _prompt.text = prompt_text
    add_child(_prompt)
    _prompt.place(Vector2i(0, -roundi(_sprite_half_height()) - 3))


func _sprite_half_height() -> float:
    if sprite_frames == null or not sprite_frames.has_animation(animation) or sprite_frames.get_frame_count(animation) == 0:
        return 8.0
    var texture := sprite_frames.get_frame_texture(animation, 0)
    return 8.0 if texture == null else texture.get_height() * 0.5


func _set_frame(index: int) -> void:
    stop()
    frame = index
    frame_progress = 0.0


func _spawn_loot() -> void:
    _used_loot_x.clear()
    var total_loot := coin_count + potion_count
    var offsets: Array[Vector2] = []
    var slot_index := 0
    for index in range(coin_count):
        var offset := _offset_for_index(coin_offsets, index, total_loot, 16.0, Vector2(0, 8), slot_index)
        offsets.append(_separate_loot_offset(offset, slot_index, total_loot, 16.0))
        slot_index += 1

    for index in range(potion_count):
        var offset := _offset_for_index(potion_offsets, index, total_loot, 16.0, Vector2(0, 8), slot_index)
        offsets.append(_separate_loot_offset(offset, slot_index, total_loot, 16.0))
        slot_index += 1

    _fit_loot_between_walls(offsets)
    for index in range(coin_count):
        _spawn_drop(COIN_SCENE, offsets[index], "coin", index)
    for index in range(potion_count):
        _spawn_drop(POTION_SCENE, offsets[coin_count + index], "potion", index)


## Deja el botín entre las paredes que el cofre tiene a los lados, a la altura
## del botín: si toca una, lo corre hacia el otro lado; si no cabe, lo junta.
func _fit_loot_between_walls(offsets: Array[Vector2]) -> void:
    if offsets.is_empty():
        return
    var min_x := INF
    var max_x := -INF
    for offset in offsets:
        min_x = minf(min_x, offset.x)
        max_x = maxf(max_x, offset.x)
    var origin := _loot_spawn_position()
    var reach := maxf(absf(min_x), absf(max_x)) + LOOT_WALL_MARGIN + 16.0
    var low := -maxf(_free_distance(origin, Vector2(-reach, 0.0)) - LOOT_WALL_MARGIN, 0.0)
    var high := maxf(_free_distance(origin, Vector2(reach, 0.0)) - LOOT_WALL_MARGIN, 0.0)
    var squeeze := 1.0
    if max_x - min_x > high - low:
        squeeze = (high - low) / (max_x - min_x)
    var shift := 0.0
    if min_x * squeeze < low:
        shift = low - min_x * squeeze
    elif max_x * squeeze > high:
        shift = high - max_x * squeeze
    for index in offsets.size():
        offsets[index].x = roundf(offsets[index].x * squeeze + shift)


## Distancia libre desde origin en la dirección de motion, hasta la primera
## colisión del mundo (capa 1); sin colisión, la longitud de motion.
func _free_distance(origin: Vector2, motion: Vector2) -> float:
    var hit := _world_ray(origin, origin + motion)
    return motion.length() if hit.is_empty() else origin.distance_to(hit.position)


func _world_ray(from: Vector2, to: Vector2) -> Dictionary:
    var query := PhysicsRayQueryParameters2D.create(from, to, 1)
    var excluded: Array[RID] = []
    for player in get_tree().get_nodes_in_group("player"):
        if player is CollisionObject2D:
            excluded.append((player as CollisionObject2D).get_rid())
    query.exclude = excluded
    return get_world_2d().direct_space_state.intersect_ray(query)


func _spawn_drop(scene: PackedScene, offset: Vector2, loot_type: String, loot_index: int) -> void:
    var parent := get_parent() as Node2D
    if scene == null or parent == null:
        return

    var chest_key := _persistent_chest_key()
    var loot_key := "%s|loot_%s_%d" % [chest_key, loot_type, loot_index] if not chest_key.is_empty() else ""
    if not loot_key.is_empty() and GameManager.consumed_objects.has(loot_key):
        return

    var spawn_global := _loot_spawn_position()
    var landing_global := _find_landing_position(spawn_global, spawn_global + offset)
    var launch_global := spawn_global + Vector2(offset.x * 0.2, -14.0)
    var drop := scene.instantiate()
    if drop is Node2D:
        # Asigna coordenadas locales antes de add_child: el _ready del pickup
        # crea su Tween inmediatamente al entrar en el árbol.
        (drop as Node2D).position = parent.to_local(launch_global)
        if drop.has_method("configure_chest_ejection"):
            drop.call("configure_chest_ejection", landing_global, loot_key)
    parent.add_child(drop)


func _persistent_chest_key() -> String:
    var chest_key := GameManager.object_key(self)
    if chest_key.is_empty():
        var current_scene := get_tree().current_scene
        if current_scene != null:
            chest_key = "%s|%s" % [GameManager.persistent_scene_path(current_scene.scene_file_path), current_scene.get_path_to(self)]
    return chest_key


func _loot_spawn_position() -> Vector2:
    var marker := get_node_or_null("LootSpawnPoint") as Marker2D
    return marker.global_position if marker != null else global_position


## Suelo bajo candidate. El rayo sale a la altura de la boca del cofre, que
## siempre está en aire libre: si saliera más arriba, con el techo cerca del
## cofre empezaría dentro de la roca y el botín acababa en el techo. Los rayos
## no ven las plataformas de un sentido: sin colisión, el suelo es el del cofre.
func _find_landing_position(spawn_global: Vector2, candidate: Vector2) -> Vector2:
    var hit := _world_ray(
        Vector2(candidate.x, spawn_global.y - MOUTH_HEIGHT),
        candidate + Vector2(0.0, 64.0)
    )
    if hit.is_empty():
        return Vector2(candidate.x, global_position.y + _sprite_half_height() * global_scale.y - 7.0)
    # El pickup tiene un radio de 7 px; dejar su centro justo sobre la superficie.
    return Vector2(candidate.x, float(hit.position.y) - 7.0)


func _offset_for_index(
    offsets: PackedVector2Array,
    index: int,
    count: int,
    spacing: float,
    base: Vector2,
    slot_index: int
) -> Vector2:
    if index < offsets.size():
        return offsets[index]

    var center := (float(count) - 1.0) * 0.5
    return base + Vector2((float(slot_index) - center) * spacing, 0.0)


func _separate_loot_offset(offset: Vector2, slot_index: int, count: int, spacing: float) -> Vector2:
    var desired_x := offset.x
    var default_center := (float(count) - 1.0) * 0.5
    var default_x := (float(slot_index) - default_center) * spacing
    if _loot_x_is_free(desired_x, spacing):
        _used_loot_x.append(desired_x)
        return offset

    for radius in range(1, count + 2):
        var left_x := desired_x - float(radius) * spacing
        var right_x := desired_x + float(radius) * spacing
        var candidates := [left_x, right_x]
        if absf(right_x - default_x) < absf(left_x - default_x):
            candidates = [right_x, left_x]
        for candidate_x in candidates:
            if _loot_x_is_free(candidate_x, spacing):
                offset.x = candidate_x
                _used_loot_x.append(candidate_x)
                return offset

    offset.x = default_x
    _used_loot_x.append(default_x)
    return offset


func _loot_x_is_free(candidate_x: float, spacing: float) -> bool:
    for used_x in _used_loot_x:
        if absf(candidate_x - used_x) < spacing:
            return false
    return true
