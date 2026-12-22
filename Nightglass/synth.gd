extends Node

const RATE := 24000
enum { FIRE, METAL, THUD, AIR, TONE, SPLASH, MOTOR }
const SOUNDS := {
	"gun0":[FIRE,0.62,122,11.2,0.93], "gun1":[FIRE,0.96,74,6.8,1.08],
	"gun2":[FIRE,1.24,49,5.1,1.19], "gun4":[FIRE,0.61,101,10.9,0.89],
	"gun5":[FIRE,0.88,63,7.2,1.06], "gun6":[FIRE,0.55,136,12.6,0.82],
	"blast":[FIRE,1.57,41,3.8,1.24],
	"slide":[METAL,0.19,1910,2,0.37], "bolt":[METAL,0.22,960,2,0.41],
	"unclip":[METAL,0.15,1180,2,0.26], "insert":[METAL,0.18,620,2,0.46],
	"cylinder":[METAL,0.21,1510,4,0.31], "cases":[METAL,0.41,3430,6,0.29],
	"load":[METAL,0.225,2070,4,0.36], "belt":[METAL,0.36,1670,8,0.32],
	"cover":[METAL,0.32,555,2,0.55], "dry":[METAL,0.12,1730,1,0.33],
	"equip":[METAL,0.175,835,3,0.28], "ping":[METAL,0.44,2980,1,0.63],
	"clank":[METAL,0.36,1470,2,0.49], "drop":[THUD,0.17,106,29,0.38],
	"step":[THUD,0.23,92,24,0.37], "fall":[THUD,0.57,58,9,0.7],
	"hit":[THUD,0.36,69,16,0.75], "swing":[AIR,0.33,144,0.12,0.48],
	"slash":[AIR,0.255,381,0.4,0.53], "breath":[AIR,1.39,197,0.081,0.24],
	"care":[TONE,0.68,659,2,0.22], "tick":[TONE,0.071,1260,1,0.13],
	"enter":[TONE,0.165,490,2,0.2], "over":[TONE,0.039,965,1,0.064],
	"flesh":[SPLASH,0.31,178,23,0.45], "slice":[SPLASH,0.26,323,16,0.68],
	"room":[MOTOR,3.0,48,1,0.054]
}

var library := {}
var random := RandomNumberGenerator.new()
var hum: AudioStreamPlayer
var voices: Node

func _ready() -> void:
	random.seed = 479251
	for key in SOUNDS:
		library[key] = synthesize(SOUNDS[key])
	voices = Node.new()
	add_child(voices)
	hum = AudioStreamPlayer.new()
	add_child(hum)
	hum.stream = library.room
	hum.volume_db = -8.5
	if AudioServer.get_driver_name()!="Dummy":
		hum.play()

func synthesize(settings: Array) -> AudioStreamWAV:
	var style: int = settings[0]
	var duration: float = settings[1]
	var freq: float = settings[2]
	var color: float = settings[3]
	var gain: float = settings[4]
	var samples := int(duration*RATE)
	var buffer := PackedByteArray()
	buffer.resize(samples*2)
	var low := 0.0
	var mid := 0.0
	var flutter := 0.0
	var phase := 0.0
	for i in samples:
		var t := float(i)/RATE
		var f := float(i)/samples
		var noise := random.randf_range(-1.0,1.0)
		low += (noise-low)*0.067
		mid += (noise-mid)*0.39
		flutter += (noise-flutter)*0.003
		var signal_value := 0.0
		match style:
			FIRE:
				phase += TAU/RATE*freq*(0.64+1.38*exp(-t*38.0)+flutter*1.64)
				var ring := sin(phase)*0.81+sin(phase*1.54)*0.32
				var crack := (noise*1.5+mid*0.58)*exp(-t*65.0)
				var rumble := (ring+low*4.8)*exp(-t*color)
				var echoes := 0.46*exp(-f*3.8)*(low*2.1+mid*0.84)
				for wall in [0.061,0.127,0.235]:
					if t>wall:
						echoes += (low*2+mid)*exp(-(t-wall)*30.0)*0.42
				signal_value = tanh(crack+rumble+echoes)
			METAL:
				var n := floorf(f*color)
				var time := fmod(t,duration/color)
				var tone := (1.0+0.08*n)*freq*time*TAU
				var ping := sin(tone)+sin(tone*1.713)*0.42+sin(tone*0.37)*0.53
				signal_value = (ping*0.41*exp(-time*29.0)+mid*exp(-time*74.0)*1.74+noise*exp(-time*190.0))*(1.0-0.45*f)
			THUD:
				var click := (mid*0.66+low*1.74)*exp(-absf(t-0.059)*62.0)
				signal_value = (sin(freq*TAU*t*(0.62+0.63*exp(-t*31.0)))+low*3.2+mid*0.39)*exp(-t*color)+click
			AIR:
				var env := pow(sin(f*PI),1.6)
				if duration>1.0: env *= 0.62+0.37*cos(4.0*f*PI+PI)
				var wave := sin(t*freq*TAU*(1.1-f*0.29))
				signal_value = env*((low-flutter)*2.1+mid*color+wave*0.044)
			TONE:
				var time := fmod(t,duration/color)
				var tone := freq*(1.0+floorf(f*color)*0.49)*time*TAU
				signal_value = (sin(tone)+0.29*sin(tone*2))*exp(-time*5.0*color/duration)
			SPLASH:
				var transient := 0.4+0.6*absf(sin(683.0*t)*sin(241.0*t))
				signal_value = (low*3.3+mid*1.68+sin(t*freq*TAU*(0.62+flutter)))*transient*exp(-t*color)
			MOTOR:
				signal_value = 0.29*sin(TAU*t*freq)+0.18*sin(TAU*t*96)+0.29*sin(TAU*t*77)+low*0.64
		if style!=MOTOR:
			signal_value *= minf(1.0,t*1800.0)*minf(1.0,(duration-t)*96.0)
		buffer.encode_s16(i*2,int(clampf(signal_value*gain,-1,1)*30000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = buffer
	if style==MOTOR:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples
	return stream

func play(cue: String, pos = null, db := 0.0, pitch := 1.0) -> void:
	if AudioServer.get_driver_name()=="Dummy":
		return
	var voice
	if pos==null:
		voice = AudioStreamPlayer.new()
	else:
		voice = AudioStreamPlayer3D.new()
		voice.max_distance = 23.0
		voice.unit_size = 2.9
		voice.max_db = 0.0
		voice.position = pos
	voice.stream = library[cue]
	voice.pitch_scale = pitch*random.randf_range(0.95,1.05)
	voice.volume_db = db-4.7
	voices.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func hold(paused: bool) -> void:
	for voice in voices.get_children():
		voice.stream_paused = paused
	hum.volume_db = -12.5 if paused else -7.0

func clear() -> void:
	for voice in voices.get_children():
		voice.stop()
		voice.free()
