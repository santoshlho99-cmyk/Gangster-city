class_name DayNightCycle
extends Node

signal time_updated(hour: int, minute: int, is_night: bool)

@export var day_length_seconds: float = 180.0
@export var start_hour: float = 10.5

var time_of_day_hours: float = 10.5
var sun_light: DirectionalLight3D = null
var world_env: WorldEnvironment = null

var _is_night: bool = false
var _last_minute: int = -1
var _sky_mat: ProceduralSkyMaterial = null
var _lamp_mat: StandardMaterial3D = null

func setup(sun: DirectionalLight3D, env_node: WorldEnvironment, lamp_material: StandardMaterial3D) -> void:
	sun_light = sun
	world_env = env_node
	_lamp_mat = lamp_material
	time_of_day_hours = start_hour
	if world_env != null and world_env.environment != null and world_env.environment.sky != null:
		_sky_mat = world_env.environment.sky.sky_material as ProceduralSkyMaterial
	_apply_atmosphere()

func set_time_hours(h: float) -> void:
	time_of_day_hours = fposmod(h, 24.0)
	_apply_atmosphere()

func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var hours_per_sec: float = 24.0 / maxf(30.0, day_length_seconds)
	time_of_day_hours = fposmod(time_of_day_hours + hours_per_sec * delta, 24.0)
	_apply_atmosphere()

func _apply_atmosphere() -> void:
	var hour_int: int = int(time_of_day_hours)
	var min_int: int = int((time_of_day_hours - float(hour_int)) * 60.0)
	var now_night: bool = time_of_day_hours < 6.2 or time_of_day_hours >= 19.2

	if min_int != _last_minute or now_night != _is_night:
		_last_minute = min_int
		if now_night != _is_night:
			_is_night = now_night
			_update_night_visuals()
		time_updated.emit(hour_int, min_int, _is_night)

	# Sun angle: 6:00 = sunrise, 12:00 = noon, 18:00 = sunset
	var sun_progress: float = (time_of_day_hours - 6.0) / 12.0
	var elev_deg: float = sin(clampf(sun_progress, 0.0, 1.0) * PI) * 68.0
	if _is_night:
		elev_deg = 22.0

	if sun_light != null:
		sun_light.rotation_degrees = Vector3(-elev_deg, -35.0 + time_of_day_hours * 8.0, 0.0)
		if _is_night:
			sun_light.light_color = Color(0.45, 0.56, 0.85)
			sun_light.light_energy = 0.28
		elif time_of_day_hours < 8.0 or time_of_day_hours > 17.0:
			sun_light.light_color = Color(1.0, 0.72, 0.48)
			sun_light.light_energy = 0.85
		else:
			sun_light.light_color = Color(1.0, 0.97, 0.92)
			sun_light.light_energy = 1.15

	if _sky_mat != null:
		if _is_night:
			_sky_mat.sky_top_color = Color(0.03, 0.05, 0.12)
			_sky_mat.sky_horizon_color = Color(0.08, 0.12, 0.22)
		elif time_of_day_hours < 8.0 or time_of_day_hours > 17.0:
			_sky_mat.sky_top_color = Color(0.22, 0.30, 0.55)
			_sky_mat.sky_horizon_color = Color(0.92, 0.56, 0.36)
		else:
			_sky_mat.sky_top_color = Color(0.20, 0.45, 0.78)
			_sky_mat.sky_horizon_color = Color(0.66, 0.78, 0.90)

func _update_night_visuals() -> void:
	if _lamp_mat != null:
		_lamp_mat.emission_enabled = _is_night
	get_tree().call_group(&"population_mgr", &"set_headlights_for_night", _is_night)
