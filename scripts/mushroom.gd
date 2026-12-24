extends Area3D
## Launches the player upwards on contact.

@export var bounce_speed := 20.0

@onready var _cap: Node3D = $Model/mushroom_cap


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is not Player:
		return
	(body as Player).bounce(bounce_speed)
	_cap.scale = Vector3(1.25, 0.45, 1.25)
	create_tween().tween_property(_cap, "scale", Vector3.ONE, 0.7) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
