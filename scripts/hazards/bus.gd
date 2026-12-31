extends Hazard
## Su birikintisi + arkadan gelen otobüs. Korna duyunca uzak dur.

var st := 0
var bx := 0.0
var wave := -1.0
var checked := false


func configure(k: String) -> void:
	kind = k
	seg_w = 520.0


func _process(delta: float) -> void:
	t += delta
	var p := px()
	if st == 0 and p > -400.0:
		st = 1
		bx = p - 950.0
		Sfx.play("horn")
		warn(-1)
		say("DÜÜÜT!", Vector2(p - 420.0, -170), 1.2)
	if st == 1:
		bx += 1150.0 * delta
		if bx >= -40.0 and wave < 0.0:
			wave = 0.0
			Sfx.play("splash")
		if bx > p + 1500.0:
			st = 2
	if wave >= 0.0:
		wave += delta
		if wave < 0.35 and not checked and player.alive:
			graze(Rect2(-185, -230, 370, 230))
			if Rect2(-185, -230, 370, 230).intersects(prect()):
				checked = true
				hit("otobus", "launch", {"v": Vector2(760, -760), "spin": 7.0})
	queue_redraw()


func _draw() -> void:
	var pw := 1.0 if wave < 0.0 else maxf(0.25, 1.0 - wave)
	Art.ellipse(self, Vector2(0, 3), 62 * pw, 8, Color(0.4, 0.62, 0.85, 0.8))
	Art.ellipse(self, Vector2(-10, 1), 30 * pw, 3, Color(1, 1, 1, 0.5))
	if st == 1:
		var b := Vector2(bx, -12)
		if not Art.actor(self, "h_otobus", Vector2(bx, 6.0 + roundf(sin(t * 30.0)) * 2.0)):
			_draw_bus(b)
	if wave >= 0.0 and wave < 1.0:
		_draw_wave()


func _draw_bus(b: Vector2) -> void:
	Art.rrect(self, Rect2(b.x - 160, b.y - 140, 320, 140), 16, Color("3a86c8"))
	draw_rect(Rect2(b.x - 160, b.y - 140, 320, 70), Color("f5f5f0"))
	Art.rrect(self, Rect2(b.x - 160, b.y - 140, 320, 16), 8, Color("3a86c8"))
	for i in 6:
		draw_rect(Rect2(b.x - 146 + i * 46, b.y - 118, 38, 40), Color("233a55"))
	draw_rect(Rect2(b.x + 128, b.y - 118, 30, 70), Color("233a55"))
	draw_rect(Rect2(b.x + 100, b.y - 138, 58, 16), Art.INK)
	Art.text(self, Vector2(b.x + 102, b.y - 125), "KADIKÖY", 10, Color("ffb74a"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	Art.circle(self, Vector2(b.x + 152, b.y - 26), 8, Color("fff2a8"))
	for wx in [-100.0, 100.0]:
		Art.circle(self, Vector2(b.x + wx, b.y), 20, Art.INK)
		Art.circle(self, Vector2(b.x + wx, b.y), 9, Color("8a8f99"))


func _draw_wave() -> void:
	var k := wave
	var h := sin(minf(1.0, k * 2.5) * PI * 0.5) * 240.0 * (1.0 - k * 0.6)
	var a := 1.0 - k
	Art.poly(self, [Vector2(-190, 0), Vector2(-120, -h * 0.7), Vector2(-40, -h), Vector2(40, -h * 0.95), Vector2(130, -h * 0.65), Vector2(200, 0)], Color(0.45, 0.7, 0.95, 0.75 * a))
	for i in 12:
		var ang := -PI * (0.1 + 0.8 * float(i) / 11.0)
		var d := Vector2(cos(ang), sin(ang)) * (h * 0.9 + 40.0) * minf(1.0, k * 2.0)
		Art.circle(self, d + Vector2(0, -20), 8, Color(0.6, 0.85, 1.0, a))
