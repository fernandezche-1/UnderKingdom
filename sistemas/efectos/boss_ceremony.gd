extends Node2D
class_name UnderkingdomBossCeremony

## Muerte de un jefe con ceremonia (P80, sección 10):
##   1. al morir: cámara lenta, destello blanco, temblor fuerte y la música
##      se funde a silencio;
##   2. explosiones pequeñas escalonadas sobre el cuerpo del jefe, y más
##      espaciadas mientras el jefe siga con su animación de muerte;
##   3. cuando acaban y el jefe termina su animación de muerte: una explosión
##      grande en el centro, un segundo destello y otro temblor;
##   4. un silencio, y se llama a on_finished (la sala suelta el botín).
## Lo arranca la sala de jefe (UnderkingdomBossArena) con play(jefe, callback).
## Todos los tiempos son reales: ni la cámara lenta ni el hitstop los alargan.
## Se pausan con el menú de pausa. Cuelga de la escena actual: si el mapa se
## recarga a medias, desaparece con todo lo que tenía pendiente.
## Mientras dura, el Player no recibe daño (cinematic_invulnerable): un
## proyectil que quedara en el aire no puede matarlo antes del botín.

signal finished

const FLASH_LAYER: int = 85
const SMALL_FX := &"explosion_jefe"
const BIG_FX := &"explosion_jefe_grande"
const EXPLOSION_SOUND := &"ultimate_explosion"

@export_category("Cámara lenta")
## Segundos reales de cámara lenta (UnderkingdomCombatFX.hit_stop).
@export_range(0.0, 3.0, 0.05) var slow_motion_time: float = 1.1
@export_range(0.05, 1.0, 0.05) var slow_motion_scale: float = 0.25

@export_category("Destello")
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.8
@export_range(0.05, 2.0, 0.05) var flash_time: float = 0.3
@export_range(0.0, 1.0, 0.05) var final_flash_alpha: float = 0.45

@export_category("Explosiones")
@export_range(0, 20, 1) var explosion_count: int = 7
@export_range(0.0, 2.0, 0.01) var explosion_start: float = 0.15
@export_range(0.05, 1.0, 0.01) var explosion_interval: float = 0.18
## Si el jefe sigue muriendo tras las explosiones, salen más cada tanto, hasta
## un máximo (una animación de muerte larga no deja la pantalla quieta).
@export_range(0.05, 2.0, 0.01) var extra_interval: float = 0.32
@export_range(0, 30, 1) var max_extra_explosions: int = 12
## Margen que se quita al rectángulo del cuerpo, para que no salgan en el borde.
@export_range(0.0, 16.0, 1.0) var explosion_inset: float = 4.0
@export_range(-40.0, 0.0, 1.0) var explosion_volume_db: float = -14.0
@export_range(-40.0, 0.0, 1.0) var final_volume_db: float = -8.0

@export_category("Temblor")
@export_range(0.0, 12.0, 0.5) var shake_strength: float = 5.0
@export_range(0.0, 2.0, 0.05) var shake_time: float = 0.6
@export_range(0.0, 12.0, 0.5) var small_shake_strength: float = 2.0
@export_range(0.0, 2.0, 0.05) var small_shake_time: float = 0.15
@export_range(0.0, 12.0, 0.5) var final_shake_strength: float = 6.0
@export_range(0.0, 2.0, 0.05) var final_shake_time: float = 0.7

@export_category("Silencio")
## Segundos reales entre la explosión grande y el botín.
@export_range(0.0, 5.0, 0.1) var silence_time: float = 1.2

static var _unshaded_material: CanvasItemMaterial = null

var _boss: Node2D = null
var _on_finished: Callable
var _rng := RandomNumberGenerator.new()
## Cuerpo del jefe en coordenadas globales; se sigue mientras exista.
var _body_rect := Rect2()
var _explosions_done: bool = false
var _boss_done: bool = false
var _final_played: bool = false
var _extra_left: int = 0
var _done: bool = false
var _player: Node = null
var _player_was_invulnerable: bool = false
var _flash_rect: ColorRect = null
var _flash_tween: Tween = null


## Arranca la ceremonia por la muerte de boss. on_finished se llama una vez,
## tras el silencio. Sin jefe o sin escena, se llama enseguida.
static func play(boss: Node2D, on_finished: Callable) -> UnderkingdomBossCeremony:
    if boss == null or not boss.is_inside_tree() or boss.get_tree().current_scene == null:
        if on_finished.is_valid():
            on_finished.call()
        return null
    var ceremony := UnderkingdomBossCeremony.new()
    ceremony._boss = boss
    ceremony._on_finished = on_finished
    boss.get_tree().current_scene.add_child(ceremony)
    return ceremony


func _ready() -> void:
    name = "CeremoniaJefe"
    _rng.randomize()
    _update_body_rect()
    if _body_rect.size == Vector2.ZERO and is_instance_valid(_boss):
        _body_rect = Rect2(_boss.global_position - Vector2(16, 16), Vector2(32, 32))

    if is_instance_valid(_boss):
        if _boss.has_signal(&"death_finished"):
            _boss.connect(&"death_finished", _on_boss_finished, CONNECT_ONE_SHOT)
        else:
            _boss.tree_exiting.connect(_on_boss_finished, CONNECT_ONE_SHOT)
    else:
        _boss_done = true

    _build_flash()
    _protect_player(true)
    UnderkingdomCombatFX.hit_stop(slow_motion_time, slow_motion_scale)
    _flash(flash_alpha)
    _shake(shake_strength, shake_time)
    GameAudio.hush_music(true)

    for i in explosion_count:
        _after(explosion_start + explosion_interval * i, _small_explosion)
    _after(explosion_start + explosion_interval * maxi(explosion_count - 1, 0) + 0.01, _on_explosions_done)


func _exit_tree() -> void:
    # Si el mapa se recarga a medias, el Player no se queda invulnerable.
    if not _done:
        _protect_player(false)


func _small_explosion() -> void:
    _update_body_rect()
    var area := _body_rect.grow(-explosion_inset)
    if area.size.x <= 0.0 or area.size.y <= 0.0:
        area = Rect2(_body_rect.get_center(), Vector2.ZERO)
    var point := Vector2(
        _rng.randf_range(area.position.x, area.end.x),
        _rng.randf_range(area.position.y, area.end.y)
    )
    _explode(SMALL_FX, point, explosion_volume_db, _rng.randf_range(0.85, 1.2))
    _shake(small_shake_strength, small_shake_time)


func _on_explosions_done() -> void:
    _explosions_done = true
    _extra_left = max_extra_explosions
    if not _boss_done:
        _after(extra_interval, _extra_explosion)
    _try_final()


func _extra_explosion() -> void:
    if _boss_done or _final_played or _extra_left <= 0:
        return
    _extra_left -= 1
    _small_explosion()
    _after(extra_interval, _extra_explosion)


func _on_boss_finished() -> void:
    _update_body_rect()
    _boss_done = true
    # Diferido: death_finished llega justo antes del queue_free del jefe.
    _try_final.call_deferred()


func _try_final() -> void:
    if _final_played or not _explosions_done or not _boss_done:
        return
    _final_played = true
    _explode(BIG_FX, _body_rect.get_center(), final_volume_db, 0.72)
    _flash(final_flash_alpha)
    _shake(final_shake_strength, final_shake_time)
    _after(silence_time, _finish)


func _finish() -> void:
    if _done:
        return
    _done = true
    _protect_player(false)
    finished.emit()
    if _on_finished.is_valid():
        _on_finished.call()
    # Después del callback: la sala ya cerró su encuentro y vuelve la música de
    # la zona, no la del jefe.
    GameAudio.hush_music(false)
    queue_free()


func _explode(fx_name: StringName, point: Vector2, volume_db: float, pitch: float) -> void:
    var fx := UnderkingdomCombatFX.play_sprite(self, fx_name, point)
    if fx != null:
        # Sin sombreado: la oscuridad del mapa (CanvasModulate) no la apaga.
        fx.material = _get_unshaded_material()
    GameAudio.play_at(EXPLOSION_SOUND, point, get_instance_id(), pitch, volume_db, 0.0)


func _update_body_rect() -> void:
    if not is_instance_valid(_boss) or not _boss.is_inside_tree():
        return
    var shape_node := _boss.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node != null and shape_node.shape != null:
        var rect := shape_node.shape.get_rect()
        var size := rect.size * shape_node.global_transform.get_scale().abs()
        var center := shape_node.global_transform * rect.get_center()
        _body_rect = Rect2(center - size * 0.5, size)
    else:
        _body_rect = Rect2(_boss.global_position - Vector2(16, 16), Vector2(32, 32))


func _build_flash() -> void:
    var layer := CanvasLayer.new()
    layer.name = "Destello"
    layer.layer = FLASH_LAYER
    add_child(layer)
    _flash_rect = ColorRect.new()
    _flash_rect.color = Color(1, 1, 1, 0)
    _flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(_flash_rect)


func _flash(alpha: float) -> void:
    if _flash_rect == null or alpha <= 0.0:
        return
    if _flash_tween != null:
        _flash_tween.kill()
    _flash_rect.color.a = alpha
    _flash_tween = create_tween().set_ignore_time_scale(true)
    _flash_tween.tween_property(_flash_rect, "color:a", 0.0, flash_time) \
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _shake(strength: float, duration: float) -> void:
    var camera := get_viewport().get_camera_2d()
    if camera != null and camera.has_method("shake"):
        camera.call("shake", strength, duration)


func _protect_player(active: bool) -> void:
    if active:
        _player = get_tree().get_first_node_in_group(&"player")
        if is_instance_valid(_player) and _player.get("cinematic_invulnerable") != null:
            _player_was_invulnerable = bool(_player.get("cinematic_invulnerable"))
            _player.set("cinematic_invulnerable", true)
        return
    if is_instance_valid(_player) and _player.get("cinematic_invulnerable") != null:
        _player.set("cinematic_invulnerable", _player_was_invulnerable)


## Tiempo real y pausable: el temporizador ignora Engine.time_scale pero se
## para con el menú de pausa. La conexión se pierde sola si la ceremonia se
## libera antes.
func _after(delay: float, callback: Callable) -> void:
    get_tree().create_timer(maxf(delay, 0.0), false, false, true).timeout.connect(callback)


static func _get_unshaded_material() -> CanvasItemMaterial:
    if _unshaded_material == null:
        _unshaded_material = CanvasItemMaterial.new()
        _unshaded_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    return _unshaded_material
