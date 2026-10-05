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
		var head := Color("f2d13a") if taxi else Color("8fd3f5")
		Art.rrect(self, Rect2(r.position, Vector2(r.size.x, 110)), 20, Color(head, a))
		_icon(id2, r.position + Vector2(CW * 0.5, 58), a)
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


func _icon(id: String, c: Vector2, a: float) -> void:
	match id:
		"taksi":
			Art.rrect(self, Rect2(c.x - 50, c.y - 10, 100, 34), 10, Color(Color("f2d13a").darkened(0.15), a))
			Art.rrect(self, Rect2(c.x - 30, c.y - 34, 60, 28), 8, Color(Color("f2d13a").darkened(0.15), a))
			Art.rrect(self, Rect2(c.x - 24, c.y - 30, 48, 18), 4, Color(Color("cfe7f2"), a))
			Art.circle(self, c + Vector2(-28, 26), 11, Color(Art.INK, a))
			Art.circle(self, c + Vector2(28, 26), 11, Color(Art.INK, a))
			Art.rrect(self, Rect2(c.x - 14, c.y - 44, 28, 10), 3, Color(Art.INK, a))
		"metro":
			Art.rrect(self, Rect2(c.x - 50, c.y - 36, 100, 64), 14, Color(Color("6c8ed8"), a))
			Art.rrect(self, Rect2(c.x - 40, c.y - 26, 80, 26), 6, Color(Color("cfe7f2"), a))
			Art.circle(self, c + Vector2(-26, 18), 6, Color(Art.YELLOW, a))
			Art.circle(self, c + Vector2(26, 18), 6, Color(Art.YELLOW, a))
		"park":
			Art.circle(self, c + Vector2(-20, -10), 26, Color(Color("5fae4f"), a))
			Art.circle(self, c + Vector2(18, -16), 30, Color(Color("6fbf5a"), a))
			draw_rect(Rect2(c.x - 4, c.y + 6, 10, 30), Color(Color("7a5232"), a))
		"pazar":
			Art.rrect(self, Rect2(c.x - 50, c.y - 6, 100, 40), 6, Color(Color("9b6b43"), a))
			for k in 5:
				Art.circle(self, c + Vector2(-36 + k * 18, -10), 9, Color([Color("e0453a"), Color("f2a33a"), Color("3fae5f")][k % 3], a))
			Art.poly(self, [c + Vector2(-56, -26), c + Vector2(56, -26), c + Vector2(46, -40), c + Vector2(-46, -40)], Color(Color("e0453a"), a))
		"kopru":
			draw_arc(c + Vector2(0, 30), 56, PI, TAU, 20, Color(Color("c0392b"), a), 8.0)
			draw_line(c + Vector2(-60, 20), c + Vector2(60, 20), Color(Art.INK, a), 6.0)
		_:
			for k in 3:
				var h := 40.0 + k * 12.0
				draw_rect(Rect2(c.x - 50 + k * 36, c.y + 30 - h, 30, h), Color([Color("f4b6a0"), Color("a8d0e6"), Color("f6e3a1")][k], a))
