extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()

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
	# Bunker floor and four concrete walls form the first safe room.
	_make_box("Bunker Floor", Vector3(0, 0, 0), Vector3(18, 0.35, 18), Color(0.32, 0.34, 0.35))
	_make_box("Back Wall", Vector3(0, 2, -9), Vector3(18, 4, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Left Wall", Vector3(-9, 2, 0), Vector3(0.5, 4, 18), Color(0.24, 0.27, 0.29))
	_make_box("Right Wall", Vector3(9, 2, 0), Vector3(0.5, 4, 18), Color(0.24, 0.27, 0.29))
	_make_box("Ceiling", Vector3(0, 4.2, 0), Vector3(18, 0.4, 18), Color(0.19, 0.21, 0.22))
	_make_box("Front Left", Vector3(-6.2, 2, 9), Vector3(5.6, 4, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Front Right", Vector3(6.2, 2, 9), Vector3(5.6, 4, 0.5), Color(0.24, 0.27, 0.29))
	# Simple ruined structures outside make the wasteland readable at a distance.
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
	var label := Label.new()
	label.text = "WASTELAND SURVIVAL  |  BUNKER SAFE ZONE"
	label.position = Vector2(18, 16)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.86, 0.83, 0.72))
	layer.add_child(label)
	var hint := Label.new()
	hint.text = "Explore the wasteland. Your bunker is your safe zone."
	hint.position = Vector2(18, 46)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.72))
	layer.add_child(hint)
