extends Hazard
## Etobur bitki: ağzını açar, baş hizasına atılır. Eğil ya da araya gir.

const REST := Vector2(0, -150)

var st := 0
var stt := 0.0
var dir := -1.0
var head := REST
var hitdone := false


func configure(k: String) -> void:
	kind = k
	seg_w = 460.0


func _process(delta: float) -> void:
	t += delta
	stt += delta
	var p := px()
	var active := absf(p) < 560.0
	match st:
		0:
			head = REST + Vector2(sin(t * 2.0) * 6.0, sin(t * 1.3) * 4.0)
			if active and stt > 1.0:
				st = 1
				stt = 0.0
				dir = signf(p) if p != 0.0 else -1.0
				Sfx.play("hiss")
		1:
			head = REST + Vector2(sin(stt * 50.0) * 3.0 - dir * 12.0, -6)
			if stt > 0.6:
				st = 2
				stt = 0.0
				hitdone = false
				Sfx.play("chomp")
		2:
			var k := minf(1.0, stt / 0.13)
			head = REST.lerp(Vector2(dir * 170.0, -86.0), 1.0 - pow(1.0 - k, 3.0))
			if not hitdone and player.alive and Rect2(head.x - 30, head.y - 24, 60, 44).intersects(prect()):
				hitdone = true
				if hit("etobur", "hidden"):
					st = 4
					stt = 0.0
					say("*geğirme*", Vector2(0, -230), 2.0)
				else:
					say("Pöh! Antihistaminik tadı!", Vector2(0, -230), 1.6)
			if stt > 0.3 and st == 2:
				st = 3
				stt = 0.0
		3:
			head = Vector2(dir * 170.0, -86.0).lerp(REST, minf(1.0, stt / 0.4))
			if stt > 0.4:
				st = 0
				stt = 0.0
		4:
			head = REST + Vector2(0, sin(stt * 8.0) * 5.0)
	queue_redraw()


func _draw() -> void:
	var pot := Art.tex("p_planter")
	if pot == null:
		Art.poly(self, [Vector2(-46, -64), Vector2(46, -64), Vector2(34, 0), Vector2(-34, 0)], Color("c8693f"))
		draw_rect(Rect2(-50, -72, 100, 12), Color("b35a33"))
		for i in 3:
			Art.ellipse(self, Vector2(-30 + i * 30, -74), 18, 7, Color("4f9a4a"))
	var pts := PackedVector2Array()
	for i in 13:
		var k := float(i) / 12.0
		var mid := Vector2(-dir * 30.0, -120)
		var a := Vector2(0, -68).lerp(mid, k)
		var b := mid.lerp(head, k)
		pts.append(a.lerp(b, k))
	draw_polyline(pts, Art.INK, 18.0)
	draw_polyline(pts, Color("3f8a3a"), 14.0)
	draw_polyline(pts, Color("7cc45a"), 4.0)
	# dikenler: sapın iki yanında sırayla
	for i in range(2, 12, 2):
		var nrm := (pts[i + 1] - pts[i]).normalized().orthogonal() * (1.0 if i % 4 == 0 else -1.0)
		var tng := nrm.orthogonal() * 4.0
		Art.poly(self, [pts[i] + nrm * 7.0 - tng, pts[i] + nrm * 7.0 + tng, pts[i] + nrm * 17.0], Color("e8f0c8"))
	if pot:
		Art.sprite(self, pot, Vector2.ZERO)
	var f := dir if st >= 1 else -1.0
	var open := 0.15
	if st == 1:
		open = 0.9
	elif st == 2:
		open = 0.9 - minf(1.0, stt / 0.13) * 0.8
	elif st == 4:
		open = 0.05 + absf(sin(stt * 8.0)) * 0.2
	# görselde ağız hep açık: kapanırken dikeyde basılır
	var ht := Art.tex("h_etobur")
	if ht:
		var hh := ht.get_height() * Art.PIX
		Art.actor(self, "h_etobur", head + Vector2(0, hh * 0.5), f, 0.0, Vector2(1.0, 0.62 + 0.42 * open))
		return
	draw_set_transform(head, 0.0, Vector2(f, 1.0))
	Art.ellipse(self, Vector2(8, 0), 22, 18, Color("b8323f"))
	for s: float in [-1.0, 1.0]:
		var ang := s * open * 0.9
		draw_set_transform(head, ang * f, Vector2(f, 1.0))
		Art.arc_cap(self, Vector2(8, 0), 26, PI if s < 0.0 else 0.0, TAU if s < 0.0 else PI, 1.0, Color("5fae4f"))
		for q in 5:
			var tx := -10.0 + q * 9.0
			Art.poly(self, [Vector2(tx, s * 2.0), Vector2(tx + 4, s * 11.0), Vector2(tx + 8, s * 2.0)], Color("fffaf2"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Art.circle(self, head + Vector2(-f * 6.0, -24), 5, Color.WHITE)
	Art.circle(self, head + Vector2(-f * 5.0, -24), 2.5, Art.INK)
