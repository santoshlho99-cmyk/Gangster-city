class_name PerfOverlay
extends PanelContainer

var _label: Label = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 0.0
	offset_left = -260
	offset_top = 16
	offset_right = -16
	offset_bottom = 128

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_label.text = "FPS: --"
	add_child(_label)

	PerformanceManager.metrics_updated.connect(_on_metrics_updated)
	SettingsManager.settings_changed.connect(_on_settings_changed)
	_refresh_visibility()

func _on_metrics_updated(s: Dictionary) -> void:
	if not visible:
		return
	_label.text = "FPS: %d (%.1f ms)\nDraw Calls: %d\nTriangles: %dk\nRes Scale: %.2fx" % [
		int(s["fps"]),
		float(s["frame_ms"]),
		int(s["draw_calls"]),
		int(s["primitives"]) / 1000,
		float(s["res_scale"]),
	]

func _on_settings_changed(section: String, key: String, _val: Variant) -> void:
	if section == "gameplay" and key == "show_perf_overlay":
		_refresh_visibility()

func _refresh_visibility() -> void:
	visible = bool(SettingsManager.get_value("gameplay", "show_perf_overlay", false))
