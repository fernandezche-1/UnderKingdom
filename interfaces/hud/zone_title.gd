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
## El mismo cartel, con un epíteto debajo, es el nombre del jefe al cerrarse su
## sala (show_boss, P80 sección 10). Sus tweens ignoran Engine.time_scale: el
## hitstop y la cámara lenta de la muerte de un jefe no los frenan.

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
## Tiempos del nombre de un jefe: sale enseguida, mientras se cierra la sala.
const BOSS_TIMINGS: Dictionary[String, float] = {
    "delay": 0.3, "fade_in": 0.7, "hold": 2.2, "fade_out": 0.9,
}

var _title: String = ""
var _subtitle: String = ""
var _big: bool = true
var _delay: float = START_DELAY
var _fade_in: float = BIG_FADE_IN
var _hold: float = BIG_HOLD
var _fade_out: float = BIG_FADE_OUT
var _root: Control
var _label: Label
var _subtitle_label: Label
var _ornament: Control
var _tween: Tween = null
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


## Nombre del jefe en grande, con su epíteto debajo. Lo pide la sala de jefe
## (UnderkingdomBossArena) al cerrarse. No marca ninguna zona como visitada.
static func show_boss(scene: Node, title: String, subtitle: String = "") -> UnderkingdomZoneTitle:
    if scene == null or title.is_empty():
        return null
    # Un cartel que siga en pantalla (el de la zona, si la sala está junto a la
    # entrada) se retira: dos títulos grandes se montarían uno sobre otro.
    for child in scene.get_children():
        if child is UnderkingdomZoneTitle:
            (child as UnderkingdomZoneTitle).dismiss()
    var card := UnderkingdomZoneTitle.new()
    card.setup(title, true, subtitle, BOSS_TIMINGS)
    card.name = "TituloJefe"
    scene.add_child(card)
    return card


## timings: "delay", "fade_in", "hold" y "fade_out" en segundos; lo que falte
## toma el valor del título de zona (grande o pequeño).
func setup(title: String, big: bool, subtitle: String = "", timings: Dictionary[String, float] = {}) -> void:
    _title = title
    _big = big
    _subtitle = subtitle
    _delay = timings.get("delay", START_DELAY)
    _fade_in = timings.get("fade_in", BIG_FADE_IN if big else SMALL_FADE_IN)
    _hold = timings.get("hold", BIG_HOLD if big else SMALL_HOLD)
    _fade_out = timings.get("fade_out", BIG_FADE_OUT if big else SMALL_FADE_OUT)


func _ready() -> void:
    if name.is_empty() or name.begins_with("@"):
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

    if not _subtitle.is_empty():
        _subtitle_label = Label.new()
        _subtitle_label.text = _subtitle
        # Label del tema, sin variación: Pixel Operator 8, crema con sombra.
        _subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        _subtitle_label.offset_top = 128.0 if _big else 44.0
        _root.add_child(_subtitle_label)

    _play()


func _play() -> void:
    _tween = create_tween().set_ignore_time_scale(true)
    var tween := _tween
    tween.tween_interval(_delay)
    tween.tween_property(_root, "modulate:a", 1.0, _fade_in).set_trans(Tween.TRANS_SINE)
    if _ornament != null:
        tween.parallel().tween_method(_set_line_width, 0.0, LINE_WIDTH, _fade_in + 0.3) \
            .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_interval(_hold)
    tween.tween_property(_root, "modulate:a", 0.0, _fade_out).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(queue_free)


## Se va deprisa (0.2 s), sin esperar a su tiempo.
func dismiss() -> void:
    if _tween != null:
        _tween.kill()
    if _root == null:
        queue_free()
        return
    _tween = create_tween().set_ignore_time_scale(true)
    _tween.tween_property(_root, "modulate:a", 0.0, 0.2)
    _tween.tween_callback(queue_free)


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
