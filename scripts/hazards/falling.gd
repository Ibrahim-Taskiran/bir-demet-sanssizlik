extends Hazard
## Yukarıdan düşen şeyler. Gölge nereye düşeceğini gösterir.
## piyano (+tabure), cop, vantilator, kaktus, gokta, yaprak (+saksı), kasa, manken, avize

const GRAV := 2600.0

var objs: Array = []
var triggered := false
var st := 0
var stt := 0.0
var follow_t := -1.0
var follow_kind := ""
var fan_angle := 0.0


func configure(k: String) -> void:
	kind = k
	match k:
		"piyano", "yaprak":
			seg_w = 520.0
		"gokta":
			seg_w = 560.0
		_:
			seg_w = 400.0


func _obj(k: String, tx: float, warn_t: float, from: Vector2, diag: bool) -> Dictionary:
	var o := {"k": k, "tx": tx, "warn": warn_t, "wt": 0.0, "from": from, "pos": from, "vy": 0.0,
		"state": 0, "harmless": false, "diag": diag, "rot": 0.0, "land_t": 0.0, "vx": 0.0, "hit": false}
	match k:
		"piyano":
			o["w"] = 130.0
			o["h"] = 95.0
			o["death"] = "piyano"
		"tabure":
			o["w"] = 54.0
			o["h"] = 48.0
			o["death"] = "tabure"
		"cop":
			o["w"] = 46.0
			o["h"] = 50.0
			o["death"] = "cop"
		"vantilator":
			o["w"] = 110.0
			o["h"] = 30.0
			o["death"] = "vantilator"
		"kaktus":
			o["w"] = 42.0
			o["h"] = 58.0
			o["death"] = "kaktus"
		"gokta":
			o["w"] = 70.0
			o["h"] = 60.0
			o["death"] = "gokta"
		"yaprak":
			o["w"] = 30.0
			o["h"] = 20.0
			o["death"] = ""
			o["harmless"] = true
		"saksi":
			o["w"] = 44.0
			o["h"] = 50.0
			o["death"] = "saksi"
		"kasa":
			o["w"] = 60.0
			o["h"] = 40.0
			o["death"] = "kasa"
		"manken":
			o["w"] = 50.0
			o["h"] = 100.0
			o["death"] = "manken"
		"avize":
			o["w"] = 110.0
			o["h"] = 60.0
			o["death"] = "avize"
	objs.append(o)
	return o


func _fall_time(height: float) -> float:
	return sqrt(2.0 * height / GRAV)


func _predict(total_t: float) -> float:
	return clampf(px() + player.vel.x * total_t, px() - 500.0, px() + 520.0)


func _drop(k: String, warn_t: float, height: float) -> void:
	var tx := _predict(warn_t + _fall_time(height))
	_obj(k, tx, warn_t, Vector2(tx, -height), false)


func _process(delta: float) -> void:
	t += delta
	var p := px()
	match kind:
		"piyano":
			if not triggered and p > -330.0:
				triggered = true
				_drop("piyano", 0.85, 820.0)
				Sfx.play("whistle")
		"yaprak":
			if not triggered and p > -330.0:
				triggered = true
				var tx := _predict(1.6)
				_obj("yaprak", tx, 0.85, Vector2(tx, -760.0), false)
				Sfx.play("whistle", -4.0, 1.3)
		"cop":
			if st == 0 and p > -280.0:
				st = 1
				stt = 0.0
				say("Aşağıda kimse yok di mi?", Vector2(p + 60.0, -440.0), 1.6)
			elif st == 1:
				stt += delta
				if stt > 0.7:
					st = 2
					_drop("cop", 0.55, 560.0)
					Sfx.play("whistle", -3.0, 1.5)
		"vantilator":
			fan_angle += delta * (9.0 if st < 2 else 3.0)
			if st == 0 and p > -170.0:
				st = 1
				var from := Vector2(0, Stage.CEIL - Stage.GROUND + 34.0)
				var tx := _predict(0.5 + _fall_time(-from.y))
				_obj("vantilator", tx, 0.5, from, true)
				Sfx.play("creak")
		"kaktus":
			if st == 0 and p > -230.0:
				st = 1
				var from2 := Vector2(0, -262.0)
				var tx2 := _predict(0.45 + _fall_time(262.0))
				_obj("kaktus", tx2, 0.45, from2, true)
				Sfx.play("creak", 0.0, 1.4)
		"manken":
			if st == 0 and p > -240.0:
				st = 1
				var from5 := Vector2(0, -262.0)
				var tx5 := _predict(0.55 + _fall_time(262.0))
				_obj("manken", tx5, 0.55, from5, true)
				Sfx.play("creak", 0.0, 1.2)
				say("Aaa, manken!", Vector2(60.0, -330.0), 1.2)
		"avize":
			if st == 0 and p > -190.0:
				st = 1
				var from6 := Vector2(0, Stage.CEIL - Stage.GROUND + 40.0)
				var tx6 := _predict(0.6 + _fall_time(-from6.y))
				_obj("avize", tx6, 0.6, from6, true)
				Sfx.play("ding", -6.0, 1.6)
				Sfx.play("creak")
		"kasa":
			if st == 0 and p > -250.0:
				st = 1
				var from4 := Vector2(0, -160.0)
				var tx4 := _predict(0.6 + _fall_time(160.0))
				_obj("kasa", tx4, 0.6, from4, true)
				Sfx.play("creak", 0.0, 0.8)
				say("Kim çekti alttakini?!", Vector2(80.0, -300.0), 1.4)
		"gokta":
			if not triggered and p > -380.0:
				triggered = true
				var tx3 := _predict(1.8)
				_obj("gokta", tx3, 1.05, Vector2(tx3 + 620.0, -900.0), true)
				Sfx.play("whistle", 2.0, 0.7)
	if follow_t > 0.0:
		follow_t -= delta
		if follow_t <= 0.0:
			match follow_kind:
				"tabure":
					_drop("tabure", 0.42, 820.0)
					Sfx.play("whistle", 0.0, 1.2)
				"saksi":
					_drop("saksi", 0.4, 700.0)
					Sfx.play("whistle", 0.0, 1.4)
	if not objs.is_empty():
		tip("falling")
	for o in objs:
		_update_obj(o, delta)
	queue_redraw()


func _update_obj(o: Dictionary, delta: float) -> void:
	var state: int = o["state"]
	if state == 0:
		o["wt"] = float(o["wt"]) + delta
		if float(o["wt"]) >= float(o["warn"]):
			o["state"] = 1
			if o["k"] == "gokta":
				o["vy"] = 900.0
		return
	if state == 1:
		var from: Vector2 = o["from"]
		var pos: Vector2 = o["pos"]
		if o["k"] == "yaprak":
			pos.y += 180.0 * delta
			pos.x = float(o["tx"]) + sin(pos.y * 0.02) * 40.0 * (pos.y / from.y)
			o["rot"] = sin(pos.y * 0.03) * 0.8
		else:
			o["vy"] = float(o["vy"]) + GRAV * delta
			pos.y += float(o["vy"]) * delta
			if o["diag"]:
				var k := clampf(1.0 - pos.y / from.y, 0.0, 1.0)
				pos.x = lerpf(from.x, float(o["tx"]), k)
			if o["k"] != "gokta":
				o["rot"] = float(o["rot"]) + delta * (2.0 if o["k"] == "vantilator" else 0.6)
		if pos.y >= 0.0:
			pos.y = 0.0
			o["pos"] = pos
			_land(o)
			return
		o["pos"] = pos
		if not o["harmless"] and not o["hit"]:
			var w: float = o["w"]
			var h: float = o["h"]
			if Rect2(pos.x - w * 0.5, pos.y - h, w, h).intersects(prect()):
				_try_hit(o)
			o["near"] = o.get("near", false) or Rect2(pos.x - w * 0.5, pos.y - h, w, h).grow(26.0).intersects(prect())
	elif state == 2:
		o["land_t"] = float(o["land_t"]) + delta
	elif state == 3:
		var pos2: Vector2 = o["pos"]
		o["vy"] = float(o["vy"]) + GRAV * delta
		pos2 += Vector2(float(o["vx"]), float(o["vy"])) * delta
		o["rot"] = float(o["rot"]) + delta * 8.0
		o["pos"] = pos2


func _try_hit(o: Dictionary) -> void:
	o["hit"] = true
	var style := "squash"
	var data := {}
	if o["k"] == "gokta":
		style = "burn"
	elif o["k"] == "cop":
		style = "squash"
	if not hit(o["death"], style, data):
		o["harmless"] = true
		o["state"] = 3
		o["vy"] = -700.0
		o["vx"] = 320.0 * (1.0 if randf() < 0.5 else -1.0)
		Sfx.play("clank")


func _land(o: Dictionary) -> void:
	o["state"] = 2
	if o.get("near", false) and not o["hit"] and not o["harmless"] and player.alive and player.invuln <= 0.0:
		stage.near_miss()
	var k: String = o["k"]
	match k:
		"piyano":
			Sfx.play("crash")
			follow_t = 0.95
			follow_kind = "tabure"
		"yaprak":
			say("...sadece bir yaprakmış.", Vector2(float(o["tx"]), -40.0), 1.4)
			follow_t = 0.55
			follow_kind = "saksi"
		"cop":
			Sfx.play("splat")
		"gokta":
			Sfx.play("thunder")
			Sfx.play("crash")
		_:
			Sfx.play("thud")
	var ip: Vector2 = position + o["pos"]
	match k:
		"piyano":
			stage.impact(ip, 16.0, Color("231c26"))
			stage.burst(ip + Vector2(0, -20), "debris", 6, Color("f5f0e6"))
		"gokta":
			stage.impact(ip, 26.0, Color("6b4430"))
			stage.burst(ip + Vector2(0, -20), "spark", 30, Color("ffb050"))
			stage.burst(ip, "smoke", 14)
		"cop":
			stage.impact(ip, 6.0)
			stage.burst(ip + Vector2(0, -10), "splat", 16, Color("e04a5a"))
			stage.burst(ip + Vector2(0, -10), "splat", 8, Color("3f8a3a"))
		"saksi", "kaktus":
			stage.impact(ip, 6.0, Color("c8693f"))
		"manken":
			stage.impact(ip, 7.0, Color("e8e0d0"))
		"avize":
			stage.impact(ip, 9.0, Color("e0b44a"))
			stage.burst(ip + Vector2(0, -10), "spark", 20, Color("d8f4ff"))
			Sfx.play("crash", -6.0, 1.6)
		"kasa":
			stage.impact(ip, 8.0, Color("c48c5c"))
			stage.burst(ip + Vector2(0, -10), "splat", 10, Color("f2a33a"))
		"yaprak":
			stage.burst(ip, "leaf", 3)
		_:
			stage.impact(ip, 7.0, Color("8a8f99"))
	if not o["harmless"] and not o["hit"]:
		var x: float = o["pos"].x
		var r := float(o["w"]) * 0.5 + 15.0
		if k == "gokta":
			r = 95.0
		if absf(px() - x) < r and player.position.y > position.y - float(o["h"]) - 60.0:
			_try_hit(o)


# ------------------------------------------------------------ çizim

func _draw() -> void:
	if kind == "vantilator" and st == 0:
		var hub := Vector2(0, Stage.CEIL - Stage.GROUND + 34.0)
		draw_line(Vector2(0, Stage.CEIL - Stage.GROUND), hub, Color("6b6b6b"), 4.0)
		_draw_fan(hub, fan_angle, 0.0)
	if kind == "kasa":
		for i in 4:
			var cx := sin(t * 3.0 + i) * float(i) * 0.8
			_draw_crate(Vector2(cx - 31.0, -40.0 * i), 0.0)
			_draw_crate(Vector2(cx + 31.0, -40.0 * i), 0.0)
		if st == 0:
			_draw_crate(Vector2(0, -160.0), 0.0)
	if kind == "avize" and st == 0:
		var hub2 := Vector2(sin(t * 1.5) * 4.0, Stage.CEIL - Stage.GROUND + 40.0)
		draw_line(Vector2(0, Stage.CEIL - Stage.GROUND), hub2, Color("e0b44a"), 3.0)
		_draw_chandelier(hub2, 0.0)
	if kind == "manken":
		draw_rect(Rect2(-70, -262, 140, 10), Color("e8e0d0"))
		draw_rect(Rect2(-60, -252, 8, 24), Color("b8b0a0"))
		draw_rect(Rect2(52, -252, 8, 24), Color("b8b0a0"))
		if st == 0:
			_draw_mannequin(Vector2(0, -262), 0.0)
	if kind == "kaktus":
		draw_rect(Rect2(-70, -262, 140, 10), Color("9b6b43"))
		draw_rect(Rect2(-60, -252, 8, 24), Color("7a5232"))
		draw_rect(Rect2(52, -252, 8, 24), Color("7a5232"))
		if st == 0:
			_draw_cactus(Vector2(0, -262), 0.0)
	for o in objs:
		var pos: Vector2 = o["pos"]
		var state: int = o["state"]
		var k: String = o["k"]
		var w: float = o["w"]
		if state <= 1 and k != "yaprak":
			var from: Vector2 = o["from"]
			var prog := float(o["wt"]) / float(o["warn"]) * 0.45 if state == 0 else 0.45 + 0.55 * clampf(1.0 - pos.y / from.y, 0.0, 1.0)
			shadow(float(o["tx"]), w * 0.6, prog)
		elif state <= 1 and k == "yaprak":
			var prog2 := float(o["wt"]) / float(o["warn"]) * 0.45 if state == 0 else 0.45
			shadow(float(o["tx"]), 70.0, prog2)
		if state == 0:
			if k == "vantilator":
				var wob := sin(float(o["wt"]) * 40.0) * 0.12
				draw_line(Vector2(0, Stage.CEIL - Stage.GROUND), pos, Color("6b6b6b"), 4.0)
				_draw_fan(pos, fan_angle, wob)
			elif k == "kaktus":
				_draw_cactus(pos, sin(float(o["wt"]) * 45.0) * 0.15)
			elif k == "kasa":
				_draw_crate(pos, sin(float(o["wt"]) * 45.0) * 0.12)
			elif k == "manken":
				_draw_mannequin(pos, sin(float(o["wt"]) * 40.0) * 0.14)
			elif k == "avize":
				draw_line(Vector2(0, Stage.CEIL - Stage.GROUND), pos, Color("e0b44a"), 3.0)
				_draw_chandelier(pos, sin(float(o["wt"]) * 40.0) * 0.15)
			elif k == "gokta":
				var tw := 0.6 + 0.4 * sin(t * 30.0)
				Art.circle(self, pos, 10.0 * tw, Color(1, 0.9, 0.5, 0.9))
				Art.circle(self, pos, 22.0 * tw, Color(1, 0.6, 0.2, 0.3))
			continue
		var rot: float = o["rot"]
		match k:
			"piyano":
				_draw_piano(pos, state == 2)
			"tabure":
				Art.xform(self, pos, rot * 0.2, Vector2.ONE)
				_draw_stool(Vector2.ZERO)
			"cop":
				if state == 2:
					_draw_splat(pos, float(o["land_t"]))
				else:
					Art.xform(self, pos, rot, Vector2.ONE)
					_draw_bag(Vector2.ZERO)
			"vantilator":
				Art.xform(self, pos, 0.0 if state == 2 else rot * 0.3, Vector2.ONE)
				_draw_fan(Vector2(0, -14), fan_angle, 0.0)
			"kaktus":
				Art.xform(self, pos, 0.0 if state == 2 else rot, Vector2.ONE)
				_draw_cactus(Vector2.ZERO, 0.0)
			"saksi":
				Art.xform(self, pos, 0.0 if state == 2 else rot, Vector2.ONE)
				_draw_pot(Vector2.ZERO, state == 2)
			"kasa":
				if state == 2:
					_draw_crate(pos + Vector2(0, 8), 0.0)
					for i in 7:
						Art.circle(self, pos + Vector2(-50 + i * 17, -6 - (i % 2) * 5), 8, Color("f2a33a"))
				else:
					_draw_crate(pos, rot)
			"manken":
				if state == 2:
					Art.xform(self, pos + Vector2(0, -12), PI * 0.5, Vector2.ONE)
					_draw_mannequin(Vector2(0, 40), 0.0)
				else:
					_draw_mannequin(pos, rot * 1.4)
			"avize":
				if state == 2:
					_draw_chandelier(pos + Vector2(0, -16), 0.0, true)
				else:
					_draw_chandelier(pos + Vector2(0, -30), rot * 0.3)
			"yaprak":
				Art.xform(self, pos + Vector2(0, -8), rot, Vector2.ONE)
				Art.ellipse(self, Vector2.ZERO, 16, 7, Color("6fae3f"))
				draw_line(Vector2(-16, 0), Vector2(16, 0), Color("4f7a2a"), 2.0)
			"gokta":
				if state == 2:
					_draw_crater(pos, float(o["land_t"]))
				else:
					_draw_meteor(pos, o["from"])
		Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


## Nesnenin görseli, içinde bulunulan dönüşümün (düşerken dönme) üstüne çizilir.
func _own(n: String, p: Vector2, r: float = 0.0) -> bool:
	var tx := Art.tex(n)
	if tx == null:
		return false
	if r != 0.0:
		return Art.actor(self, n, p, 1.0, r)
	Art.sprite(self, tx, p)
	return true


func _rock(c: Vector2, r: float) -> bool:
	var tx := Art.tex("h_gokta")
	if tx == null:
		return false
	Art.xform(self, c, r)
	Art.sprite(self, tx, Vector2(0, tx.get_height() * Art.PIX * 0.5))
	Art.xform(self, Vector2.ZERO)
	return true


func _draw_piano(p: Vector2, broken: bool) -> void:
	var dark := Color("231c26")
	if Art.tex("h_piyano"):
		Art.actor(self, "h_piyano", p, 1.0, 0.07 if broken else 0.0, Vector2(1.06, 0.8) if broken else Vector2.ONE)
		if broken:
			for i in 7:
				draw_rect(Rect2(p.x - 96 + i * 30, p.y - 6 - (i % 3) * 7, 14, 6), Color("f5f0e6"))
				draw_rect(Rect2(p.x - 80 + i * 26, p.y - 4 - (i % 2) * 12, 8, 4), dark)
		return
	if broken:
		for i in 6:
			var kp := p + Vector2(-90 + i * 36, -8 - (i % 2) * 10)
			draw_rect(Rect2(kp.x, kp.y, 14, 6), Color("f5f0e6"))
		Art.xform(self, p, 0.06, Vector2(1.05, 0.9))
		p = Vector2.ZERO
	Art.rrect(self, Rect2(p.x - 65, p.y - 95, 130, 75), 8, dark)
	draw_rect(Rect2(p.x - 70, p.y - 102, 140, 12), Color("3a2f40"))
	draw_rect(Rect2(p.x - 58, p.y - 52, 116, 16), Color("f5f0e6"))
	for i in 9:
		draw_rect(Rect2(p.x - 52 + i * 12, p.y - 52, 6, 9), Color("1a141c"))
	draw_rect(Rect2(p.x - 60, p.y - 22, 9, 22), dark)
	draw_rect(Rect2(p.x + 51, p.y - 22, 9, 22), dark)
	draw_line(Vector2(p.x - 52, p.y - 88), Vector2(p.x - 14, p.y - 88), Color(1, 1, 1, 0.25), 3.0)
	if broken:
		Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_stool(p: Vector2) -> void:
	for x in [-20.0, 16.0]:
		draw_line(p + Vector2(x, -38), p + Vector2(x * 1.2, 0), Color("5e3b24"), 5.0)
	Art.rrect(self, Rect2(p.x - 28, p.y - 48, 56, 14), 6, Color("b23a48"))
	draw_rect(Rect2(p.x - 26, p.y - 36, 52, 5), Color("5e3b24"))


func _draw_bag(p: Vector2) -> void:
	if _own("h_cop", p):
		return
	Art.ellipse(self, p + Vector2(0, -24), 23, 25, Color("222027"))
	Art.poly(self, [p + Vector2(-8, -46), p + Vector2(8, -46), p + Vector2(0, -56)], Color("222027"))
	draw_line(p + Vector2(-10, -30), p + Vector2(-2, -14), Color(1, 1, 1, 0.2), 3.0)


func _draw_splat(p: Vector2, lt: float) -> void:
	var s := minf(1.0, lt * 8.0)
	Art.ellipse(self, p + Vector2(0, -4), 60 * s, 10 * s, Color("e04a5a"))
	for i in 6:
		var a := i * 1.1
		var d := Vector2(cos(a) * 46.0, -absf(sin(a)) * 14.0) * s
		Art.circle(self, p + d, 8, Color("e04a5a"))
		draw_arc(p + d * 1.3 + Vector2(0, -4), 10, PI, TAU, 8, Color("3f8a3a"), 4.0)
	for i in 8:
		Art.ellipse(self, p + Vector2(-40 + i * 11, -6 - (i % 3) * 3), 2, 3, Art.INK)
	Art.ellipse(self, p + Vector2(8, -6), 20, 6, Color("222027"))


func _draw_fan(hub: Vector2, ang: float, wob: float) -> void:
	for i in 4:
		var a := ang + i * PI * 0.5
		var tip := hub + Vector2(cos(a) * 54.0, sin(a) * 12.0 + wob * 40.0 * cos(a))
		draw_line(hub, tip, Color("a0694a"), 10.0, true)
	Art.circle(self, hub, 11, Color("8a8f99"))
	Art.circle(self, hub + Vector2(0, 8), 7, Color("fff2a8"))


func _draw_cactus(p: Vector2, wob: float) -> void:
	if _own("h_kaktus", p, wob):
		return
	Art.xform(self, p, wob, Vector2.ONE)
	Art.poly(self, [Vector2(-20, -24), Vector2(20, -24), Vector2(15, 0), Vector2(-15, 0)], Color("c8693f"))
	draw_rect(Rect2(-22, -28, 44, 7), Color("b35a33"))
	Art.rrect(self, Rect2(-10, -60, 20, 36), 9, Color("4f9a4a"))
	Art.rrect(self, Rect2(-22, -50, 10, 18), 5, Color("4f9a4a"))
	Art.rrect(self, Rect2(12, -54, 10, 16), 5, Color("4f9a4a"))
	for i in 6:
		draw_line(Vector2(-10 + (i % 2) * 20, -54 + i * 5), Vector2(-14 + (i % 2) * 28, -56 + i * 5), Art.INK, 1.0)
	Art.circle(self, Vector2(0, -62), 5, Color("f38bb3"))
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_pot(p: Vector2, broken: bool) -> void:
	if broken:
		Art.poly(self, [p + Vector2(-26, 0), p + Vector2(-14, -18), p + Vector2(-4, 0)], Color("c8693f"))
		Art.poly(self, [p + Vector2(6, 0), p + Vector2(16, -14), p + Vector2(28, 0)], Color("c8693f"))
		Art.ellipse(self, p + Vector2(0, -3), 30, 6, Color("5e3b24"))
		Art.circle(self, p + Vector2(-2, -10), 7, Color("e2445c"))
		return
	if _own("h_saksi", p):
		return
	Art.poly(self, [p + Vector2(-20, -30), p + Vector2(20, -30), p + Vector2(14, 0), p + Vector2(-14, 0)], Color("c8693f"))
	for i in 4:
		draw_line(p + Vector2(0, -30), p + Vector2(-12 + i * 8, -46 - (i % 2) * 6), Color("4f8a3a"), 2.0)
		Art.circle(self, p + Vector2(-12 + i * 8, -48 - (i % 2) * 6), 6, Color("e2445c"))


func _draw_meteor(p: Vector2, from: Vector2) -> void:
	var dir := (from - p).normalized()
	for i in 10:
		var k := float(i) / 10.0
		Art.circle(self, p + dir * (i * 20.0), 24.0 * (1.0 - k), Color(1, 0.55 + 0.4 * k, 0.2, 0.5 * (1.0 - k)))
	Art.circle(self, p, 40, Color(1, 0.6, 0.2, 0.3))
	if _rock(p, t * 7.0):
		return
	Art.circle(self, p, 26, Color("8a5a3b"))
	Art.circle(self, p + Vector2(-6, -6), 8, Color("6b4430"))
	Art.circle(self, p, 26, Color(1, 0.7, 0.3, 0.35))


func _draw_crater(p: Vector2, lt: float) -> void:
	Art.ellipse(self, p + Vector2(0, 2), 90, 14, Color("3a302e"))
	if not _rock(p + Vector2(0, -14), 0.5):
		Art.circle(self, p + Vector2(0, -12), 24, Color("6b4430"))
	Art.circle(self, p + Vector2(0, -12), 24, Color(1, 0.5, 0.2, maxf(0.0, 0.6 - lt * 0.3)))
	for i in 5:
		var k := fmod(lt * 0.4 + i * 0.2, 1.0)
		Art.circle(self, p + Vector2(sin(i * 2.3) * 30.0, -30.0 - k * 160.0), 14.0 + k * 26.0, Color(0.35, 0.33, 0.35, 0.5 * (1.0 - k)))
	if lt < 0.4:
		Art.circle(self, p + Vector2(0, -20), 140.0 * lt / 0.4, Color(1, 0.9, 0.6, 0.6 * (1.0 - lt / 0.4)))


func _draw_crate(p: Vector2, r: float) -> void:
	if _own("h_kasa", p, r):
		return
	Art.xform(self, p, r, Vector2.ONE)
	draw_rect(Rect2(-30, -40, 60, 40), Color("c48c5c"))
	draw_rect(Rect2(-30, -40, 60, 6), Color("9b6b43"))
	draw_rect(Rect2(-30, -20, 60, 5), Color("9b6b43"))
	for i in 3:
		Art.circle(self, Vector2(-18 + i * 18, -42), 9, Color("f2a33a"))
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_mannequin(p: Vector2, r: float) -> void:
	Art.xform(self, p, r, Vector2.ONE)
	draw_line(Vector2(0, -6), Vector2(0, 0), Color("8a8f99"), 4.0)
	Art.ellipse(self, Vector2(0, 0), 18, 4, Color("8a8f99"))
	Art.xform(self, p + Vector2(0, -62).rotated(r), r, Vector2(0.95, 0.95))
	Art.person(self, {"facing": -1.0, "hair_style": "bald", "skin": Color("e8e0d0"), "shirt": Color("e0453a"),
		"pants": Color("e8e0d0"), "shoe": Color("e8e0d0"), "skirt": true, "pose": "give"})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_chandelier(p: Vector2, r: float, broken: bool = false) -> void:
	var gold := Color("e0b44a")
	if not broken and Art.actor(self, "h_avize", p + Vector2(0, 62).rotated(r), 1.0, r):
		return
	Art.xform(self, p, r, Vector2.ONE)
	if broken:
		for i in 9:
			Art.poly(self, [Vector2(-60 + i * 15, 14), Vector2(-56 + i * 15, 4 - (i % 3) * 3), Vector2(-52 + i * 15, 14)], Color("d8f4ff"))
		Art.ellipse(self, Vector2(0, 10), 50, 8, gold.darkened(0.2))
	else:
		Art.circle(self, Vector2.ZERO, 10, gold)
		for side in [-1.0, 1.0]:
			draw_arc(Vector2(side * 26.0, 0), 26, 0.0, PI, 10, gold, 4.0, true)
			for j in 2:
				var cp := Vector2(side * (26.0 + j * 22.0), 10 + j * 4)
				Art.circle(self, cp, 4, gold)
				Art.poly(self, [cp + Vector2(-4, 4), cp + Vector2(4, 4), cp + Vector2(0, 18)], Color("d8f4ff"))
				Art.ellipse(self, cp + Vector2(0, -10), 3, 6, Color("ffe08a"))
		Art.poly(self, [Vector2(-6, 8), Vector2(6, 8), Vector2(0, 30)], Color("d8f4ff"))
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
