class_name PlayerController
extends CharacterBody3D

signal stamina_changed(current: float, max_val: float)
signal health_changed(current: float, max_val: float)
signal interact_prompt_changed(prompt_text: String)
signal status_toast(message: String)
signal vehicle_mode_changed(in_vehicle: bool, vehicle: VehicleController)
signal interaction_triggered(station_type: String, node: Node)

@export_group("Movement")
@export var walk_speed: float = 4.8
@export var sprint_speed: float = 8.2
@export var crouch_speed: float = 2.7
@export var acceleration: float = 15.0
@export var air_acceleration: float = 4.5
@export var jump_velocity: float = 5.6
@export var turn_speed: float = 12.0

@export_group("Stats")
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 20.0
@export var stamina_regen_per_sec: float = 18.0
@export var stamina_regen_delay: float = 1.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_pivot: Node3D = $BodyPivot
@onready var body_mesh: MeshInstance3D = $BodyPivot/BodyMesh
@onready var visor_mesh: MeshInstance3D = $BodyPivot/VisorMesh
@onready var camera_rig: CameraRig = $CameraRig
@onready var ceiling_ray: RayCast3D = $CeilingCheck
@onready var low_ledge_ray: RayCast3D = $BodyPivot/LowLedgeRay
@onready var high_ledge_ray: RayCast3D = $BodyPivot/HighLedgeRay
@onready var interact_ray: RayCast3D = $CameraRig/SpringArm3D/Camera3D/InteractRay
@onready var stats: PlayerStats = $PlayerStats

const STAND_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.1
const COYOTE_TIME: float = 0.12
const JUMP_BUFFER_TIME: float = 0.10

var health: float = 100.0
var stamina: float = 100.0
var is_crouching: bool = false
var is_sprinting: bool = false
var current_vehicle: VehicleController = null

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _stamina_delay_timer: float = 0.0
var _stamina_exhausted: bool = false
var _capsule_shape: CapsuleShape3D = null
var _last_prompt: String = ""
var _interact_check_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _nearby_interactable: Node = null

func _ready() -> void:
	add_to_group(&"player")
	_capsule_shape = collision_shape.shape as CapsuleShape3D
	health = max_health
	stamina = max_stamina
	camera_rig.camera_mode_changed.connect(_on_camera_mode_changed)
	GameManager.register_player(self)
	stamina_changed.emit(stamina, max_stamina)
	health_changed.emit(health, max_health)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.device != -1 and GameManager.current_state == GameManager.GameState.PLAYING:
			InputManager.set_mouse_capture(true)

func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta

	var look_delta: Vector2 = InputManager.consume_look_delta(delta)
	if look_delta.length_squared() > 0.0:
		camera_rig.apply_look_delta(look_delta)

	if current_vehicle != null:
		global_position = current_vehicle.global_position
		camera_rig.update_rig(delta)
		if InputManager.is_action_just_pressed(&"enter_exit_vehicle"):
			exit_vehicle()
		if InputManager.is_action_just_pressed(&"interact"):
			_try_nearby_station_while_driving()
		return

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
		AudioManager.play_sfx("jump", 0.05)
		InputManager.trigger_haptic(18)

	if camera_rig.is_first_person:
		body_pivot.rotation.y = camera_rig.get_yaw_radians()
	elif is_moving:
		var target_angle: float = atan2(-wish_dir.x, -wish_dir.z)
		body_pivot.rotation.y = lerp_angle(body_pivot.rotation.y, target_angle, clampf(turn_speed * delta, 0.0, 1.0))

	move_and_slide()

	_interact_check_timer += delta
	if _interact_check_timer >= 0.12:
		_interact_check_timer = 0.0
		_update_interaction_prompt()

	if InputManager.is_action_just_pressed(&"interact"):
		_try_interact()

	if InputManager.is_action_just_pressed(&"enter_exit_vehicle"):
		_try_enter_nearest_vehicle()

	if InputManager.is_action_just_pressed(&"attack_use") and _attack_cooldown <= 0.0:
		_perform_melee_attack()

func apply_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	InputManager.trigger_haptic(40)
	if health <= 0.0:
		_respawn_at_hospital()

func heal(amount: float) -> void:
	health = clampf(health + amount, 0.0, max_health)
	health_changed.emit(health, max_health)

func _respawn_at_hospital() -> void:
	if current_vehicle != null:
		exit_vehicle()
	var fine: int = mini(stats.cash, 75)
	if fine > 0:
		stats.spend_cash(fine)
	health = max_health
	stamina = max_stamina
	stats.restore_hunger(35.0)
	stats.restore_energy(45.0)
	global_position = Vector3(-18.0, 0.25, 18.0)
	velocity = Vector3.ZERO
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
	status_toast.emit("Hospital Respawn (-$%d)" % fine)
	get_tree().call_group(&"wanted_system", &"clear_wanted")

func enter_vehicle(veh: VehicleController) -> void:
	if veh == null or current_vehicle != null:
		return
	current_vehicle = veh
	GameManager.active_vehicle = veh
	collision_shape.disabled = true
	body_pivot.visible = false
	velocity = Vector3.ZERO

	# If hijacking an AI traffic vehicle, alert witnesses / wanted system
	if veh.has_meta("ai_occupied") and bool(veh.get_meta("ai_occupied")):
		veh.set_meta("ai_occupied", false)
		veh.set_meta("hijacked", true)
		stats.crimes_committed += 1
		get_tree().call_group(&"wanted_system", &"report_crime", "vehicle_theft", veh.global_position, 1)

	veh.set_player_control(true)
	camera_rig.top_level = true
	camera_rig.global_position = veh.global_position + camera_rig.vehicle_offset
	camera_rig.set_vehicle_mode(true, veh)
	vehicle_mode_changed.emit(true, veh)
	interact_prompt_changed.emit("")
	AudioManager.play_sfx("click", 0.0)
	status_toast.emit("Entered %s" % veh.vehicle_name)

func exit_vehicle() -> void:
	if current_vehicle == null:
		return
	var exit_pos: Vector3 = current_vehicle.get_exit_position()
	current_vehicle.set_player_control(false)
	current_vehicle = null
	GameManager.active_vehicle = null

	camera_rig.top_level = false
	camera_rig.set_vehicle_mode(false, null)
	global_position = exit_pos
	collision_shape.disabled = false
	body_pivot.visible = true
	vehicle_mode_changed.emit(false, null)
	AudioManager.play_sfx("click", 0.0)

func _try_enter_nearest_vehicle() -> void:
	var best_veh: VehicleController = null
	var best_dist_sq: float = 16.0 # 4.0m radius
	for node: Node in get_tree().get_nodes_in_group(&"vehicle"):
		if node is VehicleController:
			var v: VehicleController = node as VehicleController
			if not v.visible:
				continue
			var d_sq: float = global_position.distance_squared_to(v.global_position)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_veh = v
	if best_veh != null:
		enter_vehicle(best_veh)
	else:
		status_toast.emit("Move closer to a vehicle")

func _perform_melee_attack() -> void:
	_attack_cooldown = 0.42
	AudioManager.play_sfx("hit", 0.1)
	var forward: Vector3 = -body_pivot.global_transform.basis.z
	var hit_origin: Vector3 = global_position + Vector3(0, 1.0, 0) + forward * 1.1
	var hit_any: bool = false
	for node: Node in get_tree().get_nodes_in_group(&"pedestrian"):
		if node is Node3D and node.visible:
			var ped: Node3D = node as Node3D
			if ped.global_position.distance_squared_to(hit_origin) <= 3.4:
				if ped.has_method("on_hit_by_player"):
					ped.call("on_hit_by_player", forward)
				hit_any = true
	if hit_any:
		stats.crimes_committed += 1
		get_tree().call_group(&"wanted_system", &"report_crime", "assault", global_position, 1)
		InputManager.trigger_haptic(35)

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
	status_toast.emit("Vault!")

func _update_interaction_prompt() -> void:
	var next_prompt: String = ""
	_nearby_interactable = null

	# Check nearby interactive stations first (4.2m radius)
	var best_station_dist: float = 17.64
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		if node is Node3D:
			var d_sq: float = global_position.distance_squared_to((node as Node3D).global_position)
			if d_sq < best_station_dist:
				best_station_dist = d_sq
				_nearby_interactable = node

	if _nearby_interactable != null:
		var label: String = String(_nearby_interactable.get_meta("prompt", "Interact"))
		next_prompt = "%s [E / USE]" % label
	else:
		# Check nearest vehicle within 3.8m
		var best_v_dist: float = 14.44
		for node: Node in get_tree().get_nodes_in_group(&"vehicle"):
			if node is VehicleController and (node as VehicleController).visible:
				var d_sq: float = global_position.distance_squared_to((node as VehicleController).global_position)
				if d_sq < best_v_dist:
					best_v_dist = d_sq
					next_prompt = "Drive %s [F / CAR]" % (node as VehicleController).vehicle_name

	if next_prompt != _last_prompt:
		_last_prompt = next_prompt
		interact_prompt_changed.emit(next_prompt)

func _try_interact() -> void:
	if _nearby_interactable == null:
		return
	InputManager.trigger_haptic(25)
	AudioManager.play_sfx("click", 0.0)
	var station_type: String = String(_nearby_interactable.get_meta("station_type", "generic"))
	interaction_triggered.emit(station_type, _nearby_interactable)

func _try_nearby_station_while_driving() -> void:
	if current_vehicle == null:
		return
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		if node is Node3D and String(node.get_meta("station_type", "")) == "garage":
			if current_vehicle.global_position.distance_squared_to((node as Node3D).global_position) <= 36.0:
				interaction_triggered.emit("garage", node)
				return

func set_outfit_color(col: Color) -> void:
	if body_mesh == null:
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	body_mesh.set_surface_override_material(0, mat)

func _on_camera_mode_changed(first_person: bool) -> void:
	body_mesh.visible = not first_person
	visor_mesh.visible = not first_person

func to_save_dict() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"health": health,
		"stamina": stamina,
		"stats": stats.to_dict(),
	}

func from_save_dict(d: Dictionary) -> void:
	var p: Array = d.get("pos", [0.0, 0.2, 0.0])
	if p.size() == 3:
		global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	health = float(d.get("health", max_health))
	stamina = float(d.get("stamina", max_stamina))
	if d.has("stats"):
		stats.from_dict(d["stats"] as Dictionary)
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
