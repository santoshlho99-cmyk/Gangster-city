class_name PhoneUI
extends Control

signal closed()

const OPTIONS_SCENE: PackedScene = preload("res://scenes/ui/options_menu.tscn")

var _mission_mgr: MissionManager = null
var _city: CityDistrict = null
var _stats_label: Label = null
var _radio_label: Label = null
var _weather_label: Label = null

func setup(mission_mgr: MissionManager, city: CityDistrict) -> void:
	_mission_mgr = mission_mgr
	_city = city

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var dimmer: ColorRect = ColorRect.new()
	dimmer.color = Color(0.01, 0.02, 0.04, 0.68)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(380, 500)
	center.add_child(frame)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	frame.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)
	var hdr: Label = Label.new()
	hdr.text = "Z-PHONE"
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(hdr)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(76, 36)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		closed.emit()
		queue_free()
	)
	top.add_child(close_btn)

	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(tabs)

	_build_gigs_tab(tabs)
	_build_radio_tab(tabs)
	_build_style_world_tab(tabs)
	_build_life_tab(tabs)

func _build_gigs_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Gigs"
	box.add_theme_constant_override("separation", 10)
	tabs.add_child(box)

	if _mission_mgr != null:
		var list: Array = _mission_mgr.get_mission_catalog()
		for i: int in range(list.size()):
			var m: Dictionary = list[i]
			var btn: Button = Button.new()
			btn.text = "%s (+$%d)\n%s" % [String(m["title"]), int(m["reward"]), String(m["objective"])]
			btn.custom_minimum_size = Vector2(0, 62)
			btn.pressed.connect(func() -> void:
				_mission_mgr.start_mission(i)
				closed.emit()
				queue_free()
			)
			box.add_child(btn)

		if _mission_mgr.is_active:
			var cancel_btn: Button = Button.new()
			cancel_btn.text = "Abandon Active Gig"
			UITheme.make_accent_button(cancel_btn, Color(0.75, 0.24, 0.24))
			cancel_btn.pressed.connect(func() -> void:
				_mission_mgr.abandon_mission()
				closed.emit()
				queue_free()
			)
			box.add_child(cancel_btn)

func _build_radio_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Radio"
	box.add_theme_constant_override("separation", 12)
	tabs.add_child(box)

	_radio_label = Label.new()
	_radio_label.text = "Now Playing: %s" % AudioManager.get_current_track().capitalize()
	box.add_child(_radio_label)

	for track: Array in [["night_drive", "Night Drive Synth"], ["chill_harbor", "Chill Harbor Lo-Fi"], ["off", "Radio Off"]]:
		var btn: Button = Button.new()
		btn.text = String(track[1])
		btn.custom_minimum_size = Vector2(0, 48)
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui("click")
			AudioManager.play_music(String(track[0]))
			_radio_label.text = "Now Playing: %s" % String(track[1])
		)
		box.add_child(btn)

func _build_style_world_tab(tabs: TabContainer) -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "World"
	tabs.add_child(scroll)

	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)

	_weather_label = Label.new()
	if _city != null and _city.weather_system != null:
		_weather_label.text = "Weather: %s" % String(WeatherSystem.WEATHER_NAMES.get(_city.weather_system.current_weather, "Clear"))
	else:
		_weather_label.text = "Weather: Clear"
	box.add_child(_weather_label)

	var w_btn: Button = Button.new()
	w_btn.text = "Cycle Weather (Clear / Rain / Fog)"
	w_btn.custom_minimum_size = Vector2(0, 42)
	w_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		if _city != null and _city.weather_system != null:
			_city.weather_system.cycle_weather()
			_weather_label.text = "Weather: %s" % String(WeatherSystem.WEATHER_NAMES.get(_city.weather_system.current_weather, "Clear"))
	)
	box.add_child(w_btn)

	var time_row: HBoxContainer = HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 6)
	box.add_child(time_row)
	for slot: Array in [["Day", 11.5], ["Sunset", 18.0], ["Night", 23.0]]:
		var tb: Button = Button.new()
		tb.text = String(slot[0])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 40)
		tb.pressed.connect(func() -> void:
			AudioManager.play_ui("click")
			if _city != null and _city.day_night != null:
				_city.day_night.set_time_hours(float(slot[1]))
		)
		time_row.add_child(tb)

	var outfit_lbl: Label = Label.new()
	outfit_lbl.text = "Outfit Color"
	box.add_child(outfit_lbl)
	var outfit_row: HBoxContainer = HBoxContainer.new()
	outfit_row.add_theme_constant_override("separation", 6)
	box.add_child(outfit_row)
	for look: Array in [
		["Sky", Color(0.18, 0.56, 0.88)],
		["Red", Color(0.82, 0.22, 0.24)],
		["Mint", Color(0.22, 0.78, 0.56)],
		["Dark", Color(0.14, 0.16, 0.20)],
	]:
		var ob: Button = Button.new()
		ob.text = String(look[0])
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.custom_minimum_size = Vector2(0, 38)
		ob.pressed.connect(func() -> void:
			AudioManager.play_ui("click")
			if GameManager.active_player is PlayerController:
				(GameManager.active_player as PlayerController).set_outfit_color(look[1] as Color)
		)
		outfit_row.add_child(ob)

	var car_lbl: Label = Label.new()
	car_lbl.text = "Current Car Paint"
	box.add_child(car_lbl)
	var car_row: HBoxContainer = HBoxContainer.new()
	car_row.add_theme_constant_override("separation", 6)
	box.add_child(car_row)
	for paint: Array in [
		["Cyan", Color(0.14, 0.72, 0.88)],
		["Gold", Color(0.92, 0.68, 0.16)],
		["Ruby", Color(0.84, 0.18, 0.26)],
		["Slate", Color(0.28, 0.32, 0.38)],
	]:
		var cb: Button = Button.new()
		cb.text = String(paint[0])
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 38)
		cb.pressed.connect(func() -> void:
			AudioManager.play_ui("click")
			if GameManager.active_vehicle is VehicleController:
				(GameManager.active_vehicle as VehicleController).set_body_color(paint[1] as Color)
		)
		car_row.add_child(cb)

func _build_life_tab(tabs: TabContainer) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Profile"
	box.add_theme_constant_override("separation", 10)
	tabs.add_child(box)

	_stats_label = Label.new()
	var pc: PlayerController = GameManager.active_player as PlayerController
	if pc != null:
		_stats_label.text = "Cash: $%d\nReputation: %d\nHunger: %d%%\nEnergy: %d%%\nCrimes: %d" % [
			pc.stats.cash,
			pc.stats.reputation,
			int(pc.stats.hunger),
			int(pc.stats.energy),
			pc.stats.crimes_committed,
		]
	box.add_child(_stats_label)

	var save_btn: Button = Button.new()
	save_btn.text = "Quick Save (Slot 1)"
	save_btn.custom_minimum_size = Vector2(0, 46)
	UITheme.make_accent_button(save_btn)
	save_btn.pressed.connect(func() -> void:
		if _city != null:
			_city.save_current_progress(0)
	)
	box.add_child(save_btn)

	var opt_btn: Button = Button.new()
	opt_btn.text = "Open Settings"
	opt_btn.custom_minimum_size = Vector2(0, 46)
	opt_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		var opt: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
		add_child(opt)
	)
	box.add_child(opt_btn)
