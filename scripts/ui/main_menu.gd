class_name MainMenu
extends Control

const OPTIONS_SCENE: PackedScene = preload("res://scenes/ui/options_menu.tscn")

func _ready() -> void:
	InputManager.set_mouse_capture(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.11, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title: Label = Label.new()
	title.text = "DISTRICT ZERO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Phase 1 — Core Systems & 3D Movement Playground"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color(0.75, 0.82, 0.92)
	vbox.add_child(subtitle)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	vbox.add_child(spacer)

	var play_btn: Button = _make_btn("Enter 3D Test Playground")
	play_btn.pressed.connect(func() -> void: GameManager.start_test_playground())
	vbox.add_child(play_btn)

	var continue_btn: Button = _make_btn("Continue Save (Phase 6 Stub)")
	continue_btn.disabled = not SaveManager.has_any_save()
	vbox.add_child(continue_btn)

	var opt_btn: Button = _make_btn("Options")
	opt_btn.pressed.connect(func() -> void:
		var opt: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
		add_child(opt)
	)
	vbox.add_child(opt_btn)

	if not SettingsManager.is_mobile_platform():
		var quit_btn: Button = _make_btn("Quit")
		quit_btn.pressed.connect(func() -> void: get_tree().quit())
		vbox.add_child(quit_btn)

func _make_btn(txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(300, 54)
	return b
