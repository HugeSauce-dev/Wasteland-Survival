extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ZOMBIE_SCRIPT = preload("res://scripts/zombie.gd")
var status_label: Label
var inventory_label: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()
	_build_loot()
	_build_zombies()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.18, 0.25)
	sky_mat.sky_horizon_color = Color(0.55, 0.48, 0.37)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	_make_box("Wasteland Ground", Vector3(0, -0.6, 0), Vector3(180, 1, 180), Color(0.27, 0.25, 0.19))
	_make_box("Bunker Floor", Vector3(0, 0, 0), Vector3(18, 0.35, 18), Color(0.32, 0.34, 0.35))
	_make_box("Back Wall", Vector3(0, 2, -9), Vector3(18, 4, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Left Wall", Vector3(-9, 2, 0), Vector3(0.5, 4, 18), Color(0.24, 0.27, 0.29))
	_make_box("Right Wall", Vector3(9, 2, 0), Vector3(0.5, 4, 18), Color(0.24, 0.27, 0.29))
	_make_box("Ceiling", Vector3(0, 4.2, 0), Vector3(18, 0.4, 18), Color(0.19, 0.21, 0.22))
	_make_box("Front Left", Vector3(-6.2, 2, 9), Vector3(5.6, 4, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Front Right", Vector3(6.2, 2, 9), Vector3(5.6, 4, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Ruined Building A", Vector3(24, 3, -18), Vector3(12, 6, 10), Color(0.34, 0.29, 0.23))
	_make_box("Ruined Building B", Vector3(-28, 2, -30), Vector3(15, 4, 12), Color(0.31, 0.30, 0.27))
	_make_box("Concrete Debris", Vector3(18, 0.7, 22), Vector3(5, 1.4, 3), Color(0.38, 0.36, 0.31))

func _make_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1.2, 4)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var title := Label.new()
	title.text = "WASTELAND SURVIVAL  |  BUNKER SAFE ZONE"
	title.position = Vector2(18, 12)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.9, 0.85, 0.72))
	layer.add_child(title)
	status_label = Label.new()
	status_label.position = Vector2(18, 42)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.8, 0.9, 0.78))
	layer.add_child(status_label)
	inventory_label = Label.new()
	inventory_label.position = Vector2(18, 70)
	inventory_label.add_theme_font_size_override("font_size", 16)
	inventory_label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.68))
	layer.add_child(inventory_label)
	var hint := Label.new()
	hint.text = "Find supplies. Keep hunger and thirst above zero."
	hint.position = Vector2(18, 100)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.72))
	layer.add_child(hint)
	update_survival_hud(100.0, 100.0, 100.0, 0, 0, 0, 12, 48)

func update_survival_hud(health: float, hunger: float, thirst: float, food: int, water: int, meds: int, ammo: int, reserve: int) -> void:
	if is_instance_valid(status_label):
		status_label.text = "HEALTH %d   HUNGER %d   THIRST %d" % [roundi(health), roundi(hunger), roundi(thirst)]
	if is_instance_valid(inventory_label):
		inventory_label.text = "PACK | Food: %d  Water: %d  Medkits: %d  Ammo: %d/%d" % [food, water, meds, ammo, reserve]

func _build_zombies() -> void:
	var player := get_node("Player")
	_spawn_zombie(Vector3(18, 0, 12), player)
	_spawn_zombie(Vector3(29, 0, -12), player)
	_spawn_zombie(Vector3(-22, 0, -18), player)

func _spawn_zombie(pos: Vector3, target: Node3D) -> void:
	var zombie := CharacterBody3D.new()
	zombie.name = "Wasteland Zombie"
	zombie.set_script(ZOMBIE_SCRIPT)
	zombie.position = pos
	zombie.set("target", target)
	add_child(zombie)

func _build_loot() -> void:
	_add_loot("Bottled Water", "water", Vector3(-3, 0.65, 1), Color(0.12, 0.48, 0.85))
	_add_loot("Canned Food", "food", Vector3(3, 0.65, -2), Color(0.68, 0.48, 0.18))
	_add_loot("Medical Kit", "med", Vector3(5, 0.65, 4), Color(0.72, 0.18, 0.16))
	_add_loot("Wasteland Water", "water", Vector3(20, 0.65, 18), Color(0.12, 0.48, 0.85))
	_add_loot("Wasteland Rations", "food", Vector3(25, 0.65, 15), Color(0.68, 0.48, 0.18))

func _add_loot(label: String, kind: String, pos: Vector3, tint: Color) -> void:
	var item := StaticBody3D.new()
	item.name = label
	item.position = pos
	item.add_to_group("loot")
	item.set_meta("loot_type", kind)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.55, 0.65, 0.55)
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.18
	material.roughness = 0.48
	mesh_instance.material_override = material
	item.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 0.7, 0.6)
	collision.shape = shape
	item.add_child(collision)
	add_child(item)
