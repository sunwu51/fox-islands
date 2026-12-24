class_name CameraRig
extends Node3D
## Orbits the player with the mouse or the right stick. Keeps running while the
## game is paused so the title screen can circle the island.

const EYE_HEIGHT := 1.3
const MIN_PITCH := -1.25
const MAX_PITCH := 0.35

@export var mouse_sensitivity := 0.0025
@export var stick_speed := 2.8

var yaw := 0.0
var pitch := -0.32
var orbiting := false

@onready var _target: Node3D = get_parent()
@onready var _height := _target.global_position.y + EYE_HEIGHT


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.screen_relative.x * mouse_sensitivity
		pitch -= event.screen_relative.y * mouse_sensitivity


func _process(delta: float) -> void:
	var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	yaw -= stick.x * stick_speed * delta
	pitch -= stick.y * stick_speed * delta
	if orbiting:
		yaw += 0.5 * delta
	pitch = clampf(pitch, MIN_PITCH, MAX_PITCH)

	# Height follows more slowly so small jumps do not shake the view.
	var focus := _target.get_global_transform_interpolated().origin + Vector3.UP * EYE_HEIGHT
	_height = lerpf(_height, focus.y, 1.0 - exp(-9.0 * delta))
	global_position = Vector3(focus.x, _height, focus.z)
	global_rotation = Vector3(pitch, yaw, 0.0)


func stop_orbiting() -> void:
	if orbiting:
		orbiting = false
		yaw = 0.0


func snap() -> void:
	_height = _target.global_position.y + EYE_HEIGHT
