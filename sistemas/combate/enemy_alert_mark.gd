extends Node2D
class_name UnderkingdomEnemyAlertMark

## P77: aviso sobre la cabeza de un enemigo normal.
## "!" al verte (salta y se va), "?" mientras te busca (parpadea).
## Letra del juego: Pixel Operator 8 (negrita) a tamaño 8, sin antialiasing,
## con contorno oscuro de 1 px del juego para leerse sobre cualquier fondo.

const FONT: FontFile = preload("res://graficos/tipografias/PixelOperator8-Bold.ttf")
## Solo 8 o 16: otros tamaños deforman la letra (P37).
const FONT_SIZE: int = 8
## El contorno se hace dibujando la letra desplazada 1 px del juego en las 8
## direcciones. draw_string_outline lo traza a la resolución de la pantalla
## (2 px de pantalla con esquinas redondas), que no casa con el pixel art.
const OUTLINE_OFFSETS: Array[Vector2] = [
    Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1),
    Vector2(-1, 0), Vector2(1, 0),
    Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1),
]
const OUTLINE_COLOR := Color8(6, 6, 8)
## Ámbar, para que el "!" destaque sobre el "?" gris claro.
const ALERT_COLOR := Color8(255, 196, 72)
const SEARCH_COLOR := Color8(214, 220, 232)

## Lo que dura el "!" en pantalla.
const ALERT_TIME: float = 0.8
## El salto del "!" al aparecer: sube BOUNCE_PX y vuelve en BOUNCE_TIME.
const BOUNCE_PX: int = 3
const BOUNCE_TIME: float = 0.15
const FADE_TIME: float = 0.2

enum Mark { NONE, ALERT, SEARCH }

var _mark: Mark = Mark.NONE
var _time: float = 0.0
var _fade_left: float = 0.0


func _ready() -> void:
    z_index = 31
    visible = false
    var enemy := get_parent()
    if enemy.has_signal("aggro_changed"):
        enemy.connect("aggro_changed", _on_aggro_changed)
    if enemy.has_signal("search_changed"):
        enemy.connect("search_changed", _on_search_changed)
    if enemy.has_signal("died"):
        enemy.connect("died", _hide)
    set_process(false)


func _enabled() -> bool:
    var enemy := get_parent()
    if not enemy.has_method("_uses_vision") or not bool(enemy.call("_uses_vision")):
        return false
    return bool(enemy.get("show_alert_marks"))


func _on_aggro_changed(active: bool) -> void:
    if active and _enabled():
        _show(Mark.ALERT)


func _on_search_changed(active: bool) -> void:
    if not _enabled():
        return
    if active:
        _show(Mark.SEARCH)
    elif _mark == Mark.SEARCH:
        # Se rinde (o te vuelve a ver: entonces el "!" ya lo ha reemplazado).
        _fade_left = FADE_TIME


func _show(mark: Mark) -> void:
    _mark = mark
    _time = 0.0
    _fade_left = 0.0
    modulate.a = 1.0
    visible = true
    set_process(true)
    queue_redraw()


func _hide() -> void:
    _mark = Mark.NONE
    visible = false
    set_process(false)


func _process(delta: float) -> void:
    _time += delta

    if _fade_left > 0.0:
        _fade_left = maxf(_fade_left - delta, 0.0)
        modulate.a = _fade_left / FADE_TIME
        if _fade_left <= 0.0:
            _hide()
            return
    elif _mark == Mark.ALERT and _time >= ALERT_TIME - FADE_TIME:
        _fade_left = FADE_TIME
    elif _mark == Mark.SEARCH:
        # Parpadeo lento, en pasos enteros (visible o no), sin semitransparencias.
        modulate.a = 1.0 if int(_time * 3.0) % 3 != 2 else 0.0

    queue_redraw()


func _draw() -> void:
    if _mark == Mark.NONE:
        return
    var text := "!" if _mark == Mark.ALERT else "?"
    var color := ALERT_COLOR if _mark == Mark.ALERT else SEARCH_COLOR

    var lift := 0
    if _mark == Mark.ALERT and _time < BOUNCE_TIME:
        lift = roundi(BOUNCE_PX * (1.0 - _time / BOUNCE_TIME))

    var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
    # El nodo marca el pie de la letra; la línea base se pone en píxeles enteros.
    var at := Vector2(-roundf(width * 0.5), float(-lift))
    for offset in OUTLINE_OFFSETS:
        draw_string(FONT, at + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, OUTLINE_COLOR)
    draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
