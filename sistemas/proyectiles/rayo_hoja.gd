extends Node2D
class_name UnderkingdomLeafBeam

## El resto del Rayo de la hoja del Caballero de la Reina (P85). El dibujo del
## elfo (animación "rayo") solo llega a 144 px de su cuerpo; esta pieza alarga
## el rayo con la fila 8 de la hoja de efectos del Leaf Ranger hasta la pared,
## en tramos de 256 px, y pasa sus cuatro cuadros a la vez que los del elfo.
##
## Solo dibuja: el daño lo hace el jefe con su caja. El origen es donde empieza
## el tramo, a la altura del rayo. Se crea con new(), se llama a setup() y se
## añade al árbol.

const SHEET := preload("res://graficos/terceros/elementales_arquero_hoja_v1_0/animaciones/hojas/projectiles_and_effects_256x128_SpriteSheet.png")
const FRAME_SIZE := Vector2i(256, 128)
const SHEET_ROW := 8
const FRAME_COUNT := 4
## Fila del cuadro por la que pasa el centro del rayo.
const BEAM_ROW := 63

var direction: float = 1.0
var length: float = 256.0
var fps: float = 9.0

var _frame: int = 0
var _frame_left: float = 0.0
var _pieces: Array[Sprite2D] = []


## Se llama antes de añadirlo al árbol. beam_length es lo que va del origen a
## la pared.
func setup(beam_direction: float, beam_length: float, beam_fps: float = 9.0) -> void:
    direction = -1.0 if beam_direction < 0.0 else 1.0
    length = maxf(beam_length, 0.0)
    fps = maxf(beam_fps, 1.0)


func _ready() -> void:
    z_index = 6
    var x := 0.0
    while x < length:
        var width := minf(float(FRAME_SIZE.x), length - x)
        var piece := Sprite2D.new()
        piece.texture = AtlasTexture.new()
        piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        piece.centered = false
        piece.flip_h = direction < 0.0
        piece.offset = Vector2(-width if direction < 0.0 else 0.0, -float(BEAM_ROW))
        piece.position = Vector2(roundf(x * direction), 0.0)
        piece.set_meta(&"width", roundf(width))
        add_child(piece)
        _pieces.append(piece)
        x += width
    _show_frame(0)
    _frame_left = 1.0 / fps


func _process(delta: float) -> void:
    _frame_left -= delta
    if _frame_left > 0.0:
        return
    _frame += 1
    if _frame >= FRAME_COUNT:
        queue_free()
        return
    _frame_left += 1.0 / fps
    _show_frame(_frame)


func _show_frame(frame: int) -> void:
    for piece in _pieces:
        var atlas := piece.texture as AtlasTexture
        atlas.atlas = SHEET
        atlas.region = Rect2(
            float(frame * FRAME_SIZE.x),
            float(SHEET_ROW * FRAME_SIZE.y),
            float(piece.get_meta(&"width")),
            float(FRAME_SIZE.y)
        )
