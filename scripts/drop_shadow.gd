extends MeshInstance3D
## A soft blob that shows where the airborne player will land.
## A plain mesh rather than a Decal, because the web renderer has no decals.

const REACH := 14.0
const FULL_STRENGTH_HEIGHT := 0.6
const MAX_ALPHA := 0.5

@onready var _player: Node3D = get_parent()
@onready var _material: StandardMaterial3D = material_override


func _physics_process(_delta: float) -> void:
	var from := _player.global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * REACH, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	visible = not hit.is_empty()
	if visible:
		global_position = hit.position + Vector3.UP * 0.03
		var height: float = _player.global_position.y - hit.position.y
		_material.albedo_color.a = MAX_ALPHA * clampf(height / FULL_STRENGTH_HEIGHT, 0.0, 1.0)
