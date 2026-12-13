extends Node

## Phase 1 Stub / Interface for 100m x 100m chunk-based world streaming.
## Full threaded chunk loading & HLOD swapping lands in Phase 2.

signal active_chunk_changed(chunk_coord: Vector2i)

@export var chunk_size: float = 100.0
@export var active_radius_chunks: int = 1

var current_chunk: Vector2i = Vector2i.ZERO
var streaming_enabled: bool = false

func world_to_chunk(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / chunk_size),
		floori(world_pos.z / chunk_size)
	)

func update_viewer_position(world_pos: Vector3) -> void:
	if not streaming_enabled:
		return
	var next_chunk: Vector2i = world_to_chunk(world_pos)
	if next_chunk != current_chunk:
		current_chunk = next_chunk
		active_chunk_changed.emit(current_chunk)
