extends StaticBody2D
class_name UnderkingdomHouseDoor

## Puerta de madera de una zona segura (P81): la casa del sepulturero.
##
## Se abre sola al acercarse el Player y se cierra al alejarse; el Player nunca
## choca con ella. A los enemigos los para siempre, abierta o cerrada: su
## colisión va solo en la capa de las barreras de enemigos
## (UnderkingdomSafeZone.ENEMY_BARRIER_LAYER), que enemy_base.gd pone en la
## máscara de todo enemigo y el Player no tiene en la suya. Así ninguno entra en
## la casa, tampoco los que vuelan.
##
## El nodo va en el centro del hueco (una pieza de ancho y cuatro de alto, como
## la colisión de la escena). El dibujo, de generar_puerta_casa.py, trae la
## bisagra a la derecha: con `hinge_right` en false se voltea.

const DOOR_TEXTURE := preload("res://graficos/objetos/puerta_casa.png")
const FRAME_COUNT: int = 3

## Bisagra a la derecha (el lado de dentro de la puerta oeste de la casa).
@export var hinge_right: bool = true
## Distancia en px, desde el borde de la puerta, a la que se abre.
@export_range(0.0, 96.0, 1.0) var open_distance: float = 28.0
## Distancia extra para volver a cerrarse, para que no tiemble en el límite.
@export_range(0.0, 32.0, 1.0) var close_margin: float = 10.0
## Segundos por cuadro al abrirse o cerrarse.
@export_range(0.01, 0.5, 0.01) var frame_time: float = 0.05

var _sprite: Sprite2D = null
var _player: Node2D = null
var _player_shape: CollisionShape2D = null
var _open: bool = false
var _frame: int = 0
var _frame_left: float = 0.0


func _ready() -> void:
    collision_layer = 0
    collision_mask = 0
    set_collision_layer_value(UnderkingdomSafeZone.ENEMY_BARRIER_LAYER, true)
    add_to_group("puerta_casa")
    _sprite = Sprite2D.new()
    _sprite.name = "Dibujo"
    _sprite.texture = DOOR_TEXTURE
    _sprite.hframes = FRAME_COUNT
    _sprite.flip_h = not hinge_right
    add_child(_sprite)
    _sprite.frame = 0


func _physics_process(delta: float) -> void:
    if not _find_player():
        return
    var wanted := _player_near()
    if wanted != _open:
        _open = wanted
        _frame_left = 0.0
        GameAudio.for_actor(&"puerta", self, 1.15 if _open else 0.85, -16.0)
    var target := FRAME_COUNT - 1 if _open else 0
    if _frame == target:
        return
    _frame_left -= delta
    if _frame_left > 0.0:
        return
    _frame_left = frame_time
    _frame += 1 if target > _frame else -1
    _sprite.frame = _frame


func is_open() -> bool:
    return _open


func _player_near() -> bool:
    var door := _door_rect()
    var reach := open_distance + (close_margin if _open else 0.0)
    return door.grow_individual(reach, 0.0, reach, 0.0).intersects(_player_rect())


func _door_rect() -> Rect2:
    var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
    var size := Vector2(16.0, 64.0)
    var center := global_position
    if shape_node != null and shape_node.shape is RectangleShape2D:
        size = (shape_node.shape as RectangleShape2D).size
        center = shape_node.global_position
    return Rect2(center - size * 0.5, size)


func _player_rect() -> Rect2:
    if _player_shape != null and _player_shape.shape is RectangleShape2D:
        var size := (_player_shape.shape as RectangleShape2D).size
        return Rect2(_player_shape.global_position - size * 0.5, size)
    if _player_shape != null and _player_shape.shape is CapsuleShape2D:
        var capsule := _player_shape.shape as CapsuleShape2D
        var size := Vector2(capsule.radius * 2.0, capsule.height)
        return Rect2(_player_shape.global_position - size * 0.5, size)
    return Rect2(_player.global_position - Vector2(8.0, 40.0), Vector2(16.0, 40.0))


func _find_player() -> bool:
    if is_instance_valid(_player):
        return true
    _player = get_tree().get_first_node_in_group("player") as Node2D
    if _player == null:
        return false
    _player_shape = _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    return true
