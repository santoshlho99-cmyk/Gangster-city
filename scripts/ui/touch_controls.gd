class_name TouchControls
extends Control

signal phone_requested()

var _joystick: VirtualJoystick = null
var _look_touch_index: int = -1
var _on_foot_cluster: Control = null
var _driving_cluster: Control = null

var _action_buttons: Array[TouchActionButton] = []
var _sprint_btn: TouchActionButton = null
var _crouch_btn: TouchActionButton = null
var _jump_btn: TouchActionButton = null
var _attack_btn: TouchActionButton = null
var _interact_btn: TouchActionButton = null
var _vehicle_btn: TouchActionButton = null
var _cam_btn: TouchActionButton = null
var _pause_btn: TouchActionButton = null
var _phone_btn: TouchActionButton = null
var _modal_blocked: bool = false

func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_touch_ui()
	SettingsManager.settings_changed.connect(_on_settings_changed)
	InputManager.active_device_changed.connect(_on_device_changed)
	GameManager.pause_toggled.connect(_on_pause_toggled)
	_apply_visual_settings()
	_update_visibility()

func set_driving_mode(driving: bool) -> void:
	_reset_all_touches()
	if _on_foot_cluster != null:
		_on_foot_cluster.visible = not driving
	if _driving_cluster != null:
		_driving_cluster.visible = driving
	if _cam_btn != null:
		_cam_btn.visible = not driving

func set_modal_blocked(blocked: bool) -> void:
	_modal_blocked = blocked
	if blocked:
		_reset_all_touches()
	_update_visibility()

func _reset_all_touches() -> void:
	_look_touch_index = -1
	if _joystick != null:
		_joystick.reset_stick()
	for btn: TouchActionButton in _action_buttons:
		btn.reset_state()

func _build_touch_ui() -> void:
	_joystick = VirtualJoystick.new()
	_joystick.name = "MoveJoystick"
	_joystick.custom_minimum_size = Vector2(184, 184)
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 1.0
	_joystick.anchor_right = 0.0
	_joystick.anchor_bottom = 1.0
	_joystick.offset_left = 28
	_joystick.offset_top = -212
	_joystick.offset_right = 212
	_joystick.offset_bottom = -28
	_joystick.vector_changed.connect(func(v: Vector2) -> void: InputManager.set_touch_move_vector(v))
	add_child(_joystick)

	_pause_btn = _make_touch_btn("II", Vector2(54, 48), false, Color(0.14, 0.18, 0.26, 0.85))
	_pause_btn.anchor_left = 0.0
	_pause_btn.anchor_top = 0.0
	_pause_btn.offset_left = 166
	_pause_btn.offset_top = 16
	_pause_btn.offset_right = 220
	_pause_btn.offset_bottom = 64
	_pause_btn.tapped.connect(func() -> void: GameManager.toggle_pause())
	add_child(_pause_btn)

	_cam_btn = _make_touch_btn("CAM", Vector2(66, 48), false, Color(0.14, 0.18, 0.26, 0.85))
	_cam_btn.anchor_left = 0.0
	_cam_btn.anchor_top = 0.0
	_cam_btn.offset_left = 228
	_cam_btn.offset_top = 16
	_cam_btn.offset_right = 294
	_cam_btn.offset_bottom = 64
	_bind_action_btn(_cam_btn, &"toggle_camera")
	add_child(_cam_btn)

	_phone_btn = _make_touch_btn("PHONE", Vector2(86, 48), false, Color(0.12, 0.42, 0.62, 0.88))
	_phone_btn.anchor_left = 0.0
	_phone_btn.anchor_top = 0.0
	_phone_btn.offset_left = 166
	_phone_btn.offset_top = 72
	_phone_btn.offset_right = 252
	_phone_btn.offset_bottom = 120
	_phone_btn.tapped.connect(func() -> void: phone_requested.emit())
	add_child(_phone_btn)

	# On-foot action cluster
	_on_foot_cluster = Control.new()
	_on_foot_cluster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_on_foot_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_on_foot_cluster)

	_jump_btn = _make_touch_btn("JUMP", Vector2(84, 84), false, Color(0.14, 0.48, 0.72, 0.86))
	_jump_btn.corner_radius = 42.0
	_jump_btn.anchor_left = 1.0
	_jump_btn.anchor_top = 1.0
	_jump_btn.offset_left = -112
	_jump_btn.offset_top = -118
	_jump_btn.offset_right = -28
	_jump_btn.offset_bottom = -34
	_bind_action_btn(_jump_btn, &"jump")
	_on_foot_cluster.add_child(_jump_btn)

	_attack_btn = _make_touch_btn("HIT", Vector2(72, 72), false, Color(0.62, 0.18, 0.22, 0.86))
	_attack_btn.corner_radius = 36.0
	_attack_btn.anchor_left = 1.0
	_attack_btn.anchor_top = 1.0
	_attack_btn.offset_left = -202
	_attack_btn.offset_top = -108
	_attack_btn.offset_right = -130
	_attack_btn.offset_bottom = -36
	_bind_action_btn(_attack_btn, &"attack_use")
	_on_foot_cluster.add_child(_attack_btn)

	_sprint_btn = _make_touch_btn("RUN", Vector2(68, 56), true, Color(0.14, 0.22, 0.34, 0.86))
	_sprint_btn.anchor_left = 1.0
	_sprint_btn.anchor_top = 1.0
	_sprint_btn.offset_left = -282
	_sprint_btn.offset_top = -96
	_sprint_btn.offset_right = -214
	_sprint_btn.offset_bottom = -40
	_bind_action_btn(_sprint_btn, &"sprint")
	_on_foot_cluster.add_child(_sprint_btn)

	_crouch_btn = _make_touch_btn("CROUCH", Vector2(82, 54), false, Color(0.14, 0.20, 0.30, 0.86))
	_crouch_btn.anchor_left = 1.0
	_crouch_btn.anchor_top = 1.0
	_crouch_btn.offset_left = -206
	_crouch_btn.offset_top = -176
	_crouch_btn.offset_right = -124
	_crouch_btn.offset_bottom = -122
	_bind_action_btn(_crouch_btn, &"crouch")
	_on_foot_cluster.add_child(_crouch_btn)

	_interact_btn = _make_touch_btn("USE", Vector2(78, 62), false, Color(0.18, 0.56, 0.38, 0.88))
	_interact_btn.anchor_left = 1.0
	_interact_btn.anchor_top = 1.0
	_interact_btn.offset_left = -108
	_interact_btn.offset_top = -196
	_interact_btn.offset_right = -30
	_interact_btn.offset_bottom = -134
	_bind_action_btn(_interact_btn, &"interact")
	_on_foot_cluster.add_child(_interact_btn)

	_vehicle_btn = _make_touch_btn("CAR", Vector2(74, 54), false, Color(0.72, 0.48, 0.14, 0.88))
	_vehicle_btn.anchor_left = 1.0
	_vehicle_btn.anchor_top = 1.0
	_vehicle_btn.offset_left = -106
	_vehicle_btn.offset_top = -264
	_vehicle_btn.offset_right = -32
	_vehicle_btn.offset_bottom = -210
	_bind_action_btn(_vehicle_btn, &"enter_exit_vehicle")
	_on_foot_cluster.add_child(_vehicle_btn)

	# Driving action cluster
	_driving_cluster = Control.new()
	_driving_cluster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_driving_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_driving_cluster.visible = false
	add_child(_driving_cluster)

	var gas_btn: TouchActionButton = _make_touch_btn("GAS", Vector2(90, 102), false, Color(0.16, 0.58, 0.36, 0.88))
	gas_btn.anchor_left = 1.0
	gas_btn.anchor_top = 1.0
	gas_btn.offset_left = -116
	gas_btn.offset_top = -134
	gas_btn.offset_right = -26
	gas_btn.offset_bottom = -32
	_bind_action_btn(gas_btn, &"vehicle_accelerate")
	_driving_cluster.add_child(gas_btn)

	var brake_btn: TouchActionButton = _make_touch_btn("BRK", Vector2(82, 78), false, Color(0.68, 0.22, 0.22, 0.88))
	brake_btn.anchor_left = 1.0
	brake_btn.anchor_top = 1.0
	brake_btn.offset_left = -212
	brake_btn.offset_top = -112
	brake_btn.offset_right = -130
	brake_btn.offset_bottom = -34
	_bind_action_btn(brake_btn, &"vehicle_brake_reverse")
	_driving_cluster.add_child(brake_btn)

	var drift_btn: TouchActionButton = _make_touch_btn("DRIFT", Vector2(80, 56), false, Color(0.66, 0.46, 0.16, 0.88))
	drift_btn.anchor_left = 1.0
	drift_btn.anchor_top = 1.0
	drift_btn.offset_left = -210
	drift_btn.offset_top = -182
	drift_btn.offset_right = -130
	drift_btn.offset_bottom = -126
	_bind_action_btn(drift_btn, &"vehicle_handbrake")
	_driving_cluster.add_child(drift_btn)

	var horn_btn: TouchActionButton = _make_touch_btn("HORN", Vector2(78, 52), false, Color(0.18, 0.28, 0.42, 0.86))
	horn_btn.anchor_left = 1.0
	horn_btn.anchor_top = 1.0
	horn_btn.offset_left = -110
	horn_btn.offset_top = -200
	horn_btn.offset_right = -32
	horn_btn.offset_bottom = -148
	_bind_action_btn(horn_btn, &"attack_use")
	_driving_cluster.add_child(horn_btn)

	var exit_car_btn: TouchActionButton = _make_touch_btn("EXIT", Vector2(78, 54), false, Color(0.72, 0.48, 0.14, 0.88))
	exit_car_btn.anchor_left = 1.0
	exit_car_btn.anchor_top = 1.0
	exit_car_btn.offset_left = -110
	exit_car_btn.offset_top = -266
	exit_car_btn.offset_right = -32
	exit_car_btn.offset_bottom = -212
	_bind_action_btn(exit_car_btn, &"enter_exit_vehicle")
	_driving_cluster.add_child(exit_car_btn)

func _make_touch_btn(label_text: String, min_sz: Vector2, is_toggle: bool, col: Color) -> TouchActionButton:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = label_text
	btn.toggle_mode = is_toggle
	btn.base_color = col
	btn.custom_minimum_size = min_sz
	btn.size = min_sz
	_action_buttons.append(btn)
	return btn

func _bind_action_btn(btn: TouchActionButton, action: StringName) -> void:
	btn.pressed_changed.connect(func(on: bool) -> void: InputManager.set_virtual_action(action, on))

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _modal_blocked or get_tree().paused:
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _look_touch_index == -1:
			if _joystick != null and _joystick.is_touch_active(st.index):
				return
			var vp_w: float = get_viewport_rect().size.x
			if st.position.x >= vp_w * 0.30:
				_look_touch_index = st.index
		elif not st.pressed and st.index == _look_touch_index:
			_look_touch_index = -1

	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _look_touch_index:
			InputManager.add_touch_look_delta(sd.relative)

func _on_pause_toggled(paused: bool) -> void:
	if paused:
		_reset_all_touches()
	_update_visibility()

func _on_settings_changed(section: String, _key: String, _val: Variant) -> void:
	if section == "controls":
		_apply_visual_settings()
		_update_visibility()

func _on_device_changed(_dev: int) -> void:
	_update_visibility()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_cluster_pivots()

func _sync_cluster_pivots() -> void:
	if _joystick != null:
		_joystick.pivot_offset = Vector2(0.0, _joystick.size.y)
	if _on_foot_cluster != null:
		_on_foot_cluster.pivot_offset = _on_foot_cluster.size
	if _driving_cluster != null:
		_driving_cluster.pivot_offset = _driving_cluster.size

func _apply_visual_settings() -> void:
	var opacity: float = float(SettingsManager.get_value("controls", "touch_opacity", 0.78))
	var sc: float = float(SettingsManager.get_value("controls", "touch_scale", 1.0))
	modulate.a = clampf(opacity, 0.2, 1.0)
	_sync_cluster_pivots()
	if _joystick != null:
		_joystick.scale = Vector2.ONE * sc
	if _on_foot_cluster != null:
		_on_foot_cluster.scale = Vector2.ONE * sc
	if _driving_cluster != null:
		_driving_cluster.scale = Vector2.ONE * sc

func _update_visibility() -> void:
	visible = InputManager.should_show_touch_controls() and not _modal_blocked and not get_tree().paused
