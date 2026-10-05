extends Node2D
## Final: önce İstanbul manzaralı rıhtımdan eve yürür, kapıyı çalar; sevgilisi kapıyı açar, sarılırlar
## ve içeri girerler. Sonra terasta çiçeği verir, diz çöker, tektaşı açar ve evlenme teklif eder.
## İki sahne de zaman çizelgesiyle oynatılır.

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
## "house": rıhtımdan eve varış, "terrace": teklif
var scene := "house"
var ht := 0.0
var knocked := false
var door_opened := false
var house_hugged := false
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
	if scene == "house":
		_house_process(delta)
		queue_redraw()
		ui_draw.queue_redraw()
		return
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
	_tick_hearts(delta)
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


func _tick_hearts(delta: float) -> void:
	for h in hearts:
		h["t"] = float(h["t"]) + delta
		h["v"] = h["v"] + Vector2(0, 60) * delta
		h["p"] = h["p"] + h["v"] * delta
	hearts = hearts.filter(func(h): return float(h["t"]) < 3.0)


func _draw() -> void:
	if scene == "house":
		_draw_house()
		return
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
	var boy := {"robot": true, "facing": 1.0, "phase": tt * 9.0, "swing": 1.0 if walking else 0.0, "outfit": "suit", "look": Game.look["suit"],
		"hair": Player.HAIR, "bouquet": not gave, "pose": pose, "happy": hugged}
	if kneeling:
		boy["ring_box"] = clampf((tt - T_OPEN) * 3.0, 0.0, 1.0)
	Art.xform(self, Vector2(boy_x, GROUND - 56 * S + (20.0 * S if kneeling else 0.0)), 0.0, Vector2(S, S))
	Art.person(self, boy)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)

	for h in hearts:
		var a := 1.0 - float(h["t"]) / 3.0
		Art.heart(self, h["p"], float(h["s"]), Color(0.93, 0.28, 0.4, a))
	if tt < 0.8:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 1.0 - tt / 0.8))

	# konuşmalar
	if tt > 4.0 and tt < 7.4:
		Art.bubble(self, Vector2(girl_x, GROUND - 170), "Gel, manzara terastan daha güzel.", 22)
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


# ------------------------------------------------------------ 1. sahne: eve varış

## Rıhtım panoraması (ev_panorama.png, 1290x360 -> dünyada 2580x720); kamera robotu izler.
const PANO_W := 2360.0
const HG := 684.0
const DOOR_X := 2090.0
const STOP_X := 2050.0
const H_WALK := 300.0
const H_KNOCK := 0.5
const H_OPEN := 2.0
const H_HUG := 4.6
const H_IN := 7.0
const H_END := 8.6

var arrive_t := -1.0


func _house_process(delta: float) -> void:
	ht += delta
	var bx := _house_boy_x()
	if bx >= STOP_X and arrive_t < 0.0:
		arrive_t = ht
	var at := ht - arrive_t if arrive_t >= 0.0 else -1.0
	if at > H_KNOCK and not knocked:
		knocked = true
		Sfx.play("thump", 0.0, 1.2)
	if at > H_OPEN and not door_opened:
		door_opened = true
		Sfx.play("door")
	if at > H_HUG and not house_hugged:
		house_hugged = true
		Sfx.play("kiss")
		_heart_burst(_cam_pos(Vector2(DOOR_X - 40.0, HG - 110.0)), 18, 180, 300)
	_tick_hearts(delta)
	if at > H_END:
		scene = "terrace"
		hearts.clear()


func _house_boy_x() -> float:
	var bx := minf(120.0 + ht * H_WALK, STOP_X)
	var at := ht - arrive_t if arrive_t >= 0.0 else -1.0
	if at > H_HUG:
		bx = STOP_X + 10.0
	if at > H_IN:
		bx = STOP_X + 10.0 + (at - H_IN) * 120.0
	return bx


func _cam_x() -> float:
	return clampf(_house_boy_x() - 520.0, 0.0, PANO_W - 1280.0)


func _cam_pos(p: Vector2) -> Vector2:
	return p - Vector2(_cam_x(), 0)


func _draw_house() -> void:
	var cx := _cam_x()
	var tint := Color.WHITE
	if when == "aksam":
		tint = Color(0.88, 0.76, 0.95)
	elif when == "gece":
		tint = Color(0.35, 0.38, 0.65)
	if not _ai("ev_panorama", Vector2(PANO_W * 0.5 - cx, 720.0), tint):
		draw_rect(Rect2(0, 0, 1280, 720), Color("f07a6a"))
	var at := ht - arrive_t if arrive_t >= 0.0 else -1.0
	_draw_home(Vector2(DOOR_X - cx, HG), at, tint)

	var bx := _house_boy_x()
	var walking := bx < STOP_X or at > H_IN
	var boy := {"robot": true, "facing": 1.0, "phase": ht * 9.0, "swing": 1.0 if walking else 0.0, "outfit": "suit",
		"look": Game.look["suit"], "hair": Player.HAIR, "bouquet": true, "pose": "hug" if at > H_HUG and at < H_IN else "normal",
		"happy": at > H_HUG}
	var fade_in := clampf((at - H_IN) / 0.8, 0.0, 1.0) if at > H_IN else 0.0
	# kapıdaki sevgili
	if at > H_OPEN + 0.4:
		var girl := Stage.girl_look()
		girl["happy"] = true
		girl["pose"] = "hug" if at > H_HUG else "up"
		girl["phase"] = ht * 8.0
		var gx := DOOR_X + 4.0 - cx
		if at > H_IN:
			gx += (at - H_IN) * 60.0
		girl["tint"] = Color(1, 1, 1, 1.0 - fade_in)
		Art.xform(self, Vector2(gx, HG - 56 * S), 0.0, Vector2(S, S))
		Art.person(self, girl)
	boy["tint"] = Color(1, 1, 1, 1.0 - fade_in * 0.9)
	Art.xform(self, Vector2(bx - cx, HG - 56 * S), 0.0, Vector2(S, S))
	Art.person(self, boy)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	for h in hearts:
		var a := 1.0 - float(h["t"]) / 3.0
		Art.heart(self, h["p"], float(h["s"]), Color(0.93, 0.28, 0.4, a))

	# konuşmalar
	var top := HG - 200.0
	if at > H_KNOCK and at < H_OPEN:
		Art.bubble(self, Vector2(bx - cx, top), "Tık tık tık.", 22)
	if at > H_OPEN + 0.5 and at < H_OPEN + 2.0:
		var greet: String = {"gun": "Tam zamanında! Devrelerin neden yanık kokuyor?", "aksam": "Gün batımı dedin, güneş gitti!", "gece": "Saat kaç biliyor musun?!"}[when]
		Art.bubble(self, Vector2(DOOR_X - cx, top - 10), greet, 22)
	if at > H_OPEN + 2.0 and at < H_HUG + 0.2:
		Art.bubble(self, Vector2(bx - cx, top), "Uzun hikâye. Evren diye biri var...", 22)
	if at > H_HUG + 0.4 and at < H_IN:
		Art.bubble(self, Vector2(DOOR_X - cx, top - 10), "Anlatırsın. Gel içeri.", 22)
	# terasa geçmeden kararır
	if at > H_END - 0.8:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, clampf((at - (H_END - 0.8)) / 0.8, 0.0, 1.0)))


## Rıhtım kenarında cumbalı ahşap İstanbul evi. base: kapının alt ortası (ekran).
func _draw_home(base: Vector2, at: float, tint: Color) -> void:
	var wall := Color("c98b5e") * tint
	var dark := Color("6b3f2a") * tint
	var trim := Color("f1e3c8") * tint
	var x0 := base.x - 150.0
	var w := 320.0
	var y_top := base.y - 360.0
	# gövde ve ahşap kaplama çizgileri
	draw_rect(Rect2(x0, y_top, w, 360), wall)
	for i in 24:
		draw_rect(Rect2(x0, y_top + 10 + i * 15, w, 2), Color(0, 0, 0, 0.12))
	# cumba (çıkma)
	draw_rect(Rect2(x0 - 24, y_top + 40, w + 48, 130), wall.darkened(0.06))
	draw_rect(Rect2(x0 - 24, y_top + 166, w + 48, 8), dark)
	for i in 4:
		var wx := x0 - 6 + i * 88.0
		draw_rect(Rect2(wx, y_top + 62, 56, 80), trim)
		draw_rect(Rect2(wx + 5, y_top + 67, 46, 70), Color("ffcf7a") * tint)
		draw_rect(Rect2(wx + 26, y_top + 67, 4, 70), trim)
	# çatı
	Art.poly(self, [Vector2(x0 - 50, y_top + 4), Vector2(x0 + w + 50, y_top + 4), Vector2(x0 + w * 0.5, y_top - 90)], Color("8c3b2a") * tint)
	draw_rect(Rect2(x0 - 50, y_top, w + 100, 8), dark)
	# alt kat penceresi (kapının sağında)
	draw_rect(Rect2(x0 + 220, base.y - 170, 70, 90), trim)
	draw_rect(Rect2(x0 + 226, base.y - 164, 58, 78), Color("ffcf7a") * tint)
	# kapı: açılınca içerideki sıcak ışık görünür
	var door := Rect2(base.x - 40, base.y - 150, 80, 150)
	draw_rect(door.grow(6), trim)
	draw_rect(door, Color("ffe2a8") * tint)
	var open := clampf((at - H_OPEN) / 0.5, 0.0, 1.0) if at >= 0.0 else 0.0
	var dw := door.size.x * (1.0 - open * 0.85)
	draw_rect(Rect2(door.position, Vector2(dw, door.size.y)), dark)
	if open < 0.5:
		Art.circle(self, door.position + Vector2(dw - 12, 82), 4, Color("e0b44a") * tint)
	# kapı önü ışığı ve basamak
	if open > 0.0:
		Art.poly(self, [door.position + Vector2(0, 150), door.position + Vector2(80, 150), door.position + Vector2(130, 190), door.position + Vector2(-50, 190)], Color(1, 0.85, 0.5, 0.25 * open))
	draw_rect(Rect2(base.x - 60, base.y - 4, 120, 10), Color("8a8580") * tint)
	# kapı lambası ve numara
	Art.circle(self, Vector2(base.x + 62, base.y - 170), 30, Color(1, 0.85, 0.4, 0.2))
	Art.circle(self, Vector2(base.x + 62, base.y - 170), 8, Color("ffe08a"))
	Art.text(self, Vector2(base.x - 60, base.y - 176), "No: 7", 14, trim, HORIZONTAL_ALIGNMENT_CENTER, 120, true)
