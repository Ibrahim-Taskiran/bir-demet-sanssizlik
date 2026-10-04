extends Node2D
## Final boss: "Evren". Gökyüzündeki dev bulut piyano, yıldırım, göktaşı ve güvercin yağdırır.
## Arenada beliren 5 nazar boncuğunu topla; her biri Evren'e vurur. Sonuncuda pes eder ve yol açılır.
## Can azaldıkça saldırılar sıklaşır, çeşitlenir ve son iki canda ikişer gelir.

const W := 1280.0
const MAX_HP := 5
## Platformlar zıplama yüksekliğine göre (≈136): yerden 110, üstteki 230'da. Boncuklar ayakta erişilir.
const SPOTS := [Vector2(220, -60), Vector2(640, -300), Vector2(1060, -60), Vector2(400, -180), Vector2(880, -180)]

var stage: Stage
var tt := 0.0
var started := false
var hp := MAX_HP
var orb_wait := 0.0
var combo_t := 0.0
var defeated := false
var atk_t := 2.0
var objs: Array = []
var orb := Vector2.ZERO
var orb_on := false
var hurt_t := 0.0
var wall_l: Dictionary
var wall_r: Dictionary
var spot_i := 0


func setup_arena() -> void:
	var g: Geo = stage.geo
	g.oneway(position.x + 330, Stage.GROUND - 110, 140)
	g.oneway(position.x + 810, Stage.GROUND - 110, 140)
	g.oneway(position.x + 570, Stage.GROUND - 230, 140)
	wall_r = g.solid(position.x + W - 30, Stage.GROUND - 700, 30, 700, "girder", false)


func _process(delta: float) -> void:
	tt += delta
	hurt_t = maxf(0.0, hurt_t - delta)
	var p := stage.player
	var px := p.position.x - position.x
	if not started:
		if px > 80.0:
			started = true
			wall_l = stage.geo.solid(position.x - 10, Stage.GROUND - 700, 30, 700, "girder", false)
			Sfx.play("thunder")
			stage.shake_cam(12.0)
			stage.hud.banner("EVREN", "Bugün evlenemezsin. Ben öyle diyorum.", 2.6)
			stage.tip("boss")
			_spawn_orb()
		queue_redraw()
		return
	if defeated or not p.alive or stage.finishing:
		_update_objs(delta, px)
		queue_redraw()
		return
	var rage := float(MAX_HP - hp) / float(MAX_HP - 1)
	atk_t -= delta
	if atk_t <= 0.0:
		_attack(px)
		atk_t = lerpf(2.0, 0.95, rage)
		if hp <= 2:
			combo_t = 0.45
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			_attack(px)
	if orb_wait > 0.0:
		orb_wait -= delta
		if orb_wait <= 0.0:
			_spawn_orb()
	_update_objs(delta, px)
	if orb_on and p.hitbox().grow(10).has_point(position + orb):
		orb_on = false
		_hurt()
	queue_redraw()


func _spawn_orb() -> void:
	spot_i = (spot_i + 1 + randi() % (SPOTS.size() - 1)) % SPOTS.size()
	orb = SPOTS[spot_i]
	orb_on = true
	Sfx.play("ding", -4.0)


func _hurt() -> void:
	hp -= 1
	hurt_t = 0.6
	Sfx.play("chime")
	Sfx.play("thunder", -6.0, 1.4)
	stage.shake_cam(14.0)
	stage.burst(position + Vector2(640, 120), "star", 30, Color("7cc3ff"))
	Game.rumble(0.8, 0.6, 0.3)
	if hp <= 0:
		defeated = true
		objs.clear()
		stage.say(position + Vector2(640, 260), "Peki... peki. Evlen bakalım.", 2.4)
		stage.hud.banner("Evren pes etti!", "Şanssızlık yenildi. Şimdilik.", 2.4)
		stage.geo.blocks.erase(wall_r)
		stage.geo.blocks.erase(wall_l)
		stage.burst(position + Vector2(640, 140), "confetti", 60)
		return
	var lines := ["Son şansın!", "Yeter artık!", "Daha bitmedi!", "Bu haksızlık!"]
	stage.say(position + Vector2(640, 260), lines[clampi(hp - 1, 0, lines.size() - 1)], 1.6)
	# yeni boncuk bir süre sonra, saldırılar arasında belirir
	orb_wait = 1.4


func _attack(px: float) -> void:
	var kinds := ["piano", "bolt", "meteor", "birds"]
	var kind: String = kinds[randi() % mini(kinds.size(), 2 + (MAX_HP - hp))]
	match kind:
		"piano":
			for i in 1 + (MAX_HP - hp) / 2:
				var tx := clampf(px + randf_range(-160, 160) + i * 140.0 * (1.0 if randf() < 0.5 else -1.0), 60.0, W - 60.0)
				objs.append({"k": "piano", "x": tx, "y": -900.0, "vy": 0.0, "warn": 0.8 + i * 0.25})
			Sfx.play("whistle")
		"bolt":
			for i in 2 + (1 if hp <= 2 else 0):
				objs.append({"k": "bolt", "x": clampf(px + (i * 2 - 1) * randf_range(0, 120), 40.0, W - 40.0), "warn": 0.9, "t": 0.0})
			Sfx.play("crackle")
		"meteor":
			objs.append({"k": "meteor", "x": px + 600.0, "y": -800.0, "tx": px, "warn": 1.0, "t": 0.0})
			Sfx.play("whistle", 2.0, 0.7)
		"birds":
			for i in 6:
				objs.append({"k": "bird", "x": W + 40.0 + i * 34.0, "y": -88.0 - (i % 2) * 8.0, "warn": 0.5})
			Sfx.play("flap")
			stage.hud.warn(1)
			stage.tip("duck")


func _update_objs(delta: float, px: float) -> void:
	var pr: Rect2 = stage.player.hitbox()
	pr.position -= position
	for o in objs:
		o["warn"] = float(o["warn"]) - delta
		if float(o["warn"]) > 0.0:
			continue
		match o["k"]:
			"piano":
				o["vy"] = float(o["vy"]) + 2600.0 * delta
				o["y"] = float(o["y"]) + float(o["vy"]) * delta
				if Rect2(float(o["x"]) - 60, float(o["y"]) - 90, 120, 90).intersects(pr):
					stage.hit_player("piyano", "squash")
				if float(o["y"]) >= 0.0:
					o["dead"] = true
					Sfx.play("crash", -6.0)
					stage.impact(position + Vector2(float(o["x"]), 0), 10.0, Color("231c26"))
			"bolt":
				o["t"] = float(o["t"]) + delta
				if float(o["t"]) < 0.08:
					Sfx.play("zap", -4.0)
					stage.shake_cam(6.0)
				if float(o["t"]) < 0.25 and absf(px - float(o["x"])) < 28.0:
					stage.hit_player("yildirim", "zap")
				if float(o["t"]) > 0.35:
					o["dead"] = true
			"meteor":
				o["t"] = float(o["t"]) + delta * 1.4
				var k := minf(1.0, float(o["t"]))
				o["cx"] = lerpf(float(o["x"]), float(o["tx"]), k)
				o["cy"] = lerpf(float(o["y"]), 0.0, k)
				if k >= 1.0:
					o["dead"] = true
					Sfx.play("thunder")
					stage.impact(position + Vector2(float(o["tx"]), 0), 18.0, Color("6b4430"))
					if absf(px - float(o["tx"])) < 90.0 and stage.player.position.y > position.y - 140.0:
						stage.hit_player("gokta", "burn")
			"bird":
				o["x"] = float(o["x"]) - 460.0 * delta
				if Rect2(float(o["x"]) - 12, float(o["y"]) - 16, 24, 16).intersects(pr):
					stage.hit_player("guvercin", "carried")
				if float(o["x"]) < -60.0:
					o["dead"] = true
	objs = objs.filter(func(o): return not o.get("dead", false))


func _draw() -> void:
	if not started and not defeated:
		Art.text(self, Vector2(400, -420), "Burası fazla sessiz...", 24, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 480, true, 5, Art.INK)
		return
	# Evren: dev bulut yüz
	var c := Vector2(640, -470 + sin(tt * 1.3) * 10.0)
	var shake := Vector2(randf_range(-6, 6), randf_range(-6, 6)) * (hurt_t / 0.6)
	c += shake
	var body := Color("3c3550") if not defeated else Color("b8b0c8")
	if hurt_t > 0.0 and int(tt * 20.0) % 2 == 0:
		body = Color.WHITE
	for i in 7:
		var a := float(i) / 7.0 * TAU
		Art.circle(self, c + Vector2(cos(a) * 150.0, sin(a) * 50.0), 70, body)
	Art.ellipse(self, c, 200, 80, body)
	if not defeated:
		# kızgın gözler ve ağız
		for s in [-1.0, 1.0]:
			Art.ellipse(self, c + Vector2(s * 60, -10), 26, 18, Color("ffd166"))
			Art.circle(self, c + Vector2(s * 56, -6), 9, Art.INK)
			draw_line(c + Vector2(s * 96, -42), c + Vector2(s * 30, -26), Art.INK, 7.0)
		Art.arc_cap(self, c + Vector2(0, 50), 34, PI + 0.3, TAU - 0.3, 1.0, Art.INK)
		for i in MAX_HP:
			Art.heart(self, c + Vector2(-80 + i * 40, 110), 12, Color("e2445c") if i < hp else Color(1, 1, 1, 0.15))
		# yıldırım kıvılcımları
		if int(tt * 3.0) % 3 == 0:
			draw_line(c + Vector2(-120, 60), c + Vector2(-140, 120), Art.YELLOW, 3.0)
	else:
		Art.arc_cap(self, c + Vector2(0, 30), 30, 0.3, PI - 0.3, 1.0, Art.INK)
		for s in [-1.0, 1.0]:
			draw_arc(c + Vector2(s * 56, -6), 10, PI + 0.3, TAU - 0.3, 8, Art.INK, 4.0)
	# nazar boncuğu
	if orb_on:
		var op := orb + Vector2(0, sin(tt * 4.0) * 6.0)
		Art.circle(self, op, 30 + sin(tt * 6.0) * 4.0, Color(0.5, 0.75, 1.0, 0.25))
		Art.circle(self, op, 18, Color("1f4fb5"))
		Art.circle(self, op, 12, Color.WHITE)
		Art.circle(self, op, 7, Color("7cc3ff"))
		Art.circle(self, op, 4, Art.INK)
		Art.sparkle(self, op + Vector2(14, -14), 6.0, Color.WHITE)
	# saldırılar
	for o in objs:
		var warn := float(o["warn"]) > 0.0
		match o["k"]:
			"piano":
				var k := clampf(1.0 - float(o["warn"]), 0.0, 1.0) if warn else 1.0
				Art.ellipse(self, Vector2(float(o["x"]), 2), 70 * (0.3 + 0.7 * k), 10, Color(0, 0, 0, 0.2 + 0.3 * k))
				if not warn:
					var p := Vector2(float(o["x"]), float(o["y"]))
					Art.rrect(self, Rect2(p.x - 60, p.y - 90, 120, 72), 8, Color("231c26"))
					draw_rect(Rect2(p.x - 54, p.y - 50, 108, 14), Color("f5f0e6"))
			"bolt":
				var x: float = o["x"]
				if warn:
					var a := 0.3 + 0.3 * sin(tt * 30.0)
					draw_line(Vector2(x, -600), Vector2(x, 0), Color(1, 1, 0.5, a), 4.0)
				else:
					var pts := PackedVector2Array()
					for i in 9:
						pts.append(Vector2(x + (randf_range(-18, 18) if i > 0 and i < 8 else 0.0), -600.0 + i * 75.0))
					draw_polyline(pts, Color(1, 1, 0.7), 8.0, true)
					draw_polyline(pts, Color.WHITE, 3.0, true)
			"meteor":
				Art.ellipse(self, Vector2(float(o["tx"]), 2), 90, 12, Color(1, 0.4, 0.2, 0.25))
				if not warn and o.has("cx"):
					var mp := Vector2(float(o["cx"]), float(o["cy"]))
					Art.circle(self, mp, 44, Color(1, 0.6, 0.2, 0.35))
					Art.circle(self, mp, 28, Color("8a5a3b"))
			"bird":
				if not warn:
					var bp := Vector2(float(o["x"]), float(o["y"]))
					Art.ellipse(self, bp + Vector2(0, -8), 13, 8, Color("8e929c"))
					Art.circle(self, bp + Vector2(-11, -13), 6, Color("5f6b7a"))
					var wy := -24.0 if int(tt * 14.0) % 2 == 0 else 4.0
					Art.poly(self, [bp + Vector2(-6, -10), bp + Vector2(6, -10), bp + Vector2(4, wy)], Color("b7bcc6"))
