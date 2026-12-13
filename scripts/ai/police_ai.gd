class_name PoliceAI
extends Node

@export var pursuit_throttle: float = 0.88

var vehicle: VehicleController = null
var active: bool = false
var _bust_timer: float = 0.0
var _flash_timer: float = 0.0
var _light_bar: MeshInstance3D = null
var _red_mat: StandardMaterial3D = null
var _blue_mat: StandardMaterial3D = null

func _ready() -> void:
	vehicle = get_parent() as VehicleController
	if vehicle != null:
		vehicle.is_police_car = true
		vehicle.vehicle_name = "District Patrol"
		vehicle.max_speed = 27.0
		vehicle.set_body_color(Color(0.08, 0.11, 0.17))
		_attach_light_bar()
	set_pursuit_active(false, Vector3.ZERO)

func _attach_light_bar() -> void:
	var visual: Node3D = vehicle.get_node_or_null("BodyVisual") as Node3D
	if visual == null:
		return
	_light_bar = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.1, 0.16, 0.34)
	_light_bar.mesh = bm
	_light_bar.position = Vector3(0.0, 1.62, 0.1)

	_red_mat = StandardMaterial3D.new()
	_red_mat.albedo_color = Color(1.0, 0.15, 0.2)
	_red_mat.emission_enabled = true
	_red_mat.emission = Color(1.0, 0.15, 0.2)
	_red_mat.emission_energy_multiplier = 3.0

	_blue_mat = StandardMaterial3D.new()
	_blue_mat.albedo_color = Color(0.15, 0.45, 1.0)
	_blue_mat.emission_enabled = true
	_blue_mat.emission = Color(0.15, 0.45, 1.0)
	_blue_mat.emission_energy_multiplier = 3.0

	_light_bar.set_surface_override_material(0, _red_mat)
	visual.add_child(_light_bar)

func set_pursuit_active(enabled: bool, spawn_pos: Vector3) -> void:
	active = enabled
	_bust_timer = 0.0
	if vehicle == null:
		return
	vehicle.visible = enabled
	vehicle.set_physics_process(enabled)
	vehicle.get_node("CollisionShape3D").set_deferred("disabled", not enabled)
	if enabled:
		vehicle.global_position = spawn_pos
		if is_instance_valid(GameManager.active_player):
			var d: Vector3 = GameManager.active_player.global_position - spawn_pos
			d.y = 0.0
			if d.length_squared() > 0.1:
				vehicle.rotation.y = atan2(-d.x, -d.z)
	else:
		vehicle.ai_throttle = 0.0
		vehicle.ai_steer = 0.0
		vehicle.ai_handbrake = true

func _physics_process(delta: float) -> void:
	if not active or vehicle == null or vehicle.is_player_driven:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	_flash_timer += delta
	if _light_bar != null and _flash_timer >= 0.22:
		_flash_timer = 0.0
		var cur: Material = _light_bar.get_surface_override_material(0)
		_light_bar.set_surface_override_material(0, _blue_mat if cur == _red_mat else _red_mat)

	var player: Node3D = GameManager.active_player
	if not is_instance_valid(player):
		return

	var to_player: Vector3 = player.global_position - vehicle.global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	if dist > 4.0:
		var forward: Vector3 = -vehicle.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var desired: Vector3 = to_player.normalized()
		vehicle.ai_steer = clampf(forward.cross(desired).y * 2.5, -1.0, 1.0)
		vehicle.ai_handbrake = false
		vehicle.ai_throttle = pursuit_throttle if dist > 12.0 else 0.55
		_bust_timer = maxf(0.0, _bust_timer - delta)
	else:
		vehicle.ai_throttle = 0.0
		vehicle.ai_handbrake = true
		if player is PlayerController:
			var pc: PlayerController = player as PlayerController
			var player_spd: float = pc.current_vehicle.get_speed_kmh() if pc.current_vehicle != null else pc.velocity.length() * 3.6
			if player_spd < 8.0:
				_bust_timer += delta
				if _bust_timer >= 2.6:
					_bust_timer = 0.0
					get_tree().call_group(&"wanted_system", &"on_player_busted")
			else:
				_bust_timer = 0.0
