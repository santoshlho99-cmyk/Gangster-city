class_name VirtualJoystick
extends Control

signal vector_changed(value: Vector2)

@export var max_radius: float = 72.0
@export var deadzone: float = 0.12

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_held: bool = false
var _base_center: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_base_center = size * 0.5
	_knob_pos = _base_center

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = Vector2(0.0, size.y)
		_base_center = size * 0.5
		if _touch_index == -1 and not _mouse_held:
			_knob_pos = _base_center
		queue_redraw()

func is_touch_active(index: int) -> bool:
	return _touch_index == index

func reset_stick() -> void:
	_touch_index = -1
	_mouse_held = false
	_knob_pos = _base_center
	value = Vector2.ZERO
	vector_changed.emit(Vector2.ZERO)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = _to_local_canvas(st.position)
		if st.pressed and _touch_index == -1:
			if _hit_test(local_pos):
				_touch_index = st.index
				_update_stick(local_pos)
				get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == _touch_index:
			reset_stick()
			get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_stick(_to_local_canvas(sd.position))
			get_viewport().set_input_as_handled()

	elif not SettingsManager.is_mobile_platform():
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.device != -1:
				var local_pos: Vector2 = _to_local_canvas(mb.position)
				if mb.pressed and not _mouse_held and _hit_test(local_pos):
					_mouse_held = true
					_update_stick(local_pos)
					get_viewport().set_input_as_handled()
				elif not mb.pressed and _mouse_held:
					reset_stick()
					get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and _mouse_held:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			_update_stick(_to_local_canvas(mm.position))
			get_viewport().set_input_as_handled()

func _to_local_canvas(canvas_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * canvas_pos

func _hit_test(local_pos: Vector2) -> bool:
	return Rect2(Vector2(-24, -24), size + Vector2(48, 48)).has_point(local_pos)

func _update_stick(local_pos: Vector2) -> void:
	var offset: Vector2 = local_pos - _base_center
	var clamped: Vector2 = offset.limit_length(max_radius)
	_knob_pos = _base_center + clamped

	var norm: Vector2 = clamped / max_radius
	if norm.length() < deadzone:
		value = Vector2.ZERO
	else:
		var rescaled: float = (norm.length() - deadzone) / (1.0 - deadzone)
		value = norm.normalized() * clampf(rescaled, 0.0, 1.0)
	vector_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	draw_circle(_base_center, max_radius, Color(0.08, 0.11, 0.16, 0.52))
	draw_arc(_base_center, max_radius, 0.0, TAU, 40, Color(0.32, 0.80, 1.0, 0.55), 2.0)
	draw_arc(_base_center, max_radius * 0.85, 0.0, TAU, 32, Color(0.32, 0.80, 1.0, 0.20), 1.0)
	draw_circle(_knob_pos, max_radius * 0.38, Color(0.88, 0.96, 1.0, 0.85))
