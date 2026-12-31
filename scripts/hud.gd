extends Control
## Oyun içi arayüz: bölüm adı, ölüm sayacı, tılsımlar, uyarılar, başlık bandı.

const HINT_DUR := 7.0

var stage: Stage
var banner_t := 0.0
var banner_dur := 3.0
var banner_title := ""
var banner_sub := ""
var prompt := ""
var warns: Array = []
var tt := 0.0
var tip_text := ""
var tip_t := 99.0
## Bölüm 1 ilk kontrol ipucu (her turda kısa süre); boşsa gösterilmez.
var hint := ""
var hint_t := 99.0
## Papatya sayacı yeni arttığında kısa vurgu.
var flower_pulse := 99.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func banner(title: String, sub: String, dur: float = 2.4) -> void:
	banner_title = title
	banner_sub = sub
	banner_dur = dur
	banner_t = 0.0


func show_tip(text: String) -> void:
	tip_text = text
	tip_t = 0.0


func show_hint(text: String) -> void:
	hint = text
	hint_t = 0.0


func hide_hint() -> void:
	if hint_t < HINT_DUR - 0.5:
		hint_t = HINT_DUR - 0.5


func warn(side: int) -> void:
	warns.append({"side": side, "t": 0.0})


func _process(delta: float) -> void:
	tt += delta
	banner_t += delta
	tip_t += delta / maxf(Engine.time_scale, 0.001)
	hint_t += delta
	# oyuncu yürümeye başladıysa hatırlatma erken kaybolsun
	if hint_t < HINT_DUR and stage and stage.player and stage.player.position.x > 900.0:
		hide_hint()
	flower_pulse += delta
	for w in warns:
		w["t"] = float(w["t"]) + delta
	warns = warns.filter(func(w): return float(w["t"]) < 1.1)
	queue_redraw()


func _draw() -> void:
	var label := "BÖLÜM %d/%d · %s" % [Game.stage_index + 1, Game.route.size(), Game.cur()["name"]]
	var lw := Art.text_width(label, 20, true)
	Art.panel(self, Rect2(16, 14, lw + 32, 40))
	Art.text(self, Vector2(32, 42), label, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	# saat: güneş, gün batımına doğru yol alır; yoncalar aynı panelde
	var late := Game.clock > Game.SUNSET
	var cw := 300.0
	var cx0 := 640 - cw * 0.5
	Art.panel(self, Rect2(cx0, 14, cw, 58))
	Px.icon(self, "clock", Vector2(cx0 + 26, 36), 3.0, Color("ffb0a0") if late else Color.WHITE)
	Art.text(self, Vector2(cx0 + 44, 46), Game.fmt_clock(Game.clock), 26, Color("ff9a8a") if late else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in 3:
		var got := i < stage.clovers_got
		Px.icon(self, "clover" if got else "clover_off", Vector2(cx0 + cw - 92 + i * 34, 36), 3.0, Color(1, 1, 1, 1.0 if got else 0.55))
	var prog := clampf((Game.clock - 450.0) / (Game.SUNSET - 450.0), 0.0, 1.0)
	var bar := Rect2(cx0 + 14, 60, cw - 28, 4)
	for i in 24:
		# şeridin rengi günün kendi rengi: sabah pembesi, öğle mavisi, gün batımı
		var pal := Gun.at(lerpf(450.0, Game.SUNSET, i / 23.0))
		draw_rect(Rect2(bar.position.x + bar.size.x * i / 24.0, bar.position.y, bar.size.x / 24.0 + 0.5, 4), (pal["mid"] as Color) if i / 24.0 <= prog else Color(1, 1, 1, 0.14))
	var sx := roundf((bar.position.x + bar.size.x * prog) / 2.0) * 2.0
	draw_rect(Rect2(sx - 5, 55, 10, 14), Color("ffcf5a"))
	draw_rect(Rect2(sx - 7, 57, 14, 10), Color("ffcf5a"))
	draw_rect(Rect2(sx - 3, 57, 4, 4), Color("fff4cf"))
	Art.text(self, Vector2(0, 92), Game.fmt_time(Game.run_time), 15, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 4, Color(Art.INK, 0.7))
	_luck_bar(Rect2(16, 62, 214, 34))
	if stage.theme_id == "cicekci" and not stage.florist_done:
		# sayaç yalnız burada; oyuncunun üstünde tekrar yazılmıyor, artınca kısa sarı vurgu
		var hot := flower_pulse < 0.6
		Art.panel(self, Rect2(16, 146, 150, 34), Art.PANEL, Art.YELLOW if hot else Art.PANEL_LINE)
		Px.icon(self, "daisy", Vector2(38, 163 - (2.0 if hot else 0.0)), 3.0)
		Art.text(self, Vector2(54, 171), "Papatya %d/5" % stage.flowers_got, 17, Art.YELLOW if hot else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if Game.modifier != "":
		Art.text(self, Vector2(0, 140), Game.MODIFIERS[Game.modifier]["n"], 15, Color("ffb070"), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 4, Art.INK)

	var dl := "× %d" % Game.run_deaths
	var dw := Art.text_width(dl, 24, true)
	Art.panel(self, Rect2(1264 - dw - 70, 14, dw + 70, 40))
	Px.icon(self, "skull", Vector2(1264 - dw - 44, 34), 3.0)
	Art.text(self, Vector2(1264 - dw - 22, 43), dl, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	var slots := 1 if Game.mode == "tek" else Game.MAX_LIVES
	var hw := slots * 30.0 + 20.0
	Art.panel(self, Rect2(1264 - hw, 62, hw, 34))
	for i in slots:
		var full := i < Game.lives
		var hc := Vector2(1264 - hw + 25 + i * 30, 80)
		if full and Game.lives == 1 and int(tt * 3.0) % 2 == 0:
			hc.y -= 2.0
		Px.icon(self, "heart" if full else "heart_empty", hc, 3.0)
	if Game.mode == "tek":
		Art.text(self, Vector2(1264 - hw - 100, 85), "TEK CAN", 15, Art.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 90, true)

	# hikâye eşyaları: takım elbise, tektaş, buket
	var have := {"suit": stage.player.outfit == "suit", "ring": Game.has_ring() or stage.ring_taken, "bouquet": stage.player.bouquet}
	var qx := 1264.0 - 3 * 36.0 - 10.0
	Art.panel(self, Rect2(qx - 8, 104, 3 * 36.0 + 16.0, 40))
	var qi := 0
	for q in ["suit", "ring", "bouquet"]:
		Art.quest_icon(self, q, Vector2(qx + 18 + qi * 36, 124), have[q])
		qi += 1

	# tılsımlar: yalnız simge ve adet
	var x := 16.0
	for id in Game.CHARMS:
		var n := int(Game.charms.get(id, 0))
		if n <= 0:
			continue
		var w := 38.0 if n == 1 else 66.0
		Art.panel(self, Rect2(x, 104, w, 36))
		Art.charm_icon(self, id, Vector2(x + 19, 122), 12)
		if n > 1:
			Art.text(self, Vector2(x + 36, 128), "×%d" % n, 16, Color.WHITE)
		x += w + 6.0

	# duraklatınca geçici katmanlar (başlık, ipucu, uyarı, istem) menünün arkasından görünmesin
	if get_tree().paused:
		return

	if stage.boss:
		stage.boss.hud(self)
	var calm := stage.reduce_fx()
	for wr in warns:
		var side: int = wr["side"]
		var wt: float = wr["t"]
		# 2 Hz yanıp sönme (eskiden 4 Hz); efektleri azalt açıkken sabit
		if calm or int(wt * 4.0) % 2 == 0:
			var cx := 50.0 if side < 0 else 1230.0
			var c := Vector2(cx, 430)
			Art.poly(self, [c + Vector2(0, -34), c + Vector2(32, 24), c + Vector2(-32, 24)], Color("e0564a"))
			Art.poly(self, [c + Vector2(0, -24), c + Vector2(23, 18), c + Vector2(-23, 18)], Art.YELLOW)
			Art.text(self, c + Vector2(-20, 16), "!", 30, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 40, true)

	# başlık: HUD'un hemen altında ince bant, oyun alanının ortasını kapatmaz
	if banner_t < banner_dur:
		var a := clampf(minf(banner_t * 4.0, (banner_dur - banner_t) * 2.5), 0.0, 1.0)
		var slide := (1.0 - minf(1.0, banner_t * 4.0)) * -16.0
		var bw := clampf(maxf(Art.text_width(banner_title, 30, true), Art.text_width(banner_sub, 17)) + 72.0, 420.0, 1000.0)
		var bx := 640.0 - bw * 0.5
		var by := 154.0 + slide
		Art.panel(self, Rect2(bx, by, bw, 72), Art.PANEL, Color("8a6d4a"), a * 0.92)
		Art.text(self, Vector2(bx, by + 34), banner_title, 30, Color(Art.YELLOW, a), HORIZONTAL_ALIGNMENT_CENTER, bw, true, 6, Color(Art.INK, a))
		Art.text(self, Vector2(bx, by + 60), banner_sub, 17, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, bw)

	if tip_t < 4.5:
		var ta := clampf(minf(tip_t * 4.0, (4.5 - tip_t) * 2.0), 0.0, 1.0)
		var w := minf(Art.text_width(tip_text, 22, true) + 90.0, 1180.0)
		var r := Rect2(640 - w * 0.5, 600 + (1.0 - ta) * 20.0, w, 54)
		Art.panel(self, r, Art.PANEL, Art.YELLOW, ta)
		Art.circle(self, r.position + Vector2(30, 27), 14, Color(Art.YELLOW, ta))
		Art.text(self, r.position + Vector2(16, 37), "?", 24, Color(Art.INK, ta), HORIZONTAL_ALIGNMENT_CENTER, 28, true)
		Art.text(self, r.position + Vector2(56, 35), tip_text, 22, Color(1, 1, 1, ta), HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	if hint != "" and hint_t < HINT_DUR and tip_t >= 4.5:
		var ha := clampf(minf(hint_t * 4.0, (HINT_DUR - hint_t) * 2.0), 0.0, 1.0)
		var hw2 := Art.text_width(hint, 22, true) + 48.0
		var hr := Rect2(640 - hw2 * 0.5, 620 + (1.0 - ha) * 16.0, hw2, 48)
		Art.panel(self, hr, Art.PANEL, Art.YELLOW, ha)
		Art.text(self, hr.position + Vector2(0, 32), hint, 22, Color(1, 1, 1, ha), HORIZONTAL_ALIGNMENT_CENTER, hw2, true)

	if prompt != "":
		var pa := 0.55 + 0.45 * sin(tt * 5.0)
		Art.text(self, Vector2(0, 660), prompt, 30, Color(1, 1, 1, pa), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 8, Art.INK)


## Şans göstergesi: uğur böceği ve on dilim; dolunca kalkan yazısı parlar.
func _luck_bar(r: Rect2) -> void:
	var on := stage.shield
	var pulse := 0.5 + 0.5 * sin(tt * 6.0)
	Art.panel(self, r, Art.PANEL, Color("ffe28a").lerp(Color("ff9a3c"), pulse) if on else Art.PANEL_LINE)
	var c := r.position + Vector2(20, 17)
	draw_rect(Rect2(c + Vector2(-8, -6), Vector2(16, 12)), Color("e8323c"))
	draw_rect(Rect2(c + Vector2(-6, -8), Vector2(12, 16)), Color("e8323c"))
	draw_rect(Rect2(c + Vector2(6, -4), Vector2(4, 8)), Color.WHITE)
	for d in [Vector2(-6, -2), Vector2(0, -6), Vector2(0, 2)]:
		draw_rect(Rect2(c + d, Vector2(4, 4)), Art.INK)
	if on:
		Art.text(self, r.position + Vector2(38, 23), "ŞANS KALKANI", 17, Color("ffe28a"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		return
	for i in 10:
		var k := clampf(stage.luck * 10.0 - i, 0.0, 1.0)
		var seg := Rect2(r.position + Vector2(38 + i * 17, 11), Vector2(14, 12))
		draw_rect(seg, Color(1, 1, 1, 0.12))
		if k > 0.0:
			draw_rect(Rect2(seg.position, Vector2(roundf(14 * k / 2.0) * 2.0, 12)), Color("e8323c").lerp(Color("ffd166"), i / 9.0))
			draw_rect(Rect2(seg.position, Vector2(roundf(14 * k / 2.0) * 2.0, 3)), Color(1, 1, 1, 0.35))
