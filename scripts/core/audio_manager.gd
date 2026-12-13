extends Node

const BUS_NAMES: Array[String] = ["Music", "SFX", "Ambience", "UI", "Voice"]

var _mute_in_background: bool = true
var _saved_master_mute: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	if has_node("/root/SettingsManager"):
		apply_audio_settings(SettingsManager.data.get("audio", {}))

func _notification(what: int) -> void:
	if not _mute_in_background:
		return
	var master_idx: int = AudioServer.get_bus_index("Master")
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_saved_master_mute = AudioServer.is_bus_mute(master_idx)
		AudioServer.set_bus_mute(master_idx, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(master_idx, _saved_master_mute)

func apply_audio_settings(audio_cfg: Dictionary) -> void:
	_mute_in_background = bool(audio_cfg.get("mute_in_background", true))
	_set_bus_db("Master", float(audio_cfg.get("master_db", 0.0)))
	_set_bus_db("Music", float(audio_cfg.get("music_db", -4.0)))
	_set_bus_db("SFX", float(audio_cfg.get("sfx_db", 0.0)))
	_set_bus_db("Ambience", float(audio_cfg.get("ambience_db", -3.0)))
	_set_bus_db("Voice", float(audio_cfg.get("voice_db", 0.0)))

func _ensure_buses() -> void:
	for bus_name: String in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _set_bus_db(bus_name: String, db: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if db <= -38.0:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, clampf(db, -40.0, 6.0))
