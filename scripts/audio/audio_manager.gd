extends Node
class_name UnderkingdomAudio

## Efectos de sonido (autoload `Sonido`, P76). Todo sonido se pide por su id:
##     UnderkingdomAudio.play(&"salto", global_position)
## La llamada es estática para que sirva también desde UnderkingdomCombatFX y
## desde escenas que se abren sin autoloads; sin el autoload no hace nada.
##
## Los sonidos salen de assets/sonidos/catalogo.json: herramientas/sonido/
## generar_registro.py escribe registro_sonidos.gd. Un id del catálogo sin
## tomas aprobadas todavía calla; un id que no está en el catálogo avisa una
## vez (es una errata en el código).
##
## También guarda el volumen de cada bus en user://ajustes.cfg y pone el sonido
## de mover y aceptar a todos los botones y deslizadores de los menús.

const REGISTRO := preload("res://scripts/audio/registro_sonidos.gd")
const SETTINGS_PATH: String = "user://ajustes.cfg"
const SECTION: String = "audio"
## Buses que el jugador puede ajustar en Opciones, con su nombre en pantalla.
const ADJUSTABLE_BUSES: Array[StringName] = [&"Master", &"Efectos", &"Interfaz"]
const POSITIONAL_VOICES: int = 16
const FLAT_VOICES: int = 6
const DEFAULT_INTERVAL: float = 0.04
## Tras aceptar en un menú, el foco que salta solo al abrirse otra página no
## suena a "mover".
const UI_MOVE_QUIET_AFTER_ACCEPT: float = 0.15
## Alcance de los sonidos con posición: más allá de esto, desde la cámara,
## no se oyen. La pantalla mide 480 de ancho.
const MAX_DISTANCE: float = 640.0

static var _instance: UnderkingdomAudio

var _positional: Array[AudioStreamPlayer2D] = []
var _flat: Array[AudioStreamPlayer] = []
var _next_positional: int = 0
var _next_flat: int = 0
var _streams: Dictionary = {}
var _last_play_msec: Dictionary = {}
var _warned: Dictionary = {}
var _ui_quiet_until_msec: int = 0


func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POSITIONAL_VOICES:
		var voice := AudioStreamPlayer2D.new()
		voice.name = "Posicional%d" % i
		voice.max_distance = MAX_DISTANCE
		voice.panning_strength = 0.5
		add_child(voice)
		_positional.append(voice)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Plana%d" % i
		add_child(voice)
		_flat.append(voice)
	_load_volumes()
	get_tree().node_added.connect(_on_node_added)
	# Los menús de los autoloads anteriores ya están en el árbol.
	_hook_existing_controls.call_deferred(get_tree().root)


## Suena el efecto `id`. Con `at`, desde ese punto del mapa; sin él (o si el
## catálogo lo marca sin posición, como los de la interfaz), igual en los dos
## oídos.
static func play(id: StringName, at: Vector2 = Vector2.INF) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance._play(id, at)


## Si `id` existe en el catálogo y tiene al menos una toma aprobada.
static func has_sound(id: StringName) -> bool:
	var entry: Dictionary = REGISTRO.SONIDOS.get(id, {})
	return not (entry.get("rutas", []) as Array).is_empty()


## Volumen lineal (0 a 1) de un bus.
static func get_volume(bus_name: StringName) -> float:
	var bus := AudioServer.get_bus_index(bus_name)
	return AudioServer.get_bus_volume_linear(bus) if bus >= 0 else 0.0


## Cambia el volumen lineal (0 a 1) de un bus y lo guarda.
static func set_volume(bus_name: StringName, value: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.0001)))
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION, String(bus_name), clampf(value, 0.0, 1.0))
	config.save(SETTINGS_PATH)


## Fila "Nombre  [deslizador]  80%" de Opciones para un bus, con el mismo
## aspecto que la de Volumen de los dos menús.
static func make_volume_row(label_text: String, bus_name: StringName) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "FilaVolumen%s" % bus_name
	row.add_theme_constant_override("separation", 6)

	var label := Label.new()
	label.text = label_text
	row.add_child(label)

	var slider := HSlider.new()
	slider.name = "Volumen%s" % bus_name
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var value_label := Label.new()
	value_label.name = "Valor"
	value_label.theme_type_variation = &"TextoTenue"
	value_label.custom_minimum_size.x = 24.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)

	var refresh := func() -> void:
		slider.set_value_no_signal(get_volume(bus_name))
		value_label.text = "%d%%" % roundi(slider.value * 100.0)
	refresh.call()
	slider.value_changed.connect(func(value: float) -> void:
		set_volume(bus_name, value)
		value_label.text = "%d%%" % roundi(value * 100.0)
	)
	# Al volver a mostrarse (otro menú pudo cambiarlo), lee el bus otra vez.
	row.visibility_changed.connect(refresh)
	if AudioServer.get_bus_index(bus_name) < 0:
		slider.editable = false
		slider.tooltip_text = "No existe el bus %s." % bus_name
	return row


func _play(id: StringName, at: Vector2) -> void:
	if not REGISTRO.SONIDOS.has(id):
		if not _warned.has(id):
			_warned[id] = true
			push_warning("[Sonido] '%s' no está en assets/sonidos/catalogo.json." % id)
		return
	var entry: Dictionary = REGISTRO.SONIDOS[id]
	var paths: Array = entry.get("rutas", [])
	if paths.is_empty():
		return

	var now := Time.get_ticks_msec()
	var interval := float(entry.get("intervalo", DEFAULT_INTERVAL))
	if now - int(_last_play_msec.get(id, -100000)) < int(interval * 1000.0):
		return
	_last_play_msec[id] = now

	var stream := _stream(String(paths[randi() % paths.size()]))
	if stream == null:
		return
	var pitch_spread := float(entry.get("tono_azar", 0.0))
	var pitch := 1.0 + randf_range(-pitch_spread, pitch_spread)
	var volume := float(entry.get("volumen_db", 0.0))
	var bus := StringName(entry.get("bus", &"Efectos"))

	if bool(entry.get("posicional", true)) and at != Vector2.INF:
		var voice := _positional[_next_positional]
		_next_positional = (_next_positional + 1) % _positional.size()
		voice.stop()
		voice.global_position = at
		_start(voice, stream, bus, volume, pitch)
	else:
		var flat_voice := _flat[_next_flat]
		_next_flat = (_next_flat + 1) % _flat.size()
		flat_voice.stop()
		_start(flat_voice, stream, bus, volume, pitch)


func _start(voice: Node, stream: AudioStream, bus: StringName, volume: float, pitch: float) -> void:
	voice.set("stream", stream)
	voice.set("bus", bus if AudioServer.get_bus_index(bus) >= 0 else &"Master")
	voice.set("volume_db", volume)
	voice.set("pitch_scale", maxf(pitch, 0.05))
	voice.call("play")


func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var stream := load(path) as AudioStream
	if stream == null and not _warned.has(path):
		_warned[path] = true
		push_warning("[Sonido] no se pudo cargar %s." % path)
	_streams[path] = stream
	return stream


func _load_volumes() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for bus_name in ADJUSTABLE_BUSES:
		var bus := AudioServer.get_bus_index(bus_name)
		if bus >= 0 and config.has_section_key(SECTION, String(bus_name)):
			var value := float(config.get_value(SECTION, String(bus_name), 1.0))
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.0001)))


func _hook_existing_controls(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_hook_existing_controls(child)


## Mover y aceptar en los menús. Un control con el metadato `sin_sonido` se
## queda callado.
func _on_node_added(node: Node) -> void:
	if not (node is BaseButton or node is Slider) or node.has_meta(&"sin_sonido"):
		return
	if node.has_meta(&"_sonido_conectado"):
		return
	node.set_meta(&"_sonido_conectado", true)
	var control := node as Control
	control.focus_entered.connect(_on_ui_focus)
	if node is BaseButton:
		(node as BaseButton).pressed.connect(_on_ui_accept)


func _on_ui_focus() -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	play(&"menu_mover")


func _on_ui_accept() -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(UI_MOVE_QUIET_AFTER_ACCEPT * 1000.0)
	play(&"menu_aceptar")
