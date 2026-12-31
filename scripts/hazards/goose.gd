extends Hazard
## Kaz: önce üstüne koşar, geçersen arkandan kovalar.

var gx := 0.0
var vx := 0.0
var st := 0
var stt := 0.0
var hitdone := false


func configure(k: String) -> void:
	kind = k
	seg_w = 560.0


func _process(delta: float) -> void:
	t += delta
	stt += delta
	var p := px()
	var gx0 := gx
	match st:
		0:
			if p > -290.0:
				st = 1
				stt = 0.0
				vx = -360.0
				Sfx.play("honk")
				say("HONK!", Vector2(gx, -80), 1.0)
		1:
			gx += vx * delta
			if gx < p - 50.0 or stt > 2.2:
				st = 2
				stt = 0.0
				vx = 0.0
				Sfx.play("honk", 0.0, 1.2)
				say("HONK HONK!", Vector2(gx, -80), 1.0)
		2:
			var dir := signf(p - gx)
			vx = move_toward(vx, dir * 250.0, 900.0 * delta)
			gx += vx * delta
			if stt > 5.0:
				st = 3
				say("honk.", Vector2(gx, -80), 1.2)
		3:
			vx = move_toward(vx, 0.0, 500.0 * delta)
			gx += vx * delta
	if blocked(Rect2(gx - 26, -52, 52, 48)):
		# kaz eşyaların üstüne çıkamaz, pano altına sığar
		gx = gx0
		vx = 0.0
		if st == 1:
			st = 2
			stt = 0.0
	if (st == 1 or st == 2) and not hitdone and player.alive and stomp_check(Rect2(gx - 26, -52, 52, 52)):
		hitdone = true
		st = 3
		vx = 200.0 * signf(p - gx)
		say("HONK?!", Vector2(gx, -80), 1.0)
	if (st == 1 or st == 2) and not hitdone and player.alive:
		graze(Rect2(gx - 26, -52, 52, 52))
		if Rect2(gx - 26, -52, 52, 52).intersects(prect()):
			hitdone = true
			var d := signf(vx) if vx != 0.0 else -1.0
			if not hit("kaz", "launch", {"v": Vector2(d * 620.0, -950.0), "spin": d * 10.0}):
				st = 3
				vx = -d * 300.0
				say("*bisküvi kıtır*", Vector2(gx, -80), 1.2)
	queue_redraw()


func _draw() -> void:
	var f := -1.0 if vx < 0.0 or (st == 0) else 1.0
	var p := Vector2(gx, 0)
	var moving := absf(vx) > 10.0
	# saldırırken öne eğilir, beklerken nefes alır
	var lean := f * 0.22 if st == 1 or st == 2 else 0.0
	if Art.actor(self, "h_kaz", p, f, lean, Vector2(1.0, 1.0 + (0.0 if moving else sin(t * 3.0) * 0.03)), Color.WHITE, t * 20.0, 3.0 if moving else 0.0):
		return
	for i in 2:
		var ph := t * 20.0 + i * PI
		var lx := p.x - 6 + i * 12
		draw_line(Vector2(lx, -14), Vector2(lx + (sin(ph) * 7.0 if moving else 0.0), 0), Color("f2a33a"), 4.0)
	Art.ellipse(self, p + Vector2(0, -24), 26, 14, Color.WHITE)
	Art.poly(self, [p + Vector2(-f * 22.0, -30), p + Vector2(-f * 36.0, -36), p + Vector2(-f * 22.0, -20)], Color.WHITE)
	var neck_end := p + Vector2(f * 22.0, -60)
	if st == 1 or st == 2:
		neck_end = p + Vector2(f * 42.0, -36)
	elif st == 0:
		neck_end = p + Vector2(f * 26.0, -58 + sin(t * 3.0) * 20.0 * (0.5 + 0.5 * sin(t)))
	draw_line(p + Vector2(f * 14.0, -28), neck_end, Color.WHITE, 12.0, true)
	Art.circle(self, neck_end, 10, Color.WHITE)
	Art.poly(self, [neck_end + Vector2(f * 6.0, -4), neck_end + Vector2(f * 22.0, 0), neck_end + Vector2(f * 6.0, 5)], Color("f2a33a"))
	Art.circle(self, neck_end + Vector2(f * 3.0, -3), 2.5, Art.INK)
	draw_line(neck_end + Vector2(-f * 2.0, -10), neck_end + Vector2(f * 8.0, -6), Art.INK, 2.5)
	draw_line(p + Vector2(-10, -26), p + Vector2(10, -22), Color("dcdcdc"), 3.0)
