extends Node

## Phase 1 Stub / Interface for slot-based world & player saves.
## Settings persistence is active now in SettingsManager (user://settings.json).
## Full player/mission/world state serialization lands in Phase 6.

const SAVE_DIR: String = "user://saves/"
const SAVE_SCHEMA_VERSION: int = 1

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))

func has_any_save() -> bool:
	for slot: int in range(3):
		if FileAccess.file_exists(_get_slot_path(slot)):
			return true
	return false

func save_slot(slot: int, payload: Dictionary) -> bool:
	var wrapped: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"timestamp": Time.get_datetime_string_from_system(true),
		"payload": payload,
	}
	var file: FileAccess = FileAccess.open(_get_slot_path(slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(wrapped, "\t"))
	file.close()
	return true

func load_slot(slot: int) -> Dictionary:
	var path: String = _get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return (parsed as Dictionary).get("payload", {})

func _get_slot_path(slot: int) -> String:
	return "%sslot_%d.json" % [SAVE_DIR, slot]
