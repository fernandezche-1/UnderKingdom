extends Area2D
class_name UnderkingdomShockwave

## Onda de choque a ras de suelo (P84). La levanta el Salto aplastante del Rey
## Caído al caer: sale una a cada lado. Corre en línea recta por el suelo, daña
## al Player una sola vez y se deshace contra una pared, en un borde o al
## acabar su recorrido. Es baja (unos 11 px): se esquiva saltándola.
##
## El origen es el suelo, bajo el centro de la onda. El daño sale de su propia
## posición, no de la del jefe, así que el parry no aturde a nadie (es un golpe
## rojo); la guardia la bloquea como cualquier golpe.

@export_range(20.0, 600.0, 5.0) var speed: float = 200.0
## Lo que recorre antes de deshacerse, si no la para una pared.
@export_range(16.0, 640.0, 4.0) var travel_distance: float = 160.0
@export_range(0.25, 4.0, 0.25) var damage: float = 0.5
@export var target_group: StringName = &"player"
## Lo que la para (paredes) y la sostiene (suelo): el terreno y las barreras.
## Los cuerpos que se mueven (el Player, los enemigos) no la paran.
@export_flags_2d_physics var terrain_mask: int = 1
## Las one-way también la sostienen.
@export_flags_2d_physics var floor_mask: int = 3
@export_range(0.05, 1.0, 0.05) var fade_time: float = 0.18

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: CollisionShape2D = $CollisionShape2D

## 1 hacia la derecha, -1 hacia la izquierda.
var direction: float = 1.0
var _travelled: float = 0.0
var _hit_done: bool = false
var _ending: bool = false


## Se llama antes de añadirla al árbol.
func setup(move_direction: float, wave_speed: float, distance: float, wave_damage: float) -> void:
    direction = -1.0 if move_direction < 0.0 else 1.0
    speed = wave_speed
    travel_distance = distance
    damage = wave_damage


func _ready() -> void:
    sprite.flip_h = direction < 0.0
    # La caja va en la mitad de delante, donde está la cresta.
    hitbox.position.x = absf(hitbox.position.x) * direction
    sprite.play(&"default")


func _physics_process(delta: float) -> void:
    if _ending:
        return
    var step := speed * delta
    if _blocked_ahead(step):
        _end()
        return
    global_position.x += direction * step
    _travelled += step
    _try_hit()
    if _travelled >= travel_distance:
        _end()


func _try_hit() -> void:
    if _hit_done:
        return
    for body in get_overlapping_bodies():
        if not body.is_in_group(target_group) or UnderkingdomSafeZone.shelters(body):
            continue
        if not body.has_method("take_damage_from"):
            continue
        var result: Variant = body.call("take_damage_from", global_position, damage)
        if typeof(result) != TYPE_BOOL or bool(result):
            _hit_done = true
            return


## Pared delante (a media altura de la cresta) o sin suelo delante.
func _blocked_ahead(step: float) -> bool:
    var space := get_world_2d().direct_space_state
    var front := absf(hitbox.position.x) + _half_width() + step
    var from := global_position + Vector2(0.0, -6.0)
    var exclude: Array[RID] = []
    for i in 4:
        var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(front * direction, 0.0), terrain_mask, exclude)
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            break
        var collider := hit.get("collider") as Object
        if collider is CharacterBody2D or collider is RigidBody2D:
            exclude.append(hit.get("rid") as RID)
            continue
        return true

    var foot := global_position + Vector2(front * direction, -2.0)
    var floor_query := PhysicsRayQueryParameters2D.create(foot, foot + Vector2(0.0, 8.0), floor_mask)
    return space.intersect_ray(floor_query).is_empty()


func _half_width() -> float:
    var rect := hitbox.shape as RectangleShape2D
    return rect.size.x * 0.5 if rect != null else 8.0


## Se deshace: deja de dañar, suelta un poco de polvo y se apaga.
func _end() -> void:
    if _ending:
        return
    _ending = true
    set_deferred("monitoring", false)
    UnderkingdomCombatFX.play_dust(self, &"polvo_giro", global_position, direction < 0.0)
    var tween := create_tween()
    tween.tween_property(sprite, "modulate:a", 0.0, fade_time)
    tween.tween_callback(queue_free)
