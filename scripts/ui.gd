extends CanvasLayer

var prompt_label: Label
var message_label: Label
var objective_label: Label
var message_timer: Timer

func _ready() -> void:
	add_to_group("ui")
	objective_label = Label.new()
	objective_label.anchor_left = 0.02
	objective_label.anchor_right = 0.48
	objective_label.anchor_top = 0.04
	objective_label.anchor_bottom = 0.04
	objective_label.offset_left = 0
	objective_label.offset_right = 0
	objective_label.offset_top = 0
	objective_label.offset_bottom = 34
	objective_label.add_theme_font_size_override("font_size", 22)
	add_child(objective_label)

	prompt_label = Label.new()
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 0.72
	prompt_label.anchor_bottom = 0.72
	prompt_label.offset_left = -180
	prompt_label.offset_right = 180
	prompt_label.offset_top = -20
	prompt_label.offset_bottom = 20
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 20)
	add_child(prompt_label)

	message_label = Label.new()
	message_label.anchor_left = 0.5
	message_label.anchor_right = 0.5
	message_label.anchor_top = 0.18
	message_label.anchor_bottom = 0.18
	message_label.offset_left = -320
	message_label.offset_right = 320
	message_label.offset_top = -30
	message_label.offset_bottom = 30
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 24)
	add_child(message_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -8
	crosshair.offset_right = 8
	crosshair.offset_top = -12
	crosshair.offset_bottom = 12
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.add_theme_font_size_override("font_size", 22)
	add_child(crosshair)

	message_timer = Timer.new()
	message_timer.one_shot = true
	message_timer.timeout.connect(func(): message_label.text = "")
	add_child(message_timer)

	show_message("WASD 移动，Shift 奔跑，Ctrl 蹲下，F 手电筒，E 交互。找到钥匙后逃出去。", 5.0)

func set_objective(text: String) -> void:
	objective_label.text = "目标：%s" % text

func set_prompt(text: String) -> void:
	prompt_label.text = text

func show_message(text: String, duration := 2.4) -> void:
	message_label.text = text
	message_timer.start(duration)
