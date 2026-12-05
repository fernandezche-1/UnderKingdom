extends UnderkingdomEnemyBase
class_name UnderkingdomCaptainBoss

## Primer jefe oficial de Underkingdom.
## Usa exclusivamente las animaciones que ya existen en capitan.tscn.
##
## Pelea por patrones, al estilo de Hollow Knight (P83): cada movimiento tiene
## un aviso (se queda quieto en la pose y parpadea), el golpe y una ventana de
## castigo en la que no ataca ni hace daño de contacto. Elige el movimiento
## según la distancia y si el Player está en una plataforma; cada fase añade
## movimientos y cadenas sin pausa entre ellos, no velocidad de animación.
## Los golpes del Player no lo interrumpen: al acumular stagger_damage queda
## aturdido stagger_time. El parry sí corta sus ataques (salvo el Ultimate).

signal phase_changed(new_phase: int)

const BOSS_KEY_SCENE := preload("res://objetos/recogibles/llave_jefe_m1.tscn")

const MOVE_TAJO := &"tajo"
const MOVE_EMBESTIDA := &"embestida"
const MOVE_PICADO := &"picado"
const MOVE_RODADA := &"rodada"
const MOVE_GUARDIA := &"guardia"
const MOVE_ULTIMATE := &"ultimate"
const MOVE_RUGIDO := &"rugido"
const MOVE_ATURDIDO := &"aturdido"

## Distancias que separan cerca, media y lejos al elegir movimiento.
const NEAR_DISTANCE := 90.0
const FAR_DISTANCE := 170.0

@export_category("Capitán - Fases")
@export_range(0.1, 0.95, 0.05) var phase_2_health_ratio: float = 0.66
@export_range(0.05, 0.90, 0.05) var phase_3_health_ratio: float = 0.33
## Al cambiar de fase ruge este tiempo, invulnerable, antes de seguir.
@export_range(0.0, 3.0, 0.05) var roar_time: float = 1.0
## Probabilidad de que un movimiento encadene otro sin castigo entre ellos.
@export_range(0.0, 1.0, 0.05) var phase_2_chain_chance: float = 0.4
@export_range(0.0, 1.0, 0.05) var phase_3_chain_chance: float = 0.6
## En fase 3 una cadena llega a este número de movimientos.
@export_range(2, 4, 1) var phase_3_max_chain: int = 3

@export_category("Capitán - Avisos")
## Segundos desde que empieza el movimiento hasta que puede dañar.
@export_range(0.2, 1.5, 0.05) var tell_tajo: float = 0.40
## Segundo tajo del tajo doble (fase 2 y 3).
@export_range(0.2, 1.5, 0.05) var tell_tajo_second: float = 0.30
@export_range(0.2, 1.5, 0.05) var tell_embestida: float = 0.50
## Tiempo que flota en lo alto del salto antes de caer en picado.
@export_range(0.2, 1.5, 0.05) var tell_picado: float = 0.35
@export_range(0.2, 1.5, 0.05) var tell_rodada: float = 0.30
## Tajo que sigue a la rodada.
@export_range(0.2, 1.5, 0.05) var tell_contra: float = 0.30
## En fase 3 los avisos se acortan con este factor, nunca por debajo de min_tell.
@export_range(0.5, 1.0, 0.05) var phase_3_tell_scale: float = 0.85
@export_range(0.1, 1.0, 0.05) var min_tell: float = 0.30
## Mientras dura el aviso parpadea hacia este color. Con valores por encima
## de 1 el sprite se aclara (sobre su arte beige, un tinte normal no se ve).
@export var tell_color: Color = Color(1.7, 1.45, 0.9)
@export var ultimate_warning_color: Color = Color(1.9, 0.55, 0.4)
@export var guard_color: Color = Color(0.55, 0.75, 1.0)
@export_range(1.0, 40.0, 0.5) var tell_pulse_speed: float = 18.0
## Al empezar cada aviso: una estrella brilla sobre su cabeza, el sprite se
## enciende en blanco y suena jefe_aviso. Dorada si se esquiva o se para; roja
## en el Ultimate, que no se para (hay que subir a una plataforma).
@export var glint_enabled: bool = true
@export var glint_color: Color = Color(1.6, 1.35, 0.7)
@export var glint_ultimate_color: Color = Color(2.0, 0.6, 0.45)
## Dónde sale la estrella, desde el centro del cuerpo (x hacia donde mira).
@export var glint_offset: Vector2 = Vector2(6.0, 30.0)
@export var tell_flash_color: Color = Color(2.6, 2.6, 2.6)
@export_range(0.0, 0.5, 0.01) var tell_flash_time: float = 0.14
@export_range(-30.0, 6.0, 0.5) var glint_volume_db: float = -6.0

@export_category("Capitán - Alcance")
## Cajas de golpe ajustadas al dibujo (Wind Hashashin), desde el centro del
## cuerpo: x hacia donde mira. Contando el cuerpo del Player, el tajo le
## llega con los centros a 60 px y la espada del Player al Capitán a 54: él
## alcanza un poco más, como en Hollow Knight, pero ya no pega desde lejos (antes,
## unos 92 px). Empieza el tajo con el Player a attack_range + 6 (52 px).
@export var tajo_hitbox_size: Vector2 = Vector2(40.0, 52.0)
@export var tajo_hitbox_offset: Vector2 = Vector2(24.0, 38.0)
## Segundo tajo (attack2): un giro corto que barre delante y detrás.
@export var tajo_2_hitbox_size: Vector2 = Vector2(64.0, 40.0)
@export var tajo_2_hitbox_offset: Vector2 = Vector2(2.0, 44.0)
## Ataque rápido (contraataque de la guardia).
@export var rapido_hitbox_size: Vector2 = Vector2(44.0, 50.0)
@export var rapido_hitbox_offset: Vector2 = Vector2(24.0, 40.0)

@export_category("Capitán - Daño")
@export_range(0.25, 4.0, 0.25) var damage_tajo: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_embestida: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_picado: float = 0.75
## Tajo tras la rodada y contraataque de la guardia.
@export_range(0.25, 4.0, 0.25) var damage_contra: float = 0.5
@export_range(0.25, 4.0, 0.25) var damage_ultimate: float = 1.0

@export_category("Capitán - Castigo")
## Ventana tras cada movimiento: quieto, sin atacar ni dañar por contacto.
@export_range(0.0, 3.0, 0.05) var recovery_tajo: float = 0.6
@export_range(0.0, 3.0, 0.05) var recovery_embestida: float = 0.8
@export_range(0.0, 3.0, 0.05) var recovery_picado: float = 0.7
@export_range(0.0, 3.0, 0.05) var recovery_rodada: float = 0.6
@export_range(0.0, 3.0, 0.05) var recovery_guardia: float = 0.4
@export_range(0.0, 3.0, 0.05) var recovery_ultimate: float = 1.2
@export_range(0.3, 1.0, 0.05) var phase_3_recovery_scale: float = 0.8
## Si el Player huye, deja de perseguirlo para el tajo y elige otra cosa.
@export_range(0.5, 5.0, 0.1) var tajo_approach_timeout: float = 1.5
## Si pasa este tiempo sin poder empezar nada (atascado en un borde o sin
## camino), se recoloca: baja de la plataforma, salta o rueda.
@export_range(1.0, 10.0, 0.1) var stall_time: float = 2.5

@export_category("Capitán - Embestida")
@export_range(100.0, 600.0, 10.0) var dash_speed: float = 320.0
## Pasa de largo la posición del Player esta distancia.
@export_range(0.0, 160.0, 4.0) var dash_overshoot: float = 56.0
@export_range(0.2, 2.0, 0.05) var dash_max_time: float = 0.8

@export_category("Capitán - Picado")
## Altura sobre el suelo del Player a la que flota antes de caer.
@export_range(32.0, 160.0, 4.0) var dive_height: float = 88.0
@export_range(100.0, 600.0, 10.0) var dive_horizontal_speed: float = 360.0
@export_range(200.0, 900.0, 10.0) var dive_speed: float = 520.0
## Se agacha este tiempo antes de saltar.
@export_range(0.05, 0.6, 0.01) var dive_crouch_time: float = 0.18

@export_category("Capitán - Rodada")
@export_range(0.0, 600.0, 10.0) var boss_roll_speed: float = 170.0
@export_range(0.1, 1.0, 0.05) var roll_invulnerability_ratio: float = 0.82

@export_category("Capitán - Guardia")
## Desde la fase 2: tras recibir estos golpes seguidos se cubre; si lo golpean
## cubierto, contraataca al momento con el ataque rápido (se puede parrar).
@export_range(2, 10, 1) var guard_hits_to_trigger: int = 3
@export_range(0.4, 4.0, 0.1) var guard_hit_window: float = 1.6
@export_range(0.2, 3.0, 0.05) var guard_time: float = 0.8
@export_range(0.5, 10.0, 0.1) var guard_cooldown: float = 4.0

@export_category("Capitán - Ultimate")
## En fase 3 sale cada tantos movimientos (al azar entre los dos).
@export_range(2, 10, 1) var ultimate_every_min: int = 4
@export_range(2, 10, 1) var ultimate_every_max: int = 5
## Barrido de viento a ras de suelo: subir a una plataforma lo esquiva.
@export var ultimate_band_size: Vector2 = Vector2(240.0, 40.0)
@export var ultimate_band_offset: Vector2 = Vector2(0.0, 44.0)

@export_category("Capitán - Aturdimiento")
## Daño que hay que hacerle para aturdirlo; los golpes sueltos no lo frenan.
@export_range(0.5, 12.0, 0.25) var stagger_damage: float = 3.0
@export_range(0.2, 4.0, 0.05) var stagger_time: float = 1.2

@export_category("Capitán - Progreso")
## Activo en Mundo 1: no reaparece si ya fue derrotado y, al morir, marca el
## progreso de Mundo 1 y suelta la llave de la reja. Se apaga cuando el Capitán
## se reutiliza en otro mapa (p. ej. el encuentro del cementerio con tiles).
@export var counts_as_world1_boss: bool = true

@export_category("Capitán - Plataformas")
## Salta a las plataformas donde está el Player y las atraviesa hacia abajo
## cuando el Player queda debajo o en otra plataforma.
@export var use_platforms: bool = true
## Capa de las plataformas one-way (la misma que one_way_collision_layer del Player).
@export_range(1, 32, 1) var one_way_collision_layer: int = 2
## Desnivel mínimo entre los dos para considerar que están a distinta altura.
@export_range(8.0, 64.0, 1.0) var platform_min_rise: float = 24.0
## Desnivel máximo al que llega de un salto.
@export_range(32.0, 240.0, 4.0) var jump_max_rise: float = 128.0
## Cuánto sube por encima de la plataforma antes de caer en ella.
@export_range(8.0, 64.0, 1.0) var jump_clearance: float = 22.0
@export_range(40.0, 400.0, 5.0) var jump_max_horizontal_speed: float = 230.0
## Separación con la que intenta caer junto al Player.
@export_range(0.0, 120.0, 2.0) var jump_landing_gap: float = 40.0
## Hasta dónde se acerca andando antes de saltar.
@export_range(0.0, 160.0, 2.0) var jump_approach_distance: float = 56.0
## Tiempo que el Player tiene que seguir arriba o abajo antes de que el
## Capitán vaya a por él.
@export_range(0.0, 2.0, 0.05) var jump_reaction_time: float = 0.45
## Aviso antes de saltar: se agacha este tiempo.
@export_range(0.05, 0.6, 0.01) var jump_windup_time: float = 0.22
@export_range(0.0, 5.0, 0.05) var jump_cooldown: float = 1.0
## Al aterrizar junto al Player, ataca como muy pronto tras este tiempo.
@export_range(0.0, 1.0, 0.05) var landing_attack_delay: float = 0.25
@export_range(0.05, 1.0, 0.05) var drop_through_time: float = 0.25
@export_range(20.0, 600.0, 10.0) var drop_down_speed: float = 160.0

## Fases de un movimiento propio (los que no son una animación de ataque).
enum MoveState { NONE, TELL, ACTIVE, HANG, DIVE }

var boss_phase: int = 1
var _key_spawned: bool = false
var _roll_collision_exception_active: bool = false

# Elección de movimientos.
var _planned_move: StringName = &""
var _plan_age: float = 0.0
var _recent_moves: Array[StringName] = []
var _chain_left: int = 0
var _chain_follow: bool = false
var _moves_since_ultimate: int = 0
var _next_ultimate_at: int = 4
var _recovery_left: float = 0.0
var _roar_pending: bool = false
## Tiempo libre sin empezar nada; pasado stall_time se recoloca.
var _idle_time: float = 0.0

# Ataque con animación en curso: a qué movimiento pertenece y su aviso.
var _attack_move: StringName = &""
var _next_attack_move: StringName = &""
var _next_attack_tell: float = 0.0
var _queued_attack: StringName = &""
var _queued_attack_move: StringName = &""
var _queued_attack_tell: float = 0.0

# Movimiento propio en curso.
var _move: StringName = &""
var _move_state: MoveState = MoveState.NONE
var _move_time_left: float = 0.0
var _move_elapsed: float = 0.0
var _move_direction: float = 1.0
var _dash_end_x: float = 0.0
var _leap_velocity: Vector2 = Vector2.ZERO

# Guardia y aturdimiento.
var _guard_hit_count: int = 0
var _guard_window_left: float = 0.0
var _guard_cooldown_left: float = 0.0
var _last_registered_player_attack_sequence: int = -1
var _stagger_accumulated: float = 0.0

# Aviso visual.
var _tell_time: float = 0.0
var _tint_active: bool = false
var _tell_flash_left: float = 0.0

enum JumpState { NONE, WINDUP, AIRBORNE }
## Salto a una plataforma (cae junto al Player) o tajo vertical contra un
## Player colgado de una escalera (sube a su altura y vuelve al suelo).
enum JumpKind { PLATFORM, SLASH }

var _jump_state: JumpState = JumpState.NONE
var _jump_kind: JumpKind = JumpKind.PLATFORM
var _jump_velocity: Vector2 = Vector2.ZERO
var _jump_windup_left: float = 0.0
var _jump_air_time: float = 0.0
var _jump_cooldown_left: float = 0.0
var _off_level_time: float = 0.0
var _drop_through_left: float = 0.0


func _ready() -> void:
    # Si el jefe ya fue derrotado en esta ejecución, no reaparece. Si murió
    # antes de que se recogiera la llave, la llave vuelve a quedar disponible.
    if counts_as_world1_boss and GameManager.world1_boss_defeated:
        if not GameManager.world1_boss_key_collected:
            _spawn_boss_key()
        queue_free()
        return

    super._ready()
    add_to_group("boss")
    if counts_as_world1_boss:
        add_to_group("world1_boss")
    # Sin bloqueo al azar: la única defensa es la Guardia, que se anuncia.
    defense_enabled = false
    _next_ultimate_at = randi_range(ultimate_every_min, maxi(ultimate_every_max, ultimate_every_min))
    # Las one-way solo frenan desde arriba: caminar por debajo o saltar a
    # través de ellas sigue igual que antes.
    if use_platforms:
        set_collision_mask_value(one_way_collision_layer, true)
    health_changed.connect(_on_boss_health_changed)
    _update_boss_phase()


func _on_boss_health_changed(_current: float, _maximum: float) -> void:
    _update_boss_phase()


func _update_boss_phase() -> void:
    if max_health <= 0.0:
        return

    var ratio := current_health / max_health
    var next_phase := 1
    if ratio <= phase_3_health_ratio:
        next_phase = 3
    elif ratio <= phase_2_health_ratio:
        next_phase = 2

    if next_phase != boss_phase:
        var rising := next_phase > boss_phase
        boss_phase = next_phase
        phase_changed.emit(boss_phase)
        if rising and not dead and current_health > 0.0:
            _roar_pending = roar_time > 0.0
            if boss_phase >= 3:
                # El primer Ultimate llega pronto, tras un movimiento.
                _moves_since_ultimate = maxi(_next_ultimate_at - 1, 0)


# --- Elección de movimientos -------------------------------------------------

## Escoge el siguiente movimiento por la situación: distancia, si el Player
## está arriba en una plataforma y la fase. Nunca tres veces seguidas el mismo.
func _choose_move(target_above: bool) -> StringName:
    if (
        boss_phase >= 3
        and not _chain_follow
        and _moves_since_ultimate >= _next_ultimate_at
        and is_on_floor()
        and not _is_on_one_way_platform()
    ):
        return MOVE_ULTIMATE

    var distance := absf(_target.global_position.x - _body_global_x())
    var weights := {}
    if target_above:
        weights = {MOVE_PICADO: 6.0}
    elif distance < NEAR_DISTANCE:
        weights = {MOVE_TAJO: 5.0, MOVE_RODADA: 3.0, MOVE_PICADO: 1.0}
    elif distance < FAR_DISTANCE:
        weights = {MOVE_TAJO: 2.0, MOVE_EMBESTIDA: 2.0, MOVE_PICADO: 3.0, MOVE_RODADA: 2.0}
    else:
        weights = {MOVE_EMBESTIDA: 5.0, MOVE_PICADO: 2.0, MOVE_TAJO: 1.0}

    if boss_phase < 2:
        weights.erase(MOVE_RODADA)
    # Sin repetir tres veces: si los dos últimos son iguales, ese no vale.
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


## Al empezar un movimiento nuevo (no uno de cadena) decide si encadena otros.
func _roll_chain(move: StringName) -> void:
    _chain_left = 0
    if move == MOVE_ULTIMATE:
        return
    if boss_phase >= 3 and randf() <= phase_3_chain_chance:
        _chain_left = randi_range(1, maxi(phase_3_max_chain - 1, 1))
    elif boss_phase == 2 and randf() <= phase_2_chain_chance:
        _chain_left = 1


## Un movimiento terminó: o sigue la cadena o empieza la ventana de castigo.
func _finish_move(move: StringName) -> void:
    _recent_moves.append(move)
    while _recent_moves.size() > 2:
        _recent_moves.pop_front()
    if move == MOVE_ULTIMATE:
        _moves_since_ultimate = 0
        _next_ultimate_at = randi_range(ultimate_every_min, maxi(ultimate_every_max, ultimate_every_min))
    elif move != MOVE_GUARDIA:
        _moves_since_ultimate += 1

    _planned_move = &""
    if _chain_left > 0 and move != MOVE_GUARDIA:
        _chain_left -= 1
        _chain_follow = true
        _set_recovery(0.08)
    else:
        _chain_left = 0
        _chain_follow = false
        _set_recovery(_recovery_for(move))


func _set_recovery(seconds: float) -> void:
    _recovery_left = seconds
    _attack_cooldown_left = seconds


func _recovery_for(move: StringName) -> float:
    var base := recovery_tajo
    match move:
        MOVE_EMBESTIDA:
            base = recovery_embestida
        MOVE_PICADO:
            base = recovery_picado
        MOVE_RODADA:
            base = recovery_rodada
        MOVE_GUARDIA:
            base = recovery_guardia
        MOVE_ULTIMATE:
            base = recovery_ultimate
    if boss_phase >= 3:
        base *= phase_3_recovery_scale
    return base


## Las fases altas reaccionan antes a un Player en otra plataforma.
func _phase_cooldown_multiplier() -> float:
    if boss_phase >= 3:
        return 0.7
    if boss_phase >= 2:
        return 0.85
    return 1.0


func _scaled_tell(seconds: float) -> float:
    if boss_phase >= 3:
        return maxf(seconds * phase_3_tell_scale, min_tell)
    return maxf(seconds, min_tell)


## Limpia lo que estuviera a medias (parry, aturdimiento, rugido).
func _reset_move_flow() -> void:
    _planned_move = &""
    _chain_left = 0
    _chain_follow = false
    _queued_attack = &""
    _attack_move = &""
    _end_own_move()


# --- Ataques con animación (tajo, contra, contraataque y Ultimate) -----------

func _begin_attack(animation_name: StringName, move: StringName, tell: float) -> void:
    _next_attack_move = move
    _next_attack_tell = tell
    _start_enemy_attack(animation_name)


## La base lo llama al tener al Player a tiro (persecución o acorralado): es
## el Tajo.
func _select_attack_animation() -> StringName:
    _update_boss_phase()
    if _planned_move == &"" and not _chain_follow:
        _roll_chain(MOVE_TAJO)
    _planned_move = &""
    _chain_follow = false
    _next_attack_move = MOVE_TAJO
    _next_attack_tell = tell_tajo
    return &"attack"


func _start_enemy_attack(animation_name: StringName) -> void:
    var move := _next_attack_move if _next_attack_move != &"" else MOVE_TAJO
    var tell := _next_attack_tell
    _next_attack_move = &""
    _next_attack_tell = 0.0
    var previous_move := _attack_move
    _attack_move = move
    _idle_time = 0.0
    super._start_enemy_attack(animation_name)
    if _current_attack_animation != animation_name or _attack_time_left <= 0.0:
        _attack_move = previous_move
        return

    sprite.speed_scale = 1.0
    if animation_name == &"ultimate":
        GameAudio.for_actor(&"jefe_ultimate", self, 1.0, -7.0)
    _announce_attack(animation_name == &"ultimate")
    # Aviso: quieto en el primer cuadro hasta cumplir el tiempo del aviso (la
    # base solo lo hace con los enemigos que no son jefes).
    if tell <= 0.0:
        return
    var hold := maxf(_scaled_tell(tell) - _natural_attack_windup(animation_name), 0.0)
    if hold <= 0.0:
        return
    _attack_hold_total = hold
    _attack_hold_left = hold
    sprite.pause()
    _attack_total_time += hold
    _attack_time_left = _attack_total_time


func _damage_for_attack(animation_name: StringName) -> float:
    match animation_name:
        &"ultimate":
            return damage_ultimate
        &"attack rapido":
            return damage_contra
        _:
            if _attack_move == MOVE_RODADA:
                return damage_contra
            return damage_tajo


func _active_frame_range_for_attack(animation_name: StringName) -> Vector2i:
    match animation_name:
        &"attack":
            return Vector2i(2, 5)
        # Los cuadros en que el dibujo llega delante del cuerpo.
        &"attack2":
            return Vector2i(2, 4)
        &"attack rapido":
            return Vector2i(7, 11)
        &"ultimate":
            return Vector2i(14, 47)
        _:
            return super._active_frame_range_for_attack(animation_name)


func _hitbox_size_for_attack(animation_name: StringName) -> Vector2:
    match animation_name:
        &"attack":
            return tajo_hitbox_size
        &"attack2":
            return tajo_2_hitbox_size
        &"attack rapido":
            return rapido_hitbox_size
        &"ultimate":
            return ultimate_band_size
        _:
            return attack_hitbox_size


func _hitbox_offset_for_attack(animation_name: StringName) -> Vector2:
    match animation_name:
        &"ultimate":
            return ultimate_band_offset
        &"attack rapido":
            return rapido_hitbox_offset
        &"attack2":
            return tajo_2_hitbox_offset
        _:
            return tajo_hitbox_offset


func _cooldown_for_attack(_animation_name: StringName) -> float:
    # El castigo lo pone _finish_move al acabar el movimiento entero.
    return 0.0


func _on_enemy_attack_finished(animation_name: StringName) -> void:
    sprite.speed_scale = 1.0
    var move := _attack_move
    _attack_move = &""
    # Tajo doble desde la fase 2: el ascendente sigue al descendente.
    if move == MOVE_TAJO and animation_name == &"attack" and boss_phase >= 2:
        _queue_attack(&"attack2", MOVE_TAJO, tell_tajo_second)
        return
    _finish_move(move if move != &"" else MOVE_TAJO)


func _queue_attack(animation_name: StringName, move: StringName, tell: float) -> void:
    _queued_attack = animation_name
    _queued_attack_move = move
    _queued_attack_tell = tell
    _attack_cooldown_left = 0.0
    _recovery_left = 0.0


# --- Bucle -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
    # Si muere en el aire, cae durante la animación de muerte en vez de
    # quedarse flotando.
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

    if _guard_window_left > 0.0:
        _guard_window_left = maxf(_guard_window_left - delta, 0.0)
        if _guard_window_left <= 0.0:
            _guard_hit_count = 0

    if _guard_cooldown_left > 0.0:
        _guard_cooldown_left = maxf(_guard_cooldown_left - delta, 0.0)

    if _jump_cooldown_left > 0.0:
        _jump_cooldown_left = maxf(_jump_cooldown_left - delta, 0.0)

    if _drop_through_left > 0.0:
        _drop_through_left = maxf(_drop_through_left - delta, 0.0)
        if _drop_through_left <= 0.0:
            set_collision_mask_value(one_way_collision_layer, true)


func _process_special_state(delta: float) -> bool:
    if _move != &"":
        return _process_own_move(delta)

    if _jump_state != JumpState.NONE:
        return _process_jump(delta)

    if _attack_time_left > 0.0:
        _idle_time = 0.0
        return false

    # De pie sobre la cabeza del Player: lo atraviesa y cae a su lado.
    if _standing_on_target():
        _enable_roll_player_passthrough()
        return false

    if _roar_pending and is_on_floor():
        _start_roar()
        return true

    if _queued_attack != &"" and is_on_floor():
        var animation_name := _queued_attack
        _queued_attack = &""
        if is_instance_valid(_target):
            _face_direction(_normalized_direction(_target.global_position.x - _body_global_x()))
        # El segundo golpe da un paso adelante, para no quedarse corto.
        velocity.x = _facing_direction() * 140.0
        _begin_attack(animation_name, _queued_attack_move, _queued_attack_tell)
    return false


## Persecución: escoge movimiento cuando acaba el castigo. El Tajo se hace
## andando hasta tenerlo a tiro (lo lanza la base); los demás empiezan desde
## donde está.
func _chase_target(delta: float) -> void:
    if not is_instance_valid(_target):
        super._chase_target(delta)
        return

    if _recovery_left > 0.0:
        _idle_time = 0.0
        _hold_position(delta)
        return

    if not is_on_floor():
        _play_air_animation()
        return

    _idle_time += delta
    if _idle_time >= stall_time:
        _idle_time = 0.0
        if _unstick():
            return

    if _target_on_head():
        # Rueda hacia un lado para sacárselo de encima; cae junto a él.
        _planned_move = &""
        var side := _facing_direction()
        if not _can_move_horizontally(side):
            side = -side
        _move_direction = side
        _begin_own_move(MOVE_RODADA, _scaled_tell(tell_rodada))
        _hold_frame(&"roll", 0)
        return

    var rise := global_position.y - _target.global_position.y
    var target_above := use_platforms and rise > platform_min_rise and _is_target_settled()

    if _planned_move == &"" and _attack_cooldown_left <= 0.0:
        _update_boss_phase()
        _planned_move = _choose_move(target_above)
        _plan_age = 0.0
        if not _chain_follow:
            _roll_chain(_planned_move)
    _plan_age += delta

    match _planned_move:
        MOVE_ULTIMATE:
            _planned_move = &""
            _chain_follow = false
            velocity.x = 0.0
            _begin_attack(&"ultimate", MOVE_ULTIMATE, 0.0)
            return
        MOVE_EMBESTIDA:
            if _start_own_move(MOVE_EMBESTIDA):
                return
            _planned_move = MOVE_TAJO
        MOVE_PICADO:
            if _start_own_move(MOVE_PICADO):
                return
            # Sin sitio para el salto: sube andando y saltando, como antes.
            _planned_move = MOVE_TAJO
        MOVE_RODADA:
            if _start_own_move(MOVE_RODADA):
                return
            _planned_move = MOVE_TAJO

    if _planned_move == MOVE_TAJO and _plan_age > tajo_approach_timeout and not target_above:
        # El Player se aleja: deja el tajo y elige de nuevo (a esa distancia,
        # casi siempre la Embestida o el Picado).
        _planned_move = &""
        return

    if use_platforms and _navigate_platforms(delta):
        return
    super._chase_target(delta)


# --- Movimientos propios -----------------------------------------------------

func _start_own_move(move: StringName) -> bool:
    if not is_instance_valid(_target):
        return false
    var side := _normalized_direction(_target.global_position.x - _body_global_x())
    match move:
        MOVE_EMBESTIDA:
            if not _can_move_horizontally(side):
                return false
            _move_direction = side
            _begin_own_move(move, _scaled_tell(tell_embestida))
            _hold_frame(&"attack rapido", 0)
        MOVE_PICADO:
            if not _plan_dive():
                return false
            _begin_own_move(move, dive_crouch_time)
            _hold_frame(&"roll", 0)
        MOVE_RODADA:
            _move_direction = side
            _begin_own_move(move, _scaled_tell(tell_rodada))
            _hold_frame(&"roll", 0)
        _:
            return false
    _face_direction(side)
    _planned_move = &""
    _chain_follow = false
    return true


## Lleva demasiado sin poder hacer nada: baja de la one-way, salta hacia el
## Player o rueda hacia él para cambiar de sitio.
func _unstick() -> bool:
    _planned_move = &""
    _chain_follow = false
    if _is_on_one_way_platform():
        _start_drop_through()
        return true
    _jump_cooldown_left = 0.0
    if _try_start_jump():
        return true
    var side := _normalized_direction(_target.global_position.x - _body_global_x())
    if not _can_move_horizontally(side):
        side = -side
        if not _can_move_horizontally(side):
            return false
    _move_direction = side
    _begin_own_move(MOVE_RODADA, _scaled_tell(tell_rodada))
    _hold_frame(&"roll", 0)
    return true


func _begin_own_move(move: StringName, tell: float) -> void:
    _idle_time = 0.0
    _move = move
    _move_state = MoveState.TELL
    _move_time_left = tell
    _move_elapsed = 0.0
    _attack_hit_targets.clear()
    velocity.x = 0.0
    ai_state = AIState.ATTACK
    # La Embestida avisa al agacharse; el Picado, al quedarse flotando arriba;
    # la Rodada no daña (avisa el tajo que la sigue).
    if move == MOVE_EMBESTIDA:
        _announce_attack(false)


func _end_own_move() -> void:
    _move = &""
    _move_state = MoveState.NONE
    _move_time_left = 0.0
    # El paso a través del Player se suelta cuando ya no se solapan
    # (_release_passthrough_when_clear), para no quedar uno encima del otro.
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
                _set_recovery(0.25)
            return true
        MOVE_GUARDIA:
            velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
            if _move_time_left <= 0.0:
                _end_own_move()
                _play_if_exists(&"idle")
                _finish_move(MOVE_GUARDIA)
            return true
        MOVE_EMBESTIDA:
            return _process_dash(delta)
        MOVE_PICADO:
            return _process_dive(delta)
        MOVE_RODADA:
            return _process_roll()
    _end_own_move()
    return false


func _process_dash(delta: float) -> bool:
    if _move_state == MoveState.TELL:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
        if _move_time_left > 0.0:
            return true
        _move_state = MoveState.ACTIVE
        _move_time_left = dash_max_time
        var target_x := _target.global_position.x if is_instance_valid(_target) else _body_global_x()
        _dash_end_x = target_x + _move_direction * dash_overshoot
        _enable_roll_player_passthrough()
        if sprite.sprite_frames.has_animation(&"attack rapido"):
            sprite.play(&"attack rapido")
            sprite.frame = 7
        GameAudio.for_actor(&"dash", self, 0.8, -8.0)

    var passed := (_body_global_x() - _dash_end_x) * _move_direction >= 0.0
    if _move_time_left <= 0.0 or passed or not _can_move_horizontally(_move_direction):
        velocity.x = 0.0
        _end_own_move()
        _play_if_exists(&"idle")
        _finish_move(MOVE_EMBESTIDA)
        return true

    velocity.x = _move_direction * dash_speed
    _strike(Vector2(64.0, 48.0), Vector2(20.0, 40.0), damage_embestida)
    return true


## Calcula el salto hasta flotar sobre el Player. Prueba alturas más bajas si
## el techo no deja.
func _plan_dive() -> bool:
    var target_x := _target.global_position.x
    var surface_y := _surface_y_below(_target.global_position, 160.0)
    if is_nan(surface_y):
        return false
    var feet_y := global_position.y + _collision_foot_y()
    for above: float in [dive_height, dive_height * 0.75, dive_height * 0.55, 40.0]:
        var height := feet_y - (surface_y - above)
        if height <= 16.0:
            continue
        var launch_speed := sqrt(2.0 * gravity * height)
        var rise_time := launch_speed / gravity
        var horizontal_speed := (target_x - _body_global_x()) / rise_time
        if absf(horizontal_speed) > dive_horizontal_speed:
            continue
        var leap := Vector2(horizontal_speed, -launch_speed)
        if not _jump_path_clear(global_position, leap, rise_time):
            continue
        _leap_velocity = leap
        _move_direction = _normalized_direction(target_x - _body_global_x())
        return true
    return false


func _process_dive(delta: float) -> bool:
    match _move_state:
        MoveState.TELL:
            velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
            if _move_time_left > 0.0:
                return true
            if not is_on_floor():
                _end_own_move()
                _finish_move(MOVE_PICADO)
                return false
            _move_state = MoveState.ACTIVE
            _move_time_left = 1.2
            velocity = _leap_velocity
            _play_if_exists(&"jump")
            GameAudio.for_actor(&"salto", self, 0.8, -10.0)
            return true
        MoveState.ACTIVE:
            velocity.x = _leap_velocity.x
            if velocity.y >= 0.0 or _move_time_left <= 0.0:
                _move_state = MoveState.HANG
                _move_time_left = _scaled_tell(tell_picado)
                velocity = Vector2.ZERO
                _announce_attack(false)
                if is_instance_valid(_target):
                    _face_direction(_normalized_direction(_target.global_position.x - _body_global_x()))
                _hold_frame(&"fall", 0)
            return true
        MoveState.HANG:
            velocity = Vector2.ZERO
            if _move_time_left > 0.0:
                return true
            _move_state = MoveState.DIVE
            _move_time_left = 1.5
            # Cae a través del Player: si no, se queda de pie en su cabeza.
            _enable_roll_player_passthrough()
            _play_if_exists(&"fall")
            return true
        MoveState.DIVE:
            velocity = Vector2(0.0, dive_speed)
            _strike(Vector2(40.0, 52.0), Vector2(0.0, 42.0), damage_picado)
            if (is_on_floor() and _move_elapsed > 0.05) or _move_time_left <= 0.0:
                velocity = Vector2.ZERO
                _end_own_move()
                _play_if_exists(&"idle")
                GameAudio.for_actor(&"aterrizaje", self, 0.75, -6.0)
                _shake_camera(2.0, 0.2)
                _finish_move(MOVE_PICADO)
            return true
    return true


func _process_roll() -> bool:
    if _move_state == MoveState.TELL:
        velocity.x = 0.0
        if _move_time_left > 0.0:
            return true
        _move_state = MoveState.ACTIVE
        _move_time_left = _animation_duration(&"roll")
        _enable_roll_player_passthrough()
        sprite.play(&"roll")
        GameAudio.for_actor(&"rodar", self, 0.85, -10.0)

    if _move_time_left > 0.0:
        velocity.x = _move_direction * boss_roll_speed if _can_move_horizontally(_move_direction) else 0.0
        return true

    # Acaba a la espalda del Player: se gira y lanza el tajo de la contra.
    velocity.x = 0.0
    _end_own_move()
    _queue_attack(&"attack", MOVE_RODADA, tell_contra)
    return true


func _standing_on_target() -> bool:
    if not is_instance_valid(_target) or _roll_collision_exception_active:
        return false
    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        if collision.get_collider() == _target and collision.get_normal().y < -0.5:
            return true
    return false


func _release_passthrough_when_clear() -> void:
    if not _roll_collision_exception_active or _move != &"":
        return
    if not is_instance_valid(_target) or not (_target is PhysicsBody2D):
        _disable_roll_player_passthrough()
        return
    if _contact_area != null and _contact_area.overlaps_body(_target):
        return
    _disable_roll_player_passthrough()


## El Player de pie sobre su cabeza: lo llevaría encima como una plataforma.
func _target_on_head() -> bool:
    if not (_target is CharacterBody2D) or not (_target as CharacterBody2D).is_on_floor():
        return false
    if _roll_collision_exception_active:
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


func _start_roar() -> void:
    _roar_pending = false
    _stagger_accumulated = 0.0
    _cancel_attack()
    _reset_move_flow()
    _end_jump()
    _move = MOVE_RUGIDO
    _move_state = MoveState.ACTIVE
    _move_time_left = roar_time
    _move_elapsed = 0.0
    velocity.x = 0.0
    _restart_if_exists(defense_animation)
    _shake_camera(3.0, 0.4)


func _start_stagger() -> void:
    _stagger_accumulated = 0.0
    _cancel_attack()
    _reset_move_flow()
    _end_jump()
    _move = MOVE_ATURDIDO
    _move_state = MoveState.ACTIVE
    _move_time_left = stagger_time
    _move_elapsed = 0.0
    velocity.x = 0.0
    _restart_if_exists(_hurt_animation_name())
    UnderkingdomCombatFX.guard_break(self, sprite)
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -9.0)


func _start_guard() -> void:
    _guard_hit_count = 0
    _guard_window_left = 0.0
    _guard_cooldown_left = guard_cooldown
    _cancel_attack()
    _reset_move_flow()
    _move = MOVE_GUARDIA
    _move_state = MoveState.ACTIVE
    _move_time_left = guard_time
    _move_elapsed = 0.0
    velocity.x = 0.0
    if is_instance_valid(_target):
        _face_direction(_normalized_direction(_target.global_position.x - _body_global_x()))
    _restart_if_exists(defense_animation)
    GameAudio.for_actor(&"defensa", self, 0.82, -15.0)


## Golpe a la guardia: lo para y contraataca al momento.
func _block_with_guard() -> void:
    UnderkingdomCombatFX.block_spark(self, sprite)
    GameAudio.for_actor(&"bloqueo", self, 0.83, -10.0)
    _end_own_move()
    if is_instance_valid(_target):
        _face_direction(_normalized_direction(_target.global_position.x - _body_global_x()))
    _begin_attack(&"attack rapido", MOVE_GUARDIA, 0.0)


## Daña con una caja propia (Embestida, Picado). Un golpe por movimiento.
func _strike(size: Vector2, offset: Vector2, damage: float) -> void:
    if _attack_hitbox == null or _attack_shape == null:
        return
    _attack_shape.size = size
    _attack_hitbox.position = Vector2(_body_center_x() + offset.x * _facing_direction(), offset.y)
    for body in _attack_hitbox.get_overlapping_bodies():
        if body == self or not body.is_in_group(target_group):
            continue
        if UnderkingdomSafeZone.shelters(body):
            continue
        var body_id := body.get_instance_id()
        if _attack_hit_targets.has(body_id):
            continue
        if body.has_method("take_damage_from"):
            var result: Variant = body.call("take_damage_from", global_position, damage)
            if typeof(result) != TYPE_BOOL or bool(result):
                _attack_hit_targets.append(body_id)


func _shake_camera(strength: float, duration: float) -> void:
    var camera := get_viewport().get_camera_2d()
    if camera != null and camera.has_method("shake"):
        camera.call("shake", strength, duration)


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
    if _move == MOVE_GUARDIA:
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
    if _move == MOVE_GUARDIA:
        _block_with_guard()
        return true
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


## Cada animación de tajo del Player cuenta una vez. Desde la fase 2, varios
## seguidos lo hacen cubrirse (la Guardia), salvo en mitad de un movimiento.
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
    var busy := (
        _move != &""
        or _jump_state != JumpState.NONE
        or _attack_time_left > 0.0
        or not is_on_floor()
    )
    if not busy:
        _start_guard()


## Los golpes del Player no lo interrumpen: solo el aturdimiento y el parry.
func _resists_stun() -> bool:
    return true


func _can_block_incoming() -> bool:
    return false


func receive_parry(stun_time: float) -> void:
    # El Ultimate es ininterrumpible: el parry lo bloquea sin gastar guardia,
    # pero Capitán no queda aturdido.
    if _current_attack_animation == &"ultimate" and _attack_time_left > 0.0:
        return
    super.receive_parry(stun_time)
    _set_recovery(0.0)


func _cancel_attack() -> void:
    super._cancel_attack()
    sprite.speed_scale = 1.0


func _cancel_special_state_on_hit() -> void:
    _reset_move_flow()
    # Golpeado en el aire, sale despedido y cae donde le toque.
    _end_jump()


## No daña por contacto en su castigo, aturdido, rugiendo, cubierto ni
## rodando: la ventana para castigarlo tiene que ser segura.
func _can_deal_contact_damage() -> bool:
    if not super._can_deal_contact_damage():
        return false
    if _recovery_left > 0.0:
        return false
    return _move not in [MOVE_RUGIDO, MOVE_ATURDIDO, MOVE_GUARDIA, MOVE_RODADA]


# --- Aviso visual ------------------------------------------------------------

## Destello al empezar el aviso de un ataque: estrella sobre la cabeza, sprite
## encendido en blanco un instante y sonido. Rojo en el Ultimate.
func _announce_attack(unparryable: bool) -> void:
    if not glint_enabled:
        return
    _tell_flash_left = tell_flash_time
    _tell_time = 0.0
    var at := global_position + Vector2(
        _body_center_x() + glint_offset.x * _facing_direction(),
        glint_offset.y
    )
    UnderkingdomCombatFX.attack_glint(self, at, glint_ultimate_color if unparryable else glint_color)
    GameAudio.for_actor(&"jefe_aviso", self, 0.8 if unparryable else 1.0, glint_volume_db)


func _update_tint(delta: float) -> void:
    var color := Color.WHITE
    var pulse := false
    if _move == MOVE_GUARDIA:
        color = guard_color
    elif _move == MOVE_RUGIDO:
        color = ultimate_warning_color
        pulse = true
    elif _move != &"" and _move_state in [MoveState.TELL, MoveState.HANG]:
        color = tell_color
        pulse = true
    elif _current_attack_animation == &"ultimate" and _attack_time_left > 0.0:
        if sprite.frame < _active_frame_range_for_attack(&"ultimate").x:
            color = ultimate_warning_color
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
        # Empieza en el color (seno desde su pico) y oscila hacia el blanco.
        var amount := 0.5 + 0.5 * cos(_tell_time * tell_pulse_speed)
        tint = Color.WHITE.lerp(color, amount)
    # El fogonazo blanco del principio se funde con el parpadeo.
    sprite.modulate = tint.lerp(tell_flash_color, flash)


## Plataformas: el Capitán sube a donde está el Player, baja de una one-way o
## sigue la persecución normal si están al mismo nivel (lo llama _chase_target).
func _navigate_platforms(delta: float) -> bool:
    # En el aire (cayendo de una plataforma o tras un empujón) no decide nada:
    # conserva el impulso y espera a tocar suelo.
    if not is_on_floor():
        _play_air_animation()
        return true

    var offset_x := _target.global_position.x - _body_global_x()
    # El Player y el Capitán tienen el origen a la misma altura sobre los pies,
    # así que la diferencia de origen es el desnivel entre los dos.
    var rise := global_position.y - _target.global_position.y
    var target_above := rise > platform_min_rise and _is_target_settled()
    var wants_down := false

    if not target_above and _is_on_one_way_platform():
        if -rise > platform_min_rise:
            wants_down = true
        elif absf(rise) <= platform_min_rise:
            # Mismo nivel pero en otra plataforma: el borde no lo deja seguir.
            var stop_distance := maxf(attack_range + attack_stop_margin, minimum_player_distance)
            wants_down = (
                absf(offset_x) > stop_distance
                and not _can_move_horizontally(_normalized_direction(offset_x))
            )

    if not target_above and not wants_down:
        _off_level_time = 0.0
        return false

    _off_level_time += delta
    var reaction := jump_reaction_time * _phase_cooldown_multiplier()
    _face_direction(_normalized_direction(offset_x))

    if wants_down:
        if _off_level_time >= reaction:
            _start_drop_through()
        else:
            _hold_position(delta)
        return true

    # Player arriba: no lanza tajos al aire; se acerca y salta.
    if (
        rise <= jump_max_rise
        and _off_level_time >= reaction
        and _jump_cooldown_left <= 0.0
        and _try_start_jump()
    ):
        return true

    if absf(offset_x) > jump_approach_distance and _can_move_horizontally(_normalized_direction(offset_x)):
        ai_state = AIState.CHASE
        velocity.x = _normalized_direction(offset_x) * chase_speed
        _play_movement_animation()
    else:
        _hold_position(delta)
    return true


func _hold_position(delta: float) -> void:
    ai_state = AIState.HOLD
    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
    _play_if_exists(&"idle")


## De pie sobre algo o colgado de una escalera: no está en mitad de un salto.
func _is_target_settled() -> bool:
    if _target is CharacterBody2D and (_target as CharacterBody2D).is_on_floor():
        return true
    return _target.has_method(&"is_climbing") and bool(_target.call(&"is_climbing"))


func _is_on_one_way_platform() -> bool:
    if not is_on_floor():
        return false
    var solid_mask := collision_mask & ~(1 << (one_way_collision_layer - 1))
    var feet := Vector2(_body_global_x(), global_position.y + _collision_foot_y())
    for side: float in [-8.0, 0.0, 8.0]:
        if _ray_hit(feet + Vector2(side, -2.0), 8.0, solid_mask).size() > 0:
            return false
    return true


func _ray_hit(from: Vector2, depth: float, mask: int) -> Dictionary:
    var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, depth))
    query.collision_mask = mask
    query.collide_with_areas = false
    var exclude: Array[RID] = [get_rid()]
    if _target is CollisionObject2D:
        exclude.append((_target as CollisionObject2D).get_rid())
    query.exclude = exclude
    return get_world_2d().direct_space_state.intersect_ray(query)


## Altura del suelo bajo un punto, probando también a los lados por si está
## justo en un borde. NAN si no hay nada en depth píxeles.
func _surface_y_below(from: Vector2, depth: float) -> float:
    for side: float in [0.0, -8.0, 8.0]:
        var hit := _ray_hit(from + Vector2(side, 0.0), depth, collision_mask)
        if hit.size() > 0:
            return (hit.position as Vector2).y
    return NAN


func _start_drop_through() -> void:
    set_collision_mask_value(one_way_collision_layer, false)
    _drop_through_left = drop_through_time
    _off_level_time = 0.0
    velocity.y = maxf(velocity.y, drop_down_speed)
    _play_air_animation()


func _try_start_jump() -> bool:
    var target_body := _target as CharacterBody2D
    var on_floor := target_body != null and target_body.is_on_floor()
    var planned := _plan_platform_jump() if on_floor else _plan_slash_jump()
    if not planned:
        return false

    _jump_state = JumpState.WINDUP
    _jump_windup_left = jump_windup_time * _phase_cooldown_multiplier()
    _off_level_time = 0.0
    velocity.x = 0.0
    ai_state = AIState.HOLD
    # Aviso: se agacha (primer cuadro del roll) antes de despegar.
    if sprite.sprite_frames.has_animation(&"roll"):
        sprite.animation = &"roll"
        sprite.frame = 0
        sprite.pause()
    return true


## Busca dónde caer junto al Player sobre su plataforma y si el arco está libre.
func _plan_platform_jump() -> bool:
    var target_x := _target.global_position.x
    var surface_y := _surface_y_below(_target.global_position, 96.0)
    if is_nan(surface_y):
        return false

    var feet_offset := _collision_foot_y()
    var start := global_position
    var height := (start.y + feet_offset) - surface_y + jump_clearance
    if height <= jump_clearance:
        return false
    var launch_speed := sqrt(2.0 * gravity * height)
    var air_time := launch_speed / gravity + sqrt(2.0 * jump_clearance / gravity)

    var side := _normalized_direction(target_x - _body_global_x())
    for landing_x: float in [
        target_x - side * jump_landing_gap,
        target_x - side * jump_landing_gap * 0.5,
        target_x,
        target_x + side * jump_landing_gap,
    ]:
        var landing_feet := Vector2(landing_x, surface_y - 8.0)
        var landing_surface := _surface_y_below(landing_feet, 16.0)
        if is_nan(landing_surface) or absf(landing_surface - surface_y) > 2.0:
            continue
        var horizontal_speed := (landing_x - _body_global_x()) / air_time
        if absf(horizontal_speed) > jump_max_horizontal_speed:
            continue
        var jump_velocity := Vector2(horizontal_speed, -launch_speed)
        # El último tramo es el propio aterrizaje: no se comprueba.
        if not _jump_path_clear(start, jump_velocity, air_time * 0.92):
            continue
        _jump_kind = JumpKind.PLATFORM
        _jump_velocity = jump_velocity
        return true
    return false


## Player colgado de una escalera: sube hasta su altura, a distancia de tajo.
func _plan_slash_jump() -> bool:
    var height := global_position.y - _target.global_position.y + 4.0
    if height <= 0.0:
        return false
    var launch_speed := sqrt(2.0 * gravity * height)
    var rise_time := launch_speed / gravity

    var side := _normalized_direction(_target.global_position.x - _body_global_x())
    var reach := _hitbox_offset_for_attack(&"attack").x
    var apex_x := _target.global_position.x - side * reach
    var horizontal_speed := clampf(
        (apex_x - _body_global_x()) / rise_time,
        -jump_max_horizontal_speed,
        jump_max_horizontal_speed
    )
    var jump_velocity := Vector2(horizontal_speed, -launch_speed)
    if not _jump_path_clear(global_position, jump_velocity, rise_time):
        return false
    _jump_kind = JumpKind.SLASH
    _jump_velocity = jump_velocity
    return true


## Recorre el arco en tramos con test_move. Las one-way no frenan al subir.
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


func _process_jump(delta: float) -> bool:
    if _jump_state == JumpState.WINDUP:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.0 * delta)
        _jump_windup_left -= delta
        if _jump_windup_left > 0.0:
            return true
        if not is_on_floor():
            _end_jump()
            return false
        _jump_state = JumpState.AIRBORNE
        _jump_air_time = 0.0
        velocity = _jump_velocity
        _face_direction(signf(_jump_velocity.x))
        _play_air_animation()
        return true

    _jump_air_time += delta
    if _jump_air_time > 0.05 and is_on_floor():
        _land()
        return false

    velocity.x = _jump_velocity.x
    _play_air_animation()
    _try_air_slash()
    return true


## Tajo aéreo (la animación attack ya es el ataque en el aire del sprite). En
## el salto vertical siempre; al subir a una plataforma, desde la fase 2 y solo
## si ya va a caer encima de ella, para no quedarse corto.
func _try_air_slash() -> void:
    if not attacks_enabled or _attack_cooldown_left > 0.0 or velocity.y < -80.0:
        return
    if not is_instance_valid(_target):
        return
    if _jump_kind == JumpKind.PLATFORM:
        if boss_phase < 2:
            return
        var feet := Vector2(_body_global_x(), global_position.y + _collision_foot_y())
        if is_nan(_surface_y_below(feet, jump_clearance + 12.0)):
            return

    _face_direction(_normalized_direction(_target.global_position.x - _body_global_x()))
    if not _target_in_attack_reach(&"attack"):
        return

    _end_jump()
    _begin_attack(&"attack", MOVE_TAJO, tell_contra)


func _target_in_attack_reach(animation_name: StringName) -> bool:
    var shape := RectangleShape2D.new()
    shape.size = _hitbox_size_for_attack(animation_name)
    var offset := _hitbox_offset_for_attack(animation_name)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(
        0.0,
        global_position + Vector2(_body_center_x() + offset.x * _facing_direction(), offset.y)
    )
    query.collision_mask = _attack_hitbox.collision_mask
    query.exclude = [get_rid()]
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
        if hit.collider == _target:
            return true
    return false


func _land() -> void:
    _end_jump()
    velocity.x = 0.0
    _jump_cooldown_left = jump_cooldown
    # Cae junto al Player: ataca enseguida, pero dejando ver el aterrizaje.
    _attack_cooldown_left = minf(_attack_cooldown_left, landing_attack_delay)
    _play_if_exists(&"idle")


func _end_jump() -> void:
    _jump_state = JumpState.NONE
    _jump_windup_left = 0.0


func _play_air_animation() -> bool:
    var animation_name: StringName = &"jump" if velocity.y < 0.0 else &"fall"
    if not sprite.sprite_frames.has_animation(animation_name):
        return false
    _play_if_exists(animation_name)
    return true


func _is_special_invulnerable() -> bool:
    # Rugido de cambio de fase.
    if _move == MOVE_RUGIDO:
        return true

    # El Ultimate solo es invulnerable mientras avisa, no en todo el barrido.
    if _current_attack_animation == &"ultimate" and _attack_time_left > 0.0:
        return sprite.frame < _active_frame_range_for_attack(&"ultimate").x

    # La rodada protege durante la parte activa inicial, igual que la del Player.
    if _move == MOVE_RODADA and _move_state == MoveState.ACTIVE:
        var total := maxf(_animation_duration(&"roll"), 0.01)
        return total - _move_time_left <= total * roll_invulnerability_ratio

    return false


func _enable_roll_player_passthrough() -> void:
    _disable_roll_player_passthrough()
    if not is_instance_valid(_target) or not (_target is PhysicsBody2D):
        return

    var player_body := _target as PhysicsBody2D
    add_collision_exception_with(player_body)
    player_body.add_collision_exception_with(self)
    _roll_collision_exception_active = true


func _disable_roll_player_passthrough() -> void:
    if not _roll_collision_exception_active:
        return
    if is_instance_valid(_target) and _target is PhysicsBody2D:
        var player_body := _target as PhysicsBody2D
        remove_collision_exception_with(player_body)
        player_body.remove_collision_exception_with(self)
    _roll_collision_exception_active = false


func _on_enemy_death_finished() -> void:
    if not counts_as_world1_boss:
        return
    GameManager.mark_world1_boss_defeated()
    _spawn_boss_key()


func _spawn_boss_key() -> void:
    if _key_spawned or GameManager.world1_boss_key_collected:
        return
    if not is_inside_tree() or get_parent() == null:
        return

    # En Mundo 1 la llave funcional ya está colocada en la posición elegida
    # por el diseñador, oculta hasta derrotar a Capitán. Activarla es más
    # fiable que crearla durante el mismo frame en que el boss va a eliminarse.
    var preplaced_key := get_tree().get_first_node_in_group(&"world1_boss_key")
    if is_instance_valid(preplaced_key):
        _key_spawned = true
        if preplaced_key.has_method("activate_pickup"):
            preplaced_key.call("activate_pickup")
        return

    # Fallback reutilizable si el boss se usa en una escena sin llave previa.
    _key_spawned = true
    var key := BOSS_KEY_SCENE.instantiate() as Area2D
    get_parent().add_child(key)

    var key_spawn := get_tree().get_first_node_in_group(&"world1_boss_key_spawn") as Node2D
    if is_instance_valid(key_spawn):
        key.global_position = key_spawn.global_position
    else:
        key.global_position = global_position + Vector2(0.0, -34.0)

    if key.has_method("activate_pickup"):
        key.call_deferred("activate_pickup")
