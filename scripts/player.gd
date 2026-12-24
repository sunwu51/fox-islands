class_name Player
extends CharacterBody3D
## Third-person platformer movement. Tune the feel with the constants below.

signal fell

const SPEED := 7.0
const GROUND_ACCEL := 55.0
const AIR_ACCEL := 28.0
const JUMP_SPEED := 10.2
const RISE_GRAVITY := 22.0
const FALL_GRAVITY := 34.0
const MAX_FALL_SPEED := 28.0
## Jumping still works this long after walking off an edge.
const COYOTE_TIME := 0.12
## A jump pressed this long before landing still counts.
const JUMP_BUFFER := 0.12

var controls_enabled := true
var fall_limit := -14.0

var _coyote := 0.0
var _buffer := 0.0
var _can_cut_jump := false
var _grounded := true

@onready var camera: CameraRig = $CameraRig
@onready var visual: FoxVisual = $Model


func _ready() -> void:
	visual.stepped.connect(_on_stepped)


func _physics_process(delta: float) -> void:
	_update_vertical(delta)
	_update_horizontal(delta)
	var impact := -velocity.y
	move_and_slide()

	if is_on_floor() and not _grounded:
		_land(impact)
	_grounded = is_on_floor()

	var flat_speed := Vector2(velocity.x, velocity.z).length()
	visual.animate(delta, clampf(flat_speed / SPEED, 0.0, 1.0), velocity.y, _grounded)
	if global_position.y < fall_limit:
		fell.emit()


func bounce(speed: float) -> void:
	velocity.y = speed
	_can_cut_jump = false
	_coyote = 0.0
	visual.squash(0.35)
	Sfx.play("bounce")


func respawn(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	camera.snap()


func celebrate() -> void:
	controls_enabled = false
	visual.cheering = true
	camera.orbiting = true


func _update_vertical(delta: float) -> void:
	var on_floor := is_on_floor()
	_coyote = COYOTE_TIME if on_floor else _coyote - delta
	_buffer -= delta
	if controls_enabled and Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER

	if not on_floor:
		var gravity := RISE_GRAVITY if velocity.y > 0.0 else FALL_GRAVITY
		velocity.y = maxf(velocity.y - gravity * delta, -MAX_FALL_SPEED)

	if _buffer > 0.0 and _coyote > 0.0 and velocity.y < JUMP_SPEED:
		velocity.y = JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		_can_cut_jump = true
		visual.squash(0.22)
		Sfx.play("jump", randf_range(0.95, 1.05))
	elif _can_cut_jump and velocity.y > 0.0 and not Input.is_action_pressed("jump"):
		# Releasing the button early gives a shorter hop.
		velocity.y *= 0.5
		_can_cut_jump = false


func _update_horizontal(delta: float) -> void:
	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera.yaw)
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * SPEED, accel * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if direction.length() > 0.1:
		visual.face(direction, delta)


func _land(impact: float) -> void:
	if impact < 3.0:
		return
	visual.squash(-clampf(impact / 60.0, 0.08, 0.3))
	Sfx.play("land", randf_range(0.9, 1.1))
	Fx.burst(get_parent(), global_position, Color(0.95, 0.92, 0.82), 8, 2.2, 0.11, 0.4, 0.0, 80.0)


func _on_stepped() -> void:
	Sfx.play("step", randf_range(0.85, 1.15))
	Fx.burst(get_parent(), global_position, Color(0.95, 0.92, 0.82), 2, 0.9, 0.09, 0.35, 0.5, 60.0)
