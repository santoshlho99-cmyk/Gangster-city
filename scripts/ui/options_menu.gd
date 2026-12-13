class_name OptionsMenu
extends Control

signal closed()

const FPS_CAPS: Array = [30, 45, 60, 120, 0]

var _preset_opt: OptionButton
var _res_slider: HSlider
var _drs_check: CheckBox
var _scaling_opt: OptionButton
var _shadow_check: CheckBox
var _shadow_q_opt: OptionButton
var _draw_dist_slider: HSlider
var _lod_slider: HSlider
var _tex_opt: OptionButton
var _aa_opt: OptionButton
var _crowd_slider: HSlider
var _traffic_slider: HSlider
var _foliage_slider: HSlider
var _lighting_opt: OptionButton
var _pp_opt: OptionButton
var _fps_opt: OptionButton

var _input_mode_opt: OptionButton
var _touch_sens_slider: HSlider
var _mouse_sens_slider: HSlider
var _pad_sens_slider: HSlider
var _invert_y_check: CheckBox
var _vib_check: CheckBox
var _touch_opacity_slider: HSlider
var _touch_scale_slider: HSlider

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _amb_slider: HSlider
var _voice_slider: HSlider
var _mute_bg_check: CheckBox

var _fov_slider: HSlider
var _sprint_thresh_slider: HSlider
var _minimap_rot_check: CheckBox
var _subtitles_check: CheckBox
var _perf_check: CheckBox

var _syncing_ui: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_sync_from_settings()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.08, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	var header: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(header)
	var title: Label = Label.new()
	title.text = "OPTIONS & OPTIMIZATION"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	_build_graphics_tab(tabs)
	_build_controls_tab(tabs)
	_build_audio_tab(tabs)
	_build_gameplay_tab(tabs)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.custom_minimum_size = Vector2(160, 48)
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		SettingsManager.reset_to_defaults()
		_sync_from_settings()
	)
	footer.add_child(reset_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "Done"
	back_btn.custom_minimum_size = Vector2(150, 48)
	UITheme.make_accent_button(back_btn)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		SettingsManager.save_settings()
		closed.emit()
		queue_free()
	)
	footer.add_child(back_btn)

func _make_scroll_page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = title
	tabs.add_child(scroll)

	var pad: MarginContainer = MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(pad)

	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	pad.add_child(box)
	return box

func _add_option_row(parent: VBoxContainer, label_txt: String, items: Array, on_select: Callable) -> OptionButton:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var opt: OptionButton = OptionButton.new()
	opt.custom_minimum_size = Vector2(220, 44)
	for it: Variant in items:
		opt.add_item(String(it))
	opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_ui:
			AudioManager.play_ui("click")
			on_select.call(idx)
	)
	row.add_child(opt)
	return opt

func _add_slider_row(parent: VBoxContainer, label_txt: String, min_v: float, max_v: float, step_v: float, on_change: Callable) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(72, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	var slider: HSlider = HSlider.new()
	slider.custom_minimum_size = Vector2(220, 38)
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value_changed.connect(func(v: float) -> void:
		val_lbl.text = "%.2f" % v if step_v < 1.0 else "%d" % int(v)
		if not _syncing_ui:
			on_change.call(v)
	)
	row.add_child(slider)
	return slider

func _add_check_row(parent: VBoxContainer, label_txt: String, on_toggle: Callable) -> CheckBox:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var chk: CheckBox = CheckBox.new()
	chk.custom_minimum_size = Vector2(54, 44)
	chk.toggled.connect(func(on: bool) -> void:
		if not _syncing_ui:
			AudioManager.play_ui("click")
			on_toggle.call(on)
	)
	row.add_child(chk)
	return chk

func _build_graphics_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = _make_scroll_page(tabs, "Graphics")
	_preset_opt = _add_option_row(box, "Graphics Preset", ["Battery Saver", "Low", "Medium", "High", "Desktop High", "Custom"], func(idx: int) -> void:
		if idx <= SettingsSchema.PresetId.DESKTOP_HIGH:
			SettingsManager.apply_preset(idx)
			_sync_from_settings()
	)
	_res_slider = _add_slider_row(box, "Resolution Scale", 0.50, 1.25, 0.05, func(v: float) -> void: _set_gfx("resolution_scale", v))
	_drs_check = _add_check_row(box, "Dynamic Resolution Scaling", func(v: bool) -> void: _set_gfx("dynamic_res_enabled", v))
	_scaling_opt = _add_option_row(box, "Upscaling Filter", ["Bilinear", "FSR 1.0"], func(idx: int) -> void: _set_gfx("scaling_mode", idx))
	_shadow_check = _add_check_row(box, "Sun Shadows Enabled", func(v: bool) -> void: _set_gfx("shadow_enabled", v))
	_shadow_q_opt = _add_option_row(box, "Shadow Quality", ["Off", "Hard", "Soft Low", "Soft Medium"], func(idx: int) -> void: _set_gfx("shadow_quality", idx))
	_draw_dist_slider = _add_slider_row(box, "Draw Distance (m)", 100.0, 650.0, 20.0, func(v: float) -> void: _set_gfx("draw_distance", v))
	_lod_slider = _add_slider_row(box, "LOD Bias (Higher = Faster)", 0.25, 5.0, 0.25, func(v: float) -> void: _set_gfx("lod_bias", v))
	_tex_opt = _add_option_row(box, "Texture Quality", ["Quarter", "Half", "Full"], func(idx: int) -> void: _set_gfx("texture_quality", idx))
	_aa_opt = _add_option_row(box, "Anti-Aliasing", ["None", "FXAA", "MSAA 2x", "MSAA 4x"], func(idx: int) -> void: _set_gfx("anti_aliasing", idx))
	_crowd_slider = _add_slider_row(box, "Crowd Density", 0.0, 1.0, 0.05, func(v: float) -> void: _set_gfx("crowd_density", v))
	_traffic_slider = _add_slider_row(box, "Traffic Density", 0.0, 1.0, 0.05, func(v: float) -> void: _set_gfx("traffic_density", v))
	_foliage_slider = _add_slider_row(box, "Foliage Density", 0.0, 1.0, 0.05, func(v: float) -> void: _set_gfx("foliage_density", v))
	_lighting_opt = _add_option_row(box, "Lighting Quality", ["Sun Only", "1 Local", "2 Local", "4 Local", "8 Local"], func(idx: int) -> void: _set_gfx("lighting_quality", idx))
	_pp_opt = _add_option_row(box, "Post-Processing", ["None", "Tonemap Only", "Bloom Low", "Bloom High"], func(idx: int) -> void: _set_gfx("post_processing", idx))
	_fps_opt = _add_option_row(box, "FPS Cap", ["30 FPS", "45 FPS", "60 FPS", "120 FPS", "Unlimited"], func(idx: int) -> void:
		_set_gfx("fps_cap", int(FPS_CAPS[idx]))
	)

func _build_controls_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = _make_scroll_page(tabs, "Controls")
	_input_mode_opt = _add_option_row(box, "Input Mode", ["Auto", "Touch", "Keyboard & Mouse", "Gamepad"], func(idx: int) -> void: SettingsManager.set_value("controls", "input_mode", idx))
	_touch_sens_slider = _add_slider_row(box, "Touch Look Sensitivity", 0.2, 3.0, 0.1, func(v: float) -> void: SettingsManager.set_value("controls", "look_sensitivity_touch", v))
	_mouse_sens_slider = _add_slider_row(box, "Mouse Look Sensitivity", 0.05, 1.0, 0.05, func(v: float) -> void: SettingsManager.set_value("controls", "look_sensitivity_mouse", v))
	_pad_sens_slider = _add_slider_row(box, "Gamepad Look Sensitivity", 0.5, 5.0, 0.1, func(v: float) -> void: SettingsManager.set_value("controls", "look_sensitivity_gamepad", v))
	_invert_y_check = _add_check_row(box, "Invert Y-Axis", func(v: bool) -> void: SettingsManager.set_value("controls", "invert_y", v))
	_vib_check = _add_check_row(box, "Vibration / Haptics", func(v: bool) -> void: SettingsManager.set_value("controls", "vibration_enabled", v))
	_touch_opacity_slider = _add_slider_row(box, "Touch Controls Opacity", 0.2, 1.0, 0.05, func(v: float) -> void: SettingsManager.set_value("controls", "touch_opacity", v))
	_touch_scale_slider = _add_slider_row(box, "Touch Joystick Scale", 0.7, 1.4, 0.05, func(v: float) -> void: SettingsManager.set_value("controls", "touch_scale", v))

func _build_audio_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = _make_scroll_page(tabs, "Audio")
	_master_slider = _add_slider_row(box, "Master Volume (dB)", -40.0, 0.0, 1.0, func(v: float) -> void: SettingsManager.set_value("audio", "master_db", v))
	_music_slider = _add_slider_row(box, "Music Volume (dB)", -40.0, 0.0, 1.0, func(v: float) -> void: SettingsManager.set_value("audio", "music_db", v))
	_sfx_slider = _add_slider_row(box, "SFX Volume (dB)", -40.0, 0.0, 1.0, func(v: float) -> void: SettingsManager.set_value("audio", "sfx_db", v))
	_amb_slider = _add_slider_row(box, "Ambience Volume (dB)", -40.0, 0.0, 1.0, func(v: float) -> void: SettingsManager.set_value("audio", "ambience_db", v))
	_voice_slider = _add_slider_row(box, "Voice Volume (dB)", -40.0, 0.0, 1.0, func(v: float) -> void: SettingsManager.set_value("audio", "voice_db", v))
	_mute_bg_check = _add_check_row(box, "Mute When App In Background", func(v: bool) -> void: SettingsManager.set_value("audio", "mute_in_background", v))

func _build_gameplay_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = _make_scroll_page(tabs, "Gameplay")
	_fov_slider = _add_slider_row(box, "Camera FOV", 55.0, 95.0, 1.0, func(v: float) -> void: SettingsManager.set_value("gameplay", "camera_fov", v))
	_sprint_thresh_slider = _add_slider_row(box, "Touch Auto-Sprint Threshold", 0.6, 1.0, 0.05, func(v: float) -> void: SettingsManager.set_value("gameplay", "auto_sprint_threshold", v))
	_minimap_rot_check = _add_check_row(box, "Rotate Minimap With Camera", func(v: bool) -> void: SettingsManager.set_value("gameplay", "minimap_rotate", v))
	_subtitles_check = _add_check_row(box, "Subtitles", func(v: bool) -> void: SettingsManager.set_value("gameplay", "subtitles", v))
	_perf_check = _add_check_row(box, "Show Performance Overlay", func(v: bool) -> void: SettingsManager.set_value("gameplay", "show_perf_overlay", v))

func _set_gfx(key: String, val: Variant) -> void:
	SettingsManager.set_value("graphics", key, val)
	_syncing_ui = true
	_preset_opt.select(int(SettingsManager.get_value("graphics", "preset", SettingsSchema.PresetId.CUSTOM)))
	_syncing_ui = false

func _sync_from_settings() -> void:
	_syncing_ui = true
	var g: Dictionary = SettingsManager.data["graphics"]
	_preset_opt.select(int(g.get("preset", SettingsSchema.PresetId.MEDIUM)))
	_res_slider.value = float(g.get("resolution_scale", 0.85))
	_drs_check.button_pressed = bool(g.get("dynamic_res_enabled", true))
	_scaling_opt.select(int(g.get("scaling_mode", 1)))
	_shadow_check.button_pressed = bool(g.get("shadow_enabled", true))
	_shadow_q_opt.select(int(g.get("shadow_quality", 2)))
	_draw_dist_slider.value = float(g.get("draw_distance", 280.0))
	_lod_slider.value = float(g.get("lod_bias", 1.5))
	_tex_opt.select(int(g.get("texture_quality", 2)))
	_aa_opt.select(int(g.get("anti_aliasing", 1)))
	_crowd_slider.value = float(g.get("crowd_density", 0.65))
	_traffic_slider.value = float(g.get("traffic_density", 0.65))
	_foliage_slider.value = float(g.get("foliage_density", 0.7))
	_lighting_opt.select(int(g.get("lighting_quality", 2)))
	_pp_opt.select(int(g.get("post_processing", 2)))

	var fps_val: int = int(g.get("fps_cap", 60))
	var fps_idx: int = FPS_CAPS.find(fps_val)
	_fps_opt.select(fps_idx if fps_idx >= 0 else 2)

	var c: Dictionary = SettingsManager.data["controls"]
	_input_mode_opt.select(int(c.get("input_mode", 0)))
	_touch_sens_slider.value = float(c.get("look_sensitivity_touch", 1.0))
	_mouse_sens_slider.value = float(c.get("look_sensitivity_mouse", 0.25))
	_pad_sens_slider.value = float(c.get("look_sensitivity_gamepad", 2.2))
	_invert_y_check.button_pressed = bool(c.get("invert_y", false))
	_vib_check.button_pressed = bool(c.get("vibration_enabled", true))
	_touch_opacity_slider.value = float(c.get("touch_opacity", 0.72))
	_touch_scale_slider.value = float(c.get("touch_scale", 1.0))

	var a: Dictionary = SettingsManager.data["audio"]
	_master_slider.value = float(a.get("master_db", 0.0))
	_music_slider.value = float(a.get("music_db", -4.0))
	_sfx_slider.value = float(a.get("sfx_db", 0.0))
	_amb_slider.value = float(a.get("ambience_db", -3.0))
	_voice_slider.value = float(a.get("voice_db", 0.0))
	_mute_bg_check.button_pressed = bool(a.get("mute_in_background", true))

	var gp: Dictionary = SettingsManager.data["gameplay"]
	_fov_slider.value = float(gp.get("camera_fov", 70.0))
	_sprint_thresh_slider.value = float(gp.get("auto_sprint_threshold", 0.85))
	_minimap_rot_check.button_pressed = bool(gp.get("minimap_rotate", true))
	_subtitles_check.button_pressed = bool(gp.get("subtitles", true))
	_perf_check.button_pressed = bool(gp.get("show_perf_overlay", false))
	_syncing_ui = false
