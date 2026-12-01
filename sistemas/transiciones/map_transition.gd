extends Area2D
class_name UnderkingdomMapTransition

## Transición reutilizable entre escenas.
## Azul: siguiente mapa. Morado: mapa anterior.
## Puede funcionar automáticamente o requerir interacción con una tecla.

@export_file("*.tscn") var target_scene_path: String
@export var target_spawn_id: StringName = &"SpawnInicio"
@export var player_group: StringName = &"player"
@export var enabled: bool = true
@export_range(0.0, 3.0, 0.05) var trigger_delay: float = 0.0
@export var require_interaction: bool = false
@export var interaction_keycode: int = KEY_E
@export var prompt_text: String = "E - VIAJAR"
@export var marker_color: Color = Color(0.15, 0.55, 1.0, 0.65)
@export var require_world1_boss_key: bool = false
@export var require_w2_knight_defeated: bool = false
@export var locked_prompt_text: String = "DERROTA A CAPITAN Y RECOGE LA LLAVE"
@export var knight_locked_prompt_text: String = "DERROTA AL CABALLERO DE LA REINA"

var _changing_scene: bool = false
var _player_inside: Node = null
var _prompt: Label = null
var _marker: Polygon2D = null


func _ready() -> void:
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

    _prompt = get_node_or_null("Prompt") as Label
    _marker = get_node_or_null("Marker") as Polygon2D

    if _prompt != null:
        _refresh_prompt_text()
        _prompt.visible = false
    if _marker != null:
        _marker.color = marker_color


func _unhandled_input(event: InputEvent) -> void:
    if not require_interaction or _player_inside == null:
        return
    if not enabled or _changing_scene:
        return
    var key_event := event as InputEventKey
    var by_key: bool = key_event != null and key_event.pressed and not key_event.echo and key_event.keycode == interaction_keycode
    var by_action: bool = interaction_keycode == KEY_E and event.is_action_pressed("interact")
    if not by_key and not by_action:
        return

    get_viewport().set_input_as_handled()
    _request_transition()


func _on_body_entered(body: Node) -> void:
    if not body.is_in_group(player_group):
        return

    _player_inside = body
    if _prompt != null:
        _refresh_prompt_text()
        _prompt.visible = require_interaction

    if not require_interaction:
        _request_transition()


func _on_body_exited(body: Node) -> void:
    if body != _player_inside:
        return

    _player_inside = null
    if _prompt != null:
        _prompt.visible = false


func _refresh_prompt_text() -> void:
    if _prompt == null:
        return
    if require_world1_boss_key and not GameManager.has_world1_boss_key():
        _prompt.text = locked_prompt_text
    elif require_w2_knight_defeated and not GameManager.has_w2_knight_been_defeated():
        _prompt.text = knight_locked_prompt_text
    else:
        _prompt.text = prompt_text


func _request_transition() -> void:
    if not enabled or _changing_scene:
        return
    if require_world1_boss_key and not GameManager.has_world1_boss_key():
        if _prompt != null:
            _refresh_prompt_text()
            _prompt.visible = true
        return
    if require_w2_knight_defeated and not GameManager.has_w2_knight_been_defeated():
        if _prompt != null:
            _refresh_prompt_text()
            _prompt.visible = true
        return
    if target_scene_path.is_empty():
        push_warning("MapTransition no tiene target_scene_path configurado.")
        return
    if not ResourceLoader.exists(target_scene_path):
        push_error("No existe la escena destino: %s" % target_scene_path)
        return

    _changing_scene = true
    if _prompt != null:
        _prompt.visible = false

    GameManager.set_transition(target_spawn_id)
    if GameManager.is_autosave_region(target_scene_path):
        GameManager.request_autosave({
            "scene_path": target_scene_path,
            "spawn_id": String(target_spawn_id),
            "clear_position": true,
        })

    if trigger_delay > 0.0:
        await get_tree().create_timer(trigger_delay).timeout

    # Fundido a negro y cambio de escena (P80). El fundido cambia la escena
    # desde su propio tween, fuera de la señal de física de esta zona. Con
    # otro fundido en marcha no se hace nada (ya se está cambiando); si el
    # fundido no puede empezar por otra razón, el cambio directo de siempre
    # (diferido: Godot no deja quitar la escena dentro de una señal de física).
    if not UnderkingdomScreenFade.change_scene(self, target_scene_path):
        if not UnderkingdomScreenFade.is_fading():
            get_tree().call_deferred("change_scene_to_file", target_scene_path)
