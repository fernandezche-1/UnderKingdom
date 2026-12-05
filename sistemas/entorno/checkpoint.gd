extends Area2D
class_name UnderkingdomCheckpoint

## Checkpoint genérico. Al tocarlo, el Player guarda aquí su punto de
## reaparición: al morir, el mapa se recarga y vuelve a este punto.
## El nodo se coloca donde debe quedar el Player al reaparecer.
##
## La fogata (P80, sección 12): el constructor dibuja una fogata (pieza 27,4
## del atlas) en la celda del checkpoint. Al cargar, el checkpoint quita esa
## pieza y pone la suya: apagada (troncos con brasas) hasta que el Player la
## toca por primera vez en la partida; entonces prende, con una luz que crece,
## chispas y el sonido del checkpoint, y se queda encendida
## (GameManager.light_checkpoint). La luz la lleva el checkpoint, con los
## ajustes de la ambientación del mapa; sin ambientación, solo el dibujo.
## Un checkpoint sin fogata debajo (los puestos a mano) no cambia.

## Pieza de la fogata en el atlas: la misma en todos los tilesets (filas 0-15).
const FOGATA_TILE := Vector2i(27, 4)
## Cuadros apagada (0-1) y prendiendo (2-6), de herramientas/efectos/generar_fogata.py.
const FOGATA_SHEET := "res://graficos/efectos/fogata_checkpoint.png"
const FOGATA_SIZE := 16
const EMBER_FRAMES := [0, 1]
const IGNITE_FRAMES := [2, 3, 4, 5, 6]
## Filas por encima y por debajo del nodo donde se busca la fogata.
const FOGATA_SEARCH_ROWS := [0, 1, -1, 2, 3]

@export var respawn_offset: Vector2 = Vector2.ZERO
@export var message: String = "PUNTO DE CONTROL"

@export_group("Fogata (P80)")
@export var fogata_enabled: bool = true
## Luz de las brasas mientras está apagada.
@export var ember_color: Color = Color(1.0, 0.32, 0.12)
@export_range(8, 64, 4) var ember_light_radius: int = 24
@export_range(0.0, 2.0, 0.05) var ember_light_energy: float = 0.5
@export_range(1.0, 8.0, 0.5) var ember_fps: float = 3.0
## Al prender, la luz crece y se pasa de largo (tamaño y energía del pico)
## antes de quedarse como la de una fogata.
@export_range(1.0, 2.0, 0.05) var ignite_peak_scale: float = 1.3
@export_range(0.0, 3.0, 0.05) var ignite_peak_energy: float = 1.9
@export_range(0.05, 1.0, 0.05) var ignite_grow_time: float = 0.35
@export_range(0.1, 2.0, 0.05) var ignite_settle_time: float = 0.7
@export_range(4.0, 24.0, 1.0) var ignite_fps: float = 12.0
@export var spark_color: Color = Color(1.0, 0.62, 0.25)
@export_range(0, 40) var spark_amount: int = 18
@export var spark_color_peak: Color = Color(1.0, 0.86, 0.5)
@export_range(0, 40) var spark_amount_peak: int = 10

static var _frames_cache: Dictionary = {}

var _activated: bool = false
var _checkpoint_id: String = ""
var _fire: AnimatedSprite2D = null
var _ambience: UnderkingdomMapAmbience = null
var _light: PointLight2D = null
var _halo: Sprite2D = null
## [color, radio, energía, parpadea] de la fogata encendida (map_ambience).
var _lit_preset: Array = []
var _lit: bool = false
var _light_tween: Tween = null
var _time: float = 0.0
var _phase: float = 0.0


func _enter_tree() -> void:
	# La pieza se quita antes de que la ambientación busque sus luces (en su
	# _ready): así no le pone la suya.
	if _fire == null and fogata_enabled:
		_take_over_fogata()


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if _fire == null:
		set_process(false)
		return
	_phase = randf() * TAU
	_ambience = _find_ambience()
	if _ambience != null and _ambience.tile_lights_enabled:
		_lit_preset = UnderkingdomMapAmbience.DECOR_LIGHTS[FOGATA_TILE]
		_light = _ambience.make_light(_lit_preset[0], _lit_preset[1], _lit_preset[2])
		_light.position = _fire.position
		add_child(_light)
		_halo = _ambience.make_halo(_lit_preset[0], _lit_preset[1])
		if _halo != null:
			_halo.position = _fire.position
			add_child(_halo)
	if _lit:
		_show_lit()
	else:
		_show_embers()


func _process(delta: float) -> void:
	_time += delta
	if _light == null or (_light_tween != null and _light_tween.is_valid()):
		return
	var factor := 1.0
	if _lit:
		var wave: float = sin(_time * 7.0 + _phase) * 0.6 + sin(_time * 13.0 + _phase * 1.7) * 0.4
		factor = 1.0 + wave * _ambience.flicker_amount
		_light.energy = float(_lit_preset[2]) * factor
	else:
		# Las brasas laten despacio.
		factor = 1.0 + sin(_time * 2.5 + _phase) * 0.25
		_light.energy = ember_light_energy * factor
	if _halo != null:
		_halo.self_modulate.a = _halo_alpha() * factor


func _on_body_entered(body: Node2D) -> void:
	if _activated or not body.is_in_group("player"):
		return
	_activated = true
	var point := global_position + respawn_offset
	# Tras reaparecer aquí no se repite el aviso.
	var already_saved := GameManager.respawn_position == point
	if body.has_method("set_spawn_point"):
		body.call("set_spawn_point", point)
	var ignited := _fire != null and not _lit and GameManager.light_checkpoint(_get_checkpoint_id())
	GameManager.save_checkpoint(body, _get_checkpoint_id(), point)
	if ignited:
		_ignite()
	elif _fire != null and not already_saved:
		_flare()
	if ignited or not already_saved:
		GameAudio.for_actor(&"punto_control", self)
	if not already_saved and message != "":
		_show_message()


## Vuelve a dejarla apagada (Modo dev, "Apagar fogatas").
func put_out() -> void:
	if _fire == null:
		return
	_lit = false
	_activated = false
	_show_embers()


func is_lit() -> bool:
	return _lit


func _get_checkpoint_id() -> String:
	if _checkpoint_id.is_empty():
		_checkpoint_id = "%s|%s" % [GameManager.persistent_scene_path(_scene_root().scene_file_path), get_path()]
	return _checkpoint_id


## La escena del mapa: el antepasado que cuelga de la raíz. En _enter_tree
## current_scene puede no estar puesta aún.
func _scene_root() -> Node:
	var node: Node = self
	while node.get_parent() != null and node.get_parent() != get_tree().root:
		node = node.get_parent()
	return node


func _find_ambience() -> UnderkingdomMapAmbience:
	var root := owner if owner != null else _scene_root()
	for child: Node in root.get_children():
		if child is UnderkingdomMapAmbience:
			return child as UnderkingdomMapAmbience
	return null


## Busca la fogata en la columna del nodo, la quita del mapa y pone el sprite.
## Las cuentas van en coordenadas de la escena, sin global_position: en
## _enter_tree la capa puede no estar aún en el árbol.
func _take_over_fogata() -> void:
	var root := owner if owner != null else _scene_root()
	var layer := root.get_node_or_null("Decorado") as TileMapLayer
	if layer == null or layer.tile_set == null:
		return
	var in_root := _position_in(root)
	if is_nan(in_root.x):
		return
	var start := layer.local_to_map(layer.transform.affine_inverse() * in_root)
	for dy: int in FOGATA_SEARCH_ROWS:
		var cell := start + Vector2i(0, dy)
		if layer.get_cell_atlas_coords(cell) != FOGATA_TILE:
			continue
		var source := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if source == null or source.texture == null:
			return
		var frames := _sprite_frames(source)
		if frames == null:
			return
		var cell_center := layer.transform * layer.map_to_local(cell)
		layer.erase_cell(cell)
		_fire = AnimatedSprite2D.new()
		_fire.name = "Fogata"
		_fire.sprite_frames = frames
		_fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_fire.z_index = layer.z_index
		_fire.z_as_relative = false
		_fire.position = (cell_center - in_root).round()
		_fire.animation_finished.connect(_on_fire_animation_finished)
		add_child(_fire)
		_lit = GameManager.is_checkpoint_lit(_get_checkpoint_id())
		return


## Posición del checkpoint en las coordenadas de root (NAN si no cuelga de él).
func _position_in(root: Node) -> Vector2:
	var transform_ := transform
	var node := get_parent()
	while node != root:
		if node == null:
			return Vector2(NAN, NAN)
		if node is Node2D:
			transform_ = (node as Node2D).transform * transform_
		node = node.get_parent()
	return transform_.origin


## Apagada y prendiendo de la hoja; encendida, los cuadros de la pieza animada
## del atlas del mapa, con su velocidad.
func _sprite_frames(source: TileSetAtlasSource) -> SpriteFrames:
	var key := source.texture.resource_path
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sheet := load(FOGATA_SHEET) as Texture2D
	if sheet == null:
		return null
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_sheet_animation(frames, &"apagada", sheet, EMBER_FRAMES, ember_fps, true)
	_add_sheet_animation(frames, &"prende", sheet, IGNITE_FRAMES, ignite_fps, false)
	frames.add_animation(&"encendida")
	frames.set_animation_loop(&"encendida", true)
	var count := source.get_tile_animation_frames_count(FOGATA_TILE)
	var duration := 0.0
	for frame: int in count:
		var atlas := AtlasTexture.new()
		atlas.atlas = source.texture
		atlas.region = Rect2(source.get_tile_texture_region(FOGATA_TILE, frame))
		frames.add_frame(&"encendida", atlas)
		duration += source.get_tile_animation_frame_duration(FOGATA_TILE, frame)
	var speed := source.get_tile_animation_speed(FOGATA_TILE)
	frames.set_animation_speed(&"encendida", float(count) * speed / duration if duration > 0.0 else 8.0)
	_frames_cache[key] = frames
	return frames


static func _add_sheet_animation(frames: SpriteFrames, animation: StringName, sheet: Texture2D,
		indices: Array, fps: float, loop: bool) -> void:
	frames.add_animation(animation)
	frames.set_animation_loop(animation, loop)
	frames.set_animation_speed(animation, fps)
	for index: int in indices:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(index * FOGATA_SIZE, 0, FOGATA_SIZE, FOGATA_SIZE)
		frames.add_frame(animation, atlas)


func _on_fire_animation_finished() -> void:
	if _fire.animation == &"prende":
		_fire.play(&"encendida")


func _show_embers() -> void:
	_kill_light_tween()
	_fire.play(&"apagada")
	if _light != null:
		_light.color = ember_color
		_light.texture_scale = float(ember_light_radius) / float(_lit_preset[1])
		_light.energy = ember_light_energy
	_set_halo_radius(float(ember_light_radius))
	set_process(_light != null)


func _show_lit() -> void:
	_kill_light_tween()
	_fire.play(&"encendida")
	if _light != null:
		_light.color = _lit_preset[0]
		_light.texture_scale = 1.0
		_light.energy = _lit_preset[2]
	_set_halo_radius(float(_lit_preset[1]) if not _lit_preset.is_empty() else 0.0)
	set_process(_light != null and _ambience.flicker_amount > 0.0)


## Prende: la llama crece y se pasa de largo, la luz crece con ella y saltan
## chispas; luego todo se asienta en la fogata de siempre.
func _ignite() -> void:
	_lit = true
	_fire.play(&"prende")
	var flame := _fire.global_position + Vector2(0.0, -2.0)
	UnderkingdomCombatFX.sparkle_burst(self, flame, spark_color, spark_amount)
	var sparks := create_tween()
	sparks.tween_interval(ignite_grow_time)
	sparks.tween_callback(func() -> void:
		UnderkingdomCombatFX.sparkle_burst(self, flame + Vector2(0.0, -4.0), spark_color_peak, spark_amount_peak))
	if _light == null:
		return
	_kill_light_tween()
	set_process(true)
	var radius := float(_lit_preset[1])
	_light_tween = create_tween()
	_light_tween.set_parallel(true)
	_light_tween.tween_property(_light, "texture_scale", ignite_peak_scale, ignite_grow_time) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_light_tween.tween_property(_light, "energy", ignite_peak_energy, ignite_grow_time)
	_light_tween.tween_property(_light, "color", _lit_preset[0], ignite_grow_time)
	_light_tween.tween_method(_set_halo_radius, float(ember_light_radius), radius * ignite_peak_scale, ignite_grow_time) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_light_tween.chain().tween_property(_light, "texture_scale", 1.0, ignite_settle_time).set_trans(Tween.TRANS_SINE)
	_light_tween.tween_property(_light, "energy", float(_lit_preset[2]), ignite_settle_time).set_trans(Tween.TRANS_SINE)
	_light_tween.tween_method(_set_halo_radius, radius * ignite_peak_scale, radius, ignite_settle_time).set_trans(Tween.TRANS_SINE)
	_light_tween.chain().tween_callback(func() -> void:
		_light_tween = null
		_show_lit())


## Ya encendida, al volver a tocarla: un avivón corto.
func _flare() -> void:
	UnderkingdomCombatFX.sparkle_burst(self, _fire.global_position + Vector2(0.0, -2.0), spark_color, 6)
	if _light == null:
		return
	_kill_light_tween()
	_light_tween = create_tween()
	_light_tween.tween_property(_light, "energy", float(_lit_preset[2]) * 1.5, 0.12)
	_light_tween.tween_property(_light, "energy", float(_lit_preset[2]), 0.4).set_trans(Tween.TRANS_SINE)


func _kill_light_tween() -> void:
	if _light_tween != null and _light_tween.is_valid():
		_light_tween.kill()
	_light_tween = null


## El halo crece a saltos de 2 px: cada tamaño es una textura de anillos.
func _set_halo_radius(radius: float) -> void:
	if _halo == null or radius <= 0.0:
		return
	_halo.texture = _ambience.halo_texture(int(radius / 2.0) * 2)
	_halo.self_modulate.a = _halo_alpha()


## Brillo del halo: el de la ambientación, a la mitad con las brasas y más
## fuerte mientras prende.
func _halo_alpha() -> float:
	if _ambience == null:
		return 0.0
	if not _lit:
		return _ambience.halo_strength * 0.5
	if _light_tween != null and _light_tween.is_valid() and _light != null:
		return _ambience.halo_strength * clampf(_light.energy / float(_lit_preset[2]), 1.0, 2.0)
	return _ambience.halo_strength


func _show_message() -> void:
	var label := Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 12)
	label.position = Vector2(-60, -48)
	add_child(label)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", -60.0, 1.2)
	tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.6)
	tween.chain().tween_callback(label.queue_free)
