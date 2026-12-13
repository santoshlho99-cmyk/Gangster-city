class_name MinimapRadar
extends PanelContainer

var _canvas: Control = null
var _mission_target: Vector3 = Vector3.ZERO
var _has_mission: bool = false
var _redraw_timer: float = 0.0

func _ready() -> void:
	theme = UITheme.get_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(138, 138)

	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(114, 114)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw_radar)
	add_child(_canvas)

func set_mission_target(active: bool, target: Vector3) -> void:
	_has_mission = active
	_mission_target = target

func _process(delta: float) -> void:
	_redraw_timer += delta
	if _redraw_timer >= 0.08:
		_redraw_timer = 0.0
		if _canvas != null:
			_canvas.queue_redraw()

func _on_draw_radar() -> void:
	var sz: Vector2 = _canvas.size
	var center: Vector2 = sz * 0.5
	var radar_range: float = 95.0
	var px_per_m: float = (sz.x * 0.46) / radar_range

	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.08, 0.12, 0.9))

	var player: PlayerController = GameManager.active_player as PlayerController
	if not is_instance_valid(player):
		return

	var p_pos: Vector3 = player.global_position
	var rot_rad: float = 0.0
	if bool(SettingsManager.get_value("gameplay", "minimap_rotate", true)):
		rot_rad = player.camera_rig.get_yaw_radians()

	# Draw 3x3 city block silhouettes
	var block_coords: Array[float] = [-68.0, 0.0, 68.0]
	for bx: float in block_coords:
		for bz: float in block_coords:
			var rel: Vector2 = _to_radar(Vector3(bx, 0, bz) - p_pos, rot_rad, px_per_m, center)
			if rel.x >= -14 and rel.x <= sz.x + 14 and rel.y >= -14 and rel.y <= sz.y + 14:
				_canvas.draw_rect(Rect2(rel - Vector2(7, 7), Vector2(14, 14)), Color(0.24, 0.28, 0.36, 0.7))

	# Draw interactive stations
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		if node is Node3D:
			var pt: Vector2 = _to_radar((node as Node3D).global_position - p_pos, rot_rad, px_per_m, center)
			pt = pt.clamp(Vector2(4, 4), sz - Vector2(4, 4))
			var st_type: String = String(node.get_meta("station_type", ""))
			var col: Color = Color(0.2, 0.85, 0.45) if st_type == "market" else (
				Color(0.2, 0.78, 0.96) if st_type == "safehouse" else (
					Color(0.96, 0.72, 0.18) if st_type == "gigs" else Color(0.92, 0.36, 0.28)
				)
			)
			_canvas.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), col)

	# Draw vehicles & police
	for node: Node in get_tree().get_nodes_in_group(&"vehicle"):
		if node is VehicleController and (node as VehicleController).visible:
			var v: VehicleController = node as VehicleController
			if v == player.current_vehicle:
				continue
			var pt: Vector2 = _to_radar(v.global_position - p_pos, rot_rad, px_per_m, center)
			if pt.x >= 2 and pt.x <= sz.x - 2 and pt.y >= 2 and pt.y <= sz.y - 2:
				var col: Color = Color(1.0, 0.25, 0.25) if v.is_police_car else Color(0.65, 0.78, 0.9, 0.75)
				_canvas.draw_circle(pt, 3.0 if v.is_police_car else 2.0, col)

	# Mission objective beacon
	if _has_mission:
		var m_pt: Vector2 = _to_radar(_mission_target - p_pos, rot_rad, px_per_m, center)
		m_pt = m_pt.clamp(Vector2(6, 6), sz - Vector2(6, 6))
		_canvas.draw_circle(m_pt, 4.5, Color(1.0, 0.82, 0.15))

	# Player chevron at center
	_canvas.draw_circle(center, 4.0, Color(0.95, 0.98, 1.0))

func _to_radar(delta_pos: Vector3, rot_rad: float, scale_px: float, center: Vector2) -> Vector2:
	var v: Vector2 = Vector2(delta_pos.x, delta_pos.z).rotated(rot_rad)
	return center + v * scale_px
