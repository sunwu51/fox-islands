extends Node3D
## Drifts every child cloud along X and wraps it around.

@export var speed := 0.5
@export var half_width := 75.0


func _ready() -> void:
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	for cloud: Node3D in get_children():
		cloud.position.x += speed * delta
		if cloud.position.x > half_width:
			cloud.position.x -= half_width * 2.0
