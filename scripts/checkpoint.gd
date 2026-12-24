class_name Checkpoint
extends Area3D
## The player respawns here after touching it once.

signal reached(respawn_position: Vector3)

var _active := false
var _time := 0.0

@onready var _flag: MeshInstance3D = $Model/checkpoint_flag


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_flag.rotation.y = sin(_time * 2.2) * 0.2


func _on_body_entered(_body: Node3D) -> void:
	if _active:
		return
	_active = true
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ee7a2b")
	material.roughness = 0.85
	_flag.material_override = material
	_flag.scale = Vector3(0.2, 1.0, 1.0)
	create_tween().tween_property(_flag, "scale", Vector3.ONE, 0.6) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.burst(get_parent(), global_position + Vector3.UP * 1.7, Color("ee7a2b"), 14, 4.0, 0.1, 0.7, 6.0, 180.0)
	Sfx.play("checkpoint")
	reached.emit(global_position + global_basis.z * 1.0 + Vector3.UP * 0.2)
