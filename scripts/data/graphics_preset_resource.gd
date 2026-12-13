class_name GraphicsPresetResource
extends Resource

@export var preset_name: String = "Medium"
@export var preset_id: int = SettingsSchema.PresetId.MEDIUM
@export_range(0.4, 1.25, 0.05) var resolution_scale: float = 0.85
@export var dynamic_res_enabled: bool = true
@export_range(0.4, 1.0, 0.05) var dynamic_res_min: float = 0.75
@export_range(0.5, 1.25, 0.05) var dynamic_res_max: float = 0.90
@export var scaling_mode: int = SettingsSchema.ScalingMode.FSR_1
@export var shadow_enabled: bool = true
@export var shadow_quality: int = SettingsSchema.ShadowQuality.SOFT_LOW
@export var shadow_atlas_size: int = 2048
@export var shadow_splits: int = 2
@export var shadow_distance: float = 55.0
@export var draw_distance: float = 280.0
@export var lod_bias: float = 1.5
@export var texture_quality: int = SettingsSchema.TextureQuality.FULL
@export var anti_aliasing: int = SettingsSchema.AntiAliasingMode.FXAA
@export_range(0.0, 1.0, 0.05) var crowd_density: float = 0.65
@export_range(0.0, 1.0, 0.05) var traffic_density: float = 0.65
@export_range(0.0, 1.0, 0.05) var foliage_density: float = 0.70
@export var lighting_quality: int = SettingsSchema.LightingQuality.LOCAL_2
@export var post_processing: int = SettingsSchema.PostProcessingLevel.BLOOM_LOW
@export var fps_cap: int = 60

func to_dictionary() -> Dictionary:
	return {
		"preset": preset_id,
		"resolution_scale": resolution_scale,
		"dynamic_res_enabled": dynamic_res_enabled,
		"dynamic_res_min": dynamic_res_min,
		"dynamic_res_max": dynamic_res_max,
		"scaling_mode": scaling_mode,
		"shadow_enabled": shadow_enabled,
		"shadow_quality": shadow_quality,
		"shadow_atlas_size": shadow_atlas_size,
		"shadow_splits": shadow_splits,
		"shadow_distance": shadow_distance,
		"draw_distance": draw_distance,
		"lod_bias": lod_bias,
		"texture_quality": texture_quality,
		"anti_aliasing": anti_aliasing,
		"crowd_density": crowd_density,
		"traffic_density": traffic_density,
		"foliage_density": foliage_density,
		"lighting_quality": lighting_quality,
		"post_processing": post_processing,
		"fps_cap": fps_cap,
	}
