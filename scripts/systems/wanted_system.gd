class_name WantedSystem
extends Node

signal wanted_changed(stars: int, is_evading: bool)
signal busted_triggered()

@export var evade_distance: float = 68.0
@export var evade_clear_seconds: float = 10.0

var wanted_level: int = 0
var is_evading: bool = false
var _evade_timer: float = 0.0
var _police_units: Array[PoliceAI] = []

func _ready() -> void:
	add_to_group(&"wanted_system")

func register_police_units(units: Array[PoliceAI]) -> void:
	_police_units = units

func report_crime(_crime_type: String, crime_pos: Vector3, severity: int = 1) -> void:
	var next_stars: int = clampi(maxi(wanted_level, severity), 1, 5)
	if wanted_level > 0 and wanted_level < 5:
		next_stars = clampi(wanted_level + severity, 1, 5)
	wanted_level = next_stars
	is_evading = false
	_evade_timer = 0.0
	_alert_nearby_pedestrians(crime_pos)
	_update_police_dispatch()
	AudioManager.set_siren_active(true)
	wanted_changed.emit(wanted_level, is_evading)

func clear_wanted() -> void:
	wanted_level = 0
	is_evading = false
	_evade_timer = 0.0
	for p: PoliceAI in _police_units:
		p.set_pursuit_active(false, Vector3.ZERO)
	AudioManager.set_siren_active(false)
	wanted_changed.emit(0, false)

func on_player_busted() -> void:
	if wanted_level <= 0:
		return
	var player: PlayerController = GameManager.active_player as PlayerController
	if player != null:
		if player.current_vehicle != null:
			player.exit_vehicle()
		var fine: int = mini(player.stats.cash, wanted_level * 60)
		player.stats.spend_cash(fine)
		player.global_position = Vector3(24.0, 0.25, -24.0)
		player.velocity = Vector3.ZERO
		player.status_toast.emit("BUSTED! Precinct Release (-$%d)" % fine)
	clear_wanted()
	busted_triggered.emit()

func _process(delta: float) -> void:
	if wanted_level <= 0 or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var player: Node3D = GameManager.active_player
	if not is_instance_valid(player):
		return

	var closest_sq: float = INF
	for p: PoliceAI in _police_units:
		if p.active and is_instance_valid(p.vehicle):
			closest_sq = minf(closest_sq, p.vehicle.global_position.distance_squared_to(player.global_position))

	var now_evading: bool = closest_sq > evade_distance * evade_distance
	if now_evading != is_evading:
		is_evading = now_evading
		wanted_changed.emit(wanted_level, is_evading)

	if is_evading:
		_evade_timer += delta
		if _evade_timer >= evade_clear_seconds:
			if player is PlayerController:
				(player as PlayerController).status_toast.emit("Heat Evaded! +25 Rep")
				(player as PlayerController).stats.add_reputation(25)
			clear_wanted()
	else:
		_evade_timer = 0.0

func _update_police_dispatch() -> void:
	var target_units: int = mini(_police_units.size(), 1 if wanted_level <= 2 else 2)
	var player: Node3D = GameManager.active_player
	var base_pos: Vector3 = player.global_position if is_instance_valid(player) else Vector3.ZERO

	for i: int in range(_police_units.size()):
		var unit: PoliceAI = _police_units[i]
		if i < target_units and not unit.active:
			var angle: float = float(i) * 2.1 + randf_range(-0.4, 0.4)
			var spawn_pos: Vector3 = base_pos + Vector3(cos(angle) * 52.0, 0.2, sin(angle) * 52.0)
			spawn_pos.x = clampf(spawn_pos.x, -110.0, 110.0)
			spawn_pos.z = clampf(spawn_pos.z, -110.0, 110.0)
			unit.set_pursuit_active(true, spawn_pos)

func _alert_nearby_pedestrians(pos: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"pedestrian"):
		if node is PedestrianAI and (node as PedestrianAI).visible:
			if (node as PedestrianAI).global_position.distance_squared_to(pos) <= 225.0:
				(node as PedestrianAI).alert_flee(pos)
