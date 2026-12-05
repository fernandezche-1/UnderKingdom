extends RefCounted
class_name UnderkingdomMenuTransition
## Transiciones de los menús (P80, sección 15): una pantalla o una pestaña que
## se muestra aparece con un fundido corto y, si no la coloca un contenedor,
## entrando unos píxeles desde la izquierda, en píxel entero. La que se va se
## quita en el acto, para que el menú responda enseguida.
##
## Los tweens van ligados al control: en el menú de pausa (PROCESS_MODE_ALWAYS)
## corren con el juego pausado.

const REVEAL_TIME: float = 0.14
const SLIDE: float = 6.0
const TWEEN_META := &"_menu_reveal_tween"
const HOME_META := &"_menu_reveal_home"


## Hace que control aparezca con reveal() cada vez que se muestre.
static func on_show(control: Control, time: float = REVEAL_TIME, slide: float = SLIDE) -> void:
	if control == null:
		return
	control.visibility_changed.connect(func() -> void:
		if control.is_visible_in_tree():
			reveal(control, time, slide)
	)


## Fundido de entrada (y deslizamiento, si el padre no es un contenedor).
static func reveal(control: Control, time: float = REVEAL_TIME, slide: float = SLIDE) -> void:
	if control == null or not control.is_inside_tree():
		return
	if control.has_meta(TWEEN_META):
		var previous := control.get_meta(TWEEN_META) as Tween
		if previous != null and previous.is_valid():
			previous.kill()
	var slides := slide > 0.0 and not (control.get_parent() is Container)
	if slides:
		if not control.has_meta(HOME_META):
			control.set_meta(HOME_META, control.position)
		control.position = control.get_meta(HOME_META)
	control.modulate.a = 0.0
	var tween := control.create_tween()
	control.set_meta(TWEEN_META, tween)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, time)
	if slides:
		var home: Vector2 = control.get_meta(HOME_META)
		tween.parallel().tween_method(func(offset: float) -> void:
			control.position = Vector2(roundf(home.x - offset), home.y),
			slide, 0.0, time)
