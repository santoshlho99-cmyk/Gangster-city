class_name CityPopulationManager
extends Node

const PED_SCENE: PackedScene = preload("res://scenes/npcs/pedestrian.tscn")
const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle_sedan.tscn")

const MAX_PED_POOL: int = 18
const MAX_TRAFFIC_POOL: int = 8
const MAX_POLICE_POOL: int = 2

var _ped_pool: Array[PedestrianAI] = []
var _traffic_pool: Array[TrafficAI] = []
var _police_pool: Array[PoliceAI] = []

var _ped_routes: Array = []
var _road_routes: Array = []
var _budget_timer: float = 0.0

func _ready() -> void:
	_build_routes()
	_allocate_pools()
	SettingsManager.graphics_applied.connect(_apply_density_budgets)
	call_deferred("_apply_density_budgets")

func _process(delta: float) -> void:
	_budget_timer += delta
	if _budget_timer >= 2.0:
		_budget_timer = 0.0
		_apply_density_budgets()

func get_police_units() -> Array[PoliceAI]:
	return _police_pool

func set_headlights_for_night(is_night: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"vehicle"):
		if node is VehicleController:
			(node as VehicleController).set_headlights_enabled(is_night)

func _build_routes() -> void:
	# Sidewalk loop routes around city blocks (outside 20x20 building footprints)
	_ped_routes = [
		PackedVector3Array([
			Vector3(-13, 0.18, -13), Vector3(13, 0.18, -13),
			Vector3(13, 0.18, 13), Vector3(-13, 0.18, 13),
		]),
		PackedVector3Array([
			Vector3(-81, 0.18, -81), Vector3(-55, 0.18, -81),
			Vector3(-55, 0.18, -55), Vector3(-81, 0.18, -55),
		]),
		PackedVector3Array([
			Vector3(55, 0.18, 55), Vector3(81, 0.18, 55),
			Vector3(81, 0.18, 81), Vector3(55, 0.18, 81),
		]),
	]

	# Road lane loops along city avenues (+/- 44m and +/- 4m)
	_road_routes = [
		PackedVector3Array([
			Vector3(-46, 0.1, -46), Vector3(46, 0.1, -46),
			Vector3(46, 0.1, 46), Vector3(-46, 0.1, 46),
		]),
		PackedVector3Array([
			Vector3(90, 0.1, -90), Vector3(-90, 0.1, -90),
			Vector3(-90, 0.1, 90), Vector3(90, 0.1, 90),
		]),
	]

func _allocate_pools() -> void:
	var ped_colors: Array = [
		Color(0.82, 0.36, 0.34),
		Color(0.35, 0.68, 0.52),
		Color(0.76, 0.68, 0.32),
		Color(0.54, 0.45, 0.78),
	]
	for i: int in range(MAX_PED_POOL):
		var ped: PedestrianAI = PED_SCENE.instantiate() as PedestrianAI
		add_child(ped)
		var route: PackedVector3Array = _ped_routes[i % _ped_routes.size()]
		ped.assign_route(route, i, ped_colors[i % ped_colors.size()])
		_ped_pool.append(ped)

	var car_colors: Array = [
		Color(0.82, 0.22, 0.22),
		Color(0.24, 0.62, 0.42),
		Color(0.85, 0.68, 0.18),
		Color(0.68, 0.72, 0.76),
		Color(0.42, 0.28, 0.68),
	]
	for i: int in range(MAX_TRAFFIC_POOL):
		var veh: VehicleController = VEHICLE_SCENE.instantiate() as VehicleController
		veh.vehicle_name = "City Coupe"
		add_child(veh)
		veh.set_body_color(car_colors[i % car_colors.size()])
		var ai: TrafficAI = TrafficAI.new()
		veh.add_child(ai)
		ai.deactivate()
		_traffic_pool.append(ai)

	for i: int in range(MAX_POLICE_POOL):
		var p_veh: VehicleController = VEHICLE_SCENE.instantiate() as VehicleController
		add_child(p_veh)
		var p_ai: PoliceAI = PoliceAI.new()
		p_veh.add_child(p_ai)
		_police_pool.append(p_ai)

func _apply_density_budgets() -> void:
	var ped_cap: int = PerformanceManager.get_crowd_budget(MAX_PED_POOL)
	for i: int in range(_ped_pool.size()):
		var ped: PedestrianAI = _ped_pool[i]
		var should_active: bool = i < ped_cap
		if should_active and ped.state == PedestrianAI.State.POOL_IDLE:
			ped.set_pooled_active(true)
		elif not should_active and ped.state != PedestrianAI.State.POOL_IDLE:
			ped.set_pooled_active(false)

	var car_cap: int = PerformanceManager.get_traffic_budget(MAX_TRAFFIC_POOL)
	for i: int in range(_traffic_pool.size()):
		var ai: TrafficAI = _traffic_pool[i]
		if ai.vehicle != null and (ai.vehicle.is_player_driven or bool(ai.vehicle.get_meta("hijacked", false))):
			continue
		var should_active: bool = i < car_cap
		if should_active and not ai.active:
			var route: PackedVector3Array = _road_routes[i % _road_routes.size()]
			ai.setup(ai.vehicle, route, i)
		elif not should_active and ai.active:
			ai.deactivate()
