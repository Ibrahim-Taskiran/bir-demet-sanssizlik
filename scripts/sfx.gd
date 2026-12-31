extends Node
## Tüm sesler kodla üretilir (dosya yok). Müzik ayrı bir thread'de hazırlanır ve
## ilk üretimden sonra user://muzik klasöründe saklanır, sonraki açılışlar anında başlar.

const RATE := 32000
const MUSIC_VERSION := 5
## Ses önceliği: 0 = asla çalınmaz (ölüm), küçük sayı = daha önemli. Listede yoksa 2.
const PRIORITY := {
	"scratch": 0, "sad": 0,
	"select": 1, "chime": 1, "pickup": 1, "ding": 1, "jump": 1, "land": 1, "ouch": 1,
	"crackle": 3, "hiss": 3, "buzz": 3, "flap": 3, "creak": 3, "whirr": 3, "sniff": 3, "rumble": 3,
}

var sounds := {}
var pool: Array[AudioStreamPlayer] = []
var voice_prio: Array[int] = []
var voice_start: Array[int] = []
var music_player: AudioStreamPlayer
var tracks := {}
var want_track := ""
var want_mutex := Mutex.new()
var thread: Thread
var cancel_music := false
var music_db := -13.0
var ducked := false
var vol_tween: Tween
var pending_stream: AudioStream


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	_setup_effects()
	# Game ayarları Sfx'ten önce yüklendi; ses seviyelerini şimdi uygula.
	Game.set_setting("music", Game.settings["music"])
	Game.set_setting("sfx", Game.settings["sfx"])
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
		voice_prio.append(3)
		voice_start.append(0)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = music_db
	music_player.bus = "Music"
	add_child(music_player)
	_build_sfx()
	thread = Thread.new()
	thread.start(_build_music)


## Stüdyo hissi: müzikte oda yankısı, koro ve sıkıştırma; efektlerde hafif yankı; ana çıkışta limitleyici.
func _setup_effects() -> void:
	var mb := AudioServer.get_bus_index("Music")
	var sb := AudioServer.get_bus_index("SFX")
	if AudioServer.get_bus_effect_count(mb) > 0:
		return
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.55
	rv.damping = 0.6
	rv.wet = 0.16
	rv.dry = 1.0
	rv.spread = 0.8
	AudioServer.add_bus_effect(mb, rv)
	var ch := AudioEffectChorus.new()
	ch.voice_count = 2
	ch.wet = 0.25
	AudioServer.add_bus_effect(mb, ch)
	var cp := AudioEffectCompressor.new()
	cp.threshold = -14.0
	cp.ratio = 3.0
	AudioServer.add_bus_effect(mb, cp)
	var rs := AudioEffectReverb.new()
	rs.room_size = 0.3
	rs.wet = 0.1
	rs.damping = 0.7
	AudioServer.add_bus_effect(sb, rs)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)


func _exit_tree() -> void:
	# Sentez thread'ine dur de; yarım kalan parça bir sonraki açılışta yeniden üretilir.
	cancel_music = true
	if thread and thread.is_started():
		thread.wait_to_finish()
	# Çıkışta ObjectDB sızıntısı kalmasın: çalanları durdur, akışları bırak.
	if vol_tween:
		vol_tween.kill()
	pending_stream = null
	for p in pool:
		p.stop()
		p.stream = null
	if music_player:
		music_player.stop()
		music_player.stream = null
	tracks.clear()
	sounds.clear()
	# Durdurulan çalma nesnelerini ses sunucusu bir sonraki karışımda bırakır; ona kısa bir süre tanı.
	OS.delay_msec(50)


## Boş ses yoksa en düşük öncelikli, en eski sesi çalar; ölüm sesleri (öncelik 0) hiç çalınmaz.
func play(sound_name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds.has(sound_name):
		return
	var prio: int = PRIORITY.get(sound_name, 2)
	var idx := -1
	for i in pool.size():
		if not pool[i].playing:
			idx = i
			break
	if idx < 0:
		for i in pool.size():
			if voice_prio[i] == 0 or voice_prio[i] < prio:
				continue
			if idx < 0 or voice_prio[i] > voice_prio[idx] \
					or (voice_prio[i] == voice_prio[idx] and voice_start[i] < voice_start[idx]):
				idx = i
		if idx < 0:
			return # hepsi daha önemli seslerle dolu
	var target := pool[idx]
	voice_prio[idx] = prio
	voice_start[idx] = Time.get_ticks_msec()
	target.stream = sounds[sound_name]
	target.volume_db = vol_db - 5.0
	target.pitch_scale = pitch * randf_range(0.97, 1.03)
	target.play()


## İstenen parça henüz üretilmediyse ana tema çalar; parça hazır olunca geçilir.
func music(track: String) -> void:
	want_mutex.lock()
	want_track = track
	want_mutex.unlock()
	if tracks.has(track):
		_play_track(track)
	elif tracks.has("main"):
		_play_track("main")


func duck(on: bool) -> void:
	ducked = on
	# Parça geçişi sürüyorsa yükseliş zaten güncel `ducked`a göre yapılacak.
	if pending_stream == null:
		_fade_to_target(0.4)


func _music_target() -> float:
	return -34.0 if ducked else music_db


## Müzik sesini süren tek tween: yenisi başlamadan eskisi öldürülür, ölüm yavaşlatmasından etkilenmez.
func _new_vol_tween() -> Tween:
	if vol_tween:
		vol_tween.kill()
	vol_tween = create_tween()
	vol_tween.set_ignore_time_scale(true)
	return vol_tween


func _fade_to_target(dur: float) -> void:
	_new_vol_tween().tween_property(music_player, "volume_db", _music_target(), dur)


func _track_ready(track: String, stream: AudioStreamWAV) -> void:
	tracks[track] = stream
	if want_track == track or (want_track != "" and not tracks.has(want_track) and track == "main"):
		_play_track(track)


func _music_done() -> void:
	if thread and thread.is_started():
		thread.wait_to_finish()


## Parça değişiminde kısa geçiş (crossfade benzeri: sön, değiştir, yüksel).
func _play_track(track: String) -> void:
	var stream: AudioStream = tracks[track]
	if music_player.playing and music_player.stream == stream:
		if pending_stream != null: # başka parçaya geçiş iptal: bu parçada kal
			pending_stream = null
			_fade_to_target(0.3)
		return
	if not music_player.playing:
		pending_stream = null
		music_player.stream = stream
		music_player.volume_db = -30.0
		music_player.play()
		_fade_to_target(0.6)
		return
	pending_stream = stream
	var tw := _new_vol_tween()
	tw.tween_property(music_player, "volume_db", -40.0, 0.25)
	tw.tween_callback(_swap_track)


## Geçişin ortası: parçayı değiştir, hedef sesi şimdiki `ducked`a göre hesaplayıp yüksel.
func _swap_track() -> void:
	if pending_stream == null:
		return
	music_player.stream = pending_stream
	pending_stream = null
	music_player.play()
	_fade_to_target(0.5)


# ------------------------------------------------------------ sentez yardımcıları

func _osc(wave: String, ph: float) -> float:
	var x := ph - floorf(ph)
	var a := ph * TAU
	match wave:
		"square":
			# yumuşatılmış kare: tanh doygunluğu
			return tanh(sin(a) * 2.6) * 0.82
		"pulse":
			return (sin(a) + 0.45 * sin(a * 2.0) + 0.2 * sin(a * 3.0)) * 0.6
		"saw":
			return (sin(a) + sin(a * 2.0) * 0.5 + sin(a * 3.0) * 0.33 + sin(a * 4.0) * 0.25) * 0.55
		"tri":
			return 1.0 - 4.0 * absf(x - 0.5)
		"noise":
			return randf() * 2.0 - 1.0
	return sin(a)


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


## Döngülü parça için: buffer sonunu aşan kuyruk başa sarılır, döngü noktasında tık olmaz.
func add_wrap(buf: PackedFloat32Array, at: int, b: PackedFloat32Array) -> void:
	add_into(buf, at, b)
	var rest := b.size() - (buf.size() - at)
	if rest > 0:
		add_into(buf, 0, b.slice(b.size() - rest))


## Müzik önbelleği: yalnız ham 16-bit örnekler (kaynak dosyası değil, içinden betik yüklenemez).
func _save_pcm(stream: AudioStreamWAV, path: String) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(stream.data)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(path + ".tmp", path)


func _load_pcm(path: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(path):
		return null
	var data := FileAccess.get_file_as_bytes(path)
	if data.size() < 4 or data.size() % 2 != 0:
		return null
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = data.size() / 2
	return w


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
	s["ding"] = mix(_bell(1046.5, 0.5, 0.22), _bell(1568.0, 0.6, 0.18), 0.15)
	s["vroom"] = tone(90, 230, 0.9, "saw", 0.2, 0.02, 0.7)
	s["thump"] = join([tone(90, 50, 0.13, "sine", 0.6), silence(0.07), tone(90, 50, 0.13, "sine", 0.6), silence(0.07), tone(90, 50, 0.13, "sine", 0.6)])
	s["poof"] = noise(0.3, 0.4, 0.3, 2.0)
	var ch := silence(0.0)
	var fs := [880.0, 1108.0, 1318.0, 1760.0]
	for i in fs.size():
		ch = mix(ch, tone(fs[i], fs[i], 0.35 if i == 3 else 0.18, "sine", 0.22), i * 0.08)
	s["chime"] = mix(mix(_bell(1318.5, 0.3, 0.16), _bell(1760.0, 0.3, 0.13), 0.09), _bell(2637.0, 0.4, 0.08), 0.18)
	s["pickup"] = mix(_bell(1318.5, 0.12, 0.16), _bell(1975.5, 0.25, 0.14), 0.07)
	s["select"] = mix(tone(1500, 1100, 0.045, "sine", 0.18), noise(0.012, 0.15, 0.9, 3.0))
	s["sad"] = join([tone(233, 229, 0.38, "saw", 0.22), tone(220, 216, 0.38, "saw", 0.22), tone(208, 204, 0.38, "saw", 0.22), tone(196, 188, 1.2, "saw", 0.22, 0.035, 1.0)])
	s["scratch"] = mix(noise(0.25, 0.4, 0.7, 1.0), tone(1200, 300, 0.25, "saw", 0.13))
	s["dash"] = mix(noise(0.2, 0.32, 0.55, 1.6), tone(420, 1250, 0.16, "tri", 0.2, 0.0, 0.7))
	s["bug"] = _bell(1568.0, 0.18, 0.15)
	s["graze"] = mix(tone(1900, 700, 0.14, "sine", 0.2), _bell(2093.0, 0.35, 0.12), 0.04)
	s["pop"] = tone(700, 200, 0.08, "sine", 0.35)
	var beep := tone(1760, 1760, 0.1, "square", 0.12, 0.0, 3.0)
	s["alarm"] = join([beep, silence(0.06), beep, silence(0.06), beep])
	s["wake"] = tone(400, 820, 0.22, "tri", 0.28)
	s["kiss"] = join([tone(1400, 2200, 0.08, "sine", 0.2), silence(0.04), tone(1600, 2400, 0.1, "sine", 0.2)])
	for k in s:
		sounds[k] = wav(s[k])


# ------------------------------------------------------------ müzik

# ------------------------------------------------------------ çalgılar

## Elektrikli piyano (FM): parlak atak, yumuşak sönüm.
func _epiano(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int((dur + 0.35) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.004) * exp(-t * 2.2) * (1.0 if t < dur else exp(-(t - dur) * 14.0))
		var idx := 1.8 * exp(-t * 6.0)
		var m := sin(TAU * f * t + idx * sin(TAU * f * t))
		out[i] = (m + 0.25 * sin(TAU * f * 2.0 * t) * exp(-t * 4.0)) * vol * env
	return out


## Telli çalgı (Karplus-Strong): gitar/saz benzeri.
func _pluck(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int((dur + 0.4) * RATE)
	var period := maxi(2, int(RATE / f))
	var line := PackedFloat32Array()
	line.resize(period)
	for i in period:
		line[i] = randf() * 2.0 - 1.0
	var out := PackedFloat32Array()
	out.resize(n)
	var idx := 0
	var prev := 0.0
	for i in n:
		var cur := line[idx]
		var nx := 0.5 * (cur + prev) * 0.996
		prev = cur
		line[idx] = nx
		idx = (idx + 1) % period
		var t := float(i) / RATE
		var rel := 1.0 if t < dur else exp(-(t - dur) * 10.0)
		out[i] = cur * vol * rel
	return out


## Zil / çan (FM, uyumsuz oran).
func _bell(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int((dur + 0.8) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.002) * exp(-t * 2.8)
		out[i] = sin(TAU * f * t + 2.2 * exp(-t * 3.0) * sin(TAU * f * 3.5 * t)) * vol * env
	return out


## Flüt: sinüs, vibrato ve nefes gürültüsü.
func _flute(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int((dur + 0.12) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var nz := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.06) * (1.0 if t < dur else exp(-(t - dur) * 25.0))
		ph += f * (1.0 + sin(t * TAU * 5.0) * 0.006 * minf(1.0, t * 3.0)) / RATE
		nz += (randf() * 2.0 - 1.0 - nz) * 0.2
		out[i] = (sin(ph * TAU) + 0.18 * sin(ph * TAU * 2.0) + nz * 0.12) * vol * env
	return out


## Yumuşak ped: iki hafif kaydırılmış dalga, yavaş atak.
func _pad(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.25) * minf(1.0, (dur - t) / 0.3)
		p1 += f * 1.003 / RATE
		p2 += f * 0.997 / RATE
		var x := (_osc("saw", p1) + _osc("saw", p2)) * 0.5
		lp += (x - lp) * 0.08
		out[i] = lp * vol * env
	return out


func _bass_note(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.008) * exp(-t * 1.6) * minf(1.0, (dur - t) / 0.03)
		var x := sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t) + 0.5 * sin(TAU * f * 0.5 * t)
		out[i] = tanh(x * 1.3) * vol * env
	return out


func _kick() -> PackedFloat32Array:
	var n := int(0.3 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += (45.0 + 110.0 * exp(-t * 28.0)) / RATE
		out[i] = (sin(ph * TAU) * exp(-t * 9.0) + (randf() - 0.5) * exp(-t * 300.0) * 0.6) * 0.55
	return out


func _snare() -> PackedFloat32Array:
	var n := int(0.22 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := randf() * 2.0 - 1.0
		lp += (w - lp) * 0.35
		out[i] = ((w - lp) * 0.7 * exp(-t * 16.0) + sin(TAU * 190.0 * t) * 0.4 * exp(-t * 25.0)) * 0.32
	return out


func _hat(open: bool) -> PackedFloat32Array:
	var n := int((0.18 if open else 0.05) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := randf() * 2.0 - 1.0
		lp += (w - lp) * 0.6
		out[i] = (w - lp) * exp(-t * (14.0 if open else 70.0)) * 0.12
	return out


func _inst(kind: String, f: float, dur: float, vol: float) -> PackedFloat32Array:
	match kind:
		"epiano":
			return _epiano(f, dur, vol)
		"pluck":
			return _pluck(f, dur, vol * 1.3)
		"bell":
			return _bell(f, dur, vol)
		"flute":
			return _flute(f, dur, vol)
	return note(f, dur, kind, vol)


## Melodi iki kez çalınır: ikinci turda arpej ve daha dolu davul eklenir.
func _render_song(mel: Array, bass: Array, bpm: float, lead: String, lead_vol: float, drums: bool) -> AudioStreamWAV:
	var step := 60.0 / bpm / 2.0
	var steps := mel.size()
	var total := steps * 2
	var n := int(total * step * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)
	var bars := steps / 8
	for pass_i in 2:
		var off := pass_i * steps
		for i in steps:
			if cancel_music:
				return null
			var sv: int = mel[i]
			if sv <= -90:
				continue
			var len_steps := 1
			while i + len_steps < steps and int(mel[i + len_steps]) == -98:
				len_steps += 1
			var f := 523.25 * pow(2.0, sv / 12.0)
			add_wrap(buf, int((off + i) * step * RATE), _inst(lead, f, step * len_steps * 0.92, lead_vol * 1.8))
		for b in bars:
			if cancel_music:
				return null
			var root: float = bass[b * 4] if b * 4 < bass.size() else 130.81
			var at := int((off + b * 8) * step * RATE)
			# ped: kök, beşli, oktav (üçlü yok: her tona uyar)
			var pd := step * 8.0
			for fr in [root * 2.0, root * 3.0, root * 4.0]:
				add_wrap(buf, at, _pad(fr, pd, 0.035))
			if pass_i == 1:
				var arp := [root * 4.0, root * 6.0, root * 8.0, root * 6.0]
				for k in 8:
					add_wrap(buf, int((off + b * 8 + k) * step * RATE), _bell(arp[k % 4], step * 0.6, 0.05))
		for i in bass.size():
			var bf: float = bass[i]
			add_wrap(buf, int((off + i * 2) * step * RATE), _bass_note(bf, step * 1.9, 0.26))
		if drums:
			var kick := _kick()
			var snare := _snare()
			var hat := _hat(false)
			var ohat := _hat(true)
			for i in steps:
				var at2 := int((off + i) * step * RATE)
				if i % 4 == 0 or (pass_i == 1 and i % 8 == 7):
					add_wrap(buf, at2, kick)
				if i % 4 == 2:
					add_wrap(buf, at2, snare)
				add_wrap(buf, at2, ohat if i % 4 == 3 and pass_i == 1 else hat)
	# yumuşak doygunluk + düzey
	for i in buf.size():
		buf[i] = tanh(buf[i] * 1.1) * 0.9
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
	var inst := {"main": "pluck", "love": "epiano", "ev": "epiano", "magaza": "epiano", "pazar": "pluck", "park": "flute",
		"kuyumcu": "bell", "metro": "pluck", "cicekci": "flute", "kopru": "epiano", "son": "pluck"}
	DirAccess.make_dir_recursive_absolute("user://muzik")
	# eski sürüm önbelleklerini sil (eski .res dosyaları dahil: yazılabilir klasörden kaynak yüklemiyoruz)
	var suffix := "_v%d.pcm" % MUSIC_VERSION
	for f in DirAccess.get_files_at("user://muzik"):
		if (f.ends_with(".res") or f.ends_with(".pcm")) and not f.ends_with(suffix):
			DirAccess.remove_absolute("user://muzik/" + f)
	while not songs.is_empty():
		if cancel_music:
			return
		# önce o an istenen parça (yoksa sıradaki; "main" listede ilk)
		want_mutex.lock()
		var want := want_track
		want_mutex.unlock()
		var pick := 0
		for i in songs.size():
			if songs[i][0] == want:
				pick = i
				break
		var song: Array = songs.pop_at(pick)
		var path := "user://muzik/%s_v%d.pcm" % [song[0], MUSIC_VERSION]
		var stream := _load_pcm(path)
		if stream == null:
			stream = _render_song(song[1], song[2], song[3], inst.get(song[0], song[4]), song[5], song[6])
			if stream == null: # iptal edildi
				return
			_save_pcm(stream, path)
		call_deferred("_track_ready", song[0], stream)
	call_deferred("_music_done")
