extends SceneTree

var shots := [
	{
		"name": "entry_corridor",
		"position": Vector3(0, 1.65, 7.0),
		"target": Vector3(0, 1.4, -7.0),
	},
	{
		"name": "storage_room",
		"position": Vector3(-5.2, 1.55, -4.0),
		"target": Vector3(-9.2, 1.2, -5.2),
	},
	{
		"name": "ward_room",
		"position": Vector3(5.4, 1.55, -14.0),
		"target": Vector3(9.0, 1.2, -14.2),
	},
	{
		"name": "exit_corridor",
		"position": Vector3(0, 1.65, -16.0),
		"target": Vector3(0, 1.3, -25.5),
	},
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main := main_scene.instantiate()
	root.add_child(main)

	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 82.0
	camera.near = 0.05
	camera.far = 80.0
	root.add_child(camera)

	await process_frame
	await physics_frame
	await physics_frame

	for shot in shots:
		camera.global_position = shot.position
		camera.look_at(shot.target, Vector3.UP)
		camera.make_current()
		await process_frame
		await process_frame
		await process_frame
		var image := root.get_texture().get_image()
		var path := "/private/tmp/godot_%s.png" % shot.name
		image.save_png(path)
		print("CAPTURED=", path, " camera=", camera.global_position, " size=", image.get_size())

	quit()
