class_name Stage
extends Node2D
## Bir bölüm: tehlikeleri rastgele seçip dizer, oyuncuyu, kamerayı ve ölüm akışını yönetir.

const GROUND := 600.0
const CEIL := 70.0

const POOLS := {
	"yatak": ["lego", "kedi", "dolap", "kablo", "vantilator"],
	"apartman": ["kaygan", "teyze", "velet", "cop"],
	"sokak": ["piyano", "rogar", "muz", "guvercin", "otobus", "scooter", "yaprak"],
	"pazar": ["karpuz", "domates", "kasa", "muz", "guvercin", "scooter"],
	"park": ["kaz", "frizbi", "yildirim", "ari"],
	"metro": ["turnike", "yolcu", "kaygan", "kablo", "muz"],
	"cicekci": ["hapsirik", "kaktus", "etobur", "kedi"],
	"kopru": ["olta", "kosucu", "marti", "yildirim", "scooter", "gokta"],
	"son": ["marti", "gokta", "cihuahua"],
}
const PICKS := {"yatak": 4, "apartman": 4, "sokak": 5, "pazar": 5, "park": 4, "metro": 4, "cicekci": 4, "kopru": 4, "son": 3}
const FORCED := {"son": ["trafik"]}
const INDOOR := ["yatak", "apartman", "metro", "cicekci"]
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
}

var idx := 0
var theme_id := ""
var indoor := false
var length := 3000.0
var min_x := 30.0
var max_x := 3000.0
var exit_x := 2800.0
var counter_x := -1.0
var girl_x := -1.0

var player: Player
var cam: Camera2D
var hud: Control
var world: Node2D
var fx: Node2D
var parts: Particles
var post: ColorRect
var shake := 0.0
var props: Node2D
var florist: Node2D
var girl: Node2D
var holes: Array = []
var hazards: Array = []
var avoid: Array = []

var finishing := false
var dead := false
var dead_at := 0
var sleeping := false
var sleep_t := 0.0
var sleep_stage := 0
var alarm_t := 0.0
var florist_done := false


func _ready() -> void:
	idx = Game.stage_index
	theme_id = Game.STAGES[idx]["id"]
	indoor = theme_id in INDOOR
	_layout()
	_build()
	Sfx.music("main")
	Sfx.duck(false)
	hud.banner("BÖLÜM %d · %s" % [idx + 1, Game.STAGES[idx]["name"]], Game.STAGES[idx]["flavor"])


func _layout() -> void:
	var pool: Array = POOLS[theme_id].duplicate()
	pool.shuffle()
	var kinds: Array = pool.slice(0, PICKS[theme_id])
	if not Game.force_kinds.is_empty():
		kinds = Game.force_kinds.duplicate()
	for k in FORCED.get(theme_id, []):
		kinds.insert(randi() % (kinds.size() + 1), k)
	var x := 720.0 if idx == 0 else 520.0
	for k in kinds:
		var script: Script = load("res://scripts/hazards/%s.gd" % KIND_SCRIPT[k])
		var h: Hazard = script.new()
		h.configure(k)
		h.position = Vector2(x + 200.0, GROUND)
		hazards.append(h)
		avoid.append(Vector2(x, x + h.seg_w + 200.0))
		x += h.seg_w + 240.0
	if theme_id == "cicekci":
		counter_x = x + 160.0
		x = counter_x + 440.0
	if theme_id == "son":
		girl_x = x + 360.0
		x = girl_x + 260.0
	length = x + 320.0
	exit_x = length - 230.0
	max_x = length - 40.0


func _build() -> void:
	if not indoor:
		var sky_layer := CanvasLayer.new()
		sky_layer.layer = -10
		add_child(sky_layer)
		var sky: Control = load("res://scripts/sky.gd").new()
		sky.theme_id = theme_id
		sky_layer.add_child(sky)
		var far: Node2D = load("res://scripts/bg.gd").new()
		far.setup(self, "far")
		far.z_index = -8
		add_child(far)
	var bg: Node2D = load("res://scripts/bg.gd").new()
	bg.setup(self, "main")
	bg.z_index = -5
	add_child(bg)

	var npc_script: Script = load("res://scripts/npc.gd")
	if counter_x > 0.0:
		florist = npc_script.new()
		florist.opts = {"facing": -1.0, "hair_style": "long", "hair": Color("c98a2b"), "shirt": Color("5fae7e"), "pants": Color("3b5b4a"), "skirt": true}
		florist.position = Vector2(counter_x + 110.0, GROUND - 30.0)
		florist.z_index = -3
		add_child(florist)
	props = Node2D.new()
	props.z_index = -2
	add_child(props)
	props.draw.connect(_draw_props)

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
	if idx > Game.stage_pos("cicekci"):
		player.bouquet = true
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
	cam.position = Vector2(clampf(player.position.x + 110.0, 640.0, maxf(640.0, length - 640.0)), 360.0)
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
	mat.set_shader_parameter("vignette", 0.32 if indoor else 0.24)
	mat.set_shader_parameter("warmth", 1.0 if theme_id in ["kopru", "son"] else 0.0)
	post.material = mat
	pl.add_child(post)

	var hl := CanvasLayer.new()
	hl.layer = 5
	add_child(hl)
	hud = load("res://scripts/hud.gd").new()
	hud.stage = self
	hl.add_child(hud)


static func girl_look() -> Dictionary:
	return {"facing": -1.0, "hair_style": "long", "hair": Color("7a3b2e"), "shirt": Color("e35d8a"),
		"pants": Art.SKIN.darkened(0.05), "shoe": Color("c0392b"), "skirt": true}


# ------------------------------------------------------------ döngü

func _process(delta: float) -> void:
	var tx := clampf(player.position.x + 110.0, 640.0, maxf(640.0, length - 640.0))
	var ty := 360.0
	if dead:
		tx = player.position.x
		ty = clampf(player.position.y - 70.0, 250.0, 430.0)
	var k := 1.0 - exp(-7.0 * delta)
	cam.position = cam.position.lerp(Vector2(tx, ty), k)
	shake *= exp(-9.0 * delta)
	if shake < 0.3:
		shake = 0.0
	cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake

	if sleeping:
		_update_sleep(delta)
	if not dead and not finishing and player.alive:
		if counter_x > 0.0 and not florist_done and player.position.x > counter_x - 60.0:
			_florist()
		if girl_x > 0.0:
			if player.position.x > girl_x - 150.0:
				_reach_girl()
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
	if event is InputEventKey and event.pressed and not event.echo:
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
	add_child(load("res://scripts/pause_menu.gd").new())


func _update_sleep(delta: float) -> void:
	sleep_t += delta
	alarm_t -= delta
	if alarm_t <= 0.0 and sleep_t > 0.8:
		alarm_t = 1.1
		Sfx.play("alarm", -4.0)
	hud.prompt = "Kalkmak için bir tuşa bas"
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


# ------------------------------------------------------------ efekt yardımcıları

func shake_cam(amount: float) -> void:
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


func _flash(col: Color, a: float, dur: float) -> void:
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


func _florist() -> void:
	florist_done = true
	player.control = false
	player.vel.x = 0.0
	say(florist.position + Vector2(0, -130), "Buyrun, en güzelinden!", 1.8)
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(_take_bouquet)


func _take_bouquet() -> void:
	player.bouquet = true
	player.control = true
	burst(player.position + Vector2(20, -70), "star", 10, Color("ff9ec4"))
	burst(player.position + Vector2(20, -70), "leaf", 8, Color("e2445c"))
	Sfx.play("chime")
	float_text(player.position + Vector2(0, -150), "Buket alındı!", Color("ff9ec4"))


func _reach_girl() -> void:
	finishing = true
	player.control = false
	player.vel.x = 0.0
	say(girl.position + Vector2(0, -130), "Sonunda geldin!", 1.4)
	burst(girl.position + Vector2(-70, -120), "confetti", 40)
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(Game.stage_cleared)


func _complete() -> void:
	finishing = true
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
	if player.invuln > 0.0:
		return false
	var cat: String = Game.DEATHS[id]["c"]
	var used := Game.use_charm(cat)
	if used != "":
		player.invuln = 1.5
		player.shock = 0.8
		var cc: Color = Game.CHARMS[used]["col"]
		burst(player.position + Vector2(0, -70), "star", 12, cc.lightened(0.3))
		shake_cam(5.0)
		_flash(Color.WHITE, 0.35, 0.25)
		float_text(player.position + Vector2(0, -150), "%s seni kurtardı!" % Game.CHARMS[used]["n"], Art.YELLOW)
		Sfx.play("chime")
		return false
	player.die(style, data)
	_death_fx(style)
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
	Engine.time_scale = 1.0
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
	fx.add_child(b)


func float_text(pos: Vector2, text: String, col: Color) -> void:
	var f: Node2D = load("res://scripts/float_text.gd").new()
	f.text = text
	f.color = col
	f.position = pos
	fx.add_child(f)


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
		Art.rrect(props, Rect2(x + 20, GROUND - 100, 190, 100), 6, Color("9b6b43"))
		props.draw_rect(Rect2(x + 12, GROUND - 108, 206, 12), Color("c48c5c"))
		props.draw_rect(Rect2(x + 150, GROUND - 140, 46, 32), Color("5a5f6b"))
		props.draw_rect(Rect2(x + 156, GROUND - 136, 34, 12), Color("9fe0a8"))
		if not florist_done:
			Art.bouquet(props, Vector2(x + 70, GROUND - 112), 1.3)
		Art.text(props, Vector2(x + 30, GROUND - 40), "ÇİÇEK", 22, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
