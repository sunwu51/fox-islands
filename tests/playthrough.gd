extends Node
## Plays the whole level with simulated key presses. Passes only if every coin
## can be collected and the goal reached without falling once.
##
## godot --headless --path . --fixed-fps 60 res://tests/playthrough.tscn

const TIME_LIMIT := 120.0
const PLATFORM := "Level/MovingPlatform"
const ELEVATOR := "Level/Elevator"

## to: where to walk (jumps happen automatically at gaps and walls).
## wait: do not start before this node is at that position.
## launch: finished once thrown into the air instead of on arrival.
var _route: Array[Dictionary] = [
	{to = Vector3(-4.6, 0, 2.6)},
	{to = Vector3(-8.6, 0, 1.9)}, {to = Vector3(-9.5, 0, 2.6)}, {to = Vector3(-9.2, 0, 3.6)}, {to = Vector3(-8.0, 0, 2.4)},
	{to = Vector3(-4.6, 0, 2.6)}, {to = Vector3(0, 0, 0)}, {to = Vector3(0, 0, -4)},
	{to = Vector3(0.5, 0, -10)}, {to = Vector3(4.5, 0, -14.8)}, {to = Vector3(3, 0, -20.4)},
	{to = Vector3(4.0, 0, -21.2)}, {to = Vector3(5.3, 0, -21.2)}, {to = Vector3(5.3, 0, -22.4)},
	{to = Vector3(2.2, 0, -23.4)}, {to = Vector3(0.2, 0, -23)},
	{to = Vector3(-4, 0, -23), wait = [PLATFORM, Vector3(-4, 2.4, -23)]},
	{to = Vector3(-16.4, 0, -23.4), wait = [PLATFORM, Vector3(-11.5, 2.4, -23)]},
	{to = Vector3(-18.4, 0, -21.6)}, {to = Vector3(-18.8, 0, -23.8)},
	{to = Vector3(-19, 0, -26), launch = true}, {to = Vector3(-19, 0, -33.2)},
	{to = Vector3(-17.2, 0, -34.0)},
	{to = Vector3(-12.2, 0, -36)}, {to = Vector3(-7.4, 0, -34)}, {to = Vector3(-2.4, 0, -36)},
	{to = Vector3(2.4, 0, -36.5), wait = [ELEVATOR, Vector3(2.4, 11.4, -36.5)]},
	{to = Vector3(7.4, 0, -37), wait = [ELEVATOR, Vector3(2.4, 15.6, -36.5)]},
	{to = Vector3(9.2, 0, -37.6)}, {to = Vector3(11, 0, -38.4)}, {to = Vector3(13.2, 0, -39.2)},
]
var _index := 0

@onready var _main: Node3D = $Main
@onready var _player: Player = $Main/Player


func _ready() -> void:
	_main.pause_on_focus_loss = false
	_main._set_paused(false)


func _physics_process(_delta: float) -> void:
	if _main.state == _main.State.WON:
		var complete: bool = _main.coins == _main.total_coins
		_finish(complete, "won" if complete else "won but coins are missing")
	elif _main.falls > 0:
		_finish(false, "fell")
	elif _main.time > TIME_LIMIT:
		_finish(false, "ran out of time")
	else:
		_follow_route()


func _follow_route() -> void:
	var step := _route[mini(_index, _route.size() - 1)]
	var offset: Vector3 = step.to - _player.global_position
	offset.y = 0.0
	if step.has("launch"):
		if _player.velocity.y > 12.0:
			_index += 1
			return
	elif offset.length() < 0.35:
		Input.action_release("move_forward")
		if _player.is_on_floor():
			_index += 1
		return
	if step.has("wait"):
		var node: Node3D = _main.get_node(step.wait[0])
		if node.position.distance_to(step.wait[1]) > 0.05:
			Input.action_release("move_forward")
			return
		step.erase("wait")

	var direction := offset.normalized()
	_player.camera.yaw = atan2(-direction.x, -direction.z)
	Input.action_press("move_forward")
	if _player.is_on_floor() and (_player.is_on_wall() or not _has_ground_ahead(direction)):
		Input.action_press("jump")
	elif _player.velocity.y <= 0.0:
		Input.action_release("jump")


func _has_ground_ahead(direction: Vector3) -> bool:
	var from := _player.global_position + direction * 0.6 + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, 1)
	return not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _finish(passed: bool, reason: String) -> void:
	set_physics_process(false)
	# Let the win animation finish so the result dialog is covered too.
	await get_tree().create_timer(4.0).timeout
	if passed and not _main.hud._overlay.visible:
		passed = false
		reason = "no result dialog"
	print("PLAYTHROUGH %s: %s, coins %d/%d, %.1fs, step %d, at %v" % ["PASS" if passed else "FAIL", reason,
			_main.coins, _main.total_coins, _main.time, _index, _player.global_position])
	for coin in get_tree().get_nodes_in_group("coins"):
		if not coin._taken:
			print("  missed %s at %v" % [coin.name, coin.global_position])
	CleanExit.quit(get_tree(), 0 if passed else 1)
