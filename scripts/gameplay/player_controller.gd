class_name PlayerController
extends CharacterBody3D

signal stamina_changed(current: float, max_val: float)
signal health_changed(current: float, max_val: float)
signal interact_prompt_changed(prompt_text: String)
signal status_toast(message: String)

@export_group("Movement")
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.8
@export var crouch_speed: float = 2.6
@export var acceleration: float = 14.0
@export var air_acceleration: float = 4.0
@export var jump_velocity: float = 5.4
@export var turn_speed: float = 12.0

@export_group("Stats")
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 22.0
@export var stamina_regen_per_sec: float = 16.0
@export var stamina_regen_delay: float = 1.1

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_pivot: Node3D = $BodyPivot
@onready var body_mesh: MeshInstance3D = $BodyPivot/BodyMesh
@onready var visor_mesh: MeshInstance3D = $BodyPivot/VisorMesh
@onready var camera_rig: CameraRig = $CameraRig
@onready var ceiling_ray: RayCast3D = $CeilingCheck
@onready var low_ledge_ray: RayCast3D = $BodyPivot/LowLedgeRay
@onready var high_ledge_ray: RayCast3D = $BodyPivot/HighLedgeRay
@onready var interact_ray: RayCast3D = $CameraRig/SpringArm3D/Camera3D/InteractRay

const STAND_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.1
const COYOTE_TIME: float = 0.12
const JUMP_BUFFER_TIME: float = 0.10

var health: float = 100.0
var stamina: float = 100.0
var is_crouching: bool = false
var is_sprinting: bool = false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _stamina_delay_timer: float = 0.0
var _stamina_exhausted: bool = false
var _capsule_shape: CapsuleShape3D = null
var _last_prompt: String = ""
var _interact_check_timer: float = 0.0

func _ready() -> void:
	_capsule_shape = collision_shape.shape as CapsuleShape3D
	health = max_health
	stamina = max_stamina
	camera_rig.camera_mode_changed.connect(_on_camera_mode_changed)
	GameManager.register_player(self)
	stamina_changed.emit(stamina, max_stamina)
	health_changed.emit(health, max_health)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if GameManager.current_state == GameManager.GameState.PLAYING:
			InputManager.set_mouse_capture(true)

func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	var look_delta: Vector2 = InputManager.consume_look_delta(delta)
	if look_delta.length_squared() > 0.0:
		camera_rig.apply_look_delta(look_delta)
	camera_rig.update_rig(delta)

	if InputManager.is_action_just_pressed(&"toggle_camera"):
		camera_rig.toggle_perspective()

	if InputManager.is_action_just_pressed(&"crouch"):
		if is_crouching:
			if not ceiling_ray.is_colliding():
				_set_crouch(false)
		else:
			_set_crouch(true)

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if InputManager.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var move_input: Vector2 = InputManager.get_move_vector()
	var auto_sprint_thresh: float = float(SettingsManager.get_value("gameplay", "auto_sprint_threshold", 0.85))
	var wants_sprint: bool = InputManager.is_action_pressed(&"sprint") or (
		InputManager.should_show_touch_controls() and move_input.length() >= auto_sprint_thresh
	)

	var is_moving: bool = move_input.length_squared() > 0.02
	if wants_sprint and is_moving and not is_crouching and not _stamina_exhausted and is_on_floor():
		is_sprinting = true
		stamina = maxf(0.0, stamina - stamina_drain_per_sec * delta)
		_stamina_delay_timer = stamina_regen_delay
		if stamina <= 0.0:
			_stamina_exhausted = true
			is_sprinting = false
		stamina_changed.emit(stamina, max_stamina)
	else:
		is_sprinting = false
		if _stamina_delay_timer > 0.0:
			_stamina_delay_timer -= delta
		elif stamina < max_stamina:
			stamina = minf(max_stamina, stamina + stamina_regen_per_sec * delta)
			if _stamina_exhausted and stamina >= 15.0:
				_stamina_exhausted = false
			stamina_changed.emit(stamina, max_stamina)

	var target_speed: float = walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif is_sprinting:
		target_speed = sprint_speed

	var yaw_basis: Basis = camera_rig.get_yaw_basis()
	var wish_dir: Vector3 = (yaw_basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()
	if not is_moving:
		wish_dir = Vector3.ZERO

	var accel: float = acceleration if is_on_floor() else air_acceleration
	velocity.x = move_toward(velocity.x, wish_dir.x * target_speed, accel * delta)
	velocity.z = move_toward(velocity.z, wish_dir.z * target_speed, accel * delta)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		if _can_vault_low_ledge():
			_perform_vault_stub()
		else:
			if is_crouching and not ceiling_ray.is_colliding():
				_set_crouch(false)
			velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		InputManager.trigger_haptic(18)

	if camera_rig.is_first_person:
		body_pivot.rotation.y = camera_rig.get_yaw_radians()
	elif is_moving:
		var target_angle: float = atan2(-wish_dir.x, -wish_dir.z)
		body_pivot.rotation.y = lerp_angle(body_pivot.rotation.y, target_angle, clampf(turn_speed * delta, 0.0, 1.0))

	move_and_slide()

	_interact_check_timer += delta
	if _interact_check_timer >= 0.1:
		_interact_check_timer = 0.0
		_update_interaction_prompt()

	if InputManager.is_action_just_pressed(&"interact"):
		_try_interact()

	if InputManager.is_action_just_pressed(&"enter_exit_vehicle"):
		_try_vehicle_stub()

func _set_crouch(crouch: bool) -> void:
	is_crouching = crouch
	camera_rig.set_crouched(crouch)
	if _capsule_shape != null:
		var target_h: float = CROUCH_HEIGHT if crouch else STAND_HEIGHT
		_capsule_shape.height = target_h
		collision_shape.position.y = target_h * 0.5
		body_pivot.scale.y = target_h / STAND_HEIGHT

func _can_vault_low_ledge() -> bool:
	return low_ledge_ray.is_colliding() and not high_ledge_ray.is_colliding()

func _perform_vault_stub() -> void:
	velocity.y = jump_velocity * 1.15
	var forward: Vector3 = -body_pivot.global_transform.basis.z
	velocity.x = forward.x * sprint_speed * 0.85
	velocity.z = forward.z * sprint_speed * 0.85
	status_toast.emit("Vault (Stub)")

func _update_interaction_prompt() -> void:
	var next_prompt: String = ""
	if interact_ray.is_colliding():
		var col: Object = interact_ray.get_collider()
		if col is Node:
			var node: Node = col as Node
			if node.is_in_group(&"vehicle_stub"):
				next_prompt = "Enter Vehicle [F / CAR] (Phase 3 Stub)"
			elif node.is_in_group(&"interactable"):
				var label: String = String(node.get_meta("prompt", "Interact"))
				next_prompt = "%s [E / USE]" % label

	if next_prompt != _last_prompt:
		_last_prompt = next_prompt
		interact_prompt_changed.emit(next_prompt)

func _try_interact() -> void:
	if not interact_ray.is_colliding():
		return
	var col: Object = interact_ray.get_collider()
	if col is Node:
		var node: Node = col as Node
		if node.is_in_group(&"interactable"):
			InputManager.trigger_haptic(25)
			var msg: String = String(node.get_meta("feedback", "Interacted with test prop."))
			status_toast.emit(msg)

func _try_vehicle_stub() -> void:
	if interact_ray.is_colliding():
		var col: Object = interact_ray.get_collider()
		if col is Node and (col as Node).is_in_group(&"vehicle_stub"):
			InputManager.trigger_haptic(30)
			status_toast.emit("Vehicle driving unlocks in Phase 3.")
			return
	status_toast.emit("No vehicle in range.")

func _on_camera_mode_changed(first_person: bool) -> void:
	body_mesh.visible = not first_person
	visor_mesh.visible = not first_person
