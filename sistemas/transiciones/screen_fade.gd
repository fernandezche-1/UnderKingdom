extends CanvasLayer
class_name UnderkingdomScreenFade

## Fundido a negro al cambiar de mapa (P80). Antes, cruzar una transición era un
## corte seco.
##
## UnderkingdomScreenFade.change_scene(nodo, ruta):
## 1. congela el juego (get_tree().paused) y funde a negro en FADE_OUT_TIME;
## 2. cambia de escena;
## 3. espera a que el SpawnController coloque al Player y la cámara (unos
##    frames de física) y funde de vuelta en FADE_IN_TIME.
## La capa cuelga de la raíz del árbol, así que sobrevive al cambio. Ignora el
## hitstop (Engine.time_scale) y la pausa. Si ya hay un fundido en marcha, la
## segunda llamada no hace nada.
## El ascensor de las minas (mine_elevator.gd) y la muerte
## (GameManager.respawn_after_death) tienen su propio fundido.

const FADE_OUT_TIME: float = 0.2
const FADE_IN_TIME: float = 0.3
## Frames de física en negro tras cargar: el SpawnController espera dos.
const SETTLE_PHYSICS_FRAMES: int = 4
## Bajo la pantalla de muerte (100) y sobre el HUD (10) y los menús de juego.
const FADE_LAYER: int = 90

static var _active: UnderkingdomScreenFade = null

var _rect: ColorRect


static func is_fading() -> bool:
    return is_instance_valid(_active)


## Devuelve false si no se pudo empezar (ya hay un fundido o falta el árbol).
static func change_scene(source: Node, scene_path: String) -> bool:
    if is_fading() or source == null or not source.is_inside_tree():
        return false
    var fade := UnderkingdomScreenFade.new()
    _active = fade
    source.get_tree().root.add_child(fade)
    fade._run(scene_path)
    return true


func _init() -> void:
    name = "FundidoPantalla"
    layer = FADE_LAYER
    process_mode = Node.PROCESS_MODE_ALWAYS
    _rect = ColorRect.new()
    _rect.color = Color(0.0, 0.0, 0.0, 0.0)
    _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_rect)


func _run(scene_path: String) -> void:
    var tree := get_tree()
    tree.paused = true
    var fade_out := _tween()
    fade_out.tween_property(_rect, "color:a", 1.0, FADE_OUT_TIME)
    await fade_out.finished

    tree.paused = false
    var error := tree.change_scene_to_file(scene_path)
    if error != OK:
        push_error("No se pudo cambiar a la escena %s (%d)." % [scene_path, error])
    # La escena nueva entra al final de este frame; luego el SpawnController
    # coloca al Player.
    await tree.process_frame
    for i in SETTLE_PHYSICS_FRAMES:
        await tree.physics_frame

    var fade_in := _tween()
    fade_in.tween_property(_rect, "color:a", 0.0, FADE_IN_TIME)
    await fade_in.finished
    if _active == self:
        _active = null
    queue_free()


func _tween() -> Tween:
    var tween := create_tween()
    tween.set_ignore_time_scale(true)
    tween.set_trans(Tween.TRANS_SINE)
    return tween
