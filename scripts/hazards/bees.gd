extends Hazard
## Ağaçtaki kovan. Altından geçince arılar kovalar; dursan yakalarlar.

const HIVE := Vector2(46, -232)

var st := 0
var stt := 0.0
var sp := HIVE
var hitdone := false


func configure(k: String) -> void:
	kind = k
	seg_w = 640.0


func _process(delta: float) -> void:
	t += delta
	stt += delta
	var p := px()
	match st:
		0:
			if p > -110.0:
				st = 1
				stt = 0.0
				Sfx.play("buzz")
				say("Bzzzzz!", HIVE + Vector2(0, -40), 1.2)
		1:
			var target := Vector2(p, -70.0)
			sp = sp.move_toward(target, 235.0 * delta)
			if int(stt * 2.0) != int((stt - delta) * 2.0):
				Sfx.play("buzz", -8.0)
			if stt > 5.5:
				st = 2
		2:
			sp = sp.move_toward(HIVE, 220.0 * delta)
	if st == 1 and not hitdone and player.alive and sp.distance_to(Vector2(p, -62.0)) < 38.0:
		hitdone = true
		if not hit("ari", "swell"):
			st = 2
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-16, -270, 32, 270), Color("7a5232"))
	draw_line(Vector2(0, -230), Vector2(60, -250), Color("7a5232"), 8.0)
	var greens := [Color("4f9a4a"), Color("5fae4f"), Color("6fc05c")]
	for i in 7:
		var o := Vector2(cos(i * 0.9) * 60.0, sin(i * 1.3) * 34.0)
		Art.circle(self, Vector2(0, -330) + o, 58, greens[i % 3])
	draw_line(HIVE + Vector2(0, -18), HIVE + Vector2(0, -28), Color("7a5232"), 3.0)
	for i in 4:
		Art.ellipse(self, HIVE + Vector2(0, -12 + i * 9), 18 - absf(i - 1.5) * 3.0, 6, Color("e0b44a") if i % 2 == 0 else Color("c99a2e"))
	Art.circle(self, HIVE + Vector2(0, 10), 4, Art.INK)
	for i in 14:
		var a := t * (5.0 + i * 0.4) + i * 2.1
		var r := 14.0 + (i % 4) * 7.0
		var bp := sp + Vector2(cos(a) * r, sin(a * 1.3) * r * 0.7)
		Art.ellipse(self, bp, 5, 3.5, Color("f2d13a"))
		draw_line(bp + Vector2(-1, -3), bp + Vector2(-1, 3), Art.INK, 1.5)
		Art.circle(self, bp + Vector2(0, -4), 2.5, Color(1, 1, 1, 0.7))
