class_name Snd
extends Node
## Sounds, voices, music and rumble. Everything is called on the class: Snd.play("gun").

static var me: Snd
## steer: 0 simple, 1 assisted, 2 full real, 3 aim (War Thunder's way). rudder: the right stick works the rudder instead of turning the head.
## aim_speed, aim_invert: the circle of AIM and the gunners' sights. told: which tips were shown. asked: which version of the question how
## to fly has been answered. heli: a helicopter with both sticks on the pad (rotor.gd): 0 nobody helps, 1 a computer along, 2 no, steer it like a plane.
## pull: then up and down are on the triggers instead of the left stick.
static var opt := {"music": 7, "sound": 8, "voice": 9, "rumble": true, "invert": false, "steer": 3, "heli": 1, "pull": false, "rudder": false, "aim_speed": 5, "aim_invert": false, "told": {}, "deep": {}, "asked": 0, "look": 0}
static var deaf := false          # tests: no sound at all
static var bladed := false        # he sits at a helicopter's controls (Game.tick)

var pool: Array[AudioStreamPlayer] = []
var turn := 0
var loops := {}
var streams := {}
var talker: AudioStreamPlayer
var bands: Array[AudioStreamPlayer] = []
var band := 0
var tune := ""
var ducking := 0.0
var wet: AudioEffectLowPassFilter  # under water everything sounds dull (muffle)
var dull := false
var later: Array = []


func _ready() -> void:
	me = self
	for b: String in ["Music", "Sound", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	AudioServer.set_bus_volume_db(0, -4.0)
	var lim := AudioEffectHardLimiter.new()           # nothing ever crackles, however much blows up at once
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)
	wet = AudioEffectLowPassFilter.new()
	wet.cutoff_hz = 900.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Sound"), wet)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Sound"), 0, false)
	for i in 22:
		pool.append(_player("Sound"))
	talker = _player("Voice")
	for i in 2:
		bands.append(_player("Music"))
		bands[i].volume_db = -60.0
	volumes()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


## A helicopter flown with both sticks. Then none of the four ways to steer a plane counts.
static func both() -> bool:
	return bladed and int(opt.heli) < 2 and Main.by_pad


static func easy() -> bool:
	return int(opt.steer) == 0 and not both()


static func full() -> bool:
	return int(opt.steer) == 2 and not both()


static func aims() -> bool:
	return int(opt.steer) == 3 and not both()


static func volumes() -> void:
	for b: Array in [["Music", "music", -2.5], ["Sound", "sound", 0.0], ["Voice", "voice", -1.0]]:
		var i := AudioServer.get_bus_index(b[0])
		var v: float = float(opt[b[1]]) / 10.0
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)) + float(b[2]))
		AudioServer.set_bus_mute(i, v <= 0.0 or deaf)


func _stream(what: String) -> AudioStream:
	if not streams.has(what):
		var s: AudioStream = null
		for ext: String in ["wav", "ogg"]:
			if s == null and ResourceLoader.exists("res://snd/%s.%s" % [what, ext]):
				s = load("res://snd/%s.%s" % [what, ext])
		streams[what] = s
	return streams[what]


static func play(what: String, db := 0.0, pitch := 1.0, wait := 0.0) -> void:
	if me == null or deaf:
		return
	if wait > 0.0:
		me.later.append([wait, what, db, pitch])
		return
	var s := me._stream(what)
	if s == null:
		return
	me.turn = (me.turn + 1) % me.pool.size()
	var p := me.pool[me.turn]
	p.stream = s
	p.volume_db = db
	p.pitch_scale = maxf(pitch, 0.05)
	p.play()


## A sound out in the world: quieter and duller with distance, and late, the way thunder is.
static func at(what: String, where: Vector3, cam: Camera3D, db := 0.0) -> void:
	var d := where.distance_to(cam.position)
	var v := db - 22.0 * log(maxf(d, 90.0) / 90.0) / log(10.0) - d * 0.004
	if v > -42.0:
		play(what, v, randf_range(0.92, 1.08) * (1.0 - clampf(d / 6000.0, 0.0, 0.3)), d / 1100.0 if d > 260.0 else 0.0)


static func loop(what: String, db: float, pitch: float) -> void:
	if me == null or deaf:
		return
	if not me.loops.has(what):
		var s := me._stream(what)
		if s == null:
			return
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = int(w.get_length() * w.mix_rate)
		var p := me._player("Sound")
		p.stream = s
		p.volume_db = -60.0
		me.loops[what] = p
	var pl: AudioStreamPlayer = me.loops[what]
	pl.volume_db = move_toward(pl.volume_db, db, 3.0) if db > pl.volume_db else lerpf(pl.volume_db, db, 0.22)
	pl.pitch_scale = lerpf(pl.pitch_scale, maxf(pitch, 0.05), 0.15)
	if pl.volume_db > -50.0 and not pl.playing:
		pl.play()
	elif pl.volume_db <= -50.0 and pl.playing:
		pl.stop()


## He is under water: only the low half of every sound gets there.
static func muffle(on: bool) -> void:
	if me and me.dull != on:
		me.dull = on
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Sound"), 0, on)


static func hush() -> void:
	muffle(false)
	if me:
		for k: String in me.loops:
			var p: AudioStreamPlayer = me.loops[k]
			p.volume_db = -60.0
			p.stop()
		me.talker.stop()
		me.later.clear()


## Says a radio line. Returns how long it lasts.
static func voice(id: String, text: String) -> float:
	var guess := 1.0 + text.length() * 0.055
	if me == null:
		return guess
	var s := me._stream("voice/" + id)
	if s == null:
		return guess
	if not deaf:
		me.talker.stream = s
		me.talker.play()
	me.ducking = s.get_length()
	return s.get_length()


static func music(what: String) -> void:
	if me == null or me.tune == what:
		return
	me.tune = what
	var s := me._stream("music/" + what)
	me.band = 1 - me.band
	if s:
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		me.bands[me.band].stream = s
		if not deaf:
			me.bands[me.band].play()


static func sting(what: String) -> void:
	music("")
	play("sting_" + what, 0.0)


static func rumble(weak: float, strong: float, secs: float) -> void:
	if opt.rumble and not deaf:
		for j in Input.get_connected_joypads():
			Input.start_joy_vibration(j, weak, strong, secs)


func _process(dt: float) -> void:
	for l: Array in later.duplicate():
		l[0] -= dt
		if l[0] <= 0.0:
			later.erase(l)
			play(l[1], l[2], l[3])
	ducking -= dt
	var full := -9.0 if ducking > 0.0 else 0.0
	for i in 2:
		var to := full if i == band and tune != "" else -60.0
		bands[i].volume_db = move_toward(bands[i].volume_db, to, dt * (55.0 if to > bands[i].volume_db else 32.0))
		if bands[i].volume_db <= -59.0 and bands[i].playing and i != band:
			bands[i].stop()
