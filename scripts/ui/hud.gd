class_name GameHUD
extends CanvasLayer

@onready var touch_controls: TouchControls = $TouchControls
@onready var perf_overlay: PerfOverlay = $PerfOverlay

var _health_bar: ProgressBar = null
var _stamina_bar: ProgressBar = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _player_bound: bool = false

func _ready() -> void:
	_build_hud()

func _process(delta: float) -> void:
	if not _player_bound and is_instance_valid(GameManager.active_player):
		_bind_player(GameManager.active_player as PlayerController)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false

func _build_hud() -> void:
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	move_child(root, 0)

	var vitals_box: VBoxContainer = VBoxContainer.new()
	vitals_box.anchor_left = 0.5
	vitals_box.anchor_top = 0.0
	vitals_box.anchor_right = 0.5
	vitals_box.anchor_bottom = 0.0
	vitals_box.offset_left = -120
	vitals_box.offset_top = 16
	vitals_box.offset_right = 120
	vitals_box.offset_bottom = 64
	vitals_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vitals_box)

	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(240, 14)
	_health_bar.show_percentage = false
	_health_bar.modulate = Color(0.9, 0.25, 0.25)
	vitals_box.add_child(_health_bar)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(240, 10)
	_stamina_bar.show_percentage = false
	_stamina_bar.modulate = Color(0.25, 0.78, 0.95)
	vitals_box.add_child(_stamina_bar)

	var crosshair: ColorRect = ColorRect.new()
	crosshair.custom_minimum_size = Vector2(4, 4)
	crosshair.size = Vector2(4, 4)
	crosshair.color = Color(1, 1, 1, 0.75)
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -2
	crosshair.offset_top = -2
	crosshair.offset_right = 2
	crosshair.offset_bottom = 2
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)

	_prompt_label = Label.new()
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_top = 0.72
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_bottom = 0.72
	_prompt_label.offset_left = -220
	_prompt_label.offset_right = 220
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	root.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_top = 0.16
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_bottom = 0.16
	_toast_label.offset_left = -220
	_toast_label.offset_right = 220
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false
	root.add_child(_toast_label)

func _bind_player(p: PlayerController) -> void:
	if p == null:
		return
	_player_bound = true
	p.health_changed.connect(func(c: float, m: float) -> void:
		_health_bar.max_value = m
		_health_bar.value = c
	)
	p.stamina_changed.connect(func(c: float, m: float) -> void:
		_stamina_bar.max_value = m
		_stamina_bar.value = c
	)
	p.interact_prompt_changed.connect(func(txt: String) -> void:
		_prompt_label.text = txt
		_prompt_label.visible = not txt.is_empty()
	)
	p.status_toast.connect(func(msg: String) -> void:
		_toast_label.text = msg
		_toast_label.visible = true
		_toast_timer = 2.2
	)
	_health_bar.max_value = p.max_health
	_health_bar.value = p.health
	_stamina_bar.max_value = p.max_stamina
	_stamina_bar.value = p.stamina
