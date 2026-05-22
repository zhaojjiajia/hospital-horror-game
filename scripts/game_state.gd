extends Node

signal key_collected
signal chase_started
signal game_won
signal player_died

var has_exit_key := false
var chase_active := false
var won := false
var deaths := 0
var player: Node3D
var enemy: Node3D
var ui: CanvasLayer
var audio: Node
var horror_lights: Array[Light3D] = []
var key_spawn_position := Vector3.ZERO
var triggered_scares := {}

func register_player(node: Node3D) -> void:
	player = node
	if player.has_signal("died") and not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)

func register_enemy(node: Node3D) -> void:
	enemy = node
	if enemy.has_method("set_active"):
		enemy.set_active(false)

func register_ui(node: CanvasLayer) -> void:
	ui = node
	update_objective()

func _ready() -> void:
	audio = get_tree().get_first_node_in_group("audio")

func register_key_position(position: Vector3) -> void:
	key_spawn_position = position

func register_horror_light(light: Light3D) -> void:
	horror_lights.append(light)

func collect_key() -> void:
	if has_exit_key:
		return
	has_exit_key = true
	key_collected.emit()
	play_audio("play_key")
	show_message("钥匙入手。远处有什么东西醒了。", 3.0)
	update_objective()
	start_chase()
	flicker_lights(2.2)

func start_chase() -> void:
	if chase_active:
		return
	chase_active = true
	if enemy and enemy.has_method("set_active"):
		enemy.set_active(true)
		if enemy.has_method("teleport_to"):
			enemy.teleport_to(Vector3(0, 0.05, -21))
		if enemy.has_method("force_chase") and player:
			enemy.force_chase(player.global_position)
	play_audio("start_heartbeat")
	chase_started.emit()

func try_finish_game() -> bool:
	if not has_exit_key:
		show_message("旧锁没有动。钥匙应该还在楼里。", 2.4)
		return false
	if won:
		return true
	won = true
	if enemy and enemy.has_method("set_active"):
		enemy.set_active(false)
	play_audio("stop_heartbeat")
	show_message("你冲出了这栋楼。门在身后重重合上。", 5.0)
	update_objective()
	game_won.emit()
	return true

func reset_after_death() -> void:
	deaths += 1
	chase_active = false
	if enemy and enemy.has_method("reset"):
		enemy.reset()
	if enemy and enemy.has_method("set_active"):
		enemy.set_active(false)
	play_audio("stop_heartbeat")
	show_message("你惊醒在入口处。它还在楼里。", 3.0)
	update_objective()

func trigger_scare(trigger_id: String, message: String) -> void:
	if triggered_scares.has(trigger_id):
		return
	triggered_scares[trigger_id] = true
	show_message(message, 2.8)
	play_audio("play_scare")
	flicker_lights(0.8)

func report_noise(position: Vector3, strength: float) -> void:
	if enemy and enemy.has_method("hear_noise"):
		enemy.hear_noise(position, strength)

func update_objective() -> void:
	if not ui or not ui.has_method("set_objective"):
		return
	if won:
		ui.set_objective("已逃离")
	elif has_exit_key:
		ui.set_objective("逃到走廊尽头的出口")
	else:
		ui.set_objective("找到出口钥匙")

func flicker_lights(duration := 1.5) -> void:
	var end_time := Time.get_ticks_msec() + int(duration * 1000.0)
	while Time.get_ticks_msec() < end_time:
		for light in horror_lights:
			if is_instance_valid(light):
				light.visible = not light.visible
		await get_tree().create_timer(0.12).timeout
	for light in horror_lights:
		if is_instance_valid(light):
			light.visible = true

func show_message(text: String, duration := 2.4) -> void:
	if ui and ui.has_method("show_message"):
		ui.show_message(text, duration)

func play_audio(method_name: String) -> void:
	if audio == null:
		audio = get_tree().get_first_node_in_group("audio")
	if audio and audio.has_method(method_name):
		audio.call(method_name)

func _on_player_died() -> void:
	player_died.emit()
	reset_after_death()
