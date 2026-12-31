class_name Stage
extends Node2D
## Bir bölüm: tehlikeleri rastgele seçip dizer, oyuncuyu, kamerayı ve ölüm akışını yönetir.

const GROUND := 600.0
const CEIL := 70.0

const POOLS := {
	"yatak": ["lego", "kedi", "dolap", "kablo", "vantilator"],
	"apartman": ["kaygan", "teyze", "velet", "cop"],
	"sokak": ["piyano", "rogar", "muz", "guvercin", "otobus", "scooter", "yaprak"],
	"magaza": ["manken", "indirim", "aski", "kaygan", "kablo"],
	"pazar": ["karpuz", "domates", "kasa", "muz", "guvercin", "scooter"],
	"park": ["kaz", "frizbi", "yildirim", "ari"],
	"kuyumcu": ["lazer", "bekci", "avize", "kaygan", "kedi"],
	"metro": ["turnike", "yolcu", "ekspres", "kaygan", "kablo", "muz"],
	"cicekci": ["hapsirik", "kaktus", "etobur", "kedi"],
	"kopru": ["olta", "kosucu", "marti", "yildirim", "scooter", "gokta"],
	"son": ["marti", "gokta", "cihuahua"],
}
const PICKS := {"yatak": 4, "apartman": 4, "sokak": 5, "magaza": 4, "pazar": 5, "park": 4, "kuyumcu": 4, "metro": 4, "cicekci": 4, "kopru": 4, "son": 3}
const FORCED := {"son": ["trafik"]}
## Bölüm teması -> müzik parçası (sfx.gd)
const MUSIC := {"yatak": "ev", "apartman": "ev", "sokak": "main", "magaza": "magaza", "pazar": "pazar", "park": "park",
	"kuyumcu": "kuyumcu", "metro": "metro", "cicekci": "cicekci", "kopru": "kopru", "son": "son"}
const INDOOR := ["yatak", "apartman", "magaza", "kuyumcu", "metro", "cicekci"]
const KIND_SCRIPT := {
	"piyano": "falling", "cop": "falling", "vantilator": "falling", "kaktus": "falling", "gokta": "falling", "yaprak": "falling",
	"lego": "ground_trap", "kablo": "ground_trap", "muz": "ground_trap",
	"rogar": "manhole",
	"kedi": "charger", "velet": "charger", "scooter": "charger", "guvercin": "charger",
	"marti": "charger", "cihuahua": "charger", "frizbi": "charger",
	"kaz": "goose", "kaygan": "wetfloor", "teyze": "neighbor", "otobus": "bus",
	"yildirim": "cloud", "ari": "bees", "hapsirik": "pollen", "etobur": "flytrap",
	"trafik": "traffic", "dolap": "wardrobe",
	"karpuz": "charger", "domates": "charger", "yolcu": "charger", "kosucu": "charger", "olta": "charger",
	"kasa": "falling", "turnike": "ground_trap",
	"manken": "falling", "avize": "falling", "indirim": "charger", "aski": "charger", "bekci": "charger",
	"lazer": "ground_trap", "ekspres": "express",
}

var idx := 0
var theme_id := ""
var indoor := false
var length := 3000.0
var min_x := 30.0
var max_x := 3000.0
var exit_x := 2800.0
var counter_x := -1.0
var cabin_x := -1.0
var girl_x := -1.0

var player: Player
var cam: Camera2D
var hud: Control
var world: Node2D
var fx: Node2D
## Net yazı katmanı (balonlar)
var talk: CanvasLayer
var parts: Particles
var post: ColorRect
## Işık: tampon, ortam rengi, gölgeler, gökyüzü (hepsi oyun saatine bağlı)
var isik: Isik
var ambient: CanvasModulate
var golge: Golge
var atmosfer: Atmosfer
var sky: ColorRect
var far_bg: Node2D
var pal := {}
var sun := Vector2(900, 200)
var light_t := 0.0
## Zemin parlaklığı ve birikinti oranı (post.gdshader)
const GLOSS := {"yatak": 0.16, "sokak": 0.42, "magaza": 0.3, "pazar": 0.3, "kuyumcu": 0.42, "metro": 0.26, "cicekci": 0.26, "kopru": 0.5, "son": 0.6}
const PUDDLE := ["sokak", "pazar", "kopru", "son"]
## Şans: kıl payı kurtuluş, kafaya basma ve uğur böcekleriyle dolar; dolunca tek vuruşluk kalkan
var luck := 0.0
var shield := false
var near_combo := 0
var near_t := 0.0
var bug_combo := 0
var bug_t := 0.0
const HAZE := {"yatak": 0.16, "apartman": 0.18, "magaza": 0.12, "kuyumcu": 0.3, "metro": 0.16, "cicekci": 0.1}
var shake := 0.0
## Piksel sanat: bir sanal pikselin dünya boyutu (1280 / 640)
const PIX := 1280.0 / 640.0
var cam_smooth := Vector2.ZERO
var props: Node2D
var florist: Node2D
var girl: Node2D
var holes: Array = []
var hazards: Array = []
var avoid: Array = []
var geo: Geo
## Apartman gibi katlı bölümlerde her katın zemin y'si (boşsa düz bölüm)
var floors: Array = []
var top_y := GROUND
var room_marks: Array = []
var clovers_got := 0
var flowers_got := 0
var florist_wait := 0.0
var chase: Node2D
var stealth: Node2D
var boss: Node2D
## >= 0 ise kamera bu x'e kilitli (boss arenası ekrana tam sığsın)
var cam_lock := -1.0
var metro_trains: MetroTrain

var finishing := false
var dead := false
var dead_at := 0
var stage_t := 0.0
var sleeping := false
var sleep_t := 0.0
var sleep_stage := 0
var alarm_t := 0.0
var florist_done := false
var ring_taken := false
var cabin_state := 0
var cabin_shake := 0.0


func _ready() -> void:
	idx = Game.stage_index
	theme_id = Game.stage_id()
	indoor = theme_id in INDOOR
	_layout()
	_build()
	Sfx.music(MUSIC.get(theme_id, "main"))
	Sfx.duck(false)
	hud.banner("BÖLÜM %d · %s" % [idx + 1, Game.cur()["name"]], Game.cur()["flavor"])
	if boss and not Game.boss_cp.is_empty():
		boss.resume(Game.boss_cp)
	Engine.time_scale = Game.time_base()
	if Game.modifier != "" and idx == 0:
		var md: Dictionary = Game.MODIFIERS[Game.modifier]
		hud.banner("KÖTÜ GÜN: %s" % md["n"], md["d"], 3.4)


func _layout() -> void:
	var pool: Array = POOLS[theme_id].duplicate()
	pool.shuffle()
	var kinds: Array = pool.slice(0, PICKS[theme_id])
	if not Game.force_kinds.is_empty():
		kinds = Game.force_kinds.duplicate()
	for k in FORCED.get(theme_id, []):
		kinds.insert(randi() % (kinds.size() + 1), k)
	geo = Geo.new()
	geo.setup(self)
	var x := 720.0 if idx == 0 else 520.0
	var rooms: Array = Geo.ROOMS.get(theme_id, [])
	var clover_rooms := [0, 1, 2]
	var floor_y := GROUND
	for i in kinds.size():
		var k: String = kinds[i]
		var script: Script = load("res://scripts/hazards/%s.gd" % KIND_SCRIPT[k])
		var h: Hazard = script.new()
		h.configure(k)
		if theme_id == "apartman" and i > 0:
			# bir kat yukarı: basamaklar, sonra yeni katın kütlesi
			for st in 5:
				var sy := floor_y - (st + 1) * 60.0
				geo.solid(x + st * 50.0, sy, 50.0, GROUND - sy, "brick")
			geo.bug_line(Vector2(x + 25.0, floor_y - 170.0), Vector2(x + 225.0, floor_y - 410.0), 3)
			floor_y -= 300.0
			x += 250.0
			floors.append(Vector2(x, floor_y))
		h.position = Vector2(x + 200.0, floor_y)
		hazards.append(h)
		avoid.append(Vector2(x, x + h.seg_w + 200.0))
		x += h.seg_w + 240.0
		if theme_id == "apartman":
			continue
		if theme_id == "cicekci":
			geo.flower(Vector2(h.position.x + h.seg_w * 0.5, GROUND - 150.0))
		if not rooms.is_empty() and Game.force_kinds.is_empty():
			var rk: String = rooms[i % rooms.size()]
			room_marks.append({"x": x, "kind": rk})
			var rw := geo.room(rk, x, i in clover_rooms)
			avoid.append(Vector2(x, x + rw))
			if theme_id == "cicekci":
				geo.flower(Vector2(x + 60.0, GROUND - 170.0))
			x += rw
	if theme_id == "kopru" and Game.force_kinds.is_empty():
		room_marks.append({"x": x, "kind": "bascule"})
		x += geo.room("bascule", x, false) + 60.0
	if theme_id == "kuyumcu":
		stealth = load("res://scripts/stealth.gd").new()
		stealth.position = Vector2(x + 60.0, GROUND)
		avoid.append(Vector2(x, x + 1600.0))
		x += 1660.0
	if theme_id == "son":
		boss = load("res://scripts/boss.gd").new()
		boss.position = Vector2(x + 80.0, GROUND)
		avoid.append(Vector2(x, x + 1400.0))
		x += 1420.0
	if theme_id == "apartman":
		# her katın kütlesi ve kalan yonca yerleri
		for fi in floors.size():
			var f: Vector2 = floors[fi]
			var x_end: float = floors[fi + 1].x - 250.0 if fi + 1 < floors.size() else x + 600.0
			geo.solid(f.x, f.y, x_end - f.x, GROUND - f.y, "brick", false)
			geo.clover(Vector2(f.x + 140.0, f.y - 185.0))
			geo.oneway(f.x + 80.0, f.y - 120.0, 120.0, "stair")
		top_y = floor_y
	if theme_id == "cicekci" or theme_id == "kuyumcu":
		counter_x = x + 160.0
		x = counter_x + 440.0
	if theme_id == "magaza":
		# bölüm sonu: deneme kabini, çıkış yerine
		cabin_x = x + 260.0
		x = cabin_x + 120.0
	if theme_id == "son":
		# sevgili evde bekliyor (bitiş sahnesinde kapıyı o açar); boss'tan sonra kısa bir yol kalır
		x += 360.0
	length = x + 320.0
	exit_x = length - 230.0
	max_x = length - 40.0
	while geo.clovers.size() < 3:
		geo.clover(Vector2(exit_x - 400.0 - geo.clovers.size() * 140.0, top_y - 200.0))
		geo.oneway(exit_x - 460.0 - (geo.clovers.size() - 1) * 140.0, top_y - 140.0, 120.0)


func _build() -> void:
	isik = Isik.new()
	add_child(isik)
	ambient = CanvasModulate.new()
	add_child(ambient)
	golge = Golge.new()
	golge.stage = self
	golge.z_index = -4
	add_child(golge)
	if not indoor:
		var sky_layer := CanvasLayer.new()
		sky_layer.layer = -10
		add_child(sky_layer)
		sky = load("res://scripts/sky.gd").new()
		sky.theme_id = theme_id
		sky_layer.add_child(sky)
		if theme_id != "kopru":
			var ufuk: Node2D = load("res://scripts/bg.gd").new()
			ufuk.setup(self, "ufuk")
			ufuk.z_index = -9
			add_child(ufuk)
		far_bg = load("res://scripts/bg.gd").new()
		far_bg.setup(self, "far")
		far_bg.z_index = -8
		add_child(far_bg)
	var bg: Node2D = load("res://scripts/bg.gd").new()
	bg.setup(self, "main")
	bg.z_index = -5
	add_child(bg)
	if theme_id == "metro":
		# arka raylardan arada bir geçen zararsız tren (eşyaların arkasında)
		metro_trains = MetroTrain.new()
		metro_trains.stage = self
		metro_trains.z_index = -4
		add_child(metro_trains)
		isik.sources.append(metro_trains.lights)

	var npc_script: Script = load("res://scripts/npc.gd")
	if counter_x > 0.0:
		florist = npc_script.new()
		if theme_id == "kuyumcu":
			florist.opts = {"facing": -1.0, "hair_style": "bald", "hair": Color("8a8f99"), "shirt": Color("4a3b5c"), "pants": Color("2b2233"), "outfit": "takim", "extra": ["gozluk", "biyik"]}
		else:
			florist.opts = {"facing": -1.0, "hair_style": "bun", "hair": Color("c98a2b"), "shirt": Color("f0d9b8"), "pants": Color("3b5b4a"), "outfit": "onluk"}
		florist.position = Vector2(counter_x + 110.0, GROUND - 30.0)
		florist.z_index = -3
		add_child(florist)
	props = Node2D.new()
	props.z_index = -2
	add_child(props)
	props.draw.connect(_draw_props)
	geo.z_index = -1
	add_child(geo)
	if stealth:
		stealth.stage = self
		stealth.z_index = 2
		add_child(stealth)
	if boss:
		boss.stage = self
		boss.z_index = 3
		add_child(boss)
		boss.setup_arena()
	if theme_id == "magaza":
		chase = load("res://scripts/chase.gd").new()
		chase.stage = self
		chase.z_index = 6
		chase.stop_x = cabin_x - 200.0

	world = Node2D.new()
	add_child(world)

	if girl_x > 0.0:
		girl = npc_script.new()
		girl.opts = girl_look()
		girl.position = Vector2(girl_x, GROUND)
		girl.z_index = 4
		girl.hearts = true
		add_child(girl)

	player = Player.new()
	player.stage = self
	player.z_index = 5
	add_child(player)
	if idx == 0:
		sleeping = true
		player.sleeping = true
		player.control = false
		player.position = Vector2(175, 518)
	else:
		player.position = Vector2(140, GROUND)
	if chase:
		add_child(chase)
	player.bouquet = Game.has_bouquet()
	player.outfit = "suit" if Game.has_suit() else "pijama"
	for h in hazards:
		h.stage = self
		h.player = player
		world.add_child(h)
		h.setup()

	parts = Particles.new()
	parts.z_index = 19
	add_child(parts)

	fx = Node2D.new()
	fx.z_index = 20
	add_child(fx)

	cam = Camera2D.new()
	cam_smooth = Vector2(clampf(player.position.x + 110.0, 640.0, maxf(640.0, length - 640.0)), _cam_y())
	cam.position = cam_smooth
	add_child(cam)
	cam.make_current()

	var pl := CanvasLayer.new()
	pl.layer = 4
	add_child(pl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/post.gdshader")
	mat.set_shader_parameter("vignette", 0.95 if Game.modifier == "sisli" else (0.5 if indoor else 0.36))
	mat.set_shader_parameter("light_tex", isik.get_texture())
	mat.set_shader_parameter("puddle", 1.0 if theme_id in PUDDLE else 0.0)
	mat.set_shader_parameter("gloss", GLOSS.get(theme_id, 0.0))
	post.material = mat
	apply_fx_settings()
	pl.add_child(post)
	atmosfer = Atmosfer.new()
	atmosfer.z_index = 18
	add_child(atmosfer)
	atmosfer.setup(self)
	isik.sources.append(_moving_lights)
	_update_light()

	# konuşma balonları ve süzülen yazılar: piksel efektinin üstünde net, ama dünyayla birlikte kayar
	talk = CanvasLayer.new()
	talk.layer = 5
	talk.follow_viewport_enabled = true
	add_child(talk)

	var hl := CanvasLayer.new()
	hl.layer = 5
	add_child(hl)
	hud = load("res://scripts/hud.gd").new()
	hud.stage = self
	hl.add_child(hud)


static func girl_look() -> Dictionary:
	return {"facing": -1.0, "hair_style": "long", "hair": Color("7a3b2e"), "shirt": Color("e35d8a"),
		"pants": PxPerson.ROBOT_SKIN.darkened(0.08), "shoe": Color("c0392b"), "skirt": true, "robot": true, "outfit": "elbise"}


# ------------------------------------------------------------ döngü

func _process(delta: float) -> void:
	# süre sayacı gerçek zamanla işler (yavaş çekimden etkilenmez); bitiş animasyonu sayılmaz
	if not finishing:
		var real := delta / maxf(Engine.time_scale, 0.001)
		Game.run_time += real
		stage_t += real
		if not sleeping:
			Game.add_clock(real * Game.CLOCK_RATE)
	var tx := clampf(player.position.x + 110.0, 640.0, maxf(640.0, length - 640.0))
	if cam_lock >= 0.0:
		tx = cam_lock
	var ty := _cam_y()
	if dead:
		tx = player.position.x
		ty = clampf(player.position.y - 70.0, 250.0, 430.0)
	var k := 1.0 - exp(-7.0 * delta)
	cam_smooth = cam_smooth.lerp(Vector2(tx, ty), k)
	# kamerayı sanal piksel ızgarasına oturt: kayarken pikseller titremesin
	cam.position = (cam_smooth / PIX).round() * PIX
	shake *= exp(-9.0 * delta)
	if shake < 0.3:
		shake = 0.0
	cam.offset = (Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake / PIX).round() * PIX

	near_t -= delta
	bug_t -= delta
	light_t -= delta
	if light_t <= 0.0:
		light_t = 0.2
		_update_light()
	_update_post()
	if sleeping:
		_update_sleep(delta)
	if not dead and not finishing and player.alive:
		for rm in room_marks:
			if absf(player.position.x - float(rm["x"]) - 60.0) < 220.0:
				var tip_id: String = {"tunnel": "tunnel", "wall": "wall", "bounce": "bounce", "lift": "lift", "gap": "gap", "steps": "dash"}.get(rm["kind"], "")
				if tip_id != "":
					tip(tip_id)
		florist_wait = maxf(0.0, florist_wait - delta)
		if theme_id == "cicekci" and flowers_got == 0 and player.position.x > 300.0:
			tip("flowers")
		if counter_x > 0.0 and not florist_done and player.position.x > counter_x - 60.0 and florist_wait <= 0.0:
			if theme_id == "cicekci" and flowers_got < 5:
				florist_wait = 2.0
				player.vel.x = -420.0
				say(florist.position + Vector2(0, -130), "Papatya getir, buketi ben yapayım! %d/5" % flowers_got, 1.8)
				Sfx.play("ouch", -8.0)
			else:
				_florist()
		if girl_x > 0.0:
			if player.position.x > girl_x - 150.0:
				_reach_girl()
		elif cabin_x > 0.0:
			if player.position.x > cabin_x - 30.0 and player.on_ground:
				_change_clothes()
		elif player.position.x > exit_x:
			_complete()
	props.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# hızlı tekrar: ölüm anından kısa süre sonra R ile beklemeden yeniden başla
	if dead and not Game.game_over and event.is_action_pressed("restart") and Time.get_ticks_msec() - dead_at > 300:
		get_viewport().set_input_as_handled()
		Sfx.play("select")
		Game.retry_stage()
		return
	if event.is_action_pressed("back") and not dead and not finishing:
		get_viewport().set_input_as_handled()
		pause()
		return
	if (event is InputEventKey or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		if sleeping and sleep_t > 0.4 and not dead:
			_wake()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# pencere odağı kaybolunca oyunu duraklat
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not dead and not finishing and Game.shot == "" and not Game.debug_auto:
		pause()


func pause() -> void:
	if get_tree().paused:
		return
	hud.banner_t = 999.0
	add_child.call_deferred(load("res://scripts/pause_menu.gd").new())
	# HUD duraklatılınca kendini yeniden çizmez: menü açıldıktan sonra bir kez çizdir ki başlık/ipucu arkada kalmasın
	hud.queue_redraw.call_deferred()


func _update_sleep(delta: float) -> void:
	sleep_t += delta
	alarm_t -= delta
	if alarm_t <= 0.0 and sleep_t > 0.8:
		alarm_t = 1.1
		Sfx.play("alarm", -4.0)
	hud.prompt = "Kalkmak için bir düğmeye bas" if Game.using_pad else "Kalkmak için bir tuşa bas"
	if sleep_stage == 0 and sleep_t > 4.5:
		sleep_stage = 1
		say(player.position + Vector2(0, -40), "Beş dakika daha...", 2.6)
	if sleep_stage == 1 and sleep_t > 9.0:
		sleep_stage = 2
		say(player.position + Vector2(0, -40), "Üç dakika...", 2.0)
	if sleep_t > 12.5:
		sleeping = false
		hud.prompt = ""
		hit_player("ertele", "sleep")


## Süre hedefi: bölüm uzunluğuna göre (oda ve tehlike sayısı uzunluğa yansır).
func par_time() -> float:
	return roundf(length / 270.0 * 1.35 + 8.0)


func _finish_stats() -> void:
	Game.record_stage_time(theme_id, stage_t)
	Game.award_medals(theme_id, stage_t, par_time(), clovers_got)


## Katlı bölümlerde kamera oyuncuyla yükselir; düz bölümlerde sabit.
func _cam_y() -> float:
	if floors.is_empty():
		return 360.0
	return clampf(player.position.y - 230.0, top_y - 380.0, 360.0)


func flower_taken(p: Vector2) -> void:
	flowers_got += 1
	Sfx.play("pickup")
	burst(p, "star", 8, Color.WHITE)
	# sayaç HUD'da (sol üst) gösteriliyor; burada tekrar yazmak yerine HUD'daki sayaç parlıyor
	hud.flower_pulse = 0.0
	if flowers_got == 1:
		tip("flowers")


func clover_taken(p: Vector2) -> void:
	clovers_got += 1
	Sfx.play("chime", 0.0, 1.2)
	burst(p, "star", 14, Color("9fe0a8"))
	burst(p, "leaf", 8, Color("3fae5f"))
	float_text(p + Vector2(0, -40), "Uğurlu yonca! %d/3" % clovers_got, Color("9fe0a8"))
	Game.rumble(0.3, 0.0, 0.1)


func bug_taken(p: Vector2) -> void:
	bug_combo = bug_combo + 1 if bug_t > 0.0 else 0
	bug_t = 1.6
	Sfx.play("bug", 0.0, pow(1.0595, mini(bug_combo, 12) * 2))
	burst(p, "spark", 5, Color("ffd166"))
	add_luck(0.05)
	tip("luck")


func add_luck(k: float) -> void:
	if shield or dead:
		return
	luck += k
	if luck < 0.999:
		return
	luck = 0.0
	shield = true
	Sfx.play("chime", 0.0, 1.1)
	burst(player.chest(), "star", 18, Color("ffe28a"))
	float_text(player.position + Vector2(0, -160), "ŞANS KALKANI!", Color("ffe28a"))
	_flash(Color("ffe9a8"), 0.25, 0.3)
	Game.rumble(0.3, 0.2, 0.2)


## Kıl payı kurtuluş: kısa ağır çekim, seri çarpanı ve şans.
func near_miss() -> void:
	if dead or finishing:
		return
	near_combo = near_combo + 1 if near_t > 0.0 else 1
	near_t = 5.0
	float_text(player.position + Vector2(0, -150), "KIL PAYI!" if near_combo == 1 else "KIL PAYI ×%d" % near_combo, Color("8fe8ff"))
	burst(player.chest(), "spark", 8, Color("8fe8ff"))
	Sfx.play("graze", 0.0, 1.0 + 0.08 * mini(near_combo - 1, 6))
	add_luck(0.18 + 0.05 * mini(near_combo - 1, 4))
	# yalnız normal akışta yavaşlat: ipucu ve ölüm yavaşlatmaları bozulmasın
	if is_equal_approx(Engine.time_scale, Game.time_base()):
		Engine.time_scale = 0.35 * Game.time_base()
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_interval(0.14)
		tw.tween_callback(func():
			if not dead and is_equal_approx(Engine.time_scale, 0.35 * Game.time_base()):
				Engine.time_scale = Game.time_base())


## Ölümcül olmayan çukur: geri tırmanırsın, biraz zaman kaybedersin.
func pit_penalty(p: Vector2) -> void:
	Sfx.play("poof")
	shake_cam(4.0)
	Game.add_clock(10)
	float_text(p + Vector2(0, -60), "Geri tırmandın! (+10 dk)", Color("ffb070"))


# ------------------------------------------------------------ öğretici

## İpucunu ilk seferde gösterir. Önemli olanlarda zaman kısa süre yavaşlar ki oyuncu okuyabilsin.
func tip(id: String) -> void:
	if Game.tips_seen.has(id) or Game.debug_auto or dead:
		return
	Game.tips_seen[id] = true
	Game.save()
	hud.show_tip(Game.fill_keys(Game.TIPS[id]))
	if id in ["duck", "falling"]:
		Engine.time_scale = 0.4
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_interval(1.1)
		tw.tween_callback(func():
			if not dead:
				Engine.time_scale = Game.time_base())


# ------------------------------------------------------------ efekt yardımcıları

func shake_cam(amount: float) -> void:
	if amount >= 8.0 and not dead:
		Game.rumble(clampf(amount / 30.0, 0.0, 1.0), clampf(amount / 40.0, 0.0, 0.6), 0.18)
	if not Game.settings["shake"]:
		amount *= 0.15
	shake = maxf(shake, amount)


func burst(pos: Vector2, preset: String, n: int = 10, col: Color = Color.WHITE, dir: Vector2 = Vector2.ZERO) -> void:
	parts.burst(pos, preset, n, col, dir)


## Yere çarpan ağır bir şey: sarsıntı + toz + isteğe bağlı enkaz.
func impact(pos: Vector2, strength: float, debris_col: Color = Color(0, 0, 0, 0)) -> void:
	shake_cam(strength)
	burst(pos, "dust", int(4 + strength * 0.8))
	if debris_col.a > 0.0:
		burst(pos + Vector2(0, -10), "debris", int(4 + strength * 0.5), debris_col)


func post_param(param: String, value) -> void:
	var mat: ShaderMaterial = post.material
	mat.set_shader_parameter(param, value)


## Ayarlardaki "Efektleri azalt": beyaz flaş, renk kayması ve grain kapalı, bloom yarıda.
func reduce_fx() -> bool:
	return Game.get("reduce_fx") == true or Game.settings.get("reduce_fx", false) == true


## Ayar değişince (ör. duraklatma menüsündeki ayarlardan dönünce) post efekti günceller.
func apply_fx_settings() -> void:
	var calm := reduce_fx()
	post_param("bloom", 0.25 if calm else 0.55)
	if calm:
		post_param("aberration", 0.0)
		post_param("flash", Color(1, 1, 1, 0))


## Saatin paletini gökyüzüne, ortam ışığına, gölgelere ve post efektine uygular.
func _update_light() -> void:
	pal = Gun.palette(theme_id)
	sun = Gun.sun_pos(theme_id)
	ambient.color = pal["amb"]
	isik.lamp = pal["lamp"]
	golge.set_sun(sun, 0.2 if indoor else 0.3 * (1.0 - float(pal["night"]) * 0.7))
	if sky:
		sky.apply(pal, sun)
		far_bg.apply(pal)
	post_param("ambient", pal["amb"])
	post_param("shadow_tint", pal["shadow"])
	post_param("sun_col", pal["sun"] if not indoor else Color(1.0, 0.95, 0.86))
	post_param("sun_uv", sun / Vector2(1280, 720))
	post_param("haze", float(HAZE.get(theme_id, 0.06 + 0.24 * float(pal["night"]))))
	post_param("ray", 0.0 if reduce_fx() else float(pal["ray"]))


## Kameraya bağlı post değerleri: zemin çizgisi, birikintilerin dünyadaki yeri, çukurlar.
func _update_post() -> void:
	var xf := get_viewport().canvas_transform
	post_param("ground_uv", (xf * Vector2(0, GROUND)).y / 720.0 if floors.is_empty() else 0.0)
	post_param("cam_x", cam.position.x - 640.0)
	if sky:
		sky.cam_x = cam.position.x
	var ps := PackedVector3Array()
	for h in holes:
		var a := (xf * Vector2(h["x0"], 0)).x / 1280.0
		var b := (xf * Vector2(h["x1"], 0)).x / 1280.0
		if b > 0.0 and a < 1.0 and ps.size() < 6:
			ps.append(Vector3(a, b, 0.5 if theme_id in Geo.WATER else 0.0))
	post_param("pit_n", ps.size())
	if ps.size() > 0:
		ps.resize(6)
		post_param("pits", ps)


## Hareket eden ışıklar: antenin ucu, yoncalar, kıvılcımlar ve ışık saçan tehlikeler.
func _moving_lights(l: Isik) -> void:
	if player.alive and player.visible:
		l.spot(player.position + Vector2(0, -80.0 if not player.ducking else -40.0), 190.0, Color("ffe28a") if shield else Color("bfe8ff"), 0.6 if shield else 0.36)
		if player.dash_t > 0.0:
			l.spot(player.chest(), 220.0, Color("ff7a9c"), 0.8)
	for b in geo.bugs:
		if not b["taken"]:
			l.spot(b["p"], 60.0, Color("ffc05a"), 0.55)
	for c in geo.clovers:
		if not c["taken"]:
			l.spot(c["p"], 120.0, Color("6dff9a"), 0.5 + 0.12 * sin(geo.tt * 4.0))
	for f in geo.flowers:
		if not f["taken"]:
			l.spot(f["p"], 90.0, Color("fff3c0"), 0.35)
	for p in parts.parts:
		if p["shape"] == "streak" or p["shape"] == "star":
			l.spot(p["p"], 46.0, p["col"], 0.5 * (1.0 - float(p["t"]) / float(p["life"])))
	for h in hazards:
		if h.has_method("lights"):
			h.lights(l)
	if stealth:
		stealth.lights(l)
	if boss:
		boss.lights(l)


func is_over_pit(x: float) -> bool:
	for h in holes:
		if x > float(h["x0"]) and x < float(h["x1"]):
			return true
	return false


func _flash(col: Color, a: float, dur: float) -> void:
	if reduce_fx():
		return
	post_param("flash", Color(col, a))
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(func(v: float): post_param("flash", Color(col, v)), a, 0.0, dur)


func _wake() -> void:
	sleeping = false
	hud.prompt = ""
	player.sleeping = false
	player.control = true
	player.position = Vector2(260, 520)
	player.vel = Vector2(260, -420)
	player.on_ground = false
	burst(Vector2(180, 520), "dust", 10, Color(1, 1, 1, 0.8))
	Sfx.play("wake")
	say(player.position + Vector2(40, -120), "Günaydın dünya!", 1.6)
	# ilk kez oynayan uzun ipucunu görür; sonrakilerde (ve otomatik testte) kısa kontrol hatırlatması
	if Game.tips_seen.has("move") or Game.debug_auto:
		hud.show_hint("%s / %s ile yürü  ·  %s ile zıpla" % [Game.label("left"), Game.label("right"), Game.label("jump")])
	tip("move")


func _florist() -> void:
	florist_done = true
	player.control = false
	player.vel.x = 0.0
	var line := "Tektaş, en parlağından!" if theme_id == "kuyumcu" else "Buyrun, en güzelinden!"
	say(florist.position + Vector2(0, -130), line, 1.8)
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(_take_item)


func _take_item() -> void:
	player.control = true
	Sfx.play("chime")
	if theme_id == "kuyumcu":
		ring_taken = true
		burst(player.position + Vector2(20, -70), "star", 14, Color.WHITE)
		burst(player.position + Vector2(20, -70), "spark", 12, Art.YELLOW)
		Sfx.play("ding", -4.0)
		float_text(player.position + Vector2(0, -150), "Tektaş alındı!", Color("bfe8ff"))
		say(player.position + Vector2(0, -130), "Cebimde. Cebimde. Tamam, cebimde.", 1.8)
		return
	player.bouquet = true
	burst(player.position + Vector2(20, -70), "star", 10, Color("ff9ec4"))
	burst(player.position + Vector2(20, -70), "leaf", 8, Color("e2445c"))
	float_text(player.position + Vector2(0, -150), "Buket alındı!", Color("ff9ec4"))


## Mağaza bölümünün sonu: kabine gir, perde kapanır, pijamalar uçar, takım elbiseyle çık.
func _change_clothes() -> void:
	finishing = true
	_finish_stats()
	player.control = false
	player.vel = Vector2.ZERO
	player.position.x = cabin_x
	var tw := create_tween()
	tw.tween_callback(_cabin_close)
	tw.tween_interval(0.35)
	tw.tween_callback(say.bind(Vector2(cabin_x, GROUND - 290), "Bu pantolon dar mı?", 1.0))
	for i in 4:
		tw.tween_callback(_cabin_rustle.bind(i))
		tw.tween_interval(0.3)
	tw.tween_callback(say.bind(Vector2(cabin_x, GROUND - 290), "Tamam, oldu!", 0.9))
	tw.tween_interval(0.45)
	tw.tween_callback(_cabin_open)
	tw.tween_interval(1.5)
	tw.tween_callback(Game.stage_cleared)


func _cabin_close() -> void:
	player.visible = false
	cabin_state = 1
	Sfx.play("door")


func _cabin_rustle(i: int) -> void:
	cabin_shake = 1.0
	Sfx.play("poof", -6.0, 1.0 + i * 0.1)
	burst(Vector2(cabin_x, GROUND - 250), "debris", 4, Color("8fb8e8"))
	burst(Vector2(cabin_x, GROUND - 250), "leaf", 3, Color.WHITE)


func _cabin_open() -> void:
	cabin_state = 2
	player.outfit = "suit"
	player.visible = true
	player.facing = 1.0
	player.pose = "up"
	burst(player.position + Vector2(0, -70), "star", 16, Art.YELLOW)
	burst(player.position + Vector2(0, -70), "confetti", 24)
	Sfx.play("chime")
	float_text(player.position + Vector2(0, -160), "Takım elbise giyildi!", Art.YELLOW)
	hud.banner("Bölüm tamam!", "Artık tam bir damat adayı gibisin.", 1.6)


func _reach_girl() -> void:
	finishing = true
	_finish_stats()
	player.control = false
	player.vel.x = 0.0
	say(girl.position + Vector2(0, -130), "Sonunda geldin!", 1.4)
	burst(girl.position + Vector2(-70, -120), "confetti", 40)
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(Game.stage_cleared)


## Boss yenilip zemin indikten sonra bölüm biter.
func finish_boss() -> void:
	if not finishing:
		_complete()


func _complete() -> void:
	finishing = true
	_finish_stats()
	player.control = false
	player.auto_walk = true
	Sfx.play("pickup")
	burst(player.position + Vector2(0, -80), "confetti", 34, Color.WHITE, Vector2(0.4, 0))
	hud.banner("Bölüm tamam!", "Hâlâ hayattasın. Şimdilik.", 1.6)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(Game.stage_cleared)


# ------------------------------------------------------------ çukurlar

func add_hole(x0: float, x1: float, hz: Node) -> void:
	holes.append({"x0": x0, "x1": x1, "hz": hz})


func hole_at(x: float) -> Dictionary:
	for h in holes:
		if x > float(h["x0"]) + 8.0 and x < float(h["x1"]) - 8.0:
			return h
	return {}


func fell_in_hole(h: Dictionary) -> void:
	var hz = h["hz"]
	if is_instance_valid(hz):
		hz.on_fall()


# ------------------------------------------------------------ ölüm

func hit_player(id: String, style: String = "squash", data: Dictionary = {}) -> bool:
	if not player.alive or finishing:
		return false
	if player.invuln > 0.0 or Game.debug_god:
		return false
	if shield:
		shield = false
		player.invuln = 1.5
		player.shock = 0.8
		burst(player.chest(), "star", 22, Color("ffe28a"))
		shake_cam(7.0)
		_flash(Color("ffe28a"), 0.4, 0.3)
		float_text(player.position + Vector2(0, -150), "Şansın seni korudu!", Color("ffe28a"))
		Sfx.play("clank", -2.0, 1.5)
		Sfx.play("chime")
		Game.rumble(0.5, 0.3, 0.2)
		return false
	var cat: String = Game.DEATHS[id]["c"]
	var used := Game.use_charm(cat)
	if used != "":
		tip("charm")
		player.invuln = 1.5
		player.shock = 0.8
		var cc: Color = Game.CHARMS[used]["col"]
		burst(player.position + Vector2(0, -70), "star", 12, cc.lightened(0.3))
		shake_cam(5.0)
		_flash(Color.WHITE, 0.35, 0.25)
		float_text(player.position + Vector2(0, -150), "%s seni kurtardı!" % Game.CHARMS[used]["n"], Art.YELLOW)
		Sfx.play("chime")
		Game.rumble(0.5, 0.2, 0.2)
		return false
	player.die(style, data)
	_death_fx(style)
	Game.rumble(0.6, 1.0, 0.45)
	_on_death(id)
	return true


func _on_death(id: String) -> void:
	dead = true
	dead_at = Time.get_ticks_msec()
	hud.prompt = ""
	hud.banner_t = 999.0
	var is_new := Game.register_death(id)
	Sfx.play("scratch")
	Sfx.duck(true)
	# daha önce görülmüş ölüm: kısa yavaşlama ve küçük kart
	var quick := not is_new and not Game.game_over
	Engine.time_scale = 0.03
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(0.09)
	tw.tween_callback(func(): Engine.time_scale = 0.3)
	tw.tween_property(cam, "zoom", Vector2(1.35, 1.35), 0.3 if quick else 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var pt := create_tween()
	pt.set_ignore_time_scale(true)
	pt.set_parallel(true)
	pt.tween_method(func(v: float): post_param("sat", v), 1.0, 0.3, 0.9)
	pt.tween_method(func(v: float): post_param("vignette", v), 0.3, 0.6, 0.9)
	if not reduce_fx():
		pt.tween_method(func(v: float): post_param("aberration", v), 2.5, 0.0, 0.6)
	tw.tween_callback(_slowmo_end)
	tw.tween_interval(0.45 if quick else 1.25)
	tw.tween_callback(_show_death.bind(id, is_new, quick))


func _death_fx(style: String) -> void:
	var c := player.position + Vector2(0, -50)
	shake_cam(14.0)
	_flash(Color.WHITE, 0.55, 0.3)
	match style:
		"squash":
			burst(player.position, "dust", 18)
			burst(c, "star", 8)
		"burn", "zap":
			burst(c, "spark", 26)
			burst(c, "smoke", 12)
		"slip", "trip":
			burst(player.position, "dust", 12)
			burst(c + Vector2(0, -20), "star", 7)
		"launch", "sneeze":
			burst(c, "star", 10)
			burst(player.position, "dust", 10)
		"fall":
			burst(player.position, "dust", 14)
		_:
			burst(c, "star", 8)


func _slowmo_end() -> void:
	Engine.time_scale = Game.time_base()
	Sfx.play("sad", 2.0)


func _show_death(id: String, is_new: bool, quick: bool = false) -> void:
	var ds: CanvasLayer = load("res://scripts/death_screen.gd").new()
	ds.death_id = id
	ds.is_new = is_new
	ds.compact = quick
	add_child(ds)


# ------------------------------------------------------------ efektler

func say(pos: Vector2, text: String, dur: float = 1.6) -> void:
	var b: Node2D = load("res://scripts/bubble.gd").new()
	b.text = text
	b.life = dur
	b.position = pos
	talk.add_child(b)


func float_text(pos: Vector2, text: String, col: Color) -> void:
	var f: Node2D = load("res://scripts/float_text.gd").new()
	f.text = text
	f.color = col
	f.position = pos
	talk.add_child(f)


func _draw_props() -> void:
	if idx == 0:
		# komodin + çalar saat
		var p := Vector2(345, GROUND)
		props.draw_rect(Rect2(p.x - 32, p.y - 70, 64, 70), Color("9b6b43"))
		props.draw_rect(Rect2(p.x - 32, p.y - 74, 64, 8), Color("b98559"))
		props.draw_rect(Rect2(p.x - 20, p.y - 48, 40, 4), Color("7a5232"))
		var shake := 0.0
		if sleeping and fmod(sleep_t, 1.1) < 0.45:
			shake = sin(sleep_t * 70.0) * 3.0
		var c := p + Vector2(shake, -92)
		Art.circle(props, c + Vector2(-12, -14), 7, Color("d64545"))
		Art.circle(props, c + Vector2(12, -14), 7, Color("d64545"))
		Art.circle(props, c, 17, Art.INK)
		Art.circle(props, c, 14, Color.WHITE)
		props.draw_line(c, c + Vector2(0, -9), Art.INK, 2.0)
		props.draw_line(c, c + Vector2(6, 2), Art.INK, 2.0)
		if sleeping and fmod(sleep_t, 1.1) < 0.45:
			Art.text(props, c + Vector2(20, -22), "DIRRR!", 16, Color("d64545"), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 3, Color.WHITE)
	if counter_x > 0.0:
		var x := counter_x
		_draw_counter(x, Color("7a4a68") if theme_id == "kuyumcu" else Color("9b6b43"))
		if theme_id == "kuyumcu":
			Art.rrect(props, Rect2(x + 30, GROUND - 150, 110, 42), 6, Color(0.75, 0.9, 1.0, 0.35))
			if not ring_taken:
				Art.ring_box(props, Vector2(x + 58, GROUND - 112), 1.0)
			Art.text(props, Vector2(x + 20, GROUND - 42), "KUYUMCU", 22, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_CENTER, 190, true)
		else:
			if not florist_done:
				Art.bouquet(props, Vector2(x + 70, GROUND - 112))
			Art.text(props, Vector2(x + 20, GROUND - 42), "ÇİÇEK", 22, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_CENTER, 190, true)
	if cabin_x > 0.0:
		_draw_cabin()


## Dükkân tezgâhı: kasalı, çıtalı ahşap gövde ve tabela.
func _draw_counter(x: float, wood: Color) -> void:
	var dark := wood.darkened(0.3)
	var b := Rect2(x + 20, GROUND - 100, 190, 100)
	props.draw_rect(b.grow(2), Art.INK)
	props.draw_rect(b, wood)
	for i in 3:
		var p := Rect2(b.position.x + 8 + i * 60, b.position.y + 16, 54, 72)
		props.draw_rect(p, dark)
		props.draw_rect(p.grow(-4), wood.darkened(0.1))
		props.draw_rect(Rect2(p.position + Vector2(4, p.size.y - 6), Vector2(p.size.x - 8, 2)), wood.lightened(0.2))
	props.draw_rect(Rect2(b.position.x, b.end.y - 8, b.size.x, 8), dark)
	props.draw_rect(Rect2(x + 40, GROUND - 66, 150, 34), Art.INK)
	props.draw_rect(Rect2(x + 42, GROUND - 64, 146, 30), dark)
	props.draw_rect(Rect2(x + 10, GROUND - 112, 210, 16), Art.INK)
	props.draw_rect(Rect2(x + 12, GROUND - 110, 206, 12), wood.lightened(0.18))
	props.draw_rect(Rect2(x + 12, GROUND - 110, 206, 2), wood.lightened(0.45))
	Px.icon(props, "kasa", Vector2(x + 176, GROUND - 129), Art.PIX)


func _draw_cabin() -> void:
	cabin_shake = maxf(0.0, cabin_shake - get_process_delta_time() * 4.0)
	var x := cabin_x + sin(Time.get_ticks_msec() * 0.06) * 5.0 * cabin_shake
	var top := GROUND - 260.0
	Art.rrect(props, Rect2(x - 80, top - 40, 160, 46), 8, Color("6b4430"))
	Art.text(props, Vector2(x - 80, top - 8), "KABİN", 24, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_CENTER, 160, true)
	props.draw_rect(Rect2(x - 76, top + 6, 152, 254), Color("efe2d0"))
	props.draw_rect(Rect2(x - 80, top + 6, 160, 6), Color("8a8f99"))
	if cabin_state == 0:
		# içeride askıda bekleyen takım elbise
		props.draw_line(Vector2(x, top + 30), Vector2(x, top + 52), Color("8a8f99"), 2.0)
		props.draw_set_transform(Vector2(x, top + 110), 0.0, Vector2(0.9, 0.9))
		Art.poly(props, [Vector2(-26, -50), Vector2(26, -50), Vector2(30, 60), Vector2(-30, 60)], Color("2c3550"))
		Art.poly(props, [Vector2(-9, -50), Vector2(9, -50), Vector2(0, -16)], Color.WHITE)
		Art.poly(props, [Vector2(-3, -46), Vector2(3, -46), Vector2(4, -26), Vector2(0, -20), Vector2(-4, -26)], Color("d6334a"))
		props.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cw := 72.0 if cabin_state == 1 else 22.0
	var cur := Color("c0392b")
	for side in [-1.0, 1.0]:
		var x0: float = x + side * 74.0
		var x1: float = x0 - side * cw
		Art.poly(props, [Vector2(x0, top + 10), Vector2(x1, top + 10), Vector2(x1 + side * 6.0, GROUND - 6), Vector2(x0, GROUND - 6)], cur)
		for i in 3:
			var fx: float = lerpf(x0, x1, (i + 0.5) / 3.0)
			props.draw_line(Vector2(fx, top + 14), Vector2(fx, GROUND - 10), cur.darkened(0.2), 2.0)
