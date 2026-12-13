class_name GameHUD
extends CanvasLayer

@onready var touch_controls: TouchControls = $TouchControls
@onready var perf_overlay: PerfOverlay = $PerfOverlay

var _health_bar: ProgressBar = null
var _stamina_bar: ProgressBar = null
var _hunger_bar: ProgressBar = null
var _energy_bar: ProgressBar = null
var _cash_label: Label = null
var _clock_label: Label = null
var _wanted_label: Label = null
var _mission_panel: PanelContainer = null
var _mission_label: Label = null
var _vehicle_panel: PanelContainer = null
var _vehicle_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _radar: MinimapRadar = null
var _modal_root: Control = null

var _toast_timer: float = 0.0
var _player_bound: bool = false
var _mission_mgr: MissionManager = null
var _city: CityDistrict = null
var _phone_open: Control = null

func _ready() -> void:
	_build_hud()
	if touch_controls != null:
		touch_controls.phone_requested.connect(_toggle_phone)

func bind_city_systems(day_night: DayNightCycle, wanted: WantedSystem, missions: MissionManager, city: CityDistrict) -> void:
	_mission_mgr = missions
	_city = city
	day_night.time_updated.connect(_on_time_updated)
	wanted.wanted_changed.connect(_on_wanted_changed)
	missions.mission_updated.connect(_on_mission_updated)

func _process(delta: float) -> void:
	if not _player_bound and is_instance_valid(GameManager.active_player):
		_bind_player(GameManager.active_player as PlayerController)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false

	if GameManager.current_state == GameManager.GameState.PLAYING and InputManager.is_action_just_pressed(&"phone"):
		_toggle_phone()

func _build_hud() -> void:
	var root: Control = Control.new()
	root.theme = UITheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	move_child(root, 0)

	# Top-left Minimap Radar
	_radar = MinimapRadar.new()
	_radar.anchor_left = 0.0
	_radar.anchor_top = 0.0
	_radar.offset_left = 16
	_radar.offset_top = 16
	root.add_child(_radar)

	# Top-center Vitals + Mission Banner
	var top_center: VBoxContainer = VBoxContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_top = 0.0
	top_center.anchor_right = 0.5
	top_center.anchor_bottom = 0.0
	top_center.offset_left = -150
	top_center.offset_top = 14
	top_center.offset_right = 150
	top_center.offset_bottom = 140
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_theme_constant_override("separation", 6)
	root.add_child(top_center)

	var vitals_card: PanelContainer = PanelContainer.new()
	vitals_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(vitals_card)

	var bars_col: VBoxContainer = VBoxContainer.new()
	bars_col.add_theme_constant_override("separation", 4)
	vitals_card.add_child(bars_col)

	_health_bar = _make_bar(Color(0.92, 0.28, 0.28), 11)
	_stamina_bar = _make_bar(Color(0.24, 0.78, 0.96), 7)
	bars_col.add_child(_health_bar)
	bars_col.add_child(_stamina_bar)

	var life_row: HBoxContainer = HBoxContainer.new()
	life_row.add_theme_constant_override("separation", 6)
	bars_col.add_child(life_row)
	_hunger_bar = _make_bar(Color(0.95, 0.65, 0.22), 6)
	_hunger_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar = _make_bar(Color(0.32, 0.88, 0.52), 6)
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	life_row.add_child(_hunger_bar)
	life_row.add_child(_energy_bar)

	_mission_panel = PanelContainer.new()
	_mission_panel.visible = false
	_mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(_mission_panel)
	_mission_label = Label.new()
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_label.add_theme_font_size_override("font_size", 13)
	_mission_panel.add_child(_mission_label)

	# Top-right Cash, Clock, Wanted Stars, Phone button
	var top_right: PanelContainer = PanelContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_top = 0.0
	top_right.anchor_right = 1.0
	top_right.anchor_bottom = 0.0
	top_right.offset_left = -220
	top_right.offset_top = 16
	top_right.offset_right = -16
	top_right.offset_bottom = 128
	root.add_child(top_right)

	var tr_col: VBoxContainer = VBoxContainer.new()
	tr_col.add_theme_constant_override("separation", 4)
	top_right.add_child(tr_col)

	var cash_row: HBoxContainer = HBoxContainer.new()
	tr_col.add_child(cash_row)
	_cash_label = Label.new()
	_cash_label.text = "$250"
	_cash_label.add_theme_font_size_override("font_size", 20)
	_cash_label.modulate = Color(0.35, 0.92, 0.52)
	_cash_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_row.add_child(_cash_label)

	_clock_label = Label.new()
	_clock_label.text = "10:30"
	_clock_label.add_theme_font_size_override("font_size", 15)
	_clock_label.modulate = Color(0.82, 0.88, 0.96)
	cash_row.add_child(_clock_label)

	_wanted_label = Label.new()
	_wanted_label.text = ""
	_wanted_label.modulate = Color(1.0, 0.35, 0.25)
	_wanted_label.visible = false
	tr_col.add_child(_wanted_label)

	var phone_btn: Button = Button.new()
	phone_btn.text = "Z-Phone [Tab]"
	phone_btn.custom_minimum_size = Vector2(0, 34)
	phone_btn.focus_mode = Control.FOCUS_NONE
	phone_btn.pressed.connect(_toggle_phone)
	tr_col.add_child(phone_btn)

	# Bottom-center Vehicle Speedometer
	_vehicle_panel = PanelContainer.new()
	_vehicle_panel.anchor_left = 0.5
	_vehicle_panel.anchor_top = 1.0
	_vehicle_panel.anchor_right = 0.5
	_vehicle_panel.anchor_bottom = 1.0
	_vehicle_panel.offset_left = -150
	_vehicle_panel.offset_top = -72
	_vehicle_panel.offset_right = 150
	_vehicle_panel.offset_bottom = -16
	_vehicle_panel.visible = false
	_vehicle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_vehicle_panel)
	_vehicle_label = Label.new()
	_vehicle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vehicle_panel.add_child(_vehicle_label)

	# Crosshair
	var crosshair: ColorRect = ColorRect.new()
	crosshair.custom_minimum_size = Vector2(4, 4)
	crosshair.size = Vector2(4, 4)
	crosshair.color = Color(1, 1, 1, 0.72)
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
	_prompt_label.anchor_top = 0.68
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_bottom = 0.68
	_prompt_label.offset_left = -240
	_prompt_label.offset_right = 240
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	root.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_top = 0.22
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_bottom = 0.22
	_toast_label.offset_left = -240
	_toast_label.offset_right = 240
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate = Color(1.0, 0.92, 0.45)
	_toast_label.visible = false
	root.add_child(_toast_label)

	# Push PerfOverlay down below top-right HUD card
	if perf_overlay != null:
		perf_overlay.offset_top = 138
		perf_overlay.offset_bottom = 248

func _make_bar(col: Color, h: int) -> ProgressBar:
	var pb: ProgressBar = ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, h)
	pb.show_percentage = false
	pb.modulate = col
	return pb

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
	p.stats.cash_changed.connect(func(c: int) -> void: _cash_label.text = "$%d" % c)
	p.stats.hunger_changed.connect(func(c: float, m: float) -> void:
		_hunger_bar.max_value = m
		_hunger_bar.value = c
	)
	p.stats.energy_changed.connect(func(c: float, m: float) -> void:
		_energy_bar.max_value = m
		_energy_bar.value = c
	)
	p.interact_prompt_changed.connect(func(txt: String) -> void:
		_prompt_label.text = txt
		_prompt_label.visible = not txt.is_empty()
	)
	p.status_toast.connect(_show_toast)
	p.vehicle_mode_changed.connect(_on_vehicle_mode_changed)
	p.interaction_triggered.connect(_on_station_interacted)

	_health_bar.max_value = p.max_health
	_health_bar.value = p.health
	_stamina_bar.max_value = p.max_stamina
	_stamina_bar.value = p.stamina
	p.stats.emit_all()

func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 2.6

func _on_time_updated(hour: int, minute: int, _is_night: bool) -> void:
	_clock_label.text = "%02d:%02d" % [hour, minute]

func _on_wanted_changed(stars: int, is_evading: bool) -> void:
	if stars <= 0:
		_wanted_label.visible = false
		return
	_wanted_label.visible = true
	var star_txt: String = "★ ".repeat(stars)
	_wanted_label.text = "%s%s" % [star_txt, "(EVADING)" if is_evading else "(WANTED)"]

func _on_mission_updated(active: bool, title: String, objective: String, dist: float, t_left: float) -> void:
	_mission_panel.visible = active
	if active:
		_mission_label.text = "%s — %s (%dm | %ds)" % [title, objective, int(dist), int(t_left)]
		if _mission_mgr != null and _radar != null:
			_radar.set_mission_target(true, _mission_mgr.active_mission.get("target", Vector3.ZERO) as Vector3)
	elif _radar != null:
		_radar.set_mission_target(false, Vector3.ZERO)

func _on_vehicle_mode_changed(in_vehicle: bool, veh: VehicleController) -> void:
	touch_controls.set_driving_mode(in_vehicle)
	_vehicle_panel.visible = in_vehicle
	if in_vehicle and veh != null:
		if not veh.vehicle_stats_changed.is_connected(_on_vehicle_stats):
			veh.vehicle_stats_changed.connect(_on_vehicle_stats)
		veh.emit_stats()

func _on_vehicle_stats(spd_kmh: float, fuel: float, hull_pct: float) -> void:
	_vehicle_label.text = "%d km/h  |  Fuel %d%%  |  Hull %d%%" % [int(spd_kmh), int(fuel), int(hull_pct)]

func _toggle_phone() -> void:
	if is_instance_valid(_phone_open):
		_phone_open.queue_free()
		_phone_open = null
		if touch_controls != null:
			touch_controls.set_modal_blocked(false)
		InputManager.set_mouse_capture(GameManager.current_state == GameManager.GameState.PLAYING)
		return
	AudioManager.play_ui("click")
	InputManager.set_mouse_capture(false)
	if touch_controls != null:
		touch_controls.set_modal_blocked(true)
	var phone: PhoneUI = PhoneUI.new()
	phone.setup(_mission_mgr, _city)
	phone.closed.connect(func() -> void:
		_phone_open = null
		if touch_controls != null:
			touch_controls.set_modal_blocked(false)
		InputManager.set_mouse_capture(GameManager.current_state == GameManager.GameState.PLAYING)
	)
	add_child(phone)
	_phone_open = phone

func _on_station_interacted(station_type: String, _node: Node) -> void:
	var pc: PlayerController = GameManager.active_player as PlayerController
	if pc == null:
		return
	match station_type:
		"safehouse":
			pc.heal(100.0)
			pc.stats.restore_energy(100.0)
			pc.stats.restore_hunger(25.0)
			if _city != null:
				_city.save_current_progress(0)
			_show_toast("Rested at Safehouse! Full Health & Energy + Saved")
		"market":
			_open_market_modal(pc)
		"gigs":
			_toggle_phone()
		"garage":
			if pc.current_vehicle != null:
				if pc.stats.cash < 25 or pc.stats.spend_cash(25):
					pc.current_vehicle.refuel_and_repair()
					_show_toast("Vehicle Repaired & Refueled!")
			else:
				_show_toast("Drive a vehicle here to repair & refuel ($25)")

func _open_market_modal(pc: PlayerController) -> void:
	if is_instance_valid(_modal_root):
		_modal_root.queue_free()
	InputManager.set_mouse_capture(false)
	if touch_controls != null:
		touch_controls.set_modal_blocked(true)

	_modal_root = Control.new()
	_modal_root.theme = UITheme.get_theme()
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_modal_root)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "24/7 HARBOR MARKET ($%d)" % pc.stats.cash
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_add_shop_item(vbox, "Street Burger ($15) — +45 Hunger", func() -> void:
		if pc.stats.spend_cash(15):
			pc.stats.restore_hunger(45.0)
			_show_toast("Ate Street Burger (+45 Hunger)")
			title.text = "24/7 HARBOR MARKET ($%d)" % pc.stats.cash
		else:
			_show_toast("Not enough cash!")
	)
	_add_shop_item(vbox, "Volt Drink ($20) — +55 Energy", func() -> void:
		if pc.stats.spend_cash(20):
			pc.stats.restore_energy(55.0)
			_show_toast("Drank Volt (+55 Energy)")
			title.text = "24/7 HARBOR MARKET ($%d)" % pc.stats.cash
		else:
			_show_toast("Not enough cash!")
	)
	_add_shop_item(vbox, "Medkit ($45) — +65 Health", func() -> void:
		if pc.stats.spend_cash(45):
			pc.heal(65.0)
			_show_toast("Used Medkit (+65 Health)")
			title.text = "24/7 HARBOR MARKET ($%d)" % pc.stats.cash
		else:
			_show_toast("Not enough cash!")
	)

	var close_btn: Button = Button.new()
	close_btn.text = "Leave Market"
	close_btn.custom_minimum_size = Vector2(0, 44)
	close_btn.pressed.connect(func() -> void:
		_modal_root.queue_free()
		_modal_root = null
		if touch_controls != null:
			touch_controls.set_modal_blocked(false)
		InputManager.set_mouse_capture(GameManager.current_state == GameManager.GameState.PLAYING)
	)
	vbox.add_child(close_btn)

func _add_shop_item(parent: VBoxContainer, txt: String, cb: Callable) -> void:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(cb)
	parent.add_child(b)
