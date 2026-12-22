extends Node

var clips = {}
var voices = []
var cursor = 0
var motor
var rain
var ambient = 2
var effects = 3
var environment = 0
var phrase = 12.0
var beat = 0

func player():
	var p = AudioStreamPlayer.new()
	add_child(p)
	return p

func _ready():
	for key in ["on","motor","rain","gear","click","ring","tin","thud","note"]:
		clips[key] = load("res://" + key + ".wav")
	for i in 12:
		voices.append(player())
	for key in ["motor","rain"]:
		var stream = clips[key]
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	motor = player()
	motor.stream = clips.motor
	rain = player()
	rain.stream = clips.rain
	rain.volume_db = -80
	rain.play()

func play(key, pitch = 1.0, db = -15.0):
	var level = ambient if key == "note" else effects
	if level == 0:
		return
	var p = voices[cursor]
	cursor = (cursor + 1) % voices.size()
	p.stream = clips[key]
	p.pitch_scale = pitch * randf_range(.92,1.08)
	p.volume_db = db + (level-3)*5
	p.play()

func drive(active, load_ratio):
	if active and effects:
		if not motor.playing:
			motor.play()
		motor.pitch_scale = 1.23 - load_ratio*.47
		motor.volume_db = -26 + (effects-3)*5 + load_ratio*4
	else:
		motor.stop()

func _process(dt):
	rain.pitch_scale = [1.0,.52,.68][environment]
	rain.volume_db = [-24,-30,-28][environment] + (ambient-2)*5 if ambient else -80
	phrase -= dt
	if phrase <= 0:
		play("note",[1.0,1.5,1.19,[.75,1.0,1.33].pick_random()][beat],-23)
		beat = (beat+1)%4
		phrase = randf_range(.44,1.1) if beat else randf_range(24,49)

func unload(kinds):
	if effects==0: return
	for i in mini(kinds.size(),8):
		var k=kinds[i]
		var key = "ring" if k<6 else ("thud" if k<8 else "tin")
		play(key,randf_range(.76,1.18) if k<11 else .65,-17 if k<6 else -10)
		await get_tree().create_timer(randf_range(.045,.086)).timeout
	if kinds.size()>=4:
		play("thud",.87,-15)

func _exit_tree():
	if motor: motor.stop()
	if rain: rain.stop()
	for voice in voices: voice.stop()

