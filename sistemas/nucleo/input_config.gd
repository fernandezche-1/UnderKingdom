extends Node
## Registra las acciones de entrada del juego: teclado, ratón y mando.
## Se registran por código para que el mapa de controles viva en un solo archivo.

const STICK_DEADZONE: float = 0.5
## Glifo del botón de arriba de un mando de PlayStation: la fuente no trae el
## triángulo, así que quien lo muestre lo dibuja (interaction_prompt.gd).
const GLYPH_TRIANGLE: String = "TRIANGULO"

## Cambia cuando el jugador pasa del teclado (o el ratón) al mando, o al revés.
signal input_device_changed(using_gamepad: bool)

## Verdadero si lo último que se tocó fue un mando. Lo usan los avisos de
## interacción para enseñar la tecla o el botón.
var using_gamepad: bool = false
var _last_joy_device: int = 0


func _init() -> void:
	# También en pausa, para que los menús y avisos sigan el último dispositivo.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_action("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0), _button(JOY_BUTTON_DPAD_LEFT)])
	_add_action("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0), _button(JOY_BUTTON_DPAD_RIGHT)])
	_add_action("move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0), _button(JOY_BUTTON_DPAD_UP)])
	_add_action("move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0), _button(JOY_BUTTON_DPAD_DOWN)])
	# Saltar con el stick hacia arriba chocaría con trepar: en mando solo el botón A.
	_add_action("jump", [_key(KEY_SPACE), _key(KEY_W), _key(KEY_UP), _button(JOY_BUTTON_A)])
	_add_action("attack", [_key(KEY_F), _key(KEY_Z), _mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_X), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add_action("roll", [_key(KEY_SHIFT), _button(JOY_BUTTON_B)])
	_add_action("interact", [_key(KEY_E), _button(JOY_BUTTON_Y)])
	_add_action("defend", [_key(KEY_Q), _mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_LEFT_SHOULDER), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_add_action("potion", [_key(KEY_C), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add_action("fireball", [_key(KEY_X), _button(JOY_BUTTON_RIGHT_STICK)])
	_add_action("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_add_action("toggle_fullscreen", [_key(KEY_F11)])
	_add_action("dialogue_advance", [_key(KEY_E), _key(KEY_ENTER), _key(KEY_SPACE), _button(JOY_BUTTON_A), _button(JOY_BUTTON_Y)])


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		_set_using_gamepad(true, event.device)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= STICK_DEADZONE:
		_set_using_gamepad(true, event.device)
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_set_using_gamepad(false, 0)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_set_using_gamepad(false, 0)


## Lo que hay que pulsar para interactuar con el dispositivo de ahora: la
## tecla de la acción interact ("E") o el botón de arriba del mando ("Y" en
## Xbox, "X" en Nintendo, GLYPH_TRIANGLE en PlayStation).
func interact_glyph() -> String:
	if not using_gamepad:
		return _key_glyph(&"interact", "E")
	match _pad_family():
		&"playstation":
			return GLYPH_TRIANGLE
		&"nintendo":
			return "X"
	return "Y"


## Lo mismo para rodar: la tecla de roll ("Shift") o el botón de la derecha
## del mando ("B" en Xbox, "A" en Nintendo, "CIRCULO" en PlayStation; la
## fuente no trae el círculo). Lo usa el aviso de la reja baja (roll_gate.gd).
func roll_glyph() -> String:
	if not using_gamepad:
		return _key_glyph(&"roll", "Shift")
	match _pad_family():
		&"playstation":
			return "CIRCULO"
		&"nintendo":
			return "A"
	return "B"


func _key_glyph(action: StringName, fallback: String) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			var keycode := key.keycode if key.keycode != KEY_NONE else key.physical_keycode
			return OS.get_keycode_string(keycode)
	return fallback


## &"playstation", &"nintendo" o &"xbox" (cualquier otro mando), por el nombre
## del último que se tocó.
func _pad_family() -> StringName:
	var joy_name := Input.get_joy_name(_last_joy_device).to_lower()
	for hint: String in ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"]:
		if joy_name.contains(hint):
			return &"playstation"
	for hint: String in ["nintendo", "switch", "joy-con", "pro controller"]:
		if joy_name.contains(hint):
			return &"nintendo"
	return &"xbox"


func _set_using_gamepad(value: bool, device: int) -> void:
	if value:
		_last_joy_device = device
	if using_gamepad == value:
		return
	using_gamepad = value
	input_device_changed.emit(using_gamepad)


func _add_action(action: StringName, events: Array[InputEvent]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event


func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
