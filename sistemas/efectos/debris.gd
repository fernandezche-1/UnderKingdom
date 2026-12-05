extends Node2D
class_name UnderkingdomDebris

## Escombros al romper una pared agrietada o un rompible (P80, sección 15):
## trozos recortados del propio dibujo del objeto que saltan, caen, rebotan en
## el suelo y se apagan parpadeando.
##
## Sin cuerpo físico: cada cuadro lanzan un rayo contra el terreno (capas 1 y 2,
## la sólida y la one-way) en el paso que van a dar, desde su borde de abajo.
## Rebotan en un suelo solo cuando caen (así cruzan las one-way desde abajo) y
## en las paredes; el techo no los para. No chocan con el Player ni con los
## enemigos. Sin giros: se dibujan derechos y en píxel entero.

const GRAVITY: float = 560.0
const MAX_FALL_SPEED: float = 420.0
## Parte de la velocidad que conserva al rebotar en el suelo y en una pared.
const FLOOR_BOUNCE: float = 0.38
const WALL_BOUNCE: float = 0.45
## Parte de la velocidad de lado que conserva al tocar el suelo.
const FLOOR_FRICTION: float = 0.55
## Por debajo de esta velocidad de caída, al tocar el suelo se queda quieto.
const REST_SPEED: float = 45.0
const TERRAIN_MASK: int = 3
## Si en este tiempo no se ha posado (cayó a un foso), se apaga igual.
const MAX_FLIGHT_TIME: float = 2.5
const BLINK_TIME: float = 0.45
const BLINK_PERIOD: float = 0.1
## Lado de los trozos, en píxeles.
const MIN_CHUNK: int = 3
const MAX_CHUNK: int = 6

var velocity: Vector2 = Vector2.ZERO
## Segundos que se queda en el suelo antes de apagarse (con el parpadeo).
var rest_time: float = 1.0

var _pos: Vector2 = Vector2.ZERO
var _half: Vector2 = Vector2.ONE
var _resting: bool = false
var _rest_left: float = 0.0
var _flight_time: float = 0.0
var _bounces: int = 0


## Lanza count trozos del dibujo texture, que ocupa rect (en coordenadas
## globales, sin escalar), hacia el lado side (1 derecha, -1 izquierda) y
## hacia arriba. tint, el color del sprite (modulate por self_modulate).
## Sin textura, trozos de piedra gris. Se cuelgan de la escena. Devuelve los
## trozos creados.
static func burst(
	source: Node2D,
	texture: Texture2D,
	rect: Rect2,
	count: int,
	side: float,
	tint: Color = Color.WHITE
) -> Array[UnderkingdomDebris]:
	var created: Array[UnderkingdomDebris] = []
	if count <= 0 or not is_instance_valid(source) or not source.is_inside_tree():
		return created
	var host := source.get_tree().current_scene
	if host == null:
		host = source.get_parent()
	var image := _source_image(texture, rect)
	if image == null:
		return created
	var direction := 1.0 if side >= 0.0 else -1.0
	var center_x := rect.get_center().x
	for index in count:
		var chunk := _cut_chunk(image)
		if chunk.is_empty():
			continue
		var region: Rect2i = chunk["region"]
		var piece := UnderkingdomDebris.new()
		piece.z_index = 4
		piece._half = Vector2(region.size) * 0.5
		piece._pos = rect.position + Vector2(region.position) + piece._half
		# Hacia el lado contrario al Player, más lejos los de ese borde; los de
		# arriba saltan menos (ya caen de alto).
		var spread := clampf((piece._pos.x - center_x) / maxf(rect.size.x * 0.5, 1.0), -1.0, 1.0)
		var height := clampf((piece._pos.y - rect.position.y) / maxf(rect.size.y, 1.0), 0.0, 1.0)
		piece.velocity = Vector2(
			direction * randf_range(30.0, 100.0) + spread * 25.0 + randf_range(-20.0, 20.0),
			-randf_range(40.0, 90.0) - height * 70.0
		)
		piece.rest_time = randf_range(0.7, 1.3)
		var sprite := Sprite2D.new()
		sprite.texture = chunk["texture"]
		sprite.centered = false
		sprite.self_modulate = tint
		piece.add_child(sprite)
		host.add_child(piece)
		piece._snap()
		created.append(piece)
	return created


func _physics_process(delta: float) -> void:
	if _resting:
		_rest_left -= delta
		if _rest_left <= 0.0:
			queue_free()
		elif _rest_left < BLINK_TIME:
			visible = fmod(_rest_left, BLINK_PERIOD) > BLINK_PERIOD * 0.5
		return

	_flight_time += delta
	if _flight_time > MAX_FLIGHT_TIME:
		_rest()
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	var motion := velocity * delta
	var hit := _cast(motion)
	if hit.is_empty():
		_pos += motion
	else:
		var normal: Vector2 = hit["normal"]
		var point: Vector2 = hit["position"]
		if normal.y < -0.7 and velocity.y > 0.0:
			_land(point)
		elif absf(normal.x) > 0.7:
			_pos.x = point.x + normal.x * (_half.x + 1.0)
			_pos.y += motion.y
			velocity.x = -velocity.x * WALL_BOUNCE
		else:
			_pos += motion
	_snap()


## El nodo va en la esquina de arriba a la izquierda del trozo, en píxel
## entero: así su borde de abajo queda justo sobre el suelo.
func _snap() -> void:
	global_position = (_pos - _half).round()


func _land(point: Vector2) -> void:
	_pos = Vector2(point.x, point.y - _half.y)
	_bounces += 1
	velocity.x *= FLOOR_FRICTION
	velocity.y = -velocity.y * FLOOR_BOUNCE
	if absf(velocity.y) < REST_SPEED or _bounces >= 3:
		_rest()


func _rest() -> void:
	_resting = true
	_rest_left = rest_time
	velocity = Vector2.ZERO
	_snap()


## Rayo del borde de abajo del trozo al sitio adonde va. Salta lo que no es
## terreno (Player, enemigos y otros cuerpos que se mueven).
func _cast(motion: Vector2) -> Dictionary:
	if motion.is_zero_approx():
		return {}
	var space := get_world_2d().direct_space_state
	var from := _pos + Vector2(0.0, _half.y)
	var query := PhysicsRayQueryParameters2D.create(from, from + motion, TERRAIN_MASK)
	var exclude: Array[RID] = []
	for attempt in 4:
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		var collider: Object = hit.get("collider")
		if collider is TileMapLayer or collider is StaticBody2D:
			return hit
		exclude.append(hit["rid"])
	return {}


## La imagen del dibujo, del tamaño de rect, o una de piedra gris si no hay.
static func _source_image(texture: Texture2D, rect: Rect2) -> Image:
	if texture != null:
		var image := texture.get_image()
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			return image
	var size := Vector2i(maxi(int(rect.size.x), MAX_CHUNK), maxi(int(rect.size.y), MAX_CHUNK))
	var stone := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var shades: Array[Color] = [Color(0.36, 0.32, 0.38), Color(0.52, 0.47, 0.55), Color(0.2, 0.17, 0.24)]
	for x in size.x:
		for y in size.y:
			stone.set_pixel(x, y, shades[(x * 7 + y * 3 + (x * y) % 5) % 3])
	return stone


## Un trozo de image de MIN_CHUNK a MAX_CHUNK px de lado, casi todo opaco,
## con alguna esquina recortada para que parezca piedra. {} si no encuentra.
static func _cut_chunk(image: Image) -> Dictionary:
	var image_size := image.get_size()
	for attempt in 12:
		var size := Vector2i(randi_range(MIN_CHUNK, MAX_CHUNK), randi_range(MIN_CHUNK, MAX_CHUNK))
		size = size.min(image_size)
		var origin := Vector2i(
			randi_range(0, image_size.x - size.x),
			randi_range(0, image_size.y - size.y)
		)
		var region := Rect2i(origin, size)
		var chunk := image.get_region(region)
		var opaque := 0
		for x in size.x:
			for y in size.y:
				if chunk.get_pixel(x, y).a > 0.5:
					opaque += 1
		if float(opaque) < float(size.x * size.y) * 0.7:
			continue
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(size.x - 1, 0), Vector2i(0, size.y - 1), Vector2i(size.x - 1, size.y - 1)]:
			if randf() < 0.6:
				chunk.set_pixel(corner.x, corner.y, Color(0.0, 0.0, 0.0, 0.0))
		# Sin semitransparencias: o se ve el píxel o no.
		for x in size.x:
			for y in size.y:
				var color := chunk.get_pixel(x, y)
				color.a = 1.0 if color.a > 0.5 else 0.0
				chunk.set_pixel(x, y, color)
		return {"region": region, "texture": ImageTexture.create_from_image(chunk)}
	return {}
