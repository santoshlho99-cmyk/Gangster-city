class_name UITheme
extends RefCounted

static var _cached_theme: Theme = null

static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t: Theme = Theme.new()
	t.default_font_size = 16

	# PanelContainer style (dark translucent glass)
	var panel_sb: StyleBoxFlat = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	panel_sb.border_color = Color(0.22, 0.72, 0.95, 0.45)
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(12)
	panel_sb.content_margin_left = 14
	panel_sb.content_margin_right = 14
	panel_sb.content_margin_top = 12
	panel_sb.content_margin_bottom = 12
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Button states
	var btn_normal: StyleBoxFlat = StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.11, 0.15, 0.22, 0.92)
	btn_normal.border_color = Color(0.28, 0.76, 0.98, 0.55)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(10)
	btn_normal.content_margin_left = 14
	btn_normal.content_margin_right = 14
	btn_normal.content_margin_top = 8
	btn_normal.content_margin_bottom = 8

	var btn_hover: StyleBoxFlat = btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.16, 0.23, 0.34, 0.96)
	btn_hover.border_color = Color(0.35, 0.85, 1.0, 0.9)

	var btn_pressed: StyleBoxFlat = btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.18, 0.58, 0.82, 0.95)
	btn_pressed.border_color = Color(0.6, 0.94, 1.0, 1.0)

	var btn_disabled: StyleBoxFlat = btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.08, 0.10, 0.14, 0.55)
	btn_disabled.border_color = Color(0.25, 0.30, 0.38, 0.30)

	for cls_name: String in ["Button", "OptionButton", "CheckBox"]:
		t.set_stylebox("normal", cls_name, btn_normal)
		t.set_stylebox("hover", cls_name, btn_hover)
		t.set_stylebox("pressed", cls_name, btn_pressed)
		t.set_stylebox("focus", cls_name, btn_hover)
		t.set_stylebox("disabled", cls_name, btn_disabled)
		t.set_color("font_color", cls_name, Color(0.93, 0.96, 1.0))
		t.set_color("font_hover_color", cls_name, Color(1.0, 1.0, 1.0))
		t.set_color("font_disabled_color", cls_name, Color(0.5, 0.55, 0.62))

	# ProgressBar styles
	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.05, 0.07, 0.10, 0.85)
	pb_bg.set_corner_radius_all(6)
	var pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	pb_fill.bg_color = Color(1.0, 1.0, 1.0, 0.95)
	pb_fill.set_corner_radius_all(6)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	# TabContainer styles
	var tab_panel: StyleBoxFlat = panel_sb.duplicate() as StyleBoxFlat
	tab_panel.bg_color = Color(0.07, 0.09, 0.13, 0.92)
	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_stylebox("tab_selected", "TabContainer", btn_pressed)
	t.set_stylebox("tab_unselected", "TabContainer", btn_normal)
	t.set_stylebox("tab_hovered", "TabContainer", btn_hover)

	_cached_theme = t
	return _cached_theme

static func make_accent_button(btn: Button, accent: Color = Color(0.14, 0.62, 0.88)) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = accent
	sb.border_color = accent.lightened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	var sb_hover: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = accent.lightened(0.12)
	var sb_press: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sb_press.bg_color = accent.darkened(0.15)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_press)
