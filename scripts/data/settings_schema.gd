class_name SettingsSchema
extends RefCounted

const SCHEMA_VERSION: int = 1

enum PresetId {
	BATTERY_SAVER,
	LOW,
	MEDIUM,
	HIGH,
	DESKTOP_HIGH,
	CUSTOM,
}

enum ScalingMode {
	BILINEAR = 0,
	FSR_1 = 1,
}

enum ShadowQuality {
	OFF = 0,
	HARD = 1,
	SOFT_LOW = 2,
	SOFT_MEDIUM = 3,
}

enum TextureQuality {
	QUARTER = 0,
	HALF = 1,
	FULL = 2,
}

enum AntiAliasingMode {
	NONE = 0,
	FXAA = 1,
	MSAA_2X = 2,
	MSAA_4X = 3,
}

enum LightingQuality {
	SUN_ONLY = 0,
	LOCAL_1 = 1,
	LOCAL_2 = 2,
	LOCAL_4 = 3,
	LOCAL_8 = 4,
}

enum PostProcessingLevel {
	NONE = 0,
	TONEMAP_ONLY = 1,
	BLOOM_LOW = 2,
	BLOOM_HIGH = 3,
}

enum InputMode {
	AUTO = 0,
	TOUCH = 1,
	KBM = 2,
	GAMEPAD = 3,
}

const PRESET_NAMES: Dictionary = {
	PresetId.BATTERY_SAVER: "Battery Saver",
	PresetId.LOW: "Low",
	PresetId.MEDIUM: "Medium",
	PresetId.HIGH: "High",
	PresetId.DESKTOP_HIGH: "Desktop High",
	PresetId.CUSTOM: "Custom",
}

static func get_preset_graphics(preset: int) -> Dictionary:
	match preset:
		PresetId.BATTERY_SAVER:
			return {
				"preset": PresetId.BATTERY_SAVER,
				"resolution_scale": 0.60,
				"dynamic_res_enabled": true,
				"dynamic_res_min": 0.50,
				"dynamic_res_max": 0.65,
				"scaling_mode": ScalingMode.BILINEAR,
				"shadow_enabled": false,
				"shadow_quality": ShadowQuality.OFF,
				"shadow_atlas_size": 1024,
				"shadow_splits": 1,
				"shadow_distance": 0.0,
				"draw_distance": 140.0,
				"lod_bias": 4.0,
				"texture_quality": TextureQuality.QUARTER,
				"anti_aliasing": AntiAliasingMode.NONE,
				"crowd_density": 0.25,
				"traffic_density": 0.25,
				"foliage_density": 0.20,
				"lighting_quality": LightingQuality.SUN_ONLY,
				"post_processing": PostProcessingLevel.NONE,
				"fps_cap": 30,
			}
		PresetId.LOW:
			return {
				"preset": PresetId.LOW,
				"resolution_scale": 0.75,
				"dynamic_res_enabled": true,
				"dynamic_res_min": 0.65,
				"dynamic_res_max": 0.80,
				"scaling_mode": ScalingMode.BILINEAR,
				"shadow_enabled": true,
				"shadow_quality": ShadowQuality.HARD,
				"shadow_atlas_size": 1024,
				"shadow_splits": 1,
				"shadow_distance": 35.0,
				"draw_distance": 200.0,
				"lod_bias": 2.5,
				"texture_quality": TextureQuality.HALF,
				"anti_aliasing": AntiAliasingMode.NONE,
				"crowd_density": 0.40,
				"traffic_density": 0.40,
				"foliage_density": 0.40,
				"lighting_quality": LightingQuality.LOCAL_1,
				"post_processing": PostProcessingLevel.TONEMAP_ONLY,
				"fps_cap": 30,
			}
		PresetId.HIGH:
			return {
				"preset": PresetId.HIGH,
				"resolution_scale": 1.00,
				"dynamic_res_enabled": false,
				"dynamic_res_min": 0.85,
				"dynamic_res_max": 1.00,
				"scaling_mode": ScalingMode.FSR_1,
				"shadow_enabled": true,
				"shadow_quality": ShadowQuality.SOFT_LOW,
				"shadow_atlas_size": 2048,
				"shadow_splits": 2,
				"shadow_distance": 85.0,
				"draw_distance": 380.0,
				"lod_bias": 1.0,
				"texture_quality": TextureQuality.FULL,
				"anti_aliasing": AntiAliasingMode.MSAA_2X,
				"crowd_density": 0.85,
				"traffic_density": 0.85,
				"foliage_density": 1.00,
				"lighting_quality": LightingQuality.LOCAL_4,
				"post_processing": PostProcessingLevel.BLOOM_HIGH,
				"fps_cap": 60,
			}
		PresetId.DESKTOP_HIGH:
			return {
				"preset": PresetId.DESKTOP_HIGH,
				"resolution_scale": 1.00,
				"dynamic_res_enabled": false,
				"dynamic_res_min": 1.00,
				"dynamic_res_max": 1.00,
				"scaling_mode": ScalingMode.FSR_1,
				"shadow_enabled": true,
				"shadow_quality": ShadowQuality.SOFT_MEDIUM,
				"shadow_atlas_size": 4096,
				"shadow_splits": 4,
				"shadow_distance": 160.0,
				"draw_distance": 600.0,
				"lod_bias": 0.5,
				"texture_quality": TextureQuality.FULL,
				"anti_aliasing": AntiAliasingMode.MSAA_4X,
				"crowd_density": 1.00,
				"traffic_density": 1.00,
				"foliage_density": 1.00,
				"lighting_quality": LightingQuality.LOCAL_8,
				"post_processing": PostProcessingLevel.BLOOM_HIGH,
				"fps_cap": 120,
			}
		_:
			return {
				"preset": PresetId.MEDIUM,
				"resolution_scale": 0.85,
				"dynamic_res_enabled": true,
				"dynamic_res_min": 0.75,
				"dynamic_res_max": 0.90,
				"scaling_mode": ScalingMode.FSR_1,
				"shadow_enabled": true,
				"shadow_quality": ShadowQuality.SOFT_LOW,
				"shadow_atlas_size": 2048,
				"shadow_splits": 2,
				"shadow_distance": 55.0,
				"draw_distance": 280.0,
				"lod_bias": 1.5,
				"texture_quality": TextureQuality.FULL,
				"anti_aliasing": AntiAliasingMode.FXAA,
				"crowd_density": 0.65,
				"traffic_density": 0.65,
				"foliage_density": 0.70,
				"lighting_quality": LightingQuality.LOCAL_2,
				"post_processing": PostProcessingLevel.BLOOM_LOW,
				"fps_cap": 60,
			}

static func get_default_settings(is_mobile: bool) -> Dictionary:
	var default_preset: int = PresetId.MEDIUM if is_mobile else PresetId.DESKTOP_HIGH
	return {
		"schema_version": SCHEMA_VERSION,
		"graphics": get_preset_graphics(default_preset),
		"controls": {
			"input_mode": InputMode.AUTO,
			"look_sensitivity_touch": 1.0,
			"look_sensitivity_mouse": 0.25,
			"look_sensitivity_gamepad": 2.2,
			"invert_y": false,
			"vibration_enabled": true,
			"touch_opacity": 0.72,
			"touch_scale": 1.0,
			"touch_layout": {},
		},
		"audio": {
			"master_db": 0.0,
			"music_db": -4.0,
			"sfx_db": 0.0,
			"ambience_db": -3.0,
			"voice_db": 0.0,
			"mute_in_background": true,
		},
		"gameplay": {
			"camera_fov": 70.0,
			"auto_sprint_threshold": 0.85,
			"minimap_rotate": true,
			"subtitles": true,
			"show_perf_overlay": false,
		},
	}
