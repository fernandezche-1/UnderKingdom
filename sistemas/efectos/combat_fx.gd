extends RefCounted
class_name UnderkingdomCombatFX

## Efectos visuales de combate (impacto, muerte, bloqueo, Guard Break, curación).
## Usa self_modulate para no pisar el parpadeo de invulnerabilidad ni el aviso
## de Ultimate, que trabajan sobre modulate.

const BLOCK_COLOR := Color(1.0, 1.0, 0.85)
const GUARD_BREAK_COLOR := Color(1.0, 0.72, 0.2)
const HEAL_COLOR := Color(0.45, 1.0, 0.5)
const HIT_COLOR := Color(1.0, 0.45, 0.4)
const PARRY_COLOR := Color(0.6, 0.95, 1.0)

## Efectos con sprites de los paquetes: hoja horizontal, ancho y alto de cada
## cuadro y cuadros por segundo. Se reproducen una vez y se borran solos.
const SPRITE_FX := {
    &"impacto": ["res://graficos/terceros/gothicvania/efectos/impacto.png", 31, 32, 18.0],
    &"muerte": ["res://graficos/terceros/gothicvania/efectos/muerte_enemigo.png", 48, 48, 14.0],
    &"recoger": ["res://graficos/terceros/super_gruta/recoger.png", 16, 16, 16.0],
    &"explosion_suelo": ["res://graficos/terceros/gothicvania/efectos/explosion_suelo.png", 112, 128, 14.0],
    # Polvo del Player (P80), dibujado por herramientas/efectos/generar_polvo.py.
    &"polvo_aterrizaje": ["res://graficos/efectos/polvo_aterrizaje.png", 48, 14, 16.0],
    &"polvo_salto": ["res://graficos/efectos/polvo_salto.png", 32, 14, 16.0],
    &"polvo_giro": ["res://graficos/efectos/polvo_giro.png", 24, 12, 16.0],
    # Muerte de los jefes (P80, sección 10), de herramientas/efectos/generar_explosion.py.
    &"explosion_jefe": ["res://graficos/efectos/explosion_jefe.png", 32, 32, 16.0],
    &"explosion_jefe_grande": ["res://graficos/efectos/explosion_jefe_grande.png", 64, 64, 14.0],
    # Aviso de ataque de los jefes (P83), de herramientas/efectos/generar_destello.py.
    &"destello_aviso": ["res://graficos/efectos/destello_aviso.png", 32, 32, 20.0],
    # Arco del tajo y chispas del golpe (P80, sección 14), de
    # herramientas/efectos/generar_tajo.py.
    &"tajo": ["res://graficos/efectos/tajo.png", 34, 60, 18.0],
    &"tajo_largo": ["res://graficos/efectos/tajo_largo.png", 42, 60, 18.0],
    &"chispas_abajo_1": ["res://graficos/efectos/chispas_abajo_1.png", 52, 32, 20.0],
    &"chispas_abajo_2": ["res://graficos/efectos/chispas_abajo_2.png", 52, 32, 20.0],
    &"chispas_arriba_1": ["res://graficos/efectos/chispas_arriba_1.png", 52, 32, 20.0],
    &"chispas_arriba_2": ["res://graficos/efectos/chispas_arriba_2.png", 52, 32, 20.0],
}

## Colores del polvo (los de generar_polvo.py: luz, medio y sombra).
const DUST_COLORS: Array[Color] = [
    Color8(232, 223, 206),
    Color8(186, 174, 154),
    Color8(128, 118, 104),
]

## Píxel de cada hoja que se pone sobre el punto pedido: el hombro en el arco
## del tajo y el punto del golpe en las chispas (los de generar_tajo.py).
const SLASH_ARC_PIVOT := Vector2i(2, 30)
const HIT_SPARKS_ORIGIN := Vector2i(6, 16)

## Estela del Player al rodar y en el dash en el aire (P80): copias del cuadro
## que se tiñen de este color y se desvanecen.
const AFTERIMAGE_COLOR := Color(0.45, 0.7, 1.0)
const AFTERIMAGE_SHADER_CODE := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.45, 0.7, 1.0, 1.0);
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(mix(texel.rgb, tint.rgb, 0.75), texel.a * COLOR.a);
}
"""

static var _sprite_frames_cache: Dictionary = {}
static var _unshaded_material: CanvasItemMaterial = null
static var _afterimage_shader: Shader = null
## Hitstop en curso: cuál es el último (cada uno suma 1) y cuándo termina
## (Time.get_ticks_msec).
static var _hit_stop_serial: int = 0
static var _hit_stop_active: bool = false
static var _hit_stop_until_msec: int = 0


## Hitstop: frena todo el juego (Engine.time_scale) durante duration segundos
## reales. Si ya hay uno más largo en curso, se queda ese. El temporizador es
## del SceneTree, así que la velocidad vuelve a 1 aunque el Player desaparezca
## o se cambie de mapa entretanto.
static func hit_stop(duration: float, time_scale: float = 0.05) -> void:
    var tree := Engine.get_main_loop() as SceneTree
    if duration <= 0.0 or tree == null:
        return
    var until := Time.get_ticks_msec() + int(duration * 1000.0)
    if _hit_stop_active and until <= _hit_stop_until_msec:
        return
    _hit_stop_active = true
    _hit_stop_until_msec = until
    _hit_stop_serial += 1
    var serial := _hit_stop_serial
    Engine.time_scale = clampf(time_scale, 0.0, 1.0)
    # Solo el último temporizador devuelve la velocidad: uno anterior que
    # termine antes no corta el hitstop que lo sustituyó.
    tree.create_timer(duration, true, false, true).timeout.connect(func() -> void:
        if serial == _hit_stop_serial:
            _hit_stop_active = false
            Engine.time_scale = 1.0
    )


## Destello corto y chispa en el enemigo que recibe un golpe del Player.
static func hit_flash(body: Node) -> void:
    if body == null:
        return
    _flash(body.get("sprite") as CanvasItem, HIT_COLOR, 0.12)
    if body is Node2D:
        play_sprite(body as Node2D, &"impacto", _body_center(body as Node2D))


## Explosión al morir, para enemigos sin animación de muerte.
static func death_puff(body: Node2D) -> void:
    play_sprite(body, &"muerte", _body_center(body))


## Destello al recoger una moneda o una poción.
static func pickup_sparkle(item: Node2D) -> void:
    play_sprite(item, &"recoger", item.global_position)


## Reproduce una vez un efecto de SPRITE_FX centrado en global_pos. Se cuelga
## de la escena, no de quien lo pide: así sobrevive si este desaparece.
## flip_h voltea el efecto (el polvo de giro sale hacia el otro lado).
## Devuelve el sprite creado (o null), por si hay que ajustarlo.
static func play_sprite(
    source: Node2D,
    fx_name: StringName,
    global_pos: Vector2,
    flip_h: bool = false,
    z: int = 20
) -> AnimatedSprite2D:
    if not is_instance_valid(source) or not source.is_inside_tree():
        return null
    var frames := _sprite_frames(fx_name)
    if frames == null:
        return null
    var fx := AnimatedSprite2D.new()
    fx.sprite_frames = frames
    fx.flip_h = flip_h
    fx.z_index = z
    var host := source.get_tree().current_scene
    if host == null:
        host = source.get_parent()
    host.add_child(fx)
    fx.global_position = global_pos.round()
    fx.animation_finished.connect(fx.queue_free)
    fx.play(&"fx")
    return fx


## Polvo con la base en feet_pos (los pies): la última fila de la hoja es el suelo.
static func play_dust(source: Node2D, fx_name: StringName, feet_pos: Vector2, flip_h: bool = false) -> void:
    if not SPRITE_FX.has(fx_name):
        return
    var data: Array = SPRITE_FX[fx_name]
    # El cuadro va centrado: se sube medio alto para apoyarlo en el suelo. Alto
    # par: el centro cae en un píxel entero.
    var height := int(data[2])
    play_sprite(source, fx_name, feet_pos.round() - Vector2(0.0, float(height) * 0.5), flip_h, 5)


## Granos de polvo que se sueltan de area (global) y caen, como de una
## puerta que tiembla (P80, sección 15): cuadrados de 1 o 2 px con los colores
## del polvo del Player, que caen acelerando y se apagan parpadeando.
static func dust_fall(source: Node2D, area: Rect2, count: int, fall: Vector2 = Vector2(24.0, 48.0)) -> void:
    if count <= 0 or not is_instance_valid(source) or not source.is_inside_tree():
        return
    var host := source.get_tree().current_scene
    if host == null:
        host = source.get_parent()
    for index in count:
        var speck := ColorRect.new()
        var side := 2.0 if randf() < 0.4 else 1.0
        speck.size = Vector2(side, side)
        speck.color = DUST_COLORS[randi() % DUST_COLORS.size()]
        speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
        speck.z_index = 6
        host.add_child(speck)
        var start := Vector2(
            randf_range(area.position.x, area.end.x - side),
            randf_range(area.position.y, area.end.y)
        ).round()
        speck.global_position = start
        var time := randf_range(0.45, 0.8)
        var drop := (start + Vector2(float(randi_range(-2, 2)), randf_range(fall.x, fall.y))).round()
        var tween := speck.create_tween()
        tween.tween_interval(randf_range(0.0, 0.2))
        tween.tween_property(speck, "global_position", drop, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        tween.parallel().tween_callback(speck.hide).set_delay(time * 0.85)
        tween.tween_callback(speck.queue_free)


## Arco del tajo (P80, sección 14): la media luna de "tajo" (o "tajo_largo")
## colgada de player, para que lo siga si se mueve durante el golpe, con su
## hombro en local_pivot. flip_h para el lado izquierdo; flip_v la vuelve tajo
## ascendente. speed_scale, la del ataque (la Ráfaga la acelera). Sin
## sombreado: se lee en las zonas oscuras. Devuelve el sprite (o null).
static func slash_arc(
    player: Node2D,
    local_pivot: Vector2,
    flip_h: bool,
    flip_v: bool,
    long: bool = false,
    speed_scale: float = 1.0
) -> AnimatedSprite2D:
    if not is_instance_valid(player) or not player.is_inside_tree():
        return null
    var fx_name := &"tajo_largo" if long else &"tajo"
    var fx := _anchored_sprite(fx_name, SLASH_ARC_PIVOT, flip_h, flip_v)
    if fx == null:
        return null
    # Delante del Player (su sprite va en 0, relativo).
    fx.z_index = 1
    fx.speed_scale = maxf(speed_scale, 0.01)
    player.add_child(fx)
    fx.position = local_pivot.round()
    fx.play(&"fx")
    return fx


## Chispas del golpe (P80, sección 14): saltan desde global_pos hacia delante
## (a la izquierda con flip_h), un poco hacia abajo o, con upward, hacia
## arriba. Una de las dos variantes al azar. Colgadas de la escena.
static func hit_sparks(source: Node2D, global_pos: Vector2, flip_h: bool, upward: bool = false) -> AnimatedSprite2D:
    if not is_instance_valid(source) or not source.is_inside_tree():
        return null
    var fx_name := StringName("chispas_%s_%d" % ["arriba" if upward else "abajo", randi_range(1, 2)])
    var fx := _anchored_sprite(fx_name, HIT_SPARKS_ORIGIN, flip_h, false)
    if fx == null:
        return null
    fx.z_index = 20
    var host := source.get_tree().current_scene
    if host == null:
        host = source.get_parent()
    host.add_child(fx)
    fx.global_position = global_pos.round()
    fx.play(&"fx")
    return fx


## Sprite de un efecto con el píxel anchor de la hoja en su origen, también
## volteado: se voltea alrededor de ese píxel. Se borra al acabar.
static func _anchored_sprite(fx_name: StringName, anchor: Vector2i, flip_h: bool, flip_v: bool) -> AnimatedSprite2D:
    var frames := _sprite_frames(fx_name)
    if frames == null:
        return null
    var data: Array = SPRITE_FX[fx_name]
    var size := Vector2(float(data[1]), float(data[2]))
    var fx := AnimatedSprite2D.new()
    fx.sprite_frames = frames
    fx.centered = false
    fx.flip_h = flip_h
    fx.flip_v = flip_v
    # Volteado, el píxel queda a la otra mano del origen: su borde derecho
    # (o el de abajo) sobre él.
    fx.offset = Vector2(
        -(size.x - float(anchor.x)) if flip_h else -float(anchor.x),
        -(size.y - float(anchor.y)) if flip_v else -float(anchor.y)
    )
    fx.material = _get_unshaded_material()
    fx.animation_finished.connect(fx.queue_free)
    return fx


static func _get_unshaded_material() -> CanvasItemMaterial:
    if _unshaded_material == null:
        _unshaded_material = CanvasItemMaterial.new()
        _unshaded_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    return _unshaded_material


## Copia del cuadro que muestra sprite, teñida y desvaneciéndose en duration.
## Va detrás del Player (z_index uno menos) y colgada de la escena.
static func afterimage(
    sprite: AnimatedSprite2D,
    color: Color = AFTERIMAGE_COLOR,
    alpha: float = 0.55,
    duration: float = 0.22
) -> void:
    if not is_instance_valid(sprite) or not sprite.is_inside_tree() or not sprite.is_visible_in_tree():
        return
    if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
        return
    var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
    if texture == null:
        return
    var ghost := Sprite2D.new()
    ghost.texture = texture
    ghost.centered = sprite.centered
    ghost.offset = sprite.offset
    ghost.flip_h = sprite.flip_h
    ghost.flip_v = sprite.flip_v
    ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    ghost.z_index = sprite.z_index - 1
    ghost.z_as_relative = false
    if _afterimage_shader == null:
        _afterimage_shader = Shader.new()
        _afterimage_shader.code = AFTERIMAGE_SHADER_CODE
    var material := ShaderMaterial.new()
    material.shader = _afterimage_shader
    material.set_shader_parameter(&"tint", color)
    ghost.material = material
    ghost.modulate = Color(1.0, 1.0, 1.0, alpha)
    var host := sprite.get_tree().current_scene
    if host == null:
        return
    host.add_child(ghost)
    ghost.global_transform = sprite.global_transform
    var tween := ghost.create_tween()
    tween.tween_property(ghost, "modulate:a", 0.0, duration)
    tween.tween_callback(ghost.queue_free)


static func _sprite_frames(fx_name: StringName) -> SpriteFrames:
    if _sprite_frames_cache.has(fx_name):
        return _sprite_frames_cache[fx_name]
    if not SPRITE_FX.has(fx_name):
        return null
    var data: Array = SPRITE_FX[fx_name]
    var sheet := load(data[0]) as Texture2D
    if sheet == null:
        return null
    var frames := SpriteFrames.new()
    frames.remove_animation(&"default")
    frames.add_animation(&"fx")
    frames.set_animation_loop(&"fx", false)
    frames.set_animation_speed(&"fx", data[3])
    var frame_size := Vector2i(data[1], data[2])
    for i in floori(float(sheet.get_width()) / frame_size.x):
        var atlas := AtlasTexture.new()
        atlas.atlas = sheet
        atlas.region = Rect2(Vector2(i * frame_size.x, 0), Vector2(frame_size))
        frames.add_frame(&"fx", atlas)
    _sprite_frames_cache[fx_name] = frames
    return frames


## Nube oscura al aparecer un enemigo de oleada o un jefe de arena.
static func spawn_puff(body: Node2D) -> void:
    _burst(body, Color(0.45, 0.35, 0.6), 18, 60.0, 180.0, 0.5, Vector2(0.0, -40.0))


## Parry: destello frío más fuerte que un bloqueo normal.
static func parry(body: Node2D, sprite: CanvasItem) -> void:
    _burst(body, PARRY_COLOR, 14, 110.0, 180.0, 0.35, Vector2.ZERO)
    _flash(sprite, PARRY_COLOR, 0.25)


static func block_spark(body: Node2D, sprite: CanvasItem) -> void:
    _burst(body, BLOCK_COLOR, 6, 45.0, 180.0, 0.25, Vector2(0.0, 120.0))
    _flash(sprite, BLOCK_COLOR, 0.12)


static func guard_break(body: Node2D, sprite: CanvasItem) -> void:
    _burst(body, GUARD_BREAK_COLOR, 18, 90.0, 180.0, 0.5, Vector2(0.0, 160.0))
    _flash(sprite, GUARD_BREAK_COLOR, 0.35)


static func heal(body: Node2D, sprite: CanvasItem) -> void:
    # Partículas que suben despacio, como un brillo de curación.
    _burst(body, HEAL_COLOR, 10, 28.0, 50.0, 0.6, Vector2(0.0, -40.0))
    _flash(sprite, HEAL_COLOR, 0.3)


## Destello de aviso (P83): una estrella que brilla en global_pos justo cuando
## un jefe empieza a preparar un ataque. La hoja es blanca y gris; color la
## tiñe (con valores por encima de 1 el centro queda blanco y los bordes toman
## el color).
static func attack_glint(source: Node2D, global_pos: Vector2, color: Color) -> void:
    var fx := play_sprite(source, &"destello_aviso", global_pos, false, 30)
    if fx != null:
        fx.modulate = color


## Chispas que suben desde global_pos, como el brillo de un cofre al abrirse.
static func sparkle_burst(source: Node2D, global_pos: Vector2, color: Color, amount: int = 14) -> void:
    if not is_instance_valid(source) or not source.is_inside_tree():
        return
    _burst_at(source, global_pos, color, amount, 42.0, 40.0, 0.75, Vector2(0.0, -24.0))


static func _burst(
    body: Node2D,
    color: Color,
    amount: int,
    speed: float,
    spread_degrees: float,
    lifetime: float,
    particle_gravity: Vector2
) -> void:
    if not is_instance_valid(body) or not body.is_inside_tree():
        return
    _burst_at(body, _body_center(body), color, amount, speed, spread_degrees, lifetime, particle_gravity)


static func _burst_at(
    body: Node2D,
    global_pos: Vector2,
    color: Color,
    amount: int,
    speed: float,
    spread_degrees: float,
    lifetime: float,
    particle_gravity: Vector2
) -> void:
    var particles := CPUParticles2D.new()
    particles.one_shot = true
    particles.emitting = false
    particles.amount = amount
    particles.lifetime = lifetime
    particles.explosiveness = 1.0
    particles.direction = Vector2.UP
    particles.spread = spread_degrees
    particles.initial_velocity_min = speed * 0.5
    particles.initial_velocity_max = speed
    particles.gravity = particle_gravity
    particles.scale_amount_min = 1.0
    particles.scale_amount_max = 2.0
    particles.z_index = 20

    var ramp := Gradient.new()
    ramp.set_color(0, color)
    ramp.set_color(1, Color(color, 0.0))
    particles.color_ramp = ramp

    # Se cuelga de la escena, no del personaje: así sobrevive si este muere.
    var host := body.get_tree().current_scene
    if host == null:
        host = body.get_parent()
    host.add_child(particles)
    particles.global_position = global_pos.round()
    particles.finished.connect(particles.queue_free)
    particles.emitting = true


static func _flash(sprite: CanvasItem, color: Color, duration: float) -> void:
    if not is_instance_valid(sprite):
        return
    sprite.self_modulate = color
    var tween := sprite.create_tween()
    tween.tween_property(sprite, "self_modulate", Color.WHITE, duration)


static func _body_center(body: Node2D) -> Vector2:
    var shape := body.get_node_or_null("CollisionShape2D") as Node2D
    if shape != null:
        return shape.global_position
    return body.global_position
