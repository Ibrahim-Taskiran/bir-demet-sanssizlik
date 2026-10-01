extends Node
## Tüm sesler kodla üretilir (dosya yok). Müzik ayrı bir thread'de hazırlanır.

const RATE := 22050

var sounds := {}
var pool: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var tracks := {}
var want_track := ""
var thread: Thread
var music_db := -15.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	# Game ayarları Sfx'ten önce yüklendi; ses seviyelerini şimdi uygula.
	Game.set_setting("music", Game.settings["music"])
	Game.set_setting("sfx", Game.settings["sfx"])
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = music_db
	music_player.bus = "Music"
	add_child(music_player)
	_build_sfx()
	thread = Thread.new()
	thread.start(_build_music)


func _exit_tree() -> void:
	if thread and thread.is_started():
		thread.wait_to_finish()


func play(sound_name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds.has(sound_name):
		return
	var target: AudioStreamPlayer = pool[0]
	for p in pool:
		if not p.playing:
			target = p
			break
	target.stream = sounds[sound_name]
	target.volume_db = vol_db - 5.0
	target.pitch_scale = pitch * randf_range(0.97, 1.03)
	target.play()


## İstenen parça henüz üretilmediyse ana tema çalar; parça hazır olunca geçilir.
func music(track: String) -> void:
	want_track = track
	if tracks.has(track):
		_play_track(track)
	elif tracks.has("main"):
		_play_track("main")


func duck(on: bool) -> void:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(music_player, "volume_db", -34.0 if on else music_db, 0.4)


func _track_ready(track: String, stream: AudioStreamWAV) -> void:
	tracks[track] = stream
	if want_track == track or (want_track != "" and not tracks.has(want_track) and track == "main"):
		_play_track(track)


func _music_done() -> void:
	if thread and thread.is_started():
		thread.wait_to_finish()


func _play_track(track: String) -> void:
	if music_player.stream != tracks[track] or not music_player.playing:
		music_player.stream = tracks[track]
		music_player.play()


# ------------------------------------------------------------ sentez yardımcıları

func _osc(wave: String, ph: float) -> float:
	var x := ph - floorf(ph)
	match wave:
		"square":
			return 1.0 if x < 0.5 else -1.0
		"pulse":
			return 1.0 if x < 0.25 else -1.0
		"saw":
			return x * 2.0 - 1.0
		"tri":
			return 1.0 - 4.0 * absf(x - 0.5)
		"noise":
			return randf() * 2.0 - 1.0
	return sin(ph * TAU)


func tone(f0: float, f1: float, dur: float, wave: String = "square", vol: float = 0.3, vib: float = 0.0, curve: float = 1.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		var f := lerpf(f0, f1, pow(k, curve))
		if vib > 0.0:
			f *= 1.0 + sin(float(i) / RATE * TAU * 7.0) * vib
		ph += f / RATE
		var env := minf(1.0, float(i) / (RATE * 0.004)) * pow(1.0 - k, 1.2)
		out[i] = _osc(wave, ph) * vol * env
	return out


func note(f: float, dur: float, wave: String, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		ph += f / RATE
		var env := minf(1.0, float(i) / (RATE * 0.01))
		if k > 0.55:
			env *= (1.0 - k) / 0.45
		out[i] = _osc(wave, ph) * vol * env
	return out


func noise(dur: float, vol: float = 0.3, lp: float = 0.5, decay: float = 1.5) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var k := float(i) / float(n)
		y += (randf() * 2.0 - 1.0 - y) * lp
		out[i] = y * vol * pow(1.0 - k, decay)
	return out


func silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	out.fill(0.0)
	return out


func join(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


func mix(a: PackedFloat32Array, b: PackedFloat32Array, offset_sec: float = 0.0) -> PackedFloat32Array:
	var off := int(offset_sec * RATE)
	var out := a.duplicate()
	var old := out.size()
	if old < off + b.size():
		out.resize(off + b.size())
		for i in range(old, out.size()):
			out[i] = 0.0
	for i in b.size():
		out[off + i] += b[i]
	return out


func add_into(buf: PackedFloat32Array, at: int, b: PackedFloat32Array) -> void:
	var n := mini(b.size(), buf.size() - at)
	for i in n:
		buf[at + i] += b[i]


func wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


# ------------------------------------------------------------ efektler

func _build_sfx() -> void:
	var s := {}
	s["jump"] = tone(320, 720, 0.13, "square", 0.18, 0.0, 0.6)
	s["land"] = tone(140, 60, 0.07, "sine", 0.4)
	s["hit"] = mix(noise(0.18, 0.5, 0.35, 2.0), tone(160, 40, 0.25, "sine", 0.6))
	var crash := noise(0.8, 0.5, 0.25, 1.4)
	for f in [196.0, 247.0, 311.0, 370.0, 466.0, 523.0]:
		crash = mix(crash, tone(f, f * 0.98, 0.7, "saw", 0.09), randf() * 0.08)
	s["crash"] = crash
	s["whistle"] = tone(2300, 480, 1.1, "sine", 0.22)
	s["thud"] = mix(tone(110, 45, 0.22, "sine", 0.6), noise(0.1, 0.3, 0.2))
	s["splat"] = mix(noise(0.3, 0.5, 0.6, 2.0), tone(300, 80, 0.2, "tri", 0.3))
	s["ouch"] = join([tone(700, 1100, 0.08, "square", 0.18), tone(1100, 500, 0.28, "square", 0.18, 0.03)])
	s["meow"] = join([tone(600, 900, 0.12, "saw", 0.16), tone(900, 550, 0.32, "saw", 0.16, 0.02)])
	s["bell"] = mix(tone(2100, 2100, 0.2, "sine", 0.28), tone(2100, 2100, 0.2, "sine", 0.28), 0.22)
	s["whirr"] = mix(tone(500, 950, 0.7, "saw", 0.09, 0.05), noise(0.7, 0.08, 0.3, 0.5))
	s["flap"] = join([noise(0.05, 0.4, 0.6), silence(0.04), noise(0.05, 0.4, 0.6), silence(0.04), noise(0.05, 0.4, 0.6), silence(0.04), noise(0.05, 0.4, 0.6)])
	s["squawk"] = join([tone(950, 700, 0.22, "saw", 0.18, 0.08), silence(0.05), tone(900, 650, 0.3, "saw", 0.18, 0.08)])
	s["bark"] = join([mix(tone(420, 250, 0.12, "saw", 0.28), noise(0.1, 0.2, 0.5)), silence(0.08), mix(tone(440, 260, 0.12, "saw", 0.28), noise(0.1, 0.2, 0.5))])
	s["yap"] = join([tone(950, 700, 0.07, "square", 0.16), silence(0.05), tone(980, 720, 0.07, "square", 0.16), silence(0.05), tone(1000, 740, 0.07, "square", 0.16)])
	s["honk"] = join([tone(330, 310, 0.22, "saw", 0.26, 0.02), silence(0.05), tone(345, 300, 0.32, "saw", 0.26, 0.02)])
	s["squeak"] = tone(1500, 2600, 0.25, "sine", 0.22, 0.05)
	s["creak"] = tone(180, 270, 0.55, "saw", 0.1, 0.2)
	s["door"] = tone(230, 340, 0.5, "saw", 0.1, 0.15)
	s["horn"] = mix(tone(330, 330, 0.8, "square", 0.12, 0.0, 3.0), tone(415, 415, 0.8, "square", 0.12, 0.0, 3.0))
	s["splash"] = noise(0.9, 0.5, 0.5, 1.2)
	s["rumble"] = noise(1.3, 0.6, 0.04, 1.0)
	s["crackle"] = noise(0.5, 0.25, 0.9, 0.5)
	s["zap"] = mix(tone(80, 130, 0.7, "square", 0.25, 0.3), noise(0.7, 0.2, 0.9, 0.5))
	s["thunder"] = mix(noise(0.25, 0.7, 0.8, 2.0), noise(1.5, 0.6, 0.05, 1.0))
	s["buzz"] = tone(210, 235, 0.9, "saw", 0.12, 0.03)
	s["sniff"] = noise(0.16, 0.3, 0.8, 1.0)
	s["sneeze"] = join([tone(300, 520, 0.28, "tri", 0.2), silence(0.08), mix(noise(0.4, 0.7, 0.7, 1.5), tone(700, 200, 0.3, "saw", 0.3))])
	s["hiss"] = noise(0.5, 0.22, 0.95, 0.8)
	s["chomp"] = join([noise(0.06, 0.6, 0.5), silence(0.03), tone(200, 80, 0.12, "square", 0.35)])
	s["clank"] = mix(mix(tone(900, 880, 0.4, "square", 0.1), tone(1340, 1330, 0.35, "square", 0.08)), noise(0.05, 0.3, 0.8))
	s["ding"] = mix(tone(1318, 1318, 0.8, "sine", 0.28), tone(1046, 1046, 0.9, "sine", 0.24), 0.2)
	s["vroom"] = tone(90, 230, 0.9, "saw", 0.2, 0.02, 0.7)
	s["thump"] = join([tone(90, 50, 0.13, "sine", 0.6), silence(0.07), tone(90, 50, 0.13, "sine", 0.6), silence(0.07), tone(90, 50, 0.13, "sine", 0.6)])
	s["poof"] = noise(0.3, 0.4, 0.3, 2.0)
	var ch := silence(0.0)
	var fs := [880.0, 1108.0, 1318.0, 1760.0]
	for i in fs.size():
		ch = mix(ch, tone(fs[i], fs[i], 0.35 if i == 3 else 0.18, "sine", 0.22), i * 0.08)
	s["chime"] = ch
	s["pickup"] = join([tone(660, 660, 0.07, "square", 0.16), tone(990, 990, 0.14, "square", 0.16)])
	s["select"] = tone(880, 880, 0.05, "square", 0.12)
	s["sad"] = join([tone(233, 229, 0.38, "saw", 0.22), tone(220, 216, 0.38, "saw", 0.22), tone(208, 204, 0.38, "saw", 0.22), tone(196, 188, 1.2, "saw", 0.22, 0.035, 1.0)])
	s["scratch"] = mix(noise(0.25, 0.4, 0.7, 1.0), tone(1200, 300, 0.25, "saw", 0.13))
	s["pop"] = tone(700, 200, 0.08, "sine", 0.35)
	var beep := tone(1760, 1760, 0.1, "square", 0.12, 0.0, 3.0)
	s["alarm"] = join([beep, silence(0.06), beep, silence(0.06), beep])
	s["wake"] = tone(400, 820, 0.22, "tri", 0.28)
	s["kiss"] = join([tone(1400, 2200, 0.08, "sine", 0.2), silence(0.04), tone(1600, 2400, 0.1, "sine", 0.2)])
	for k in s:
		sounds[k] = wav(s[k])


# ------------------------------------------------------------ müzik

func _render_song(mel: Array, bass: Array, bpm: float, lead: String, lead_vol: float, drums: bool) -> AudioStreamWAV:
	var step := 60.0 / bpm / 2.0
	var steps := mel.size()
	var n := int(steps * step * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)
	for i in steps:
		var sv: int = mel[i]
		if sv <= -90:
			continue
		var len_steps := 1
		while i + len_steps < steps and int(mel[i + len_steps]) == -98:
			len_steps += 1
		var f := 523.25 * pow(2.0, sv / 12.0)
		add_into(buf, int(i * step * RATE), note(f, step * len_steps * 0.95, lead, lead_vol))
		add_into(buf, int(i * step * RATE), note(f * 2.0, step * len_steps * 0.6, "sine", lead_vol * 0.25))
	for i in bass.size():
		var bf: float = bass[i]
		add_into(buf, int(i * 2 * step * RATE), note(bf, step * 1.85, "tri", 0.24))
	if drums:
		var kick := tone(120, 40, 0.13, "sine", 0.5)
		var hat := noise(0.03, 0.1, 0.9, 2.0)
		var snare := noise(0.12, 0.22, 0.6, 2.0)
		for i in steps:
			var at := int(i * step * RATE)
			if i % 4 == 0:
				add_into(buf, at, kick)
			elif i % 4 == 2:
				add_into(buf, at, snare)
			add_into(buf, at, hat)
	return wav(buf, true)


## Her ölçü 8 adım; her ölçü için kök + beşli bas üretir (bas notası 2 adımda bir).
func _bass(roots: Array) -> Array:
	var out := []
	for r in roots:
		var f: float = r
		out.append_array([f, f * 1.5, f, f * 1.5])
	return out


func _build_music() -> void:
	# -99: sus, -98: önceki notayı uzat. Notalar Do5'e göre yarım ses.
	const C := 130.81
	const D := 146.83
	const E := 164.81
	const F_ := 87.31 * 2.0
	const G := 98.0
	const A := 110.0
	const Bb := 116.54
	const Eb := 155.56
	var songs := [
		["main", [
			4, 7, 9, 7, 4, 2, 0, 2,
			4, -99, 0, -99, -3, 0, 4, 7,
			5, -99, 9, -99, 12, 9, 5, 4,
			2, -99, 7, -99, 11, 7, 5, 2,
			12, 11, 12, 7, 4, 7, 12, -99,
			9, 7, 4, 0, 4, 7, 9, -99,
			5, 9, 12, 14, 12, 9, 5, 9,
			7, -98, 5, -98, 2, -98, -99, -99,
		], _bass([C, A, F_ * 0.5, G, C, A, F_ * 0.5, G]), 132.0, "pulse", 0.1, true],
		["love", [
			7, -98, 4, 7, 12, -98, 11, 9,
			7, -98, 2, 7, 11, -98, 9, 7,
			4, -98, 0, 4, 9, -98, 7, 4,
			5, -98, 9, 12, 11, -98, -98, -98,
		], [130.81, 164.81, 196.0, 164.81, 98.0, 123.47, 146.83, 123.47, 110.0, 130.81, 164.81, 130.81, 87.31, 110.0, 130.81, 110.0], 84.0, "tri", 0.2, false],
		# ev: uykulu sabah
		["ev", [
			0, -98, 4, 7, 12, -98, 7, 4,
			5, -98, 9, 12, 9, -98, 5, 2,
			4, -98, 7, 11, 14, -98, 11, 7,
			12, -98, -98, 7, 4, -98, 2, -99,
			0, -98, 4, 7, 12, -98, 7, 4,
			5, -98, 9, 12, 14, -98, 12, 9,
			7, -98, 11, 14, 12, 11, 9, 7,
			12, -98, -98, -98, -99, -99, -99, -99,
		], _bass([C, F_ * 0.5, G, C, C, F_ * 0.5, G, C]), 112.0, "tri", 0.16, false],
		# mağaza: asansör müziği
		["magaza", [
			11, -98, 9, 7, 4, -98, 7, -99,
			9, -98, 7, 4, 2, -98, -99, -99,
			9, -98, 7, 5, 2, -98, 5, -99,
			7, -98, 5, 4, 0, -98, -99, -99,
			11, -98, 12, 14, 16, -98, 14, -99,
			12, -98, 11, 9, 7, -98, -99, -99,
			9, -98, 11, 12, 14, -98, 12, 11,
			12, -98, -98, -98, -99, -99, -99, -99,
		], _bass([C, A, D, G, C, A, D, G]), 100.0, "sine", 0.2, false],
		# pazar: hicaz
		["pazar", [
			14, 12, 10, 9, 10, 9, 7, 6,
			7, -98, 6, 3, 2, -98, -99, -99,
			2, 3, 6, 7, 9, 10, 9, 7,
			6, 7, 6, 3, 2, -98, -98, -99,
			9, -98, 10, 9, 7, 6, 7, 9,
			10, 12, 10, 9, 7, -98, -99, -99,
			7, 6, 3, 6, 7, 9, 7, 6,
			3, 2, 3, 6, 2, -98, -98, -98,
		], _bass([D, D, G, D, D, G, D, D]), 140.0, "saw", 0.08, true],
		# park: kır havası
		["park", [
			7, -98, 11, 14, 12, -98, 11, 9,
			7, -98, 4, 7, 9, -98, -99, -99,
			9, -98, 12, 16, 14, -98, 12, 11,
			9, -98, 7, 9, 11, -98, -99, -99,
			7, -98, 11, 14, 12, -98, 11, 9,
			7, -98, 4, 7, 9, -98, 11, 12,
			14, -98, 12, 11, 9, -98, 11, 9,
			7, -98, -98, -98, -99, -99, -99, -99,
		], _bass([G, C, D, G, G, C, D, G]), 120.0, "tri", 0.18, true],
		# kuyumcu: kadife, lüks
		["kuyumcu", [
			9, -98, 12, 16, 17, -98, 16, 12,
			14, -98, 11, 14, 12, -98, -99, -99,
			9, -98, 12, 16, 21, -98, 19, 17,
			16, -98, 14, 11, 9, -98, -99, -99,
		], _bass([A, F_ * 0.5, E, A]), 92.0, "sine", 0.22, false],
		# metro: koşturmaca
		["metro", [
			0, 0, 12, 0, 10, 0, 7, 0,
			3, 3, 15, 3, 12, 3, 10, 7,
			5, 5, 17, 5, 15, 5, 12, 5,
			7, -98, 10, -98, 12, -98, -99, -99,
		], _bass([C, Eb, F_ * 0.5, G]), 150.0, "square", 0.07, true],
		# çiçekçi: tatlı
		["cicekci", [
			5, -98, 9, 12, 17, -98, 12, 9,
			10, -98, 14, 17, 14, -98, -99, -99,
			12, -98, 9, 5, 7, -98, 10, 14,
			12, -98, 9, 7, 5, -98, -99, -99,
		], _bass([F_ * 0.5, Bb, C, F_ * 0.5]), 108.0, "tri", 0.18, false],
		# köprü: gün batımına doğru
		["kopru", [
			4, -98, 7, 9, 11, -98, 9, 7,
			9, -98, 12, 11, 9, -98, 7, -99,
			4, -98, 7, 9, 11, -98, 14, 16,
			14, -98, 12, 11, 9, -98, -99, -99,
		], _bass([E, C, D, A]), 104.0, "pulse", 0.1, true],
		# son viraj: kararlı
		["son", [
			12, -98, 11, 12, 14, -98, 12, 11,
			9, -98, 7, 9, 11, -98, 7, -99,
			12, -98, 14, 16, 17, -98, 16, 14,
			12, -98, 11, 12, 14, -98, -98, -99,
		], _bass([C, A, F_ * 0.5, G]), 138.0, "square", 0.08, true],
	]
	for song in songs:
		var stream := _render_song(song[1], song[2], song[3], song[4], song[5], song[6])
		call_deferred("_track_ready", song[0], stream)
	call_deferred("_music_done")
