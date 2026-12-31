extends Node2D
## Rota haritası: sıradaki yolculuk bölümünü ya da taksiyi seç. Saat ve gün batımı burada görünür.

const CW := 330.0
const CH := 300.0

var opts: Array = []
var sel := 0
var hover := -1
var picked := -1
var tt := 0.0


func _ready() -> void:
	Sfx.duck(false)
	Sfx.play("pickup")
	opts = Game.leg_options()
	opts.append("taksi")


func _card_rect(i: int) -> Rect2:
	var gap := 36.0
	var x0 := (1280.0 - (CW * opts.size() + gap * (opts.size() - 1))) * 0.5
	return Rect2(x0 + i * (CW + gap), 250, CW, CH)


func _process(delta: float) -> void:
	tt += delta
	hover = -1
	var m := get_global_mouse_position()
	for i in opts.size():
		if _card_rect(i).has_point(m):
			hover = i
			sel = i
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if picked >= 0 or tt < 0.4:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hover >= 0:
		_pick(hover)
	elif event.is_action_pressed("left"):
		sel = (sel + opts.size() - 1) % opts.size()
		Sfx.play("select")
	elif event.is_action_pressed("right"):
		sel = (sel + 1) % opts.size()
		Sfx.play("select")
	elif event.is_action_pressed("confirm") or event.is_action_pressed("jump"):
		_pick(sel)


func _pick(i: int) -> void:
	picked = i
	Sfx.play("chime")
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(Game.choose_leg.bind(opts[i]))


func _draw() -> void:
	# kağıt harita zemini
	draw_rect(Rect2(0, 0, 1280, 720), Color("2b2233"))
	Art.rrect(self, Rect2(30, 20, 1220, 680), 28, Color("f3e6c8"))
	for i in 30:
		var p := Vector2(fmod(i * 173.0, 1180.0) + 50.0, fmod(i * 89.0, 600.0) + 60.0)
		Art.circle(self, p, 30 + (i % 4) * 10, Color(0.85, 0.75, 0.55, 0.12))
	Art.text(self, Vector2(0, 84), "NEREDEN GİDELİM?", 42, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 1280, true)

	# yol çizgisi: tamamlanan duraklar
	var n := Game.route.size()
	var x0 := 120.0
	var x1 := 1160.0
	var y := 150.0
	for i in n:
		var px := lerpf(x0, x1, float(i) / float(maxi(n - 1, 1)))
		if i < n - 1:
			var nx := lerpf(x0, x1, float(i + 1) / float(maxi(n - 1, 1)))
			var dash := 0.0
			while dash < nx - px:
				draw_line(Vector2(px + dash, y), Vector2(px + minf(dash + 10.0, nx - px), y), Color(Art.INK, 0.5 if i >= Game.stage_index else 0.9), 3.0)
				dash += 18.0
		var id: String = Game.route[i]
		var done := i < Game.stage_index
		var here := i == Game.stage_index
		var col := Color("3fae5f") if done else (Art.YELLOW if here else Color("c9b79a"))
		Art.circle(self, Vector2(px, y), 15 if here else 11, Art.INK)
		Art.circle(self, Vector2(px, y), 12 if here else 8, col)
		var label: String = "?" if id == "?" else str(Game.stage_info(id)["name"])
		if here:
			label = "Sen buradasın"
		Art.text(self, Vector2(px - 70, y + 34 + (i % 2) * 16), label, 13, Color(Art.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 140, here)
	# yürüyen küçük adam
	var hx := lerpf(x0, x1, float(Game.stage_index) / float(maxi(n - 1, 1)))
	Art.xform(self, Vector2(hx, y - 46 + sin(tt * 6.0) * 2.0), 0.0, Vector2(0.45, 0.45))
	Art.person(self, {"robot": true, "facing": 1.0, "outfit": "suit" if Game.has_suit() else "pijama", "look": Game.look["suit" if Game.has_suit() else "pijama"],
		"hair": Player.HAIR, "phase": tt * 8.0, "swing": 1.0, "bouquet": Game.has_bouquet()})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)

	# kartlar
	for i in opts.size():
		var id2: String = opts[i]
		var r := _card_rect(i)
		var focus := i == sel
		var lift := -10.0 if focus else 0.0
		if picked >= 0:
			lift = -30.0 if i == picked else 30.0
		r.position.y += lift
		var a := 1.0 if picked < 0 or i == picked else 0.35
		var taxi := id2 == "taksi"
		Art.rrect(self, Rect2(r.position + Vector2(6, 8), r.size), 22, Color(0, 0, 0, 0.2 * a))
		Art.rrect(self, r.grow(4), 24, Color(Art.YELLOW if focus else Art.INK, a))
		Art.rrect(self, r, 20, Color(Art.CREAM, a))
		_postcard(id2, Rect2(r.position + Vector2(12, 14), Vector2(CW - 24, 98)), a)
		var title := "Taksi" if taxi else str(Game.stage_info(id2)["name"])
		Art.text(self, r.position + Vector2(0, 150), title, 28, Color(Art.INK, a), HORIZONTAL_ALIGNMENT_CENTER, CW, true)
		Art.mtext(self, r.position + Vector2(22, 182), Game.TRAVEL[id2]["d"], 18, Color(Art.INK, 0.8 * a), CW - 44, HORIZONTAL_ALIGNMENT_CENTER)
		var arrive := Game.clock + float(Game.TRAVEL[id2]["min"])
		var cost_col := Color("c0392b") if arrive > Game.SUNSET else Color("3f8a3a")
		Art.text(self, r.position + Vector2(0, 252), "Yol: +%d dk  →  %s" % [int(Game.TRAVEL[id2]["min"]), Game.fmt_clock(arrive)], 18, Color(cost_col, a), HORIZONTAL_ALIGNMENT_CENTER, CW, true)
		if not taxi:
			var md: Array = Game.medals.get(id2, [false, false, false])
			for k in 3:
				Art.sparkle(self, r.position + Vector2(CW * 0.5 - 30 + k * 30, 280), 8.0, Color(Art.YELLOW, a) if md[k] else Color(0, 0, 0, 0.15 * a))
		else:
			Art.text(self, r.position + Vector2(0, 286), "Bölüm yok, madalya yok, +1 can yok", 14, Color(Art.INK, 0.5 * a), HORIZONTAL_ALIGNMENT_CENTER, CW)

	var left := Game.SUNSET - Game.clock
	var left_txt := "%d dakika" % (int(left) % 60) if int(left) >= 1 else "bir dakikadan az"
	if int(left) >= 60:
		left_txt = "%d saat %s" % [int(left) / 60, left_txt] if int(left) % 60 > 0 else "%d saat" % (int(left) / 60)
	var msg := "Şu an saat %s. Gün batımına %s var." % [Game.fmt_clock(Game.clock), left_txt] if left > 0.0 \
		else "Saat %s. Gün battı bile... ama hâlâ bekliyor olabilir!" % Game.fmt_clock(Game.clock)
	Art.text(self, Vector2(0, 600), msg, 22, Color("8a3b2e") if left <= 60.0 else Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 1280, true)
	Art.text(self, Vector2(0, 640), "%s/%s seç  ·  %s onayla  ·  ya da tıkla" % [Game.label("left"), Game.label("right"), Game.label("confirm")], 16, Color(Art.INK, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 1280)


## Kartpostal: bölümün kendi görsellerinden küçük sahne. "g": [görsel, orta x, alt kenar], çerçeveye göre.
const SCENES := {
	"sokak": {"sky": Color("8fd3f5"), "ground": Color("5a6272"), "g": [["a_siluet", 153, 92], ["bina_sari", 48, 146], ["bina_ahsap", 153, 150], ["bina_pembe", 256, 144]]},
	"pazar": {"sky": Color("8fd3f5"), "ground": Color("d8c49a"), "g": [["a_siluet", 153, 80], ["tezgah_yesil", 262, 90], ["tezgah_mavi", 40, 90], ["tezgah_kirmizi", 152, 95]]},
	"park": {"sky": Color("8fd3f5"), "ground": Color("5fae4f"), "g": [["a_siluet", 153, 56], ["a_orman", 60, 92], ["a_orman", 316, 92], ["park_cesme", 236, 95], ["park_kameriye", 92, 118]]},
	"metro": {"sky": Color("4a4f5c"), "ground": Color("2b2f3a"), "g": [["metro_vagon", 72, 86], ["metro_vagon", 234, 86], ["metro_kolon", 153, 98]]},
	"kopru": {"sky": Color("f6b06a"), "ground": Color("3f7f8a"), "g": [["kopru_cami", 84, 86], ["a_siluet", 330, 82], ["kopru_vapur", 212, 93]]},
	"taksi": {"sky": Color("f2c56a"), "ground": Color("5a6272"), "g": [["bina_kose", 60, 150], ["bina_tas", 168, 150], ["bina_sari", 268, 146], ["h_araba_kirmizi", 70, 88], ["h_araba_mavi", 240, 88], ["h_araba_taksi", 153, 94]]},
}


func _postcard(id: String, r: Rect2, a: float) -> void:
	var sc: Dictionary = SCENES[id]
	draw_rect(r.grow(3), Color(Art.INK, a))
	draw_rect(r, Color(sc["sky"], a))
	draw_rect(Rect2(r.position.x, r.end.y - 16, r.size.x, 16), Color(sc["ground"], a))
	for g in sc["g"]:
		var t := Art.tex(g[0])
		if t == null:
			continue
		# minyatür: görsel pikseli 1 birim, çerçeveden taşan kısım kırpılır
		var full := Rect2(r.position + Vector2(g[1], g[2]) - t.get_size() * Vector2(0.5, 1.0), t.get_size())
		full.position = full.position.round()
		var on := full.intersection(r)
		draw_texture_rect_region(t, on, Rect2(on.position - full.position, on.size), Color(1, 1, 1, a))
