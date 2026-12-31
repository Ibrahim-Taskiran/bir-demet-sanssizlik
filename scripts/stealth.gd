extends Node2D
## Kuyumcu gizlilik bölümü: açılıp kapanan lazer kapıları ve el feneriyle devriye gezen görevli.
## Vitrin arkasında eğilirsen (↓) görünmezsin. Görülürsen görevli peşine düşer.

const W := 1500.0

var stage: Stage
var tt := 0.0
var gates := [{"x": 220.0, "period": 2.6, "off": 1.1, "ph": 0.0}, {"x": 1240.0, "period": 2.2, "off": 1.0, "ph": 0.9}]
var hides := [Rect2(430, -90, 120, 90), Rect2(830, -90, 120, 90)]
var guard_x := 900.0
var guard_dir := -1.0
var guard_a := 560.0
var guard_b := 1120.0
var alarm := false
var chase_x := 0.0
var done := false


func _process(delta: float) -> void:
	tt += delta
	var p := stage.player
	var px := p.position.x - position.x
	if done or not p.alive or stage.finishing:
		queue_redraw()
		return
	# lazer kapıları: açıkken dokunan yanar
	for g in gates:
		if _gate_on(g) and absf(px - float(g["x"])) < 18.0 and p.position.y > position.y - 330.0:
			Sfx.play("alarm", 2.0)
			stage.hit_player("lazer", "zap")
			return
	if px > -100.0 and px < W:
		stage.tip("stealth")
	if not alarm:
		guard_x += guard_dir * 90.0 * delta
		if guard_x < guard_a:
			guard_dir = 1.0
		elif guard_x > guard_b:
			guard_dir = -1.0
		# görüş konisi: önündeki 300 px, oyuncu saklanmıyorsa
		var rel := (px - guard_x) * guard_dir
		var hidden := false
		for h in hides:
			if p.ducking and px > h.position.x and px < h.end.x:
				hidden = true
		if rel > 0.0 and rel < 300.0 and not hidden and absf(p.position.y - position.y) < 150.0:
			alarm = true
			chase_x = guard_x
			Sfx.play("whistle", 2.0, 1.8)
			stage.say(position + Vector2(guard_x, -170), "DUR! HIRSIZ!", 1.4)
			stage.hud.warn(1 if guard_dir < 0.0 else -1)
	else:
		chase_x += signf(px - chase_x) * 330.0 * delta
		if absf(px - chase_x) < 30.0:
			stage.hit_player("bekci", "launch", {"v": Vector2(signf(px - chase_x) * 600.0, -800.0), "spin": 8.0})
	if px > W + 40.0:
		done = true
		if not alarm:
			stage.float_text(p.position + Vector2(0, -150), "Kimse fark etmedi!", Color("bfe8ff"))
	queue_redraw()


func lights(l: Isik) -> void:
	for g in gates:
		if _gate_on(g):
			for i in 4:
				l.spot(position + Vector2(float(g["x"]), -50.0 - i * 80.0), 110.0, Color("ff3b3b"), 0.75)
	if alarm:
		l.spot(position + Vector2(chase_x, -150), 260.0, Color("ff3030"), 0.6 + 0.4 * sin(tt * 18.0))
	else:
		# el feneri: konide giderek büyüyen ve sönen halkalar
		for i in 5:
			l.spot(position + Vector2(guard_x + guard_dir * (40.0 + i * 58.0), -80), 50.0 + i * 18.0, Color("fff0b0"), 0.85 - i * 0.13)


func _gate_on(g: Dictionary) -> bool:
	return fmod(tt + float(g["ph"]), float(g["period"])) > float(g["off"])


func _draw() -> void:
	var gy := 0.0
	# saklanılacak vitrinler
	for h in hides:
		Art.rrect(self, h.grow(2), 6, Art.INK)
		Art.grad_rect(self, h, 6, Color("5a4a6c"), Color("3b2a4a"))
		Art.rrect(self, Rect2(h.position + Vector2(8, 8), Vector2(h.size.x - 16, 30)), 4, Color(0.75, 0.9, 1.0, 0.45))
		Art.text(self, h.position + Vector2(0, 70), "SAKLAN ↓", 24, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, h.size.x, true)
	# lazer kapıları
	for g in gates:
		var x: float = g["x"]
		Art.rrect(self, Rect2(x - 10, gy - 340, 20, 24), 4, Color("8a8f99"))
		Art.rrect(self, Rect2(x - 10, gy - 14, 20, 14), 4, Color("8a8f99"))
		if _gate_on(g):
			var pulse := 0.6 + 0.4 * sin(tt * 20.0)
			draw_line(Vector2(x, gy - 316), Vector2(x, gy - 14), Color(1, 0.2, 0.2, 0.3 * pulse), 12.0)
			draw_line(Vector2(x, gy - 316), Vector2(x, gy - 14), Color(1, 0.35, 0.35, pulse), 3.0)
		else:
			# kapanmadan önce yanıp söner
			var left := float(g["off"]) - fmod(tt + float(g["ph"]), float(g["period"]))
			if left < 0.4 and int(tt * 16.0) % 2 == 0:
				draw_line(Vector2(x, gy - 316), Vector2(x, gy - 14), Color(1, 0.3, 0.3, 0.35), 2.0)
	# görevli ve el feneri
	var gx := chase_x if alarm else guard_x
	var f := guard_dir if not alarm else signf(stage.player.position.x - position.x - chase_x)
	if not alarm:
		Art.poly(self, [Vector2(gx + f * 20.0, gy - 80), Vector2(gx + f * 300.0, gy - 150), Vector2(gx + f * 300.0, gy - 10)], Color(1, 0.95, 0.6, 0.18))
	Art.xform(self, Vector2(gx, gy - 56.0), 0.0, Vector2.ONE)
	Art.person(self, {"facing": f, "hair_style": "cap", "hair": Color("2b3550"), "shirt": Color("3a4f7a"), "pants": Color("2b2233"),
		"phase": tt * (14.0 if alarm else 6.0), "swing": 1.0, "shock": alarm})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	Art.circle(self, Vector2(gx + f * 4.0, gy - 66), 4, Color("e0b44a"))
	if alarm and int(tt * 6.0) % 2 == 0:
		Art.circle(self, Vector2(gx, gy - 150), 12, Color(1, 0.2, 0.2, 0.7))
