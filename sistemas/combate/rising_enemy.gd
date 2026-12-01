extends "res://sistemas/combate/lunge_enemy.gd"
class_name UnderkingdomRisingEnemy

## Enemigo que espera enterrado (esqueleto de tumba). Mientras duerme se ve
## solo un montículo: no se mueve, no choca con el Player y no recibe daño.
## Al acercarse el Player sale de la tierra con su animación y pelea como un
## enemigo de embestida normal.

@export_category("Despertar")
@export var starts_dormant: bool = true
@export var rise_animation: StringName = &"rise"
## Cuadro de rise que se ve mientras duerme (el montículo de tierra).
@export_range(0, 20, 1) var dormant_frame: int = 1
@export_range(0.0, 600.0, 5.0) var wake_range: float = 85.0
@export_range(0.0, 600.0, 5.0) var wake_vertical_range: float = 60.0

@export_category("Cebo")
## Mayor que 0: mientras duerme enseña el aviso de los cofres ("E Abrir") con
## el Player a esta distancia, y late como ellos (chest_interactable.gd). Así
## el Mimic no se distingue de un cofre de verdad hasta que despierta.
@export_range(0.0, 160.0, 1.0) var bait_prompt_radius: float = 0.0
## Centro de la base del aviso, en píxeles desde el origen del enemigo.
@export var bait_prompt_position: Vector2i = Vector2i.ZERO

var _dormant: bool = false
var _bait_prompt: UnderkingdomInteractionPrompt = null
var _bait_pulse: float = 0.0
var _rise_time_left: float = 0.0
var _awake_collision_layer: int = 0


func _ready() -> void:
    super._ready()
    _awake_collision_layer = collision_layer
    if not starts_dormant or not sprite.sprite_frames.has_animation(rise_animation):
        return
    _dormant = true
    # Capa 0: el Player lo atraviesa y su ataque no lo detecta. La máscara se
    # mantiene para que siga apoyado en el suelo.
    collision_layer = 0
    sprite.play(rise_animation)
    sprite.pause()
    sprite.frame = mini(dormant_frame, sprite.sprite_frames.get_frame_count(rise_animation) - 1)
    if bait_prompt_radius > 0.0:
        _bait_prompt = UnderkingdomInteractionPrompt.new()
        _bait_prompt.name = "AvisoCebo"
        add_child(_bait_prompt)
        _bait_prompt.place(bait_prompt_position)
        # Pulsar E junto a él lo despierta, como si se intentara abrir.
        add_to_group("interactable")


func _process_special_state(delta: float) -> bool:
    if _rise_time_left > 0.0:
        _rise_time_left = maxf(_rise_time_left - delta, 0.0)
        velocity.x = 0.0
        if _rise_time_left <= 0.0:
            _play_if_exists(&"idle")
        return true

    if not _dormant:
        return false

    velocity.x = 0.0
    _update_bait(delta)
    if not is_instance_valid(_target):
        _find_target()
    if is_instance_valid(_target):
        var offset := _target.global_position - global_position
        if absf(offset.x) <= wake_range and absf(offset.y) <= wake_vertical_range:
            _wake(offset.x)
    return true


func _wake(direction_to_target: float) -> void:
    _dormant = false
    if _bait_prompt != null:
        _bait_prompt.hide_prompt()
        sprite.self_modulate = Color.WHITE
    collision_layer = _awake_collision_layer
    _face_direction(_normalized_direction(direction_to_target))
    # Sigue desde el montículo que ya se veía, sin volver al primer cuadro.
    var frame_count := sprite.sprite_frames.get_frame_count(rise_animation)
    var first := mini(dormant_frame, frame_count - 1)
    _rise_time_left = _animation_duration(rise_animation) * float(frame_count - first) / float(frame_count)
    _restart_if_exists(rise_animation)
    sprite.frame = first


## Solo con cebo y dormido: el Player cree que es un cofre.
func can_interact(player: Node) -> bool:
    return (
        _bait_prompt != null
        and _dormant
        and player is Node2D
        and global_position.distance_to((player as Node2D).global_position) <= bait_prompt_radius
    )


func interact(player: Node) -> bool:
    if not can_interact(player):
        return false
    _wake((player as Node2D).global_position.x - global_position.x)
    return true


## El aviso y el latido de un cofre cerrado, con el Player a bait_prompt_radius.
func _update_bait(delta: float) -> void:
    if _bait_prompt == null:
        return
    var player := get_tree().get_first_node_in_group("player") as Node2D
    var near := player != null and can_interact(player)
    if near:
        _bait_prompt.show_prompt()
        _bait_pulse = fmod(_bait_pulse + delta, UnderkingdomChest.PULSE_PERIOD)
        var glow := 0.5 - 0.5 * cos(_bait_pulse / UnderkingdomChest.PULSE_PERIOD * TAU)
        sprite.self_modulate = Color.WHITE.lerp(UnderkingdomChest.PULSE_COLOR, glow)
    elif _bait_prompt.is_shown():
        _bait_prompt.hide_prompt()
        _bait_pulse = 0.0
        sprite.self_modulate = Color.WHITE


func _is_special_invulnerable() -> bool:
    return _dormant or _rise_time_left > 0.0



func _can_deal_contact_damage() -> bool:
    return not _is_special_invulnerable() and super._can_deal_contact_damage()
