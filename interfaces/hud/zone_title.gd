extends CanvasLayer
class_name UnderkingdomZoneTitle

## Nombre de la zona al entrar en ella (P80), como en Hollow Knight.
## - La primera vez (por partida): el título en grande (variación Titulo,
##   Jacquard 42) con una línea que se abre bajo él y un rombo en medio.
## - Las siguientes: solo el nombre, más pequeño (Encabezado, Jacquard 21),
##   arriba y más breve.
## Lo pide el SpawnController al colocar al Player con announce(escena). No sale
## al reaparecer tras morir ni si se viene de la misma zona. La zona visitada
## se recuerda en GameManager.cinematics_seen ("titulo_zona:<zona>"), que ya se
## guarda y se reinicia con la partida nueva.
## Cuelga de la escena actual: si se cambia de mapa a medias, desaparece.

const LAYER_INDEX: int = 20
## Espera tras cargar, para que salga después del fundido de entrada.
const START_DELAY: float = 0.5
const BIG_FADE_IN: float = 0.7
const BIG_HOLD: float = 2.4
const BIG_FADE_OUT: float = 0.9
const SMALL_FADE_IN: float = 0.4
const SMALL_HOLD: float = 1.4
const SMALL_FADE_OUT: float = 0.6
## Ancho final de la línea bajo el título grande.
const LINE_WIDTH: float = 168.0
const LINE_COLOR := Color(0.94, 0.84, 0.62)
const LINE_SHADOW := Color(0.02, 0.016, 0.03, 0.95)

var _title: String = ""
var _big: bool = true
var _root: Control
var _label: Label
var _ornament: Control
## Ancho actual de la línea; el tween lo mueve y _draw lo redondea a píxeles.
var _line_width: float = 0.0


## Lo llama el SpawnController al llegar a un mapa. Devuelve el cartel creado,
## o null si no toca enseñarlo.
static func announce(scene: Node) -> UnderkingdomZoneTitle:
    if scene == null:
        return null
    var zone_id := GameManager.zone_id_for_scene(scene.scene_file_path)
    if zone_id.is_empty():
        return null
    if GameManager.zone_id_for_scene(GameManager.previous_scene_path) == zone_id:
        return null
    var first := GameManager.mark_zone_visited(zone_id)
    var title := UnderkingdomZoneTitle.new()
    title.setup(GameManager.zone_title(zone_id), first)
    scene.add_child(title)
    return title


func setup(title: String, big: bool) -> void:
    _title = title
    _big = big


func _ready() -> void:
    name = "TituloZona"
    layer = LAYER_INDEX
    _root = Control.new()
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.modulate.a = 0.0
    add_child(_root)

    _label = Label.new()
    _label.text = _title
    _label.theme_type_variation = &"Titulo" if _big else &"Encabezado"
    _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    _label.offset_top = 64.0 if _big else 20.0
    _root.add_child(_label)

    if _big:
        _ornament = Control.new()
        _ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _ornament.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        _ornament.offset_top = 116.0
        _ornament.offset_bottom = 124.0
        _ornament.draw.connect(_draw_ornament)
        _root.add_child(_ornament)

    _play()


func _play() -> void:
    var fade_in := BIG_FADE_IN if _big else SMALL_FADE_IN
    var hold := BIG_HOLD if _big else SMALL_HOLD
    var fade_out := BIG_FADE_OUT if _big else SMALL_FADE_OUT
    var tween := create_tween()
    tween.tween_interval(START_DELAY)
    tween.tween_property(_root, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_SINE)
    if _ornament != null:
        tween.parallel().tween_method(_set_line_width, 0.0, LINE_WIDTH, fade_in + 0.3) \
            .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_interval(hold)
    tween.tween_property(_root, "modulate:a", 0.0, fade_out).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(queue_free)


func _set_line_width(value: float) -> void:
    _line_width = value
    if _ornament != null:
        _ornament.queue_redraw()


## Línea de 1 px que se abre desde el centro, con sombra y un rombo de 5 px.
func _draw_ornament() -> void:
    var half := floori(_line_width * 0.5)
    var center_x := floori(_ornament.size.x * 0.5)
    var y := 3
    if half > 0:
        _ornament.draw_rect(Rect2(center_x - half + 1, y + 1, half * 2, 1), LINE_SHADOW)
        _ornament.draw_rect(Rect2(center_x - half, y, half * 2, 1), LINE_COLOR)
    # Rombo: filas de 1, 3, 5, 3 y 1 px.
    for row in 5:
        var width := 5 - absi(row - 2) * 2
        var rect := Rect2(center_x - floori(width * 0.5), y - 2 + row, width, 1)
        _ornament.draw_rect(Rect2(rect.position + Vector2.ONE, rect.size), LINE_SHADOW)
    for row in 5:
        var width := 5 - absi(row - 2) * 2
        _ornament.draw_rect(Rect2(center_x - floori(width * 0.5), y - 2 + row, width, 1), LINE_COLOR)
