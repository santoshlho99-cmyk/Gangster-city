class_name MissionManager
extends Node

signal mission_updated(active: bool, title: String, objective: String, distance_m: float, time_left: float)
signal mission_completed(title: String, reward_cash: int)
signal mission_failed(title: String, reason: String)

const MISSIONS: Array = [
	{
		"id": "courier_docks",
		"title": "Harbor Courier",
		"objective": "Deliver parcel to North Plaza",
		"target": Vector3(0.0, 0.2, -54.0),
		"reward": 120,
		"rep": 20,
		"time_limit": 75.0,
	},
	{
		"id": "speed_run",
		"title": "Avenue Express",
		"objective": "Reach East Industrial Drop",
		"target": Vector3(54.0, 0.2, 68.0),
		"reward": 185,
		"rep": 35,
		"time_limit": 65.0,
	},
	{
		"id": "vip_pickup",
		"title": "Neon District Ride",
		"objective": "Pick up client at West Park",
		"target": Vector3(-54.0, 0.2, -68.0),
		"reward": 150,
		"rep": 25,
		"time_limit": 70.0,
	},
]

var active_mission: Dictionary = {}
var is_active: bool = false
var time_left: float = 0.0

var _beacon: MeshInstance3D = null
var _ui_timer: float = 0.0

func _ready() -> void:
	_create_beacon()

func _create_beacon() -> void:
	_beacon = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.3
	cyl.bottom_radius = 1.3
	cyl.height = 18.0
	cyl.radial_segments = 14
	_beacon.mesh = cyl

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.78, 0.15, 0.42)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.76, 0.15)
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon.set_surface_override_material(0, mat)
	_beacon.visible = false
	add_child(_beacon)

func get_mission_catalog() -> Array:
	return MISSIONS

func start_mission(index: int) -> void:
	if index < 0 or index >= MISSIONS.size():
		return
	active_mission = (MISSIONS[index] as Dictionary).duplicate()
	is_active = true
	time_left = float(active_mission["time_limit"])
	var target: Vector3 = active_mission["target"] as Vector3
	_beacon.global_position = target + Vector3(0.0, 9.0, 0.0)
	_beacon.visible = true
	AudioManager.play_sfx("click", 0.0)
	_emit_progress(target)

func abandon_mission() -> void:
	if not is_active:
		return
	var title: String = String(active_mission.get("title", "Mission"))
	is_active = false
	_beacon.visible = false
	mission_failed.emit(title, "Abandoned")
	mission_updated.emit(false, "", "", 0.0, 0.0)

func _process(delta: float) -> void:
	if not is_active or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var player: PlayerController = GameManager.active_player as PlayerController
	if not is_instance_valid(player):
		return

	time_left -= delta
	var target: Vector3 = active_mission["target"] as Vector3
	var dist_sq: float = Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length_squared()

	if dist_sq <= 20.25: # 4.5m radius
		_complete_mission(player)
		return

	if time_left <= 0.0:
		var title: String = String(active_mission["title"])
		is_active = false
		_beacon.visible = false
		player.status_toast.emit("Mission Failed: Time Expired")
		mission_failed.emit(title, "Time expired")
		mission_updated.emit(false, "", "", 0.0, 0.0)
		return

	_ui_timer += delta
	if _ui_timer >= 0.2:
		_ui_timer = 0.0
		_emit_progress(target)

func _emit_progress(target: Vector3) -> void:
	var player: Node3D = GameManager.active_player
	var dist: float = 0.0
	if is_instance_valid(player):
		dist = Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
	mission_updated.emit(true, String(active_mission["title"]), String(active_mission["objective"]), dist, time_left)

func _complete_mission(player: PlayerController) -> void:
	var title: String = String(active_mission["title"])
	var reward: int = int(active_mission["reward"])
	var rep: int = int(active_mission["rep"])
	is_active = false
	_beacon.visible = false
	player.stats.add_cash(reward)
	player.stats.add_reputation(rep)
	player.status_toast.emit("%s Complete! +$%d (+%d Rep)" % [title, reward, rep])
	mission_completed.emit(title, reward)
	mission_updated.emit(false, "", "", 0.0, 0.0)
