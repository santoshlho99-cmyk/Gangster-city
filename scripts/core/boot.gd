extends Node

func _ready() -> void:
	# Autoloads have already executed _ready(); transition to main menu cleanly on next frame.
	call_deferred("_launch_main_menu")

func _launch_main_menu() -> void:
	GameManager.enter_main_menu()
