extends Node3D
## Runs one attempt at the level: coins, timer, respawning, pausing and winning.

enum State { PLAYING, PAUSED, WON }

const TWO_STAR_SHARE := 0.6
const FALL_DEPTH := 14.0
const COIN_STREAK_TIME := 1.2
## The web renderer shows direct sunlight brighter, so it gets a weaker sun.
const WEB_SUN_ENERGY := 0.62

## Restarting reloads the scene, but the title should only appear once.
static var _title_seen := false

var state := State.PLAYING
var coins := 0
var total_coins := 0
var falls := 0
var time := 0.0
var pause_on_focus_loss := true

var _spawn := Vector3.ZERO
var _respawning := false
var _streak := 0
var _last_coin_time := -10.0
var _mouse_was_captured := false

@onready var player: Player = $Player
@onready var hud: Hud = $HUD


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		($Sun as DirectionalLight3D).light_energy = WEB_SUN_ENERGY
	for coin: Coin in get_tree().get_nodes_in_group("coins"):
		coin.collected.connect(_on_coin_collected)
		total_coins += 1
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		checkpoint.reached.connect(_on_checkpoint_reached)
	($Level/Goal as Goal).reached.connect(_on_goal_reached)
	player.fell.connect(_on_player_fell)
	hud.resume_pressed.connect(_set_paused.bind(false))
	hud.restart_pressed.connect(_restart)
	hud.quit_pressed.connect(get_tree().quit)

	_set_spawn(player.global_position)
	hud.set_coins(0, total_coins)
	_set_paused(not _title_seen)
	if not _title_seen:
		_title_seen = true
		hud.show_title()
		player.camera.orbiting = true


func _process(_delta: float) -> void:
	# Browsers release the mouse on Esc without passing the key press on to the game.
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _mouse_was_captured and not captured and state == State.PLAYING and pause_on_focus_loss:
		_set_paused(true)
	_mouse_was_captured = captured


func _physics_process(delta: float) -> void:
	if state == State.PLAYING:
		time += delta
		hud.set_time(time)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_restart()
	elif event.is_action_pressed("pause") and state != State.WON:
		# In a browser Esc may not capture the mouse again, so there it only pauses.
		_set_paused(state == State.PLAYING or OS.has_feature("web"))
	elif event is InputEventMouseButton and event.pressed and state == State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() \
			and pause_on_focus_loss and state == State.PLAYING:
		_set_paused(true)


func _set_paused(paused: bool) -> void:
	state = State.PAUSED if paused else State.PLAYING
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		hud.show_pause()
	else:
		hud.hide_overlay()
		player.camera.stop_orbiting()


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _set_spawn(at: Vector3) -> void:
	_spawn = at
	player.fall_limit = at.y - FALL_DEPTH


func _on_coin_collected() -> void:
	coins += 1
	hud.set_coins(coins, total_coins)
	# Coins picked up in quick succession climb in pitch.
	_streak = _streak + 1 if time - _last_coin_time < COIN_STREAK_TIME else 0
	_last_coin_time = time
	Sfx.play("coin", 1.0 + mini(_streak, 8) * 0.06)


func _on_checkpoint_reached(respawn_position: Vector3) -> void:
	_set_spawn(respawn_position)
	hud.toast("已到达存档点", 1.8)


func _on_player_fell() -> void:
	if _respawning or state == State.WON:
		return
	_respawning = true
	falls += 1
	Sfx.play("fall")
	await hud.fade(1.0)
	player.respawn(_spawn)
	await hud.fade(0.0)
	_respawning = false


func _on_goal_reached() -> void:
	if state == State.WON:
		return
	state = State.WON
	player.celebrate()
	Sfx.play("win")
	Fx.confetti(self, player.global_position + Vector3.UP * 1.5)
	await get_tree().create_timer(1.8).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_result(stars(), coins, total_coins, time, falls)


func stars() -> int:
	if coins == total_coins:
		return 3
	return 2 if coins >= total_coins * TWO_STAR_SHARE else 1
