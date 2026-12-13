extends Node

signal state_changed(new_state: int)
signal pause_toggled(is_paused: bool)

enum GameState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
}

const CITY_SCENE: String = "res://scenes/world/city_district.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

var current_state: int = GameState.MAIN_MENU
var active_player: Node3D = null
var active_vehicle: Node3D = null
var pending_load_slot: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if current_state == GameState.MAIN_MENU:
		return
	if event.is_action_pressed(&"pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func enter_main_menu() -> void:
	return_to_main_menu()

func start_new_game() -> void:
	pending_load_slot = -1
	get_tree().paused = false
	current_state = GameState.PLAYING
	state_changed.emit(current_state)
	get_tree().change_scene_to_file(CITY_SCENE)

func continue_saved_game(slot: int = 0) -> void:
	pending_load_slot = slot
	get_tree().paused = false
	current_state = GameState.PLAYING
	state_changed.emit(current_state)
	get_tree().change_scene_to_file(CITY_SCENE)

func start_test_playground() -> void:
	start_new_game()

func return_to_main_menu() -> void:
	get_tree().paused = false
	active_player = null
	active_vehicle = null
	AudioManager.set_siren_active(false)
	AudioManager.set_engine_hum(false)
	InputManager.set_mouse_capture(false)
	current_state = GameState.MAIN_MENU
	state_changed.emit(current_state)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func restart_current_scene() -> void:
	pending_load_slot = -1
	get_tree().paused = false
	AudioManager.set_siren_active(false)
	AudioManager.set_engine_hum(false)
	current_state = GameState.PLAYING
	state_changed.emit(current_state)
	get_tree().reload_current_scene()

func set_paused(paused: bool) -> void:
	if current_state == GameState.MAIN_MENU:
		return
	get_tree().paused = paused
	current_state = GameState.PAUSED if paused else GameState.PLAYING
	InputManager.set_mouse_capture(not paused)
	if paused:
		AudioManager.set_engine_hum(false)
	pause_toggled.emit(paused)
	state_changed.emit(current_state)

func toggle_pause() -> void:
	set_paused(current_state != GameState.PAUSED)

func register_player(player: Node3D) -> void:
	active_player = player
	if current_state == GameState.MAIN_MENU:
		current_state = GameState.PLAYING
		state_changed.emit(current_state)
	if current_state == GameState.PLAYING:
		InputManager.set_mouse_capture(true)
