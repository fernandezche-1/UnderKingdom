extends StaticBody2D
class_name UnderkingdomArenaBarrier

## Puerta o barrera sólida que se abre y se cierra (sala de jefe, atajo,
## puerta con llave). La colisión es la del CollisionShape2D hijo: un
## rectángulo de 16 px de grosor y largo múltiplo de 16. Si es más alto que
## ancho es una puerta vertical; si no, una trampilla horizontal.
## Se dibuja con piezas del tileset del nivel, sin arte nuevo: inicio (arriba o
## izquierda), cuerpo repetido y final (abajo o derecha).

const TILE := 16.0

@export var piece_start: Texture2D
@export var piece_middle: Texture2D
@export var piece_end: Texture2D
@export_range(0.0, 1.0, 0.05) var fade_time: float = 0.25
@export var start_closed: bool = false
## Si no está vacío, la barrera se abre cuando GameManager marca este encuentro
## (una palanca, una arena superada...). Si ya estaba marcado al cargar la
## escena, empieza abierta. Varias barreras pueden escuchar el mismo id. No
## combinar con los Atajos de boss_arena.gd, que deciden ellos mismos.
@export var open_on_encounter: String = ""
## Si no está vacío, la barrera se abre al activarse todos los sellos de este
## grupo (seal.gd, P55). Es lo mismo que poner "sellos:<grupo>" en
## open_on_encounter, que tiene prioridad si también se rellena.
@export var open_on_seal_group: String = ""

@export_group("Temblor y polvo")
## Al abrirse, las piezas tiemblan este tiempo antes de desvanecerse y sueltan
## polvo (P80, sección 15). 0 = se desvanecen enseguida, sin temblor ni polvo.
@export_range(0.0, 1.0, 0.05) var open_shake_time: float = 0.25
## Al cerrarse, un golpe: tiemblan un momento y sale polvo de la base.
@export var close_thud: bool = true

@onready var collision: CollisionShape2D = $CollisionShape2D

## Desplazamiento de las piezas al temblar, en píxeles, cada SHAKE_STEP s.
const SHAKE_PATTERN: Array[int] = [1, -1, 1, 0, -1, 1, -1, 0]
const SHAKE_STEP := 0.04
const CLOSE_SHAKE_TIME := 0.12

var closed: bool = false
var _pieces: Node2D = null
var _tween: Tween = null


func _ready() -> void:
    _build_pieces()
    if open_on_encounter.is_empty() and not open_on_seal_group.is_empty():
        open_on_encounter = GameManager.seal_group_encounter(open_on_seal_group)
    if not open_on_encounter.is_empty():
        if GameManager.is_encounter_completed(open_on_encounter):
            start_closed = false
        elif not GameManager.encounter_completed.is_connected(_on_encounter_completed):
            GameManager.encounter_completed.connect(_on_encounter_completed)
    set_closed(start_closed, false)


func _on_encounter_completed(encounter_id: String) -> void:
    if encounter_id == open_on_encounter and closed:
        open()


func close() -> void:
    set_closed(true)


func open() -> void:
    set_closed(false)


func set_closed(value: bool, animated: bool = true) -> void:
    # Solo tiembla y suelta polvo si de verdad se abre o se cierra.
    var changed := closed != value
    if changed and animated:
        GameAudio.for_actor(&"puerta", self, 0.88 if value else 1.16, -15.0)
    closed = value
    # Diferido: se suele llamar desde la señal de un Area2D (consulta de física).
    collision.set_deferred("disabled", not value)

    if _tween != null:
        _tween.kill()
    if _pieces != null:
        _pieces.position = Vector2.ZERO
    var target_alpha := 1.0 if value else 0.0
    if not animated or fade_time <= 0.0:
        _pieces.modulate.a = target_alpha
        _pieces.visible = value
        return

    _pieces.visible = true
    _tween = create_tween()
    var rumble := changed and _rumbles()
    if not value and rumble and open_shake_time > 0.0:
        # Tiembla entera y suelta polvo antes de desvanecerse.
        _pieces.modulate.a = 1.0
        _release_dust(false)
        _tween.tween_method(_shake_pieces, 0.0, open_shake_time, open_shake_time)
        _tween.tween_callback(_shake_pieces.bind(-1.0))
    _tween.tween_property(_pieces, "modulate:a", target_alpha, fade_time)
    if not value:
        _tween.tween_callback(_pieces.hide)
    elif rumble and close_thud:
        # Al cerrarse del todo, el golpe.
        _tween.tween_callback(_release_dust.bind(true))
        _tween.tween_method(_shake_pieces, 0.0, CLOSE_SHAKE_TIME, CLOSE_SHAKE_TIME)
        _tween.tween_callback(_shake_pieces.bind(-1.0))


## Si tiembla y suelta polvo al abrirse y cerrarse. Una puerta con otro efecto
## (velas, hielo que se derrite) lo quita.
func _rumbles() -> bool:
    return true


## Mueve las piezas de lado con SHAKE_PATTERN, en píxel entero. Con un tiempo
## negativo, las devuelve a su sitio.
func _shake_pieces(time: float) -> void:
    if _pieces == null:
        return
    if time < 0.0:
        _pieces.position = Vector2.ZERO
        return
    var step := int(time / SHAKE_STEP) % SHAKE_PATTERN.size()
    var offset := float(SHAKE_PATTERN[step])
    var rect := collision.shape as RectangleShape2D
    if rect != null and rect.size.x > rect.size.y:
        # Trampilla: tiembla de arriba abajo.
        _pieces.position = Vector2(0.0, offset)
    else:
        _pieces.position = Vector2(offset, 0.0)


## Polvo: granos que se sueltan de arriba y, en una puerta de pie, la nube de
## aterrizaje en la base. thud, al cerrarse: menos granos.
func _release_dust(thud: bool) -> void:
    var rect := collision.shape as RectangleShape2D
    if rect == null or not is_inside_tree():
        return
    var area := Rect2(collision.global_position - rect.size * 0.5, rect.size)
    var vertical := rect.size.y >= rect.size.x
    if vertical:
        UnderkingdomCombatFX.play_dust(self, &"polvo_aterrizaje", Vector2(area.get_center().x, area.end.y))
        var top := Rect2(area.position + Vector2(-2.0, 0.0), Vector2(area.size.x + 4.0, minf(area.size.y, TILE)))
        UnderkingdomCombatFX.dust_fall(self, top, 3 if thud else 7)
    else:
        var below := Rect2(Vector2(area.position.x, area.end.y), Vector2(area.size.x, 2.0))
        var count := maxi(int(area.size.x / 8.0), 3)
        UnderkingdomCombatFX.dust_fall(self, below, int(ceilf(count * 0.5)) if thud else count)


func _build_pieces() -> void:
    _pieces = Node2D.new()
    _pieces.name = "Piezas"
    add_child(_pieces)

    var rect := collision.shape as RectangleShape2D
    if rect == null:
        push_warning("ArenaBarrier %s: la colisión debe ser un RectangleShape2D." % name)
        return

    var vertical := rect.size.y >= rect.size.x
    var length := rect.size.y if vertical else rect.size.x
    var count := maxi(int(round(length / TILE)), 1)
    var step := Vector2(0.0, TILE) if vertical else Vector2(TILE, 0.0)
    var top_left := collision.position - rect.size * 0.5
    for index in count:
        var texture := piece_middle
        if index == 0 and piece_start != null:
            texture = piece_start
        elif index == count - 1 and piece_end != null:
            texture = piece_end
        if texture == null:
            continue
        var piece := Sprite2D.new()
        piece.texture = texture
        piece.centered = false
        piece.position = top_left + step * index
        _pieces.add_child(piece)
