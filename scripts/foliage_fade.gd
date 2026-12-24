extends Node3D
## Dithers trees away when the camera gets close, so they never block the view.

const FADE_START := 5.0
const FADE_END := 2.5
const TREES: Array[String] = ["tree.glb", "pine.glb"]


func _ready() -> void:
	for prop in get_children():
		if prop.scene_file_path.get_file() in TREES:
			for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
				_fade(mesh)


func _fade(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var material: BaseMaterial3D = mesh.mesh.surface_get_material(surface)
		material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		material.distance_fade_min_distance = FADE_END
		material.distance_fade_max_distance = FADE_START
