extends Control
class_name UnderkingdomDevNotes

## Notas de prueba (P74), parte del Modo dev: con N se pausa el juego, se
## señala con el ratón lo que se quiere cambiar y se escribe una nota. Cada
## nota se añade a notas_prueba/notas.md con la zona, la celda en piezas (las
## del ASCII), lo señalado (nodo, escena, letra del .txt si sale de la base) y
## una captura, para pedir después los cambios.
##
## Con el modo abierto: clic izquierdo señala, clic derecho marca un destino,
## Enter guarda y Esc cancela. Lo crea y lo maneja dev_mode.gd.

const T: float = 16.0
## Un área más grande que esto (en piezas, de ancho o de alto) no se señala:
## pasa a "Dentro de" (activadores de arenas, zonas oscuras, clima).
const BIG_AREA_TILES: float = 6.0
## Sin colisión bajo el ratón, se busca la escena más cercana hasta aquí (px).
const NEAR_PX: float = 12.0
const FONT_SIZE: int = 8
const NOTES_FILE := "notas.md"
const CAPTURES_DIR := "capturas"
## Letras del ASCII que no son una pieza colocada: al buscar la letra de una
## entidad se saltan.
const PLAIN_LETTERS := ".#"
const COLOR_HOVER := Color(1.0, 1.0, 1.0, 0.85)
const COLOR_SELECTED := Color(1.0, 0.85, 0.3)
const COLOR_TARGET := Color(0.35, 0.95, 1.0)
const COLOR_TEXT := Color(0.95, 0.95, 0.95)
const COLOR_HINT := Color(0.55, 1.0, 0.55)

## Carpeta de las notas; vacía, la de siempre (res://notas_prueba/ desde el
## editor, user://notas_prueba/ en un export). La prueba sin ventana la cambia.
var notes_dir: String = ""
## Lectura fija de la celda del Player y la del ratón (opción del Modo dev).
var show_coords: bool = false:
    set(value):
        show_coords = value
        _update_processing()
        queue_redraw()

var _open: bool = false
var _saving: bool = false
var _line: LineEdit
var _hover: Dictionary = {}
var _selected: Dictionary = {}
var _target: Dictionary = {}
var _last_hover_cell: Vector2i = Vector2i(-99999, -99999)

## Datos de la escena actual, leídos una vez por escena.
var _scene_path: String = ""
var _grid: PackedStringArray = []
var _txt_path: String = ""
var _base_paths: Dictionary = {}
var _original_positions: Dictionary = {}
var _instances: Array[Node2D] = []
var _areas: Array[Area2D] = []


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _line = LineEdit.new()
    _line.visible = false
    _line.placeholder_text = "Escribe la nota y pulsa Enter (Esc cancela)"
    _line.add_theme_font_size_override("font_size", FONT_SIZE)
    _line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    _line.offset_left = 4.0
    _line.offset_right = -4.0
    _line.offset_top = -18.0
    _line.offset_bottom = -4.0
    _line.text_submitted.connect(_on_text_submitted)
    add_child(_line)
    _update_processing()


func is_open() -> bool:
    return _open


func open_notes() -> void:
    if _open or get_tree().current_scene == null:
        return
    _refresh_scene_data()
    _open = true
    _selected = {}
    _target = {}
    _last_hover_cell = Vector2i(-99999, -99999)
    get_tree().paused = true
    _line.text = ""
    _line.visible = true
    _line.grab_focus()
    _update_hover()
    _update_processing()
    queue_redraw()


func close_notes() -> void:
    if not _open:
        return
    _open = false
    _line.release_focus()
    _line.visible = false
    get_tree().paused = false
    # Que las teclas y clics de la nota no queden como pulsados en el juego.
    for action: StringName in [&"jump", &"attack", &"defend", &"interact"]:
        Input.action_release(action)
    _update_processing()
    queue_redraw()


## Entrada con el modo abierto: dev_mode.gd la pasa aquí desde su _input. Las
## teclas que no se atienden siguen hasta la caja de texto.
func handle_input(event: InputEvent) -> void:
    if _saving:
        get_viewport().set_input_as_handled()
        return
    var key_event := event as InputEventKey
    if key_event != null:
        if key_event.pressed and key_event.keycode == KEY_ESCAPE:
            close_notes()
            get_viewport().set_input_as_handled()
        return
    var mouse_button := event as InputEventMouseButton
    if mouse_button != null:
        if mouse_button.pressed:
            if mouse_button.button_index == MOUSE_BUTTON_LEFT:
                select_world(mouse_world())
            elif mouse_button.button_index == MOUSE_BUTTON_RIGHT:
                target_world(mouse_world())
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseMotion:
        _update_hover()


## Señala lo que hay en un punto del mundo (o la celda, si no hay nada).
func select_world(world: Vector2) -> void:
    _selected = _describe_point(world)
    queue_redraw()


## Marca una celda de destino.
func target_world(world: Vector2) -> void:
    var cell := _cell_of_point(world)
    _target = {"cell": cell, "letter": _letter_at(cell)}
    queue_redraw()


func mouse_world() -> Vector2:
    return get_viewport().get_canvas_transform().affine_inverse() * get_local_mouse_position()


func _update_processing() -> void:
    set_process(_open or show_coords)


func _process(_delta: float) -> void:
    if _open:
        _update_hover()
    queue_redraw()


func _update_hover() -> void:
    var world := mouse_world()
    var cell := _cell_of_point(world)
    if cell == _last_hover_cell and not _hover.is_empty():
        return
    _last_hover_cell = cell
    _hover = _describe_point(world)
    queue_redraw()


# --- Qué hay en un punto ------------------------------------------------------

func _describe_point(world: Vector2) -> Dictionary:
    var info: Dictionary = {
        "world": world,
        "cell": _cell_of_point(world),
        "node": null,
        "inside": PackedStringArray(),
    }
    var scene := get_tree().current_scene
    if scene == null:
        return info
    var best: Node = null
    var best_area := INF
    var space := get_viewport().find_world_2d().direct_space_state
    var params := PhysicsPointQueryParameters2D.new()
    params.position = world
    params.collide_with_areas = true
    params.collide_with_bodies = true
    params.collision_mask = 0xFFFFFFFF
    var inside := PackedStringArray()
    for hit: Dictionary in space.intersect_point(params, 32):
        var collider := hit.get("collider") as CollisionObject2D
        if collider == null or not scene.is_ancestor_of(collider):
            continue
        var size := _shape_size(collider, int(hit.get("shape", 0)))
        var entity := _entity_of(collider, scene)
        if entity == null or entity.is_in_group("player"):
            continue
        if collider is Area2D and (size.x > BIG_AREA_TILES * T or size.y > BIG_AREA_TILES * T):
            continue
        var area := size.x * size.y
        if area < best_area:
            best_area = area
            best = entity
    if best == null:
        best = _nearest_instance(world)
    # Las áreas grandes se buscan a mano: muchas (los activadores de las
    # arenas) no tienen capa ni son monitorable, y la consulta no las ve.
    for area: Area2D in _areas:
        if not is_instance_valid(area) or not area.is_inside_tree():
            continue
        for shape_node: Node in area.get_children():
            var collision := shape_node as CollisionShape2D
            if collision == null or collision.shape == null:
                continue
            var rect := collision.shape.get_rect()
            var scale_abs := collision.global_transform.get_scale().abs()
            if rect.size.x * scale_abs.x <= BIG_AREA_TILES * T and rect.size.y * scale_abs.y <= BIG_AREA_TILES * T:
                continue
            if rect.has_point(collision.global_transform.affine_inverse() * world):
                inside.append(String(scene.get_path_to(area)))
                break
    info["inside"] = inside
    if best != null:
        info["node"] = best
        info["path"] = String(scene.get_path_to(best))
        info["name"] = String(best.name)
        info["scene_file"] = best.scene_file_path
        info["in_base"] = _base_paths.has(info["path"])
        var cell := _entity_cell(best, String(info["path"]))
        if bool(info["in_base"]):
            cell = _cell_with_letter(cell)
        info["entity_cell"] = cell
        info["letter"] = _letter_at(cell)
        if best is Node2D:
            info["position"] = (best as Node2D).global_position
    else:
        info["letter"] = _letter_at(info["cell"])
    return info


## Sube hasta la primera escena instanciada que contiene el colisionador; si no
## hay ninguna, es el propio colisionador. Los TileMapLayer no cuentan.
func _entity_of(collider: Node, scene: Node) -> Node:
    if collider is TileMapLayer:
        return null
    var node: Node = collider
    while node != null and node != scene:
        if not node.scene_file_path.is_empty():
            return node
        node = node.get_parent()
    return collider


func _shape_size(collider: CollisionObject2D, shape_index: int) -> Vector2:
    var owner_id := collider.shape_find_owner(shape_index)
    if owner_id < 0 or collider.shape_owner_get_shape_count(owner_id) == 0:
        return Vector2.ZERO
    var shape := collider.shape_owner_get_shape(owner_id, 0)
    if shape == null:
        return Vector2.ZERO
    var scale_abs := collider.global_transform.get_scale().abs()
    return shape.get_rect().size * scale_abs


func _nearest_instance(world: Vector2) -> Node2D:
    var best: Node2D = null
    var best_distance := NEAR_PX
    for node: Node2D in _instances:
        if not is_instance_valid(node) or not node.is_inside_tree() or not node.is_visible_in_tree():
            continue
        if node.is_in_group("player"):
            continue
        var distance := node.global_position.distance_to(world)
        if distance <= best_distance:
            best_distance = distance
            best = node
    return best


# --- Coordenadas --------------------------------------------------------------

func _cell_of_point(world: Vector2) -> Vector2i:
    return Vector2i(floori(world.x / T), floori(world.y / T))


## Celda de una entidad como la cuenta el constructor: x por su centro, y por
## el borde de abajo de su CollisionShape2D (los pies). Se usa la posición con
## la que se guardó en la escena, si la hay, para que un enemigo que se movió
## dé la celda de su letra.
func _entity_cell(node: Node, path: String) -> Vector2i:
    if not node is Node2D:
        return _cell_of_point(Vector2.ZERO)
    var node_2d := node as Node2D
    var origin: Vector2 = node_2d.global_position
    if _original_positions.has(path):
        var parent_2d := node_2d.get_parent() as Node2D
        var local: Vector2 = _original_positions[path]
        origin = parent_2d.to_global(local) if parent_2d != null else local
    var feet := 0.0
    var shape_node := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node != null and shape_node.shape is RectangleShape2D:
        feet = shape_node.position.y + (shape_node.shape as RectangleShape2D).size.y * 0.5
    elif shape_node != null and shape_node.shape is CapsuleShape2D:
        feet = shape_node.position.y + (shape_node.shape as CapsuleShape2D).height * 0.5
    if feet != 0.0:
        return Vector2i(floori(origin.x / T), floori((origin.y + feet - 0.5) / T))
    return _cell_of_point(origin)


## Si la celda no tiene letra propia, prueba la de abajo y la de arriba (cofres,
## checkpoints y objetos se colocan con otros desplazamientos).
func _cell_with_letter(cell: Vector2i) -> Vector2i:
    for offset: Vector2i in [Vector2i.ZERO, Vector2i.DOWN, Vector2i.UP]:
        var letter := _letter_at(cell + offset)
        if not letter.is_empty() and not PLAIN_LETTERS.contains(letter):
            return cell + offset
    return cell


func _letter_at(cell: Vector2i) -> String:
    if cell.y < 0 or cell.y >= _grid.size():
        return ""
    var row: String = _grid[cell.y]
    if cell.x < 0 or cell.x >= row.length():
        return ""
    return row[cell.x]


# --- Datos de la escena -------------------------------------------------------

func _refresh_scene_data() -> void:
    var scene := get_tree().current_scene
    var path := scene.scene_file_path
    if path != _scene_path:
        _scene_path = path
        _load_scene_tables(path)
    _instances.clear()
    _areas.clear()
    _collect_instances(scene, scene)


func _load_scene_tables(path: String) -> void:
    _grid = PackedStringArray()
    _txt_path = ""
    _base_paths.clear()
    _original_positions.clear()
    if path.is_empty():
        return
    var base_path := path.replace("_combate.tscn", ".tscn")
    if base_path != path and ResourceLoader.exists(base_path):
        _read_state(load(base_path) as PackedScene, true)
    _read_state(load(path) as PackedScene, base_path == path)
    # Los tiles_* están en la familia tng; la zona de pruebas y sus muestras, en tog/pruebas.
    var txt_name := base_path.get_file().get_basename()
    var family := "tng" if txt_name.begins_with("tiles_") else "tog/pruebas"
    var txt := "res://mapas/fuentes/%s/%s.txt" % [family, txt_name]
    if FileAccess.file_exists(txt):
        _txt_path = txt.trim_prefix("res://")
        var lines := FileAccess.get_file_as_string(txt).split("\n")
        for index: int in lines.size():
            if lines[index].strip_edges() == "---":
                _grid = lines.slice(index + 1)
                break


## Lee las rutas de nodo y las posiciones guardadas de una escena. Con
## `is_base`, sus rutas cuentan como "de la base" (salen del ASCII).
func _read_state(packed: PackedScene, is_base: bool) -> void:
    if packed == null:
        return
    var state := packed.get_state()
    for index: int in state.get_node_count():
        var node_path := String(state.get_node_path(index)).trim_prefix("./")
        if is_base:
            _base_paths[node_path] = true
        for property: int in state.get_node_property_count(index):
            if state.get_node_property_name(index, property) == &"position":
                _original_positions[node_path] = state.get_node_property_value(index, property)


func _collect_instances(node: Node, scene: Node) -> void:
    for child: Node in node.get_children():
        if child is Node2D and not child.scene_file_path.is_empty():
            _instances.append(child as Node2D)
        if child is Area2D:
            _areas.append(child as Area2D)
        _collect_instances(child, scene)


# --- Guardar ------------------------------------------------------------------

func _on_text_submitted(text: String) -> void:
    if not _open or _saving:
        return
    if text.strip_edges().is_empty() and _selected.is_empty() and _target.is_empty():
        close_notes()
        return
    _saving = true
    var dir := _notes_dir()
    DirAccess.make_dir_recursive_absolute(dir.path_join(CAPTURES_DIR))
    if dir.begins_with("res://") and not FileAccess.file_exists(dir.path_join(".gdignore")):
        var ignore := FileAccess.open(dir.path_join(".gdignore"), FileAccess.WRITE)
        if ignore != null:
            ignore.store_string("")
            ignore.close()
    var number := _next_note_number(dir.path_join(NOTES_FILE))
    var capture := await _save_capture(dir, number)
    _append_note(dir.path_join(NOTES_FILE), number, text.strip_edges(), capture)
    _saving = false
    close_notes()


func _notes_dir() -> String:
    if not notes_dir.is_empty():
        return notes_dir
    return "res://notas_prueba" if OS.has_feature("editor") else "user://notas_prueba"


func _next_note_number(file_path: String) -> int:
    var last := 0
    if FileAccess.file_exists(file_path):
        for line: String in FileAccess.get_file_as_string(file_path).split("\n"):
            if line.begins_with("## "):
                last = maxi(last, line.substr(3).get_slice(" ", 0).to_int())
    return last + 1


## Captura con las marcas y sin la caja de texto. Devuelve la ruta relativa a
## la carpeta de notas, o "" si no se pudo (sin ventana).
func _save_capture(dir: String, number: int) -> String:
    # Sin ventana no se dibuja nada y frame_post_draw no llega nunca.
    if DisplayServer.get_name() == "headless":
        return ""
    _line.visible = false
    queue_redraw()
    await RenderingServer.frame_post_draw
    var texture := get_viewport().get_texture()
    var image: Image = texture.get_image() if texture != null else null
    _line.visible = true
    if image == null or image.is_empty():
        return ""
    var relative := "%s/%04d.png" % [CAPTURES_DIR, number]
    if image.save_png(dir.path_join(relative)) != OK:
        return ""
    return relative


func _append_note(file_path: String, number: int, text: String, capture: String) -> void:
    var scene := get_tree().current_scene
    var zone := scene.scene_file_path.get_file().get_basename() if scene != null else "?"
    var lines: PackedStringArray = []
    lines.append("## %d · %s · %s" % [number, Time.get_datetime_string_from_system(false, true).left(16), zone])
    lines.append(text if not text.is_empty() else "(sin texto)")
    var player := get_tree().get_first_node_in_group("player") as Node2D
    if player != null:
        lines.append("- Player: %s" % _fmt_cell(_cell_of_feet(player)))
    if not _selected.is_empty():
        lines.append("- Señalado: " + _describe_for_note(_selected))
        if not (_selected["inside"] as PackedStringArray).is_empty():
            lines.append("- Dentro de: " + ", ".join(_selected["inside"] as PackedStringArray))
    if not _target.is_empty():
        lines.append("- Destino: %s%s" % [_fmt_cell(_target["cell"]), _fmt_letter(String(_target["letter"]))])
    if not scene.scene_file_path.is_empty():
        lines.append("- Escena: %s" % scene.scene_file_path)
    if not capture.is_empty():
        lines.append("- Captura: " + capture)
    var existing := FileAccess.get_file_as_string(file_path) if FileAccess.file_exists(file_path) else ""
    if existing.is_empty():
        existing = "# Notas de prueba (P74)\n\nSe añaden con N en el juego (Modo dev). Celdas en piezas (columna, fila), como en el ASCII.\n"
    var file := FileAccess.open(file_path, FileAccess.WRITE)
    if file == null:
        push_warning("Notas de prueba: no se pudo escribir %s." % file_path)
        return
    file.store_string(existing.strip_edges(false, true) + "\n\n" + "\n".join(lines) + "\n")
    file.close()


func _describe_for_note(info: Dictionary) -> String:
    var node: Node = info.get("node") as Node
    if node == null or not is_instance_valid(node):
        return "la celda %s%s" % [_fmt_cell(info["cell"]), _fmt_letter(String(info.get("letter", "")))]
    var text := String(info["name"])
    if not String(info["scene_file"]).is_empty():
        text += " (%s)" % info["scene_file"]
    text += " en %s" % _fmt_cell(info["entity_cell"])
    if bool(info["in_base"]):
        text += ", de la base"
        if not String(info["letter"]).is_empty() and not _txt_path.is_empty():
            text += ": letra `%s` en %s de %s" % [info["letter"], _fmt_cell(info["entity_cell"]), _txt_path]
    else:
        text += ", de la _combate: %s" % info["path"]
        if info.has("position"):
            var pixels: Vector2 = info["position"]
            text += " (%d, %d) px" % [roundi(pixels.x), roundi(pixels.y)]
    return text


func _cell_of_feet(node: Node2D) -> Vector2i:
    var shape_node := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if shape_node != null and shape_node.shape != null:
        var rect := shape_node.shape.get_rect()
        var bottom := shape_node.to_global(Vector2(0.0, rect.end.y))
        return Vector2i(floori(node.global_position.x / T), floori((bottom.y - 0.5) / T))
    return _cell_of_point(node.global_position)


func _fmt_cell(cell: Vector2i) -> String:
    return "(%d, %d)" % [cell.x, cell.y]


func _fmt_letter(letter: String) -> String:
    return ", letra `%s`" % letter if not letter.is_empty() else ""


# --- Dibujo -------------------------------------------------------------------

func _draw() -> void:
    var font := get_theme_default_font()
    if _open:
        if not _hover.is_empty():
            _draw_cell(_hover["cell"], COLOR_HOVER)
        if not _selected.is_empty():
            var node: Node = _selected.get("node") as Node
            _draw_cell(_selected.get("entity_cell", _selected["cell"]), COLOR_SELECTED)
            if node is Node2D and is_instance_valid(node):
                _draw_cross((node as Node2D).global_position, COLOR_SELECTED)
        if not _target.is_empty():
            _draw_cell(_target["cell"], COLOR_TARGET)
        if not _hover.is_empty():
            _draw_text(font, get_local_mouse_position() + Vector2(8.0, -4.0), _short(_hover), COLOR_TEXT)
        if _line.visible:
            _draw_text(font, Vector2(4.0, 10.0), "NOTAS · clic: señalar · clic dcho: destino · Enter: guardar · Esc: cancelar", COLOR_HINT)
            var row := size.y - 22.0
            if not _target.is_empty():
                _draw_text(font, Vector2(4.0, row), "Destino: %s%s" % [_fmt_cell(_target["cell"]), _fmt_letter(String(_target["letter"]))], COLOR_TARGET)
                row -= 10.0
            if not _selected.is_empty():
                _draw_text(font, Vector2(4.0, row), "Señalado: " + _short(_selected), COLOR_SELECTED)
    elif show_coords:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        var text := "ratón %s" % _fmt_cell(_cell_of_point(mouse_world()))
        if player != null:
            text = "Player %s · %s" % [_fmt_cell(_cell_of_feet(player)), text]
        _draw_text(font, Vector2(4.0, size.y - 6.0), text, COLOR_HINT)


func _short(info: Dictionary) -> String:
    var node: Node = info.get("node") as Node
    var cell: Vector2i = info.get("entity_cell", info["cell"])
    var text := "%d, %d" % [cell.x, cell.y]
    if node != null and is_instance_valid(node):
        text += " · " + String(info["name"])
    var letter := String(info.get("letter", ""))
    if not letter.is_empty():
        text += " · " + letter
    return text


func _draw_cell(cell: Vector2i, color: Color) -> void:
    var xform := get_viewport().get_canvas_transform()
    var top_left := xform * (Vector2(cell) * T)
    var bottom_right := xform * (Vector2(cell + Vector2i.ONE) * T)
    draw_rect(Rect2(top_left, bottom_right - top_left), color, false, 1.0)


func _draw_cross(world: Vector2, color: Color) -> void:
    var point := get_viewport().get_canvas_transform() * world
    draw_line(point + Vector2(-3, 0), point + Vector2(3, 0), color)
    draw_line(point + Vector2(0, -3), point + Vector2(0, 3), color)


func _draw_text(font: Font, at: Vector2, text: String, color: Color) -> void:
    draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 2, Color.BLACK)
    draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
