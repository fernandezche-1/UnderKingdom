extends Node2D
class_name UnderkingdomAmbientParticles

## Partículas de ambiente de una zona (P80, partículas de ambiente): polvo que
## flota, niebla baja, hojas que caen, gotas del techo y brasas que suben.
## Como la nieve de la ruina (`snow_area.gd`), sin arte de ningún pack: cada
## partícula es un cuadrado de 1 o 2 px del juego dibujado con `draw_rect` en
## posiciones enteras (las CPUParticles2D podrían caer entre píxeles con el
## stretch `canvas_items`), y no se pinta sobre la roca de la capa `Terreno`.
##
## A diferencia de la nieve, no se coloca en rectángulos: cubre el mapa entero y
## solo simula lo que rodea a la cámara. Dónde nace cada tipo lo deduce de las
## capas del mapa que genera el constructor:
## - `Terreno`: la roca (y, de ahí, techos y suelos);
## - `Plataformas`: donde se posan las hojas y salpican las gotas;
## - `Fondo`: la pared del fondo. Una celda abierta sin pared es "cielo" (se ve
##   el parallax): el exterior;
## - `Liquidos`: la superficie de la lava (brasas) y del agua (salpicaduras).
## Con `area_tiles` se limita a un rectángulo de celdas del mapa (la galería).
##
## Va en la `_combate`, en el nodo `Clima`. Las capas se leen una vez al cargar
## y se guardan como meta de `Terreno`, para que varias piezas del mismo mapa
## las compartan.

enum Kind { DUST, FOG, LEAVES, DRIPS, EMBERS }

const TILE: int = 16
## Margen de la ventana de la cámara, en px: se nace dentro y se muere fuera.
const MARGIN: float = 32.0
const GRID_META: StringName = &"_ambient_particles_grid"

## Bits de cada celda de la rejilla.
const F_SOLID: int = 1
const F_PLATFORM: int = 2
const F_WALL: int = 4
const F_WATER: int = 8
const F_LAVA: int = 16
## Cualquier pieza de `Liquidos` (superficie o cuerpo).
const F_LIQUID: int = 32

const WATER_SURFACE := Vector2i(0, 11)

const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

## Formas de una hoja que gira (píxeles relativos), y la que tiene posada.
const LEAF_FRAMES: Array = [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(1, 1)],
	[Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(1, 0)],
]
const LEAF_RESTING: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]

## Colores de una brasa según su edad (de 0 a 1).
const EMBER_RAMP: Array[Color] = [
	Color(1.0, 0.92, 0.55), Color(1.0, 0.62, 0.2), Color(0.9, 0.28, 0.08), Color(0.45, 0.1, 0.05),
]

@export var kind: Kind = Kind.DUST
## Partículas a la vez (jirones, en la niebla; gotas, en las gotas).
@export_range(1, 300, 1) var amount: int = 40
@export var color: Color = Color(0.86, 0.8, 0.68, 0.85)
## Segundo tono: las motas grandes del polvo, la sombra de las hojas.
@export var color_alt: Color = Color(1.0, 0.95, 0.82, 1.0)
## Parte de las partículas que mide 2 px (o que usa `color_alt`).
@export_range(0.0, 1.0, 0.05) var big_ratio: float = 0.3
## Deriva o viento, en px/s.
@export var wind: Vector2 = Vector2.ZERO
## Sin sombreado: la oscuridad del mapa (CanvasModulate) no la apaga. Con
## sombreado, solo se ve junto a las luces.
@export var unshaded: bool = false
## Mezcla aditiva (las brasas brillan).
@export var additive: bool = false
## Solo en el exterior (celdas abiertas sin pared de fondo).
@export var only_sky: bool = false
## Solo fuera del exterior.
@export var avoid_sky: bool = false
## Rectángulo de celdas del mapa donde vive. Vacío: el mapa entero.
@export var area_tiles: Rect2i = Rect2i()

@export_group("Vida y movimiento")
## Vida de una partícula, en segundos (polvo, niebla, brasas).
@export var life_range: Vector2 = Vector2(6.0, 10.0)
## Velocidad propia, en px/s: caída de las hojas, subida de las brasas,
## deslizamiento de la niebla.
@export var speed_range: Vector2 = Vector2(1.0, 5.0)
## Vaivén de lado, en px/s.
@export_range(0.0, 40.0, 0.5) var sway: float = 4.0

@export_group("Gotas")
## Espera máxima entre una gota y la siguiente del mismo hueco, en segundos.
@export_range(0.1, 10.0, 0.1) var drip_interval: float = 1.6
@export_range(50.0, 1000.0, 10.0) var gravity: float = 380.0

@export_group("Brasas")
## Parte de las brasas que nace en el aire (abajo de la pantalla) y no sobre la lava.
@export_range(0.0, 1.0, 0.05) var free_ratio: float = 0.35

@export_group("Niebla")
## Tamaño de los jirones (ancho y alto mínimos y máximos), en px.
@export var fog_size_min: Vector2i = Vector2i(48, 12)
@export var fog_size_max: Vector2i = Vector2i(96, 20)
## Parte de los píxeles del centro del jirón que se pintan (tramado).
@export_range(0.1, 1.0, 0.05) var fog_density: float = 0.6

var _terrain: TileMapLayer = null
var _grid: Dictionary = {}
var _rect: Rect2i = Rect2i()
var _flags: PackedByteArray = PackedByteArray()
## Celdas candidatas por fila (fila -> PackedInt32Array de columnas): techos de
## las gotas, lava de las brasas.
var _sources_by_row: Dictionary = {}
## Tramos de suelo de la niebla: fila -> Array de Vector2i(x0, x1).
var _runs_by_row: Dictionary = {}
## De coordenadas de Terreno a las de este nodo.
var _offset: Vector2 = Vector2.ZERO

var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _big: PackedByteArray = PackedByteArray()
## 0 muerta (o esperando), 1 viva; en las gotas, 1 colgada, 2 cayendo; en las
## hojas, 2 posada.
var _state: PackedByteArray = PackedByteArray()
## Niebla: límites del tramo (x0, x1 en px) y tamaño del jirón.
var _clip: PackedVector2Array = PackedVector2Array()
var _fog_size: PackedVector2Array = PackedVector2Array()

## Salpicaduras de las gotas.
var _splash_pos: PackedVector2Array = PackedVector2Array()
var _splash_vel: PackedVector2Array = PackedVector2Array()
var _splash_age: PackedFloat32Array = PackedFloat32Array()
var _splash_count: int = 0

var _window: Rect2 = Rect2()
var _has_window: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
static var _fog_cache: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	if unshaded or additive:
		var mat := CanvasItemMaterial.new()
		if unshaded:
			mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		if additive:
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	_terrain = _find_terrain()
	if _terrain == null:
		set_process(false)
		return
	_offset = to_local(_terrain.to_global(Vector2.ZERO))
	_grid = _shared_grid(_terrain)
	_rect = _grid["rect"]
	_flags = _grid["flags"]
	_build_sources()
	_pos.resize(amount)
	_vel.resize(amount)
	_age.resize(amount)
	_life.resize(amount)
	_phase.resize(amount)
	_big.resize(amount)
	_state.resize(amount)
	_state.fill(0)
	_clip.resize(amount)
	_fog_size.resize(amount)
	for i: int in amount:
		_big[i] = 1 if _rng.randf() < big_ratio else 0
	if kind == Kind.DRIPS:
		var splash_max: int = amount * 4
		_splash_pos.resize(splash_max)
		_splash_vel.resize(splash_max)
		_splash_age.resize(splash_max)


func _process(delta: float) -> void:
	var window: Rect2 = _camera_window()
	if window.size.x <= 0.0 or window.size.y <= 0.0:
		if _has_window:
			_has_window = false
			queue_redraw()
		return
	# Primera ventana, o la cámara saltó (al cargar, al reaparecer): se reparte
	# todo de nuevo, ya avanzado, para no ver nacer las partículas a la vez.
	var prewarm: bool = not _has_window or not _window.grow(MARGIN).intersects(window)
	_window = window
	_has_window = true
	if prewarm:
		for i: int in amount:
			_spawn(i, true)
		_splash_count = 0
	for i: int in amount:
		_step(i, delta)
	if kind == Kind.DRIPS:
		_step_splashes(delta)
	queue_redraw()


## Rectángulo visible en coordenadas de Terreno, con margen, recortado al mapa
## (o a `area_tiles`).
func _camera_window() -> Rect2:
	var viewport := get_viewport()
	if viewport == null:
		return Rect2()
	var visible_rect := Rect2(Vector2.ZERO, viewport.get_visible_rect().size)
	var world: Rect2 = viewport.get_canvas_transform().affine_inverse() * visible_rect
	var local := Rect2(_terrain.to_local(world.position), world.size).grow(MARGIN)
	var limit_cells: Rect2i = area_tiles if area_tiles.has_area() else _rect
	var limit := Rect2(Vector2(limit_cells.position * TILE), Vector2(limit_cells.size * TILE))
	return local.intersection(limit)


# ------------------------------------------------------------------ rejilla


static func _shared_grid(terrain: TileMapLayer) -> Dictionary:
	if terrain.has_meta(GRID_META):
		return terrain.get_meta(GRID_META)
	var parent: Node = terrain.get_parent()
	var layers: Array[TileMapLayer] = [terrain]
	for layer_name: String in ["Plataformas", "Fondo", "Liquidos"]:
		var layer := parent.get_node_or_null(layer_name) as TileMapLayer
		if layer != null:
			layers.append(layer)
	var rect := Rect2i()
	for layer: TileMapLayer in layers:
		var used: Rect2i = layer.get_used_rect()
		if not used.has_area():
			continue
		rect = used if not rect.has_area() else rect.merge(used)
	var flags := PackedByteArray()
	flags.resize(maxi(rect.size.x * rect.size.y, 0))
	flags.fill(0)
	var grid := {"rect": rect, "flags": flags}
	_mark(grid, terrain, F_SOLID)
	_mark(grid, parent.get_node_or_null("Plataformas") as TileMapLayer, F_PLATFORM)
	_mark(grid, parent.get_node_or_null("Fondo") as TileMapLayer, F_WALL)
	var liquids := parent.get_node_or_null("Liquidos") as TileMapLayer
	if liquids != null:
		for cell: Vector2i in liquids.get_used_cells():
			_set_flag(grid, cell, F_LIQUID)
			var coords: Vector2i = liquids.get_cell_atlas_coords(cell)
			if coords == UnderkingdomMapAmbience.LAVA_SURFACE:
				_set_flag(grid, cell, F_LAVA)
			elif coords == WATER_SURFACE:
				_set_flag(grid, cell, F_WATER)
	terrain.set_meta(GRID_META, grid)
	return grid


static func _mark(grid: Dictionary, layer: TileMapLayer, flag: int) -> void:
	if layer == null:
		return
	for cell: Vector2i in layer.get_used_cells():
		_set_flag(grid, cell, flag)


static func _set_flag(grid: Dictionary, cell: Vector2i, flag: int) -> void:
	var rect: Rect2i = grid["rect"]
	if not rect.has_point(cell):
		return
	var flags: PackedByteArray = grid["flags"]
	var index: int = (cell.y - rect.position.y) * rect.size.x + (cell.x - rect.position.x)
	flags[index] = flags[index] | flag


## Bits de una celda. Fuera del mapa cuenta como roca.
func cell_flags(cell: Vector2i) -> int:
	if not _rect.has_point(cell):
		return F_SOLID
	return _flags[(cell.y - _rect.position.y) * _rect.size.x + (cell.x - _rect.position.x)]


func is_solid_cell(cell: Vector2i) -> bool:
	return cell_flags(cell) & F_SOLID != 0


## Celda abierta sin pared de fondo: se ve el parallax.
func is_sky_cell(cell: Vector2i) -> bool:
	return cell_flags(cell) & (F_SOLID | F_WALL) == 0


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


## ¿Puede vivir una partícula en esa celda? Abierta, sin líquido, dentro del
## área y del exterior o fuera de él, según `only_sky` y `avoid_sky`.
func _cell_allowed(cell: Vector2i) -> bool:
	if area_tiles.has_area() and not area_tiles.has_point(cell):
		return false
	var flags: int = cell_flags(cell)
	if flags & (F_SOLID | F_LIQUID) != 0:
		return false
	var sky: bool = flags & F_WALL == 0
	if only_sky and not sky:
		return false
	if avoid_sky and sky:
		return false
	return true


func _build_sources() -> void:
	_sources_by_row.clear()
	_runs_by_row.clear()
	if not _rect.has_area():
		return
	var cell_range: Rect2i = area_tiles.intersection(_rect) if area_tiles.has_area() else _rect
	for y: int in range(cell_range.position.y, cell_range.end.y):
		var row_sources := PackedInt32Array()
		var runs: Array[Vector2i] = []
		var run_start: int = -1
		for x: int in range(cell_range.position.x, cell_range.end.x + 1):
			var cell := Vector2i(x, y)
			var inside: bool = x < cell_range.end.x
			match kind:
				Kind.DRIPS:
					# Techo: celda abierta con roca encima.
					if inside and _cell_allowed(cell) and is_solid_cell(cell + Vector2i.UP):
						row_sources.append(x)
				Kind.EMBERS:
					if inside and cell_flags(cell) & F_LAVA != 0 and _cell_allowed(cell + Vector2i.UP):
						row_sources.append(x)
				Kind.FOG:
					# Suelo: celda abierta (sin plataforma) con roca debajo.
					var floor_cell: bool = inside and _cell_allowed(cell) \
						and cell_flags(cell) & (F_PLATFORM | F_WATER | F_LAVA) == 0 \
						and is_solid_cell(cell + Vector2i.DOWN)
					if floor_cell and run_start < 0:
						run_start = x
					elif not floor_cell and run_start >= 0:
						if x - run_start >= 2:
							runs.append(Vector2i(run_start, x - 1))
						run_start = -1
		if not row_sources.is_empty():
			_sources_by_row[y] = row_sources
		if not runs.is_empty():
			_runs_by_row[y] = runs


# ------------------------------------------------------------------ nacer


func _spawn(i: int, prewarm: bool) -> void:
	_phase[i] = _rng.randf() * TAU
	_age[i] = 0.0
	_state[i] = 0
	match kind:
		Kind.DUST:
			_spawn_dust(i, prewarm)
		Kind.FOG:
			_spawn_fog(i, prewarm)
		Kind.LEAVES:
			_spawn_leaf(i, prewarm)
		Kind.DRIPS:
			_spawn_drip(i, prewarm)
		Kind.EMBERS:
			_spawn_ember(i, prewarm)


func _spawn_dust(i: int, prewarm: bool) -> void:
	var p: Vector2 = _random_open_point(_window)
	if p.x < -1.0e8:
		return
	_pos[i] = p
	_life[i] = _rng.randf_range(life_range.x, life_range.y)
	_age[i] = _rng.randf() * _life[i] if prewarm else 0.0
	_vel[i] = wind + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 1.0)) * speed_range.y
	_state[i] = 1


func _spawn_fog(i: int, prewarm: bool) -> void:
	var runs: Array[Vector2i] = []
	var rows: Array[int] = []
	for y: int in _rows_in_window():
		if _runs_by_row.has(y):
			for run: Vector2i in _runs_by_row[y]:
				if run.y * TILE + TILE > _window.position.x and run.x * TILE < _window.end.x:
					runs.append(run)
					rows.append(y)
	if runs.is_empty():
		return
	var pick: int = _rng.randi_range(0, runs.size() - 1)
	var run: Vector2i = runs[pick]
	var x0: float = run.x * TILE
	var x1: float = (run.y + 1) * TILE
	var w: int = _rng.randi_range(fog_size_min.x, fog_size_max.x)
	var h: int = _rng.randi_range(fog_size_min.y, fog_size_max.y)
	_fog_size[i] = Vector2(w, h)
	_clip[i] = Vector2(x0, x1)
	# El jirón apoya su base en el suelo, un píxel hundido.
	var floor_y: float = (rows[pick] + 1) * TILE + 1
	_pos[i] = Vector2(_rng.randf_range(x0 - w * 0.5, x1 - w * 0.5), floor_y - h)
	var direction: float = 1.0 if _rng.randf() < 0.5 else -1.0
	if wind.x != 0.0:
		direction = signf(wind.x)
	_vel[i] = Vector2(direction * _rng.randf_range(speed_range.x, speed_range.y), 0.0)
	_life[i] = _rng.randf_range(life_range.x, life_range.y)
	_age[i] = _rng.randf() * _life[i] if prewarm else 0.0
	_state[i] = 1


func _spawn_leaf(i: int, prewarm: bool) -> void:
	var p := Vector2(-1.0e9, 0.0)
	if not prewarm:
		# Arriba de la ventana, en una columna que esté abierta allí.
		for attempt: int in 8:
			var candidate := Vector2(
				_rng.randf_range(_window.position.x, _window.end.x), _window.position.y + 1.0)
			if _cell_allowed(cell_of(candidate)):
				p = candidate
				break
	if p.x < -1.0e8:
		p = _random_open_point(_window)
	if p.x < -1.0e8:
		return
	_pos[i] = p
	_vel[i] = Vector2(wind.x, _rng.randf_range(speed_range.x, speed_range.y))
	_life[i] = _rng.randf_range(life_range.x, life_range.y)
	_age[i] = 0.0 if not prewarm else _rng.randf() * 2.0
	_state[i] = 1


func _spawn_drip(i: int, prewarm: bool) -> void:
	# Esperando: la edad negativa cuenta hacia atrás hasta colgar la gota.
	_state[i] = 0
	_age[i] = -_rng.randf_range(0.1, drip_interval) * (0.5 if prewarm else 1.0)
	_life[i] = _rng.randf_range(0.5, 0.9)


func _hang_drip(i: int) -> bool:
	var cells: Array[Vector2i] = []
	for y: int in _rows_in_window():
		if _sources_by_row.has(y):
			for x: int in _sources_by_row[y]:
				var px: float = x * TILE
				if px + TILE > _window.position.x and px < _window.end.x:
					cells.append(Vector2i(x, y))
	if cells.is_empty():
		return false
	var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
	_pos[i] = Vector2(cell.x * TILE + _rng.randi_range(2, TILE - 3), cell.y * TILE)
	_vel[i] = Vector2.ZERO
	_age[i] = 0.0
	_state[i] = 1
	return true


func _spawn_ember(i: int, prewarm: bool) -> void:
	var p := Vector2(-1.0e9, 0.0)
	if _rng.randf() >= free_ratio:
		var cells: Array[Vector2i] = []
		for y: int in _rows_in_window():
			if _sources_by_row.has(y):
				for x: int in _sources_by_row[y]:
					var px: float = x * TILE
					if px + TILE > _window.position.x and px < _window.end.x:
						cells.append(Vector2i(x, y))
		if not cells.is_empty():
			var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
			p = Vector2(cell.x * TILE + _rng.randf() * TILE, cell.y * TILE - 1.0)
	if p.x < -1.0e8:
		# En el aire, en la mitad de abajo de la ventana.
		var lower := Rect2(
			Vector2(_window.position.x, _window.position.y + _window.size.y * 0.5),
			Vector2(_window.size.x, _window.size.y * 0.5))
		p = _random_open_point(lower)
	if p.x < -1.0e8:
		return
	_life[i] = _rng.randf_range(life_range.x, life_range.y)
	var rise: float = _rng.randf_range(speed_range.x, speed_range.y)
	_vel[i] = wind + Vector2(_rng.randf_range(-3.0, 3.0), -rise)
	_pos[i] = p
	if prewarm:
		_age[i] = _rng.randf() * _life[i]
		_pos[i] = p + _vel[i] * _age[i]
		if not _cell_allowed(cell_of(_pos[i])):
			_pos[i] = p
			_age[i] = 0.0
	_state[i] = 1


## Filas de celdas que toca la ventana.
func _rows_in_window() -> Array[int]:
	var rows: Array[int] = []
	var first: int = floori(_window.position.y / TILE)
	var last: int = floori((_window.end.y - 0.01) / TILE)
	for y: int in range(first, last + 1):
		rows.append(y)
	return rows


## Punto al azar en una celda permitida del rectángulo, o (-1e9, 0) si no hay.
func _random_open_point(area: Rect2) -> Vector2:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return Vector2(-1.0e9, 0.0)
	for attempt: int in 12:
		var p := Vector2(
			_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if _cell_allowed(cell_of(p)):
			return p
	return Vector2(-1.0e9, 0.0)


# ------------------------------------------------------------------ mover


func _step(i: int, delta: float) -> void:
	if kind == Kind.DRIPS:
		_step_drip(i, delta)
		return
	if _state[i] == 0:
		# Sin sitio donde nacer en esta ventana: se reintenta de vez en cuando.
		_age[i] += delta
		if _age[i] > 0.5:
			_spawn(i, false)
		return
	_age[i] += delta
	match kind:
		Kind.DUST:
			var p: Vector2 = _pos[i] + _vel[i] * delta
			p.x += sin(_age[i] * 1.3 + _phase[i]) * sway * delta
			_pos[i] = p
			if _age[i] >= _life[i] or not _alive_at(p):
				_spawn(i, false)
		Kind.FOG:
			_pos[i] = _pos[i] + _vel[i] * delta
			var clip: Vector2 = _clip[i]
			var outside: bool = _pos[i].x > clip.y or _pos[i].x + _fog_size[i].x < clip.x
			# Lejos de la cámara renace cerca de ella.
			outside = outside or not _window.grow(MARGIN * 4.0).has_point(_pos[i])
			if _age[i] >= _life[i] or outside:
				_spawn(i, false)
		Kind.LEAVES:
			_step_leaf(i, delta)
		Kind.EMBERS:
			var p: Vector2 = _pos[i] + _vel[i] * delta
			p.x += sin(_age[i] * 2.3 + _phase[i]) * sway * delta
			_pos[i] = p
			if _age[i] >= _life[i] or not _alive_at(p):
				_spawn(i, false)


func _step_leaf(i: int, delta: float) -> void:
	if _state[i] == 2:
		# Posada: se queda y se apaga.
		if _age[i] >= _life[i] or not _window.grow(MARGIN).has_point(_pos[i]):
			_spawn(i, false)
		return
	var p: Vector2 = _pos[i] + _vel[i] * delta
	p.x += sin(_age[i] * 2.1 + _phase[i]) * sway * delta
	var cell: Vector2i = cell_of(p)
	var flags: int = cell_flags(cell)
	if flags & F_SOLID != 0 and not is_solid_cell(cell_of(_pos[i])):
		# Toca el suelo desde arriba: se posa en lo alto de la celda.
		if cell.y > cell_of(_pos[i]).y:
			_pos[i] = Vector2(p.x, cell.y * TILE - 1)
			_state[i] = 2
			_age[i] = 0.0
			_life[i] = _rng.randf_range(1.0, 2.0)
			return
		_spawn(i, false)
		return
	if flags & F_PLATFORM != 0 and fposmod(p.y, TILE) < 4.0 and fposmod(_pos[i].y, TILE) > 8.0:
		_pos[i] = Vector2(p.x, cell.y * TILE - 1)
		_state[i] = 2
		_age[i] = 0.0
		_life[i] = _rng.randf_range(1.0, 2.0)
		return
	_pos[i] = p
	if not _alive_at(p) or _age[i] >= _life[i] * 3.0:
		_spawn(i, false)


func _step_drip(i: int, delta: float) -> void:
	_age[i] += delta
	match _state[i]:
		0:
			if _age[i] >= 0.0 and not _hang_drip(i):
				_age[i] = -0.3
		1:
			if _age[i] >= _life[i]:
				_state[i] = 2
				_vel[i] = Vector2.ZERO
		2:
			var v: Vector2 = _vel[i]
			v.y = minf(v.y + gravity * delta, 240.0)
			_vel[i] = v
			var before: Vector2 = _pos[i]
			var p: Vector2 = before + v * delta
			var cell: Vector2i = cell_of(p)
			var flags: int = cell_flags(cell)
			var lands: bool = flags & (F_SOLID | F_WATER) != 0
			if not lands and flags & F_PLATFORM != 0 and cell_of(before).y < cell.y:
				lands = true
			if lands and cell.y > cell_of(before).y:
				_splash(Vector2(p.x, cell.y * TILE - 1), flags & F_WATER != 0)
				_spawn_drip(i, false)
				return
			if lands or not _window.grow(MARGIN).has_point(p):
				_spawn_drip(i, false)
				return
			_pos[i] = p


func _splash(at: Vector2, water: bool) -> void:
	var count: int = _rng.randi_range(3, 4) + (1 if water else 0)
	for n: int in count:
		if _splash_count >= _splash_pos.size():
			return
		var k: int = _splash_count
		_splash_pos[k] = at
		_splash_vel[k] = Vector2(_rng.randf_range(-30.0, 30.0), -_rng.randf_range(35.0, 65.0))
		_splash_age[k] = _rng.randf_range(0.22, 0.34)
		_splash_count += 1


func _step_splashes(delta: float) -> void:
	var k: int = 0
	while k < _splash_count:
		_splash_age[k] -= delta
		var v: Vector2 = _splash_vel[k]
		v.y += gravity * delta
		_splash_vel[k] = v
		var p: Vector2 = _splash_pos[k] + v * delta
		if _splash_age[k] <= 0.0 or is_solid_cell(cell_of(p)):
			# Se quita cambiándola por la última.
			_splash_count -= 1
			_splash_pos[k] = _splash_pos[_splash_count]
			_splash_vel[k] = _splash_vel[_splash_count]
			_splash_age[k] = _splash_age[_splash_count]
			continue
		_splash_pos[k] = p
		k += 1


func _alive_at(p: Vector2) -> bool:
	return _window.grow(MARGIN).has_point(p) and _cell_allowed(cell_of(p))


# ------------------------------------------------------------------ dibujar


func _draw() -> void:
	if not _has_window:
		return
	match kind:
		Kind.DUST:
			_draw_dust()
		Kind.FOG:
			_draw_fog()
		Kind.LEAVES:
			_draw_leaves()
		Kind.DRIPS:
			_draw_drips()
		Kind.EMBERS:
			_draw_embers()


func _px(p: Vector2) -> Vector2:
	return (p + _offset).floor()


func _draw_dust() -> void:
	for i: int in amount:
		if _state[i] == 0:
			continue
		var c: Color = color_alt if _big[i] == 1 else color
		var alpha: float = c.a * sin(PI * clampf(_age[i] / _life[i], 0.0, 1.0))
		var s := Vector2(1.0, 1.0)
		if _big[i] == 1:
			# Las grandes brillan un poco, como la escarcha.
			alpha = minf(1.0, alpha * (1.0 + 0.3 * sin(_age[i] * 4.0 + _phase[i])))
			s = Vector2(2.0, 2.0)
		if alpha <= 0.03:
			continue
		c.a = alpha
		draw_rect(Rect2(_px(_pos[i]), s), c)


func _draw_fog() -> void:
	for i: int in amount:
		if _state[i] == 0:
			continue
		var size_i := Vector2i(_fog_size[i])
		var texture: Texture2D = _fog_texture(size_i, fog_density, int(_phase[i] * 10.0) % 4)
		var fade: float = clampf(minf(_age[i], _life[i] - _age[i]) / 2.0, 0.0, 1.0)
		var top_left: Vector2 = _pos[i].floor()
		var clip: Vector2 = _clip[i]
		var left: float = maxf(top_left.x, clip.x)
		var right: float = minf(top_left.x + size_i.x, clip.y)
		if right <= left:
			continue
		var src := Rect2(left - top_left.x, 0.0, right - left, size_i.y)
		var dst := Rect2(Vector2(left, top_left.y) + _offset.floor(), src.size)
		var c: Color = color
		c.a = color.a * fade
		if c.a <= 0.02:
			continue
		draw_texture_rect_region(texture, dst, src, c)


func _draw_leaves() -> void:
	for i: int in amount:
		if _state[i] == 0:
			continue
		var alpha: float = clampf(_age[i] / 0.4, 0.0, 1.0)
		var pixels: Array = LEAF_RESTING
		if _state[i] == 2:
			alpha = clampf(1.0 - (_age[i] - _life[i] * 0.5) / (_life[i] * 0.5), 0.0, 1.0)
		else:
			var frame: int = int(floor(_age[i] * 5.0 + _phase[i] * 2.0)) % LEAF_FRAMES.size()
			pixels = LEAF_FRAMES[frame]
		if alpha <= 0.03:
			continue
		var base: Vector2 = _px(_pos[i])
		var main: Color = color_alt if _big[i] == 1 else color
		main.a *= alpha
		var shade: Color = main.darkened(0.35)
		for n: int in pixels.size():
			var offset_px: Vector2i = pixels[n]
			draw_rect(Rect2(base + Vector2(offset_px), Vector2(1.0, 1.0)), shade if n == pixels.size() - 1 else main)


func _draw_drips() -> void:
	for i: int in amount:
		match _state[i]:
			1:
				var grown: bool = _age[i] > _life[i] * 0.5
				draw_rect(Rect2(_px(_pos[i]), Vector2(1.0, 2.0 if grown else 1.0)), color)
			2:
				var speed: float = _vel[i].y
				var length: float = 3.0 if speed > 140.0 else (2.0 if speed > 60.0 else 1.0)
				var top: Vector2 = _px(_pos[i]) - Vector2(0.0, length - 1.0)
				draw_rect(Rect2(top, Vector2(1.0, length)), color)
	for k: int in _splash_count:
		var c: Color = color_alt
		c.a *= clampf(_splash_age[k] / 0.12, 0.0, 1.0)
		draw_rect(Rect2(_px(_splash_pos[k]), Vector2(1.0, 1.0)), c)


func _draw_embers() -> void:
	for i: int in amount:
		if _state[i] == 0:
			continue
		var t: float = clampf(_age[i] / _life[i], 0.0, 1.0)
		# Parpadeo: algunas brasas se apagan un instante.
		if sin(_age[i] * 17.0 + _phase[i] * 3.0) > 0.92:
			continue
		var index: int = mini(int(t * EMBER_RAMP.size()), EMBER_RAMP.size() - 1)
		var c: Color = EMBER_RAMP[index]
		c.a = color.a * clampf((1.0 - t) * 3.0, 0.0, 1.0) * clampf(_age[i] / 0.2, 0.0, 1.0)
		if c.a <= 0.03:
			continue
		var s := Vector2(2.0, 2.0) if _big[i] == 1 and t < 0.5 else Vector2(1.0, 1.0)
		draw_rect(Rect2(_px(_pos[i]), s), c)


## Jirón de niebla: tres lóbulos tramados (Bayer 4x4), más llenos en el centro
## y abajo, en dos tonos (el núcleo opaco y un borde más tenue). Blanco: lo tiñe
## `color`. Hay cuatro variantes de cada tamaño.
static func _fog_texture(size_i: Vector2i, density: float, variant: int) -> Texture2D:
	var key := Vector4i(size_i.x, size_i.y, int(density * 100.0), variant)
	if _fog_cache.has(key):
		return _fog_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var lobes: Array[Vector4] = []
	for n: int in 3:
		var rx: float = size_i.x * rng.randf_range(0.22, 0.34)
		var ry: float = size_i.y * rng.randf_range(0.6, 1.0)
		var cx: float = size_i.x * (0.25 + 0.25 * n) + rng.randf_range(-0.06, 0.06) * size_i.x
		lobes.append(Vector4(cx, size_i.y + 1.0, rx, ry))
	var image := Image.create(size_i.x, size_i.y, false, Image.FORMAT_RGBA8)
	for y: int in size_i.y:
		for x: int in size_i.x:
			var value: float = 0.0
			for lobe: Vector4 in lobes:
				var d := Vector2((x + 0.5 - lobe.x) / lobe.z, (y + 0.5 - lobe.y) / lobe.w)
				value = maxf(value, 1.0 - d.length())
			# Más densa abajo, donde apoya en el suelo.
			value *= density * (0.7 + 0.6 * float(y) / size_i.y) * 1.8
			var threshold: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			if value > threshold + 0.45:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0))
			elif value > threshold:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.5))
	var texture := ImageTexture.create_from_image(image)
	_fog_cache[key] = texture
	return texture


# ------------------------------------------------------------------ pruebas


## Posiciones de las partículas vivas, en coordenadas de Terreno (pruebas).
func live_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in amount:
		if _state[i] != 0:
			out.append(_pos[i])
	return out


## Estado de cada partícula (pruebas): ver `_state`.
func live_states() -> PackedByteArray:
	return _state


func splash_positions() -> PackedVector2Array:
	return _splash_pos.slice(0, _splash_count)


## Tramo de suelo (x0, x1 en px) de cada jirón de niebla vivo (pruebas).
func fog_clips() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in amount:
		if _state[i] != 0:
			out.append(_clip[i])
	return out


func current_window() -> Rect2:
	return _window


func source_count() -> int:
	var total: int = 0
	if kind == Kind.FOG:
		for y: int in _runs_by_row:
			total += (_runs_by_row[y] as Array).size()
	else:
		for y: int in _sources_by_row:
			total += (_sources_by_row[y] as PackedInt32Array).size()
	return total


func _find_terrain() -> TileMapLayer:
	var node: Node = get_parent()
	while node != null:
		var found := node.get_node_or_null("Terreno") as TileMapLayer
		if found != null:
			return found
		node = node.get_parent()
	return null
