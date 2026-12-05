extends UnderkingdomEnemyBase
class_name UnderkingdomKingBoss

## El Rey Caído (castillo), el primer jefe de verdad (P84).
##
## Pelea por patrones como el Capitán (P83), pero más sencillo: tres
## movimientos, dos fases, avisos largos y castigos largos. Cada movimiento
## avisa (destello sobre la cabeza, fogonazo y parpadeo), golpea y deja una
## ventana de castigo en la que no ataca ni hace daño de contacto. Elige el
## movimiento por la distancia al Player.
##
## El Player llega sin Rodar (es el premio del Rey): todo se esquiva andando o
## saltando. Lo dorado (el Tajo y la Estocada) se para con el parry, que lo deja
## aturdido más que el aturdimiento normal: es la lección del jefe. Lo rojo (el
## Salto aplastante y sus ondas) no se para.
##
## Usa solo las animaciones que ya tiene rey_caido.tscn: attack (Tajo),
## attack3 (Estocada), attack2 (agachado, aviso del Salto), jump, fall y take hit.

signal phase_changed(new_phase: int)

const MOVE_TAJO := &"tajo"
const MOVE_ESTOCADA := &"estocada"
const MOVE_SALTO := &"salto"
const MOVE_RUGIDO := &"rugido"
const MOVE_ATURDIDO := &"aturdido"

## Distancias que separan cerca, media y lejos al elegir movimiento.
const NEAR_DISTANCE := 90.0
const FAR_DISTANCE := 170.0

const SHOCKWAVE_SCENE := preload("res://sistemas/proyectiles/onda_choque.tscn")
const BLAST_FX := &"explosion_suelo"
## El dibujo de explosion_suelo apoya en el cuadro 101 de 128.
const BLAST_FX_RISE := 37.0

@export_category("Rey - Fases")
## Por debajo de esta vida entra en fase 2: ruge y suma el Salto aplastante.
@export_range(0.1, 0.95, 0.05) var phase_2_health_ratio: float = 0.5
## Al entrar en fase 2 ruge este tiempo, invulnerable, antes de seguir.
@export_range(0.0, 3.0, 0.05) var roar_time: float = 1.0
## En fase 2, probabilidad de que tras el Tajo venga la Estocada sin castigo
## entre los dos.
@export_range(0.0, 1.0, 0.05) var phase_2_chain_chance: float = 0.25

@export_category("Rey - Avisos")
## Segundos desde que empieza el movimiento hasta que puede dañar. Los
## avisos no cambian entre fases.
@export_range(0.3, 1.5, 0.05) var tell_tajo: float = 0.6
## Echado atrás con la espada antes de lanzarse.
@export_range(0.3, 1.5, 0.05) var tell_estocada: float = 0.7
## Agachado antes de saltar.
@export_range(0.3, 1.5, 0.05) var tell_salto: float = 0.6
## Mientras dura el aviso parpadea hacia este color (por encima de 1 aclara).
@export var tell_color: Color = Color(1.7, 1.45, 0.9)
## Aviso del Salto y rugido: rojo, no se para.
@export var red_warning_color: Color = Color(1.9, 0.55, 0.4)
@export_range(1.0, 40.0, 0.5) var tell_pulse_speed: float = 14.0
## Al empezar cada aviso: una estrella brilla sobre su cabeza, el sprite se
## enciende en blanco y suena jefe_aviso. Dorada si se para; roja si no.
@export var glint_enabled: bool = true
@export var glint_color: Color = Color(1.6, 1.35, 0.7)
@export var glint_red_color: Color = Color(2.0, 0.6, 0.45)
## Dónde sale la estrella, desde el centro del cuerpo (x hacia donde mira).
@export var glint_offset: Vector2 = Vector2(4.0, -12.0)
@export var tell_flash_color: Color = Color(2.6, 2.6, 2.6)
@export_range(0.0, 0.5, 0.01) var tell_flash_time: float = 0.14
@export_range(-30.0, 6.0, 0.5) var glint_volume_db: float = -6.0

@export_category("Rey - Alcance")
## Cajas de golpe ajustadas al dibujo (rey_medieval_2), desde el centro del
## cuerpo: x hacia donde mira, y desde el origen (los pies están en 49.5).
## Tajo (attack, cuadro 2): el arco llega a 71 px; la caja, hasta 64.
@export var tajo_hitbox_size: Vector2 = Vector2(56.0, 40.0)
@export var tajo_hitbox_offset: Vector2 = Vector2(36.0, 28.0)
## Estocada (attack3, cuadro 3): agachado, con la espada por delante a ras de
## suelo. Baja (22 px): se salta.
@export var estocada_hitbox_size: Vector2 = Vector2(40.0, 22.0)
@export var estocada_hitbox_offset: Vector2 = Vector2(26.0, 38.5)
## Caída del Salto: en el sitio, a los dos lados.
@export var salto_hitbox_size: Vector2 = Vector2(72.0, 40.0)
@export var salto_hitbox_offset: Vector2 = Vector2(0.0, 30.0)

@export_category("Rey - Daño")
@export_range(0.25, 4.0, 0.25) var damage_tajo: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_estocada: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_salto: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_onda: float = 0.5

@export_category("Rey - Castigo")
## Ventana tras cada movimiento: quieto, sin atacar ni dañar por contacto.
@export_range(0.0, 3.0, 0.05) var recovery_tajo: float = 1.0
@export_range(0.0, 3.0, 0.05) var recovery_estocada: float = 1.1
@export_range(0.0, 3.0, 0.05) var recovery_salto: float = 1.2
## Si el Player huye, deja de perseguirlo para el Tajo y elige otra cosa.
@export_range(0.5, 5.0, 0.1) var tajo_approach_timeout: float = 1.5

@export_category("Rey - Estocada")
@export_range(100.0, 600.0, 10.0) var estocada_speed: float = 240.0
## Pasa de largo la posición del Player esta distancia.
@export_range(0.0, 160.0, 4.0) var estocada_overshoot: float = 48.0
@export_range(0.2, 3.0, 0.05) var estocada_max_time: float = 1.2

@export_category("Rey - Salto")
## Altura del salto sobre el suelo. Cae donde estaba el Player al despegar.
@export_range(32.0, 200.0, 4.0) var salto_height: float = 96.0
@export_range(60.0, 600.0, 10.0) var salto_max_horizontal_speed: float = 360.0
## Al caer, una onda a cada lado que corre a ras de suelo y se salta.
@export var onda_enabled: bool = true
@export_range(20.0, 600.0, 5.0) var onda_speed: float = 200.0
@export_range(16.0, 640.0, 4.0) var onda_distance: float = 160.0
## Las ondas salen a esta distancia del centro, a cada lado.
@export_range(0.0, 64.0, 1.0) var onda_spawn_offset: float = 20.0

@export_category("Rey - Aturdimiento")
## Daño que hay que hacerle para aturdirlo; los golpes sueltos no lo frenan.
@export_range(0.5, 12.0, 0.25) var stagger_damage: float = 2.5
@export_range(0.2, 4.0, 0.05) var stagger_time: float = 1.4
## Tras un parry queda aturdido este tiempo (más que el aturdimiento normal).
@export_range(0.2, 4.0, 0.05) var parry_stun_time: float = 1.6

## Fases de un movimiento propio.
enum MoveState { NONE, TELL, ACTIVE }

var boss_phase: int = 1

# Elección de movimientos.
var _planned_move: StringName = &""
var _plan_age: float = 0.0
var _recent_moves: Array[StringName] = []
var _chain_follow: bool = false
var _recovery_left: float = 0.0
var _roar_pending: bool = false

# Ataque con animación en curso (el Tajo): su aviso.
var _next_attack_tell: float = 0.0

# Movimiento propio en curso (Estocada, Salto, rugido, aturdido).
var _move: StringName = &""
var _move_state: MoveState = MoveState.NONE
var _move_time_left: float = 0.0
var _move_elapsed: float = 0.0
var _move_direction: float = 1.0
var _estocada_end_x: float = 0.0
var _leap_velocity: Vector2 = Vector2.ZERO

var _stagger_accumulated: float = 0.0
var _passthrough_active: bool = false

# Aviso visual.
var _tell_time: float = 0.0
var _tint_active: bool = false
var _tell_flash_left: float = 0.0


func _ready() -> void:
    super._ready()
    add_to_group("boss")
    # Sin bloqueo al azar: lo que se aprende es su patrón.
    defense_enabled = false
    health_changed.connect(_on_boss_health_changed)


func _on_boss_health_changed(_current: float, _maximum: float) -> void:
    _update_boss_phase()


func _update_boss_phase() -> void:
    if max_health <= 0.0 or boss_phase >= 2:
        return
    if current_health / max_health > phase_2_health_ratio:
        return
    boss_phase = 2
    phase_changed.emit(boss_phase)
    if not dead and current_health > 0.0:
        _roar_pending = roar_time > 0.0


# --- Elección de movimientos -------------------------------------------------

## Escoge por la distancia y la fase. Nunca tres veces seguidas el mismo.
func _choose_move() -> StringName:
    var distance := absf(_target.global_position.x - _body_global_x())
    var weights := {}
    if distance < NEAR_DISTANCE:
        weights = {MOVE_TAJO: 5.0, MOVE_ESTOCADA: 1.0, MOVE_SALTO: 1.0}
    elif distance < FAR_DISTANCE:
        weights = {MOVE_TAJO: 2.0, MOVE_ESTOCADA: 3.0, MOVE_SALTO: 3.0}
    else:
        weights = {MOVE_TAJO: 1.0, MOVE_ESTOCADA: 4.0, MOVE_SALTO: 4.0}

    if boss_phase < 2:
        weights.erase(MOVE_SALTO)
    if _recent_moves.size() >= 2 and _recent_moves[-1] == _recent_moves[-2]:
        if weights.size() > 1:
            weights.erase(_recent_moves[-1])

    var total := 0.0
    for move: StringName in weights:
        total += float(weights[move])
    var pick := randf() * total
    for move: StringName in weights:
        pick -= float(weights[move])
        if pick <= 0.0:
            return move
    return weights.keys()[0]


## Un movimiento terminó: la ventana de castigo o, en fase 2 y a veces, la
## Estocada tras el Tajo.
func _finish_move(move: StringName) -> void:
    _recent_moves.append(move)
    while _recent_moves.size() > 2:
        _recent_moves.pop_front()

    _planned_move = &""
    if (
        move == MOVE_TAJO
        and boss_phase >= 2
        and not _chain_follow
        and randf() < phase_2_chain_chance
    ):
        _planned_move = MOVE_ESTOCADA
        _chain_follow = true
        _set_recovery(0.1)
        return
    _chain_follow = false
    _set_recovery(_recovery_for(move))


func _set_recovery(seconds: float) -> void:
    _recovery_left = seconds
    _attack_cooldown_left = seconds


func _recovery_for(move: StringName) -> float:
    match move:
        MOVE_ESTOCADA:
            return recovery_estocada
        MOVE_SALTO:
            return recovery_salto
    return recovery_tajo


## Limpia lo que estuviera a medias (parry, aturdimiento, rugido).
func _reset_move_flow() -> void:
    _planned_move = &""
    _chain_follow = false
    _end_own_move()


# --- El Tajo (ataque con animación) ------------------------------------------

## La base lo llama al tener al Player a tiro: es el Tajo.
func _select_attack_animation() -> StringName:
    _update_boss_phase()
    _planned_move = &""
    _next_attack_tell = tell_tajo
    return &"attack"


func _start_enemy_attack(animation_name: StringName) -> void:
    var tell := _next_attack_tell
    _next_attack_tell = 0.0
    super._start_enemy_attack(animation_name)
    if _current_attack_animation != animation_name or _attack_time_left <= 0.0:
        return

    sprite.speed_scale = 1.0
    _announce_attack(false)
    # Aviso: quieto con la espada en alto (cuadro 0) hasta cumplir el aviso.
    if tell <= 0.0:
        return
    var hold := maxf(tell - _natural_attack_windup(animation_name), 0.0)
    if hold <= 0.0:
        return
    _attack_hold_total = hold
    _attack_hold_left = hold
    sprite.pause()
    _attack_total_time += hold
    _attack_time_left = _attack_total_time


func _damage_for_attack(_animation_name: StringName) -> float:
    return damage_tajo


func _active_frame_range_for_attack(animation_name: StringName) -> Vector2i:
    if animation_name == &"attack":
        return Vector2i(2, 2)
    return super._active_frame_range_for_attack(animation_name)


func _hitbox_size_for_attack(_animation_name: StringName) -> Vector2:
    return tajo_hitbox_size


func _hitbox_offset_for_attack(_animation_name: StringName) -> Vector2:
    return tajo_hitbox_offset


func _cooldown_for_attack(_animation_name: StringName) -> float:
    # El castigo lo pone _finish_move.
    return 0.0


func _on_enemy_attack_finished(_animation_name: StringName) -> void:
    sprite.speed_scale = 1.0
    _finish_move(MOVE_TAJO)


# --- Bucle -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
    # Si muere en el aire, cae durante la animación de muerte.
    if dead and use_gravity and not is_on_floor():
        velocity.x = 0.0
        _apply_gravity(delta)
        move_and_slide()
        return
    super._physics_process(delta)


func _process(delta: float) -> void:
    _update_tint(delta)


func _update_combat_timers(delta: float) -> void:
    super._update_combat_timers(delta)
    if _recovery_left > 0.0:
        _recovery_left = maxf(_recovery_left - delta, 0.0)
    _release_passthrough_when_clear()


func _process_special_state(delta: float) -> bool:
    if _move != &"":
        return _process_own_move(delta)

    if _attack_time_left > 0.0:
        return false

    # Uno sobre el otro (el Player en su cabeza o él cayendo encima): se
    # atraviesan y se suelta cuando ya no se tocan.
    if _standing_on_target() or _target_on_head():
        _enable_player_passthrough()

    if _roar_pending and is_on_floor():
        _start_roar()
        return true
    return false


## Persecución: escoge movimiento cuando acaba el castigo. El Tajo se hace
## andando hasta tenerlo a tiro (lo lanza la base); la Estocada y el Salto
## empiezan desde donde está.
func _chase_target(delta: float) -> void:
    if not is_instance_valid(_target):
        super._chase_target(delta)
        return

    if _recovery_left > 0.0:
        _hold_position(delta)
        return

    if not is_on_floor():
        _play_air_animation()
        return

    if _planned_move == &"" and _attack_cooldown_left <= 0.0:
        _update_boss_phase()
        _planned_move = _choose_move()
        _plan_age = 0.0
    _plan_age += delta

    match _planned_move:
        MOVE_ESTOCADA:
            if _start_own_move(MOVE_ESTOCADA):
                return
            _planned_move = MOVE_TAJO
        MOVE_SALTO:
            # Sin sitio para el salto (techo): la Estocada, o si no el Tajo.
            if _start_own_move(MOVE_SALTO) or _start_own_move(MOVE_ESTOCADA):
                return
            _planned_move = MOVE_TAJO

    if _planned_move == MOVE_TAJO and _plan_age > tajo_approach_timeout:
        # El Player se aleja: deja el Tajo y elige de nuevo.
        _planned_move = &""
        return

    super._chase_target(delta)


# --- Movimientos propios -----------------------------------------------------

func _start_own_move(move: StringName) -> bool:
    if not is_instance_valid(_target):
        return false
    var side := _normalized_direction(_target.global_position.x - _body_global_x())
    match move:
        MOVE_ESTOCADA:
            if not _can_move_horizontally(side):
                return false
            _move_direction = side
            _face_direction(side)
            _begin_own_move(move, tell_estocada)
            # Echado atrás, con la espada apuntando a su espalda.
            _hold_frame(&"attack3", 1)
            _announce_attack(false)
        MOVE_SALTO:
            if not _plan_leap():
                return false
            _face_direction(_move_direction)
            _begin_own_move(move, tell_salto)
            # Agachado, con la espada baja.
            _hold_frame(&"attack2", 0)
            _announce_attack(true)
        _:
            return false
    _planned_move = &""
    _chain_follow = false
    return true


func _begin_own_move(move: StringName, tell: float) -> void:
    _move = move
    _move_state = MoveState.TELL
    _move_time_left = tell
    _move_elapsed = 0.0
    _attack_hit_targets.clear()
    velocity.x = 0.0
    ai_state = AIState.ATTACK


func _end_own_move() -> void:
    _move = &""
    _move_state = MoveState.NONE
    _move_time_left = 0.0
    if sprite.speed_scale != 1.0:
        sprite.speed_scale = 1.0


func _hold_frame(animation_name: StringName, frame: int) -> void:
    if not sprite.sprite_frames.has_animation(animation_name):
        return
    sprite.animation = animation_name
    sprite.frame = mini(frame, sprite.sprite_frames.get_frame_count(animation_name) - 1)
    sprite.pause()


func _process_own_move(delta: float) -> bool:
    _move_elapsed += delta
    _move_time_left -= delta
    match _move:
        MOVE_RUGIDO, MOVE_ATURDIDO:
            velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
            if _move_time_left <= 0.0:
                _end_own_move()
                _play_if_exists(&"idle")
                _set_recovery(0.3)
            return true
        MOVE_ESTOCADA:
            return _process_estocada(delta)
        MOVE_SALTO:
            return _process_salto(delta)
    _end_own_move()
    return false


func _process_estocada(delta: float) -> bool:
    if _move_state == MoveState.TELL:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
        if _move_time_left > 0.0:
            return true
        _move_state = MoveState.ACTIVE
        _move_time_left = estocada_max_time
        var target_x := _target.global_position.x if is_instance_valid(_target) else _body_global_x()
        _estocada_end_x = target_x + _move_direction * estocada_overshoot
        # Pasa a través del Player: si no lo salta, le da y sigue de largo.
        _enable_player_passthrough()
        _hold_frame(&"attack3", 3)
        GameAudio.for_actor(&"dash", self, 0.8, -8.0)
        GameAudio.enemy_event("ataque", self)

    var passed := (_body_global_x() - _estocada_end_x) * _move_direction >= 0.0
    if _move_time_left <= 0.0 or passed or not _can_move_horizontally(_move_direction):
        velocity.x = 0.0
        _end_own_move()
        _play_if_exists(&"idle")
        # Se queda de espaldas al Player: ahí se le castiga.
        _finish_move(MOVE_ESTOCADA)
        return true

    velocity.x = _move_direction * estocada_speed
    _strike(estocada_hitbox_size, estocada_hitbox_offset, damage_estocada, global_position)
    return true


## Calcula el salto hasta donde está el Player. Prueba alturas más bajas si el
## techo no deja; si está muy lejos, cae más corto.
func _plan_leap() -> bool:
    var target_x := _target.global_position.x
    var offset_x := target_x - _body_global_x()
    for height: float in [salto_height, salto_height * 0.75, salto_height * 0.5]:
        var launch_speed := sqrt(2.0 * gravity * height)
        var air_time := 2.0 * launch_speed / gravity
        var horizontal_speed := clampf(
            offset_x / air_time,
            -salto_max_horizontal_speed,
            salto_max_horizontal_speed
        )
        var leap := Vector2(horizontal_speed, -launch_speed)
        if not _jump_path_clear(global_position, leap, air_time * 0.5):
            continue
        _leap_velocity = leap
        _move_direction = _normalized_direction(offset_x)
        return true
    return false


func _process_salto(delta: float) -> bool:
    if _move_state == MoveState.TELL:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
        if _move_time_left > 0.0:
            return true
        if not is_on_floor():
            _end_own_move()
            _finish_move(MOVE_SALTO)
            return false
        _move_state = MoveState.ACTIVE
        _move_time_left = 2.0
        _move_elapsed = 0.0
        velocity = _leap_velocity
        # Cae a través del Player: si no, se quedaría de pie en su cabeza.
        _enable_player_passthrough()
        _play_if_exists(&"jump")
        GameAudio.for_actor(&"salto", self, 0.8, -10.0)
        return true

    velocity.x = _leap_velocity.x
    _play_air_animation()
    if (is_on_floor() and _move_elapsed > 0.05) or _move_time_left <= 0.0:
        velocity = Vector2.ZERO
        _end_own_move()
        _play_if_exists(&"idle")
        _land_impact()
        _finish_move(MOVE_SALTO)
    return true


## Caída del Salto: golpe en el sitio, explosión y una onda a cada lado. El
## golpe sale del suelo, no del Rey, así que el parry no lo aturde.
func _land_impact() -> void:
    var feet := Vector2(_body_global_x(), global_position.y + _collision_foot_y())
    UnderkingdomCombatFX.play_sprite(self, BLAST_FX, Vector2(feet.x, feet.y - BLAST_FX_RISE))
    GameAudio.play_at(&"ultimate_explosion", feet, get_instance_id(), 0.78, -8.0)
    GameAudio.for_actor(&"aterrizaje", self, 0.75, -6.0)
    _shake_camera(3.0, 0.25)
    _attack_hit_targets.clear()
    _strike(salto_hitbox_size, salto_hitbox_offset, damage_salto, feet)
    if not onda_enabled:
        return
    var host := get_parent()
    if host == null:
        return
    for side: float in [-1.0, 1.0]:
        var wave := SHOCKWAVE_SCENE.instantiate() as UnderkingdomShockwave
        wave.setup(side, onda_speed, onda_distance, damage_onda)
        wave.position = host.to_local(feet + Vector2(side * onda_spawn_offset, 0.0)).round()
        host.add_child(wave)


## Daña con una caja propia (Estocada y caída del Salto). Un golpe por
## movimiento. source es el origen del golpe: el propio Rey se puede parar.
func _strike(size: Vector2, offset: Vector2, damage: float, source: Vector2) -> void:
    if _attack_hitbox == null or _attack_shape == null:
        return
    _attack_shape.size = size
    _attack_hitbox.position = Vector2(_body_center_x() + offset.x * _facing_direction(), offset.y)
    var shape := RectangleShape2D.new()
    shape.size = size
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(0.0, global_position + _attack_hitbox.position)
    query.collision_mask = _attack_hitbox.collision_mask
    query.exclude = [get_rid()]
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
        var body := hit.get("collider") as Node
        if body == null or body == self or not body.is_in_group(target_group):
            continue
        if UnderkingdomSafeZone.shelters(body):
            continue
        var body_id := body.get_instance_id()
        if _attack_hit_targets.has(body_id):
            continue
        if body.has_method("take_damage_from"):
            var result: Variant = body.call("take_damage_from", source, damage)
            if typeof(result) != TYPE_BOOL or bool(result):
                _attack_hit_targets.append(body_id)


## Recorre el arco en tramos con test_move.
func _jump_path_clear(start: Vector2, jump_velocity: Vector2, duration: float) -> bool:
    const STEPS := 12
    var step := duration / STEPS
    var position_now := start
    var vertical_speed := jump_velocity.y
    var xform := global_transform
    for i in STEPS:
        var next_vertical_speed := vertical_speed + gravity * step
        var motion := Vector2(jump_velocity.x * step, (vertical_speed + next_vertical_speed) * 0.5 * step)
        xform.origin = position_now
        if test_move(xform, motion):
            return false
        position_now += motion
        vertical_speed = next_vertical_speed
    return true


func _start_roar() -> void:
    _roar_pending = false
    _stagger_accumulated = 0.0
    _cancel_attack()
    _reset_move_flow()
    _move = MOVE_RUGIDO
    _move_state = MoveState.ACTIVE
    _move_time_left = roar_time
    _move_elapsed = 0.0
    velocity.x = 0.0
    _play_if_exists(&"idle")
    _shake_camera(3.0, 0.4)
    GameAudio.for_actor(&"guardia_rota", self, 0.6, -8.0)


func _start_stagger() -> void:
    _stagger_accumulated = 0.0
    _cancel_attack()
    _reset_move_flow()
    _move = MOVE_ATURDIDO
    _move_state = MoveState.ACTIVE
    _move_time_left = stagger_time
    _move_elapsed = 0.0
    velocity.x = 0.0
    _restart_if_exists(_hurt_animation_name())
    UnderkingdomCombatFX.guard_break(self, sprite)
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -9.0)


func _shake_camera(strength: float, duration: float) -> void:
    var camera := get_viewport().get_camera_2d()
    if camera != null and camera.has_method("shake"):
        camera.call("shake", strength, duration)


func _hold_position(delta: float) -> void:
    ai_state = AIState.HOLD
    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
    _play_if_exists(&"idle")


func _play_air_animation() -> void:
    _play_if_exists(&"jump" if velocity.y < 0.0 else &"fall")


# --- Daño recibido -----------------------------------------------------------

func take_damage(
    amount: float,
    source_global_position: Vector2 = Vector2.ZERO,
    apply_knockback: bool = false
) -> bool:
    var health_before := current_health
    var accepted := super.take_damage(amount, source_global_position, apply_knockback)
    _count_stagger(health_before)
    return accepted


func take_continuous_damage_from(source_global_position: Vector2, amount: float) -> bool:
    var health_before := current_health
    var accepted := super.take_continuous_damage_from(source_global_position, amount)
    _count_stagger(health_before)
    return accepted


func _count_stagger(health_before: float) -> void:
    if dead or current_health >= health_before:
        return
    _stagger_accumulated += health_before - current_health
    if _stagger_accumulated >= stagger_damage and not _roar_pending and _move != MOVE_RUGIDO:
        _start_stagger()


## Los golpes del Player no lo interrumpen: solo el aturdimiento y el parry.
func _resists_stun() -> bool:
    return true


func _can_block_incoming() -> bool:
    return false


## Parry: corta el Tajo y la Estocada y lo deja aturdido parry_stun_time (no
## el tiempo del Player). El Salto es rojo: no se para.
func receive_parry(_stun_time: float) -> void:
    if dead or _move == MOVE_SALTO or _move == MOVE_RUGIDO:
        return
    super.receive_parry(parry_stun_time)
    _set_recovery(0.0)
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -9.0)


func _cancel_attack() -> void:
    super._cancel_attack()
    sprite.speed_scale = 1.0


func _cancel_special_state_on_hit() -> void:
    _reset_move_flow()


## No daña por contacto en su castigo ni durante sus movimientos propios: el
## golpe es su caja, y la Estocada se tiene que poder saltar por encima.
func _can_deal_contact_damage() -> bool:
    if not super._can_deal_contact_damage():
        return false
    if _recovery_left > 0.0:
        return false
    return _move == &""


func _is_special_invulnerable() -> bool:
    return _move == MOVE_RUGIDO


# --- Paso a través del Player ------------------------------------------------

func _standing_on_target() -> bool:
    if not is_instance_valid(_target) or _passthrough_active:
        return false
    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        if collision.get_collider() == _target and collision.get_normal().y < -0.5:
            return true
    return false


## El Player de pie sobre su cabeza: lo llevaría encima como una plataforma.
func _target_on_head() -> bool:
    if not (_target is CharacterBody2D) or not (_target as CharacterBody2D).is_on_floor():
        return false
    if _passthrough_active or body_collision == null:
        return false
    var top_y := global_position.y + _collision_foot_y() - _shape_half_height(body_collision.shape) * 2.0
    var target_body := _target as CharacterBody2D
    var target_feet := target_body.global_position.y + _target_feet_offset()
    return absf(target_feet - top_y) <= 6.0 and absf(_target.global_position.x - _body_global_x()) < 24.0


func _target_feet_offset() -> float:
    var shape_node := _target.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node == null or shape_node.shape == null:
        return 0.0
    return shape_node.position.y + _shape_half_height(shape_node.shape)


func _release_passthrough_when_clear() -> void:
    if not _passthrough_active or _move != &"":
        return
    if not is_instance_valid(_target) or not (_target is PhysicsBody2D):
        _disable_player_passthrough()
        return
    if _contact_area != null and _contact_area.overlaps_body(_target):
        return
    _disable_player_passthrough()


func _enable_player_passthrough() -> void:
    _disable_player_passthrough()
    if not is_instance_valid(_target) or not (_target is PhysicsBody2D):
        return
    var player_body := _target as PhysicsBody2D
    add_collision_exception_with(player_body)
    player_body.add_collision_exception_with(self)
    _passthrough_active = true


func _disable_player_passthrough() -> void:
    if not _passthrough_active:
        return
    if is_instance_valid(_target) and _target is PhysicsBody2D:
        var player_body := _target as PhysicsBody2D
        remove_collision_exception_with(player_body)
        player_body.remove_collision_exception_with(self)
    _passthrough_active = false


# --- Aviso visual ------------------------------------------------------------

## Destello al empezar el aviso: estrella sobre la cabeza, fogonazo blanco y
## sonido. Rojo en lo que no se para.
func _announce_attack(unparryable: bool) -> void:
    if not glint_enabled:
        return
    _tell_flash_left = tell_flash_time
    _tell_time = 0.0
    var at := global_position + Vector2(
        _body_center_x() + glint_offset.x * _facing_direction(),
        glint_offset.y
    )
    UnderkingdomCombatFX.attack_glint(self, at, glint_red_color if unparryable else glint_color)
    GameAudio.for_actor(&"jefe_aviso", self, 0.8 if unparryable else 1.0, glint_volume_db)


func _update_tint(delta: float) -> void:
    var color := Color.WHITE
    var pulse := false
    if _move == MOVE_RUGIDO or (_move == MOVE_SALTO and _move_state == MoveState.TELL):
        color = red_warning_color
        pulse = true
    elif _move != &"" and _move_state == MoveState.TELL:
        color = tell_color
        pulse = true
    elif _attack_time_left > 0.0 and _attack_hold_left > 0.0:
        color = tell_color
        pulse = true

    var flash := 0.0
    if _tell_flash_left > 0.0:
        _tell_flash_left = maxf(_tell_flash_left - delta, 0.0)
        flash = _tell_flash_left / maxf(tell_flash_time, 0.001)

    if color == Color.WHITE and flash <= 0.0:
        if _tint_active:
            _tint_active = false
            _tell_time = 0.0
            sprite.modulate = Color.WHITE
        return

    _tint_active = true
    var tint := color
    if pulse:
        _tell_time += delta
        var amount := 0.5 + 0.5 * cos(_tell_time * tell_pulse_speed)
        tint = Color.WHITE.lerp(color, amount)
    sprite.modulate = tint.lerp(tell_flash_color, flash)
