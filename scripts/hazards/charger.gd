extends Hazard
## Üstüne koşan / uçan şeyler.
## Yerdekiler (kedi, velet, scooter, köpek, chihuahua, karpuz, yolcu, koşucu): zıpla.
## Baş hizasındakiler (güvercin, martı, frizbi, domates, olta): eğil.

const STALL_X := 420.0
const STOMPABLE := ["kedi", "velet", "scooter", "kopek", "cihuahua", "karpuz", "yolcu", "kosucu", "indirim", "aski", "bekci"]

var ents: Array = []
var triggered := false
var dog_t := -1.0
var hook_t := -1.0
var throw_t := -1.0


func configure(k: String) -> void:
	kind = k
	match k:
		"guvercin", "marti":
			seg_w = 440.0
		"frizbi", "domates", "karpuz":
			seg_w = 540.0
		"indirim":
			seg_w = 460.0
		"olta":
			seg_w = 420.0
		_:
			seg_w = 380.0


func setup() -> void:
	if kind == "kedi":
		ents.append(_ent("kedi", 0.0, 0.0, false))
	elif kind == "cihuahua":
		ents.append(_ent("cihuahua", 0.0, 0.0, false))


func _ent(k: String, x: float, vx: float, active: bool) -> Dictionary:
	var e := {"k": k, "x": x, "y": 0.0, "vx": vx, "vy": 0.0, "active": active, "hit": false, "t": 0.0, "flee": false}
	match k:
		"kedi":
			e["w"] = 46.0
			e["h"] = 30.0
			e["death"] = "kedi"
			e["style"] = "trip"
		"velet":
			e["w"] = 64.0
			e["h"] = 84.0
			e["death"] = "velet"
			e["style"] = "launch"
		"scooter":
			e["w"] = 50.0
			e["h"] = 86.0
			e["death"] = "scooter"
			e["style"] = "launch"
		"guvercin":
			e["w"] = 24.0
			e["h"] = 16.0
			e["y"] = -88.0
			e["death"] = "guvercin"
			e["style"] = "carried"
		"marti":
			e["w"] = 56.0
			e["h"] = 22.0
			e["y"] = -330.0
			e["death"] = "marti"
			e["style"] = "launch"
		"frizbi":
			e["w"] = 36.0
			e["h"] = 12.0
			e["y"] = -90.0
			e["death"] = "frizbi"
			e["style"] = "launch"
		"kopek":
			e["w"] = 66.0
			e["h"] = 52.0
			e["death"] = "kopek"
			e["style"] = "launch"
		"cihuahua":
			e["w"] = 32.0
			e["h"] = 26.0
			e["death"] = "cihuahua"
			e["style"] = "trip"
		"karpuz":
			e["w"] = 46.0
			e["h"] = 40.0
			e["death"] = "karpuz"
			e["style"] = "squash"
		"domates":
			e["w"] = 22.0
			e["h"] = 20.0
			e["y"] = -88.0
			e["death"] = "domates"
			e["style"] = "trip"
		"yolcu", "kosucu":
			e["w"] = 40.0
			e["h"] = 80.0
			e["death"] = k
			e["style"] = "launch"
		"olta":
			e["w"] = 26.0
			e["h"] = 14.0
			e["y"] = -90.0
			e["death"] = "olta"
			e["style"] = "carried"
		"indirim", "bekci":
			e["w"] = 40.0
			e["h"] = 80.0
			e["death"] = k
			e["style"] = "launch"
		"aski":
			e["w"] = 70.0
			e["h"] = 64.0
			e["death"] = "aski"
			e["style"] = "trip"
	return e


func _process(delta: float) -> void:
	t += delta
	var p := px()
	match kind:
		"kedi", "cihuahua":
			var e: Dictionary = ents[0]
			# tek seferlik: çukura düşüp kaybolunca (active=false) yeniden doğup havlamasın
			if not triggered and not e["active"] and p > -270.0:
				triggered = true
				e["active"] = true
				e["vx"] = (-600.0 if kind == "kedi" else -470.0) * (1.0 if p < 0.0 else -1.0)
				if kind == "kedi":
					Sfx.play("meow")
					say("MİYAV!", Vector2(0, -50), 1.0)
				else:
					Sfx.play("yap")
					say("HAV HAV HAV!", Vector2(0, -50), 1.2)
		"velet", "scooter":
			if not triggered and p > -560.0:
				triggered = true
				ents.append(_ent(kind, p + 820.0, -440.0 if kind == "velet" else -680.0, true))
				warn(1)
				Sfx.play("bell" if kind == "velet" else "whirr")
		"guvercin":
			if not triggered and p > -520.0:
				triggered = true
				for i in 7:
					var e2 := _ent("guvercin", p + 800.0 + i * 30.0, -390.0, true)
					e2["y"] = -88.0 - float(i % 3) * 7.0
					ents.append(e2)
				warn(1)
				Sfx.play("flap")
		"marti":
			if not triggered and p > -520.0:
				triggered = true
				ents.append(_ent("marti", p + 820.0, -500.0, true))
				warn(1)
				Sfx.play("squawk")
		"frizbi":
			if not triggered and p > -560.0:
				triggered = true
				ents.append(_ent("frizbi", p + 820.0, -560.0, true))
				warn(1)
				dog_t = 1.15
		"karpuz":
			if not triggered and p > -240.0:
				triggered = true
				ents.append(_ent("karpuz", STALL_X - 40.0, -540.0, true))
				Sfx.play("thump")
				say("Kaçtı! Karpuz kaçtı!", Vector2(STALL_X + 30.0, -190.0), 1.4)
		"domates":
			# önce bağırır ve uyarı verir, domatesi biraz sonra atar
			if not triggered and p > -200.0:
				triggered = true
				throw_t = 0.6
				warn(1)
				Sfx.play("pop", -4.0, 0.8)
				say("Hooop! Eğil abi!", Vector2(STALL_X + 30.0, -190.0), 1.2)
		"yolcu":
			if not triggered and p > -560.0:
				triggered = true
				ents.append(_ent("yolcu", p + 820.0, -560.0, true))
				warn(1)
				Sfx.play("thump")
				say("Tutun kapıyıı!", Vector2(p + 380.0, -170.0), 1.4)
		"indirim":
			if not triggered and p > -560.0:
				triggered = true
				for i in 3:
					var e3 := _ent("indirim", p + 860.0 + i * 46.0, -470.0, true)
					e3["look"] = i
					ents.append(e3)
				warn(1)
				Sfx.play("thump", 0.0, 0.9)
				say("İNDİRİİİM!", Vector2(p + 420.0, -170.0), 1.4)
		"aski":
			if not triggered and p > -520.0:
				triggered = true
				ents.append(_ent("aski", p + 820.0, -520.0, true))
				warn(1)
				Sfx.play("whirr", -2.0, 0.7)
				say("Tıkır tıkır tıkır...", Vector2(p + 420.0, -150.0), 1.2)
		"bekci":
			if not triggered and p > -560.0:
				triggered = true
				ents.append(_ent("bekci", p + 840.0, -540.0, true))
				warn(1)
				Sfx.play("whistle", -2.0, 1.8)
				say("DUR! KIPIRDAMA!", Vector2(p + 420.0, -170.0), 1.4)
		"kosucu":
			if not triggered and p > 40.0:
				triggered = true
				ents.append(_ent("kosucu", p - 900.0, 520.0, true))
				warn(-1)
				Sfx.play("thump", -2.0, 1.3)
				say("Pıt pıt pıt...", Vector2(p - 300.0, -140.0), 1.2)
		"olta":
			if not triggered and p > 10.0:
				triggered = true
				hook_t = 0.95
				warn(-1)
				say("Bak şimdi nasıl atıyorum!", Vector2(-60.0, -170.0), 1.2)
	if hook_t > 0.0:
		hook_t -= delta
		if hook_t <= 0.0:
			ents.append(_ent("olta", -60.0, 700.0, true))
			warn(-1)
			Sfx.play("whirr", 0.0, 1.6)
			say("Vıııın!", Vector2(-60.0, -170.0), 1.0)
	if throw_t > 0.0:
		throw_t -= delta
		if throw_t <= 0.0:
			ents.append(_ent("domates", STALL_X - 30.0, -620.0, true))
			Sfx.play("pop")
	if dog_t > 0.0:
		dog_t -= delta
		if dog_t <= 0.0:
			ents.append(_ent("kopek", px() - 820.0, 640.0, true))
			warn(-1)
			Sfx.play("bark")
			say("HAV!", Vector2(px() - 420.0, -120.0), 1.0)
	var pr := prect()
	for e in ents:
		if not e["active"]:
			continue
		e["t"] = float(e["t"]) + delta
		if not e.has("placed"):
			# duvarın içinde doğduysa oyuncuya doğru boş yere kaydır
			e["placed"] = true
			var n := 0
			while n < 60 and blocked(_body(e)):
				e["x"] = float(e["x"]) + signf(float(e["vx"])) * 20.0
				n += 1
		if e.get("fall", false):
			# çukura düştü: yavaşlayarak aşağı, ekrandan çıkınca kaybolur
			e["vy"] = float(e["vy"]) + 1900.0 * delta
			e["y"] = float(e["y"]) + float(e["vy"]) * delta
			e["x"] = float(e["x"]) + float(e["vx"]) * 0.35 * delta
			if float(e["y"]) > 420.0:
				e["active"] = false
			continue
		# zaten bir engelin içindeyse (dönünce yine çarpıp yerinde titremesin) içinden geçsin
		var stuck := blocked(_body(e))
		e["x"] = float(e["x"]) + float(e["vx"]) * delta
		if not e["flee"] and e["k"] in STOMPABLE and float(e["y"]) > -4.0 and over_pit(float(e["x"]), float(e["w"]) * 0.3):
			e["fall"] = true
			e["hit"] = true
			e["vy"] = -120.0
			pit_fall_fx(float(e["x"]), ["Aaaa!", "Çukur?!", "Annee!", "Ups!"][randi() % 4])
			continue
		if not stuck and not e["flee"] and not e["hit"] and blocked(_body(e)):
			if e["k"] in STOMPABLE:
				# kat farkı ya da alçak pano: geri dön
				e["x"] = float(e["x"]) - float(e["vx"]) * delta
				e["vx"] = -float(e["vx"])
				if not e.has("turned"):
					e["turned"] = true
					say("?!", Vector2(float(e["x"]), -float(e["h"]) - 24.0), 0.7)
			else:
				# uçanlar engele çarpınca yukarı kaçar
				e["flee"] = true
				e["vy"] = -150.0
		if e["k"] == "marti" and not e["flee"]:
			var dx: float = float(e["x"]) - p
			e["y"] = -90.0 - clampf(dx * 0.4, 0.0, 260.0) if dx > 0.0 else -90.0 + dx * 0.5
		if e["flee"]:
			e["vy"] = float(e["vy"]) - 900.0 * delta
			e["y"] = float(e["y"]) + float(e["vy"]) * delta
		if e["k"] == "cihuahua":
			e["y"] = -absf(sin(float(e["t"]) * 14.0)) * 14.0
		if e["hit"] or e["flee"]:
			continue
		if float(e["y"]) < -60.0 and float(e["t"]) > 0.25:
			tip("duck")
		var w: float = e["w"]
		var h: float = e["h"]
		var r := Rect2(float(e["x"]) - w * 0.5, float(e["y"]) - h, w, h)
		if e["k"] in STOMPABLE and stomp_check(r):
			e["hit"] = true
			e["flee"] = true
			e["vy"] = -150.0
			say(["Ay!", "Hey!", "Kafam!", "Pardon?!"][randi() % 4], Vector2(float(e["x"]), -110.0), 0.9)
			stage.burst(position + Vector2(float(e["x"]), float(e["y"]) - h), "star", 6, Art.YELLOW)
			continue
		if float(e["t"]) > 0.3 and float(e["y"]) > -40.0 and e["k"] in STOMPABLE:
			tip("stomp")
		if r.intersects(pr) and player.ducking and not player.can_stand() and e["k"] in STOMPABLE:
			# pano altında eğilmiş oyuncunun kaçacak yeri yok: koşan sıyrılıp geçer
			if not e.has("squeezed"):
				e["squeezed"] = true
				say("Pardon, pardon!", Vector2(float(e["x"]), -90.0), 0.8)
			continue
		if not e.has("gid"):
			e["gid"] = ents.find(e)
		graze(r, e["gid"])
		if r.intersects(pr):
			e["hit"] = true
			var hp := position + Vector2(float(e["x"]), float(e["y"]) - h * 0.5)
			match e["k"]:
				"domates":
					stage.burst(hp, "splat", 18, Color("e0453a"))
				"karpuz":
					stage.burst(hp, "splat", 16, Color("e85a5a"))
					stage.burst(hp, "debris", 6, Color("3f8a3a"))
				"guvercin", "marti":
					stage.burst(hp, "leaf", 6, Color("e6e8ee"))
				_:
					stage.burst(hp, "dust", 8)
			var dir := signf(float(e["vx"]))
			var data := {"v": Vector2(dir * 520.0, -820.0), "spin": dir * 9.0}
			if not hit(e["death"], e["style"], data):
				e["flee"] = true
				e["vy"] = -200.0
				if e["k"] in ["kedi", "kopek", "cihuahua"]:
					say("*bisküvi kıtır*", Vector2(float(e["x"]), -80.0), 1.2)
				elif e["k"] in ["yolcu", "kosucu", "indirim", "bekci"]:
					say("Pardon!", Vector2(float(e["x"]), -120.0), 1.0)
			elif e["k"] == "domates":
				Sfx.play("splat")
	queue_redraw()


## Canlının gövdesi; zemine değmesin diye alttan biraz kısa.
func _body(e: Dictionary) -> Rect2:
	var w: float = e["w"]
	var h: float = e["h"]
	return Rect2(float(e["x"]) - w * 0.5, float(e["y"]) - h, w, h - 4.0)


# ------------------------------------------------------------ çizim

func _draw() -> void:
	if kind == "karpuz" or kind == "domates":
		_stall(Vector2(STALL_X, 0.0), kind)
	elif kind == "olta":
		_fisher(Vector2(-60.0, 0.0), triggered)
	for e in ents:
		var k: String = e["k"]
		var pos := Vector2(float(e["x"]), float(e["y"]))
		var f := -1.0 if float(e["vx"]) < 0.0 else 1.0
		var et: float = e["t"]
		match k:
			"kedi":
				if not e["active"]:
					_cat_sleep(pos)
				else:
					_cat_run(pos, f, et)
			"velet":
				_bike(pos, f, et)
			"scooter":
				_scooter(pos, f, et)
			"guvercin":
				_pigeon(pos, f, et)
			"marti":
				_gull(pos, f, et)
			"frizbi":
				Art.ellipse(self, pos + Vector2(0, -6), 20, 6, Color("e0453a"))
				Art.ellipse(self, pos + Vector2(0, -8), 14, 3, Color("f27d72"))
			"kopek":
				_dog(pos, f, et)
			"cihuahua":
				_chihuahua(pos, f, et, e["active"])
			"karpuz":
				_melon(pos, et)
			"domates":
				Art.circle(self, pos + Vector2(0, -10), 11, Color("e0453a"))
				Art.circle(self, pos + Vector2(-3, -14), 3, Color(1, 1, 1, 0.4))
				Art.poly(self, [pos + Vector2(-5, -20), pos + Vector2(5, -20), pos + Vector2(0, -24)], Color("4f8a3a"))
			"yolcu":
				_runner(pos, f, et, {"hair": Color("2b2233"), "shirt": Color("3c3f4a"), "pants": Color("2e3240"), "outfit": "takim", "case": true}, true)
			"kosucu":
				_runner(pos, f, et, {"hair": Color("e0b44a"), "hair_style": "cap", "shirt": Color("3fb8a0"), "pants": Color("3a4f7a"), "shoe": Color("e0453a")}, false)
			"olta":
				_hook(pos)
			"indirim":
				var looks := [
					{"hair": Color("8a5a8a"), "hair_style": "scarf", "shirt": Color("6c8ed8"), "pants": Color("4a3b5c"), "skirt": true, "outfit": "hirka"},
					{"hair": Color("c98a2b"), "hair_style": "bun", "shirt": Color("e86fa4"), "pants": Color("3c3f4a"), "skirt": true, "outfit": "elbise"},
					{"hair": Color("5a4a6a"), "hair_style": "curly", "shirt": Color("5fae7e"), "pants": Color("4a3b5c"), "skirt": true, "outfit": "hirka", "extra": ["gozluk"]},
				]
				_runner(pos, f, et, looks[int(e.get("look", 0)) % 3], false)
				Art.rrect(self, Rect2(pos.x - f * 22.0 - 10.0, pos.y - 46, 20, 22), 3, Color("ffd166"))
				Art.text(self, pos + Vector2(-f * 22.0 - 9.0, -30), "%", 13, Color("c0392b"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			"bekci":
				_runner(pos, f, et, {"hair": Color("2b3550"), "hair_style": "cap", "shirt": Color("3a4f7a"), "pants": Color("2b2233"), "outfit": "uniforma", "extra": ["biyik"]}, false)
			"aski":
				_rack(pos, et)


func _legs(p: Vector2, et: float, col: Color, spread: float, h: float) -> void:
	for i in 4:
		var ph := et * 22.0 + i * 1.6
		var bx := p.x - spread + i * spread * 0.66
		draw_line(Vector2(bx, p.y - h), Vector2(bx + sin(ph) * 8.0, p.y), col, 4.0, true)


func _cat_sleep(p: Vector2) -> void:
	if Art.actor(self, "h_kedi_uyku", p, 1.0, 0.0, Vector2(1.0, 1.0 + sin(t * 2.4) * 0.05)):
		Art.text(self, p + Vector2(-10, -40 - fmod(t, 1.4) * 12.0), "z", 16, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 3)
		return
	Art.ellipse(self, p + Vector2(0, -12), 26, 13, Color("e39a52"))
	Art.circle(self, p + Vector2(-18, -14), 11, Color("e39a52"))
	Art.poly(self, [p + Vector2(-26, -20), p + Vector2(-22, -32), p + Vector2(-16, -22)], Color("e39a52"))
	Art.poly(self, [p + Vector2(-16, -22), p + Vector2(-10, -32), p + Vector2(-8, -20)], Color("e39a52"))
	draw_arc(p + Vector2(22, -6), 12, -PI * 0.5, PI * 0.5, 10, Color("e39a52"), 6.0)
	draw_line(p + Vector2(-24, -14), p + Vector2(-19, -14), Art.INK, 1.5)
	for i in 3:
		draw_line(p + Vector2(-4 + i * 10, -24), p + Vector2(-2 + i * 10, -14), Color("c77c3a"), 3.0)
	Art.text(self, p + Vector2(-10, -40), "z", 16, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 3)


func _cat_run(p: Vector2, f: float, et: float) -> void:
	if Art.actor(self, "h_kedi", p, f, 0.0, Vector2.ONE, Color.WHITE, et * 20.0, 3.0):
		return
	_legs(p, et, Color("c77c3a"), 18.0, 12.0)
	Art.ellipse(self, p + Vector2(0, -18), 24, 10, Color("e39a52"))
	Art.circle(self, p + Vector2(f * 24.0, -24), 10, Color("e39a52"))
	Art.poly(self, [p + Vector2(f * 18.0, -30), p + Vector2(f * 20.0, -42), p + Vector2(f * 26.0, -32)], Color("e39a52"))
	Art.poly(self, [p + Vector2(f * 26.0, -32), p + Vector2(f * 32.0, -42), p + Vector2(f * 32.0, -28)], Color("e39a52"))
	Art.circle(self, p + Vector2(f * 28.0, -25), 2.0, Art.INK)
	draw_line(p + Vector2(-f * 22.0, -20), p + Vector2(-f * 40.0, -40 + sin(et * 12.0) * 5.0), Color("e39a52"), 5.0, true)


func _bike(p: Vector2, f: float, et: float) -> void:
	if Art.actor(self, "h_velet", p - Vector2(0, absf(sin(et * 14.0)) * 3.0), f, sin(et * 9.0) * 0.03):
		_speed_lines(p, f, 44.0)
		Art.text(self, p + Vector2(-f * 30.0 - 20.0, -122), "DIN DIN!", 22, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true, 4)
		return
	for wx in [-26.0, 26.0]:
		Art.ring(self, p + Vector2(wx, -15), 15, Art.INK, 4)
		draw_line(p + Vector2(wx, -15), p + Vector2(wx, -15) + Vector2(cos(et * 20.0), sin(et * 20.0)) * 13.0, Color("8a8f99"), 2.0)
	draw_line(p + Vector2(-26, -15), p + Vector2(0, -34), Color("3fb8a0"), 5.0)
	draw_line(p + Vector2(26, -15), p + Vector2(0, -34), Color("3fb8a0"), 5.0)
	draw_line(p + Vector2(f * 22.0, -15), p + Vector2(f * 20.0, -48), Color("3fb8a0"), 4.0)
	Art.xform(self, p + Vector2(-f * 4.0, -58), 0.0, Vector2(0.55, 0.55))
	Art.person(self, {"facing": f, "hair_style": "cap", "hair": Color("e0453a"), "shirt": Color("f2d13a"), "pants": Color("3a4f7a"), "pose": "up", "phase": et * 10.0, "shock": true})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	Art.text(self, p + Vector2(-f * 30.0 - 20.0, -110), "DIN DIN!", 22, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true, 4)


func _scooter(p: Vector2, f: float, et: float) -> void:
	if Art.actor(self, "h_scooter", p, f, sin(et * 7.0) * 0.03):
		_speed_lines(p, f, 34.0)
		return
	Art.circle(self, p + Vector2(-18, -7), 7, Art.INK)
	Art.circle(self, p + Vector2(18, -7), 7, Art.INK)
	draw_line(p + Vector2(-22, -12), p + Vector2(22, -12), Color("3c3f4a"), 5.0)
	draw_line(p + Vector2(f * 20.0, -12), p + Vector2(f * 16.0, -70), Color("3c3f4a"), 4.0)
	draw_line(p + Vector2(f * 8.0, -70), p + Vector2(f * 24.0, -70), Color("3c3f4a"), 4.0)
	Art.xform(self, p + Vector2(-f * 2.0, -46), 0.0, Vector2(0.62, 0.62))
	Art.person(self, {"facing": f, "hair_style": "short", "hair": Color("e0b44a"), "shirt": Color("6c8ed8"), "pants": Color("3c3f4a"), "phase": 0.0, "pose": "give"})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 3:
		draw_line(p + Vector2(-f * (34.0 + i * 12.0), -20 - i * 8), p + Vector2(-f * (54.0 + i * 12.0), -20 - i * 8), Color(1, 1, 1, 0.6), 2.0)


func _pigeon(p: Vector2, f: float, et: float) -> void:
	# kanat çırpışı: gövde dikeyde basılıp uzar
	if Art.actor(self, "h_guvercin", p + Vector2(0, 6), f, 0.0, Vector2(1.0, 1.0 if int(et * 14.0) % 2 == 0 else 0.72)):
		return
	Art.ellipse(self, p + Vector2(0, -8), 13, 8, Color("8e929c"))
	Art.circle(self, p + Vector2(f * 11.0, -13), 6, Color("5f6b7a"))
	Art.poly(self, [p + Vector2(f * 16.0, -14), p + Vector2(f * 22.0, -12), p + Vector2(f * 16.0, -11)], Color("f2a33a"))
	var wy := -24.0 if int(et * 14.0) % 2 == 0 else 4.0
	Art.poly(self, [p + Vector2(-6, -10), p + Vector2(6, -10), p + Vector2(-f * 4.0, wy)], Color("b7bcc6"))


func _gull(p: Vector2, f: float, et: float) -> void:
	if Art.actor(self, "h_marti", p + Vector2(0, 10), f, sin(et * 5.0) * 0.12, Vector2(1.0, 0.86 + 0.24 * sin(et * 12.0))):
		return
	var wy := sin(et * 12.0) * 16.0
	Art.poly(self, [p + Vector2(-4, -12), p + Vector2(-34, -24 + wy), p + Vector2(-20, -10)], Color("c9ccd4"))
	Art.poly(self, [p + Vector2(4, -12), p + Vector2(34, -24 + wy), p + Vector2(20, -10)], Color("c9ccd4"))
	Art.ellipse(self, p + Vector2(0, -10), 20, 9, Color.WHITE)
	Art.circle(self, p + Vector2(f * 18.0, -14), 8, Color.WHITE)
	Art.poly(self, [p + Vector2(f * 24.0, -15), p + Vector2(f * 36.0, -12), p + Vector2(f * 24.0, -10)], Color("f2d13a"))
	Art.circle(self, p + Vector2(f * 20.0, -16), 2, Art.INK)
	draw_line(p + Vector2(f * 16.0, -21), p + Vector2(f * 24.0, -18), Art.INK, 2.0)


func _dog(p: Vector2, f: float, et: float) -> void:
	if Art.actor(self, "h_kopek", p, f, 0.0, Vector2.ONE, Color.WHITE, et * 18.0, 4.0):
		return
	var gold := Color("e0a458")
	_legs(p, et, gold.darkened(0.2), 24.0, 20.0)
	Art.ellipse(self, p + Vector2(0, -30), 32, 14, gold)
	Art.circle(self, p + Vector2(f * 32.0, -40), 15, gold)
	Art.ellipse(self, p + Vector2(f * 46.0, -36), 9, 6, gold)
	Art.circle(self, p + Vector2(f * 54.0, -38), 3.5, Art.INK)
	Art.ellipse(self, p + Vector2(f * 26.0, -38), 6, 11, gold.darkened(0.25))
	Art.circle(self, p + Vector2(f * 36.0, -45), 2.5, Art.INK)
	Art.ellipse(self, p + Vector2(f * 44.0, -28), 4, 7, Color("e2445c"))
	draw_line(p + Vector2(-f * 30.0, -32), p + Vector2(-f * 48.0, -46 + sin(et * 25.0) * 8.0), gold, 6.0, true)


func _chihuahua(p: Vector2, f: float, et: float, active: bool) -> void:
	# beklerken öfkeden titrer
	if Art.actor(self, "h_cihuahua", p + Vector2(0.0 if active else roundf(sin(t * 50.0)) * 1.0, 0), f, 0.0, Vector2.ONE, Color.WHITE, et * 26.0, 2.0 if active else 0.0):
		return
	var tan := Color("d9a86c")
	if active:
		_legs(p, et, tan.darkened(0.2), 10.0, 10.0)
	else:
		for x in [-8.0, 8.0]:
			draw_line(p + Vector2(x, -10), p + Vector2(x, 0), tan.darkened(0.2), 3.0)
	Art.ellipse(self, p + Vector2(0, -15), 14, 7, tan)
	Art.circle(self, p + Vector2(f * 14.0, -22), 9, tan)
	Art.poly(self, [p + Vector2(f * 8.0, -26), p + Vector2(f * 2.0, -44), p + Vector2(f * 14.0, -30)], tan)
	Art.poly(self, [p + Vector2(f * 16.0, -30), p + Vector2(f * 24.0, -44), p + Vector2(f * 22.0, -26)], tan)
	Art.circle(self, p + Vector2(f * 17.0, -23), 3.5, Art.INK)
	Art.circle(self, p + Vector2(f * 18.0, -24), 1.2, Color.WHITE)
	draw_line(p + Vector2(-f * 13.0, -16), p + Vector2(-f * 20.0, -26 + sin(et * 30.0) * 4.0), tan, 3.0)


func _stall(p: Vector2, k: String) -> void:
	var seller := {"facing": -1.0, "hair_style": "kasket", "hair": Color("6b5a48"), "shirt": Color("d8c49a"), "pants": Color("3c3f4a"), "outfit": "onluk", "extra": ["biyik"],
		"pose": "up" if triggered and t < 1.5 else "normal"}
	if Art.tex("h_tezgah_" + k):
		Art.xform(self, p + Vector2(-34, -50), 0.0, Vector2(0.9, 0.9))
		Art.person(self, seller)
		Art.actor(self, "h_tezgah_" + k, p + Vector2(76, 0))
		return
	draw_rect(Rect2(p.x - 6, p.y - 190, 8, 190), Color("7a5232"))
	draw_rect(Rect2(p.x + 150, p.y - 190, 8, 190), Color("7a5232"))
	var aw := Rect2(p.x - 20, p.y - 206, 192, 26)
	draw_rect(aw, Color("3fae5f"))
	var sx := aw.position.x
	while sx < aw.end.x - 12.0:
		draw_rect(Rect2(sx, aw.position.y, 16, 26), Color.WHITE)
		sx += 32.0
	Art.rrect(self, Rect2(p.x - 14, p.y - 78, 180, 14), 4, Color("c48c5c"))
	draw_rect(Rect2(p.x - 6, p.y - 64, 164, 64), Color("9b6b43"))
	if k == "karpuz":
		for i in 4:
			Art.circle(self, p + Vector2(18 + i * 34, -92), 18, Color("3f8a3a"))
			draw_arc(p + Vector2(18 + i * 34, -92), 12, -1.0, 1.0, 6, Color("2f6a2a"), 3.0)
		Art.circle(self, p + Vector2(52, -122), 18, Color("3f8a3a"))
		Art.text(self, p + Vector2(-6, -26), "KARPUZ ₺", 22, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_CENTER, 164, true)
	else:
		for i in 9:
			Art.circle(self, p + Vector2(12 + (i % 5) * 32 + (i / 5) * 16, -86 - (i / 5) * 14), 12, Color("e0453a"))
		Art.text(self, p + Vector2(-6, -26), "DOMATES", 22, Color("ffe6c4"), HORIZONTAL_ALIGNMENT_CENTER, 164, true)
	Art.xform(self, p + Vector2(110, -100), 0.0, Vector2(0.8, 0.8))
	Art.person(self, seller)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)


func _melon(p: Vector2, et: float) -> void:
	var mt := Art.tex("h_karpuz")
	if mt:
		Art.xform(self, p + Vector2(0, -20), -et * 9.0)
		Art.sprite(self, mt, Vector2(0, mt.get_height() * Art.PIX * 0.5))
		Art.xform(self, Vector2.ZERO)
		return
	var c := p + Vector2(0, -20)
	Art.circle(self, c, 20, Color("3f8a3a"))
	for i in 3:
		var a := -et * 9.0 + i * 2.1
		draw_line(c + Vector2(cos(a), sin(a)) * 6.0, c + Vector2(cos(a), sin(a)) * 18.0, Color("2f6a2a"), 4.0)
	Art.circle(self, c + Vector2(-6, -8), 4, Color(1, 1, 1, 0.3))


func _runner(p: Vector2, f: float, et: float, look: Dictionary, briefcase: bool) -> void:
	var o := {"facing": f, "phase": et * 14.0, "swing": 1.0, "shock": briefcase}
	o.merge(look)
	Art.xform(self, p + Vector2(0, -56.0 * 0.78), 0.0, Vector2(0.78, 0.78))
	Art.person(self, o)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	_speed_lines(p, f, 26.0)


func _speed_lines(p: Vector2, f: float, x0: float) -> void:
	for i in 3:
		draw_line(p + Vector2(-f * (x0 + i * 12.0), -30 - i * 14), p + Vector2(-f * (x0 + 20.0 + i * 12.0), -30 - i * 14), Color(1, 1, 1, 0.6), 2.0)


func _hook(p: Vector2) -> void:
	draw_line(p + Vector2(0, -8), Vector2(-60, -150), Color(1, 1, 1, 0.7), 1.5)
	draw_arc(p + Vector2(0, -2), 7, 0.0, PI * 1.3, 10, Color("8a8f99"), 3.0)
	Art.circle(self, p + Vector2(-2, -14), 5, Color("e0453a"))


func _fisher(p: Vector2, cast: bool) -> void:
	Px.icon(self, "kova", p + Vector2(-10, -16), Art.PIX)
	Art.xform(self, p + Vector2(-46, -56.0 * 0.85), 0.0, Vector2(0.85, 0.85))
	Art.person(self, {"facing": -1.0, "hair_style": "sapka", "hair": Color("b89a5a"), "under": Color("a8a29a"), "shirt": Color("8aa0b8"), "pants": Color("3a4f7a"),
		"outfit": "yelek", "extra": ["sakal"], "pose": "up" if cast else "normal"})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	if not cast:
		draw_line(p + Vector2(-30, -60), p + Vector2(-150, -170), Color("5e3b24"), 3.0)
		draw_line(p + Vector2(-150, -170), p + Vector2(-170, 0), Color(1, 1, 1, 0.5), 1.0)
	else:
		draw_line(p + Vector2(-30, -60), p + Vector2(0, -150), Color("5e3b24"), 3.0)


func _rack(p: Vector2, et: float) -> void:
	if Art.actor(self, "h_aski", p, 1.0, sin(et * 11.0) * 0.05):
		return
	for wx in [-30.0, 30.0]:
		Art.circle(self, p + Vector2(wx, -6), 6, Art.INK)
		draw_line(p + Vector2(wx, -6), p + Vector2(wx, -6) + Vector2(cos(et * 18.0), sin(et * 18.0)) * 5.0, Color("8a8f99"), 2.0)
	draw_line(p + Vector2(-34, -12), p + Vector2(34, -12), Color("8a8f99"), 4.0)
	draw_line(p + Vector2(-30, -12), p + Vector2(-30, -64), Color("8a8f99"), 4.0)
	draw_line(p + Vector2(30, -12), p + Vector2(30, -64), Color("8a8f99"), 4.0)
	draw_line(p + Vector2(-34, -64), p + Vector2(34, -64), Color("b7bcc6"), 4.0)
	var cols := [Color("e0453a"), Color("6c8ed8"), Color("ffd166"), Color("5fae7e"), Color("e86fa4")]
	for i in 5:
		var hx := -24.0 + i * 12.0
		var sw := sin(et * 10.0 + i) * 3.0
		Art.poly(self, [Vector2(hx - 6 + sw, -60) + p, Vector2(hx + 6 + sw, -60) + p, Vector2(hx + 8 + sw, -24) + p, Vector2(hx - 8 + sw, -24) + p], cols[i])
