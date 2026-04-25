extends Node
## Lightweight audio manager. Uses procedurally generated beeps/chimes so the
## project doesn't depend on audio assets we don't ship.

const SAMPLE_RATE := 22050

enum Fx {
	PICKUP, DROP, WASH_TICK, WASH_DONE, BREAK, THROW, TRASH, SPARK,
	COMBO, FEVER, PHASE, PHONE_BUZZ, NEWS, ALARM, SCORE_UP, ERROR, CHIRP
}

var _players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)


func play(fx: Fx, pitch: float = 1.0, volume_db: float = -4.0) -> void:
	var stream: AudioStream = _cache.get(fx, null)
	if stream == null:
		stream = _build_stream(fx)
		_cache[fx] = stream
	var player := _get_free_player()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func _get_free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return _players[0]


func _build_stream(fx: Fx) -> AudioStreamWAV:
	var params := _params_for(fx)
	var duration: float = params.get("duration", 0.15)
	var f0: float = params.get("f0", 440.0)
	var f1: float = params.get("f1", f0)
	var waveform: int = params.get("wave", 0)  # 0 sine, 1 square, 2 noise, 3 saw
	var attack: float = params.get("attack", 0.002)
	var decay: float = params.get("decay", duration)
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var k := float(i) / n
		var freq: float = lerpf(f0, f1, k)
		var v := 0.0
		match waveform:
			0:
				v = sin(TAU * freq * t)
			1:
				v = sign(sin(TAU * freq * t))
			2:
				v = randf() * 2.0 - 1.0
			3:
				v = 2.0 * fposmod(freq * t, 1.0) - 1.0
			_:
				v = sin(TAU * freq * t)
		var env := 1.0
		if t < attack:
			env = t / maxf(attack, 0.001)
		else:
			env = clampf(1.0 - (t - attack) / maxf(decay - attack, 0.001), 0.0, 1.0)
		var sample := int(clampf(v * env * 0.6, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xff
		data[i * 2 + 1] = (sample >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _params_for(fx: Fx) -> Dictionary:
	match fx:
		Fx.PICKUP:    return {"duration": 0.06, "f0": 660.0, "f1": 880.0, "wave": 0}
		Fx.DROP:      return {"duration": 0.08, "f0": 420.0, "f1": 300.0, "wave": 0}
		Fx.WASH_TICK: return {"duration": 0.04, "f0": 180.0, "f1": 150.0, "wave": 2, "decay": 0.04}
		Fx.WASH_DONE: return {"duration": 0.25, "f0": 880.0, "f1": 1320.0, "wave": 0}
		Fx.BREAK:     return {"duration": 0.25, "f0": 1800.0, "f1": 200.0, "wave": 2}
		Fx.THROW:     return {"duration": 0.1, "f0": 300.0, "f1": 900.0, "wave": 3}
		Fx.TRASH:     return {"duration": 0.15, "f0": 220.0, "f1": 110.0, "wave": 3}
		Fx.SPARK:     return {"duration": 0.08, "f0": 2200.0, "f1": 1600.0, "wave": 2}
		Fx.COMBO:     return {"duration": 0.2, "f0": 660.0, "f1": 990.0, "wave": 0}
		Fx.FEVER:     return {"duration": 0.5, "f0": 440.0, "f1": 1760.0, "wave": 0}
		Fx.PHASE:     return {"duration": 0.5, "f0": 220.0, "f1": 880.0, "wave": 0}
		Fx.PHONE_BUZZ: return {"duration": 0.35, "f0": 90.0, "f1": 60.0, "wave": 1}
		Fx.NEWS:      return {"duration": 0.6, "f0": 880.0, "f1": 1320.0, "wave": 0}
		Fx.ALARM:     return {"duration": 0.4, "f0": 800.0, "f1": 1100.0, "wave": 1}
		Fx.SCORE_UP:  return {"duration": 0.12, "f0": 1320.0, "f1": 1760.0, "wave": 0}
		Fx.ERROR:     return {"duration": 0.18, "f0": 220.0, "f1": 110.0, "wave": 1}
		Fx.CHIRP:     return {"duration": 0.08, "f0": 1100.0, "f1": 1600.0, "wave": 0}
	return {"duration": 0.1, "f0": 440.0}
