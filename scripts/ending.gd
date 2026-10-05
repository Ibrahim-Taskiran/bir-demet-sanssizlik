extends Node2D
## Final: gün batımında çiçeği verir, diz çöker, tektaşı açar ve evlenme teklif eder. Zaman çizelgesiyle oynatılır.

const GROUND := 560.0
const S := 1.3

# zaman çizelgesi (saniye)
const T_GIVE := 7.6
const T_GAVE := 8.8
const T_KNEEL := 11.0
const T_OPEN := 11.8
const T_ASK := 12.3
const T_YES := 16.0
const T_STAND := 17.2
const T_HUG := 17.9
const T_PANEL := 19.5
const T_UI := 21.0
const T_PIANO := 24.0

var tt := 0.0
var hearts: Array = []
var gave := false
var opened := false
var said_yes := false
var hugged := false
var ui: Control
var ui_draw: Node2D
var shown_ui := false
var piano_y := -200.0
var piano_done := false
var parts: Particles
var fw_t := 0.0
var new_record := false
## Varış saatine göre: "gun" (gün batımı), "aksam" (alacakaranlık), "gece"
var when := "gun"


func _ai(n: String, bottom: Vector2, mod: Color = Color.WHITE) -> bool:
	var t := Art.tex(n)
	if t:
		Art.sprite(self, t, bottom, mod)
	return t != null


func _ready() -> void:
	Sfx.duck(false)
	Sfx.music("love")
	parts = Particles.new()
	add_child(parts)
	ui = Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	add_child(ui)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	ui.add_child(box)
	var again := Button.new()
	again.text = "Yeniden Oyna"
	again.pressed.connect(func(): Game.new_run())
	box.add_child(again)
	var menu := Button.new()
	menu.text = "Ana Menü"
	menu.pressed.connect(Game.goto_title)
	box.add_child(menu)
	box.reset_size()
	box.position = Vector2((1280.0 - box.size.x) * 0.5, 620)
	Game.pixelate(self, ui)
	ui_draw = Node2D.new()
	ui.get_parent().add_child(ui_draw)
	ui.get_parent().move_child(ui_draw, 0)
	ui_draw.draw.connect(func(): _draw_ui(ui_draw))
	new_record = Game.last_run_record
	if Game.clock > Game.SUNSET + 120.0:
		when = "gece"
	elif Game.clock > Game.SUNSET:
		when = "aksam"


func _heart_burst(at: Vector2, n: int, spread: float, up: float) -> void:
	for i in n:
		hearts.append({"p": at, "v": Vector2(randf_range(-spread, spread), randf_range(-up, -up * 0.4)), "t": 0.0, "s": randf_range(8, 20)})


func _process(delta: float) -> void:
	tt += delta
	if tt > T_GAVE and not gave:
		gave = true
		Sfx.play("chime")
		_heart_burst(Vector2(760, 420), 14, 160, 320)
	if tt > T_OPEN and not opened:
		opened = true
		Sfx.play("ding")
		parts.burst(Vector2(740, 470), "star", 14, Color.WHITE)
	if tt > T_YES and not said_yes:
		said_yes = true
		Sfx.play("kiss")
		Sfx.play("chime", 2.0)
		parts.burst(Vector2(800, 400), "confetti", 90)
		_heart_burst(Vector2(800, 430), 30, 260, 420)
	if tt > T_HUG and not hugged:
		hugged = true
		_heart_burst(Vector2(800, 420), 16, 200, 300)
	if hugged and fmod(tt, 0.35) < delta:
		hearts.append({"p": Vector2(800 + randf_range(-40, 40), 400), "v": Vector2(randf_range(-60, 60), randf_range(-160, -80)), "t": 0.0, "s": randf_range(8, 14)})
	# havai fişek
	if said_yes:
		fw_t -= delta
		if fw_t <= 0.0:
			fw_t = randf_range(0.5, 1.0)
			var col: Color = [Color("ffd166"), Color("ff7aa8"), Color("7cc3ff"), Color("9fe0a8")][randi() % 4]
			var fp := Vector2(randf_range(150, 1130), randf_range(70, 230))
			parts.burst(fp, "spark", 34, col)
			parts.burst(fp, "star", 6, col.lightened(0.4))
			Sfx.play("pop", -10.0, randf_range(0.6, 0.9))
	for h in hearts:
		h["t"] = float(h["t"]) + delta
		h["v"] = h["v"] + Vector2(0, 60) * delta
		h["p"] = h["p"] + h["v"] * delta
	hearts = hearts.filter(func(h): return float(h["t"]) < 3.0)
	if tt > T_UI and not shown_ui:
		shown_ui = true
		ui.visible = true
		ui.get_child(0).get_child(0).grab_focus()
	if tt > T_PIANO and not piano_done:
		piano_y += 1400.0 * delta
		if piano_y >= GROUND - 170.0:
			piano_y = GROUND - 170.0
			piano_done = true
			Sfx.play("crash", -14.0)
			parts.burst(Vector2(150, piano_y), "dust", 8)
	queue_redraw()
	ui_draw.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back"):
		Game.goto_title()


func _draw() -> void:
	# 1. Gökyüzü ve Arka Plan Panoraması (once_sonra_final.png hedefi birebir)
	var tint := Color.WHITE
	if when == "aksam":
		tint = Color(0.88, 0.76, 0.95)
	elif when == "gece":
		tint = Color(0.35, 0.38, 0.65)

	# Hedef teras gün batımı panoraması: 640x280 -> 1280x560 (GROUND'a oturur)
	if not _ai("teras_panorama", Vector2(640, GROUND), tint):
		var top := Color("4b3f7a")
		var mid := Color("f07a6a")
		var bot := Color("ffc07a")
		if when == "aksam":
			top = Color("2b2550")
			mid = Color("7a4a7a")
			bot = Color("c07a7a")
		elif when == "gece":
			top = Color("0e0d24")
			mid = Color("1e1e44")
			bot = Color("3a3460")
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 320), Vector2(0, 320)]), PackedColorArray([top, top, mid, mid]))
		draw_polygon(PackedVector2Array([Vector2(0, 320), Vector2(1280, 320), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([mid, mid, bot, bot]))
		_ai("teras_istanbul", Vector2(440, GROUND - 44))

	# Gece ise ay ve yıldızlar
	if when == "gece":
		Art.circle(self, Vector2(260, 140), 70, Color(1, 1, 0.9, 0.12))
		Art.circle(self, Vector2(260, 140), 46, Color("f5f0d0"))
		Art.circle(self, Vector2(278, 128), 40, Color("0e0d24"))
		for i in 20:
			Art.circle(self, Vector2(fmod(i * 137.0, 1280.0), fmod(i * 53.0, 220.0)), 1.5, Color(1, 1, 1, 0.3 + 0.3 * sin(tt * 2.0 + i)))

	# uzaktaki piyano şakası
	if tt > T_PIANO:
		var px := 150.0
		draw_rect(Rect2(px - 18, piano_y - 26, 36, 22), Color("231c26"))
		draw_rect(Rect2(px - 14, piano_y - 16, 28, 4), Color("f5f0e6"))
		if piano_done:
			Art.text(self, Vector2(40, 420), "...uzakta bir yerde bir piyano düştü.", 22, Color(1, 1, 1, 0.7))

	# 2. Teras zemin karoları
	if not Art.tile(self, "teras_karo", Rect2(0, GROUND, 1280, 160)):
		draw_rect(Rect2(0, GROUND, 1280, 160), Color("a79eb0"))
	draw_rect(Rect2(0, GROUND, 1280, 4), Color(1, 1, 1, 0.35))

	# 3. Teras taş balustrad / korkuluk (tüm ekran boyunca açık manzara, 1280px)
	Art.nine(self, "teras_korkuluk", Rect2(0, GROUND - 48, 1280, 48), 4)

	# 4. Viktoryen döküm teras lambası ve sıcak amber parıltı (once_sonra_final.png hedefi)
	var lx := 1150.0
	Art.circle(self, Vector2(lx, GROUND - 190), 90, Color(1, 0.85, 0.4, 0.16))
	Art.circle(self, Vector2(lx, GROUND - 190), 45, Color(1, 0.92, 0.6, 0.28))
	if not _ai("teras_lamba_victorian", Vector2(lx, GROUND)):
		_ai("teras_lamba", Vector2(lx, GROUND))

	# 5. Zengin güllü saksılar (korkuluk boyunca dizili)
	var pots := [1220.0, 1060.0, 480.0, 120.0]
	for px_pos in pots:
		if not _ai("teras_saksi_lush", Vector2(px_pos, GROUND)):
			_ai("teras_saksi", Vector2(px_pos, GROUND))

	# karakterler
	var boy_x := minf(-60.0 + tt * 250.0, 690.0)
	var walking := boy_x < 690.0
	var girl_x := 900.0
	if tt > 2.0:
		girl_x = maxf(830.0, 900.0 - (tt - 2.0) * 120.0)
	if tt > T_STAND:
		boy_x = minf(690.0 + (tt - T_STAND) * 160.0, 792.0)
		walking = boy_x < 792.0
	var kneeling := tt > T_KNEEL and tt < T_STAND
	var pose := "normal"
	if tt > T_GIVE and tt < T_KNEEL - 0.6:
		pose = "give"
	if kneeling:
		pose = "kneel"
	if hugged:
		pose = "hug"
	var girl := Stage.girl_look()
	girl["bouquet"] = gave and not said_yes
	girl["happy"] = gave and (tt < T_ASK + 1.0 or said_yes)
	girl["pose"] = "normal" if not gave else "give"
	if tt > T_ASK + 0.6 and not said_yes:
		girl["pose"] = "cheeks"
		girl["shock"] = true
	if said_yes:
		girl["pose"] = "hug" if hugged else "up"
		girl["bouquet"] = true
	girl["phase"] = tt * 8.0
	girl["swing"] = 1.0 if tt > 2.0 and girl_x > 830.0 else 0.0
	var gy := GROUND - 56 * S
	if said_yes and not hugged:
		gy -= absf(sin((tt - T_YES) * 9.0)) * 18.0
	Art.xform(self, Vector2(girl_x, gy), 0.0, Vector2(S, S))
	Art.person(self, girl)
	var boy := {"facing": 1.0, "phase": tt * 9.0, "swing": 1.0 if walking else 0.0, "outfit": "suit", "look": Game.look["suit"],
		"hair": Player.HAIR, "bouquet": not gave, "pose": pose, "happy": hugged}
	if kneeling:
		boy["ring_box"] = clampf((tt - T_OPEN) * 3.0, 0.0, 1.0)
	Art.xform(self, Vector2(boy_x, GROUND - 56 * S + (20.0 * S if kneeling else 0.0)), 0.0, Vector2(S, S))
	Art.person(self, boy)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)

	for h in hearts:
		var a := 1.0 - float(h["t"]) / 3.0
		Art.heart(self, h["p"], float(h["s"]), Color(0.93, 0.28, 0.4, a))

	# konuşmalar
	if tt > 3.2 and tt < 5.4:
		var greet: String = {"gun": "Tam zamanında! Saçların neden yanık kokuyor?", "aksam": "Gün batımı dedin, güneş gitti!", "gece": "Saat kaç biliyor musun?!"}[when]
		Art.bubble(self, Vector2(girl_x, GROUND - 170), greet, 22)
	if tt > 5.6 and tt < 7.6:
		Art.bubble(self, Vector2(boy_x, GROUND - 170), "Uzun hikâye...", 22)
	# kızın ölüm sayısına tepkisi (varsa) ve ardından çiçeğe tepkisi
	var react := ""
	if Game.run_deaths == 0:
		react = "Bu sefer hiç mi?"
	elif Game.run_deaths > 30:
		react = "Sigortan hâlâ geçerli mi?"
	elif Game.run_deaths > 10:
		react = "...yine mi?"
	var flowers_at := 9.4 if react == "" else 10.6
	if tt > 7.6 and tt < (9.8 if react == "" else 9.4):
		var line := "Sadece %d kez öldüm." % Game.run_deaths if Game.run_deaths > 0 else "Bir kere bile ölmedim!"
		Art.bubble(self, Vector2(boy_x, GROUND - 170), line, 22)
	if react != "" and tt > 9.4 and tt < 10.6:
		Art.bubble(self, Vector2(girl_x, GROUND - 190), react, 22)
	if tt > flowers_at and tt < flowers_at + 1.6:
		Art.bubble(self, Vector2(girl_x, GROUND - 190), "Çok güzeller!", 22)
	if tt > T_ASK and tt < T_ASK + 2.6:
		Art.bubble(self, Vector2(boy_x + 20, GROUND - 150), "Benimle evlenir misin?", 24)
	if tt > T_ASK + 2.8 and tt < T_YES:
		Art.bubble(self, Vector2(girl_x, GROUND - 190), "...", 26)
	if tt > T_YES and tt < T_YES + 2.0:
		Art.bubble(self, Vector2(girl_x, GROUND - 210), "EVET! EVET! EVET!", 28)
	if tt > T_HUG + 0.3 and tt < T_HUG + 2.4:
		var last: String = {"gun": "İyi ki geldin.", "aksam": "Mumlar bitti ama ben buradayım.", "gece": "(esner) Rüyamda da geç kalıyordun."}[when]
		Art.bubble(self, Vector2(girl_x - 20, GROUND - 200), last, 22)


## Sonuç paneli piksel katmanının üstünde net çizilir.
func _draw_ui(ci: CanvasItem) -> void:
	if tt > T_PANEL:
		var a2 := minf(1.0, (tt - T_PANEL) * 1.2)
		Art.rrect(ci, Rect2(340, 24, 600, 286), 24, Color(0.12, 0.08, 0.16, 0.72 * a2))
		Art.text(ci, Vector2(340, 104), "MUTLU SON", 64, Color(Art.YELLOW, a2), HORIZONTAL_ALIGNMENT_CENTER, 600, true, 12, Color(Art.INK, a2))
		var lines := ["Bu turdaki ölüm: %d" % Game.run_deaths]
		if Game.mode == "tek":
			lines = ["TEK CANLA EVET ALDIN! Efsanesin."]
		lines.append("Süre: %s%s" % [Game.fmt_time(Game.run_time), "   YENİ REKOR!" if new_record else ""])
		lines.append("Varış: %s  %s" % [Game.fmt_clock(Game.clock), {"gun": "(tam gün batımında!)", "aksam": "(biraz geç kaldın)", "gece": "(yıldızların altında)"}[when]])
		var fav := Game.most_common_death()
		if fav != "":
			lines.append("En çok öldüren: %s (%d kez)" % [Game.DEATHS[fav]["t"], int(Game.run_log[fav])])
		lines.append("Ölüm albümü: %d/%d" % [Game.unlocked_count(), Game.DEATHS.size()])
		for i in lines.size():
			var col := Color(1, 1, 1, a2)
			if i == 1 and new_record:
				col = Color(Art.YELLOW, a2)
			Art.text(ci, Vector2(340, 148 + i * 30), lines[i], 22, col, HORIZONTAL_ALIGNMENT_CENTER, 600)
