extends Node
# Short aperiodic servo, impact, arc and button transients.
var players := []
var clips := {}
var index := 0
var muted := false

func _ready():
	for i in 5:
		var channel := AudioStreamPlayer.new()
		channel.volume_db = -11.0
		add_child(channel)
		players.append(channel)
	for item in [["impact",0.215,142.0,0.74],["guard",0.153,1450.0,0.25],["start",0.12,570.0,0.084],
			["jump",0.158,264.0,0.32],["charge",0.279,857.0,0.57],["dash",0.149,85.0,0.9],["ko",0.654,96.0,0.55]]:
		var wav := AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		var size := int(wav.mix_rate*item[1])
		var pcm := PackedByteArray()
		pcm.resize(size*2)
		var phase := 0.0
		for i in size:
			var p := float(i)/size
			var envelope := (1.0-p)*(1.0-p)
			phase += item[2]*TAU/wav.mix_rate*(0.26+envelope)
			var sample := lerpf(sin(phase),randf_range(-1,1),item[3]*envelope)
			pcm.encode_s16(i*2,roundi(sample*envelope*31100))
		wav.data = pcm
		clips[item[0]] = wav

func fire(kind: String):
	if muted or players.is_empty() or DisplayServer.get_name()=="headless":
		return
	var player = players[index]
	index = (index+1)%players.size()
	player.stream = clips[kind]
	player.play()

func _exit_tree():
	for player in players:
		player.stop()
		player.stream = null
