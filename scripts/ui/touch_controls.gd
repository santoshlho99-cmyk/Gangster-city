class_name TouchControls
extends Control

var _joystick: VirtualJoystick = null
var _look_touch_index: int = -1
var _sprint_btn: Button = null
var _crouch_btn: Button = null
var _jump_btn: Button = null
var _interact_btn: Button = null
var _vehicle_btn: Button = null
var _cam_btn: Button = null
var _pause_btn: Button = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_touch_ui()
	SettingsManager.settings_changed.connect(_on_settings_changed)
	InputManager.active_device_changed.connect(_on_device_changed)
	_apply_visual_settings()
	_update_visibility()

func _build_touch_ui() -> void:
	var look_pad: Control = Control.new()
	look_pad.name = "LookPad"
	look_pad.anchor_left = 0.45
	look_pad.anchor_top = 0.0
	look_pad.anchor_right = 1.0
	look_pad.anchor_bottom = 1.0
	look_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	look_pad.gui_input.connect(_on_look_pad_input)
	add_child(look_pad)

	_joystick = VirtualJoystick.new()
	_joystick.name = "MoveJoystick"
	_joystick.custom_minimum_size = Vector2(180, 180)
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 1.0
	_joystick.anchor_right = 0.0
	_joystick.anchor_bottom = 1.0
	_joystick.offset_left = 36
	_joystick.offset_top = -216
	_joystick.offset_right = 216
	_joystick.offset_bottom = -36
	_joystick.vector_changed.connect(func(v: Vector2) -> void: InputManager.set_touch_move_vector(v))
	add_child(_joystick)

	_pause_btn = _make_action_btn("PAUSE", Vector2(72, 48))
	_pause_btn.anchor_left = 0.0
	_pause_btn.anchor_top = 0.0
	_pause_btn.offset_left = 20
	_pause_btn.offset_top = 20
	_pause_btn.pressed.connect(func() -> void: GameManager.toggle_pause())
	add_child(_pause_btn)

	_cam_btn = _make_action_btn("CAM", Vector2(72, 48))
	_cam_btn.anchor_left = 0.0
	_cam_btn.anchor_top = 0.0
	_cam_btn.offset_left = 104
	_cam_btn.offset_top = 20
	_bind_hold_action(_cam_btn, &"toggle_camera")
	add_child(_cam_btn)

	_jump_btn = _make_action_btn("JUMP", Vector2(78, 78))
	_jump_btn.anchor_left = 1.0
	_jump_btn.anchor_top = 1.0
	_jump_btn.offset_left = -110
	_jump_btn.offset_top = -120
	_bind_hold_action(_jump_btn, &"jump")
	add_child(_jump_btn)

	_sprint_btn = _make_action_btn("RUN", Vector2(68, 68))
	_sprint_btn.toggle_mode = true
	_sprint_btn.anchor_left = 1.0
	_sprint_btn.anchor_top = 1.0
	_sprint_btn.offset_left = -196
	_sprint_btn.offset_top = -106
	_sprint_btn.toggled.connect(func(on: bool) -> void: InputManager.set_virtual_action(&"sprint", on))
	add_child(_sprint_btn)

	_crouch_btn = _make_action_btn("CROUCH", Vector2(76, 56))
	_crouch_btn.anchor_left = 1.0
	_crouch_btn.anchor_top = 1.0
	_crouch_btn.offset_left = -196
	_crouch_btn.offset_top = -182
	_bind_hold_action(_crouch_btn, &"crouch")
	add_child(_crouch_btn)

	_interact_btn = _make_action_btn("USE", Vector2(72, 68))
	_interact_btn.anchor_left = 1.0
	_interact_btn.anchor_top = 1.0
	_interact_btn.offset_left = -108
	_interact_btn.offset_top = -208
	_bind_hold_action(_interact_btn, &"interact")
	add_child(_interact_btn)

	_vehicle_btn = _make_action_btn("CAR", Vector2(68, 56))
	_vehicle_btn.anchor_left = 1.0
	_vehicle_btn.anchor_top = 1.0
	_vehicle_btn.offset_left = -106
	_vehicle_btn.offset_top = -280
	_bind_hold_action(_vehicle_btn, &"enter_exit_vehicle")
	add_child(_vehicle_btn)

func _make_action_btn(label_text: String, min_sz: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = min_sz
	btn.size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	return btn

func _bind_hold_action(btn: Button, action: StringName) -> void:
	btn.button_down.connect(func() -> void: InputManager.set_virtual_action(action, true))
	btn.button_up.connect(func() -> void: InputManager.set_virtual_action(action, false))

func _on_look_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _look_touch_index == -1:
			_look_touch_index = st.index
		elif not st.pressed and st.index == _look_touch_index:
			_look_touch_index = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _look_touch_index:
			InputManager.add_touch_look_delta(sd.relative)

func _on_settings_changed(section: String, _key: String, _val: Variant) -> void:
	if section == "controls":
		_apply_visual_settings()
		_update_visibility()

func _on_device_changed(_dev: int) -> void:
	_update_visibility()

func _apply_visual_settings() -> void:
	var opacity: float = float(SettingsManager.get_value("controls", "touch_opacity", 0.72))
	var sc: float = float(SettingsManager.get_value("controls", "touch_scale", 1.0))
	modulate.a = clampf(opacity, 0.2, 1.0)
	if _joystick != null:
		_joystick.scale = Vector2.ONE * sc
		_joystick.pivot_offset = _joystick.size * 0.5

func _update_visibility() -> void:
	visible = InputManager.should_show_touch_controls()
