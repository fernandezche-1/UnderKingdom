extends UnderkingdomArenaBarrier
class_name UnderkingdomRollGate

## Reja baja que solo se pasa rodando ([H2] del castillo y el pasillo del filo
## del infierno). Es una barrera vertical sólida de arena_barrier.gd que
## empieza cerrada: el Player no la cruza salvo mientras rueda. Si la rodada
## termina con el Player dentro de la reja, se le empuja hacia el lado del que
## vino (K1). Los enemigos nunca la cruzan: no tienen excepción de colisión.
## Con `open_on_encounter` también se puede abrir del todo, como cualquier
## barrera.
##
## Para que se entienda que se pasa rodando:
##  - Su dibujo es `gate_texture`, un rastrillo de hierro que cuelga del techo
##    y deja un hueco a la vista sobre el suelo (generar_reja_baja.py). Las
##    piezas `piece_*` solo se usan si se deja vacío. La colisión no cambia.
##  - Al chocar con ella sin rodar sale un aviso: `blocked_message` sin la
##    habilidad de rodar, `roll_message` (con la tecla o el botón) con ella.

const GATE_TEXTURE := preload("res://graficos/objetos/reja_baja.png")

## Separación extra, en px, al empujar al Player fuera de la reja.
@export_range(0.0, 8.0, 0.5) var push_margin: float = 1.0
## Dibujo de la reja, alineado arriba con la colisión. Vacío = las piezas.
@export var gate_texture: Texture2D = GATE_TEXTURE

@export_category("Aviso")
## Sin poder rodar todavía (sin la habilidad o sin espada).
@export var blocked_message: String = "DE PIE NO CABES BAJO LA REJA"
## Pudiendo rodar. %s es la tecla o el botón de rodar.
@export var roll_message: String = "RUEDA (%s) BAJO LA REJA"
## Distancia, en px, a la que cuenta como que el Player choca con la reja.
@export_range(0.0, 8.0, 0.5) var touch_margin: float = 2.0

var _player: Node2D = null
var _player_shape: CollisionShape2D = null
## Lado por el que el Player llegó: -1 a la izquierda de la reja, 1 a la derecha.
var _entry_side: float = 0.0
var _passing: bool = false
## Si el Player estaba pegado a la reja el cuadro anterior: el aviso sale al
## llegar, no en cada cuadro.
var _touching: bool = false
var _message: Label = null
var _message_tween: Tween = null


func _init() -> void:
    start_closed = true
    # Antes que el Player, para que la excepción ya valga en el cuadro en que
    # empieza la rodada y se quite antes de que se mueva al acabarla.
    process_physics_priority = -10


func _physics_process(_delta: float) -> void:
    if not closed:
        if _passing:
            _set_passing(false)
        return
    if not _find_player():
        return

    var rolling := _player.has_method("is_rolling") and bool(_player.call("is_rolling"))
    if rolling:
        if not _passing:
            _set_passing(true)
        # Como si siguiera pegado: si la rodada acaba junto a la reja (o lo
        # devuelve el empujón) no sale el aviso; sí al volver a acercarse.
        _touching = true
        return

    if _passing:
        _set_passing(false)
        if _player_overlaps_gate():
            _push_player_out()
    if not _player_overlaps_gate():
        _entry_side = _side_of_player()
    _update_touch()


func _build_pieces() -> void:
    if gate_texture == null:
        super._build_pieces()
        return
    _pieces = Node2D.new()
    _pieces.name = "Piezas"
    add_child(_pieces)
    var rect := collision.shape as RectangleShape2D
    var size := rect.size if rect != null else Vector2(TILE, TILE * 4.0)
    if not is_equal_approx(size.y, float(gate_texture.get_height())):
        push_warning("RollGate %s: la colisión mide %d de alto y el dibujo %d." % [name, int(size.y), gate_texture.get_height()])
    var sprite := Sprite2D.new()
    sprite.texture = gate_texture
    sprite.centered = false
    sprite.position = collision.position - size * 0.5
    _pieces.add_child(sprite)


func _update_touch() -> void:
    var touch := _gate_rect().grow_individual(touch_margin, 0.0, touch_margin, 0.0)
    var touching := touch.intersects(_player_rect())
    if touching and not _touching:
        _show_message(_touch_message(), _side_of_player())
    _touching = touching


func _touch_message() -> String:
    if not (GameManager.has_sword and GameManager.has_ability("roll")):
        return blocked_message
    if not roll_message.contains("%s"):
        return roll_message
    var glyph := "Shift"
    var input_config := get_node_or_null("/root/InputConfig")
    if input_config != null and input_config.has_method("roll_glyph"):
        glyph = String(input_config.call("roll_glyph"))
    return roll_message % glyph.to_upper()


## Encima del Player, dentro del pasillo (el techo está justo sobre la reja) y
## hacia su lado, para que no se corte junto al borde del mapa.
func _show_message(text: String, side: float) -> void:
    if text.is_empty():
        return
    if _message == null:
        _message = Label.new()
        _message.add_theme_font_size_override("font_size", 8)
        _message.add_theme_color_override("font_outline_color", Color.BLACK)
        _message.add_theme_constant_override("outline_size", 3)
        _message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _message.size = Vector2(160.0, 12.0)
        _message.z_index = 30
        add_child(_message)
    if _message_tween != null:
        _message_tween.kill()

    var top := collision.position.y - (collision.shape as RectangleShape2D).size.y * 0.5
    var half_width := _message.size.x * 0.5
    _message.text = text
    _message.position = Vector2(collision.position.x - half_width + side * (half_width + 8.0), top + 4.0)
    _message.modulate.a = 1.0
    _message.visible = true
    _message_tween = _message.create_tween()
    _message_tween.tween_interval(1.8)
    _message_tween.tween_property(_message, "modulate:a", 0.0, 0.4)
    _message_tween.tween_callback(_message.hide)


func _find_player() -> bool:
    if is_instance_valid(_player) and is_instance_valid(_player_shape):
        return true
    _player = get_tree().get_first_node_in_group("player") as Node2D
    _player_shape = null
    if _player == null:
        return false
    for child in _player.get_children():
        if child is CollisionShape2D:
            _player_shape = child as CollisionShape2D
            break
    return _player_shape != null


func _set_passing(value: bool) -> void:
    _passing = value
    var body := _player as PhysicsBody2D
    if body == null:
        return
    if value:
        body.add_collision_exception_with(self)
        add_collision_exception_with(body)
    else:
        body.remove_collision_exception_with(self)
        remove_collision_exception_with(body)


func _gate_rect() -> Rect2:
    var rect := collision.shape as RectangleShape2D
    var size := rect.size if rect != null else Vector2(TILE, TILE)
    return Rect2(collision.global_position - size * 0.5, size)


func _player_rect() -> Rect2:
    var rect := _player_shape.shape as RectangleShape2D
    var size := rect.size if rect != null else Vector2(20.0, 40.0)
    return Rect2(_player_shape.global_position - size * 0.5, size)


func _player_overlaps_gate() -> bool:
    return _gate_rect().intersects(_player_rect())


func _side_of_player() -> float:
    return -1.0 if _player_shape.global_position.x < collision.global_position.x else 1.0


func _push_player_out() -> void:
    var side := _entry_side
    if is_zero_approx(side):
        side = _side_of_player()
    var gate := _gate_rect()
    var half_width := _player_rect().size.x * 0.5
    var target_x := gate.get_center().x + side * (gate.size.x * 0.5 + half_width + push_margin)
    _player.global_position.x += target_x - _player_shape.global_position.x
    _player_shape.force_update_transform()
    if _player is CharacterBody2D:
        (_player as CharacterBody2D).velocity.x = 0.0
