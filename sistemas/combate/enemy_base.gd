extends CharacterBody2D
class_name UnderkingdomEnemyBase

## Base reutilizable para enemigos terrestres o flotantes.
## P1: patrulla, detección, persecución, pérdida de aggro y regreso.
## P2: ataque ofensivo reutilizable, daño al Player y defensa opcional.
## P77: visión (delante, sin muros), olvido y búsqueda antes de volver.

signal health_changed(current_health: float, max_health: float)
signal damaged(amount: float)
signal died
signal death_finished
signal aggro_changed(active: bool)
## P77: empieza (true) o acaba (false) la búsqueda tras perder al Player.
signal search_changed(active: bool)
signal attack_started(animation_name: StringName, damage: float)
signal blocked
signal guard_broken

enum AIState {
    PATROL,
    CHASE,
    HOLD,
    RETURN,
    ATTACK,
    DEFEND,
    SEARCH,
}

## Segundos sin ver al Player que aguanta persiguiéndolo antes de pasar a
## buscarlo: evita que salte de un estado a otro por un instante tapado.
const SIGHT_GRACE_TIME: float = 0.35
## Máscara de lo que tapa la vista: el terreno sólido (las one-way, capa 2, no).
const SIGHT_BLOCK_MASK: int = 1

@export_category("Vida")
@export_range(0.25, 100.0, 0.25) var max_health: float = 3.0
@export_range(0.0, 2.0, 0.05) var invulnerability_time: float = 0.18

@export_category("Aguante")
## Los golpes recibidos mientras ataca quitan vida, pero no lo interrumpen.
@export var attack_ignores_hits: bool = false
## Tras aturdirse, segundos en los que los golpes no vuelven a aturdirlo ni
## empujarlo, para que machacar no lo deje sin atacar. 0 = siempre se aturde.
@export_range(0.0, 10.0, 0.05) var stun_immunity_time: float = 0.0

@export_category("Física")
@export var use_gravity: bool = true
@export_range(100.0, 5000.0, 50.0) var gravity: float = 1500.0
@export_range(100.0, 3000.0, 50.0) var max_fall_speed: float = 1000.0
@export_range(0.0, 1000.0, 10.0) var knockback_horizontal: float = 180.0
@export_range(-800.0, 0.0, 10.0) var knockback_vertical: float = -120.0
@export_range(0.0, 5000.0, 50.0) var horizontal_deceleration: float = 900.0

@export_category("IA base")
@export var ai_enabled: bool = true
@export var target_group: StringName = &"player"
@export var patrol_enabled: bool = true
@export_range(0.0, 1000.0, 5.0) var patrol_distance: float = 70.0
@export_range(0.0, 500.0, 5.0) var patrol_speed: float = 35.0
@export_range(0.0, 800.0, 5.0) var chase_speed: float = 70.0
@export_range(0.0, 1200.0, 5.0) var detection_range: float = 200.0
@export_range(0.0, 1200.0, 5.0) var detection_vertical_range: float = 100.0
@export_range(0.0, 1800.0, 5.0) var lose_aggro_range: float = 300.0
@export_range(0.0, 1800.0, 5.0) var lose_aggro_vertical_range: float = 160.0
@export_range(0.0, 500.0, 1.0) var attack_range: float = 34.0
@export_range(0.0, 100.0, 1.0) var attack_stop_margin: float = 6.0
@export_range(0.0, 100.0, 1.0) var minimum_player_distance: float = 28.0
@export_range(0.0, 300.0, 5.0) var separation_speed: float = 80.0
@export var return_to_origin: bool = true
@export_range(0.0, 100.0, 1.0) var return_tolerance: float = 5.0

@export_category("IA - Visión")
## P77. Sin esto el enemigo detecta y persigue solo por distancia, como antes.
## Los jefes (grupo boss) no la usan: sus salas ya los encierran con el Player.
@export var use_vision: bool = true
## La vista no atraviesa suelo ni paredes.
@export var require_line_of_sight: bool = true
## Solo ve hacia donde mira; a la espalda solo lo oye a hearing_range
## (distancia horizontal).
@export var vision_only_forward: bool = true
@export_range(0.0, 300.0, 1.0) var hearing_range: float = 48.0
## Segundos que camina hacia donde vio al Player por última vez.
@export_range(0.0, 10.0, 0.05) var lose_sight_time: float = 2.5
## Segundos que se queda mirando allí (se gira una vez) antes de volver.
@export_range(0.0, 10.0, 0.05) var search_time: float = 1.2
## "!" sobre la cabeza al verte y "?" mientras te busca.
@export var show_alert_marks: bool = true
## Un enemigo de suelo no salta ni se baja de un borde: si el Player está en
## otro nivel (trepando una escalera o de pie en otro piso) no puede llegar a
## él, así que lo ignora y sigue patrullando. Los voladores no lo usan.
@export var ignore_other_levels: bool = true
## Diferencia de altura entre sus pies y los del Player (px) a partir de la que
## cuenta como otro nivel. 20 deja en el mismo nivel un escalón de una pieza.
@export_range(4.0, 200.0, 1.0) var max_level_difference: float = 20.0

@export_category("Ataque")
@export var attacks_enabled: bool = true
@export var attack_animation: StringName = &"attack"
@export_range(0.05, 20.0, 0.05) var attack_damage: float = 0.50
@export_range(0.1, 10.0, 0.05) var attack_cooldown: float = 1.10
@export_range(-1, 120, 1) var attack_active_start_frame: int = -1
@export_range(-1, 120, 1) var attack_active_end_frame: int = -1
@export var attack_hitbox_size: Vector2 = Vector2(48.0, 36.0)
@export var attack_hitbox_offset: Vector2 = Vector2(30.0, 12.0)
## P77: tiempo mínimo entre que empieza el ataque y su primer cuadro de daño.
## Si la animación avisa menos, se queda quieto en su primer cuadro lo que
## falte. Por debajo de ~0.25 s un golpe no se puede leer. 0 = sin mínimo.
## Los jefes (grupo boss) no lo usan.
@export_range(0.0, 1.0, 0.05) var min_attack_windup: float = 0.3
## P77: tras el "!" se queda mirando este tiempo antes de moverse o atacar,
## para que aparecer a su lado no sea un golpe seguro.
@export_range(0.0, 2.0, 0.05) var reaction_time: float = 0.4
## P77: persiguiendo, lo que tarda en darse la vuelta si el Player pasa a su
## espalda (rodando o saltando por encima). Mientras, se queda quieto y no
## ataca. 0 = se gira al instante. Los jefes no lo usan.
@export_range(0.0, 1.0, 0.05) var turn_delay: float = 0.25
## Varias ventanas de golpe dentro de una misma animación de ataque
## (por ejemplo dos hachazos). Vacío = una sola ventana (attack_active_*).
@export var attack_hit_windows: Array[Vector2i] = []

@export_category("Contacto")
## Daño al tocarlo sin que esté atacando. 0 = tocarlo no hace nada.
@export_range(0.0, 5.0, 0.25) var contact_damage: float = 0.25
## Segundos entre dos daños de contacto de este enemigo: el empuje puede no
## bastar contra una pared y la invulnerabilidad del Player dura menos.
@export_range(0.1, 10.0, 0.05) var contact_cooldown: float = 0.90
## Lo que la zona de contacto sobresale del cuerpo. Hace falta: los cuerpos
## chocan, así que nunca llegan a solaparse.
@export_range(0.0, 16.0, 1.0) var contact_margin: float = 2.0

@export_category("Defensa")
@export var defense_enabled: bool = false
@export var defense_animation: StringName = &"defense"
@export_range(0.0, 1.0, 0.05) var defense_chance: float = 0.25
@export_range(0.0, 1.0, 0.05) var defense_damage_reduction: float = 1.0
@export_range(0.1, 3.0, 0.05) var defense_duration: float = 0.45
@export_range(0.1, 10.0, 0.05) var defense_cooldown: float = 2.5
@export_range(1, 10, 1) var defense_max_hits: int = 3
@export_range(0.1, 3.0, 0.05) var guard_break_stun_time: float = 0.65
@export_range(0.1, 10.0, 0.05) var guard_break_recovery: float = 2.0

@export_category("IA - Vuelo")
## Solo para enemigos sin gravedad: al perseguir también se acercan en
## vertical; sin aggro vuelven a la altura donde aparecieron.
@export var fly_toward_target: bool = false
## Altura objetivo respecto al origen del Player (positivo = más abajo).
@export var fly_target_offset_y: float = 30.0

@export_category("IA - Seguridad de movimiento")
@export var avoid_ledges: bool = true
@export_range(2.0, 80.0, 1.0) var ledge_check_forward: float = 14.0
@export_range(4.0, 100.0, 1.0) var ledge_check_depth: float = 24.0

@export_category("Orientación")
@export var sprite_faces_right: bool = true
## Para escenas cuyo dibujo no está centrado en el nodo: al darse vuelta el
## sprite se refleja alrededor del centro de la colisión (el cuerpo), y las
## distancias, el ataque y el borde se miden desde ahí.
@export var mirror_sprite_on_flip: bool = false
@export_range(-1.0, 1.0, 2.0) var initial_patrol_direction: float = 1.0

@export_category("Barra de vida")
## Barra pequeña sobre la cabeza. Los jefes con BossHealthBar no la llevan.
@export var show_health_bar: bool = true
## Ajuste fino de la altura de la barra (negativo = más arriba).
@export var health_bar_offset_y: float = 0.0

@export_category("Botín")
## Monedas que suelta al morir: saltan de su cuerpo y van solas al Player
## (P80, sección 11). Los jefes (grupo "boss") no sueltan: tienen su botín.
@export_range(0, 20, 1) var coin_drop_count: int = 1

@export_category("Prueba")
@export var remove_on_death: bool = true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_collision: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D

var current_health: float
var dead: bool = false
var ai_state: AIState = AIState.PATROL

var _invulnerability_left: float = 0.0
var _hurt_time_left: float = 0.0
var _stun_immunity_left: float = 0.0
var _spawn_global_position: Vector2
var _patrol_direction: float = 1.0
## Vuelve a su origen solo tras perseguir o buscar al Player. Si la vuelta
## valiera también en la patrulla, la vuelta (a 5 px) y la patrulla (a 40-70 px)
## lo giraban en cada cuadro y temblaba en el sitio.
var _returning_home: bool = false
var _has_aggro: bool = false
var _target: Node2D = null
var _last_seen_position: Vector2 = Vector2.ZERO
var _sight_lost_time: float = 0.0
var _searching: bool = false
var _search_walk_left: float = 0.0
var _search_look_left: float = 0.0
var _target_on_other_level: bool = false

var _attack_time_left: float = 0.0
var _attack_total_time: float = 0.0
var _attack_cooldown_left: float = 0.0
var _current_attack_animation: StringName = &""
var _current_attack_damage: float = 0.0
var _attack_hit_targets: Array[int] = []
var _attack_hitbox: Area2D = null
var _attack_shape: RectangleShape2D = null

var _contact_area: Area2D = null
var _contact_cooldown_left: float = 0.0

var _defense_time_left: float = 0.0
var _defense_cooldown_left: float = 0.0
var _defense_hits_remaining: int = 3
var _attack_window_index: int = -1
var _attack_hold_left: float = 0.0
var _attack_hold_total: float = 0.0
var _reaction_left: float = 0.0
var _turn_wait_left: float = 0.0
var _sprite_base_x: float = 0.0
var _audio_attack_window := -1
var _audio_encounter_on: bool = false


## Las puertas y barreras de las zonas seguras (P81) van en una capa que solo
## chocan los enemigos: se añade aquí, antes de que nadie guarde la máscara
## (encounter_visibility.gd la guarda en su _ready).
func _enter_tree() -> void:
    set_collision_mask_value(UnderkingdomSafeZone.ENEMY_BARRIER_LAYER, true)


func _ready() -> void:
    _sprite_base_x = sprite.position.x
    damaged.connect(_on_audio_damaged)
    died.connect(_on_audio_died)
    aggro_changed.connect(_on_audio_aggro)
    search_changed.connect(_on_audio_search)
    if has_signal(&"phase_changed"):
        connect(&"phase_changed", _on_audio_phase)
    add_to_group("enemy")
    add_to_group("damageable")
    current_health = max_health
    _spawn_global_position = global_position
    _patrol_direction = _normalized_direction(initial_patrol_direction)
    _find_target()
    _ensure_attack_hitbox()
    _ensure_contact_area()
    _defense_hits_remaining = defense_max_hits
    _face_direction(_patrol_direction)
    _play_if_exists(&"idle")
    _ensure_health_bar()
    _ensure_alert_mark()


func _on_audio_damaged(_amount: float) -> void:
    if current_health > 0.0:
        GameAudio.enemy_event("dano", self)


func _on_audio_died() -> void:
    GameAudio.enemy_event("muerte", self)
    GameAudio.encounter_finished(self)


func _on_audio_phase(phase: int) -> void:
    if current_health > 0.0 and phase in [1, 2, 3]:
        GameAudio.for_actor(StringName("jefe_fase_%d" % phase), self, 1.0, -7.0)


func _is_audio_encounter_enemy() -> bool:
    var current := get_tree().current_scene
    var historical_boss := current != null and "/historicos/" in current.scene_file_path and is_in_group("boss")
    return historical_boss or scene_file_path.get_file() == "carcelero.tscn"


## La música de pelea sigue mientras busca al Player (P77): solo se apaga
## cuando se rinde, para no cortarla y reempezarla cada vez que lo pierde.
func _on_audio_aggro(active: bool) -> void:
    if not _is_audio_encounter_enemy():
        return
    if active and not dead:
        if not _audio_encounter_on:
            _audio_encounter_on = true
            GameAudio.encounter_started(self, "jefe")
            _on_audio_phase(1)
    elif not _searching:
        _end_audio_encounter()


func _on_audio_search(active: bool) -> void:
    if not active and not _has_aggro and _is_audio_encounter_enemy():
        _end_audio_encounter()


func _end_audio_encounter() -> void:
    _audio_encounter_on = false
    GameAudio.encounter_finished(self)


func _physics_process(delta: float) -> void:
    if dead:
        return

    _update_damage_timers(delta)
    _update_combat_timers(delta)
    _update_contact_damage()
    _apply_gravity(delta)

    # Recibir daño siempre tiene prioridad sobre IA y ataque.
    if _hurt_time_left > 0.0:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
        move_and_slide()
        return

    # Estado especial opcional para subclases (por ejemplo, roll de un boss).
    if _process_special_state(delta):
        move_and_slide()
        return

    if _defense_time_left > 0.0:
        ai_state = AIState.DEFEND
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 1.5 * delta)
        _play_if_exists(defense_animation)
        move_and_slide()
        return

    if _attack_time_left > 0.0:
        ai_state = AIState.ATTACK
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 1.6 * delta)
        if _attack_hold_left > 0.0:
            # Aviso: quieto en el primer cuadro del ataque, sin hacer daño.
            _attack_hold_left = maxf(_attack_hold_left - delta, 0.0)
            if not use_gravity:
                velocity.y = 0.0
            if _attack_hold_left <= 0.0:
                sprite.play()
            move_and_slide()
            return
        _update_attack_damage_window()
        move_and_slide()
        return

    if ai_enabled:
        _update_ai(delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
        _play_if_exists(&"idle")

    move_and_slide()


func _ensure_health_bar() -> void:
    if not show_health_bar or has_node("BossHealthBar") or has_node("BarraVida"):
        return
    var bar := UnderkingdomEnemyHealthBar.new()
    bar.name = "BarraVida"
    var center_x := body_collision.position.x if body_collision != null else 0.0
    bar.position = Vector2(roundf(center_x), roundf(_sprite_top_y() - 7.0 + health_bar_offset_y))
    add_child(bar)


## El "!" y el "?" van justo encima de la barra de vida. La marca decide al
## avisar si se ve (los jefes entran en el grupo boss después de este _ready).
func _ensure_alert_mark() -> void:
    if not use_vision or has_node("MarcaAlerta"):
        return
    var mark := UnderkingdomEnemyAlertMark.new()
    mark.name = "MarcaAlerta"
    var center_x := body_collision.position.x if body_collision != null else 0.0
    mark.position = Vector2(roundf(center_x), roundf(_sprite_top_y() - 10.0 + health_bar_offset_y))
    add_child(mark)


## Borde superior del dibujo (cuadro 0 de idle), relativo al enemigo.
func _sprite_top_y() -> float:
    var anim: StringName = &"idle" if sprite.sprite_frames.has_animation(&"idle") else sprite.animation
    var tex := sprite.sprite_frames.get_frame_texture(anim, 0)
    if tex == null:
        return -_collision_foot_y()
    var used := tex.get_image().get_used_rect()
    var top := float(used.position.y) - (tex.get_size().y * 0.5 if sprite.centered else 0.0)
    return sprite.position.y + (top + sprite.offset.y) * sprite.scale.y


func _update_damage_timers(delta: float) -> void:
    if _invulnerability_left > 0.0:
        _invulnerability_left = maxf(_invulnerability_left - delta, 0.0)

    if _hurt_time_left > 0.0:
        _hurt_time_left = maxf(_hurt_time_left - delta, 0.0)

    if _stun_immunity_left > 0.0:
        _stun_immunity_left = maxf(_stun_immunity_left - delta, 0.0)


func _update_combat_timers(delta: float) -> void:
    if _attack_cooldown_left > 0.0:
        _attack_cooldown_left = maxf(_attack_cooldown_left - delta, 0.0)

    if _contact_cooldown_left > 0.0:
        _contact_cooldown_left = maxf(_contact_cooldown_left - delta, 0.0)

    if _reaction_left > 0.0:
        _reaction_left = maxf(_reaction_left - delta, 0.0)

    if _defense_cooldown_left > 0.0:
        _defense_cooldown_left = maxf(_defense_cooldown_left - delta, 0.0)

    if _defense_time_left > 0.0:
        _defense_time_left = maxf(_defense_time_left - delta, 0.0)
        if _defense_time_left <= 0.0:
            _play_if_exists(&"idle")

    if _attack_time_left > 0.0:
        _attack_time_left = maxf(_attack_time_left - delta, 0.0)
        if _attack_time_left <= 0.0:
            var finished_animation := _current_attack_animation
            _attack_hit_targets.clear()
            _current_attack_animation = &""
            _current_attack_damage = 0.0
            _attack_cooldown_left = maxf(
                _attack_cooldown_left,
                _cooldown_for_attack(finished_animation)
            )
            _on_enemy_attack_finished(finished_animation)
            _play_if_exists(&"idle")


func _apply_gravity(delta: float) -> void:
    if use_gravity and not is_on_floor():
        velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _update_ai(delta: float) -> void:
    if fly_toward_target and not use_gravity:
        var wanted_y := _spawn_global_position.y
        if _has_aggro and is_instance_valid(_target):
            wanted_y = _target.global_position.y + fly_target_offset_y
        elif _searching:
            wanted_y = _last_seen_position.y + fly_target_offset_y
        velocity.y = clampf((wanted_y - global_position.y) * 4.0, -chase_speed, chase_speed)

    if not is_instance_valid(_target):
        _find_target()

    _update_aggro()

    if _has_aggro and is_instance_valid(_target):
        _returning_home = return_to_origin
        _chase_target(delta)
        return

    if _searching:
        _returning_home = return_to_origin
        _search(delta)
        return

    if _returning_home:
        if absf(global_position.x - _spawn_global_position.x) > return_tolerance and _return_to_origin(delta):
            return
        _returning_home = false

    if patrol_enabled and patrol_distance > 0.0 and patrol_speed > 0.0:
        _patrol(delta)
        return

    ai_state = AIState.PATROL
    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
    _play_if_exists(&"idle")


func _find_target() -> void:
    _target = null
    if target_group == StringName():
        return

    var candidate := get_tree().get_first_node_in_group(target_group)
    if candidate is Node2D:
        _target = candidate as Node2D


func _update_aggro() -> void:
    if not is_instance_valid(_target):
        _set_aggro(false)
        _set_searching(false)
        return

    # En una zona segura (P81) no se le persigue ni se le busca: vuelve a su
    # patrulla.
    if UnderkingdomSafeZone.shelters(_target):
        _set_aggro(false)
        _set_searching(false)
        return

    var offset := _target.global_position - Vector2(_body_global_x(), global_position.y)
    var horizontal_distance := absf(offset.x)
    var vertical_distance := absf(offset.y)
    var horizontal_limit := maxf(lose_aggro_range, detection_range)
    var vertical_limit := maxf(lose_aggro_vertical_range, detection_vertical_range)
    var out_of_range := horizontal_distance > horizontal_limit or vertical_distance > vertical_limit

    if not _uses_vision():
        if _has_aggro:
            if out_of_range:
                _set_aggro(false)
        elif horizontal_distance <= detection_range and vertical_distance <= detection_vertical_range:
            _set_aggro(true)
        return

    # En otro nivel no puede alcanzarlo: deja de perseguirlo y vuelve a su
    # patrulla sin buscarlo, para que el Player pueda subir o pasar.
    _update_target_level()
    if _target_on_other_level:
        _set_aggro(false)
        _set_searching(false)
        return

    var sees := false
    if _has_aggro:
        # Persiguiendo ya lo tiene de frente: basta con que no lo tape un muro
        # dentro del radio de pérdida.
        sees = not out_of_range and _has_line_of_sight()
    else:
        sees = _can_detect_target(offset)

    if sees:
        _last_seen_position = _target.global_position
        _sight_lost_time = 0.0
        # Primero el aggro y luego acabar la búsqueda: así la música de pelea
        # y el "!" no ven un instante sin ninguno de los dos.
        _set_aggro(true)
        _set_searching(false)
        return

    if not _has_aggro:
        return

    _sight_lost_time += get_physics_process_delta_time()
    if out_of_range or _sight_lost_time >= SIGHT_GRACE_TIME:
        # Primero la búsqueda y luego soltar el aggro, por lo mismo.
        _start_search()
        _set_aggro(false)


func _set_aggro(active: bool) -> void:
    if _has_aggro == active:
        return
    _has_aggro = active
    _reaction_left = reaction_time if active and _uses_vision() else 0.0
    _turn_wait_left = turn_delay
    aggro_changed.emit(active)


func _set_searching(active: bool) -> void:
    if _searching == active:
        return
    _searching = active
    search_changed.emit(active)


func _update_target_level() -> void:
    if not ignore_other_levels or not use_gravity or not is_instance_valid(_target):
        _target_on_other_level = false
        return
    var climbing := _target.has_method(&"is_climbing") and bool(_target.call(&"is_climbing"))
    var grounded := _target is CharacterBody2D and (_target as CharacterBody2D).is_on_floor()
    # En el aire (un salto) se mantiene lo que había: saltar delante de él no
    # lo despista, y saltar desde otro piso no cuenta hasta aterrizar.
    if not climbing and not grounded:
        return
    var own_feet := global_position.y + _collision_foot_y()
    _target_on_other_level = absf(_target_feet_y() - own_feet) > max_level_difference


func _target_feet_y() -> float:
    var shape_node := _target.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node == null or shape_node.shape == null:
        return _target.global_position.y
    return shape_node.global_position.y + _shape_half_height(shape_node.shape)


func _uses_vision() -> bool:
    return use_vision and not is_in_group("boss")


## Detectarlo sin aggro: en rango, delante (o lo bastante cerca para oírlo) y
## sin terreno de por medio.
func _can_detect_target(offset: Vector2) -> bool:
    if absf(offset.x) > detection_range or absf(offset.y) > detection_vertical_range:
        return false
    # El oído mide solo en horizontal: los orígenes del Player y del enemigo
    # no están a la misma altura (el del Player queda unos 40 px más arriba).
    if vision_only_forward and absf(offset.x) > hearing_range:
        if offset.x * _facing_direction() < 0.0:
            return false
    return _has_line_of_sight()


func _has_line_of_sight() -> bool:
    if not require_line_of_sight or not is_instance_valid(_target):
        return true

    var from := global_position
    if body_collision != null:
        from = body_collision.global_position
    var to := _target.global_position
    var target_shape := _target.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if target_shape != null:
        to = target_shape.global_position

    var exclude: Array[RID] = [get_rid()]
    if _target is CollisionObject2D:
        exclude.append((_target as CollisionObject2D).get_rid())

    var space := get_world_2d().direct_space_state
    # Otros personajes (enemigos, NPC) no tapan la vista: se saltan.
    for i in 4:
        var query := PhysicsRayQueryParameters2D.create(from, to, SIGHT_BLOCK_MASK, exclude)
        query.collide_with_areas = false
        query.collide_with_bodies = true
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            return true
        if hit.get("collider") is CharacterBody2D:
            exclude.append(hit.get("rid") as RID)
            continue
        return false
    return true


func _start_search() -> void:
    if lose_sight_time <= 0.0 and search_time <= 0.0:
        _set_searching(false)
        return
    _set_searching(true)
    _sight_lost_time = 0.0
    _search_walk_left = lose_sight_time
    _search_look_left = search_time


## Va hacia donde lo vio por última vez, mira a un lado y a otro y se rinde:
## después _update_ai lo devuelve a su origen y a la patrulla.
func _search(delta: float) -> void:
    ai_state = AIState.SEARCH

    if _search_walk_left > 0.0:
        _search_walk_left = maxf(_search_walk_left - delta, 0.0)
        var offset_x := _last_seen_position.x - _body_global_x()
        if absf(offset_x) > return_tolerance + 4.0:
            var direction := _normalized_direction(offset_x)
            _face_direction(direction)
            if _can_move_horizontally(direction):
                velocity.x = direction * (patrol_speed + chase_speed) * 0.5
                _play_movement_animation()
                return
        # Llegó, o un muro o un borde no lo dejan seguir.
        _search_walk_left = 0.0

    velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
    _play_if_exists(&"idle")

    if _search_look_left > 0.0:
        var half := search_time * 0.5
        var before := _search_look_left
        _search_look_left = maxf(_search_look_left - delta, 0.0)
        if before > half and _search_look_left <= half:
            _face_direction(-_facing_direction())
        if _search_look_left > 0.0:
            return

    _set_searching(false)


## Un golpe lo pone en alerta aunque no viera al Player (por la espalda o desde
## lejos) y lo gira hacia él.
func _alert_from_hit(source_global_position: Vector2) -> void:
    if dead or not _uses_vision() or not is_instance_valid(_target):
        return
    if _target_on_other_level or UnderkingdomSafeZone.shelters(_target):
        return
    _last_seen_position = _target.global_position
    _sight_lost_time = 0.0
    if not _has_aggro:
        var toward := _target.global_position.x - _body_global_x()
        if source_global_position != Vector2.ZERO:
            toward = source_global_position.x - _body_global_x()
        _face_direction(_normalized_direction(toward))
        _set_aggro(true)
    _set_searching(false)


func _chase_target(delta: float) -> void:
    if not is_instance_valid(_target):
        _set_aggro(false)
        return

    var offset_x := _target.global_position.x - _body_global_x()
    var horizontal_distance := absf(offset_x)
    var direction := _normalized_direction(offset_x)
    # Justo encima o debajo no cambia de lado, para no girar sin parar.
    if absf(offset_x) < 4.0:
        direction = _facing_direction()
    if not _turn_toward(direction, delta):
        ai_state = AIState.HOLD
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.2 * delta)
        _play_if_exists(&"idle")
        return

    # Recién te ha visto ("!"): te mira un momento antes de moverse o atacar.
    if _reaction_left > 0.0:
        ai_state = AIState.HOLD
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.2 * delta)
        _play_if_exists(&"idle")
        return

    # Si por inercia o knockback el enemigo quedó demasiado encima del Player,
    # retrocede ligeramente en lugar de seguir empujándolo y quedarse pegado.
    if horizontal_distance < minimum_player_distance:
        ai_state = AIState.HOLD
        var retreat_direction := -direction
        if _can_move_horizontally(retreat_direction):
            velocity.x = retreat_direction * separation_speed
            _play_if_exists(&"idle")
            return
        # Acorralado (pared o borde detrás): ataca en vez de quedarse quieto
        # bloqueando el paso.
        velocity.x = 0.0
        if attacks_enabled and _attack_cooldown_left <= 0.0:
            _start_enemy_attack(_select_attack_animation())
        else:
            _play_if_exists(&"idle")
        return

    # Empezamos a frenar un poco antes del rango exacto. Esto evita que la
    # velocidad de persecución haga que el cuerpo físico termine presionando al
    # Player mientras prepara el ataque.
    var stop_distance := maxf(attack_range + attack_stop_margin, minimum_player_distance)
    if horizontal_distance <= stop_distance:
        ai_state = AIState.HOLD
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * 2.2 * delta)

        if attacks_enabled and _attack_cooldown_left <= 0.0:
            _start_enemy_attack(_select_attack_animation())
        else:
            _play_if_exists(&"idle")
        return

    ai_state = AIState.CHASE
    if _can_move_horizontally(direction):
        velocity.x = direction * chase_speed
        _play_movement_animation()
    else:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
        _play_if_exists(&"idle")


## Devuelve true si ya mira hacia direction. Si no, cuenta turn_delay y se
## gira al acabar; los jefes se giran al instante, como antes.
func _turn_toward(direction: float, delta: float) -> bool:
    var delay := 0.0 if is_in_group("boss") else turn_delay
    if is_equal_approx(_facing_direction(), direction) or delay <= 0.0:
        _face_direction(direction)
        _turn_wait_left = delay
        return true
    _turn_wait_left -= delta
    if _turn_wait_left > 0.0:
        return false
    _face_direction(direction)
    _turn_wait_left = delay
    return true


func _start_enemy_attack(animation_name: StringName) -> void:
    if dead or _attack_time_left > 0.0 or _defense_time_left > 0.0:
        return
    if not sprite.sprite_frames.has_animation(animation_name):
        return

    _current_attack_animation = animation_name
    _current_attack_damage = _damage_for_attack(animation_name)
    _attack_total_time = _animation_duration(animation_name)
    _attack_time_left = _attack_total_time
    _attack_hit_targets.clear()
    _attack_window_index = -1
    _audio_attack_window = -1
    _update_attack_hitbox_transform(animation_name)
    ai_state = AIState.ATTACK
    sprite.play(animation_name)

    _attack_hold_total = 0.0
    if min_attack_windup > 0.0 and not is_in_group("boss"):
        _attack_hold_total = maxf(min_attack_windup - _natural_attack_windup(animation_name), 0.0)
    _attack_hold_left = _attack_hold_total
    if _attack_hold_total > 0.0:
        sprite.pause()
        _attack_total_time += _attack_hold_total
        _attack_time_left = _attack_total_time

    attack_started.emit(animation_name, _current_attack_damage)


## Lo que la animación tarda en llegar a su primer cuadro de daño. Las
## subclases que golpean de otra forma (embestida, proyectil) lo redefinen.
func _natural_attack_windup(animation_name: StringName) -> float:
    if not sprite.sprite_frames.has_animation(animation_name):
        return 0.0
    var fps := sprite.sprite_frames.get_animation_speed(animation_name)
    if fps <= 0.0:
        return 0.0
    var first_frame := _active_frame_range_for_attack(animation_name).x
    if not attack_hit_windows.is_empty():
        first_frame = attack_hit_windows[0].x
    var windup := 0.0
    for frame_index in range(mini(first_frame, sprite.sprite_frames.get_frame_count(animation_name))):
        windup += sprite.sprite_frames.get_frame_duration(animation_name, frame_index) / fps
    return windup


func _update_attack_damage_window() -> void:
    if _attack_time_left <= 0.0 or _current_attack_animation == &"":
        return
    if sprite.animation != _current_attack_animation:
        return

    var audio_window := 0
    if attack_hit_windows.is_empty():
        var active_frames := _active_frame_range_for_attack(_current_attack_animation)
        if sprite.frame < active_frames.x or sprite.frame > active_frames.y:
            return
    else:
        var window := -1
        for i in attack_hit_windows.size():
            if sprite.frame >= attack_hit_windows[i].x and sprite.frame <= attack_hit_windows[i].y:
                window = i
                break
        if window < 0:
            return
        audio_window = window
        # Cada ventana es un golpe nuevo: el Player puede recibir los dos.
        if window != _attack_window_index:
            _attack_window_index = window
            _attack_hit_targets.clear()

    if _audio_attack_window != audio_window:
        _audio_attack_window = audio_window
        GameAudio.enemy_event("ataque", self)
    _update_attack_hitbox_transform(_current_attack_animation)

    for body in _attack_hitbox.get_overlapping_bodies():
        if body == self:
            continue
        if not body.is_in_group(target_group):
            continue
        # En una zona segura (P81) tampoco le alcanza un ataque ya empezado.
        if UnderkingdomSafeZone.shelters(body):
            continue

        var body_id := body.get_instance_id()
        if _attack_hit_targets.has(body_id):
            continue

        var accepted := false
        if body.has_method("take_damage_from"):
            var result: Variant = body.call(
                "take_damage_from",
                global_position,
                _current_attack_damage
            )
            accepted = bool(result) if typeof(result) == TYPE_BOOL else true
        elif body.has_method("take_damage"):
            var result: Variant = body.call("take_damage", _current_attack_damage)
            accepted = bool(result) if typeof(result) == TYPE_BOOL else true

        if accepted:
            _attack_hit_targets.append(body_id)


func _ensure_attack_hitbox() -> void:
    _attack_hitbox = get_node_or_null("AttackHitbox") as Area2D

    if _attack_hitbox == null:
        _attack_hitbox = Area2D.new()
        _attack_hitbox.name = "AttackHitbox"
        _attack_hitbox.collision_layer = 0
        _attack_hitbox.collision_mask = 1
        _attack_hitbox.monitoring = true
        _attack_hitbox.monitorable = false
        add_child(_attack_hitbox)

    var shape_node := _attack_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node == null:
        shape_node = CollisionShape2D.new()
        shape_node.name = "CollisionShape2D"
        _attack_hitbox.add_child(shape_node)

    _attack_shape = RectangleShape2D.new()
    _attack_shape.size = attack_hitbox_size
    shape_node.shape = _attack_shape
    _update_attack_hitbox_transform(attack_animation)


func _update_attack_hitbox_transform(animation_name: StringName) -> void:
    if _attack_hitbox == null or _attack_shape == null:
        return

    var profile_size := _hitbox_size_for_attack(animation_name)
    var profile_offset := _hitbox_offset_for_attack(animation_name)
    _attack_shape.size = profile_size
    _attack_hitbox.position = Vector2(
        _body_center_x() + profile_offset.x * _facing_direction(),
        profile_offset.y
    )


func _ensure_contact_area() -> void:
    if contact_damage <= 0.0 or body_collision == null or body_collision.shape == null:
        return

    var shape_node := CollisionShape2D.new()
    shape_node.name = "CollisionShape2D"
    shape_node.transform = body_collision.transform
    shape_node.shape = _grown_body_shape()

    _contact_area = Area2D.new()
    _contact_area.name = "ContactArea"
    _contact_area.collision_layer = 0
    _contact_area.collision_mask = 1
    _contact_area.monitorable = false
    _contact_area.add_child(shape_node)
    add_child(_contact_area)


func _grown_body_shape() -> Shape2D:
    var shape := body_collision.shape.duplicate() as Shape2D

    if shape is RectangleShape2D:
        (shape as RectangleShape2D).size += Vector2.ONE * contact_margin * 2.0
    elif shape is CapsuleShape2D:
        (shape as CapsuleShape2D).radius += contact_margin
        (shape as CapsuleShape2D).height += contact_margin * 2.0
    elif shape is CircleShape2D:
        (shape as CircleShape2D).radius += contact_margin

    return shape


func _update_contact_damage() -> void:
    if _contact_area == null or _contact_cooldown_left > 0.0 or not _can_deal_contact_damage():
        return

    if not is_instance_valid(_target):
        _find_target()
    if not is_instance_valid(_target) or not _target.has_method("take_contact_damage_from"):
        return
    if not _contact_area.overlaps_body(_target):
        return
    if UnderkingdomSafeZone.shelters(_target):
        return

    var accepted: Variant = _target.call(
        "take_contact_damage_from",
        Vector2(_body_global_x(), global_position.y),
        contact_damage
    )
    if accepted:
        _contact_cooldown_left = contact_cooldown


## Quieto por una cinemática no hace daño. Tampoco mientras ataca, porque la
## invulnerabilidad del contacto se tragaría el golpe, que quita más, ni
## aturdido, para que el paso adelante del tajo no castigue al que está ganando.
func _can_deal_contact_damage() -> bool:
    return ai_enabled and _attack_time_left <= 0.0 and _hurt_time_left <= 0.0


func _select_attack_animation() -> StringName:
    return attack_animation


func _damage_for_attack(_animation_name: StringName) -> float:
    return attack_damage


func _active_frame_range_for_attack(animation_name: StringName) -> Vector2i:
    var frame_count := sprite.sprite_frames.get_frame_count(animation_name)
    if frame_count <= 1:
        return Vector2i(0, 0)

    if attack_active_start_frame >= 0 and attack_active_end_frame >= attack_active_start_frame:
        return Vector2i(
            mini(attack_active_start_frame, frame_count - 1),
            mini(attack_active_end_frame, frame_count - 1)
        )

    # Ventana segura por defecto para assets nuevos.
    return Vector2i(
        int(floor((frame_count - 1) * 0.30)),
        int(ceil((frame_count - 1) * 0.72))
    )


func _hitbox_size_for_attack(_animation_name: StringName) -> Vector2:
    return attack_hitbox_size


func _hitbox_offset_for_attack(_animation_name: StringName) -> Vector2:
    return attack_hitbox_offset


func _cooldown_for_attack(_animation_name: StringName) -> float:
    return attack_cooldown


func _on_enemy_attack_finished(_animation_name: StringName) -> void:
    pass


func _process_special_state(_delta: float) -> bool:
    return false


func _cancel_special_state_on_hit() -> void:
    pass


## Devuelve false si ya llegó o un muro o un borde no lo dejan seguir: entonces
## _update_ai lo pasa a la patrulla.
func _return_to_origin(_delta: float) -> bool:
    var offset_x := _spawn_global_position.x - global_position.x
    if absf(offset_x) <= return_tolerance:
        return false

    var direction := _normalized_direction(offset_x)
    if not _can_move_horizontally(direction):
        return false

    ai_state = AIState.RETURN
    _face_direction(direction)
    velocity.x = direction * patrol_speed
    _play_movement_animation()
    return true


func _patrol(delta: float) -> void:
    ai_state = AIState.PATROL

    var left_limit := _spawn_global_position.x - patrol_distance
    var right_limit := _spawn_global_position.x + patrol_distance

    var outside_range := false
    if global_position.x <= left_limit:
        _patrol_direction = 1.0
        outside_range = true
    elif global_position.x >= right_limit:
        _patrol_direction = -1.0
        outside_range = true

    # Un muro o un borde lo giran, pero solo si por el otro lado puede andar:
    # encerrado (o fuera de su tramo y sin poder volver) se queda quieto en vez
    # de girarse en cada cuadro.
    var can_move := _can_move_horizontally(_patrol_direction)
    if not can_move and not outside_range and _can_move_horizontally(-_patrol_direction):
        _patrol_direction *= -1.0
        can_move = true

    _face_direction(_patrol_direction)

    if can_move:
        velocity.x = _patrol_direction * patrol_speed
        _play_movement_animation()
    else:
        velocity.x = move_toward(velocity.x, 0.0, horizontal_deceleration * delta)
        _play_if_exists(&"idle")


func _can_move_horizontally(direction: float) -> bool:
    if is_zero_approx(direction):
        return false

    if test_move(global_transform, Vector2(direction * 3.0, 0.0)):
        return false

    if use_gravity and avoid_ledges and is_on_floor():
        return _has_floor_ahead(direction)

    return true


func _has_floor_ahead(direction: float) -> bool:
    var foot_y := _collision_foot_y()
    var ray_from := Vector2(_body_global_x(), global_position.y) + Vector2(direction * ledge_check_forward, foot_y - 3.0)
    var ray_to := ray_from + Vector2(0.0, ledge_check_depth)

    var query := PhysicsRayQueryParameters2D.create(ray_from, ray_to)
    query.collision_mask = collision_mask
    query.collide_with_areas = false
    query.collide_with_bodies = true
    query.exclude = [get_rid()]

    return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _collision_foot_y() -> float:
    if body_collision == null or body_collision.shape == null:
        return 16.0

    return body_collision.position.y + _shape_half_height(body_collision.shape)


func _shape_half_height(shape: Shape2D) -> float:
    if shape is RectangleShape2D:
        return (shape as RectangleShape2D).size.y * 0.5
    if shape is CapsuleShape2D:
        return (shape as CapsuleShape2D).height * 0.5
    if shape is CircleShape2D:
        return (shape as CircleShape2D).radius
    return 16.0


func _normalized_direction(value: float) -> float:
    if value < 0.0:
        return -1.0
    return 1.0


func _facing_direction() -> float:
    if sprite_faces_right:
        return -1.0 if sprite.flip_h else 1.0
    return 1.0 if sprite.flip_h else -1.0


func _face_direction(direction: float) -> void:
    if is_zero_approx(direction):
        return

    if sprite_faces_right:
        sprite.flip_h = direction < 0.0
    else:
        sprite.flip_h = direction > 0.0

    if mirror_sprite_on_flip:
        var center := _body_center_x()
        sprite.position.x = (2.0 * center - _sprite_base_x) if sprite.flip_h else _sprite_base_x

    if _current_attack_animation != &"":
        _update_attack_hitbox_transform(_current_attack_animation)


func _play_movement_animation() -> void:
    if sprite.sprite_frames.has_animation(&"run"):
        _play_if_exists(&"run")
    elif sprite.sprite_frames.has_animation(&"move"):
        _play_if_exists(&"move")
    elif sprite.sprite_frames.has_animation(&"walk"):
        _play_if_exists(&"walk")
    else:
        _play_if_exists(&"idle")


func take_continuous_damage_from(source_global_position: Vector2, amount: float) -> bool:
    # Daño para ataques multigolpe como el giro de attack 3. No usa la
    # invulnerabilidad corta de take hit ni cancela el ataque enemigo; así el
    # daño puede progresar durante el giro y el enemigo todavía puede responder.
    if dead or amount <= 0.0 or _is_special_invulnerable():
        return false

    if _hit_from_front(source_global_position):
        if _defense_time_left <= 0.0 and _can_block_incoming():
            _start_defense()

        if _defense_time_left > 0.0:
            _block_defense_hit()
            return true

    current_health = maxf(current_health - amount, 0.0)
    damaged.emit(amount)
    health_changed.emit(current_health, max_health)

    if current_health <= 0.0:
        die()
        return true

    _alert_from_hit(source_global_position)

    # Sin knockback ni reinicio continuo de take hit: eso evitaría que el
    # enemigo pudiera contraatacar mientras el Player está girando.
    return true


func take_damage_from(source_global_position: Vector2, amount: float) -> bool:
    return take_damage(amount, source_global_position, true)


func take_damage(
    amount: float,
    source_global_position: Vector2 = Vector2.ZERO,
    apply_knockback: bool = false
) -> bool:
    if dead or amount <= 0.0 or _invulnerability_left > 0.0 or _is_special_invulnerable():
        return false

    # Si este enemigo dispone de defensa, puede reaccionar al golpe antes de
    # entrar a take hit. Mientras la guardia esté activa bloquea completamente
    # hasta defense_max_hits impactos; el último rompe la guardia.
    if _hit_from_front(source_global_position):
        if _defense_time_left <= 0.0 and _can_block_incoming():
            _start_defense()

        if _defense_time_left > 0.0:
            _block_defense_hit()
            return true

    var resists_stun := _resists_stun()
    if not resists_stun:
        _cancel_attack()
        _cancel_special_state_on_hit()

    current_health = maxf(current_health - amount, 0.0)
    damaged.emit(amount)
    health_changed.emit(current_health, max_health)

    if current_health <= 0.0:
        die()
        return true

    _alert_from_hit(source_global_position)
    _invulnerability_left = invulnerability_time
    if resists_stun:
        return true

    # Sin animación de daño, _hurt_animation_name() devuelve idle; su duración
    # completa (hasta 1.6 s en el mino) dejaría al enemigo aturdido de más.
    var hurt_animation := _hurt_animation_name()
    _hurt_time_left = (
        maxf(_animation_duration(hurt_animation), 0.18)
        if hurt_animation != &"idle"
        else 0.25
    )
    _stun_immunity_left = _hurt_time_left + stun_immunity_time

    if apply_knockback:
        var direction := signf(global_position.x - source_global_position.x)
        if is_zero_approx(direction):
            direction = 1.0
        velocity.x = direction * knockback_horizontal
        velocity.y = knockback_vertical if use_gravity else 0.0

    _restart_if_exists(_hurt_animation_name())
    return true


## P77: el escudo solo para golpes de frente; por la espalda entra el daño
## aunque tenga la guardia alzada. Sin origen (Vector2.ZERO) cuenta como de
## frente. Los jefes se quedan como estaban.
func _hit_from_front(source_global_position: Vector2) -> bool:
    if source_global_position == Vector2.ZERO or is_in_group("boss"):
        return true
    var side := source_global_position.x - _body_global_x()
    if absf(side) < 2.0:
        return true
    return side * _facing_direction() > 0.0


func _resists_stun() -> bool:
    if stun_immunity_time > 0.0 and _stun_immunity_left > 0.0:
        return true
    return attack_ignores_hits and _attack_time_left > 0.0


## El Player hizo parry a este ataque: se corta y queda aturdido.
func receive_parry(stun_time: float) -> void:
    if dead:
        return
    _cancel_attack()
    _cancel_special_state_on_hit()
    _defense_time_left = 0.0
    _hurt_time_left = maxf(_hurt_time_left, stun_time)
    velocity.x = 0.0
    ai_state = AIState.HOLD
    _restart_if_exists(_hurt_animation_name())
    UnderkingdomCombatFX.guard_break(self, sprite)


func _can_block_incoming() -> bool:
    if not defense_enabled:
        return false
    if _defense_time_left > 0.0:
        return true
    if _defense_cooldown_left > 0.0 or _hurt_time_left > 0.0:
        return false
    if not sprite.sprite_frames.has_animation(defense_animation):
        return false
    return randf() <= defense_chance


func _start_defense() -> void:
    _cancel_attack()
    _defense_hits_remaining = defense_max_hits
    _defense_time_left = maxf(defense_duration, _animation_duration(defense_animation))
    _defense_cooldown_left = defense_cooldown
    ai_state = AIState.DEFEND
    velocity.x = 0.0
    _restart_if_exists(defense_animation)
    GameAudio.for_actor(&"defensa", self, 0.82, -19.0)


func _block_defense_hit() -> void:
    blocked.emit()
    _alert_from_hit(Vector2.ZERO)
    _defense_hits_remaining = maxi(_defense_hits_remaining - 1, 0)

    if _defense_hits_remaining > 0:
        UnderkingdomCombatFX.block_spark(self, sprite)
        GameAudio.for_actor(&"bloqueo", self, 0.83, -12.0)
        return

    # Guard Break: el golpe que rompe la defensa queda bloqueado, pero el
    # enemigo/jefe queda expuesto y no puede volver a cubrirse inmediatamente.
    _defense_time_left = 0.0
    _defense_cooldown_left = maxf(_defense_cooldown_left, guard_break_recovery)
    _hurt_time_left = guard_break_stun_time
    ai_state = AIState.HOLD
    velocity.x = 0.0
    _restart_if_exists(_hurt_animation_name())
    UnderkingdomCombatFX.guard_break(self, sprite)
    guard_broken.emit()
    GameAudio.for_actor(&"guardia_rota", self, 0.8, -11.0)


func _is_special_invulnerable() -> bool:
    # Hook para bosses/enemigos con roll o Ultimate invulnerable.
    return false


func _body_center_x() -> float:
    if mirror_sprite_on_flip and body_collision != null:
        return body_collision.position.x
    return 0.0


func _body_global_x() -> float:
    return global_position.x + _body_center_x()


func _cancel_attack() -> void:
    _attack_window_index = -1
    _attack_hold_left = 0.0
    _attack_hold_total = 0.0
    _attack_time_left = 0.0
    _attack_total_time = 0.0
    _current_attack_animation = &""
    _current_attack_damage = 0.0
    _attack_hit_targets.clear()


func die() -> void:
    if dead:
        return

    dead = true
    _cancel_attack()
    _defense_time_left = 0.0
    velocity = Vector2.ZERO
    if is_in_group("sword_recovery_target"):
        print("[SWORD_DROP] signal_emitted=died enemy=%s source_scene=%s map=%s health=%.2f death_animation_available=%s" % [get_path(), scene_file_path, get_tree().current_scene.scene_file_path, current_health, sprite.sprite_frames.has_animation(&"death")])
    died.emit()
    # Diferido: die() puede llegar desde la señal de un área, y ahí no se
    # pueden crear cuerpos.
    call_deferred("_drop_coins")

    if sprite.sprite_frames.has_animation(&"death"):
        sprite.play(&"death")
        if is_in_group("sword_recovery_target"):
            print("[SWORD_DROP] death_animation_playing enemy=%s animation=%s" % [get_path(), sprite.animation])
        await get_tree().create_timer(_animation_duration(&"death")).timeout
    else:
        # Sin animación de muerte: se desvanece con una nube de partículas.
        _play_if_exists(&"idle")
        sprite.pause()
        UnderkingdomCombatFX.death_puff(self)
        var tween := create_tween()
        tween.tween_property(sprite, "modulate:a", 0.0, 0.35)
        await tween.finished

    if not is_inside_tree():
        return

    _on_enemy_death_finished()
    if is_in_group("sword_recovery_target"):
        print("[SWORD_DROP] signal_emitted=death_finished enemy=%s source_scene=%s map=%s inside_tree=%s" % [get_path(), scene_file_path, get_tree().current_scene.scene_file_path, is_inside_tree()])
    death_finished.emit()

    if remove_on_death:
        queue_free()


func _on_enemy_death_finished() -> void:
    pass


func _drop_coins() -> void:
    if coin_drop_count <= 0 or is_in_group("boss") or not is_inside_tree():
        return
    var parent := get_parent()
    if parent == null:
        return
    var origin := body_collision.global_position if body_collision != null else global_position
    UnderkingdomCollectiblePickup.spawn_coin_burst(parent, origin, coin_drop_count)


func _hurt_animation_name() -> StringName:
    if sprite.sprite_frames.has_animation(&"take hit"):
        return &"take hit"
    if sprite.sprite_frames.has_animation(&"take hiit"):
        return &"take hiit"
    if sprite.sprite_frames.has_animation(&"hurt"):
        return &"hurt"
    if sprite.sprite_frames.has_animation(&"damage"):
        return &"damage"
    return &"idle"


func _restart_if_exists(animation_name: StringName) -> void:
    if not sprite.sprite_frames.has_animation(animation_name):
        return

    sprite.animation = animation_name
    sprite.frame = 0
    sprite.play()


func _play_if_exists(animation_name: StringName) -> void:
    if not sprite.sprite_frames.has_animation(animation_name):
        return

    if sprite.animation != animation_name or not sprite.is_playing():
        sprite.play(animation_name)


func _animation_duration(animation_name: StringName) -> float:
    if not sprite.sprite_frames.has_animation(animation_name):
        return 0.20

    var fps := sprite.sprite_frames.get_animation_speed(animation_name)
    if fps <= 0.0:
        return 0.20

    var duration := 0.0
    var frame_count := sprite.sprite_frames.get_frame_count(animation_name)

    for frame_index in range(frame_count):
        duration += sprite.sprite_frames.get_frame_duration(animation_name, frame_index) / fps

    return maxf(duration, 0.08)
