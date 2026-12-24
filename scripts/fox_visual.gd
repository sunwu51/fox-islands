class_name FoxVisual
extends Node3D
## Animates the fox in code: running, jumping, squash and stretch, cheering.

signal stepped

var cheering := false

var _phase := 0.0
var _squash := 0.0
var _squash_speed := 0.0

@onready var _fox: Node3D = $Fox
@onready var _head: Node3D = $Fox/Head
@onready var _arm_l: Node3D = $Fox/ArmL
@onready var _arm_r: Node3D = $Fox/ArmR
@onready var _leg_l: Node3D = $Fox/LegL
@onready var _leg_r: Node3D = $Fox/LegR
@onready var _tail: Node3D = $Fox/Tail


## run is 0 to 1, the fraction of top speed.
func animate(delta: float, run: float, vertical_speed: float, grounded: bool) -> void:
	var previous_step := floori(_phase / PI)
	_phase += delta * lerpf(2.5, 17.0, run)
	if grounded and run > 0.5 and floori(_phase / PI) != previous_step:
		stepped.emit()

	var swing := sin(_phase) * run
	var leg_l := swing * 0.95
	var leg_r := -swing * 0.95
	var arm_swing := swing * 0.9
	var arm_spread := 0.1 + 0.15 * run
	var tail_pitch := sin(_phase * 2.0) * 0.12 * run
	if cheering:
		arm_spread = 2.6 + sin(_phase * 5.0) * 0.25
	elif not grounded:
		leg_l = 0.75
		leg_r = -0.55
		arm_swing = 0.0
		arm_spread = 1.1 if vertical_speed > 0.0 else 2.2
		tail_pitch = clampf(vertical_speed * 0.05, -0.6, 0.5)

	var blend := 1.0 - exp(-22.0 * delta)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, leg_l, blend)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, leg_r, blend)
	_arm_l.rotation = _arm_l.rotation.lerp(Vector3(-arm_swing, 0.0, -arm_spread), blend)
	_arm_r.rotation = _arm_r.rotation.lerp(Vector3(arm_swing, 0.0, arm_spread), blend)
	_tail.rotation.x = lerpf(_tail.rotation.x, tail_pitch, blend)
	_tail.rotation.y = sin(_phase * (1.0 if run < 0.1 else 0.5)) * 0.35
	_head.rotation.x = lerpf(_head.rotation.x, 0.1 * run + sin(_phase) * 0.03 * (1.0 - run), blend)
	_fox.rotation.x = lerpf(_fox.rotation.x, -0.14 * run if grounded else 0.0, blend)
	_fox.position.y = absf(sin(_phase)) * 0.07 * run if grounded else 0.0

	_squash_speed += (-_squash * 260.0 - _squash_speed * 20.0) * delta
	_squash += _squash_speed * delta
	scale = Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)


## Positive amounts stretch the fox upwards, negative ones flatten it.
func squash(amount: float) -> void:
	_squash = amount
	_squash_speed = 0.0


func face(direction: Vector3, delta: float) -> void:
	var angle := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, angle, 1.0 - exp(-16.0 * delta))
