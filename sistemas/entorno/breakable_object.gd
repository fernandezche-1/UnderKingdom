extends StaticBody2D
class_name UnderkingdomBreakableObject

## Base reutilizable para cajas, estatuas y otros objetos del escenario.
## Recibe daño de los ataques del Player, cambia de estado visual y conserva
## los escombros una vez destruido.

signal damaged(current_health: float, max_health: float)
signal destroyed

const COIN_SCENE: PackedScene = preload("res://objetos/entorno/coin_pickup.tscn")
const POTION_SCENE: PackedScene = preload("res://objetos/entorno/potion_pickup.tscn")

@export_category("Objeto rompible")
@export_range(0.25, 20.0, 0.25) var max_health: float = 3.0
@export_range(0, 10, 1) var intact_frame: int = 0
@export_range(0, 10, 1) var damaged_frame: int = 1
@export_range(0, 10, 1) var critical_frame: int = 2
@export_range(0, 10, 1) var destroyed_frame: int = 3
@export_range(0.0, 1.0, 0.05) var critical_health_ratio: float = 0.50
@export var disable_collision_when_destroyed: bool = true
## Oculta el sprite al romperse (para piezas sin cuadro de escombros, como la
## pared agrietada mientras no tenga su arte).
@export var hide_sprite_when_destroyed: bool = false

@export_category("Al romperse")
## Nube de polvo (efecto "muerte" de UnderkingdomCombatFX) en el centro de la
## colisión. Solo al romperlo el Player, no al recargar el mapa ya roto.
@export var break_puff: bool = false
## Sacudida de la cámara en píxeles (0 = sin sacudida). Usa shake() de la
## cámara, que solo mueve offset.
@export_range(0.0, 8.0, 1.0) var break_shake_strength: float = 0.0
@export_range(0.0, 1.0, 0.01) var break_shake_time: float = 0.2
## Trozos del dibujo que saltan, rebotan en el suelo y se apagan (P80, sección
## 15; UnderkingdomDebris). 0 = ninguno.
@export_range(0, 24, 1) var break_debris: int = 0

@export_category("Drops")
@export_range(0, 20, 1) var coin_drop_count: int = 0
@export_range(0, 20, 1) var potion_drop_count: int = 0
@export var coin_drop_offsets: PackedVector2Array = PackedVector2Array()
@export var potion_drop_offsets: PackedVector2Array = PackedVector2Array()

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var current_health: float = 0.0
var is_destroyed: bool = false


func _ready() -> void:
    current_health = max_health
    sprite.stop()
    _set_frame(intact_frame)
    # Si ya se rompió antes de recargar el mapa (muerte), aparece roto y sin botín.
    if GameManager.is_object_consumed(self):
        _break_object(false)


func take_damage_from(_source_global_position: Vector2, amount: float) -> bool:
    return take_damage(amount)


func take_continuous_damage_from(_source_global_position: Vector2, amount: float) -> bool:
    return take_damage(amount)


func take_damage(amount: float) -> bool:
    if is_destroyed or amount <= 0.0:
        return false

    current_health = maxf(current_health - amount, 0.0)
    damaged.emit(current_health, max_health)

    if current_health <= 0.0:
        _break_object()
    else:
        _refresh_damage_frame()

    return true


func _refresh_damage_frame() -> void:
    if current_health <= max_health * critical_health_ratio:
        _set_frame(critical_frame)
    elif current_health < max_health:
        _set_frame(damaged_frame)
    else:
        _set_frame(intact_frame)


func _break_object(give_drops: bool = true) -> void:
    if is_destroyed:
        return

    is_destroyed = true
    current_health = 0.0
    # El dibujo de antes de romperse, del que salen los escombros.
    var look := _current_frame_texture()
    _set_frame(destroyed_frame)

    # El objeto deja de bloquear y de recibir golpes, pero conserva escombros.
    collision_layer = 0
    collision_mask = 0
    if disable_collision_when_destroyed and collision_shape != null:
        collision_shape.set_deferred("disabled", true)
    if hide_sprite_when_destroyed and sprite != null:
        sprite.visible = false

    if give_drops:
        GameManager.mark_object_consumed(self)
        _spawn_configured_drops()
        _play_break_feedback(look)
        destroyed.emit()


func _play_break_feedback(look: Texture2D = null) -> void:
    if break_puff:
        UnderkingdomCombatFX.death_puff(self)
    if break_debris > 0:
        _spawn_debris(look)
    if break_shake_strength <= 0.0:
        return
    var camera := get_viewport().get_camera_2d()
    if camera != null and camera.has_method("shake"):
        camera.call("shake", break_shake_strength, break_shake_time)


## Escombros hacia el lado contrario al Player, desde donde se dibuja el sprite.
func _spawn_debris(look: Texture2D) -> void:
    var rect := _sprite_rect(look)
    var side := 1.0
    var player := get_tree().get_first_node_in_group("player") as Node2D
    if player != null and player.global_position.x > rect.get_center().x:
        side = -1.0
    var tint := Color.WHITE
    if sprite != null:
        tint = sprite.modulate * sprite.self_modulate
    UnderkingdomDebris.burst(self, look, rect, break_debris, side, tint)


## Rectángulo global del dibujo (sin escala ni giro, como los rompibles). Sin
## textura, el de la colisión.
func _sprite_rect(look: Texture2D) -> Rect2:
    if sprite != null and look != null:
        var size := look.get_size()
        var top_left := sprite.global_position + sprite.offset
        if sprite.centered:
            top_left -= (size * 0.5).floor()
        return Rect2(top_left, size)
    var shape := collision_shape.shape if collision_shape != null else null
    if shape != null:
        var local := shape.get_rect()
        return Rect2(collision_shape.global_position + local.position, local.size)
    return Rect2(global_position - Vector2(8.0, 8.0), Vector2(16.0, 16.0))


func _current_frame_texture() -> Texture2D:
    if sprite == null or sprite.sprite_frames == null:
        return null
    if not sprite.sprite_frames.has_animation(sprite.animation):
        return null
    if sprite.sprite_frames.get_frame_count(sprite.animation) <= 0:
        return null
    return sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)


func _set_frame(frame_index: int) -> void:
    if sprite == null or sprite.sprite_frames == null:
        return
    var count := sprite.sprite_frames.get_frame_count(sprite.animation)
    if count <= 0:
        return
    sprite.frame = clampi(frame_index, 0, count - 1)


func _spawn_configured_drops() -> void:
    # Las monedas saltan del centro y van solas al Player (P80, sección 11).
    # Con coin_drop_offsets, salen quietas donde digan, como antes.
    if coin_drop_offsets.is_empty():
        var origin := collision_shape.global_position if collision_shape != null else global_position
        UnderkingdomCollectiblePickup.spawn_coin_burst(get_parent(), origin, coin_drop_count)
    else:
        for index in range(coin_drop_count):
            var offset := _drop_offset(coin_drop_offsets, index, coin_drop_count, Vector2(0, -10))
            _spawn_drop(COIN_SCENE, offset)

    for index in range(potion_drop_count):
        var offset := _drop_offset(potion_drop_offsets, index, potion_drop_count, Vector2(0, -18))
        _spawn_drop(POTION_SCENE, offset)


func _spawn_drop(scene: PackedScene, offset: Vector2) -> void:
    if scene == null or get_parent() == null:
        return
    var drop := scene.instantiate()
    get_parent().add_child(drop)
    if drop is Node2D:
        (drop as Node2D).global_position = global_position + offset


func _drop_offset(offsets: PackedVector2Array, index: int, count: int, base: Vector2) -> Vector2:
    if index < offsets.size():
        return offsets[index]
    var center := (float(count) - 1.0) * 0.5
    return base + Vector2((float(index) - center) * 8.0, 0.0)
