extends Area2D
class_name UnderkingdomCollectiblePickup

## Pickup reutilizable para monedas y pociones físicas del mapa.
## Aparece con un pequeño salto visual y luego puede recogerlo el Player.
## Las monedas que suelta un enemigo o un rompible salen despedidas, rebotan
## en el suelo y, como las de un cofre, van solas al Player cuando está cerca
## (P80, sección 11). Las colocadas en el mapa se quedan quietas: algunas son
## un reto (sobre un foso de pinchos).

const COIN_SCENE_PATH: String = "res://objetos/entorno/coin_pickup.tscn"
## Capas del mundo: 1, lo macizo; 2, las plataformas de una vía.
const WORLD_MASK: int = 1
const PLATFORM_MASK: int = 2
## Del centro de la moneda a su borde de abajo (el arte ocupa unos 10 px).
const COIN_HALF_HEIGHT: float = 5.0
const COIN_HALF_WIDTH: float = 4.0

@export_enum("coin", "potion") var pickup_type: String = "coin"
@export_range(0.25, 4.0, 0.25) var amount: float = 1.0
@export_range(0.0, 1.0, 0.05) var pickup_delay: float = 0.20

@export_group("Salto (P80)")
## Velocidad de salida al soltarla un enemigo o un rompible (px/s).
@export_range(0.0, 300.0, 5.0) var burst_speed_x: float = 70.0
@export_range(0.0, 400.0, 5.0) var burst_speed_up_min: float = 120.0
@export_range(0.0, 400.0, 5.0) var burst_speed_up_max: float = 175.0
@export_range(100.0, 1500.0, 10.0) var burst_gravity: float = 560.0
## Lo que conserva de la velocidad al rebotar en el suelo.
@export_range(0.0, 1.0, 0.05) var burst_bounce: float = 0.4
## Por debajo de esta velocidad vertical deja de rebotar y se posa.
@export_range(0.0, 200.0, 5.0) var burst_rest_speed: float = 45.0

@export_group("Imán (P80)")
## Va sola al Player. Lo activan el enemigo, el rompible y el cofre al soltarla.
@export var magnet: bool = false
## Desde cuándo puede ir al Player tras aparecer.
@export_range(0.0, 2.0, 0.05) var magnet_delay: float = 0.5
## Distancia al Player (centro a centro) a la que empieza a ir hacia él.
@export_range(16.0, 320.0, 8.0) var magnet_radius: float = 112.0
@export_range(60.0, 4000.0, 10.0) var magnet_acceleration: float = 1100.0
@export_range(60.0, 800.0, 10.0) var magnet_max_speed: float = 300.0

## Recogidas seguidas: cada moneda suena un poco más aguda (P80).
static var _streak: int = 0
static var _last_pickup_msec: int = -100000
static var _coin_scene: PackedScene = null

var _can_pickup: bool = false
var persistent_loot_key: String = ""
var _chest_landing_global: Vector2 = Vector2.ZERO
var _has_chest_ejection: bool = false
var _has_burst: bool = false
var _burst_velocity: Vector2 = Vector2.ZERO
var _sim_position: Vector2 = Vector2.ZERO
var _airborne: bool = false
var _flying: bool = false
var _fly_velocity: Vector2 = Vector2.ZERO
var _age: float = 0.0


## Suelta count monedas desde origin_global (el centro de quien las suelta),
## cada una con su salto, y las cuelga de parent. Devuelve las creadas.
static func spawn_coin_burst(parent: Node, origin_global: Vector2, count: int) -> Array[Node]:
	var created: Array[Node] = []
	if parent == null or not parent.is_inside_tree() or count <= 0:
		return created
	if _coin_scene == null:
		_coin_scene = load(COIN_SCENE_PATH) as PackedScene
	if _coin_scene == null:
		return created
	for index in range(count):
		var coin := _coin_scene.instantiate()
		if coin is Node2D:
			# En coordenadas del padre antes de entrar al árbol: _ready toma de
			# ahí el punto de salida del salto.
			var local := (parent as Node2D).to_local(origin_global.round()) if parent is Node2D else origin_global.round()
			(coin as Node2D).position = local
			if coin.has_method("configure_burst"):
				# Reparte las direcciones: con varias, unas a cada lado.
				var spread := 0.0 if count == 1 else (float(index) / float(count - 1)) * 2.0 - 1.0
				coin.call("configure_burst", spread)
		parent.add_child(coin)
		created.append(coin)
	return created


func configure_chest_ejection(landing_global: Vector2, loot_key: String) -> void:
	_chest_landing_global = landing_global
	_has_chest_ejection = true
	persistent_loot_key = loot_key
	if pickup_type == "coin":
		magnet = true


## spread va de -1 (a la izquierda) a 1 (a la derecha); 0 es al azar.
func configure_burst(spread: float = 0.0) -> void:
	_has_burst = true
	magnet = true
	var side := spread if absf(spread) > 0.01 else randf_range(-1.0, 1.0)
	var jitter := randf_range(-0.25, 0.25)
	_burst_velocity = Vector2(
		clampf(side + jitter, -1.0, 1.0) * burst_speed_x,
		-randf_range(burst_speed_up_min, burst_speed_up_max)
	)


func _ready() -> void:
	if not persistent_loot_key.is_empty() and GameManager.consumed_objects.has(persistent_loot_key):
		queue_free()
		return
	# Los pickups colocados en el mapa no vuelven si ya se recogieron.
	# El botín dinámico de cofres usa una clave persistente explícita.
	if GameManager.is_object_consumed(self):
		queue_free()
		return

	monitoring = false
	monitorable = true

	var original_position := position
	var original_scale := scale
	if _has_burst:
		# Sale del cuerpo de quien la suelta y la mueve _physics_process.
		_sim_position = global_position
		_airborne = true
	elif _has_chest_ejection and get_parent() is Node2D:
		var landing_local := (get_parent() as Node2D).to_local(_chest_landing_global)
		var launch_position := original_position
		scale = original_scale * 0.75
		var tween := create_tween().set_parallel(true)
		tween.tween_method(
			func(progress: float) -> void:
				position = (launch_position.lerp(landing_local, progress) + Vector2(0.0, -sin(progress * PI) * 18.0)).round(),
			0.0,
			1.0,
			0.42
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", original_scale, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		position += Vector2(0.0, 7.0)
		scale = original_scale * 0.75
		var tween := create_tween().set_parallel(true)
		tween.tween_property(self, "position", original_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", original_scale, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var effective_pickup_delay := maxf(pickup_delay, 0.45) if _has_chest_ejection else pickup_delay
	if effective_pickup_delay > 0.0:
		await get_tree().create_timer(effective_pickup_delay).timeout

	_can_pickup = true
	monitoring = true


func _physics_process(delta: float) -> void:
	_age += delta
	if _flying:
		_fly_to_player(delta)
	elif _airborne:
		_step_burst(delta)
	elif magnet and _can_pickup and _age >= magnet_delay:
		_check_magnet()

	if not _can_pickup:
		return

	for body in get_overlapping_bodies():
		if body != null and body.is_in_group("player"):
			_collect(body)
			return


func _collect(body: Node) -> void:
	if not _try_collect(body):
		return
	if persistent_loot_key.is_empty():
		GameManager.mark_object_consumed(self)
	else:
		GameManager.consumed_objects[persistent_loot_key] = true
		GameManager.request_autosave()
	UnderkingdomCombatFX.pickup_sparkle(self)
	queue_free()


## Un paso del salto: gravedad y rayos contra el mundo hasta donde va. Salen
## del centro de la moneda, que nunca está dentro de la roca (desde dentro, un
## rayo no ve nada). En el suelo rebota y se posa; las plataformas de una vía
## solo la paran cuando cae.
func _step_burst(delta: float) -> void:
	_burst_velocity.y += burst_gravity * delta
	var motion := _burst_velocity * delta
	var space := get_world_2d().direct_space_state

	if absf(motion.x) > 0.0:
		var reach := Vector2(signf(motion.x) * COIN_HALF_WIDTH + motion.x, 0.0)
		var wall := _ray(space, _sim_position, _sim_position + reach, WORLD_MASK)
		if not wall.is_empty():
			motion.x = (wall.position as Vector2).x - signf(motion.x) * COIN_HALF_WIDTH - _sim_position.x
			_burst_velocity.x = -_burst_velocity.x * burst_bounce
	_sim_position.x += motion.x

	if motion.y != 0.0:
		var down := motion.y > 0.0
		var edge := COIN_HALF_HEIGHT if down else -COIN_HALF_HEIGHT
		var hit := _ray(space, _sim_position, _sim_position + Vector2(0.0, edge + motion.y), WORLD_MASK)
		if down:
			# Las plataformas de una vía, desde el borde de abajo: si ya lo
			# tiene debajo, la está cruzando de abajo arriba y no la para.
			var bottom := _sim_position + Vector2(0.0, edge)
			var platform := _ray(space, bottom, bottom + Vector2(0.0, motion.y), PLATFORM_MASK)
			if not platform.is_empty() and (hit.is_empty() or (platform.position as Vector2).y < (hit.position as Vector2).y):
				hit = platform
		if not hit.is_empty():
			_sim_position.y = (hit.position as Vector2).y - edge
			if down:
				if _burst_velocity.y * burst_bounce < burst_rest_speed:
					_burst_velocity = Vector2.ZERO
					_airborne = false
				else:
					_burst_velocity.y = -_burst_velocity.y * burst_bounce
					_burst_velocity.x *= 0.6
			else:
				_burst_velocity.y = 0.0
		else:
			_sim_position.y += motion.y

	global_position = _sim_position.round()
	# Lo que cae a un foso sin fondo no se queda en el aire para siempre.
	if _airborne and _age > 4.0:
		queue_free()
		return
	if magnet and _can_pickup and _age >= magnet_delay:
		_check_magnet()


func _check_magnet() -> void:
	var player := _nearest_player()
	if player == null:
		return
	var target := _player_center(player)
	if global_position.distance_to(target) > magnet_radius:
		return
	# No la saca a través de una pared: tiene que ver el centro o la cabeza
	# del Player (así no la para la esquina de un escalón).
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0.0, -COIN_HALF_HEIGHT)
	if not _ray(space, from, target, WORLD_MASK).is_empty() \
			and not _ray(space, from, target + Vector2(0.0, -12.0), WORLD_MASK).is_empty():
		return
	_flying = true
	_airborne = false
	_sim_position = global_position
	_fly_velocity = _burst_velocity
	monitoring = true
	_can_pickup = true


## Va al centro del Player, cada vez más deprisa y girando hacia él.
func _fly_to_player(delta: float) -> void:
	var player := _nearest_player()
	if player == null:
		_flying = false
		return
	var target := _player_center(player)
	var to_target := target - _sim_position
	if to_target.length() <= 6.0:
		_collect(player)
		return
	var desired := to_target.normalized() * magnet_max_speed
	_fly_velocity += (desired - _fly_velocity).limit_length(magnet_acceleration * delta)
	var step := _fly_velocity * delta
	if step.length() >= to_target.length():
		_collect(player)
		return
	_sim_position += step
	global_position = _sim_position.round()


func _nearest_player() -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Node2D
		if player == null or not player.is_inside_tree():
			continue
		if player.get("dead") == true:
			continue
		var distance := global_position.distance_squared_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best = player
	return best


static func _player_center(player: Node2D) -> Vector2:
	var shape := player.get_node_or_null("CollisionShape2D") as Node2D
	return shape.global_position if shape != null else player.global_position


## Rayo contra el escenario. Enemigos y Player también están en la capa 1:
## se saltan, para que una moneda no se pose en una cabeza ni los tome por pared.
func _ray(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, mask: int) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	query.collide_with_areas = false
	var excluded: Array[RID] = []
	for attempt in range(6):
		var hit := space.intersect_ray(query)
		if hit.is_empty() or not (hit.get("collider") is CharacterBody2D):
			return hit
		excluded.append(hit.rid as RID)
		query.exclude = excluded
	return {}


func _try_collect(player: Node) -> bool:
	match pickup_type:
		"coin":
			if GameManager.has_method("add_coins"):
				GameManager.add_coins(maxi(1, int(round(amount))))
				GameAudio.play_at(&"moneda", global_position, player.get_instance_id(), _streak_pitch(), -13.0, 0.075)
			return true

		"potion":
			# La poción pasa al inventario; el Player la toma con C.
			GameManager.add_potions(maxi(1, int(round(amount))))
			GameAudio.for_actor(&"recogible", self)
			return true

	return false


## Cada moneda recogida en menos de 0.6 s tras la anterior suena un 4 % más
## aguda, hasta ocho; después vuelve al tono de siempre.
static func _streak_pitch() -> float:
	var now := Time.get_ticks_msec()
	_streak = _streak + 1 if now - _last_pickup_msec < 600 else 0
	_last_pickup_msec = now
	return 1.0 + 0.04 * float(mini(_streak, 8))
