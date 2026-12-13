extends Node

signal active_device_changed(device: int)
signal action_just_pressed(action: StringName)

enum ActiveDevice {
	TOUCH = 0,
	KBM = 1,
	GAMEPAD = 2,
}

var active_device: int = ActiveDevice.KBM
var input_mode: int = SettingsSchema.InputMode.AUTO
var look_sensitivity_touch: float = 1.0
var look_sensitivity_mouse: float = 0.25
var look_sensitivity_gamepad: float = 2.2
var invert_y: bool = false
var vibration_enabled: bool = true

var _touch_move_vector: Vector2 = Vector2.ZERO
var _touch_look_delta: Vector2 = Vector2.ZERO
var _mouse_look_delta: Vector2 = Vector2.ZERO
var _virtual_pressed: Dictionary = {}
var _virtual_just_pressed: Dictionary = {}
var _mouse_captured: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_actions()
	if SettingsManager.is_mobile_platform():
		_set_active_device(ActiveDevice.TOUCH)
	else:
		_set_active_device(ActiveDevice.KBM)
	apply_control_settings(SettingsManager.data.get("controls", {}))

func _physics_process(_delta: float) -> void:
	call_deferred("_clear_virtual_just_pressed")

func _clear_virtual_just_pressed() -> void:
	_virtual_just_pressed.clear()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if input_mode == SettingsSchema.InputMode.AUTO:
			_set_active_device(ActiveDevice.TOUCH)
	elif event is InputEventKey or event is InputEventMouseButton:
		if input_mode == SettingsSchema.InputMode.AUTO:
			_set_active_device(ActiveDevice.KBM)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.2):
		if input_mode == SettingsSchema.InputMode.AUTO:
			_set_active_device(ActiveDevice.GAMEPAD)

	if event is InputEventMouseMotion and _mouse_captured:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_mouse_look_delta += mm.relative * look_sensitivity_mouse

func apply_control_settings(ctrl: Dictionary) -> void:
	input_mode = int(ctrl.get("input_mode", SettingsSchema.InputMode.AUTO))
	look_sensitivity_touch = float(ctrl.get("look_sensitivity_touch", 1.0))
	look_sensitivity_mouse = float(ctrl.get("look_sensitivity_mouse", 0.25))
	look_sensitivity_gamepad = float(ctrl.get("look_sensitivity_gamepad", 2.2))
	invert_y = bool(ctrl.get("invert_y", false))
	vibration_enabled = bool(ctrl.get("vibration_enabled", true))

	match input_mode:
		SettingsSchema.InputMode.TOUCH:
			_set_active_device(ActiveDevice.TOUCH)
		SettingsSchema.InputMode.KBM:
			_set_active_device(ActiveDevice.KBM)
		SettingsSchema.InputMode.GAMEPAD:
			_set_active_device(ActiveDevice.GAMEPAD)
		SettingsSchema.InputMode.AUTO:
			if SettingsManager.is_mobile_platform():
				_set_active_device(ActiveDevice.TOUCH)
			else:
				_set_active_device(ActiveDevice.KBM)

func should_show_touch_controls() -> bool:
	if input_mode == SettingsSchema.InputMode.TOUCH:
		return true
	if input_mode == SettingsSchema.InputMode.KBM or input_mode == SettingsSchema.InputMode.GAMEPAD:
		return false
	return active_device == ActiveDevice.TOUCH or SettingsManager.is_mobile_platform()

func set_mouse_capture(captured: bool) -> void:
	if should_show_touch_controls():
		_mouse_captured = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return
	_mouse_captured = captured
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE)

func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move_vector = vec.limit_length(1.0)

func add_touch_look_delta(delta_px: Vector2) -> void:
	_touch_look_delta += delta_px * 0.22 * look_sensitivity_touch

func set_virtual_action(action: StringName, pressed: bool) -> void:
	var was_pressed: bool = bool(_virtual_pressed.get(action, false))
	_virtual_pressed[action] = pressed
	if pressed and not was_pressed:
		_virtual_just_pressed[action] = true
		action_just_pressed.emit(action)

func get_move_vector() -> Vector2:
	if _touch_move_vector.length_squared() > 0.001:
		return _touch_move_vector
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")

func consume_look_delta(delta: float) -> Vector2:
	var out: Vector2 = _mouse_look_delta + _touch_look_delta
	_mouse_look_delta = Vector2.ZERO
	_touch_look_delta = Vector2.ZERO

	var pad_look: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if pad_look.length_squared() > 0.001:
		out += pad_look * look_sensitivity_gamepad * 120.0 * delta

	if invert_y:
		out.y = -out.y
	return out

func is_action_pressed(action: StringName) -> bool:
	return bool(_virtual_pressed.get(action, false)) or Input.is_action_pressed(action)

func is_action_just_pressed(action: StringName) -> bool:
	return bool(_virtual_just_pressed.get(action, false)) or Input.is_action_just_pressed(action)

func trigger_haptic(duration_ms: int = 25) -> void:
	if not vibration_enabled:
		return
	if SettingsManager.is_mobile_platform():
		Input.vibrate_handheld(duration_ms)

func _set_active_device(dev: int) -> void:
	if active_device == dev:
		return
	active_device = dev
	active_device_changed.emit(dev)

func _register_default_actions() -> void:
	_bind_key(&"move_forward", KEY_W)
	_bind_key(&"move_back", KEY_S)
	_bind_key(&"move_left", KEY_A)
	_bind_key(&"move_right", KEY_D)

	_bind_joy_axis(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_joy_axis(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_joy_axis(&"move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_bind_joy_axis(&"move_back", JOY_AXIS_LEFT_Y, 1.0)

	_bind_joy_axis(&"look_left", JOY_AXIS_RIGHT_X, -1.0)
	_bind_joy_axis(&"look_right", JOY_AXIS_RIGHT_X, 1.0)
	_bind_joy_axis(&"look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_bind_joy_axis(&"look_down", JOY_AXIS_RIGHT_Y, 1.0)

	_bind_key(&"sprint", KEY_SHIFT)
	_bind_key(&"crouch", KEY_C)
	_bind_key(&"jump", KEY_SPACE)
	_bind_key(&"interact", KEY_E)
	_bind_key(&"enter_exit_vehicle", KEY_F)
	_bind_key(&"toggle_camera", KEY_V)
	_bind_key(&"phone", KEY_TAB)
	_bind_key(&"map", KEY_M)
	_bind_key(&"inventory", KEY_I)
	_bind_key(&"pause", KEY_ESCAPE)

	_bind_mouse(&"attack_use", MOUSE_BUTTON_LEFT)
	_bind_mouse(&"aim", MOUSE_BUTTON_RIGHT)

	_bind_key(&"vehicle_accelerate", KEY_W)
	_bind_key(&"vehicle_brake_reverse", KEY_S)
	_bind_key(&"vehicle_steer_left", KEY_A)
	_bind_key(&"vehicle_steer_right", KEY_D)
	_bind_key(&"vehicle_handbrake", KEY_SPACE)

	_bind_joy_button(&"jump", JOY_BUTTON_A)
	_bind_joy_button(&"crouch", JOY_BUTTON_B)
	_bind_joy_button(&"interact", JOY_BUTTON_X)
	_bind_joy_button(&"enter_exit_vehicle", JOY_BUTTON_Y)
	_bind_joy_button(&"sprint", JOY_BUTTON_LEFT_STICK)
	_bind_joy_button(&"pause", JOY_BUTTON_START)

func _ensure_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)

func _bind_key(action: StringName, keycode: Key) -> void:
	_ensure_action(action)
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = keycode
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _bind_mouse(action: StringName, button: MouseButton) -> void:
	_ensure_action(action)
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _bind_joy_button(action: StringName, button: JoyButton) -> void:
	_ensure_action(action)
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _bind_joy_axis(action: StringName, axis: JoyAxis, value: float) -> void:
	_ensure_action(action)
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)
