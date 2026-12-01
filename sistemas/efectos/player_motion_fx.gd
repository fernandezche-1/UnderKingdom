extends Node
class_name UnderkingdomPlayerMotionFX

## Polvo y estela del Player (P80). Lo crea el Player en _ready como hijo
## "EfectosMovimiento"; no hace falta ponerlo en la escena. Si se pone a mano
## (para ajustar sus valores en el inspector), el Player usa ese.
##
## Mira al Player cada frame de física, después de que se haya movido
## (process_physics_priority alto), y saca:
## - polvo al aterrizar (grande con una caída fuerte, pequeño con una suave);
## - polvo al saltar desde el suelo (señal jumped del Player);
## - polvo al girar o frenar en seco corriendo;
## - polvo al empezar a rodar, hacia atrás;
## - estela al rodar y en el dash en el aire.
## No toca la física ni el estado del Player.

@export var enabled: bool = true

@export_group("Polvo")
## Velocidad de caída (px/s) a partir de la que se levanta polvo al aterrizar.
@export_range(0.0, 900.0, 10.0) var land_min_speed: float = 140.0
## A partir de esta, el polvo grande de aterrizaje.
@export_range(0.0, 900.0, 10.0) var land_big_speed: float = 300.0
## Velocidad horizontal que hay que llevar para que girar levante polvo.
@export_range(0.0, 400.0, 5.0) var turn_min_speed: float = 70.0
## Tiempo mínimo entre dos polvos de giro.
@export_range(0.0, 1.0, 0.05) var turn_cooldown: float = 0.25

@export_group("Estela")
@export var afterimage_color: Color = UnderkingdomCombatFX.AFTERIMAGE_COLOR
@export_range(0.0, 1.0, 0.05) var afterimage_alpha: float = 0.5
@export_range(0.05, 1.0, 0.01) var afterimage_duration: float = 0.22
## Una copia cada tanto al rodar y en el dash.
@export_range(0.01, 0.2, 0.005) var roll_afterimage_interval: float = 0.05
@export_range(0.01, 0.2, 0.005) var dash_afterimage_interval: float = 0.03
## Al rodar solo deja estela mientras va rápido (el final frena).
@export_range(0.0, 600.0, 10.0) var roll_afterimage_min_speed: float = 90.0

var _player: CharacterBody2D = null
var _sprite: AnimatedSprite2D = null
var _ready_frames: int = 0
var _was_on_floor: bool = true
var _prev_velocity: Vector2 = Vector2.ZERO
var _prev_flip_h: bool = false
var _was_rolling: bool = false
var _was_dashing: bool = false
var _afterimage_left: float = 0.0
var _turn_cooldown_left: float = 0.0


func _ready() -> void:
    process_physics_priority = 100
    _player = get_parent() as CharacterBody2D
    if _player != null:
        _sprite = _player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
        # Por señal y no mirando la velocidad: bajo un techo bajo el salto
        # choca enseguida y la velocidad ya es 0 al terminar el frame.
        if _player.has_signal("jumped"):
            _player.connect("jumped", _on_player_jumped)


func _on_player_jumped() -> void:
    if enabled and _ready_frames >= 6:
        UnderkingdomCombatFX.play_dust(_player, &"polvo_salto", _feet_position())


func _physics_process(delta: float) -> void:
    if not enabled or _player == null or _sprite == null:
        return
    if bool(_player.get("dead")):
        _remember()
        return
    # Al cargar el mapa el Player cae unos frames hasta que lo coloca el
    # SpawnController: no se levanta polvo por eso.
    if _ready_frames < 6:
        _ready_frames += 1
        _remember()
        return

    _turn_cooldown_left = maxf(_turn_cooldown_left - delta, 0.0)
    var on_floor := _player.is_on_floor()
    var climbing := bool(_player.call("is_climbing")) if _player.has_method("is_climbing") else false
    var rolling := bool(_player.call("is_rolling")) if _player.has_method("is_rolling") else false
    var dashing := bool(_player.call("is_air_dashing")) if _player.has_method("is_air_dashing") else false
    var feet := _feet_position()

    if not climbing:
        if on_floor and not _was_on_floor and _prev_velocity.y >= land_min_speed:
            var big := _prev_velocity.y >= land_big_speed
            UnderkingdomCombatFX.play_dust(_player, &"polvo_aterrizaje" if big else &"polvo_salto", feet)

    if rolling and not _was_rolling and on_floor:
        # El polvo salta hacia atrás: la hoja lo lanza a la derecha.
        var roll_dir := signf(_player.velocity.x)
        if is_zero_approx(roll_dir):
            roll_dir = -1.0 if _sprite.flip_h else 1.0
        UnderkingdomCombatFX.play_dust(_player, &"polvo_giro", feet - Vector2(roll_dir * 6.0, 0.0), roll_dir > 0.0)
    elif (
        on_floor and _was_on_floor and not rolling and not climbing
        and _sprite.flip_h != _prev_flip_h
        and absf(_prev_velocity.x) >= turn_min_speed
        and _turn_cooldown_left <= 0.0
    ):
        # Frenar corriendo hacia un lado levanta el polvo hacia ese lado.
        UnderkingdomCombatFX.play_dust(_player, &"polvo_giro", feet, _prev_velocity.x < 0.0)
        _turn_cooldown_left = turn_cooldown

    _update_afterimages(delta, rolling, dashing)
    _was_rolling = rolling
    _was_dashing = dashing
    _remember()


func _update_afterimages(delta: float, rolling: bool, dashing: bool) -> void:
    var interval := 0.0
    if dashing:
        interval = dash_afterimage_interval
    elif rolling and absf(_player.velocity.x) >= roll_afterimage_min_speed:
        interval = roll_afterimage_interval
    if interval <= 0.0:
        _afterimage_left = 0.0
        return
    # La primera copia sale enseguida al empezar.
    if (dashing and not _was_dashing) or (rolling and not _was_rolling):
        _afterimage_left = 0.0
    _afterimage_left -= delta
    if _afterimage_left > 0.0:
        return
    _afterimage_left = interval
    UnderkingdomCombatFX.afterimage(_sprite, afterimage_color, afterimage_alpha, afterimage_duration)


func _remember() -> void:
    if _player == null:
        return
    _was_on_floor = _player.is_on_floor()
    _prev_velocity = _player.velocity
    _prev_flip_h = _sprite.flip_h if _sprite != null else false


## Centro de la base de la colisión del Player, en coordenadas del mundo.
func _feet_position() -> Vector2:
    var shape_node := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node == null or shape_node.shape == null:
        return _player.global_position
    var rect := shape_node.shape.get_rect()
    return shape_node.global_transform * Vector2(rect.get_center().x, rect.end.y)
