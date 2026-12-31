extends Hazard
## Kişisel bulut: peşine takılır, durursan çarpar.

var st := 0
var cx := 0.0
var cy := -450.0
var ph := 0
var pt := 0.0
var lock_x := 0.0
var strikes := 0
var alpha := 0.0
var bolt_t := -1.0
var scorches: Array = []


func configure(k: String) -> void:
	kind = k
	seg_w = 900.0


func _process(delta: float) -> void:
	t += delta
	var p := px()
	if st == 0 and p > -60.0:
		st = 1
		cx = p - 300.0
		Sfx.play("rumble")
		stage.float_text(position + Vector2(p, -330), "Kişisel bir bulutun var!", Color("b7bcc6"))
	if st == 1:
		alpha = minf(1.0, alpha + delta * 2.0)
		match ph:
			0:
				cx = move_toward(cx, p, 340.0 * delta)
				pt += delta
				if (pt > 1.0 and absf(cx - p) < 50.0) or pt > 2.4:
					ph = 1
					pt = 0.0
					lock_x = cx
					Sfx.play("crackle")
			1:
				pt += delta
				if pt > 0.6:
					ph = 2
					pt = 0.0
					bolt_t = 0.0
					strikes += 1
					scorches.append(lock_x)
					Sfx.play("thunder")
					if absf(px() - lock_x) < 36.0 and player.alive:
						hit("yildirim", "zap")
			2:
				pt += delta
				if pt > 0.3:
					ph = 0
					pt = 0.0
		if (p > seg_w and strikes >= 2) or strikes >= 5:
			st = 2
	if st == 2:
		alpha = maxf(0.0, alpha - delta)
		cx += 200.0 * delta
	if bolt_t >= 0.0:
		bolt_t += delta
	queue_redraw()


func lights(l: Isik) -> void:
	if bolt_t >= 0.0 and bolt_t < 0.3:
		for i in 4:
			l.spot(position + Vector2(lock_x, -40.0 - i * 110.0), 280.0, Color("fff3a0"), 1.0 - bolt_t * 3.0)


func _draw() -> void:
	for sx in scorches:
		Art.ellipse(self, Vector2(sx, 3), 34, 6, Color(0.15, 0.12, 0.12, 0.6))
	if alpha <= 0.0:
		return
	var charging := ph == 1
	var col := Color(0.42, 0.44, 0.5, alpha)
	if charging and int(pt * 16.0) % 2 == 0:
		col = Color(0.75, 0.72, 0.45, alpha)
	var c := Vector2(cx, cy)
	if not Art.actor(self, "h_bulut", c + Vector2(0, 50 + sin(t * 3.0) * 4.0), 1.0 if lock_x >= cx else -1.0, 0.0, Vector2.ONE, Color(1.5, 1.45, 0.9, alpha) if charging and int(pt * 16.0) % 2 == 0 else Color(1, 1, 1, alpha)):
		for o in [Vector2(-50, 6), Vector2(-20, -14), Vector2(18, -18), Vector2(52, 4), Vector2(0, 10)]:
			Art.circle(self, c + o, 34, col)
	Art.circle(self, c + Vector2(-15, 5), 9, Color(1, 1, 1, alpha))
	Art.circle(self, c + Vector2(15, 5), 9, Color(1, 1, 1, alpha))
	draw_line(c + Vector2(-26, -8), c + Vector2(-8, -2), Color(Art.INK, alpha), 4.0)
	draw_line(c + Vector2(26, -8), c + Vector2(8, -2), Color(Art.INK, alpha), 4.0)
	Art.circle(self, c + Vector2(-15, 6), 4, Color(Art.INK, alpha))
	Art.circle(self, c + Vector2(15, 6), 4, Color(Art.INK, alpha))
	draw_arc(c + Vector2(0, 26), 10, PI + 0.4, TAU - 0.4, 8, Color(Art.INK, alpha), 3.0)
	_draw_storm(c, charging)


## Yağmur, hedef halkası ve yıldırım: bulutun kendisinden bağımsız.
func _draw_storm(c: Vector2, charging: bool) -> void:
	for i in 5:
		var k := fmod(t * 1.6 + i * 0.2, 1.0)
		var dp := c + Vector2(-50 + i * 25, 36 + k * 120.0)
		draw_line(dp, dp + Vector2(-3, 10), Color(0.6, 0.75, 1.0, alpha * (1.0 - k)), 2.0)
	if charging:
		Art.ellipse(self, Vector2(lock_x, 3), 40, 8, Color(1, 0.9, 0.3, 0.25 + 0.25 * sin(pt * 40.0)))
	if bolt_t >= 0.0 and bolt_t < 0.3:
		var pts := PackedVector2Array()
		var y := cy + 30.0
		var x := lock_x
		pts.append(Vector2(x, y))
		while y < 0.0:
			y = minf(0.0, y + 60.0)
			x = lock_x + randf_range(-24, 24) if y < 0.0 else lock_x
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(1, 0.95, 0.4, 1.0 - bolt_t * 3.0), 12.0)
		draw_polyline(pts, Color(1, 1, 1, 1.0 - bolt_t * 3.0), 4.0)
