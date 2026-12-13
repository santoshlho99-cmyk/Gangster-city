extends Node

const BUS_NAMES: Array[String] = ["Music", "SFX", "Ambience", "UI", "Voice"]
const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 10

var _mute_in_background: bool = true
var _saved_master_mute: bool = false

var _music_player: AudioStreamPlayer = null
var _siren_player: AudioStreamPlayer = null
var _engine_player: AudioStreamPlayer = null
var _rain_player: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0

var _streams: Dictionary = {}
var _current_track: String = "night_drive"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_build_procedural_streams()
	_build_audio_players()
	if has_node("/root/SettingsManager"):
		apply_audio_settings(SettingsManager.data.get("audio", {}))
	play_music("night_drive")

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

func play_music(track_id: String) -> void:
	_current_track = track_id
	if track_id == "off":
		_music_player.stop()
		return
	if _streams.has(track_id):
		if _music_player.stream != _streams[track_id] or not _music_player.playing:
			_music_player.stream = _streams[track_id]
			_music_player.play()

func get_current_track() -> String:
	return _current_track

func play_ui(sfx_id: String = "click") -> void:
	_play_pooled(sfx_id, "UI", -6.0)

func play_sfx(sfx_id: String, pitch_jitter: float = 0.06) -> void:
	_play_pooled(sfx_id, "SFX", -4.0, pitch_jitter)

func set_siren_active(active: bool) -> void:
	if active:
		if not _siren_player.playing:
			_siren_player.play()
	else:
		_siren_player.stop()

func set_rain_ambience(active: bool) -> void:
	if _rain_player == null:
		return
	if active:
		if not _rain_player.playing:
			_rain_player.play()
	else:
		_rain_player.stop()

func set_engine_hum(active: bool, speed_ratio: float = 0.0) -> void:
	if active:
		if not _engine_player.playing:
			_engine_player.play()
		_engine_player.pitch_scale = lerpf(0.75, 1.85, clampf(speed_ratio, 0.0, 1.0))
	else:
		if _engine_player.playing:
			_engine_player.stop()

func _play_pooled(sfx_id: String, bus_name: String, vol_db: float, jitter: float = 0.0) -> void:
	if not _streams.has(sfx_id) or _sfx_pool.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.bus = bus_name
	player.volume_db = vol_db
	player.pitch_scale = 1.0 + randf_range(-jitter, jitter) if jitter > 0.0 else 1.0
	player.stream = _streams[sfx_id]
	player.play()

func _build_audio_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -6.0
	add_child(_music_player)

	_siren_player = AudioStreamPlayer.new()
	_siren_player.bus = "SFX"
	_siren_player.volume_db = -10.0
	_siren_player.stream = _streams.get("siren")
	add_child(_siren_player)

	_engine_player = AudioStreamPlayer.new()
	_engine_player.bus = "SFX"
	_engine_player.volume_db = -14.0
	_engine_player.stream = _streams.get("engine")
	add_child(_engine_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.bus = "Ambience"
	_rain_player.volume_db = -12.0
	_rain_player.stream = _streams.get("rain")
	add_child(_rain_player)

	for i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)

func _build_procedural_streams() -> void:
	_streams["night_drive"] = _make_synth_loop(8.0, [110.0, 130.81, 146.83, 98.0], 95.0, true)
	_streams["chill_harbor"] = _make_synth_loop(8.0, [130.81, 164.81, 196.0, 146.83], 76.0, false)
	_streams["click"] = _make_tone_burst(0.055, 760.0, 520.0, 0.25)
	_streams["cash"] = _make_chime(0.28, 880.0, 1318.5)
	_streams["jump"] = _make_tone_burst(0.11, 220.0, 360.0, 0.28)
	_streams["hit"] = _make_noise_thud(0.14)
	_streams["horn"] = _make_horn(0.32)
	_streams["siren"] = _make_siren_loop(1.4)
	_streams["engine"] = _make_engine_loop(0.5)
	_streams["rain"] = _make_rain_loop(2.0)

func _make_synth_loop(duration: float, bass_notes: Array, bpm: float, gritty: bool) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var beat_sec: float = 60.0 / bpm
	var bar_sec: float = duration / float(bass_notes.size())
	var chord_offsets: Array[float] = [1.0, 1.5, 1.25]

	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var bar_idx: int = mini(int(t / bar_sec), bass_notes.size() - 1)
		var root_hz: float = float(bass_notes[bar_idx])
		var beat_phase: float = fmod(t, beat_sec) / beat_sec

		# Warm bass pulse
		var bass_env: float = exp(-beat_phase * 2.8)
		var bass: float = sin(TAU * root_hz * t) * 0.42
		if gritty:
			bass += sin(TAU * root_hz * 2.0 * t) * 0.14
		bass *= bass_env

		# Soft pad chord
		var pad: float = 0.0
		for mult: float in chord_offsets:
			pad += sin(TAU * (root_hz * 2.0 * mult) * t) * 0.08

		# Soft kick/hat pulse
		var kick: float = sin(TAU * lerpf(110.0, 42.0, minf(beat_phase * 5.0, 1.0)) * t) * exp(-beat_phase * 14.0) * 0.35

		var sample: float = clampf(bass + pad + kick, -0.95, 0.95)
		var s16: int = int(sample * 32767.0)
		data.encode_s16(i * 2, s16)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = data
	return wav

func _make_tone_burst(duration: float, freq_start: float, freq_end: float, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(maxi(1, count))
		var freq: float = lerpf(freq_start, freq_end, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - u) * (1.0 - u)
		var s16: int = int(clampf(sin(phase) * env * amp, -0.95, 0.95) * 32767.0)
		data.encode_s16(i * 2, s16)
	return _wrap_wav(data, false, count)

func _make_chime(duration: float, f1: float, f2: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var u: float = float(i) / float(maxi(1, count))
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = f1 if u < 0.35 else f2
		var env: float = exp(-u * 4.5)
		var s16: int = int(clampf(sin(TAU * freq * t) * env * 0.35, -0.95, 0.95) * 32767.0)
		data.encode_s16(i * 2, s16)
	return _wrap_wav(data, false, count)

func _make_noise_thud(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var seed_val: int = 12345
	for i: int in range(count):
		var u: float = float(i) / float(maxi(1, count))
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var body: float = sin(TAU * lerpf(130.0, 48.0, u) * t)
		var env: float = exp(-u * 8.0)
		var s16: int = int(clampf((body * 0.5 + noise * 0.25) * env * 0.5, -0.95, 0.95) * 32767.0)
		data.encode_s16(i * 2, s16)
	return _wrap_wav(data, false, count)

func _make_horn(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var u: float = float(i) / float(maxi(1, count))
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(u * 12.0, 1.0) * minf((1.0 - u) * 10.0, 1.0)
		var s: float = (sin(TAU * 340.0 * t) + sin(TAU * 425.0 * t) * 0.8) * 0.22 * env
		data.encode_s16(i * 2, int(clampf(s, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data, false, count)

func _make_siren_loop(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(maxi(1, count))
		var lfo: float = 0.5 - 0.5 * cos(TAU * u)
		var freq: float = lerpf(580.0, 960.0, lfo)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = sin(phase) * 0.24
		data.encode_s16(i * 2, int(clampf(s, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data, true, count)

func _make_engine_loop(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = (sin(TAU * 54.0 * t) * 0.35 + sin(TAU * 108.0 * t) * 0.20 + sin(TAU * 162.0 * t) * 0.10) * 0.35
		data.encode_s16(i * 2, int(clampf(s, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data, true, count)

func _make_rain_loop(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var seed_val: int = 98765
	var lp: float = 0.0
	for i: int in range(count):
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var white: float = (float(seed_val % 2000) / 1000.0) - 1.0
		lp = lp * 0.86 + white * 0.14
		data.encode_s16(i * 2, int(clampf(lp * 0.45, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data, true, count)

func _wrap_wav(data: PackedByteArray, looping: bool, count: int) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav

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
