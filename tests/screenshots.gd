extends Node
## Saves pictures of the level from several spots, for checking the visuals.
##
## godot --path . res://tests/screenshots.tscn -- <output dir>

const SHOTS := [
	{name = "1_start", at = Vector3(0, 0.05, 3), yaw = 0.0, pitch = -0.25},
	{name = "2_crates", at = Vector3(3, 2.45, -20.6), yaw = -0.5, pitch = -0.35},
	{name = "3_mushroom", at = Vector3(-18, 2.85, -22.4), yaw = 0.35, pitch = -0.1},
	{name = "4_high", at = Vector3(-18.6, 9.25, -32.6), yaw = -1.3, pitch = -0.3},
	{name = "5_goal", at = Vector3(8, 15.65, -37), yaw = -1.0, pitch = -0.2},
	{name = "6_overview", at = Vector3(9.5, 15.65, -35.5), yaw = 2.9, pitch = -0.75},
	{name = "7_face", at = Vector3(1.5, 0.05, 2), yaw = 3.5, pitch = -0.12},
]

@onready var _main: Node3D = $Main
@onready var _player: Player = $Main/Player


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	_main.pause_on_focus_loss = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _save(folder, "0_title", 0.4)
	_main._set_paused(false)
	await _check_mouse_look()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for shot: Dictionary in SHOTS:
		_player.respawn(shot.at)
		_player.camera.yaw = shot.yaw
		_player.camera.pitch = shot.pitch
		await _save(folder, shot.name, 0.7)

	_player.respawn(Vector3(0, 0.05, 1))
	_player.camera.yaw = 0.9
	Input.action_press("move_forward")
	await _save(folder, "8_running", 0.3)
	Input.action_press("jump")
	await _save(folder, "9_jumping", 0.3)
	Input.action_release("move_forward")
	Input.action_release("jump")

	_main._set_paused(true)
	await _save(folder, "10_pause", 0.3)
	_main._set_paused(false)
	_player.respawn(Vector3(12.6, 15.65, -38.4))
	await _save(folder, "11_confetti", 0.6)
	await _save(folder, "12_result", 2.0)
	print("SCREENSHOTS_OK fps ", Engine.get_frames_per_second())
	CleanExit.quit(get_tree(), 0)


func _check_mouse_look() -> void:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(200, 0)
	Input.parse_input_event(motion)
	await get_tree().process_frame
	await get_tree().process_frame
	if _player.camera.yaw > -0.4:
		push_error("Moving the mouse did not turn the camera")


func _save(folder: String, shot_name: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot_name + ".png"))
