extends Hazard
## Komşu teyze: kapıdan fırlar, yakalarsa bırakmaz.

const SCALE := 0.78

var st := 0
var stt := 0.0
var ax := 0.0
var face := -1.0
var door_open := 0.0
var grabbed := false
var tea_said := false


func configure(k: String) -> void:
	kind = k
	seg_w = 500.0


func _process(delta: float) -> void:
	t += delta
	stt += delta
	var p := px()
	match st:
		0:
			if p > -390.0:
				st = 1
				stt = 0.0
				Sfx.play("door")
				say("Oğluuum! Dur bi dakka!", Vector2(0, -200), 2.0)
		1:
			door_open = minf(1.0, door_open + delta * 4.0)
			if stt > 0.55:
				st = 2
				stt = 0.0
		2:
			face = signf(p - ax) if p != ax else face
			var spd := 115.0 if p < ax else 175.0
			ax += face * spd * delta
			if stt > 4.2:
				st = 3
				say("Hıh! Bu zamanın gençleri...", Vector2(ax, -110), 1.8)
		3:
			face = -signf(ax) if ax != 0.0 else face
			ax = move_toward(ax, 0.0, 130.0 * delta)
			if ax == 0.0:
				st = 4
				Sfx.play("door", 0.0, 0.8)
		4:
			door_open = maxf(0.0, door_open - delta * 3.0)
		5:
			face = -signf(ax) if ax != 0.0 else face
			ax = move_toward(ax, 0.0, 220.0 * delta)
			if ax == 0.0:
				door_open = maxf(0.0, door_open - delta * 3.0)
				if door_open <= 0.0 and not tea_said:
					tea_said = true
					Sfx.play("door", 0.0, 0.7)
					say("Çay koyayım mı oğlum?", Vector2(0, -190), 2.4)
	if st == 2 and not grabbed and player.alive:
		if Rect2(ax - 18, -86, 36, 86).intersects(prect()):
			grabbed = true
			if hit("teyze", "hidden"):
				st = 5
				stt = 0.0
				say("Gel bakayım içeri!", Vector2(ax, -110), 1.4)
			else:
				st = 3
				say("Aa, kulaklık takmış...", Vector2(ax, -110), 1.6)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-52, -178, 104, 178), Color("5e3b24"))
	draw_rect(Rect2(-44, -170, 88, 170), Color("2a1c14"))
	Art.poly(self, [Vector2(-44, -170), Vector2(44, -170), Vector2(44, 0), Vector2(-44, 0)], Color(1, 0.8, 0.5, 0.25 * door_open))
	var dw := 88.0 * (1.0 - door_open * 0.85)
	var dt := Art.tex("apt_kapi")
	if dt:
		# kapı menteşesinden açılır: görsel sol kenara doğru daralır
		Art.xform(self, Vector2(-54, 2), 0.0, Vector2(dw / 88.0, 1.0))
		Art.sprite(self, dt, Vector2(54, 0))
		Art.xform(self, Vector2.ZERO)
	else:
		draw_rect(Rect2(-44, -170, dw, 170), Color("8a5a3b"))
	if dw > 30.0 and dt == null:
		Art.circle(self, Vector2(-44 + dw - 10, -80), 4, Color("e0b44a"))
	Art.rrect(self, Rect2(-20, -206, 40, 22), 4, Color("e0b44a"))
	Art.text(self, Vector2(-20, -189), "5", 16, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 40, true)
	Art.rrect(self, Rect2(-44, -4, 88, 8), 3, Color("3fb8a0"))
	if st >= 2 and not (st == 5 and ax == 0.0 and door_open <= 0.0) and not (st == 4):
		var walking := st == 2 or st == 3 or (st == 5 and ax != 0.0)
		Art.xform(self, Vector2(ax, -56.0 * SCALE), 0.0, Vector2(SCALE, SCALE))
		Art.person(self, {"facing": face, "hair_style": "scarf", "hair": Color("8e5ea2"), "shirt": Color("c05c7e"),
			"pants": Color("5a4a6a"), "skirt": true, "outfit": "hirka", "extra": ["gozluk"], "phase": t * 9.0, "swing": 1.0 if walking else 0.0,
			"pose": "up" if st == 2 else "normal", "shoe": Color("3c3f4a")})
		Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
		if st == 5 and ax != 0.0:
			Art.xform(self, Vector2(ax - face * 26.0, -20), -face * 1.2, Vector2.ONE)
			Art.person(self, {"facing": face, "dead": true, "robot": true, "outfit": "pijama", "look": Game.look["pijama"], "hair": Player.HAIR})
			Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
