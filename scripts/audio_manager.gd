extends Node

const MIX_RATE := 22050

var footstep_streams: Array[AudioStreamWAV] = []
var door_stream: AudioStreamWAV
var key_stream: AudioStreamWAV
var flashlight_stream: AudioStreamWAV
var scare_stream: AudioStreamWAV
var heartbeat_stream: AudioStreamWAV
var heartbeat_player: AudioStreamPlayer

func _ready() -> void:
	add_to_group("audio")
	footstep_streams = [
		make_noise_hit(0.09, 0.18, 110.0),
		make_noise_hit(0.11, 0.16, 90.0),
	]
	door_stream = make_noise_hit(0.36, 0.28, 55.0)
	key_stream = make_tone(1180.0, 0.18, 0.25)
	flashlight_stream = make_tone(520.0, 0.06, 0.18)
	scare_stream = make_tone(38.0, 0.75, 0.45, 0.22)
	heartbeat_stream = make_heartbeat()

	heartbeat_player = AudioStreamPlayer.new()
	heartbeat_player.stream = heartbeat_stream
	heartbeat_player.volume_db = -13.0
	heartbeat_player.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	add_child(heartbeat_player)

func play_footstep() -> void:
	if footstep_streams.is_empty():
		return
	play_2d(footstep_streams.pick_random(), -16.0, randf_range(0.86, 1.08))

func play_door() -> void:
	play_2d(door_stream, -9.0, randf_range(0.86, 1.0))

func play_key() -> void:
	play_2d(key_stream, -8.0, 1.0)

func play_flashlight() -> void:
	play_2d(flashlight_stream, -12.0, 1.0)

func play_scare() -> void:
	play_2d(scare_stream, -3.0, 1.0)

func start_heartbeat() -> void:
	if not heartbeat_player.playing:
		heartbeat_player.play()

func stop_heartbeat() -> void:
	heartbeat_player.stop()

func play_2d(stream: AudioStreamWAV, volume_db := 0.0, pitch_scale := 1.0) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()

func make_tone(freq: float, duration: float, volume := 0.25, noise := 0.0) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var samples := int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	for i in range(samples):
		var t := float(i) / float(MIX_RATE)
		var envelope := 1.0 - (float(i) / float(samples))
		var sample := sin(TAU * freq * t) * volume * envelope
		if noise > 0.0:
			sample += rng.randf_range(-noise, noise) * envelope
		append_sample(bytes, sample)
	return make_wav(bytes)

func make_noise_hit(duration: float, volume := 0.2, low_freq := 80.0) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var samples := int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	for i in range(samples):
		var t := float(i) / float(MIX_RATE)
		var envelope := pow(1.0 - (float(i) / float(samples)), 2.2)
		var thud := sin(TAU * low_freq * t) * 0.45
		var grit := rng.randf_range(-1.0, 1.0) * 0.55
		append_sample(bytes, (thud + grit) * volume * envelope)
	return make_wav(bytes)

func make_heartbeat() -> AudioStreamWAV:
	var duration := 1.25
	var samples := int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	for i in range(samples):
		var t := float(i) / float(MIX_RATE)
		var beat_a := pulse(t, 0.08, 0.055)
		var beat_b := pulse(t, 0.28, 0.075) * 0.78
		var sample := sin(TAU * 54.0 * t) * (beat_a + beat_b) * 0.45
		append_sample(bytes, sample)
	return make_wav(bytes)

func pulse(t: float, center: float, width: float) -> float:
	var distance: float = abs(t - center)
	if distance > width:
		return 0.0
	return pow(1.0 - distance / width, 2.0)

func append_sample(bytes: PackedByteArray, sample: float) -> void:
	var value: int = int(clamp(sample, -1.0, 1.0) * 32767.0)
	if value < 0:
		value += 65536
	bytes.append(value & 0xff)
	bytes.append((value >> 8) & 0xff)

func make_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
