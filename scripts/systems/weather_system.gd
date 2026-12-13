class_name WeatherSystem
extends Node3D

signal weather_changed(weather_id: int, label: String)

enum WeatherType {
	CLEAR,
	OVERCAST,
	RAIN,
	FOG,
}

const WEATHER_NAMES: Dictionary = {
	WeatherType.CLEAR: "Clear Skies",
	WeatherType.OVERCAST: "Overcast",
	WeatherType.RAIN: "Harbor Rain",
	WeatherType.FOG: "Coastal Fog",
}

@export var auto_cycle_seconds: float = 120.0

var current_weather: int = WeatherType.CLEAR
var _world_env: WorldEnvironment = null
var _rain_particles: GPUParticles3D = null
var _cycle_timer: float = 0.0
var _target_fog_density: float = 0.0022

func setup(world_env: WorldEnvironment) -> void:
	_world_env = world_env
	_build_rain_particles()
	SettingsManager.graphics_applied.connect(_refresh_particle_budget)
	set_weather(WeatherType.CLEAR)

func set_weather(weather_id: int) -> void:
	current_weather = weather_id
	_cycle_timer = 0.0
	match current_weather:
		WeatherType.CLEAR:
			_target_fog_density = 0.0020
		WeatherType.OVERCAST:
			_target_fog_density = 0.0045
		WeatherType.RAIN:
			_target_fog_density = 0.0065
		WeatherType.FOG:
			_target_fog_density = 0.0150

	_refresh_particle_budget()
	AudioManager.set_rain_ambience(current_weather == WeatherType.RAIN)
	weather_changed.emit(current_weather, String(WEATHER_NAMES.get(current_weather, "Clear")))

func cycle_weather() -> void:
	set_weather((current_weather + 1) % 4)

func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	_cycle_timer += delta
	if _cycle_timer >= auto_cycle_seconds:
		cycle_weather()

	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_density = lerpf(_world_env.environment.fog_density, _target_fog_density, clampf(delta * 1.5, 0.0, 1.0))

	if _rain_particles != null and _rain_particles.emitting and is_instance_valid(GameManager.active_player):
		var p_pos: Vector3 = GameManager.active_player.global_position
		_rain_particles.global_position = Vector3(p_pos.x, p_pos.y + 13.0, p_pos.z)

func _build_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.9
	_rain_particles.visibility_aabb = AABB(Vector3(-18, -16, -18), Vector3(36, 20, 36))

	var pmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(16.0, 0.5, 16.0)
	pmat.direction = Vector3(0.05, -1.0, 0.02)
	pmat.spread = 3.0
	pmat.initial_velocity_min = 18.0
	pmat.initial_velocity_max = 24.0
	_rain_particles.process_material = pmat

	var drop: BoxMesh = BoxMesh.new()
	drop.size = Vector3(0.03, 0.65, 0.03)
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.72, 0.84, 0.98, 0.42)
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dmat
	_rain_particles.draw_pass_1 = drop
	_rain_particles.emitting = false
	add_child(_rain_particles)

func _refresh_particle_budget() -> void:
	if _rain_particles == null:
		return
	var density: float = float(SettingsManager.get_value("graphics", "foliage_density", 0.7))
	var preset: int = int(SettingsManager.get_value("graphics", "preset", SettingsSchema.PresetId.MEDIUM))
	var allow_rain: bool = current_weather == WeatherType.RAIN and preset != SettingsSchema.PresetId.BATTERY_SAVER and density > 0.15
	_rain_particles.emitting = allow_rain
	_rain_particles.amount = maxi(40, roundi(240.0 * density))
