class_name PauseMenu
extends CanvasLayer

const OPTIONS_SCENE: PackedScene = preload("res://scenes/ui/options_menu.tscn")

var _panel_root: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	visible = false
	_build_ui()
	GameManager.pause_toggled.connect(_on_pause_toggled)

func _build_ui() -> void:
	_panel_root = Control.new()
	_panel_root.theme = UITheme.get_theme()
	_panel_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_root)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.color = Color(0.02, 0.04, 0.07, 0.78)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_root.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_root.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "GAME PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	var resume_btn: Button = _make_btn("Resume")
	UITheme.make_accent_button(resume_btn)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		GameManager.set_paused(false)
	)
	vbox.add_child(resume_btn)

	var opt_btn: Button = _make_btn("Options")
	opt_btn.pressed.connect(_open_options)
	vbox.add_child(opt_btn)

	var restart_btn: Button = _make_btn("Restart District")
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		GameManager.restart_current_scene()
	)
	vbox.add_child(restart_btn)

	var quit_btn: Button = _make_btn("Main Menu")
	quit_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("click")
		GameManager.return_to_main_menu()
	)
	vbox.add_child(quit_btn)

func _make_btn(txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(280, 50)
	return b

func _open_options() -> void:
	AudioManager.play_ui("click")
	var opt: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
	add_child(opt)

func _on_pause_toggled(paused: bool) -> void:
	visible = paused
