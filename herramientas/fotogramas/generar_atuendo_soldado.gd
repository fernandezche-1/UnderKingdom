extends Node
## Genera objetos/equipo/soldado.tres, el SpriteFrames del atuendo E2, el
## soldado del castillo (P86), con las hojas de graficos/personajes/jugador/soldado/
## (864x384 por cuadro, a escala 1/3, como las de los harapos).
##
## Uso, desde la raíz del proyecto:
##   godot --headless res://herramientas/fotogramas/generar_atuendo_soldado.tscn
## (escena y no "-s": player.tscn usa los autoloads, que "-s" no carga).
##
## Reglas:
## - Cada animación copia la velocidad, el bucle y la duración por cuadro de la
##   de los harapos que le corresponde (REFERENCE), así los tajos golpean en el
##   cuadro de ATTACK_PROFILES y las acciones que esperan la animación duran lo
##   mismo. Por eso cada una lleva tantos cuadros como la de los harapos.
## - "roll" y "defende" son los nombres que usa el Player con los atuendos que
##   no son los harapos (_roll_animation_for_current_look y
##   _defense_animation_for_current_look); se igualan a "roll_1" y "defense".
## - "air attack" es provisional: la tira no la trae y se arma con el tajo
##   descendente de pie, para no cambiar de personaje en el aire.
## - "attack ultimate" estira los 12 cuadros de la tira a los 18 de los harapos,
##   con la cúpula de fuego en los cuadros 10-14, los que golpean.

const SHEET_DIR := "res://graficos/personajes/jugador/soldado/"
const OUTPUT_PATH := "res://objetos/equipo/soldado.tres"
const PLAYER_SCENE := "res://personajes/jugador/player.tscn"
const FRAME_SIZE := Vector2(864, 384)
const SCALE := 1.0 / 3.0
## animación -> [hoja, cuadros de la hoja]
const ANIMATIONS: Dictionary = {
	&"idle": ["reposo_ia/idle_ia_8_frames_6912x384.png", [0, 1, 2, 3, 4, 5, 6, 7]],
	&"run": ["correr_ia/run_ia_8_frames_6912x384.png", [0, 1, 2, 3, 4, 5, 6, 7]],
	&"jump up": ["salto_ia/jump_ia_6_frames_5184x384.png", [0, 1, 2, 3]],
	&"jump down": ["salto_ia/jump_ia_6_frames_5184x384.png", [4, 5]],
	&"attack": ["ataque_ia/attack_ia_6_frames_5184x384.png", [0, 1, 2]],
	&"attack 2": ["ataque_ia/attack_ia_6_frames_5184x384.png", [3, 4, 5]],
	&"air attack": ["ataque_ia/attack_ia_6_frames_5184x384.png", [0, 1, 1, 2, 2]],
	&"take hit": ["recibir_golpe_ia/take_hit_ia_4_frames_3456x384.png", [0, 1, 2, 3]],
	&"death": ["muerte_ia/death_ia_6_frames_5184x384.png", [0, 1, 2, 3, 4, 5]],
	&"escaleras": ["escaleras_ia/escaleras_ia_6_frames_5184x384.png", [0, 1, 2, 3, 4, 5]],
	&"roll": ["rodar_ia/roll_ia_8_frames_6912x384.png", [0, 1, 2, 3, 4, 5, 6, 7]],
	&"defende": ["defensa_ia/defense_ia_8_frames_6912x384.png", [0, 1, 2, 3, 4, 5, 6, 7]],
	&"attack ultimate": [
		"ultimate_ia/ultimate_ia_12_frames_10368x384.png",
		[0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7, 7, 8, 9, 10, 11],
	],
}
## Animación de los harapos de la que se copian velocidad, bucle y duraciones.
const REFERENCE: Dictionary = {
	&"roll": &"roll_1",
	&"defende": &"defense",
}


func _ready() -> void:
	var player_scene := load(PLAYER_SCENE) as PackedScene
	var reference := _reference_frames(player_scene.get_state())
	if reference == null:
		push_error("No se encontró el SpriteFrames de los harapos en player.tscn.")
		get_tree().quit(1)
		return
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var scales: Dictionary = {}
	for animation: StringName in ANIMATIONS:
		if not _build_animation(reference, frames, animation, ANIMATIONS[animation]):
			get_tree().quit(1)
			return
		scales[animation] = SCALE
	# Escala de dibujo por animación (la lee el Player); todas a 1/3.
	frames.set_meta(&"animation_scales", scales)
	# Las tiras no traen el arco del tajo: lo dibuja UnderkingdomCombatFX.
	frames.set_meta(&"slash_arcs_drawn", [])
	var error := ResourceSaver.save(frames, OUTPUT_PATH)
	print("soldado.tres: ", error_string(error), " (", frames.get_animation_names().size(), " animaciones)")
	get_tree().quit(0 if error == OK else 1)


## Lee el recurso sin instanciar player.tscn.
func _reference_frames(state: SceneState) -> SpriteFrames:
	for node_index in state.get_node_count():
		if state.get_node_name(node_index) != &"AnimatedSprite2D":
			continue
		for property_index in state.get_node_property_count(node_index):
			if state.get_node_property_name(node_index, property_index) == &"sprite_frames":
				return state.get_node_property_value(node_index, property_index) as SpriteFrames
	return null


func _build_animation(reference: SpriteFrames, target: SpriteFrames, animation: StringName, spec: Array) -> bool:
	var sheet := load(SHEET_DIR + String(spec[0])) as Texture2D
	var picked: Array = spec[1]
	var source: StringName = REFERENCE.get(animation, animation)
	if sheet == null or not reference.has_animation(source):
		push_error("Falta la hoja de '%s' o la animación '%s' de los harapos." % [animation, source])
		return false
	if reference.get_frame_count(source) != picked.size():
		push_error("'%s' tiene %d cuadros y '%s' de los harapos, %d." % [animation, picked.size(), source, reference.get_frame_count(source)])
		return false
	target.add_animation(animation)
	target.set_animation_speed(animation, reference.get_animation_speed(source))
	target.set_animation_loop(animation, reference.get_animation_loop(source))
	for index in picked.size():
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = Rect2(Vector2(int(picked[index]) * FRAME_SIZE.x, 0.0), FRAME_SIZE)
		target.add_frame(animation, texture, reference.get_frame_duration(source, index))
	return true
