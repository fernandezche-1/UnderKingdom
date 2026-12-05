extends Node2D
class_name UnderkingdomArrowRain

## Lluvia de flechas (P85): una columna que cae sobre el suelo. La lanza el
## Caballero de la Reina, varias a la vez, separadas por huecos.
##
## Primero avisa: una marca roja que late en el suelo, una estrella roja y unos
## granos de polvo que caen del techo. Después caen las flechas del dibujo del
## Leaf Ranger (fila 7 de su hoja de efectos) y dañan una sola vez a quien esté
## dentro de la columna mientras cruzan.
##
## El origen es el suelo, en el centro de la columna. El daño sale de su propia
## posición, no de la del jefe: el parry no aturde a nadie (es un golpe rojo) y
## la guardia lo bloquea como cualquier golpe. Se crea con new(), se llama a
## setup() y se añade al árbol.

const SHEET := preload("res://graficos/terceros/elementales_arquero_hoja_v1_0/animaciones/hojas/projectiles_and_effects_256x128_SpriteSheet.png")
const FRAME_SIZE := Vector2i(256, 128)
const SHEET_ROW := 7
const FRAME_COUNT := 17
## En cada cuadro el suelo es la fila 126 y la columna va centrada en la 128.
const GROUND_ROW := 126.0

## Aviso en el suelo antes de que caigan.
@export_range(0.1, 2.0, 0.05) var warn_time: float = 0.6
@export_range(0.25, 4.0, 0.25) var damage: float = 0.5
@export_range(8.0, 96.0, 2.0) var column_width: float = 40.0
## Alto de la columna que daña, desde el suelo (menos si el techo está cerca).
@export_range(16.0, 200.0, 2.0) var column_height: float = 120.0
@export_range(1.0, 30.0, 1.0) var fps: float = 12.0
## Cuadros en los que las flechas cruzan la columna: solo entonces daña.
@export var active_frames: Vector2i = Vector2i(1, 9)
## Cuadro en que llegan al suelo (suena el impacto).
@export_range(0, 16, 1) var impact_frame: int = 9
@export var target_group: StringName = &"player"
## La capa del Player.
@export_flags_2d_physics var target_mask: int = 1
@export var mark_color: Color = Color(1.0, 0.32, 0.22)
@export var glint_color: Color = Color(2.0, 0.6, 0.45)

static var _frames_cache: SpriteFrames = null

var _warn_left: float = 0.0
var _pulse_time: float = 0.0
var _falling: bool = false
var _hit_done: bool = false
var _impact_played: bool = false
var _sprite: AnimatedSprite2D = null


## Se llama antes de añadirla al árbol.
func setup(rain_warn_time: float, rain_damage: float, height: float) -> void:
    warn_time = rain_warn_time
    damage = rain_damage
    column_height = height


func _ready() -> void:
    z_index = 20
    _warn_left = warn_time
    _sprite = AnimatedSprite2D.new()
    _sprite.sprite_frames = _rain_frames()
    _sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _sprite.centered = false
    # El suelo del cuadro sobre el origen; la columna centrada.
    _sprite.offset = Vector2(-float(FRAME_SIZE.x) * 0.5, -GROUND_ROW)
    _sprite.speed_scale = fps / 12.0
    _sprite.visible = false
    add_child(_sprite)
    _sprite.animation_finished.connect(queue_free)
    UnderkingdomCombatFX.attack_glint(self, global_position + Vector2(0.0, -6.0), glint_color)
    var top := global_position.y - column_height
    UnderkingdomCombatFX.dust_fall(
        self,
        Rect2(global_position.x - column_width * 0.5, top, column_width, 4.0),
        5,
        Vector2(16.0, 40.0)
    )


func _physics_process(delta: float) -> void:
    if not _falling:
        _warn_left -= delta
        _pulse_time += delta
        queue_redraw()
        if _warn_left <= 0.0:
            _falling = true
            queue_redraw()
            _sprite.visible = true
            _sprite.play(&"lluvia")
        return

    var frame := _sprite.frame
    if not _impact_played and frame >= impact_frame:
        _impact_played = true
        GameAudio.play_at(&"flecha_impacto", global_position, 0, 0.91, -13.0, 0.075)
    if not _hit_done and frame >= active_frames.x and frame <= active_frames.y:
        _try_hit()


func _try_hit() -> void:
    var shape := RectangleShape2D.new()
    shape.size = Vector2(column_width, column_height)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(0.0, global_position + Vector2(0.0, -column_height * 0.5))
    query.collision_mask = target_mask
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
        var body := hit.get("collider") as Node
        if body == null or not body.is_in_group(target_group):
            continue
        if UnderkingdomSafeZone.shelters(body) or not body.has_method("take_damage_from"):
            continue
        var result: Variant = body.call("take_damage_from", global_position, damage)
        if typeof(result) != TYPE_BOOL or bool(result):
            _hit_done = true
            return


## La marca del aviso: una raya de 2 px en el suelo con las puntas levantadas,
## que late. En píxel entero.
func _draw() -> void:
    if _falling:
        return
    var amount := 0.55 + 0.45 * cos(_pulse_time * 16.0)
    var color := Color(mark_color, amount)
    var half := floorf(column_width * 0.5)
    draw_rect(Rect2(-half, -2.0, half * 2.0, 2.0), color)
    draw_rect(Rect2(-half, -5.0, 2.0, 3.0), color)
    draw_rect(Rect2(half - 2.0, -5.0, 2.0, 3.0), color)


static func _rain_frames() -> SpriteFrames:
    if _frames_cache != null:
        return _frames_cache
    var frames := SpriteFrames.new()
    frames.remove_animation(&"default")
    frames.add_animation(&"lluvia")
    frames.set_animation_loop(&"lluvia", false)
    frames.set_animation_speed(&"lluvia", 12.0)
    for index in FRAME_COUNT:
        var atlas := AtlasTexture.new()
        atlas.atlas = SHEET
        atlas.region = Rect2(
            float(index * FRAME_SIZE.x),
            float(SHEET_ROW * FRAME_SIZE.y),
            float(FRAME_SIZE.x),
            float(FRAME_SIZE.y)
        )
        frames.add_frame(&"lluvia", atlas)
    _frames_cache = frames
    return frames
