class_name VehicleController
extends CharacterBody3D

signal vehicle_stats_changed(speed_kmh: float, fuel: float, health_pct: float)

@export var vehicle_name: String = "Harbor Sedan"
@export var max_speed: float = 24.0
@export var reverse_speed: float = 9.0
@export var engine_accel: float = 15.0
@export var brake_decel: float = 24.0
@export var coast_drag: float = 4.2
@export var turn_rate: float = 2.35
@export var max_fuel: float = 100.0
@export var max_health: float = 100.0
@export var is_police_car: bool = false

@onready var body_visual: Node3D = $BodyVisual
@onready var body_mesh: MeshInstance3D = $BodyVisual/ChassisMesh
@onready var headlight_left: MeshInstance3D = $BodyVisual/HeadlightL
@onready var headlight_right: MeshInstance3D = $BodyVisual/HeadlightR
@onready var wheel_fl: MeshInstance3D = $BodyVisual/WheelFL
@onready var wheel_fr: MeshInstance3D = $BodyVisual/WheelFR
@onready var wheel_rl: MeshInstance3D = $BodyVisual/WheelRL
@onready var wheel_rr: MeshInstance3D = $BodyVisual/WheelRR
@onready var exit_point_left: Marker3D = $ExitLeft
@onready var exit_point_right: Marker3D = $ExitRight

var is_player_driven: bool = false
var fuel: float = 100.0
var health: float = 100.0
var _forward_speed: float = 0.0
var _steer_visual: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float

# External AI control inputs (used when TrafficAI or PoliceAI drives)
var ai_throttle: float = 0.0
var ai_steer: float = 0.0
var ai_handbrake: bool = false

func _ready() -> void:
	add_to_group(&"vehicle")
	fuel = max_fuel
	health = max_health

func set_body_color(col: Color) -> void:
	if body_mesh == null:
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	mat.metallic = 0.25
	body_mesh.set_surface_override_material(0, mat)

func set_headlights_enabled(enabled: bool) -> void:
	var mat_on: StandardMaterial3D = StandardMaterial3D.new()
	mat_on.albedo_color = Color(1.0, 0.96, 0.78) if enabled else Color(0.55, 0.55, 0.55)
	if enabled:
		mat_on.emission_enabled = true
		mat_on.emission = Color(1.0, 0.94, 0.72)
		mat_on.emission_energy_multiplier = 2.0
	if headlight_left != null:
		headlight_left.set_surface_override_material(0, mat_on)
	if headlight_right != null:
		headlight_right.set_surface_override_material(0, mat_on)

func set_player_control(active: bool) -> void:
	is_player_driven = active
	if not active:
		ai_throttle = 0.0
		ai_steer = 0.0
		ai_handbrake = false
		AudioManager.set_engine_hum(false)
	else:
		emit_stats()

func refuel_and_repair() -> void:
	fuel = max_fuel
	health = max_health
	emit_stats()

func get_exit_position() -> Vector3:
	if exit_point_left != null:
		return exit_point_left.global_position
	return global_position + (-global_transform.basis.x * 2.2) + Vector3(0, 0.4, 0)

func _physics_process(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	var handbrake: bool = false

	if is_player_driven and GameManager.current_state == GameManager.GameState.PLAYING:
		var move_v: Vector2 = InputManager.get_move_vector()
		var accel_btn: float = 1.0 if InputManager.is_action_pressed(&"vehicle_accelerate") else 0.0
		var brake_btn: float = 1.0 if InputManager.is_action_pressed(&"vehicle_brake_reverse") else 0.0
		var steer_l: float = 1.0 if InputManager.is_action_pressed(&"vehicle_steer_left") else 0.0
		var steer_r: float = 1.0 if InputManager.is_action_pressed(&"vehicle_steer_right") else 0.0

		throttle = clampf((accel_btn - brake_btn) - move_v.y, -1.0, 1.0)
		steer = clampf((steer_l - steer_r) - move_v.x, -1.0, 1.0)
		handbrake = InputManager.is_action_pressed(&"vehicle_handbrake")

		if InputManager.is_action_just_pressed(&"attack_use"):
			AudioManager.play_sfx("horn", 0.02)
	elif not is_player_driven:
		throttle = ai_throttle
		steer = ai_steer
		handbrake = ai_handbrake

	if fuel <= 0.0 and is_player_driven:
		throttle = 0.0

	# Longitudinal acceleration
	if handbrake:
		_forward_speed = move_toward(_forward_speed, 0.0, brake_decel * 1.3 * delta)
	elif throttle > 0.05:
		_forward_speed = move_toward(_forward_speed, max_speed * throttle, engine_accel * delta)
	elif throttle < -0.05:
		if _forward_speed > 0.5:
			_forward_speed = move_toward(_forward_speed, 0.0, brake_decel * delta)
		else:
			_forward_speed = move_toward(_forward_speed, reverse_speed * throttle, engine_accel * 0.7 * delta)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, coast_drag * delta)

	# Steering scales with speed so cars don't spin in place
	var speed_factor: float = clampf(absf(_forward_speed) / 5.0, 0.0, 1.0)
	var dir_sign: float = 1.0 if _forward_speed >= -0.1 else -1.0
	var drift_boost: float = 1.35 if handbrake and absf(_forward_speed) > 6.0 else 1.0
	rotation.y += steer * turn_rate * speed_factor * dir_sign * drift_boost * delta

	var forward_dir: Vector3 = -global_transform.basis.z
	velocity.x = forward_dir.x * _forward_speed
	velocity.z = forward_dir.z * _forward_speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.1

	var prev_speed: float = absf(_forward_speed)
	move_and_slide()

	# Crash check
	if get_slide_collision_count() > 0 and prev_speed > 10.0:
		var after_speed: float = Vector2(velocity.x, velocity.z).length()
		if prev_speed - after_speed > 6.0:
			health = maxf(10.0, health - (prev_speed - after_speed) * 1.4)
			_forward_speed = after_speed * (1.0 if _forward_speed >= 0.0 else -1.0)
			if is_player_driven:
				AudioManager.play_sfx("hit", 0.08)
				InputManager.trigger_haptic(45)

	# Visual polish: wheel spin & chassis roll/pitch
	_steer_visual = move_toward(_steer_visual, steer * 0.42, delta * 6.0)
	if wheel_fl != null:
		wheel_fl.rotation.y = _steer_visual
		wheel_fr.rotation.y = _steer_visual
	var wheel_spin: float = -_forward_speed * delta * 2.5
	var wheels: Array[MeshInstance3D] = [wheel_fl, wheel_fr, wheel_rl, wheel_rr]
	for w: MeshInstance3D in wheels:
		if w != null:
			w.rotate_x(wheel_spin)
	if body_visual != null:
		body_visual.rotation.z = lerpf(body_visual.rotation.z, -steer * speed_factor * 0.06, delta * 8.0)
		body_visual.rotation.x = lerpf(body_visual.rotation.x, -throttle * 0.03, delta * 8.0)

	if is_player_driven:
		if absf(_forward_speed) > 0.5:
			fuel = maxf(0.0, fuel - absf(_forward_speed) * 0.015 * delta)
		AudioManager.set_engine_hum(true, absf(_forward_speed) / max_speed)
		emit_stats()

func get_speed_kmh() -> float:
	return absf(_forward_speed) * 3.6

func emit_stats() -> void:
	vehicle_stats_changed.emit(get_speed_kmh(), fuel, (health / max_health) * 100.0)
