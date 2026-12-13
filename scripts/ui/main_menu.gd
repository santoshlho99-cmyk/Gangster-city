class_name MainMenu
extends Control

const OPTIONS_SCENE: PackedScene = preload("res://scenes/ui/options_menu.tscn")

var _radio_btn: Button = null

func _ready() -> void:
	theme = UITheme.get_theme()
	InputManager.set_mouse_capture(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.04, 0.06, 0.10, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Atmospheric corner glow strips
	var top_bar: ColorRect = ColorRect.new()
	top_bar.color = Color(0.14, 0.68, 0.96, 0.18)
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 6
	add_child(top_bar)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "DISTRICT ZERO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.modulate = Color(0.95, 0.98, 1.0)
	vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Open-World City & Life Simulation"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color(0.45, 0.82, 0.98)
	vbox.add_child(subtitle)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	var play_btn: Button = _make_btn("New Game — Enter City")
	UITheme.make_accent_button(play_btn, Color(0.14, 0.62, 0.88))
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		GameManager.start_new_game()
	)
	vbox.add_child(play_btn)

	var continue_btn: Button = _make_btn("Continue Saved Game")
	continue_btn.disabled = not SaveManager.has_any_save()
	continue_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		GameManager.continue_saved_game(0)
	)
	vbox.add_child(continue_btn)

	var opt_btn: Button = _make_btn("Graphics & Controls Options")
	opt_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		var opt: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
		add_child(opt)
	)
	vbox.add_child(opt_btn)

	_radio_btn = _make_btn(_get_radio_label())
	_radio_btn.pressed.connect(_cycle_music)
	vbox.add_child(_radio_btn)

	if not SettingsManager.is_mobile_platform():
		var quit_btn: Button = _make_btn("Quit")
		quit_btn.pressed.connect(func() -> void: get_tree().quit())
		vbox.add_child(quit_btn)

func _cycle_music() -> void:
	AudioManager.play_ui("click")
	var cur: String = AudioManager.get_current_track()
	if cur == "night_drive":
		AudioManager.play_music("chill_harbor")
	elif cur == "chill_harbor":
		AudioManager.play_music("off")
	else:
		AudioManager.play_music("night_drive")
	_radio_btn.text = _get_radio_label()

func _get_radio_label() -> String:
	match AudioManager.get_current_track():
		"night_drive":
			return "Music: Night Drive Synth"
		"chill_harbor":
			return "Music: Chill Harbor"
		_:
			return "Music: Off"

func _make_btn(txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(340, 50)
	return b
