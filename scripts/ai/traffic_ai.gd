class_name TrafficAI
extends Node

@export var cruise_speed: float = 0.55

var vehicle: VehicleController = null
var waypoints: PackedVector3Array = PackedVector3Array()
var wp_idx: int = 0
var active: bool = false

var _traffic_lights: TrafficLightSystem = null

func setup(veh: VehicleController, route: PackedVector3Array, start_idx: int) -> void:
	vehicle = veh
	waypoints = route
	wp_idx = start_idx % maxi(1, route.size())
	active = true
	if vehicle != null:
		vehicle.set_meta("ai_occupied", true)
		vehicle.visible = true
		vehicle.set_physics_process(true)
		var col: CollisionShape3D = vehicle.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			col.set_deferred("disabled", false)
		if not waypoints.is_empty():
			vehicle.global_position = waypoints[wp_idx]
			var next_wp: Vector3 = waypoints[(wp_idx + 1) % waypoints.size()]
			var dir: Vector3 = (next_wp - vehicle.global_position)
			dir.y = 0.0
			if dir.length_squared() > 0.01:
				vehicle.rotation.y = atan2(-dir.x, -dir.z)
			wp_idx = (wp_idx + 1) % waypoints.size()

func deactivate() -> void:
	active = false
	if vehicle != null and not vehicle.is_player_driven:
		vehicle.ai_throttle = 0.0
		vehicle.ai_steer = 0.0
		vehicle.visible = false
		vehicle.set_physics_process(false)
		var col: CollisionShape3D = vehicle.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			col.set_deferred("disabled", true)

func _physics_process(_delta: float) -> void:
	if not active or vehicle == null or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if vehicle.is_player_driven or bool(vehicle.get_meta("hijacked", false)):
		active = false
		return
	if waypoints.is_empty():
		return

	if _traffic_lights == null:
		_traffic_lights = get_tree().get_first_node_in_group(&"traffic_lights") as TrafficLightSystem

	var target: Vector3 = waypoints[wp_idx]
	var to_target: Vector3 = target - vehicle.global_position
	to_target.y = 0.0
	if to_target.length_squared() < 25.0:
		wp_idx = (wp_idx + 1) % waypoints.size()
		target = waypoints[wp_idx]
		to_target = target - vehicle.global_position
		to_target.y = 0.0

	var forward: Vector3 = -vehicle.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var desired: Vector3 = to_target.normalized()

	var cross_y: float = forward.cross(desired).y
	vehicle.ai_steer = clampf(cross_y * 2.2, -1.0, 1.0)

	var yield_stop: bool = false

	# Yield for player directly ahead
	if is_instance_valid(GameManager.active_player):
		var to_player: Vector3 = GameManager.active_player.global_position - vehicle.global_position
		to_player.y = 0.0
		if to_player.length_squared() < 56.0 and forward.dot(to_player.normalized()) > 0.65:
			yield_stop = true

	# Yield for red traffic light near intersection
	if not yield_stop and _traffic_lights != null and _traffic_lights.is_near_intersection(vehicle.global_position):
		var moving_ns: bool = absf(forward.z) > absf(forward.x)
		if not _traffic_lights.is_green_for_axis(moving_ns):
			yield_stop = true

	vehicle.ai_handbrake = yield_stop
	vehicle.ai_throttle = 0.0 if yield_stop else cruise_speed
