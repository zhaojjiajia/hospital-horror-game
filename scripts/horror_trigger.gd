extends Area3D

@export var trigger_id := ""
@export var message := "走廊深处传来一声闷响。"
@export var one_shot := true

var triggered := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if triggered and one_shot:
		return
	if not body.is_in_group("player"):
		return
	triggered = true
	var game_state := get_tree().root.find_child("GameState", true, false)
	if game_state and game_state.has_method("trigger_scare"):
		game_state.trigger_scare(trigger_id, message)
