extends CanvasLayer
class_name UnderkingdomPlayerHUD

## HUD del Player: vida, Ultimate, llave, contadores de inventario y el aviso
## de habilidad nueva.
## Va como hijo del Player y lee sus señales; no guarda estado propio.

@export_range(0.0, 1.0, 0.05) var ultimate_charging_alpha: float = 0.55
@export_range(0.5, 10.0, 0.1) var ability_notice_time: float = 3.0

@export_group("Vida (P80)")
## Tras un golpe, la franja clara enseña lo que se perdió: espera esto y baja.
@export_range(0.0, 2.0, 0.05) var health_chip_hold: float = 0.4
@export_range(0.05, 2.0, 0.05) var health_chip_drain_time: float = 0.35
@export var health_chip_color: Color = Color(1.0, 0.93, 0.8)
## Temblor de la vida al recibir daño, en píxeles enteros. 0 lo quita.
@export_range(0, 4, 1) var health_shake_pixels: int = 2
## Con esta vida o menos (y viva), la barra late en rojo.
@export_range(0.0, 3.0, 0.25) var low_health_threshold: float = 1.0
@export var low_health_color: Color = Color(1.0, 0.45, 0.45)
@export var heal_flash_color: Color = Color(0.55, 1.0, 0.6)

@export_group("Monedas (P80)")
## Al ganar monedas, el contador sube de una en una: una cada tanto...
@export_range(0.01, 0.3, 0.01) var coin_tick_time: float = 0.06
## ...pero sin tardar más que esto en llegar, aunque sean muchas.
@export_range(0.1, 3.0, 0.05) var coin_count_max_time: float = 0.8
## Cada número nuevo destella en este color y el icono salta un píxel.
@export var coin_tick_color: Color = Color(1.0, 0.92, 0.45)

@onready var health_bar: TextureProgressBar = $Raiz/BarraVida
@onready var ultimate_bar: TextureProgressBar = $Raiz/BarraUltimate
@onready var key_icon: TextureRect = $Raiz/IconoLlave
@onready var coins_label: Label = $Inventario/MonedasTexto
@onready var potions_label: Label = $Inventario/PocionesTexto
@onready var coins_icon: TextureRect = $Inventario/MonedasIcono

var _player: Node = null
var _ability_notice: Label = null
var _ability_notice_tween: Tween = null
var _mission_panel: PanelContainer
var _mission_label: Label
## Franja clara detrás de la vida que baja con retraso tras un golpe (P80).
var _health_chip: TextureProgressBar = null
var _health_chip_tween: Tween = null
var _health_shake_tween: Tween = null
var _health_flash_tween: Tween = null
var _low_health_tween: Tween = null
var _health_known: bool = false
var _last_health: float = 0.0
var _raiz_base_position: Vector2 = Vector2.ZERO
## Lo que enseña el contador de monedas mientras sube hacia GameManager.coins.
var _shown_coins: int = -1
var _target_coins: int = 0
var _coin_tick_left: float = 0.0
var _coin_tick_interval: float = 0.06
var _coin_icon_base_y: float = 0.0
var _coin_tick_tween: Tween = null


func _ready() -> void:
    _player = get_parent()
    _build_health_chip()

    if _player != null and _player.has_signal("health_changed"):
        _player.connect("health_changed", _on_health_changed)

    GameManager.world1_boss_key_changed.connect(_on_key_changed)
    GameManager.key_changed.connect(_on_named_key_changed)
    key_icon.visible = GameManager.has_any_key()
    GameManager.coins_changed.connect(_on_coins_changed)
    GameManager.potions_changed.connect(_on_potions_changed)
    _on_coins_changed(GameManager.coins)
    _on_potions_changed(GameManager.potions)
    GameManager.ability_unlocked.connect(_on_ability_unlocked)
    GameManager.found_upgrade_collected.connect(_on_found_upgrade_collected)
    GameManager.life_fragment_collected.connect(_on_life_fragment_collected)
    GameManager.sword_mission_changed.connect(_on_sword_mission_changed)
    _build_ability_notice()
    _build_mission_panel()
    _on_sword_mission_changed(GameManager.sword_mission_started, GameManager.sword_mission_completed)


func _process(delta: float) -> void:
    _update_coin_counter(delta)
    if not is_instance_valid(_player) or not _player.has_method("get_ultimate_ready_ratio"):
        return

    ultimate_bar.visible = GameManager.has_sword and GameManager.has_ability("ultimate")
    var ratio := float(_player.call("get_ultimate_ready_ratio"))
    ultimate_bar.value = ratio
    ultimate_bar.modulate.a = 1.0 if ratio >= 1.0 else ultimate_charging_alpha


func _on_health_changed(current_health: float, max_health: float) -> void:
    health_bar.max_value = max_health
    health_bar.value = current_health
    if _health_chip != null:
        _health_chip.max_value = max_health
    if not _health_known:
        _health_known = true
        _last_health = current_health
        if _health_chip != null:
            _health_chip.value = current_health
        _update_low_health(current_health)
        return
    if current_health < _last_health:
        _on_health_lost(current_health)
    elif current_health > _last_health:
        _on_health_gained(current_health)
    _last_health = current_health
    _update_low_health(current_health)


## La franja se queda donde estaba la vida y, tras health_chip_hold, baja.
## Un golpe seguido vuelve a esperar desde el valor más alto que enseñaba.
func _on_health_lost(current_health: float) -> void:
    if _health_chip != null:
        if _health_chip_tween != null:
            _health_chip_tween.kill()
        _health_chip.value = maxf(_health_chip.value, _last_health)
        _health_chip_tween = create_tween()
        _health_chip_tween.tween_interval(health_chip_hold)
        _health_chip_tween.tween_property(_health_chip, "value", current_health, health_chip_drain_time) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    _shake_health()
    _flash_health(Color(1.0, 0.55, 0.5), 0.2)


func _on_health_gained(current_health: float) -> void:
    if _health_chip != null:
        if _health_chip_tween != null:
            _health_chip_tween.kill()
        _health_chip.value = current_health
    _flash_health(heal_flash_color, 0.35)


## Temblor de la fila de vida y Ultimate, en píxeles enteros.
func _shake_health() -> void:
    if health_shake_pixels <= 0:
        return
    var raiz := health_bar.get_parent() as Control
    if raiz == null:
        return
    if _health_shake_tween != null and _health_shake_tween.is_valid():
        _health_shake_tween.kill()
        raiz.position = _raiz_base_position
    var p := float(health_shake_pixels)
    _health_shake_tween = create_tween()
    for step: Vector2 in [Vector2(p, 0.0), Vector2(-p, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2.ZERO]:
        _health_shake_tween.tween_callback(func() -> void: raiz.position = _raiz_base_position + step)
        _health_shake_tween.tween_interval(0.04)


func _flash_health(color: Color, duration: float) -> void:
    if _health_flash_tween != null:
        _health_flash_tween.kill()
    health_bar.modulate = color
    _health_flash_tween = create_tween()
    _health_flash_tween.tween_property(health_bar, "modulate", Color.WHITE, duration)


## Latido doble de la vida (sobre self_modulate, para no pisar los destellos).
func _update_low_health(current_health: float) -> void:
    var low := current_health > 0.0 and current_health <= low_health_threshold
    if not low:
        if _low_health_tween != null:
            _low_health_tween.kill()
            _low_health_tween = null
        health_bar.self_modulate = Color.WHITE
        return
    if _low_health_tween != null and _low_health_tween.is_valid():
        return
    _low_health_tween = create_tween().set_loops()
    _low_health_tween.tween_property(health_bar, "self_modulate", low_health_color, 0.1)
    _low_health_tween.tween_property(health_bar, "self_modulate", Color.WHITE, 0.12)
    _low_health_tween.tween_property(health_bar, "self_modulate", low_health_color, 0.1)
    _low_health_tween.tween_property(health_bar, "self_modulate", Color.WHITE, 0.25)
    _low_health_tween.tween_interval(0.55)


## Copia de la barra de vida, detrás de ella, con el relleno aclarado. El fondo
## pasa a la copia, para que la franja quede entre el fondo y el relleno.
func _build_health_chip() -> void:
    var raiz := health_bar.get_parent() as Control
    if raiz == null:
        return
    _raiz_base_position = raiz.position
    var fill := health_bar.texture_progress
    if fill == null:
        return
    var image := fill.get_image()
    if image == null:
        return
    image.convert(Image.FORMAT_RGBA8)
    for y in image.get_height():
        for x in image.get_width():
            var pixel := image.get_pixel(x, y)
            if pixel.a <= 0.0:
                continue
            # Conserva el sombreado del relleno, mucho más claro.
            var light := pixel.lerp(Color.WHITE, 0.7)
            light.a = pixel.a
            image.set_pixel(x, y, light)
    _health_chip = TextureProgressBar.new()
    _health_chip.name = "BarraVidaRetraso"
    _health_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _health_chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _health_chip.position = health_bar.position
    _health_chip.size = health_bar.size
    _health_chip.texture_under = health_bar.texture_under
    _health_chip.texture_progress = ImageTexture.create_from_image(image)
    _health_chip.texture_progress_offset = health_bar.texture_progress_offset
    _health_chip.tint_progress = health_chip_color
    _health_chip.min_value = health_bar.min_value
    _health_chip.max_value = health_bar.max_value
    # Sin paso: baja suave entre cuartos de corazón.
    _health_chip.step = 0.0
    _health_chip.value = health_bar.value
    raiz.add_child(_health_chip)
    raiz.move_child(_health_chip, health_bar.get_index())
    health_bar.texture_under = null


func _on_key_changed(_has_key: bool) -> void:
    key_icon.visible = GameManager.has_any_key()


func _on_named_key_changed(_key_id: String, _has_key: bool) -> void:
    key_icon.visible = GameManager.has_any_key()


func _on_coins_changed(value: int) -> void:
    _target_coins = value
    # Al cargar, y al gastar en la tienda, el número cambia de golpe.
    if _shown_coins < 0:
        _coin_icon_base_y = coins_icon.position.y
    if _shown_coins < 0 or value < _shown_coins:
        _set_shown_coins(value)
        return
    # Reparte la subida: una moneda cada coin_tick_time, o más deprisa si son
    # muchas, para no pasar de coin_count_max_time.
    var gap := value - _shown_coins
    if gap > 0:
        _coin_tick_interval = minf(coin_tick_time, coin_count_max_time / float(gap))
        if _coin_tick_left <= 0.0:
            _coin_tick_left = minf(_coin_tick_interval, 0.03)


## Avanza el contador con el tiempo real: la cámara lenta de los jefes no lo
## frena.
func _update_coin_counter(delta: float) -> void:
    if _shown_coins < 0 or _shown_coins >= _target_coins:
        return
    var real_delta := delta / maxf(Engine.time_scale, 0.01)
    _coin_tick_left -= real_delta
    var ticks := 0
    while _coin_tick_left <= 0.0 and _shown_coins + ticks < _target_coins:
        ticks += 1
        _coin_tick_left += _coin_tick_interval
    if ticks > 0:
        _set_shown_coins(_shown_coins + ticks)
        _pop_coin_counter()


func _set_shown_coins(value: int) -> void:
    _shown_coins = value
    coins_label.text = str(value)


func _pop_coin_counter() -> void:
    if _coin_tick_tween != null:
        _coin_tick_tween.kill()
    coins_icon.position.y = _coin_icon_base_y - 1.0
    coins_label.modulate = coin_tick_color
    _coin_tick_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
    _coin_tick_tween.tween_property(coins_icon, "position:y", _coin_icon_base_y, 0.08).set_delay(0.05)
    _coin_tick_tween.tween_property(coins_label, "modulate", Color.WHITE, 0.18)


func _on_potions_changed(value: int) -> void:
    potions_label.text = "%d  [C]" % value


func _on_ability_unlocked(ability_id: String) -> void:
    if _ability_notice_tween != null:
        _ability_notice_tween.kill()
    show_story_notice("NUEVA HABILIDAD: %s" % GameManager.get_ability_name(ability_id).to_upper(), GameManager.get_ability_hint(ability_id))


func _on_found_upgrade_collected(upgrade_id: String) -> void:
    var definition: Dictionary = GameManager.FOUND_UPGRADE_DEFINITIONS.get(upgrade_id, {})
    show_story_notice("MEJORA: %s" % String(definition.get("name", upgrade_id)).to_upper(), String(definition.get("hint", "")))


func _on_life_fragment_collected(_fragment_id: String, count: int, completed: bool) -> void:
    var body: String = "+1 CORAZÓN DE VIDA MÁXIMA" if completed else ""
    show_story_notice("FRAGMENTO DE VIDA %d/%d" % [count, GameManager.LIFE_FRAGMENTS_PER_HEART], body)


func show_story_notice(title: String, body: String) -> void:
    if _ability_notice == null:
        _build_ability_notice()
    if _ability_notice_tween != null:
        _ability_notice_tween.kill()
    _ability_notice.text = "%s\n%s" % [title, body]
    _ability_notice.visible = true
    _ability_notice.modulate.a = 1.0
    _ability_notice_tween = create_tween()
    _ability_notice_tween.tween_interval(3.2)
    _ability_notice_tween.tween_property(_ability_notice, "modulate:a", 0.0, 0.5)
    _ability_notice_tween.tween_callback(_ability_notice.hide)


func _on_sword_mission_changed(started: bool, completed: bool) -> void:
    if _mission_panel == null:
        return
    _mission_panel.visible = started and not completed
    if _mission_label != null:
        _mission_label.text = "%s\n%s" % [GameManager.SWORD_MISSION_TITLE, GameManager.SWORD_MISSION_DESCRIPTION]


func _build_mission_panel() -> void:
    _mission_panel = PanelContainer.new()
    _mission_panel.name = "ObjetivoPrincipal"
    _mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _mission_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    _mission_panel.position = Vector2(6.0, 30.0)
    _mission_panel.size = Vector2(198.0, 56.0)
    _mission_panel.custom_minimum_size = Vector2(190.0, 0.0)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.015, 0.02, 0.035, 0.78)
    panel_style.content_margin_left = 5.0
    panel_style.content_margin_right = 5.0
    panel_style.content_margin_top = 3.0
    panel_style.content_margin_bottom = 3.0
    _mission_panel.add_theme_stylebox_override("panel", panel_style)
    _mission_label = Label.new()
    _mission_label.name = "Texto"
    _mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _mission_label.add_theme_font_size_override("font_size", 7)
    _mission_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.68))
    _mission_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
    _mission_label.add_theme_constant_override("outline_size", 2)
    _mission_panel.add_child(_mission_label)
    add_child(_mission_panel)


func _build_ability_notice() -> void:
    _ability_notice = Label.new()
    _ability_notice.name = "AvisoHabilidad"
    _ability_notice.visible = false
    _ability_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _ability_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    _ability_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _ability_notice.offset_top = 64.0
    _ability_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ability_notice.add_theme_font_size_override("font_size", 8)
    _ability_notice.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0))
    _ability_notice.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
    _ability_notice.add_theme_constant_override("outline_size", 3)
    add_child(_ability_notice)
