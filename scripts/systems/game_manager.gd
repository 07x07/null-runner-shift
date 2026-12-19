extends Node
## High-level game state machine & Android lifecycle handler.

signal state_changed(new_state: int)

var state: int = GameConstants.GameState.MENU

func _notification(what: int) -> void:
	# Android minimize / background handling
	if what == NOTIFICATION_APPLICATION_PAUSED and state == GameConstants.GameState.PLAYING:
		set_state(GameConstants.GameState.PAUSED)
		get_tree().paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		SaveSystem.save_data()

func set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(state)

func toggle_pause() -> void:
	if state == GameConstants.GameState.PLAYING:
		set_state(GameConstants.GameState.PAUSED)
		get_tree().paused = true
	elif state == GameConstants.GameState.PAUSED:
		set_state(GameConstants.GameState.PLAYING)
		get_tree().paused = false
