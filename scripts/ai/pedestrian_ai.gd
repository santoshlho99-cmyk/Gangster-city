class_name PedestrianAI
extends CharacterBody3D

enum State {
	POOL_IDLE,
	WANDER,
	FLEE,
	KNOCKED_OUT,
}

@export var walk_speed: float = 2.1
@export var flee_speed: float = 5.4

@onready var body_mesh: MeshInstance3D = $BodyMesh

var state: int = State.POOL_IDLE
var waypoints: PackedVector3Array = PackedVector3Array()
var _wp_idx: int = 0
var _health: float = 40.0
var _state_timer: float = 0.0
var _flee_origin: Vector3 = Vector3.ZERO

func _ready() -> void:
	add_to_group(&"pedestrian")
	set_pooled_active(false)

func set_pooled_active(active: bool) -> void:
	visible = active
	set_physics_process(active)
	$CollisionShape3D.set_deferred("disabled", not active)
	if active:
		state = State.WANDER
		_health = 40.0
		rotation.x = 0.0
	else:
		state = State.POOL_IDLE

func assign_route(route: PackedVector3Array, start_idx: int, tint: Color) -> void:
	waypoints = route
	_wp_idx = start_idx % maxi(1, route.size())
	if not waypoints.is_empty():
		global_position = waypoints[_wp_idx]
		_wp_idx = (_wp_idx + 1) % waypoints.size()
	if body_mesh != null:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = tint
		body_mesh.set_surface_override_material(0, mat)

func on_hit_by_player(impulse_dir: Vector3) -> void:
	if state == State.KNOCKED_OUT or state == State.POOL_IDLE:
		return
	_health -= 25.0
	_flee_origin = global_position - impulse_dir
	if _health <= 0.0:
		state = State.KNOCKED_OUT
		_state_timer = 5.0
		rotation.x = deg_to_rad(85.0)
		if is_instance_valid(GameManager.active_player) and GameManager.active_player is PlayerController:
			(GameManager.active_player as PlayerController).stats.add_cash(randi_range(12, 35))
	else:
		state = State.FLEE
		_state_timer = 6.0

func alert_flee(danger_pos: Vector3) -> void:
	if state == State.WANDER:
		_flee_origin = danger_pos
		state = State.FLEE
		_state_timer = 5.0

func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	if state == State.KNOCKED_OUT:
		_state_timer -= delta
		if _state_timer <= 0.0:
			set_pooled_active(true)
			if not waypoints.is_empty():
				global_position = waypoints[_wp_idx]
		return

	var player: Node3D = GameManager.active_player
	var dist_sq: float = global_position.distance_squared_to(player.global_position) if is_instance_valid(player) else 0.0

	var target_dir: Vector3 = Vector3.ZERO
	var spd: float = walk_speed

	if state == State.FLEE:
		_state_timer -= delta
		target_dir = (global_position - _flee_origin)
		target_dir.y = 0.0
		spd = flee_speed
		if _state_timer <= 0.0:
			state = State.WANDER
	elif not waypoints.is_empty():
		var target_wp: Vector3 = waypoints[_wp_idx]
		var to_wp: Vector3 = target_wp - global_position
		to_wp.y = 0.0
		if to_wp.length_squared() < 2.25:
			_wp_idx = (_wp_idx + 1) % waypoints.size()
		else:
			target_dir = to_wp

	if target_dir.length_squared() > 0.001:
		target_dir = target_dir.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-target_dir.x, -target_dir.z), clampf(delta * 8.0, 0.0, 1.0))

		# Distance-scaled physics: full move_and_slide near player, cheap transform step afar
		if dist_sq < 3600.0:
			velocity.x = target_dir.x * spd
			velocity.z = target_dir.z * spd
			velocity.y = -0.2
			move_and_slide()
		else:
			global_position += target_dir * spd * delta
