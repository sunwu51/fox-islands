class_name Fx
extends RefCounted
## One-shot particle bursts that clean up after themselves.


static func burst(parent: Node, at: Vector3, color: Color, amount: int, speed: float, size: float,
		lifetime: float, gravity: float, spread: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))

	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.gravity = Vector3(0.0, -gravity, 0.0)
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.angular_velocity_max = 360.0
	particles.particle_flag_rotate_y = true
	particles.scale_amount_min = 0.6
	particles.scale_amount_curve = shrink
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.global_position = at
	particles.reset_physics_interpolation()
	particles.emitting = true


static func confetti(parent: Node, at: Vector3) -> void:
	for color: Color in [Color("ffb81c"), Color("e2483d"), Color("2f8fd8"), Color("66bc58"), Color("ff8fb1")]:
		burst(parent, at, color, 24, 9.0, 0.14, 2.2, 6.0, 40.0)
