extends Node
## Checks the real key bindings, pausing, respawning, checkpoints and restarting.
##
## godot --headless --path . --fixed-fps 60 res://tests/rules.tscn

const OUTSIDE := Vector3(40, 0, 0)

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	# Detach from the scene slot so this node survives scene changes and restarts.
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _wait(0.5)
	var main := get_tree().current_scene
	var player: Player = main.player
	main.pause_on_focus_loss = false
	var start := player.global_position

	_check("starts on the title", get_tree().paused and main.time == 0.0)
	await _hold(KEY_ENTER, 0.1)
	await _wait(0.1)
	_check("Enter starts the game", not get_tree().paused)

	await _hold(KEY_W, 0.5)
	_check("W walks forward", player.global_position.z < start.z - 1.5)
	await _hold(KEY_D, 0.3)
	_check("D walks right", player.global_position.x > start.x + 0.5)
	_key(KEY_SPACE, true)
	await _wait(0.2)
	_check("Space jumps", player.global_position.y > start.y + 0.8)
	_key(KEY_SPACE, false)
	await _wait(1.0)
	_check("lands again", player.is_on_floor())

	await _hold(KEY_ESCAPE, 0.05)
	var paused_at: float = main.time
	await _wait(0.5)
	_check("Esc pauses", get_tree().paused and main.time == paused_at)
	await _hold(KEY_ESCAPE, 0.05)
	await _wait(0.2)
	_check("Esc resumes", not get_tree().paused and main.time > paused_at)

	var coins: int = main.coins
	player.respawn(OUTSIDE)
	await _wait(3.0)
	_check("falling returns to the start", player.global_position.distance_to(start) < 0.5 and main.falls == 1)
	_check("falling keeps coins", coins > 0 and main.coins == coins)

	var checkpoint: Node3D = main.get_node("Level/Checkpoint1")
	player.respawn(checkpoint.global_position + Vector3(-1.0, 0.1, 0.0))
	await _wait(0.4)
	player.respawn(OUTSIDE)
	await _wait(3.0)
	_check("falling returns to the checkpoint", player.global_position.distance_to(checkpoint.global_position) < 1.5)

	await _hold(KEY_R, 0.05)
	await _wait(0.5)
	var restarted := get_tree().current_scene
	_check("R restarts without the title", not get_tree().paused and restarted != main and restarted.coins == 0 and restarted.falls == 0
			and restarted.player.global_position.distance_to(start) < 0.5)

	print("RULES %s" % ("PASS" if _failures == 0 else "FAIL"))
	CleanExit.quit(get_tree(), mini(_failures, 1))


func _check(what: String, passed: bool) -> void:
	if not passed:
		_failures += 1
		print("RULES failed: ", what)


func _hold(key: Key, seconds: float) -> void:
	_key(key, true)
	await _wait(seconds)
	_key(key, false)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
