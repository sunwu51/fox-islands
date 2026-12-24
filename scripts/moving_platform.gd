class_name MovingPlatform
extends AnimatableBody3D
## Glides back and forth between its placed position and position + travel.

@export var travel := Vector3(-7.5, 0.0, 0.0)
@export var move_time := 3.0
@export var wait_time := 1.2

var _time := 0.0

@onready var _origin := position


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, 2.0 * (move_time + wait_time))
	var progress := 0.0
	if _time < wait_time:
		progress = 0.0
	elif _time < wait_time + move_time:
		progress = smoothstep(0.0, 1.0, (_time - wait_time) / move_time)
	elif _time < 2.0 * wait_time + move_time:
		progress = 1.0
	else:
		progress = 1.0 - smoothstep(0.0, 1.0, (_time - 2.0 * wait_time - move_time) / move_time)
	position = _origin + travel * progress
