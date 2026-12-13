extends Node

signal active_chunk_changed(chunk_coord: Vector2i)
signal chunk_visibility_updated(active_count: int)

@export var chunk_size: float = 100.0
@export var detail_radius: int = 1
@export var hlod_radius: int = 2

var current_chunk: Vector2i = Vector2i.ZERO
var streaming_enabled: bool = false

var _chunks: Dictionary = {} # Vector2i -> Node3D
var _poll_timer: float = 0.0
var _viewer: Node3D = null

func register_chunk(coord: Vector2i, node: Node3D) -> void:
	_chunks[coord] = node

func clear_chunks() -> void:
	_chunks.clear()
	streaming_enabled = false

func set_viewer(viewer: Node3D) -> void:
	_viewer = viewer
	streaming_enabled = is_instance_valid(_viewer)
	if streaming_enabled:
		current_chunk = world_to_chunk(_viewer.global_position)
		_refresh_chunk_visibility()

func world_to_chunk(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / chunk_size),
		floori(world_pos.z / chunk_size)
	)

func _process(delta: float) -> void:
	if not streaming_enabled or not is_instance_valid(_viewer):
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_poll_timer += delta
	if _poll_timer >= 0.25:
		_poll_timer = 0.0
		update_viewer_position(_viewer.global_position)

func update_viewer_position(world_pos: Vector3) -> void:
	if not streaming_enabled:
		return
	var next_chunk: Vector2i = world_to_chunk(world_pos)
	if next_chunk != current_chunk:
		current_chunk = next_chunk
		active_chunk_changed.emit(current_chunk)
		_refresh_chunk_visibility()

func _refresh_chunk_visibility() -> void:
	var visible_count: int = 0
	var max_dist: int = hlod_radius
	if float(SettingsManager.get_value("graphics", "draw_distance", 280.0)) < 180.0:
		max_dist = detail_radius

	for coord: Vector2i in _chunks.keys():
		var node: Node3D = _chunks[coord] as Node3D
		if not is_instance_valid(node):
			continue
		var dx: int = absi(coord.x - current_chunk.x)
		var dz: int = absi(coord.y - current_chunk.y)
		var chebyshev: int = maxi(dx, dz)
		var is_vis: bool = chebyshev <= max_dist
		node.visible = is_vis
		if is_vis:
			visible_count += 1
	chunk_visibility_updated.emit(visible_count)
