extends UnderkingdomEnemyBase
class_name UnderkingdomArcherBoss

## El Caballero de la Reina (minas), el elfo arquero (P85).
##
## Pelea por patrones como el Capitán (P83) y el Rey (P84): cada movimiento
## avisa (estrella sobre la cabeza, fogonazo y parpadeo), golpea y deja una
## ventana de castigo en la que no ataca ni hace daño de contacto. Elige por la
## distancia al Player y por si está en una plataforma. Cada fase suma
## movimientos y cadenas, no velocidad.
##
## Lo dorado se para con el parry: la Patada lo deja aturdido (la lección del
## jefe: acercarse en el castigo y castigar su respuesta); a las flechas el
## parry las para sin aturdirlo, porque salen de lejos. Lo rojo (la Lluvia y el
## Rayo) hay que esquivarlo.
##
## Animaciones (enemis.tscn): disparo, patada, lluvia y rayo (filas de la hoja
## del Leaf Ranger, P85), roll, defense, damage, idle y run.

signal phase_changed(new_phase: int)

const MOVE_DISPARO := &"disparo"
const MOVE_PATADA := &"patada"
const MOVE_HUIDA := &"huida"
const MOVE_LLUVIA := &"lluvia"
const MOVE_MURO := &"muro"
const MOVE_RAYO := &"rayo"
const MOVE_RUGIDO := &"rugido"
const MOVE_ATURDIDO := &"aturdido"

const ARROW_SCENE := preload("res://sistemas/proyectiles/flecha_enemiga.tscn")

## Cuadro del aviso (pose que se sostiene) y primer cuadro activo de cada tira.
const DISPARO_HOLD := 7
const PATADA_HOLD := 1
const PATADA_ACTIVE_FRAMES := Vector2i(4, 7)
const LLUVIA_HOLD := 6
const RAYO_HOLD := 8
const MURO_HOLD := 8
## En el dibujo del rayo, el rayo pasa del borde del cuadro a 144 px del cuerpo.
const RAYO_ART_LENGTH := 144.0

@export_category("Caballero - Fases")
@export_range(0.1, 0.95, 0.05) var phase_2_health_ratio: float = 0.66
@export_range(0.05, 0.9, 0.05) var phase_3_health_ratio: float = 0.33
## Al entrar en las fases 2 y 3 ruge este tiempo, invulnerable.
@export_range(0.0, 3.0, 0.05) var roar_time: float = 1.0
## Probabilidad de encadenar otro movimiento sin castigo entre los dos.
@export_range(0.0, 1.0, 0.05) var phase_2_chain_chance: float = 0.35
@export_range(0.0, 1.0, 0.05) var phase_3_chain_chance: float = 0.5
## En la fase 3 los avisos y los castigos se acortan (nunca menos de min_tell).
@export_range(0.5, 1.0, 0.05) var phase_3_tell_scale: float = 0.85
@export_range(0.5, 1.0, 0.05) var phase_3_recovery_scale: float = 0.8
@export_range(0.2, 1.0, 0.05) var min_tell: float = 0.35

@export_category("Caballero - Distancias")
## Cerca: Patada y Huida. Media: Disparo y Lluvia, a veces se acerca a patear.
@export_range(30.0, 200.0, 2.0) var near_distance: float = 70.0
@export_range(80.0, 400.0, 5.0) var far_distance: float = 200.0
## Alcance para empezar la Patada (de centro a centro).
@export_range(20.0, 120.0, 2.0) var patada_range: float = 46.0
## Si va a por la Patada y el Player se aleja, a este tiempo elige otra cosa.
@export_range(0.5, 5.0, 0.1) var patada_approach_timeout: float = 1.2
@export_range(20.0, 300.0, 5.0) var approach_speed: float = 90.0
## El Player cuenta como "en una plataforma" si sus pies quedan esto por
## encima de los del jefe.
@export_range(8.0, 128.0, 2.0) var platform_height: float = 24.0

@export_category("Caballero - Avisos")
@export_range(0.2, 1.5, 0.05) var tell_disparo: float = 0.55
## El Disparo que sigue a la Huida.
@export_range(0.2, 1.5, 0.05) var tell_disparo_huida: float = 0.45
## El Disparo que sigue a otro en una cadena.
@export_range(0.2, 1.5, 0.05) var tell_disparo_cadena: float = 0.4
@export_range(0.2, 1.5, 0.05) var tell_patada: float = 0.45
## La Patada con que contesta al Muro de raíces.
@export_range(0.2, 1.5, 0.05) var tell_contra: float = 0.35
@export_range(0.2, 1.5, 0.05) var tell_lluvia: float = 0.6
@export_range(0.3, 2.0, 0.05) var tell_rayo: float = 1.0
## Mientras dura el aviso parpadea hacia este color (por encima de 1 aclara).
@export var tell_color: Color = Color(1.7, 1.45, 0.9)
## Aviso de la Lluvia y del Rayo, y rugido: rojo, no se para.
@export var red_warning_color: Color = Color(1.9, 0.55, 0.4)
## El Muro de raíces.
@export var guard_color: Color = Color(0.7, 1.45, 0.7)
@export_range(1.0, 40.0, 0.5) var tell_pulse_speed: float = 14.0
## Al empezar cada aviso: una estrella brilla sobre su cabeza, el sprite se
## enciende en blanco y suena jefe_aviso. Dorada si se para; roja si no.
@export var glint_enabled: bool = true
@export var glint_color: Color = Color(1.6, 1.35, 0.7)
@export var glint_red_color: Color = Color(2.0, 0.6, 0.45)
## Dónde sale la estrella, desde el origen (x hacia donde mira). La cabeza
## está a unos 44 px sobre los pies, que quedan a 64 px bajo el origen.
@export var glint_offset: Vector2 = Vector2(4.0, 12.0)
@export var tell_flash_color: Color = Color(2.6, 2.6, 2.6)
@export_range(0.0, 0.5, 0.01) var tell_flash_time: float = 0.14
@export_range(-30.0, 6.0, 0.5) var glint_volume_db: float = -6.0

@export_category("Caballero - Daño")
@export_range(0.25, 4.0, 0.25) var damage_disparo: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_patada: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_lluvia: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_rayo: float = 1.0

@export_category("Caballero - Castigo")
## Ventana tras cada movimiento (al acabar su animación): quieto, sin atacar
## ni dañar por contacto.
@export_range(0.0, 3.0, 0.05) var recovery_disparo: float = 0.4
@export_range(0.0, 3.0, 0.05) var recovery_patada: float = 0.7
@export_range(0.0, 3.0, 0.05) var recovery_lluvia: float = 0.6
@export_range(0.0, 3.0, 0.05) var recovery_rayo: float = 0.6
## El Muro que nadie golpea.
@export_range(0.0, 3.0, 0.05) var recovery_muro: float = 0.4

@export_category("Caballero - Alcance")
## Desde el origen: x hacia donde mira, y hacia abajo (los pies, en 64).
## Patada (cuadros 4-7): el remolino de hojas llega a 34 px del cuerpo.
@export var patada_hitbox_size: Vector2 = Vector2(36.0, 36.0)
@export var patada_hitbox_offset: Vector2 = Vector2(20.0, 37.0)
## Salida de la flecha: el arco, a media altura del cuerpo.
@export var disparo_spawn_offset: Vector2 = Vector2(24.0, 34.0)
@export_range(60.0, 900.0, 10.0) var disparo_speed: float = 300.0

@export_category("Caballero - Lluvia")
@export_range(1, 9, 1) var phase_2_rain_columns: int = 3
@export_range(1, 9, 1) var phase_3_rain_columns: int = 5
## Distancia entre los centros de las columnas; entre ellas queda un hueco
## donde no cae nada.
@export_range(32.0, 200.0, 4.0) var rain_column_spacing: float = 96.0
@export_range(16.0, 96.0, 2.0) var rain_column_width: float = 40.0
@export_range(32.0, 200.0, 4.0) var rain_column_height: float = 120.0
## Lo que la marca del suelo avisa antes de que caigan.
@export_range(0.2, 2.0, 0.05) var rain_warn_time: float = 0.6

@export_category("Caballero - Rayo")
## Altura del rayo sobre los pies (la del dibujo) y alto de su caja.
@export_range(4.0, 64.0, 1.0) var rayo_height: float = 28.0
@export_range(2.0, 32.0, 1.0) var rayo_band_height: float = 12.0
## Tiempo que daña desde que sale (el cuadro grueso del rayo). Con 0.15 s se
## salta pulsando entre 0.35 y 0.15 s antes de que salga.
@export_range(0.05, 1.0, 0.01) var rayo_active_time: float = 0.15
## Movimientos entre un Rayo y el siguiente, en la fase 3.
@export var rayo_every: Vector2i = Vector2i(4, 5)

@export_category("Caballero - Huida")
## Los nombres no coinciden con los de w2_archer_boss.gd a propósito: al
## cambiar el script en caballero_reina.tscn, Godot conservaría sus valores.
## Rueda alejándose; acorralado, a través del Player. Después dispara.
@export_range(60.0, 600.0, 10.0) var huida_speed: float = 240.0
## Parte de la rodada en que es invulnerable (desde el principio).
@export_range(0.0, 1.0, 0.05) var huida_invulnerability_ratio: float = 0.5
@export_range(0.0, 10.0, 0.1) var huida_cooldown: float = 3.0
## Espacio libre que necesita a su espalda para rodar alejándose.
@export_range(16.0, 300.0, 4.0) var huida_escape_space: float = 96.0

@export_category("Caballero - Muro de raíces")
## Desde la fase 2, tras guard_hits_to_trigger tajos en guard_hit_window
## segundos se cubre con un muro de raíces: para los golpes de frente y
## contesta con la Patada.
@export_range(2, 10, 1) var guard_hits_to_trigger: int = 3
@export_range(0.4, 4.0, 0.1) var guard_hit_window: float = 1.6
@export_range(0.2, 3.0, 0.05) var guard_time: float = 0.8
@export_range(0.5, 10.0, 0.1) var guard_cooldown: float = 4.0

@export_category("Caballero - Aturdimiento")
## Daño que hay que hacerle para aturdirlo; los golpes sueltos no lo frenan.
@export_range(0.5, 12.0, 0.25) var stagger_damage: float = 3.0
@export_range(0.2, 4.0, 0.05) var stagger_time: float = 1.2
## Tras parar la Patada queda aturdido este tiempo.
@export_range(0.2, 4.0, 0.05) var parry_stun_time: float = 1.5

enum MoveState { NONE, TELL, ACTIVE }

var boss_phase: int = 1

# Elección de movimientos.
var _planned_move: StringName = &""
var _planned_tell: float = 0.0
var _plan_age: float = 0.0
var _recent_moves: Array[StringName] = []
var _chain_count: int = 0
var _recovery_left: float = 0.0
var _roar_pending: bool = false
var _moves_until_rayo: int = 0
var _huida_cooldown_left: float = 0.0

# Movimiento en curso.
var _move: StringName = &""
var _move_state: MoveState = MoveState.NONE
var _move_time_left: float = 0.0
var _move_elapsed: float = 0.0
var _move_direction: float = 1.0
var _move_tell: float = 0.0
var _tell_animation: StringName = &""
var _tell_hold_frame: int = 0
var _beam: UnderkingdomLeafBeam = null

var _stagger_accumulated: float = 0.0
var _passthrough_active: bool = false

# Muro de raíces.
var _guard_hit_count: int = 0
var _guard_window_left: float = 0.0
var _guard_cooldown_left: float = 0.0
var _last_registered_player_attack_sequence: int = -1

# Aviso visual.
var _tell_time: float = 0.0
var _tint_active: bool = false
var _tell_flash_left: float = 0.0


func _ready() -> void:
    super._ready()
    add_to_group("boss")
    add_to_group("w2_boss")
    # Sin bloqueo al azar: lo que se aprende es su patrón. El Muro lo sustituye.
    defense_enabled = false
    show_health_bar = false
    health_changed.connect(_on_boss_health_changed)


func _on_boss_health_changed(_current: float, _maximum: float) -> void:
    _update_boss_phase()


func _update_boss_phase() -> void:
    if max_health <= 0.0 or dead:
        return
    var ratio := current_health / max_health
    var next_phase := 1
    if ratio <= phase_3_health_ratio:
        next_phase = 3
    elif ratio <= phase_2_health_ratio:
        next_phase = 2
    if next_phase <= boss_phase:
        return
    boss_phase = next_phase
    phase_changed.emit(boss_phase)
    if boss_phase >= 3:
        # El primer Rayo, tras un movimiento.
        _moves_until_rayo = 1
    if current_health > 0.0:
        _roar_pending = roar_time > 0.0


# --- Elección de movimientos -------------------------------------------------

## Escoge por la distancia, por si el Player está en una plataforma y por la
## fase. Nunca tres veces seguidas el mismo.
func _choose_move() -> StringName:
    if boss_phase >= 3 and _moves_until_rayo <= 0:
        return MOVE_RAYO

    var distance := absf(_target.global_position.x - _body_global_x())
    var weights := {}
    if _target_on_platform():
        weights = {MOVE_DISPARO: 4.0, MOVE_LLUVIA: 4.0}
    elif distance < near_distance:
        weights = {MOVE_PATADA: 5.0, MOVE_HUIDA: 3.0, MOVE_DISPARO: 1.0}
    elif distance < far_distance:
        weights = {MOVE_DISPARO: 4.0, MOVE_LLUVIA: 3.0, MOVE_PATADA: 1.0}
    else:
        weights = {MOVE_DISPARO: 4.0, MOVE_LLUVIA: 3.0}

    if boss_phase < 2:
        weights.erase(MOVE_LLUVIA)
    if _huida_cooldown_left > 0.0:
        weights.erase(MOVE_HUIDA)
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


## Un movimiento terminó: la ventana de castigo o, desde la fase 2 y a veces,
## otro movimiento sin castigo entre los dos. Tras la Huida siempre dispara.
func _finish_move(move: StringName) -> void:
    _recent_moves.append(move)
    while _recent_moves.size() > 2:
        _recent_moves.pop_front()
    if move == MOVE_RAYO:
        _moves_until_rayo = randi_range(rayo_every.x, rayo_every.y)
    elif boss_phase >= 3 and move != MOVE_HUIDA and _moves_until_rayo > 0:
        _moves_until_rayo -= 1

    _planned_move = &""
    _planned_tell = 0.0
    if move == MOVE_HUIDA:
        _plan(MOVE_DISPARO, tell_disparo_huida)
        _set_recovery(0.05)
        return

    var follow := _chain_follow_up(move)
    if follow != &"":
        _chain_count += 1
        _plan(follow, tell_disparo_cadena if follow == MOVE_DISPARO else 0.0)
        _set_recovery(0.1)
        return
    _chain_count = 0
    _set_recovery(_scaled_recovery(_recovery_for(move)))


## Lo que puede seguir a move en una cadena, o nada.
func _chain_follow_up(move: StringName) -> StringName:
    if boss_phase < 2 or not is_instance_valid(_target):
        return &""
    var max_chain := 2 if boss_phase >= 3 else 1
    var chance := phase_3_chain_chance if boss_phase >= 3 else phase_2_chain_chance
    if _chain_count >= max_chain or randf() >= chance:
        return &""
    match move:
        MOVE_PATADA:
            return MOVE_HUIDA
        MOVE_DISPARO:
            if boss_phase >= 3 and randf() < 0.5:
                return MOVE_DISPARO
            return MOVE_LLUVIA
        MOVE_LLUVIA:
            if boss_phase >= 3:
                return MOVE_DISPARO
    return &""


func _plan(move: StringName, tell: float) -> void:
    _planned_move = move
    _planned_tell = tell
    _plan_age = 0.0


func _set_recovery(seconds: float) -> void:
    _recovery_left = seconds
    _attack_cooldown_left = seconds


func _recovery_for(move: StringName) -> float:
    match move:
        MOVE_PATADA:
            return recovery_patada
        MOVE_LLUVIA:
            return recovery_lluvia
        MOVE_RAYO:
            return recovery_rayo
        MOVE_MURO:
            return recovery_muro
    return recovery_disparo


func _scaled_recovery(seconds: float) -> float:
    return seconds * phase_3_recovery_scale if boss_phase >= 3 else seconds


func _scaled_tell(seconds: float) -> float:
    if boss_phase < 3:
        return seconds
    return maxf(seconds * phase_3_tell_scale, minf(min_tell, seconds))


## Limpia lo que estuviera a medias (parry, aturdimiento, rugido, muerte).
func _reset_move_flow() -> void:
    _planned_move = &""
    _planned_tell = 0.0
    _chain_count = 0
    _end_own_move()


# --- Bucle -------------------------------------------------------------------

func _process(delta: float) -> void:
    _update_tint(delta)


func _update_combat_timers(delta: float) -> void:
    super._update_combat_timers(delta)
    if _recovery_left > 0.0:
        _recovery_left = maxf(_recovery_left - delta, 0.0)
    if _huida_cooldown_left > 0.0:
        _huida_cooldown_left = maxf(_huida_cooldown_left - delta, 0.0)
    if _guard_window_left > 0.0:
        _guard_window_left = maxf(_guard_window_left - delta, 0.0)
        if _guard_window_left <= 0.0:
            _guard_hit_count = 0
    if _guard_cooldown_left > 0.0:
        _guard_cooldown_left = maxf(_guard_cooldown_left - delta, 0.0)
    _release_passthrough_when_clear()


func _process_special_state(delta: float) -> bool:
    if _move != &"":
        return _process_own_move(delta)

    # Uno sobre el otro: se atraviesan y se suelta cuando ya no se tocan.
    if _standing_on_target() or _target_on_head():
        _enable_player_passthrough()

    if _roar_pending and is_on_floor():
        _start_roar()
        return true
    return false


## Con el Player a la vista: espera el castigo, escoge y empieza. Todo sale
## desde donde está, menos la Patada, a la que se acerca andando.
func _chase_target(delta: float) -> void:
    if not is_instance_valid(_target):
        super._chase_target(delta)
        return

    if _recovery_left > 0.0 or not is_on_floor():
        _hold_position(delta)
        return

    if _planned_move == &"":
        _plan(_choose_move(), 0.0)
    _plan_age += delta

    if _planned_move == MOVE_PATADA and _target_distance() > patada_range:
        if _plan_age > patada_approach_timeout or _target_on_platform():
            # El Player se aleja: deja la Patada y dispara.
            _plan(MOVE_DISPARO, 0.0)
        else:
            _approach(delta)
            return

    if not _start_own_move(_planned_move, _planned_tell):
        # No hay sitio para lo que tocaba (pared o techo): dispara.
        if _planned_move != MOVE_DISPARO and _start_own_move(MOVE_DISPARO, 0.0):
            return
        _plan(&"", 0.0)
        _hold_position(delta)


func _approach(delta: float) -> void:
    var direction := _normalized_direction(_target.global_position.x - _body_global_x())
    _face_direction(direction)
    ai_state = AIState.CHASE
    if _can_move_horizontally(direction):
        velocity.x = direction * approach_speed
        _play_movement_animation()
    else:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
        _play_if_exists(&"idle")


func _target_distance() -> float:
    return absf(_target.global_position.x - _body_global_x())


func _target_on_platform() -> bool:
    if not (_target is CharacterBody2D):
        return false
    var target_feet := _target.global_position.y + _target_feet_offset()
    var own_feet := global_position.y + _collision_foot_y()
    return own_feet - target_feet >= platform_height


func _side_to_target() -> float:
    if not is_instance_valid(_target):
        return _facing_direction()
    var offset := _target.global_position.x - _body_global_x()
    if absf(offset) < 4.0:
        return _facing_direction()
    return _normalized_direction(offset)


func _target_in_front() -> bool:
    if not is_instance_valid(_target):
        return false
    return (_target.global_position.x - _body_global_x()) * _facing_direction() > 0.0


# --- Movimientos -------------------------------------------------------------

func _start_own_move(move: StringName, tell_override: float) -> bool:
    if not is_instance_valid(_target):
        return false
    var side := _side_to_target()
    match move:
        MOVE_DISPARO:
            _face_direction(side)
            var tell := tell_override if tell_override > 0.0 else tell_disparo
            _begin_tell(move, _scaled_tell(tell), &"disparo", DISPARO_HOLD)
            _announce_attack(false)
        MOVE_PATADA:
            _face_direction(side)
            var tell := tell_override if tell_override > 0.0 else tell_patada
            _begin_tell(move, _scaled_tell(tell), &"patada", PATADA_HOLD)
            _announce_attack(false)
        MOVE_LLUVIA:
            _face_direction(side)
            _begin_tell(move, _scaled_tell(tell_lluvia), &"lluvia", LLUVIA_HOLD)
            _announce_attack(true)
        MOVE_RAYO:
            _face_direction(side)
            _begin_tell(move, _scaled_tell(tell_rayo), &"rayo", RAYO_HOLD)
            _announce_attack(true)
            GameAudio.for_actor(&"jefe_ultimate", self, 1.23, -7.0)
        MOVE_HUIDA:
            if not _start_huida(side):
                return false
        _:
            return false
    _planned_move = &""
    _planned_tell = 0.0
    return true


func _begin_own_move(move: StringName) -> void:
    _move = move
    _move_elapsed = 0.0
    _attack_hit_targets.clear()
    velocity.x = 0.0
    ai_state = AIState.ATTACK


## El aviso: la tira avanza hasta el cuadro de la pose (llega al 80 % del
## aviso) y se queda ahí hasta que acaba.
func _begin_tell(move: StringName, tell: float, animation_name: StringName, hold_frame: int) -> void:
    _begin_own_move(move)
    _move_state = MoveState.TELL
    _move_time_left = tell
    _move_tell = tell
    _tell_animation = animation_name
    _tell_hold_frame = hold_frame
    if not sprite.sprite_frames.has_animation(animation_name):
        return
    var fps := maxf(sprite.sprite_frames.get_animation_speed(animation_name), 1.0)
    var natural := float(hold_frame) / fps
    sprite.play(animation_name)
    sprite.frame = 0
    sprite.speed_scale = clampf(natural / maxf(tell * 0.8, 0.05), 0.5, 4.0) if hold_frame > 0 else 1.0
    if hold_frame <= 0:
        sprite.pause()


## Sostiene la pose del aviso cuando la tira llega a ella.
func _update_tell_pose() -> void:
    if sprite.animation != _tell_animation:
        return
    if sprite.frame >= _tell_hold_frame and sprite.is_playing():
        sprite.pause()
        sprite.frame = _tell_hold_frame


## Pasa al golpe: la tira sigue desde el cuadro siguiente a la pose. Devuelve
## lo que dura el resto de la tira.
func _begin_active(extra_time: float = 0.0) -> float:
    _move_state = MoveState.ACTIVE
    _move_elapsed = 0.0
    var remaining := extra_time
    if sprite.sprite_frames.has_animation(_tell_animation):
        var fps := maxf(sprite.sprite_frames.get_animation_speed(_tell_animation), 1.0)
        var count := sprite.sprite_frames.get_frame_count(_tell_animation)
        sprite.animation = _tell_animation
        sprite.speed_scale = 1.0
        sprite.frame = mini(_tell_hold_frame + 1, count - 1)
        sprite.play()
        remaining = maxf(float(count - _tell_hold_frame - 1) / fps, extra_time)
    _move_time_left = remaining
    return remaining


func _end_own_move() -> void:
    _move = &""
    _move_state = MoveState.NONE
    _move_time_left = 0.0
    _tell_animation = &""
    if sprite.speed_scale != 1.0:
        sprite.speed_scale = 1.0
    if is_instance_valid(_beam):
        _beam.queue_free()
    _beam = null


func _complete_move() -> void:
    var move := _move
    _end_own_move()
    _play_if_exists(&"idle")
    _finish_move(move)


func _process_own_move(delta: float) -> bool:
    _move_elapsed += delta
    _move_time_left -= delta
    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
    match _move:
        MOVE_RUGIDO, MOVE_ATURDIDO:
            if _move_time_left <= 0.0:
                _end_own_move()
                _play_if_exists(&"idle")
                _set_recovery(0.3)
            return true
        MOVE_DISPARO:
            return _process_disparo()
        MOVE_PATADA:
            return _process_patada()
        MOVE_LLUVIA:
            return _process_lluvia()
        MOVE_RAYO:
            return _process_rayo()
        MOVE_HUIDA:
            return _process_huida()
        MOVE_MURO:
            return _process_muro()
    _end_own_move()
    return false


func _process_disparo() -> bool:
    if _move_state == MoveState.TELL:
        _update_tell_pose()
        if _move_time_left > 0.0:
            return true
        _begin_active()
        # Con el Player a su espalda no dispara: ahí se le castiga.
        if _target_in_front():
            _fire_arrow()
            GameAudio.enemy_event("ataque", self)
        return true
    if _move_time_left <= 0.0:
        _complete_move()
    return true


func _process_patada() -> bool:
    if _move_state == MoveState.TELL:
        _update_tell_pose()
        if _move_time_left > 0.0:
            return true
        _begin_active()
        # La dirección se fija al empezar: si se le pasa a la espalda, falla.
        _move_direction = _facing_direction()
        GameAudio.enemy_event("ataque", self)
        return true
    var frame := sprite.frame
    if frame >= PATADA_ACTIVE_FRAMES.x and frame <= PATADA_ACTIVE_FRAMES.y:
        _strike(patada_hitbox_size, patada_hitbox_offset, damage_patada, global_position)
    if _move_time_left <= 0.0:
        _complete_move()
    return true


func _process_lluvia() -> bool:
    if _move_state == MoveState.TELL:
        _update_tell_pose()
        if _move_time_left > 0.0:
            return true
        _begin_active()
        _fire_rain()
        GameAudio.for_actor(&"jefe_lluvia", self, 1.0, -10.0)
        return true
    if _move_time_left <= 0.0:
        _complete_move()
    return true


func _process_rayo() -> bool:
    if _move_state == MoveState.TELL:
        _update_tell_pose()
        if _move_time_left > 0.0:
            return true
        _begin_active()
        _move_direction = _facing_direction()
        _spawn_beam()
        _shake_camera(2.0, 0.3)
        GameAudio.enemy_event("ataque", self)
        return true
    if _move_elapsed <= rayo_active_time:
        var length := _beam_length()
        var band := Vector2(maxf(length - 10.0, 8.0), rayo_band_height)
        var offset := Vector2(10.0 + band.x * 0.5, _collision_foot_y() - rayo_height)
        _strike(band, offset, damage_rayo, global_position)
    if _move_time_left <= 0.0:
        _complete_move()
    return true


func _process_muro() -> bool:
    _update_tell_pose()
    if _move_time_left <= 0.0:
        _complete_move()
    return true


# --- Huida (rodada) ----------------------------------------------------------

## Rueda alejándose del Player; con poco sitio a la espalda, a través de él.
func _start_huida(side_to_target: float) -> bool:
    if not sprite.sprite_frames.has_animation(&"roll") or not is_on_floor():
        return false
    var away := -side_to_target
    if test_move(global_transform, Vector2(away * huida_escape_space, 0.0)):
        if not _can_move_horizontally(side_to_target):
            return false
        _move_direction = side_to_target
        _enable_player_passthrough()
    else:
        _move_direction = away
    _begin_own_move(MOVE_HUIDA)
    _move_state = MoveState.ACTIVE
    _move_time_left = _animation_duration(&"roll")
    _huida_cooldown_left = huida_cooldown
    _face_direction(_move_direction)
    sprite.speed_scale = 1.0
    _restart_if_exists(&"roll")
    GameAudio.for_actor(&"dash", self, 0.9, -10.0)
    return true


func _process_huida() -> bool:
    if _move_time_left <= 0.0:
        velocity.x = 0.0
        _complete_move()
        return true
    if _can_move_horizontally(_move_direction) or _passthrough_active:
        velocity.x = _move_direction * huida_speed
    else:
        velocity.x = 0.0
    return true


func _huida_invulnerable() -> bool:
    if _move != MOVE_HUIDA:
        return false
    var total := maxf(_animation_duration(&"roll"), 0.01)
    return _move_elapsed <= total * huida_invulnerability_ratio


# --- Flechas, lluvia y rayo --------------------------------------------------

## Al acabar el aviso apunta al centro del cuerpo del Player.
func _fire_arrow() -> void:
    if not is_instance_valid(_target):
        return
    var facing := _facing_direction()
    var origin := Vector2(_body_global_x(), global_position.y) + Vector2(disparo_spawn_offset.x * facing, disparo_spawn_offset.y)
    var projectile := ARROW_SCENE.instantiate()
    var host := get_tree().current_scene
    if host == null:
        host = get_tree().root
    host.add_child(projectile)
    projectile.call("setup", origin, _aim_point(), disparo_speed, damage_disparo, damage_disparo)


## Centro del cuerpo del Player (su origen queda por encima de la colisión).
func _aim_point() -> Vector2:
    var shape := _target.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape != null:
        return shape.global_position
    return _target.global_position


## Columnas centradas en el Player, separadas por huecos. Cada una busca el
## suelo bajo ella (o la plataforma) y se acorta si el techo está cerca.
func _fire_rain() -> void:
    if not is_instance_valid(_target):
        return
    var count := phase_3_rain_columns if boss_phase >= 3 else phase_2_rain_columns
    var aim := _aim_point()
    var space := get_world_2d().direct_space_state
    var host := get_tree().current_scene
    if host == null:
        host = get_parent()
    for index in count:
        var x := roundf(aim.x + (float(index) - float(count - 1) * 0.5) * rain_column_spacing)
        var start := Vector2(x, aim.y)
        var point_query := PhysicsPointQueryParameters2D.new()
        point_query.position = start
        point_query.collision_mask = 1
        point_query.exclude = _physics_excludes()
        if not space.intersect_point(point_query, 1).is_empty():
            continue
        var down := PhysicsRayQueryParameters2D.create(start, start + Vector2(0.0, 400.0), 3, _physics_excludes())
        var floor_hit := space.intersect_ray(down)
        if floor_hit.is_empty():
            continue
        var ground := (floor_hit["position"] as Vector2).round()
        var up := PhysicsRayQueryParameters2D.create(
            ground + Vector2(0.0, -2.0),
            ground + Vector2(0.0, -rain_column_height - 2.0),
            1,
            _physics_excludes()
        )
        var height := rain_column_height
        var ceiling_hit := space.intersect_ray(up)
        if not ceiling_hit.is_empty():
            height = ground.y - (ceiling_hit["position"] as Vector2).y
        if height < 32.0:
            continue
        var rain := UnderkingdomArrowRain.new()
        rain.setup(rain_warn_time, damage_lluvia, height)
        rain.column_width = rain_column_width
        host.add_child(rain)
        rain.global_position = ground


## El jefe y el Player no paran los rayos de la lluvia ni el rayo.
func _physics_excludes() -> Array[RID]:
    var excludes: Array[RID] = [get_rid()]
    if is_instance_valid(_target) and _target is CollisionObject2D:
        excludes.append((_target as CollisionObject2D).get_rid())
    return excludes


## Del cuerpo a la pared, a la altura del rayo.
func _beam_length() -> float:
    var y := global_position.y + _collision_foot_y() - rayo_height
    var from := Vector2(_body_global_x(), y)
    var to := from + Vector2(_move_direction * 1200.0, 0.0)
    var query := PhysicsRayQueryParameters2D.create(from, to, 1, _physics_excludes())
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return 1200.0
    return absf((hit["position"] as Vector2).x - from.x)


func _spawn_beam() -> void:
    # Empieza justo donde acaba el cuadro del elfo, que va centrado en el
    # sprite (desplazado 1 px del cuerpo): así no queda hueco al empalmar.
    var start_x := roundf(sprite.global_position.x + _move_direction * RAYO_ART_LENGTH)
    var rest := _beam_length() - absf(start_x - _body_global_x())
    if rest <= 0.0:
        return
    var host := get_tree().current_scene
    if host == null:
        host = get_parent()
    var fps := maxf(sprite.sprite_frames.get_animation_speed(&"rayo"), 1.0) if sprite.sprite_frames.has_animation(&"rayo") else 9.0
    _beam = UnderkingdomLeafBeam.new()
    _beam.setup(_move_direction, rest, fps)
    host.add_child(_beam)
    _beam.global_position = Vector2(start_x, roundf(global_position.y + _collision_foot_y() - rayo_height))


## Daña con una caja propia. Un golpe por movimiento. source es el origen del
## golpe: el del propio jefe, para que el parry lo encuentre.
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


# --- Rugido, aturdimiento y Muro ---------------------------------------------

func _start_roar() -> void:
    _roar_pending = false
    _stagger_accumulated = 0.0
    _cancel_attack()
    _reset_move_flow()
    _begin_own_move(MOVE_RUGIDO)
    _move_state = MoveState.ACTIVE
    _move_time_left = roar_time
    _play_if_exists(&"idle")
    _shake_camera(3.0, 0.4)
    GameAudio.for_actor(&"guardia_rota", self, 0.6, -8.0)


func _start_stagger() -> void:
    _stagger_accumulated = 0.0
    if _move == MOVE_RAYO:
        # Cortado: el siguiente Rayo no llega enseguida.
        _moves_until_rayo = 2
    _cancel_attack()
    _reset_move_flow()
    _begin_own_move(MOVE_ATURDIDO)
    _move_state = MoveState.ACTIVE
    _move_time_left = stagger_time
    _restart_if_exists(_hurt_animation_name())
    UnderkingdomCombatFX.guard_break(self, sprite)
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -9.0)


func _start_guard() -> void:
    _guard_hit_count = 0
    _guard_window_left = 0.0
    _guard_cooldown_left = guard_cooldown
    _cancel_attack()
    _reset_move_flow()
    _face_direction(_side_to_target())
    # Las raíces crecen (cuadros 0-8) y se quedan delante mientras dura.
    _begin_tell(MOVE_MURO, guard_time, &"defense", MURO_HOLD)
    _move_state = MoveState.ACTIVE
    GameAudio.for_actor(&"defensa", self, 0.82, -15.0)


## Golpe al muro: lo para y contesta con la Patada.
func _block_with_guard() -> void:
    UnderkingdomCombatFX.block_spark(self, sprite)
    GameAudio.for_actor(&"bloqueo", self, 0.83, -10.0)
    _end_own_move()
    _start_own_move(MOVE_PATADA, tell_contra)


func _shake_camera(strength: float, duration: float) -> void:
    var camera := get_viewport().get_camera_2d()
    if camera != null and camera.has_method("shake"):
        camera.call("shake", strength, duration)


func _hold_position(delta: float) -> void:
    ai_state = AIState.HOLD
    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
    if is_instance_valid(_target) and _move == &"":
        _face_direction(_side_to_target())
    _play_if_exists(&"idle")


# --- Daño recibido -----------------------------------------------------------

func take_player_attack_from(
    source_global_position: Vector2,
    amount: float,
    _player_attack_animation: StringName,
    player_attack_sequence: int
) -> bool:
    var accepted := take_damage_from(source_global_position, amount)
    if accepted and not dead:
        _register_player_hit(player_attack_sequence)
    return accepted


func take_player_continuous_attack_from(
    source_global_position: Vector2,
    amount: float,
    _player_attack_animation: StringName,
    player_attack_sequence: int
) -> bool:
    var accepted := take_continuous_damage_from(source_global_position, amount)
    if accepted and not dead:
        _register_player_hit(player_attack_sequence)
    return accepted


func take_damage(
    amount: float,
    source_global_position: Vector2 = Vector2.ZERO,
    apply_knockback: bool = false
) -> bool:
    if dead or amount <= 0.0 or _invulnerability_left > 0.0 or _is_special_invulnerable():
        return false
    if _guard_blocks(source_global_position):
        _invulnerability_left = invulnerability_time
        _block_with_guard()
        return true
    var health_before := current_health
    var accepted := super.take_damage(amount, source_global_position, apply_knockback)
    _count_stagger(health_before)
    return accepted


func take_continuous_damage_from(source_global_position: Vector2, amount: float) -> bool:
    if dead or amount <= 0.0 or _is_special_invulnerable():
        return false
    if _guard_blocks(source_global_position):
        _block_with_guard()
        return true
    var health_before := current_health
    var accepted := super.take_continuous_damage_from(source_global_position, amount)
    _count_stagger(health_before)
    return accepted


## El muro solo para lo que le llega de frente.
func _guard_blocks(source_global_position: Vector2) -> bool:
    if _move != MOVE_MURO:
        return false
    var side := source_global_position.x - _body_global_x()
    return absf(side) < 2.0 or side * _facing_direction() > 0.0


func _count_stagger(health_before: float) -> void:
    if dead or current_health >= health_before:
        return
    _stagger_accumulated += health_before - current_health
    if _stagger_accumulated >= stagger_damage and not _roar_pending and _move != MOVE_RUGIDO:
        _start_stagger()


## Cada tajo del Player cuenta una vez. Desde la fase 2, varios seguidos lo
## hacen cubrirse con el Muro, salvo en mitad de un movimiento.
func _register_player_hit(attack_sequence: int) -> void:
    if attack_sequence == _last_registered_player_attack_sequence:
        return
    _last_registered_player_attack_sequence = attack_sequence
    if boss_phase < 2 or _guard_cooldown_left > 0.0:
        return
    if _guard_window_left <= 0.0:
        _guard_hit_count = 0
        _guard_window_left = guard_hit_window
    _guard_hit_count += 1
    if _guard_hit_count < guard_hits_to_trigger:
        return
    if _move == &"" and not _roar_pending and is_on_floor():
        _start_guard()


## Los golpes del Player no lo interrumpen: solo el aturdimiento y el parry.
func _resists_stun() -> bool:
    return true


func _can_block_incoming() -> bool:
    return false


## Parry: solo la Patada (también la que contesta al Muro) se para con
## aturdimiento. Las flechas, la Lluvia y el Rayo no lo encuentran o son rojos.
func receive_parry(_stun_time: float) -> void:
    if dead or _move != MOVE_PATADA:
        return
    super.receive_parry(parry_stun_time)
    _set_recovery(0.0)
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -9.0)


func _cancel_attack() -> void:
    super._cancel_attack()
    sprite.speed_scale = 1.0


func _cancel_special_state_on_hit() -> void:
    _reset_move_flow()


## No daña por contacto en su castigo ni durante sus movimientos: el golpe es
## su caja, y la Huida pasa a través del Player.
func _can_deal_contact_damage() -> bool:
    if not super._can_deal_contact_damage():
        return false
    if _recovery_left > 0.0:
        return false
    return _move == &""


func _is_special_invulnerable() -> bool:
    if _move == MOVE_RUGIDO:
        return true
    if _move == MOVE_RAYO and _move_state == MoveState.TELL:
        return true
    return _huida_invulnerable()


func die() -> void:
    _reset_move_flow()
    _disable_player_passthrough()
    super.die()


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
    var target_feet := _target.global_position.y + _target_feet_offset()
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
    if _move == MOVE_RUGIDO:
        color = red_warning_color
        pulse = true
    elif _move == MOVE_MURO:
        color = guard_color
    elif _move_state == MoveState.TELL:
        color = red_warning_color if (_move == MOVE_LLUVIA or _move == MOVE_RAYO) else tell_color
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
