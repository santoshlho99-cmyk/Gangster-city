class_name TouchActionButton
extends Control

signal pressed_changed(is_pressed: bool)
signal tapped()

@export var label_text: String = "BTN"
@export var toggle_mode: bool = false
@export var base_color: Color = Color(0.11, 0.16, 0.24, 0.84)
@export var active_color: Color = Color(0.18, 0.65, 0.92, 0.94)
@export var border_color: Color = Color(0.35, 0.82, 1.0, 0.65)
@export var corner_radius: float = 16.0

var is_pressed: bool = false
var _touch_index: int = -1
var _mouse_held: bool = false
var _label: Label = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	_label = Label.new()
	_label.text = label_text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 15)
	add_child(_label)
	queue_redraw()

func set_text(txt: String) -> void:
	label_text = txt
	if _label != null:
		_label.text = txt

func reset_state() -> void:
	_touch_index = -1
	_mouse_held = false
	if is_pressed:
		is_pressed = false
		pressed_changed.emit(false)
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			if _contains_canvas_point(st.position):
				_touch_index = st.index
				_handle_press_down()
				get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == _touch_index:
			_touch_index = -1
			_handle_press_up()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not SettingsManager.is_mobile_platform():
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.device != -1:
			if mb.pressed and not _mouse_held and _contains_canvas_point(mb.position):
				_mouse_held = true
				_handle_press_down()
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _mouse_held:
				_mouse_held = false
				_handle_press_up()
				get_viewport().set_input_as_handled()

func _handle_press_down() -> void:
	InputManager.trigger_haptic(14)
	if toggle_mode:
		is_pressed = not is_pressed
		pressed_changed.emit(is_pressed)
		if is_pressed:
			tapped.emit()
	else:
		is_pressed = true
		pressed_changed.emit(true)
		tapped.emit()
	queue_redraw()

func _handle_press_up() -> void:
	if not toggle_mode and is_pressed:
		is_pressed = false
		pressed_changed.emit(false)
		queue_redraw()

func _contains_canvas_point(canvas_pos: Vector2) -> bool:
	var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * canvas_pos
	return Rect2(Vector2.ZERO, size).has_point(local_pos)

func _draw() -> void:
	var bg: Color = active_color if is_pressed else base_color
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(2 if is_pressed else 1)
	sb.set_corner_radius_all(int(corner_radius))
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
