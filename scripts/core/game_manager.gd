extends Node

signal state_changed(new_state: int)
signal pause_toggled(is_paused: bool)

enum GameState {
	BOOT,
	MAIN_MENU,
	PLAYING,
	PAUSED,
}

const TEST_PLAYGROUND_SCENE: String = "res://scenes/world/test_playground.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

var current_state: int = GameState.BOOT
var active_player: Node3D = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if current_state == GameState.MAIN_MENU or current_state == GameState.BOOT:
		return
	if event.is_action_pressed(&"pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func enter_main_menu() -> void:
	return_to_main_menu()

func start_test_playground() -> void:
	get_tree().paused = false
	current_state = GameState.PLAYING
	state_changed.emit(current_state)
	get_tree().change_scene_to_file(TEST_PLAYGROUND_SCENE)

func return_to_main_menu() -> void:
	get_tree().paused = false
	active_player = null
	InputManager.set_mouse_capture(false)
	current_state = GameState.MAIN_MENU
	state_changed.emit(current_state)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func restart_current_scene() -> void:
	get_tree().paused = false
	current_state = GameState.PLAYING
	state_changed.emit(current_state)
	get_tree().reload_current_scene()

func set_paused(paused: bool) -> void:
	if current_state == GameState.MAIN_MENU or current_state == GameState.BOOT:
		return
	get_tree().paused = paused
	current_state = GameState.PAUSED if paused else GameState.PLAYING
	InputManager.set_mouse_capture(not paused)
	pause_toggled.emit(paused)
	state_changed.emit(current_state)

func toggle_pause() -> void:
	set_paused(current_state != GameState.PAUSED)

func register_player(player: Node3D) -> void:
	active_player = player
	if current_state == GameState.PLAYING:
		InputManager.set_mouse_capture(true)
