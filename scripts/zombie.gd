extends CharacterBody3D

var target: Node3D
var health: float = 70.0
var move_speed: float = 1.45
var attack_timer: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = 0.95
	add_child(collider)
	var sickly := StandardMaterial3D.new()
	sickly.albedo_color = Color(0.32, 0.39, 0.27)
	sickly.roughness = 1.0
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color(0.19, 0.22, 0.18)
	shirt.roughness = 1.0
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.38
	torso_mesh.height = 1.15
	torso.mesh = torso_mesh
	torso.material_override = shirt
	torso.position.y = 1.05
	add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head.mesh = head_mesh
	head.material_override = sickly
	head.position.y = 1.78
	add_child(head)
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.12
		arm_mesh.height = 0.72
		arm.mesh = arm_mesh
		arm.material_override = sickly
		arm.position = Vector3(side * 0.48, 1.05, -0.08)
		arm.rotation.z = deg_to_rad(side * -18.0)
		add_child(arm)

func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if is_instance_valid(target):
		var offset := target.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > 1.35:
			var direction := offset.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(global_position + direction, Vector3.UP)
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)
			if attack_timer <= 0.0 and target.has_method("take_damage"):
				target.take_damage(7.0)
				attack_timer = 1.4
	move_and_slide()

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		queue_free()
