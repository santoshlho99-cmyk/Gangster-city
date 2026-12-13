class_name TrafficLightSystem
extends Node3D

enum LightPhase {
	NS_GREEN_EW_RED,
	NS_YELLOW_EW_RED,
	NS_RED_EW_GREEN,
	NS_RED_EW_YELLOW,
}

@export var green_duration: float = 11.0
@export var yellow_duration: float = 2.5

var current_phase: int = LightPhase.NS_GREEN_EW_RED
var _phase_timer: float = 0.0

var _mat_red: StandardMaterial3D
var _mat_yellow: StandardMaterial3D
var _mat_green: StandardMaterial3D
var _mat_pole: StandardMaterial3D

var _ns_bulbs: Array[MeshInstance3D] = []
var _ew_bulbs: Array[MeshInstance3D] = []

const INTERSECTIONS: Array[Vector3] = [
	Vector3(-46.0, 0.0, -46.0),
	Vector3(46.0, 0.0, -46.0),
	Vector3(-46.0, 0.0, 46.0),
	Vector3(46.0, 0.0, 46.0),
]

func _ready() -> void:
	add_to_group(&"traffic_lights")
	_init_materials()
	_spawn_intersection_gantries()
	_apply_bulb_materials()

func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_phase_timer += delta
	var limit: float = green_duration if (current_phase == LightPhase.NS_GREEN_EW_RED or current_phase == LightPhase.NS_RED_EW_GREEN) else yellow_duration
	if _phase_timer >= limit:
		_phase_timer = 0.0
		current_phase = (current_phase + 1) % 4
		_apply_bulb_materials()

func is_green_for_axis(is_north_south: bool) -> bool:
	if is_north_south:
		return current_phase == LightPhase.NS_GREEN_EW_RED
	return current_phase == LightPhase.NS_RED_EW_GREEN

func is_near_intersection(pos: Vector3) -> bool:
	for p: Vector3 in INTERSECTIONS:
		if Vector2(pos.x - p.x, pos.z - p.z).length_squared() <= 196.0:
			return true
	return false

func _init_materials() -> void:
	_mat_pole = StandardMaterial3D.new()
	_mat_pole.albedo_color = Color(0.18, 0.2, 0.24)

	_mat_red = _make_emissive_mat(Color(1.0, 0.2, 0.2))
	_mat_yellow = _make_emissive_mat(Color(1.0, 0.78, 0.16))
	_mat_green = _make_emissive_mat(Color(0.22, 0.95, 0.42))

func _make_emissive_mat(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.2
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _spawn_intersection_gantries() -> void:
	var post_mesh: CylinderMesh = CylinderMesh.new()
	post_mesh.top_radius = 0.12
	post_mesh.bottom_radius = 0.15
	post_mesh.height = 5.4
	post_mesh.radial_segments = 8

	var bulb_mesh: BoxMesh = BoxMesh.new()
	bulb_mesh.size = Vector3(0.55, 0.55, 0.55)

	for center: Vector3 in INTERSECTIONS:
		var corner: Vector3 = center + Vector3(8.5, 0.0, 8.5)
		var post: MeshInstance3D = MeshInstance3D.new()
		post.mesh = post_mesh
		post.position = corner + Vector3(0.0, 2.7, 0.0)
		post.set_surface_override_material(0, _mat_pole)
		add_child(post)

		var ns_bulb: MeshInstance3D = MeshInstance3D.new()
		ns_bulb.mesh = bulb_mesh
		ns_bulb.position = corner + Vector3(0.0, 5.2, -0.5)
		add_child(ns_bulb)
		_ns_bulbs.append(ns_bulb)

		var ew_bulb: MeshInstance3D = MeshInstance3D.new()
		ew_bulb.mesh = bulb_mesh
		ew_bulb.position = corner + Vector3(-0.5, 5.2, 0.0)
		add_child(ew_bulb)
		_ew_bulbs.append(ew_bulb)

func _apply_bulb_materials() -> void:
	var ns_mat: Material = _mat_red
	var ew_mat: Material = _mat_red
	match current_phase:
		LightPhase.NS_GREEN_EW_RED:
			ns_mat = _mat_green
			ew_mat = _mat_red
		LightPhase.NS_YELLOW_EW_RED:
			ns_mat = _mat_yellow
			ew_mat = _mat_red
		LightPhase.NS_RED_EW_GREEN:
			ns_mat = _mat_red
			ew_mat = _mat_green
		LightPhase.NS_RED_EW_YELLOW:
			ns_mat = _mat_red
			ew_mat = _mat_yellow

	for b: MeshInstance3D in _ns_bulbs:
		b.set_surface_override_material(0, ns_mat)
	for b: MeshInstance3D in _ew_bulbs:
		b.set_surface_override_material(0, ew_mat)
