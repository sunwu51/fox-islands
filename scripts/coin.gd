class_name Coin
extends Area3D

signal collected

var _time := 0.0
var _taken := false

@onready var _model: Node3D = $Model


func _ready() -> void:
	# Neighbouring coins bob slightly out of step.
	_time = (global_position.x + global_position.z) * 0.4
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.y = _time * (14.0 if _taken else 2.6)
	if not _taken:
		_model.position.y = sin(_time * 2.5) * 0.1


func _on_body_entered(_body: Node3D) -> void:
	if _taken:
		return
	_taken = true
	set_deferred("monitoring", false)
	collected.emit()
	Fx.burst(get_parent(), global_position, Color("ffda5c"), 10, 4.0, 0.1, 0.5, 6.0, 180.0)
	var tween := create_tween()
	tween.tween_property(_model, "position:y", 1.1, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.14)
	tween.tween_callback(queue_free)
