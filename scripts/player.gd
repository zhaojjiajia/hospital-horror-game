extends CharacterBody3D

signal died

@export var mouse_sensitivity := 0.0024
@export var walk_speed := 4.0
@export var sprint_speed := 6.6
@export var crouch_speed := 2.3
@export var jump_velocity := 4.2

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var pitch := 0.0
var inventory := {}
var ui: CanvasLayer
var spawn_position := Vector3.ZERO
var game_state: Node
var audio: Node
var footstep_timer := 0.0
var hidden := false
var hidden_spot: Node

func _ready() -> void:
	ensure_input_actions()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	spawn_position = global_position
	ui = get_tree().get_first_node_in_group("ui")
	game_state = get_tree().root.find_child("GameState", true, false)
	audio = get_tree().get_first_node_in_group("audio")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-82), deg_to_rad(82))
		head.rotation.x = pitch

	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if event is InputEventMouseButton and event.pressed:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event.is_action_pressed("toggle_flashlight"):
		flashlight.visible = not flashlight.visible
		play_audio("play_flashlight")
	if event.is_action_pressed("interact"):
		try_interact()

func _physics_process(delta: float) -> void:
	if global_position.y < -5.0:
		global_position = spawn_position
		velocity = Vector3.ZERO
		show_message("你退回了楼内。", 1.6)
	handle_movement(delta)
	update_interaction_prompt()

func handle_movement(delta: float) -> void:
	if hidden:
		velocity = Vector3.ZERO
		head.position.y = lerp(head.position.y, 1.25, delta * 12.0)
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor() and not Input.is_action_pressed("crouch"):
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := walk_speed
	if Input.is_action_pressed("sprint") and input_dir.y < 0.0:
		speed = sprint_speed
	if Input.is_action_pressed("crouch"):
		speed = crouch_speed
		head.position.y = lerp(head.position.y, 1.1, delta * 12.0)
	else:
		head.position.y = lerp(head.position.y, 1.55, delta * 12.0)

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	handle_footsteps(delta, input_dir.length() > 0.05, speed)

func handle_footsteps(delta: float, is_moving: bool, speed: float) -> void:
	if not is_on_floor() or not is_moving:
		footstep_timer = 0.0
		return
	footstep_timer -= delta
	if footstep_timer <= 0.0:
		play_audio("play_footstep")
		report_noise(1.0 if speed > walk_speed else 0.45)
		footstep_timer = 0.31 if speed > walk_speed else 0.48

func try_interact() -> void:
	if hidden:
		if hidden_spot and hidden_spot.has_method("leave"):
			hidden_spot.leave(self)
		return
	var interactable := current_interactable()
	if interactable and interactable.has_method("interact"):
		interactable.interact(self)

func update_interaction_prompt() -> void:
	if ui == null:
		return
	if hidden:
		ui.set_prompt("E 离开躲藏点")
		return
	var interactable := current_interactable()
	if interactable and interactable.has_method("get_prompt"):
		ui.set_prompt(interactable.get_prompt(self))
	else:
		ui.set_prompt("")

func current_interactable() -> Node:
	if not interact_ray.is_colliding():
		return null
	var collider := interact_ray.get_collider()
	if collider == null:
		return null
	if collider.has_method("interact"):
		return collider
	if collider.has_meta("interactable"):
		return collider.get_meta("interactable")
	var parent: Node = collider.get_parent()
	if parent and parent.has_method("interact"):
		return parent
	return null

func add_item(item_id: String) -> void:
	inventory[item_id] = true

func has_item(item_id: String) -> bool:
	return inventory.has(item_id)

func show_message(text: String, duration := 2.4) -> void:
	if ui:
		ui.show_message(text, duration)

func play_audio(method_name: String) -> void:
	if audio == null:
		audio = get_tree().get_first_node_in_group("audio")
	if audio and audio.has_method(method_name):
		audio.call(method_name)

func report_noise(strength: float) -> void:
	if game_state == null:
		game_state = get_tree().root.find_child("GameState", true, false)
	if game_state and game_state.has_method("report_noise"):
		game_state.report_noise(global_position, strength)

func get_eye_position() -> Vector3:
	return camera.global_position

func enter_hide_spot(spot: Node, hide_position: Vector3) -> void:
	hidden = true
	hidden_spot = spot
	global_position = hide_position
	velocity = Vector3.ZERO
	show_message("你躲了起来。保持安静。", 2.0)

func exit_hide_spot(exit_position: Vector3) -> void:
	hidden = false
	hidden_spot = null
	global_position = exit_position
	velocity = Vector3.ZERO
	show_message("你离开了躲藏点。", 1.6)

func is_hidden_from_enemy() -> bool:
	return hidden

func kill() -> void:
	if hidden and hidden_spot and hidden_spot.has_method("clear_occupant"):
		hidden_spot.clear_occupant(self)
	hidden = false
	hidden_spot = null
	show_message("你被黑影追上了。", 2.0)
	died.emit()
	global_position = spawn_position
	velocity = Vector3.ZERO

func ensure_input_actions() -> void:
	add_key_action("move_forward", KEY_W)
	add_key_action("move_back", KEY_S)
	add_key_action("move_left", KEY_A)
	add_key_action("move_right", KEY_D)
	add_key_action("sprint", KEY_SHIFT)
	add_key_action("crouch", KEY_CTRL)
	add_key_action("jump", KEY_SPACE)
	add_key_action("interact", KEY_E)
	add_key_action("toggle_flashlight", KEY_F)

func add_key_action(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var has_key := false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			has_key = true
			break
	if not has_key:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)
