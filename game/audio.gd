extends Node

var music := AudioStreamPlayer.new()
var fx := {}
var muted := false
var silent := DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"
var tracks := {
	"village": preload("res://sound/village.wav"),
	"battle": preload("res://sound/battle.wav")
}

func _ready() -> void:
	add_to_group("audio")
	add_child(music)
	music.volume_db = -10
	music.finished.connect(music.play)
	fx.whale = preload("res://sound/whale.wav")
	# Short synthesized interaction and impact sounds.
	for name_id in ["click","select","magic","hit","heal","guard","wolf","tower","bell","hammer"]:
		fx[name_id] = _cue(name_id)
	switch_to("village")

func switch_to(key: String) -> void:
	if silent: return
	if music.stream == tracks[key]:
		return
	music.stream = tracks[key]
	music.play()
	music.stream_paused = muted

func shutdown() -> void:
	silent = true
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null

func toggle() -> void:
	muted = not muted
	music.stream_paused = muted
	for child in get_children():
		if child != music:
			child.queue_free()

func play_fx(id: String) -> void:
	if silent or muted or not fx.has(id):
		return
	var p := AudioStreamPlayer.new()
	p.stream = fx[id]
	add_child(p)
	p.volume_db = 0 if id == "whale" else -11
	p.finished.connect(p.queue_free)
	p.play()

func _cue(id: String) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var length: float = {"tower":1.6,"bell":2.3,"wolf":1.0,"hammer":0.5,"hit":0.23,"click":0.08,"select":0.05}.get(id,0.45)
	var size := int(length * sample.mix_rate)
	var data := PackedByteArray()
	data.resize(size*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var noise := 0.0
	for i in size:
		var t := float(i) / sample.mix_rate
		var a := TAU*t
		var v := 0.0
		noise = lerpf(noise, rng.randf_range(-1,1),0.17)
		match id:
			"hit": v = noise*1.7 + 0.42*sin(a*(210-490*t))
			"guard","hammer": v = 0.32*sin(a*630)+0.15*sin(a*1430)+0.1*sin(a*3100)+noise
			"wolf": v = (0.35*sin(a*83)+0.27*sin(a*123)+noise)*cos(42*t)
			"tower": v = noise*0.5 + 0.5*sin(a*58)*cos(12*t)
			"magic","heal": v = 0.29*sin(a*(470+660*t)) + 0.16*sin(a*(960+540*t))
			"bell": v = 0.28*sin(a*350)+0.14*sin(a*712)+0.07*sin(a*1178)
			_: v = sin(a*(930 if id=="select" else 620))*0.27
		v *= minf(t*500,1.0)*pow(1.0-t/length,2)
		data.encode_s16(i*2,int(clampf(v,-1,1)*32000))
	sample.data = data
	return sample
