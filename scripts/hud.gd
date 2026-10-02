extends Control
## Oyun içi arayüz: bölüm adı, ölüm sayacı, tılsımlar, uyarılar, başlık bandı.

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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func banner(title: String, sub: String, dur: float = 3.2) -> void:
	banner_title = title
	banner_sub = sub
	banner_dur = dur
	banner_t = 0.0


func show_tip(text: String) -> void:
	tip_text = text
	tip_t = 0.0


func warn(side: int) -> void:
	warns.append({"side": side, "t": 0.0})


func _process(delta: float) -> void:
	tt += delta
	banner_t += delta
	tip_t += delta / maxf(Engine.time_scale, 0.001)
	for w in warns:
		w["t"] = float(w["t"]) + delta
	warns = warns.filter(func(w): return float(w["t"]) < 1.1)
	queue_redraw()


func _draw() -> void:
	var label := "BÖLÜM %d/%d · %s" % [Game.stage_index + 1, Game.route.size(), Game.cur()["name"]]
	var lw := Art.text_width(label, 20, true)
	Art.rrect(self, Rect2(16, 14, lw + 32, 40), 12, Color(0.1, 0.07, 0.15, 0.6))
	Art.text(self, Vector2(32, 42), label, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	# saat: gün batımına kalan zaman
	var late := Game.clock > Game.SUNSET
	var cw := 230.0
	Art.rrect(self, Rect2(640 - cw * 0.5, 14, cw, 52), 14, Color(0.1, 0.07, 0.15, 0.6))
	var sun_c := Vector2(640 - cw * 0.5 + 26, 36)
	Art.circle(self, sun_c, 10, Color("ff9a5a") if late else Art.YELLOW)
	Art.text(self, Vector2(640 - cw * 0.5 + 44, 46), Game.fmt_clock(Game.clock), 26, Color("ff9a8a") if late else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	Art.text(self, Vector2(640 - cw * 0.5 + 130, 34), "gün batımı", 13, Color(1, 1, 1, 0.6))
	Art.text(self, Vector2(640 - cw * 0.5 + 130, 50), "19:00", 15, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var prog := clampf((Game.clock - 450.0) / (Game.SUNSET - 450.0), 0.0, 1.0)
	Art.rrect(self, Rect2(640 - cw * 0.5 + 12, 58, cw - 24, 4), 2, Color(1, 1, 1, 0.15))
	Art.rrect(self, Rect2(640 - cw * 0.5 + 12, 58, (cw - 24) * prog, 4), 2, Color("ff9a5a") if prog > 0.85 else Art.YELLOW)
	Art.text(self, Vector2(0, 86), Game.fmt_time(Game.run_time), 15, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 3, Color(0, 0, 0, 0.4))
	# yonca sayacı
	for i in 3:
		var cc := Vector2(600 + i * 40, 110)
		var got := i < stage.clovers_got
		var ca := 1.0 if got else 0.25
		for k in 4:
			var ang := k * PI * 0.5 + PI * 0.25
			Art.circle(self, cc + Vector2(cos(ang), sin(ang)) * 5.0, 5.0, Color(0.25, 0.68, 0.37, ca))
		Art.circle(self, cc, 2.0, Color(0.7, 0.95, 0.7, ca))
	if stage.theme_id == "cicekci" and not stage.florist_done:
		Art.rrect(self, Rect2(16, 104, 150, 34), 10, Color(0.1, 0.07, 0.15, 0.55))
		Art.circle(self, Vector2(36, 121), 9, Color.WHITE)
		Art.circle(self, Vector2(36, 121), 4, Color("ffd35a"))
		Art.text(self, Vector2(54, 129), "Papatya %d/5" % stage.flowers_got, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if Game.modifier != "":
		Art.text(self, Vector2(0, 140), Game.MODIFIERS[Game.modifier]["n"], 15, Color("ffb070"), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 4, Art.INK)

	var dl := "× %d" % Game.run_deaths
	var dw := Art.text_width(dl, 24, true)
	Art.rrect(self, Rect2(1264 - dw - 70, 14, dw + 70, 40), 12, Color(0.1, 0.07, 0.15, 0.6))
	Art.skull(self, Vector2(1264 - dw - 44, 32), 12, Color("f5f0e6"))
	Art.text(self, Vector2(1264 - dw - 22, 43), dl, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	var slots := 1 if Game.mode == "tek" else Game.MAX_LIVES
	var hw := slots * 30.0 + 20.0
	Art.rrect(self, Rect2(1264 - hw, 62, hw, 34), 10, Color(0.1, 0.07, 0.15, 0.55))
	for i in slots:
		var full := i < Game.lives
		var hc := Vector2(1264 - hw + 25 + i * 30, 80)
		if full and Game.lives == 1 and int(tt * 3.0) % 2 == 0:
			hc.y -= 2.0
		Art.heart(self, hc, 10, Color("e2445c") if full else Color(1, 1, 1, 0.18))
	if Game.mode == "tek":
		Art.text(self, Vector2(1264 - hw - 100, 85), "TEK CAN", 15, Art.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 90, true)

	# hikâye eşyaları: takım elbise, tektaş, buket
	var have := {"suit": stage.player.outfit == "suit", "ring": Game.has_ring() or stage.ring_taken, "bouquet": stage.player.bouquet}
	var qx := 1264.0 - 3 * 36.0 - 10.0
	Art.rrect(self, Rect2(qx - 8, 104, 3 * 36.0 + 16.0, 40), 12, Color(0.1, 0.07, 0.15, 0.55))
	var qi := 0
	for q in ["suit", "ring", "bouquet"]:
		Art.quest_icon(self, q, Vector2(qx + 18 + qi * 36, 124), have[q])
		qi += 1

	var x := 18.0
	for id in Game.CHARMS:
		var n := int(Game.charms.get(id, 0))
		if n <= 0:
			continue
		var nm: String = Game.CHARMS[id]["n"]
		if n > 1:
			nm += " ×%d" % n
		var w := Art.text_width(nm, 15) + 50.0
		Art.rrect(self, Rect2(x, 62, w, 34), 10, Color(0.1, 0.07, 0.15, 0.55))
		Art.charm_icon(self, id, Vector2(x + 18, 79), 12)
		Art.text(self, Vector2(x + 38, 85), nm, 15, Color.WHITE)
		x += w + 8.0

	for wr in warns:
		var side: int = wr["side"]
		var wt: float = wr["t"]
		if int(wt * 8.0) % 2 == 0:
			var cx := 50.0 if side < 0 else 1230.0
			var c := Vector2(cx, 430)
			Art.poly(self, [c + Vector2(0, -34), c + Vector2(32, 24), c + Vector2(-32, 24)], Color("e0564a"))
			Art.poly(self, [c + Vector2(0, -24), c + Vector2(23, 18), c + Vector2(-23, 18)], Art.YELLOW)
			Art.text(self, c + Vector2(-20, 16), "!", 30, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 40, true)

	if banner_t < banner_dur:
		var a := clampf(minf(banner_t * 3.0, (banner_dur - banner_t) * 2.0), 0.0, 1.0)
		var slide := (1.0 - minf(1.0, banner_t * 3.0)) * -40.0
		var bw := clampf(maxf(Art.text_width(banner_title, 44, true), Art.text_width(banner_sub, 22)) + 90.0, 640.0, 1240.0)
		var bx := 640.0 - bw * 0.5
		Art.rrect(self, Rect2(bx, 190 + slide, bw, 130), 22, Color(0.1, 0.07, 0.15, 0.7 * a))
		Art.text(self, Vector2(bx, 250 + slide), banner_title, 44, Color(Art.YELLOW, a), HORIZONTAL_ALIGNMENT_CENTER, bw, true, 8, Color(Art.INK, a))
		Art.text(self, Vector2(bx, 296 + slide), banner_sub, 22, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, bw)

	if tip_t < 4.5:
		var ta := clampf(minf(tip_t * 4.0, (4.5 - tip_t) * 2.0), 0.0, 1.0)
		var w := minf(Art.text_width(tip_text, 22, true) + 90.0, 1180.0)
		var r := Rect2(640 - w * 0.5, 600 + (1.0 - ta) * 20.0, w, 54)
		Art.rrect(self, r.grow(3), 18, Color(Art.YELLOW, ta))
		Art.rrect(self, r, 16, Color(0.1, 0.07, 0.15, 0.92 * ta))
		Art.circle(self, r.position + Vector2(30, 27), 14, Color(Art.YELLOW, ta))
		Art.text(self, r.position + Vector2(16, 37), "?", 24, Color(Art.INK, ta), HORIZONTAL_ALIGNMENT_CENTER, 28, true)
		Art.text(self, r.position + Vector2(56, 35), tip_text, 22, Color(1, 1, 1, ta), HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	if prompt != "":
		var pa := 0.55 + 0.45 * sin(tt * 5.0)
		Art.text(self, Vector2(0, 660), prompt, 30, Color(1, 1, 1, pa), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 8, Art.INK)
