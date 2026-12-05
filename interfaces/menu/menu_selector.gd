extends TextureRect
class_name UnderkingdomMenuSelector
## Flecha que se pone a la izquierda del botón con el foco dentro de las listas
## que vigila. Con el ratón, pasar por encima de un botón le da el foco, así la
## flecha marca siempre lo que se va a elegir con teclado, mando o clic.
## Se desliza de un botón a otro (también al cambiar de pantalla), se balancea
## y, al pulsar un botón, da un toque hacia él (P80, sección 15). Siempre en
## píxel entero.

const SELECTOR_TEXTURE := preload("res://graficos/interfaz/selector.png")
const GAP: float = 4.0
const BOB_AMPLITUDE: float = 1.0
const BOB_SPEED: float = 5.0
## Rapidez con que se acerca al botón nuevo: llega en unas 0.15 s.
const GLIDE_SPEED: float = 26.0
## Toque al pulsar: píxeles hacia el botón y lo que tarda en volver.
const KICK: float = 3.0
const KICK_TIME: float = 0.16

var _lists: Array[Control] = []
var _time: float = 0.0
## Dónde está la flecha (sin el balanceo ni el toque), con decimales.
var _pos: Vector2 = Vector2.ZERO
var _kick_left: float = 0.0


func _ready() -> void:
	texture = SELECTOR_TEXTURE
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## Vigila los botones de una lista. Se puede llamar otra vez si cambian.
func watch(list: Control) -> void:
	if not _lists.has(list):
		_lists.append(list)
	for child: Node in list.get_children():
		var button := child as BaseButton
		if button != null and not button.mouse_entered.is_connected(_on_button_hovered.bind(button)):
			button.mouse_entered.connect(_on_button_hovered.bind(button))
		if button != null and not button.pressed.is_connected(_on_button_pressed):
			button.pressed.connect(_on_button_pressed)


func _process(delta: float) -> void:
	var target := _focused_button()
	if target == null:
		visible = false
		return
	_time += delta
	var bob: float = roundf(sin(_time * BOB_SPEED) * BOB_AMPLITUDE)
	var rect := target.get_global_rect()
	var y: float = rect.position.y + floorf((rect.size.y - size.y) * 0.5)
	var goal := Vector2(rect.position.x - size.x - GAP, y)
	if not visible:
		# Al aparecer, directamente en su sitio.
		_pos = goal
	else:
		_pos = _pos.lerp(goal, 1.0 - exp(-GLIDE_SPEED * delta))
		if _pos.distance_to(goal) < 0.5:
			_pos = goal
	_kick_left = maxf(_kick_left - delta, 0.0)
	var kick: float = roundf(KICK * _kick_left / KICK_TIME)
	global_position = Vector2(roundf(_pos.x) + bob + kick, roundf(_pos.y))
	visible = true


func _focused_button() -> BaseButton:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree():
		return null
	for list: Control in _lists:
		if is_instance_valid(list) and focused.get_parent() == list:
			return focused as BaseButton
	return null


func _on_button_pressed() -> void:
	_kick_left = KICK_TIME


func _on_button_hovered(button: BaseButton) -> void:
	if button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
		button.grab_focus()
