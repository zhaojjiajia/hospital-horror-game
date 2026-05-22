extends OmniLight3D

@export var base_energy := 0.8
@export var flicker_strength := 0.7

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()

func _process(delta: float) -> void:
	if rng.randf() < delta * 8.0:
		light_energy = max(0.05, base_energy + rng.randf_range(-flicker_strength, flicker_strength))
