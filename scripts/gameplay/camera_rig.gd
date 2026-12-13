class_name CameraRig
extends Node3D

signal camera_mode_changed(is_first_person: bool)

@export var third_person_distance: float = 4.4
@export var third_person_offset: Vector3 = Vector3(0.45, 1.58, 0.0)
@export var first_person_offset: Vector3 = Vector3(0.0, 1.62, -0.1)
@export var vehicle_distance: float = 7.4
@export var vehicle_offset: Vector3 = Vector3(0.0, 2.25, 0.0)
@export var crouch_height_delta: float = -0.55
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 75.0
@export var mouse_sensitivity_scale: float = 0.18

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var is_first_person: bool = false
var is_vehicle_mode: bool = false
var _yaw: float = 0.0
var _pitch: float = -14.0
var _current_crouch_t: float = 0.0
var _target_crouch_t: float = 0.0
var _follow_target: Node3D = null

func _ready() -> void:
	spring_arm.spring_length = third_person_distance
	position = third_person_offset
	if camera != null:
		camera.current = true
		SettingsManager.register_camera(camera)

func apply_look_delta(look_delta: Vector2) -> void:
	_yaw -= look_delta.x * mouse_sensitivity_scale
	_pitch = clampf(_pitch - look_delta.y * mouse_sensitivity_scale, min_pitch_deg, max_pitch_deg)
	rotation_degrees = Vector3(_pitch, _yaw, 0.0)

func toggle_perspective() -> bool:
	if is_vehicle_mode:
		return false
	is_first_person = not is_first_person
	spring_arm.spring_length = 0.0 if is_first_person else third_person_distance
	camera_mode_changed.emit(is_first_person)
	return is_first_person

func set_vehicle_mode(enabled: bool, target: Node3D = null) -> void:
	is_vehicle_mode = enabled
	_follow_target = target
	if enabled:
		is_first_person = false
		spring_arm.spring_length = vehicle_distance
		_pitch = clampf(_pitch, -38.0, 25.0)
	else:
		spring_arm.spring_length = third_person_distance
	camera_mode_changed.emit(false)

func set_crouched(crouched: bool) -> void:
	_target_crouch_t = 1.0 if crouched else 0.0

func update_rig(delta: float) -> void:
	if is_vehicle_mode and is_instance_valid(_follow_target):
		global_position = global_position.lerp(_follow_target.global_position + vehicle_offset, clampf(delta * 10.0, 0.0, 1.0))
		rotation_degrees = Vector3(_pitch, _yaw, 0.0)
		return

	_current_crouch_t = move_toward(_current_crouch_t, _target_crouch_t, delta * 8.0)
	var base_offset: Vector3 = first_person_offset if is_first_person else third_person_offset
	base_offset.y += _current_crouch_t * crouch_height_delta
	position = position.lerp(base_offset, clampf(delta * 14.0, 0.0, 1.0))

func get_yaw_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(_yaw))

func get_yaw_radians() -> float:
	return deg_to_rad(_yaw)
