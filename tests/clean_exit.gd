class_name CleanExit
extends RefCounted


## Stops all sound before quitting. Headless runs outpace the audio thread, which
## would otherwise report the sounds still playing as leaks.
static func quit(tree: SceneTree, code: int) -> void:
	for player: AudioStreamPlayer in Sfx.get_children():
		player.stop()
	for i in 10:
		OS.delay_msec(20)
		await tree.process_frame
	tree.quit(code)
