extends Node

signal settings_changed(section: String, key: String, value: Variant)
signal graphics_applied()
signal preset_applied(preset_id: int)

const SETTINGS_PATH: String = "user://settings.json"
const PRESET_RESOURCE_PATHS: Dictionary = {
	SettingsSchema.PresetId.BATTERY_SAVER: "res://resources/settings/preset_battery_saver.tres",
	SettingsSchema.PresetId.LOW: "res://resources/settings/preset_low.tres",
	SettingsSchema.PresetId.MEDIUM: "res://resources/settings/preset_medium.tres",
	SettingsSchema.PresetId.HIGH: "res://resources/settings/preset_high.tres",
	SettingsSchema.PresetId.DESKTOP_HIGH: "res://resources/settings/preset_desktop_high.tres",
}

var data: Dictionary = {}
var _active_camera: Camera3D = null
var _active_sun: DirectionalLight3D = null
var _active_world_env: WorldEnvironment = null

func _ready() -> void:
	load_settings()
	apply_all()

func is_mobile_platform() -> bool:
	var os_name: String = OS.get_name()
	return os_name == "Android" or os_name == "iOS"

func load_settings() -> void:
	var defaults: Dictionary = SettingsSchema.get_default_settings(is_mobile_platform())
	if not FileAccess.file_exists(SETTINGS_PATH):
		data = defaults
		save_settings()
		return

	var file: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		data = defaults
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()

	if typeof(parsed) != TYPE_DICTIONARY:
		data = defaults
		return

	data = _merge_with_defaults(defaults, parsed as Dictionary)
	data["schema_version"] = SettingsSchema.SCHEMA_VERSION

func save_settings() -> void:
	var file: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SettingsManager: Unable to write settings to %s" % SETTINGS_PATH)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func reset_to_defaults() -> void:
	data = SettingsSchema.get_default_settings(is_mobile_platform())
	apply_all()
	save_settings()

func apply_preset(preset_id: int) -> void:
	if preset_id == SettingsSchema.PresetId.CUSTOM:
		return
	var preset_dict: Dictionary = {}
	if PRESET_RESOURCE_PATHS.has(preset_id) and ResourceLoader.exists(PRESET_RESOURCE_PATHS[preset_id]):
		var res: Resource = ResourceLoader.load(PRESET_RESOURCE_PATHS[preset_id])
		if res is GraphicsPresetResource:
			preset_dict = (res as GraphicsPresetResource).to_dictionary()
	if preset_dict.is_empty():
		preset_dict = SettingsSchema.get_preset_graphics(preset_id)

	data["graphics"] = preset_dict
	apply_graphics()
	preset_applied.emit(preset_id)
	save_settings()

func set_value(section: String, key: String, value: Variant, auto_save: bool = true) -> void:
	if not data.has(section):
		return
	var section_dict: Dictionary = data[section]
	section_dict[key] = value

	if section == "graphics" and key != "preset":
		section_dict["preset"] = SettingsSchema.PresetId.CUSTOM

	match section:
		"graphics":
			apply_graphics()
		"audio":
			if has_node("/root/AudioManager"):
				AudioManager.apply_audio_settings(data["audio"])
		"controls":
			if has_node("/root/InputManager"):
				InputManager.apply_control_settings(data["controls"])
		"gameplay":
			apply_gameplay()

	settings_changed.emit(section, key, value)
	if auto_save:
		save_settings()

func get_value(section: String, key: String, fallback: Variant = null) -> Variant:
	if data.has(section) and (data[section] as Dictionary).has(key):
		return data[section][key]
	return fallback

func register_scene_targets(cam: Camera3D, sun: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	_active_camera = cam
	_active_sun = sun
	_active_world_env = world_env
	apply_graphics()
	apply_gameplay()

func register_camera(cam: Camera3D) -> void:
	_active_camera = cam
	if is_instance_valid(_active_camera):
		_active_camera.far = float(get_value("graphics", "draw_distance", 280.0))
		_active_camera.fov = float(get_value("gameplay", "camera_fov", 70.0))

func apply_all() -> void:
	apply_graphics()
	apply_gameplay()
	if has_node("/root/AudioManager"):
		AudioManager.apply_audio_settings(data["audio"])
	if has_node("/root/InputManager"):
		InputManager.apply_control_settings(data["controls"])

func apply_graphics() -> void:
	var gfx: Dictionary = data.get("graphics", {})
	var vp: Viewport = get_viewport()
	if vp == null:
		return

	var scale: float = clampf(float(gfx.get("resolution_scale", 0.85)), 0.4, 1.25)
	vp.scaling_3d_scale = scale

	var s_mode: int = int(gfx.get("scaling_mode", SettingsSchema.ScalingMode.FSR_1))
	if s_mode == SettingsSchema.ScalingMode.FSR_1:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR

	vp.mesh_lod_threshold = float(gfx.get("lod_bias", 1.5))

	if "texture_mipmap_bias" in vp:
		var tex_q: int = int(gfx.get("texture_quality", SettingsSchema.TextureQuality.FULL))
		match tex_q:
			SettingsSchema.TextureQuality.QUARTER:
				vp.set("texture_mipmap_bias", 2.0)
			SettingsSchema.TextureQuality.HALF:
				vp.set("texture_mipmap_bias", 1.0)
			_:
				vp.set("texture_mipmap_bias", 0.0)

	var aa: int = int(gfx.get("anti_aliasing", SettingsSchema.AntiAliasingMode.FXAA))
	match aa:
		SettingsSchema.AntiAliasingMode.NONE:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		SettingsSchema.AntiAliasingMode.FXAA:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		SettingsSchema.AntiAliasingMode.MSAA_2X:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		SettingsSchema.AntiAliasingMode.MSAA_4X:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED

	Engine.max_fps = int(gfx.get("fps_cap", 60))

	var shadow_enabled: bool = bool(gfx.get("shadow_enabled", true))
	var shadow_quality: int = int(gfx.get("shadow_quality", SettingsSchema.ShadowQuality.SOFT_LOW))
	var atlas_size: int = maxi(512, int(gfx.get("shadow_atlas_size", 2048)))
	RenderingServer.directional_shadow_atlas_set_size(atlas_size, true)

	match shadow_quality:
		SettingsSchema.ShadowQuality.HARD:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		SettingsSchema.ShadowQuality.SOFT_LOW:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		SettingsSchema.ShadowQuality.SOFT_MEDIUM:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		_:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)

	if is_instance_valid(_active_sun):
		_active_sun.shadow_enabled = shadow_enabled and shadow_quality != SettingsSchema.ShadowQuality.OFF
		_active_sun.directional_shadow_max_distance = float(gfx.get("shadow_distance", 55.0))
		var splits: int = int(gfx.get("shadow_splits", 2))
		if splits <= 1:
			_active_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		elif splits == 2:
			_active_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		else:
			_active_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

	if is_instance_valid(_active_camera):
		_active_camera.far = float(gfx.get("draw_distance", 280.0))

	if is_instance_valid(_active_world_env) and _active_world_env.environment != null:
		var env: Environment = _active_world_env.environment
		var pp: int = int(gfx.get("post_processing", SettingsSchema.PostProcessingLevel.BLOOM_LOW))
		match pp:
			SettingsSchema.PostProcessingLevel.NONE:
				env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
				env.glow_enabled = false
			SettingsSchema.PostProcessingLevel.TONEMAP_ONLY:
				env.tonemap_mode = Environment.TONE_MAPPER_ACES
				env.glow_enabled = false
			SettingsSchema.PostProcessingLevel.BLOOM_LOW:
				env.tonemap_mode = Environment.TONE_MAPPER_ACES
				env.glow_enabled = true
				env.glow_intensity = 0.35
				env.glow_bloom = 0.05
			SettingsSchema.PostProcessingLevel.BLOOM_HIGH:
				env.tonemap_mode = Environment.TONE_MAPPER_ACES
				env.glow_enabled = true
				env.glow_intensity = 0.6
				env.glow_bloom = 0.15

	graphics_applied.emit()

func apply_gameplay() -> void:
	var gp: Dictionary = data.get("gameplay", {})
	if is_instance_valid(_active_camera):
		_active_camera.fov = float(gp.get("camera_fov", 70.0))

func _merge_with_defaults(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	for key: String in defaults.keys():
		if not loaded.has(key):
			continue
		if typeof(defaults[key]) == TYPE_DICTIONARY and typeof(loaded[key]) == TYPE_DICTIONARY:
			out[key] = _merge_with_defaults(defaults[key], loaded[key])
		else:
			out[key] = loaded[key]
	return out
