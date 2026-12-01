extends AudioStreamPlayer

var rustle: AudioStreamWAV
var gravel: AudioStreamWAV
var tap: AudioStreamWAV
var soil: AudioStreamWAV

func _ready() -> void:
	max_polyphony = 2
	soil = _sample(0.12, 0.84, 85.0)
	rustle = _sample(0.13, 0.73, 110.0)
	gravel = _sample(0.075, 0.54, 190.0)
	tap = _sample(0.09, 0.08, 620.0)

func step(on_grass: bool) -> void:
	stream = rustle if on_grass else gravel
	volume_db = -20.0 if on_grass else -23.0
	pitch_scale = randf_range(0.86, 1.15)
	play()

func click() -> void:
	stream = tap
	volume_db = -20.0
	pitch_scale = 1.0
	play()

func _sample(duration: float, noise_mix: float, tone: float) -> AudioStreamWAV:
	const RATE := 22050
	var frames := roundi(duration * RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var smooth_noise := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	for i in range(frames):
		var time := float(i) / RATE
		var decay := 1.0 - time / duration
		var envelope := minf(1.0, time * 250.0) * decay * decay
		smooth_noise = lerpf(smooth_noise, rng.randf_range(-1.0, 1.0), 0.47)
		var signal_value := sin(time * TAU * tone * (1.0 + decay * 0.13)) * (1.0 - noise_mix)
		signal_value += smooth_noise * noise_mix
		data.encode_s16(i * 2, roundi(signal_value * envelope * 15400.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav

func soil_step() -> void:
	stream = soil
	volume_db = -18.0
	pitch_scale = randf_range(0.82, 1.08)
	play()
