class_name CityDistrict
extends Node3D

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle_sedan.tscn")

@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $Player
@onready var day_night: DayNightCycle = $DayNightCycle
@onready var wanted_system: WantedSystem = $WantedSystem
@onready var population_mgr: CityPopulationManager = $CityPopulationManager
@onready var mission_mgr: MissionManager = $MissionManager
@onready var traffic_lights: TrafficLightSystem = $TrafficLightSystem
@onready var weather_system: WeatherSystem = $WeatherSystem
@onready var hud: GameHUD = $HUD

var _mat_asphalt: StandardMaterial3D
var _mat_sidewalk: StandardMaterial3D
var _mat_tower: StandardMaterial3D
var _mat_brick: StandardMaterial3D
var _mat_accent_bldg: StandardMaterial3D
var _mat_park: StandardMaterial3D
var _mat_lamp_bulb: StandardMaterial3D
var _mat_stripe: StandardMaterial3D

func _ready() -> void:
	population_mgr.add_to_group(&"population_mgr")
	SettingsManager.register_scene_targets(player.camera_rig.camera, sun_light, world_env)
	_init_shared_materials()
	_build_city_geometry()
	_build_hlod_skyline_chunks()
	_spawn_starter_vehicles()
	_spawn_interactive_stations()

	wanted_system.register_police_units(population_mgr.get_police_units())
	day_night.setup(sun_light, world_env, _mat_lamp_bulb)
	weather_system.setup(world_env)
	WorldStreamer.set_viewer(player)
	hud.bind_city_systems(day_night, wanted_system, mission_mgr, self)

	if GameManager.pending_load_slot >= 0:
		var loaded: Dictionary = SaveManager.load_slot(GameManager.pending_load_slot)
		GameManager.pending_load_slot = -1
		if not loaded.is_empty():
			if loaded.has("player"):
				player.from_save_dict(loaded["player"] as Dictionary)
			if loaded.has("time_hours"):
				day_night.set_time_hours(float(loaded["time_hours"]))
			player.status_toast.emit("Loaded Saved Game")

func _exit_tree() -> void:
	WorldStreamer.clear_chunks()

func save_current_progress(slot: int = 0) -> bool:
	var payload: Dictionary = {
		"player": player.to_save_dict(),
		"time_hours": day_night.time_of_day_hours,
	}
	var ok: bool = SaveManager.save_slot(slot, payload)
	if ok:
		AudioManager.play_sfx("cash", 0.0)
		player.status_toast.emit("Game Saved to Slot %d" % (slot + 1))
	return ok

func _init_shared_materials() -> void:
	_mat_asphalt = StandardMaterial3D.new()
	_mat_asphalt.albedo_color = Color(0.15, 0.16, 0.18)
	_mat_asphalt.roughness = 0.92

	_mat_sidewalk = StandardMaterial3D.new()
	_mat_sidewalk.albedo_color = Color(0.45, 0.47, 0.50)
	_mat_sidewalk.roughness = 0.85

	_mat_tower = StandardMaterial3D.new()
	_mat_tower.albedo_color = Color(0.24, 0.31, 0.40)
	_mat_tower.roughness = 0.45

	_mat_brick = StandardMaterial3D.new()
	_mat_brick.albedo_color = Color(0.54, 0.36, 0.30)
	_mat_brick.roughness = 0.82

	_mat_accent_bldg = StandardMaterial3D.new()
	_mat_accent_bldg.albedo_color = Color(0.30, 0.34, 0.39)
	_mat_accent_bldg.roughness = 0.65

	_mat_park = StandardMaterial3D.new()
	_mat_park.albedo_color = Color(0.20, 0.44, 0.24)
	_mat_park.roughness = 0.95

	_mat_lamp_bulb = StandardMaterial3D.new()
	_mat_lamp_bulb.albedo_color = Color(1.0, 0.92, 0.72)
	_mat_lamp_bulb.emission = Color(1.0, 0.86, 0.55)
	_mat_lamp_bulb.emission_energy_multiplier = 2.4

	_mat_stripe = StandardMaterial3D.new()
	_mat_stripe.albedo_color = Color(0.92, 0.82, 0.28)
	_mat_stripe.roughness = 0.8

func _build_city_geometry() -> void:
	# 1. Asphalt ground plane + collider (260m x 260m)
	var ground: StaticBody3D = StaticBody3D.new()
	var g_col: CollisionShape3D = CollisionShape3D.new()
	var g_box: BoxShape3D = BoxShape3D.new()
	g_box.size = Vector3(260, 1, 260)
	g_col.shape = g_box
	g_col.position = Vector3(0, -0.5, 0)
	ground.add_child(g_col)

	var g_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(260, 260)
	g_mesh.mesh = plane
	g_mesh.set_surface_override_material(0, _mat_asphalt)
	ground.add_child(g_mesh)
	add_child(ground)

	# 2. Boundary perimeter curbs so players/cars stay in the vertical slice cleanly
	_add_static_box(Vector3(0, 1.0, -128), Vector3(260, 2.0, 2.0), _mat_sidewalk, false)
	_add_static_box(Vector3(0, 1.0, 128), Vector3(260, 2.0, 2.0), _mat_sidewalk, false)
	_add_static_box(Vector3(-128, 1.0, 0), Vector3(2.0, 2.0, 260), _mat_sidewalk, false)
	_add_static_box(Vector3(128, 1.0, 0), Vector3(2.0, 2.0, 260), _mat_sidewalk, false)

	# 3. 3x3 City Block Grid (centers at -68, 0, +68; block footprint 28x28m sidewalks + buildings)
	var coords: Array[float] = [-68.0, 0.0, 68.0]
	var bldg_heights: Array[float] = [18.0, 26.0, 14.0, 22.0, 12.0, 30.0, 16.0, 24.0, 20.0]
	var idx: int = 0

	for bx: float in coords:
		for bz: float in coords:
			# Sidewalk pad (32m x 32m, 0.16m high)
			_add_static_box(Vector3(bx, 0.08, bz), Vector3(32.0, 0.16, 32.0), _mat_sidewalk, false)

			# Center Plaza (0,0) has open park + statue/fountain instead of solid building
			if is_zero_approx(bx) and is_zero_approx(bz):
				_add_static_box(Vector3(0, 0.18, 0), Vector3(20.0, 0.06, 20.0), _mat_park, false)
				_add_static_box(Vector3(0, 1.1, 0), Vector3(2.4, 2.0, 2.4), _mat_accent_bldg, false)
			else:
				var h: float = float(bldg_heights[idx % bldg_heights.size()])
				var mat: StandardMaterial3D = _mat_tower if idx % 3 == 0 else (_mat_brick if idx % 3 == 1 else _mat_accent_bldg)
				_add_static_box(Vector3(bx, h * 0.5 + 0.16, bz), Vector3(20.0, h, 20.0), mat, true)
			idx += 1

	# 4. MultiMesh Road Stripes (1 draw call)
	_build_road_stripes_multimesh()

	# 5. MultiMesh Streetlights & Park Trees (3 draw calls total)
	_build_streetlights_and_trees()

func _build_hlod_skyline_chunks() -> void:
	var ring_offsets: Array[int] = [-2, -1, 0, 1, 2]
	var hlod_mat: StandardMaterial3D = StandardMaterial3D.new()
	hlod_mat.albedo_color = Color(0.18, 0.22, 0.29)
	hlod_mat.roughness = 0.95

	for gx: int in ring_offsets:
		for gz: int in ring_offsets:
			if absi(gx) <= 1 and absi(gz) <= 1:
				continue
			var chunk_node: Node3D = Node3D.new()
			chunk_node.position = Vector3(float(gx) * 100.0, 0.0, float(gz) * 100.0)
			for i: int in range(3):
				var mi: MeshInstance3D = MeshInstance3D.new()
				var bm: BoxMesh = BoxMesh.new()
				var h: float = 22.0 + float((absi(gx * 7 + gz * 3 + i * 5)) % 28)
				bm.size = Vector3(24.0, h, 24.0)
				mi.mesh = bm
				mi.position = Vector3(float(i - 1) * 30.0, h * 0.5, float((i % 2) * 24 - 12))
				mi.set_surface_override_material(0, hlod_mat)
				chunk_node.add_child(mi)
			add_child(chunk_node)
			WorldStreamer.register_chunk(Vector2i(gx, gz), chunk_node)

func _add_static_box(pos: Vector3, sz: Vector3, mat: StandardMaterial3D, add_occluder: bool) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mesh_inst.mesh = bm
	mesh_inst.set_surface_override_material(0, mat)
	body.add_child(mesh_inst)

	if add_occluder:
		var occ: OccluderInstance3D = OccluderInstance3D.new()
		var box_occ: BoxOccluder3D = BoxOccluder3D.new()
		box_occ.size = sz * 0.96
		occ.occluder = box_occ
		body.add_child(occ)

	add_child(body)

func _build_road_stripes_multimesh() -> void:
	var transforms: Array[Transform3D] = []
	var lanes: Array[float] = [-46.0, 46.0, -90.0, 90.0]
	for lane: float in lanes:
		for step_i: int in range(-10, 11):
			var offset: float = float(step_i) * 10.0
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(offset, 0.02, lane)))
			transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(lane, 0.02, offset)))

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var stripe_mesh: BoxMesh = BoxMesh.new()
	stripe_mesh.size = Vector3(3.8, 0.02, 0.28)
	mm.mesh = stripe_mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	mmi.multimesh = mm
	mmi.material_override = _mat_stripe
	add_child(mmi)

func _build_streetlights_and_trees() -> void:
	var pole_xfs: Array[Transform3D] = []
	var bulb_xfs: Array[Transform3D] = []
	var block_centers: Array[float] = [-68.0, 0.0, 68.0]
	var corners: Array[Vector2] = [Vector2(-15, -15), Vector2(15, 15)]
	for bx: float in block_centers:
		for bz: float in block_centers:
			for corner: Vector2 in corners:
				var px: float = bx + corner.x
				var pz: float = bz + corner.y
				pole_xfs.append(Transform3D(Basis.IDENTITY, Vector3(px, 2.6, pz)))
				bulb_xfs.append(Transform3D(Basis.IDENTITY, Vector3(px, 5.2, pz)))

	var pole_mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var pole_mm: MultiMesh = MultiMesh.new()
	pole_mm.transform_format = MultiMesh.TRANSFORM_3D
	var pole_mesh: CylinderMesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.1
	pole_mesh.bottom_radius = 0.14
	pole_mesh.height = 5.0
	pole_mesh.radial_segments = 8
	pole_mm.mesh = pole_mesh
	pole_mm.instance_count = pole_xfs.size()
	for i: int in range(pole_xfs.size()):
		pole_mm.set_instance_transform(i, pole_xfs[i])
	pole_mmi.multimesh = pole_mm
	pole_mmi.material_override = _mat_accent_bldg
	add_child(pole_mmi)

	var bulb_mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var bulb_mm: MultiMesh = MultiMesh.new()
	bulb_mm.transform_format = MultiMesh.TRANSFORM_3D
	var bulb_mesh: BoxMesh = BoxMesh.new()
	bulb_mesh.size = Vector3(0.42, 0.22, 0.42)
	bulb_mm.mesh = bulb_mesh
	bulb_mm.instance_count = bulb_xfs.size()
	for i: int in range(bulb_xfs.size()):
		bulb_mm.set_instance_transform(i, bulb_xfs[i])
	bulb_mmi.multimesh = bulb_mm
	bulb_mmi.material_override = _mat_lamp_bulb
	add_child(bulb_mmi)

	# Park trees around Central Plaza
	var tree_pos: Array[Vector3] = [
		Vector3(-8, 2.2, -8), Vector3(8, 2.2, -8),
		Vector3(-8, 2.2, 8), Vector3(8, 2.2, 8),
	]
	var tree_mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var tree_mm: MultiMesh = MultiMesh.new()
	tree_mm.transform_format = MultiMesh.TRANSFORM_3D
	var canopy: SphereMesh = SphereMesh.new()
	canopy.radius = 1.8
	canopy.height = 3.2
	canopy.radial_segments = 10
	canopy.rings = 6
	tree_mm.mesh = canopy
	tree_mm.instance_count = tree_pos.size()
	for i: int in range(tree_pos.size()):
		tree_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, tree_pos[i]))
	tree_mmi.multimesh = tree_mm
	tree_mmi.material_override = _mat_park
	add_child(tree_mmi)

func _spawn_starter_vehicles() -> void:
	var car1: VehicleController = VEHICLE_SCENE.instantiate() as VehicleController
	car1.vehicle_name = "Harbor GT"
	car1.max_speed = 28.0
	car1.position = Vector3(18.0, 0.15, 6.0)
	add_child(car1)
	car1.set_body_color(Color(0.14, 0.72, 0.88))

	var car2: VehicleController = VEHICLE_SCENE.instantiate() as VehicleController
	car2.vehicle_name = "Urban Sedan"
	car2.position = Vector3(-18.0, 0.15, -6.0)
	car2.rotation_degrees.y = 180.0
	add_child(car2)
	car2.set_body_color(Color(0.88, 0.56, 0.16))

func _spawn_interactive_stations() -> void:
	_create_station("safehouse", "Safehouse (Rest & Save)", Vector3(-14.0, 0.18, 12.0), Color(0.18, 0.78, 0.96))
	_create_station("market", "24/7 Harbor Market", Vector3(14.0, 0.18, 12.0), Color(0.24, 0.85, 0.45))
	_create_station("gigs", "Gig Dispatch Terminal", Vector3(14.0, 0.18, -12.0), Color(0.96, 0.72, 0.18))
	_create_station("garage", "PitStop Fuel & Repair", Vector3(-14.0, 0.18, -12.0), Color(0.92, 0.36, 0.28))

func _create_station(station_type: String, prompt: String, pos: Vector3, col: Color) -> void:
	var station: StaticBody3D = StaticBody3D.new()
	station.position = pos
	station.add_to_group(&"interactable")
	station.set_meta("station_type", station_type)
	station.set_meta("prompt", prompt)

	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.4, 1.8, 1.4)
	shape.shape = box
	shape.position = Vector3(0, 0.9, 0)
	station.add_child(shape)

	var kiosk: MeshInstance3D = MeshInstance3D.new()
	var km: BoxMesh = BoxMesh.new()
	km.size = Vector3(1.1, 1.7, 1.1)
	kiosk.mesh = km
	kiosk.position = Vector3(0, 0.85, 0)
	var kmat: StandardMaterial3D = StandardMaterial3D.new()
	kmat.albedo_color = col
	kmat.emission_enabled = true
	kmat.emission = col
	kmat.emission_energy_multiplier = 0.8
	kiosk.set_surface_override_material(0, kmat)
	station.add_child(kiosk)

	var pad: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 2.0
	pm.bottom_radius = 2.0
	pm.height = 0.06
	pm.radial_segments = 16
	pad.mesh = pm
	pad.position = Vector3(0, 0.04, 0)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(col.r, col.g, col.b, 0.38)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad.set_surface_override_material(0, pmat)
	station.add_child(pad)

	add_child(station)
