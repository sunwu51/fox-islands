class_name Goal
extends Area3D

signal reached

var _time := 0.0
var _done := false

@onready var _flag: Node3D = $Model/goal_flag


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_flag.rotation.y = sin(_time * 1.8) * 0.22


func _on_body_entered(_body: Node3D) -> void:
	if _done:
		return
	_done = true
	reached.emit()
