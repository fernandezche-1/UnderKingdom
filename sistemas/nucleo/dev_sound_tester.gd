extends Control
class_name UnderkingdomDevSoundTester

## Probador de sonidos (P78), parte del Modo dev: con M se pausa el juego y se
## escucha cada sonido de herramientas/sonido/sonidos.json: el sintetizado, el
## de ElevenLabs ya integrado (audio/elevenlabs/) y las tomas sin elegir
## (sonidos_tomas/, fuera de git, que se cargan sin importar). Las elecciones
## van a sonidos_tomas/elecciones.md; "aplica las elecciones de sonido" las
## integra con sonidos.py aplicar.
##
## Teclas: izquierda/derecha cambian de lote, arriba/abajo de sonido. 1 el
## sintetizado, 2 el integrado (cada pulsación, la variante siguiente), 3-9 las
## tomas 1-7, Espacio repite. Enter elige la toma que suena, R pide rehacer el
## sonido con una nota. M o Esc cierra. Lo crea y lo maneja dev_mode.gd.

const DATA_FILE := "res://herramientas/sonido/sonidos.json"
const TAKES_DIR := "res://sonidos_tomas"
const CHOICES_FILE := "elecciones.md"
const FONT_SIZE: int = 8
const VISIBLE_ROWS: int = 13
const COLOR_TEXT := Color(0.92, 0.92, 0.92)
const COLOR_DIM := Color(0.6, 0.6, 0.66)
const COLOR_SELECTED := Color(1.0, 0.85, 0.45)
const COLOR_HINT := Color(0.55, 1.0, 0.55)
## Bus y volumen de cada carpeta, los mismos que usa GameAudio al tocarlos.
const FOLDER_MIX := {
    "efectos": [&"Efectos", -9.0], "efectos/enemigos": [&"Efectos", -12.0],
    "interfaz": [&"Interfaz", -11.0], "dialogos": [&"Dialogos", -13.0],
    "musica": [&"Musica", -11.0], "ambiente": [&"Ambiente", -13.5],
}

var _open: bool = false
var _lots: Array = []
var _sounds: Array = []
var _lot_index: int = 0
var _sound_index: int = 0
var _variant_cursor: int = 0
## Lo último que sonó: "original", "nuevo" o "toma", y el número de toma.
var _last_kind: String = ""
var _last_take: int = 0
var _last_stream: AudioStream
var _status: String = ""
var _panel: PanelContainer
var _title: Label
var _rows: Label
var _detail: Label
var _hint: Label
var _line: LineEdit
var _audio: AudioStreamPlayer


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visible = false
    _build_ui()
    _audio = AudioStreamPlayer.new()
    _audio.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_audio)


func is_open() -> bool:
    return _open


func open_tester() -> void:
    if _open or get_tree().current_scene == null:
        return
    if not _load_data():
        return
    _open = true
    visible = true
    get_tree().paused = true
    GameAudio.pause_zone_audio(true)
    GameAudio.refresh_replacements()
    _status = ""
    _refresh()


func close_tester() -> void:
    if not _open:
        return
    _open = false
    visible = false
    _audio.stop()
    _line.release_focus()
    _line.visible = false
    GameAudio.pause_zone_audio(false)
    get_tree().paused = false
    for action: StringName in [&"jump", &"attack", &"defend", &"interact"]:
        Input.action_release(action)


## Entrada con el probador abierto: dev_mode.gd la pasa aquí desde su _input.
func handle_input(event: InputEvent) -> void:
    var key_event := event as InputEventKey
    if key_event == null or not key_event.pressed:
        if key_event != null:
            get_viewport().set_input_as_handled()
        return
    if _line.visible:
        # Escribiendo la nota de "rehacer": las teclas son de la caja de texto.
        if key_event.keycode == KEY_ESCAPE:
            _line.visible = false
            _line.release_focus()
            get_viewport().set_input_as_handled()
        return
    get_viewport().set_input_as_handled()
    if key_event.echo and key_event.keycode not in [KEY_UP, KEY_DOWN]:
        return
    match key_event.physical_keycode:
        KEY_ESCAPE, KEY_M:
            close_tester()
            return
        KEY_LEFT:
            _change_lot(-1)
        KEY_RIGHT:
            _change_lot(1)
        KEY_UP:
            _change_sound(-1)
        KEY_DOWN:
            _change_sound(1)
        KEY_1:
            _play_original()
        KEY_2:
            _play_replacement()
        KEY_SPACE:
            _replay()
        KEY_ENTER, KEY_KP_ENTER:
            _choose_take()
        KEY_R:
            _ask_redo()
        _:
            var take := int(key_event.physical_keycode) - int(KEY_2)
            if take >= 1 and take <= 7:
                _play_take(take)
    _refresh()


# --- Datos -------------------------------------------------------------------

func _load_data() -> bool:
    var text := FileAccess.get_file_as_string(DATA_FILE)
    var data: Variant = JSON.parse_string(text)
    if not data is Dictionary:
        push_warning("Probador de sonidos: no se pudo leer %s." % DATA_FILE)
        return false
    _lots = (data as Dictionary).get("lotes", [])
    var all_sounds: Array = (data as Dictionary).get("sonidos", [])
    _sounds.clear()
    for lot: Dictionary in _lots:
        var group: Array = []
        for sound: Dictionary in all_sounds:
            if int(sound.lote) == int(lot.lote):
                group.append(sound)
        _sounds.append(group)
    _lot_index = clampi(_lot_index, 0, maxi(_lots.size() - 1, 0))
    _sound_index = clampi(_sound_index, 0, maxi(_current_group().size() - 1, 0))
    return not _lots.is_empty()


func _current_group() -> Array:
    return _sounds[_lot_index] if _lot_index < _sounds.size() else []


func _current() -> Dictionary:
    var group := _current_group()
    return group[_sound_index] if _sound_index < group.size() else {}


func _key(sound: Dictionary) -> String:
    return "%s/%s" % [sound.carpeta, sound.id]


func _takes(sound: Dictionary) -> PackedStringArray:
    var found := PackedStringArray()
    var dir := DirAccess.open(ProjectSettings.globalize_path("%s/%s" % [TAKES_DIR, _key(sound)]))
    if dir == null:
        return found
    for file in dir.get_files():
        if file.begins_with("toma") and file.ends_with(".wav"):
            found.append(file)
    # toma10 va después de toma9.
    var numbers: Array[int] = []
    for file in found:
        numbers.append(int(file.trim_prefix("toma").trim_suffix(".wav")))
    numbers.sort()
    found.clear()
    for number in numbers:
        found.append("toma%d.wav" % number)
    return found


func _state(sound: Dictionary) -> String:
    var parts := PackedStringArray()
    var replacements := GameAudio.replacement_paths(String(sound.carpeta), StringName(sound.id))
    var wanted := int(sound.get("variantes", 1))
    if not replacements.is_empty():
        parts.append("nuevo %d/%d" % [replacements.size(), wanted])
    var takes := _takes(sound).size()
    if takes > 0:
        parts.append("%d tomas" % takes)
    if not ResourceLoader.exists(GameAudio.original_path(String(sound.carpeta), StringName(sound.id))):
        parts.append("sin sintetizado")
    if not bool(sound.get("conectado", true)):
        parts.append("sin conectar")
    return ", ".join(parts) if not parts.is_empty() else "sintetizado"


# --- Acciones ----------------------------------------------------------------

func _change_lot(step: int) -> void:
    _lot_index = posmod(_lot_index + step, _lots.size())
    _sound_index = 0
    _reset_selection()


func _change_sound(step: int) -> void:
    var group := _current_group()
    if group.is_empty():
        return
    _sound_index = posmod(_sound_index + step, group.size())
    _reset_selection()


func _reset_selection() -> void:
    _audio.stop()
    _variant_cursor = 0
    _last_kind = ""
    _last_stream = null
    _status = ""


func _play_original() -> void:
    var sound := _current()
    var path := GameAudio.original_path(String(sound.carpeta), StringName(sound.id))
    if not ResourceLoader.exists(path):
        _status = "No tiene sintetizado (es nuevo, del lote 3)."
        return
    _play(load(path) as AudioStream, sound, "original", 0, "Sintetizado")


func _play_replacement() -> void:
    var sound := _current()
    var paths := GameAudio.replacement_paths(String(sound.carpeta), StringName(sound.id))
    if paths.is_empty():
        _status = "Todavía no hay sonido de ElevenLabs integrado."
        return
    var index := _variant_cursor % paths.size()
    _variant_cursor += 1
    _play(load(paths[index]) as AudioStream, sound, "nuevo", 0,
        "ElevenLabs, variante %d de %d" % [index + 1, paths.size()])


func _play_take(number: int) -> void:
    var sound := _current()
    var file := "toma%d.wav" % number
    if not _takes(sound).has(file):
        _status = "No hay toma %d (procesar con sonidos.py procesar)." % number
        return
    var path := ProjectSettings.globalize_path("%s/%s/%s" % [TAKES_DIR, _key(sound), file])
    var stream := AudioStreamWAV.load_from_file(path)
    if stream == null:
        _status = "No se pudo cargar la toma %d." % number
        return
    _play(stream, sound, "toma", number, "Toma %d" % number)


func _play(stream: AudioStream, sound: Dictionary, kind: String, take: int, label: String) -> void:
    if stream == null:
        _status = "No se pudo cargar el sonido."
        return
    var mix: Array = FOLDER_MIX.get(String(sound.carpeta), [&"Efectos", -9.0])
    _audio.stop()
    _audio.bus = mix[0]
    _audio.volume_db = float(mix[1])
    _audio.stream = stream
    _audio.play()
    _last_kind = kind
    _last_take = take
    _last_stream = stream
    _status = "Suena: %s (%.2f s)" % [label, stream.get_length()]


func _replay() -> void:
    if _last_stream != null:
        _audio.stop()
        _audio.play()


func _choose_take() -> void:
    if _last_kind != "toma":
        _status = "Enter elige una toma: pulsa antes 3-9 para escucharla."
        return
    var sound := _current()
    var variant := _pending_choices(_key(sound)) + 1
    var wanted := int(sound.get("variantes", 1))
    if variant > wanted:
        _status = "Ya hay %d elegidas (pide %d). Para cambiar, borra la línea en %s." % [
            variant - 1, wanted, CHOICES_FILE]
        return
    _append_choice("- elegida: %s · toma %d · variante %d" % [_key(sound), _last_take, variant])
    _status = "Toma %d elegida como variante %d de %d." % [_last_take, variant, wanted]


func _ask_redo() -> void:
    _line.text = ""
    _line.visible = true
    _line.grab_focus()


func _on_redo_submitted(text: String) -> void:
    _line.visible = false
    _line.release_focus()
    var note := text.strip_edges()
    if note.is_empty():
        note = "sin nota"
    _append_choice("- rehacer: %s · %s" % [_key(_current()), note.replace("\n", " ")])
    _status = "Apuntado para rehacer."
    _refresh()


# --- Elecciones --------------------------------------------------------------

func _choices_path() -> String:
    return ProjectSettings.globalize_path("%s/%s" % [TAKES_DIR, CHOICES_FILE])


func _pending_choices(sound_key: String) -> int:
    if not FileAccess.file_exists(_choices_path()):
        return 0
    var text := FileAccess.get_file_as_string(_choices_path())
    var count := 0
    for line in text.split("\n"):
        if line.begins_with("- elegida: %s · " % sound_key) and not line.ends_with("· integrada"):
            count += 1
    return count


func _append_choice(line: String) -> void:
    var path := _choices_path()
    DirAccess.make_dir_recursive_absolute(path.get_base_dir())
    var ignore := path.get_base_dir().path_join(".gdignore")
    if not FileAccess.file_exists(ignore):
        FileAccess.open(ignore, FileAccess.WRITE)
    var is_new := not FileAccess.file_exists(path)
    var file := FileAccess.open(path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
    if file == null:
        _status = "No se pudo escribir %s." % path
        return
    if is_new:
        file.store_line("# Elecciones del probador de sonidos (P78)")
        file.store_line("")
        file.store_line("Las aplica \"sonidos.py aplicar\". Una línea se puede borrar a mano.")
        file.store_line("")
    file.seek_end()
    file.store_line(line)
    file.close()


# --- Interfaz ----------------------------------------------------------------

func _build_ui() -> void:
    _panel = PanelContainer.new()
    _panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
    _panel.offset_left = 6.0
    _panel.offset_top = 6.0
    _panel.custom_minimum_size = Vector2(300.0, 0.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.04, 0.04, 0.07, 0.92)
    style.border_color = Color(0.55, 1.0, 0.55, 0.6)
    style.set_border_width_all(1)
    style.set_content_margin_all(4.0)
    _panel.add_theme_stylebox_override("panel", style)
    add_child(_panel)

    var list := VBoxContainer.new()
    list.add_theme_constant_override("separation", 2)
    _panel.add_child(list)
    _title = _make_label(COLOR_HINT)
    _rows = _make_label(COLOR_TEXT)
    _detail = _make_label(COLOR_DIM)
    _detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _detail.custom_minimum_size = Vector2(300.0, 0.0)
    _hint = _make_label(COLOR_HINT)
    for label in [_title, _rows, _detail, _hint]:
        list.add_child(label)

    _line = LineEdit.new()
    _line.visible = false
    _line.placeholder_text = "Qué cambiar en este sonido (Enter guarda, Esc cancela)"
    _line.add_theme_font_size_override("font_size", FONT_SIZE)
    _line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    _line.offset_left = 4.0
    _line.offset_right = -4.0
    _line.offset_top = -18.0
    _line.offset_bottom = -4.0
    _line.text_submitted.connect(_on_redo_submitted)
    add_child(_line)


func _make_label(color: Color) -> Label:
    var label := Label.new()
    label.add_theme_font_size_override("font_size", FONT_SIZE)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.add_theme_constant_override("outline_size", 2)
    return label


func _refresh() -> void:
    if not _open or _lots.is_empty():
        return
    var lot: Dictionary = _lots[_lot_index]
    _title.text = "SONIDOS  < lote %d de %d: %s >   [M] cerrar" % [
        int(lot.lote), _lots.size(), String(lot.nombre)]
    var group := _current_group()
    var first := clampi(_sound_index - VISIBLE_ROWS / 2, 0, maxi(group.size() - VISIBLE_ROWS, 0))
    var lines := PackedStringArray()
    for index in range(first, mini(first + VISIBLE_ROWS, group.size())):
        var sound: Dictionary = group[index]
        var marker := ">" if index == _sound_index else " "
        lines.append("%s %s   %s" % [marker, _key(sound), _state(sound)])
    if first + VISIBLE_ROWS < group.size():
        lines.append("  ... %d más" % (group.size() - first - VISIBLE_ROWS))
    _rows.text = "\n".join(lines)
    var sound := _current()
    _detail.text = "%s\nVariantes: %d.  Se prueba: %s" % [
        String(sound.get("cuando", "")), int(sound.get("variantes", 1)), String(lot.get("prueba", ""))]
    var takes := _takes(sound).size()
    var keys := "1 sintetizado  2 nuevo"
    if takes > 0:
        keys += "  3-%d tomas" % (2 + mini(takes, 7))
    keys += "  Espacio repite  Enter elige  R rehacer"
    _hint.text = keys + ("\n" + _status if not _status.is_empty() else "")
