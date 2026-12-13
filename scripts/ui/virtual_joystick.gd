class_name VirtualJoystick
extends Control

signal vector_changed(value: Vector2)

@export var max_radius: float = 68.0
@export var deadzone: float = 0.12

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_center: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_base_center = size * 0.5
	_knob_pos = _base_center

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_base_center = size * 0.5
		if _touch_index == -1:
			_knob_pos = _base_center
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			_touch_index = st.index
			_update_stick(st.position)
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_stick(sd.position)
			accept_event()

func _update_stick(local_pos: Vector2) -> void:
	var offset: Vector2 = local_pos - _base_center
	var clamped: Vector2 = offset.limit_length(max_radius)
	_knob_pos = _base_center + clamped

	var norm: Vector2 = clamped / max_radius
	if norm.length() < deadzone:
		value = Vector2.ZERO
	else:
		value = norm
	vector_changed.emit(value)
	queue_redraw()

func _reset_stick() -> void:
	_touch_index = -1
	_knob_pos = _base_center
	value = Vector2.ZERO
	vector_changed.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	draw_circle(_base_center, max_radius, Color(0.1, 0.12, 0.16, 0.45))
	draw_arc(_base_center, max_radius, 0.0, TAU, 36, Color(0.9, 0.95, 1.0, 0.5), 2.0)
	draw_circle(_knob_pos, max_radius * 0.38, Color(0.95, 0.97, 1.0, 0.78))
