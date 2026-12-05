extends Area2D
class_name UnderkingdomSafeZone

## Zona segura (P81): la casa del sepulturero del cementerio. Mientras el Player
## está dentro, los enemigos no lo persiguen ni lo buscan (vuelven a su
## patrulla), un golpe no los pone en alerta y no le hacen daño, ni de contacto
## ni con un ataque que ya hubieran empezado (enemy_base.gd).
##
## Que no entren lo hacen las puertas (house_door.gd) y las barreras de la capa
## ENEMY_BARRIER_LAYER: cuerpos que solo chocan los enemigos (enemy_base.gd
## añade la capa a su máscara), así que el Player las cruza sin más.
##
## El rectángulo es `area_size`, centrado en el nodo; incluye las puertas, para
## que tampoco le peguen al Player plantado en el umbral.

## Capa de física de las barreras que solo paran a los enemigos.
const ENEMY_BARRIER_LAYER: int = 9

@export var area_size: Vector2 = Vector2(240.0, 96.0)

## Cuántas zonas seguras contienen a cada cuerpo, por su id de instancia.
static var _inside_count: Dictionary = {}

var _bodies: Array[Node2D] = []


static func shelters(body: Node) -> bool:
    return is_instance_valid(body) and int(_inside_count.get(body.get_instance_id(), 0)) > 0


func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    monitorable = false
    if get_node_or_null("CollisionShape2D") == null:
        var shape := RectangleShape2D.new()
        shape.size = area_size
        var collision := CollisionShape2D.new()
        collision.name = "CollisionShape2D"
        collision.shape = shape
        add_child(collision)
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
    for body in _bodies.duplicate():
        _forget(body)


func _on_body_entered(body: Node2D) -> void:
    if not body.is_in_group("player") or _bodies.has(body):
        return
    _bodies.append(body)
    var id := body.get_instance_id()
    _inside_count[id] = int(_inside_count.get(id, 0)) + 1


func _on_body_exited(body: Node2D) -> void:
    if _bodies.has(body):
        _forget(body)


func _forget(body: Node2D) -> void:
    _bodies.erase(body)
    if not is_instance_valid(body):
        return
    var id := body.get_instance_id()
    var count := int(_inside_count.get(id, 0)) - 1
    if count > 0:
        _inside_count[id] = count
    else:
        _inside_count.erase(id)
