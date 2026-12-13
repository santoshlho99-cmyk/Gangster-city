extends Node

signal metrics_updated(snapshot: Dictionary)

var current_fps: float = 0.0
var frame_time_ms: float = 0.0
var draw_calls: int = 0
var primitives: int = 0
var effective_res_scale: float = 1.0

var _sample_timer: float = 0.0
var _frame_time_accum: float = 0.0
var _frame_count: int = 0
var _drs_cooldown: float = 0.0

const SAMPLE_INTERVAL: float = 0.5

func _process(delta: float) -> void:
	_sample_timer += delta
	_frame_time_accum += delta
	_frame_count += 1
	if _drs_cooldown > 0.0:
		_drs_cooldown -= delta

	if _sample_timer < SAMPLE_INTERVAL:
		return

	var avg_dt: float = _frame_time_accum / maxf(1.0, float(_frame_count))
	current_fps = Engine.get_frames_per_second()
	frame_time_ms = avg_dt * 1000.0
	draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	primitives = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

	var vp: Viewport = get_viewport()
	if vp != null:
		effective_res_scale = vp.scaling_3d_scale
		_evaluate_dynamic_resolution(vp, avg_dt)

	metrics_updated.emit({
		"fps": current_fps,
		"frame_ms": frame_time_ms,
		"draw_calls": draw_calls,
		"primitives": primitives,
		"res_scale": effective_res_scale,
	})

	_sample_timer = 0.0
	_frame_time_accum = 0.0
	_frame_count = 0

func _evaluate_dynamic_resolution(vp: Viewport, avg_dt: float) -> void:
	if not bool(SettingsManager.get_value("graphics", "dynamic_res_enabled", false)):
		return
	if _drs_cooldown > 0.0:
		return

	var fps_cap: int = int(SettingsManager.get_value("graphics", "fps_cap", 60))
	var target_fps: float = 30.0 if (fps_cap > 0 and fps_cap <= 30) else 55.0
	var target_dt: float = 1.0 / target_fps

	var min_scale: float = float(SettingsManager.get_value("graphics", "dynamic_res_min", 0.65))
	var max_scale: float = float(SettingsManager.get_value("graphics", "dynamic_res_max", 0.90))
	var cur_scale: float = vp.scaling_3d_scale

	if avg_dt > target_dt * 1.12 and cur_scale > min_scale:
		vp.scaling_3d_scale = maxf(min_scale, cur_scale - 0.05)
		effective_res_scale = vp.scaling_3d_scale
		_drs_cooldown = 1.5
	elif avg_dt < target_dt * 0.85 and cur_scale < max_scale:
		vp.scaling_3d_scale = minf(max_scale, cur_scale + 0.03)
		effective_res_scale = vp.scaling_3d_scale
		_drs_cooldown = 2.5

func get_crowd_budget(base_max: int = 32) -> int:
	var density: float = float(SettingsManager.get_value("graphics", "crowd_density", 0.65))
	return clampi(roundi(float(base_max) * density), 0, base_max)

func get_traffic_budget(base_max: int = 20) -> int:
	var density: float = float(SettingsManager.get_value("graphics", "traffic_density", 0.65))
	return clampi(roundi(float(base_max) * density), 0, base_max)
