extends Node2D
class_name UnderkingdomInteractionPrompt

## Aviso de interacción: una tecla dibujada en pixel art con lo que hay que
## pulsar ("E" con teclado; el botón de arriba del mando si lo último que se
## tocó fue un mando: Y, X o el triángulo) y, al lado, lo que hace ("Abrir").
## Va sobre una placa oscura para leerse sobre cualquier fondo.
##
## El origen es el centro de la base de la placa: se coloca justo encima del
## objeto. Quien lo crea llama a show_prompt() y hide_prompt(); el glifo se
## actualiza solo al cambiar de teclado a mando (InputConfig). Hoy lo usa el
## cofre (chest_interactable.gd); sirve para cualquier interactuable.

const PLATE_COLOR := Color(0.02, 0.016, 0.03, 0.82)
const KEY_FACE_COLOR := Color(0.16, 0.13, 0.17, 1.0)
const KEY_BORDER_COLOR := Color(0.91, 0.86, 0.75, 1.0)
const KEY_DEPTH_COLOR := Color(0.45, 0.40, 0.38, 1.0)
const GLYPH_COLOR := Color(0.94, 0.84, 0.62, 1.0)

## Medidas en píxeles. La letra en negrita de Pixel Operator 8 ocupa 6 x 7 y
## empieza 1 px a la derecha del origen de su Label.
const PADDING: int = 2
const GAP: int = 3
const KEY_HEIGHT: int = 11
const KEY_DEPTH: int = 1
const FADE_TIME: float = 0.12
const BOB_PERIOD: float = 0.5

@export var text: String = "Abrir":
    set(value):
        text = value
        if is_node_ready():
            _layout()

var _glyph: String = "E"
var _glyph_label: Label = null
var _text_label: Label = null
var _key_rect: Rect2i = Rect2i()
var _plate_rect: Rect2i = Rect2i()
var _shown: bool = false
var _fade: Tween = null
var _bob_time: float = 0.0
var _base_y: int = 0


func _ready() -> void:
    z_index = 30
    modulate.a = 0.0
    visible = false
    _glyph_label = _make_label(&"TextoFuerte")
    _text_label = _make_label(&"")
    var input_config := get_node_or_null("/root/InputConfig")
    if input_config != null and input_config.has_signal("input_device_changed"):
        input_config.connect("input_device_changed", _on_input_device_changed)
    _refresh_glyph()


func _process(delta: float) -> void:
    if not _shown:
        return
    # Sube y baja 1 px, siempre en píxeles enteros.
    _bob_time = fmod(_bob_time + delta, BOB_PERIOD * 2.0)
    var bob := -1 if _bob_time >= BOB_PERIOD else 0
    if int(position.y) != _base_y + bob:
        position.y = _base_y + bob



## Pone el aviso en su posición de reposo, en coordenadas del padre: el centro
## de la base de la placa.
func place(local_position: Vector2i) -> void:
    position = Vector2(local_position)
    _base_y = local_position.y


## Muestra el aviso con un fundido corto.
func show_prompt() -> void:
    if _shown:
        return
    _shown = true
    _bob_time = 0.0
    _refresh_glyph()
    visible = true
    _tween_alpha(1.0)


func hide_prompt() -> void:
    if not _shown:
        return
    _shown = false
    position.y = _base_y
    _tween_alpha(0.0)


func is_shown() -> bool:
    return _shown


func glyph() -> String:
    return _glyph


func _tween_alpha(target: float) -> void:
    if _fade != null:
        _fade.kill()
    _fade = create_tween()
    _fade.tween_property(self, "modulate:a", target, FADE_TIME)
    if target <= 0.0:
        _fade.tween_callback(hide)


func _on_input_device_changed(_using_gamepad: bool) -> void:
    _refresh_glyph()


func _refresh_glyph() -> void:
    var input_config := get_node_or_null("/root/InputConfig")
    var new_glyph := "E"
    if input_config != null and input_config.has_method("interact_glyph"):
        new_glyph = String(input_config.call("interact_glyph"))
    _glyph = new_glyph
    _layout()


func _is_triangle() -> bool:
    return _glyph == "TRIANGULO"


func _is_gamepad() -> bool:
    var input_config := get_node_or_null("/root/InputConfig")
    return input_config != null and bool(input_config.get("using_gamepad"))


func _layout() -> void:
    if _glyph_label == null:
        return
    _glyph_label.text = "" if _is_triangle() else _glyph
    _text_label.text = text
    _text_label.visible = not text.is_empty()

    # Tecla: 12 px de ancho para una letra (2 px a cada lado de la tinta) y
    # 13 para el triángulo, que tiene 7 px y necesita ancho impar.
    var glyph_ink := 6
    if not _is_triangle():
        glyph_ink = maxi(6, int(_glyph_label.get_minimum_size().x) - 2)
    var key_width := 13 if _is_triangle() else glyph_ink + 6
    var text_width := 0 if text.is_empty() else int(_text_label.get_minimum_size().x) - 1
    var content_width := key_width + (0 if text.is_empty() else GAP + text_width)
    var plate_width := content_width + PADDING * 2
    var plate_height := KEY_HEIGHT + KEY_DEPTH + PADDING * 2
    var left := -int(plate_width / 2.0)
    _plate_rect = Rect2i(left, -plate_height, plate_width, plate_height)
    _key_rect = Rect2i(left + PADDING, -plate_height + PADDING, key_width, KEY_HEIGHT)

    # La tinta de la letra empieza 1 px a la derecha y en la fila 0 del Label.
    _glyph_label.position = Vector2(_key_rect.position.x + int((key_width - glyph_ink) / 2.0) - 1, _key_rect.position.y + 2)
    _text_label.position = Vector2(_key_rect.end.x + GAP, _key_rect.position.y + 2)
    queue_redraw()


func _draw() -> void:
    # Placa con las esquinas recortadas.
    _draw_cut_rect(_plate_rect, 1, PLATE_COLOR)
    # Tecla: grosor abajo, borde claro y cara oscura. Con mando, más redonda.
    var cut := 3 if _is_gamepad() else 1
    _draw_cut_rect(Rect2i(_key_rect.position + Vector2i(0, KEY_DEPTH), _key_rect.size), cut, KEY_DEPTH_COLOR)
    _draw_cut_rect(_key_rect, cut, KEY_BORDER_COLOR)
    _draw_cut_rect(_key_rect.grow(-1), maxi(cut - 1, 0), KEY_FACE_COLOR)
    if _is_triangle():
        _draw_triangle()


## Triángulo hueco de 7 x 7 px centrado en la tecla, fila a fila.
func _draw_triangle() -> void:
    var center_x := _key_rect.position.x + int(_key_rect.size.x / 2.0)
    var top := _key_rect.position.y + 2
    for row in range(7):
        var half := int(row / 2.0)
        if row == 6:
            draw_rect(Rect2(center_x - 3, top + row, 7, 1), GLYPH_COLOR)
        else:
            draw_rect(Rect2(center_x - half, top + row, 1, 1), GLYPH_COLOR)
            draw_rect(Rect2(center_x + half, top + row, 1, 1), GLYPH_COLOR)


## Rectángulo con las esquinas recortadas en escalera (cut píxeles), fila a fila.
func _draw_cut_rect(rect: Rect2i, cut: int, color: Color) -> void:
    if rect.size.x <= 0 or rect.size.y <= 0:
        return
    for row in range(rect.size.y):
        var edge := mini(row, rect.size.y - 1 - row)
        var inset := maxi(cut - edge, 0)
        var width := rect.size.x - inset * 2
        if width > 0:
            draw_rect(Rect2(rect.position.x + inset, rect.position.y + row, width, 1), color)


func _make_label(variation: StringName) -> Label:
    var label := Label.new()
    if variation != &"":
        label.theme_type_variation = variation
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(label)
    return label
