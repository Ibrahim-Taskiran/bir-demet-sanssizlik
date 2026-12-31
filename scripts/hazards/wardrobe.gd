extends Hazard
## Dolap: sallanır, sonra kıyafet çığı. Sallanınca uzak dur.

const PILE0 := -150.0
const PILE1 := 170.0

var st := 0
var stt := 0.0
var clothes: Array = []
var pile := 0.0
var checked := false
var buried_x := 0.0
var buried := false


func configure(k: String) -> void:
	kind = k
	seg_w = 460.0


func _process(delta: float) -> void:
	t += delta
	stt += delta
	var p := px()
	match st:
		0:
			if p > -260.0:
				st = 1
				stt = 0.0
				Sfx.play("thump")
		1:
			if stt > 0.6:
				st = 2
				stt = 0.0
				Sfx.play("crash", -4.0)
				Sfx.play("poof")
				for i in 38:
					clothes.append({"pos": Vector2(randf_range(-30, 30), -120), "vel": Vector2(randf_range(-420, 460), randf_range(-760, -240)),
						"rot": randf() * TAU, "vr": randf_range(-10, 10), "col": Color.from_hsv(randf(), 0.55, 0.95), "k": randi() % 3, "rest": false})
		2:
			pile = minf(1.0, stt / 0.6)
			if stt > 0.42 and not checked and player.alive:
				checked = true
				if p > PILE0 and p < PILE1:
					buried_x = p
					if hit("dolap", "hidden"):
						buried = true
	for c in clothes:
		if c["rest"]:
			continue
		c["vel"] = c["vel"] + Vector2(0, 1800.0) * delta
		c["pos"] = c["pos"] + c["vel"] * delta
		c["rot"] = float(c["rot"]) + float(c["vr"]) * delta
		var floor_y := -_pile_h(float(c["pos"].x)) * pile
		if float(c["pos"].y) > floor_y:
			c["pos"] = Vector2(float(c["pos"].x), floor_y)
			c["rest"] = true
	queue_redraw()


func _pile_h(x: float) -> float:
	if x < PILE0 or x > PILE1:
		return 0.0
	var k := (x - PILE0) / (PILE1 - PILE0)
	return sin(k * PI) * 70.0


func _draw() -> void:
	var shake := sin(t * 60.0) * 3.0 if st == 1 else 0.0
	var wood := Color("9b6b43")
	if not Art.actor(self, "h_dolap" if st < 2 else "h_dolap_acik", Vector2(shake, 0)):
		_draw_box(shake, wood)
	_draw_pile()


func _draw_box(shake: float, wood: Color) -> void:
	draw_set_transform(Vector2(shake, 0), 0.0, Vector2.ONE)
	draw_rect(Rect2(-60, -210, 120, 210), wood.darkened(0.2))
	if st < 2:
		draw_rect(Rect2(-54, -204, 54, 196), wood)
		draw_rect(Rect2(0, -204, 54, 196), wood)
		draw_line(Vector2(0, -204), Vector2(0, -8), wood.darkened(0.35), 3.0)
		Art.circle(self, Vector2(-8, -110), 4, Color("e0b44a"))
		Art.circle(self, Vector2(8, -110), 4, Color("e0b44a"))
		if st == 1:
			Art.poly(self, [Vector2(-4, -90), Vector2(8, -90), Vector2(14, -70), Vector2(2, -72)], Color("e86fa4"))
	else:
		draw_rect(Rect2(-54, -204, 108, 196), Color("2a1c14"))
		draw_rect(Rect2(-54, -150, 108, 4), Color("5e3b24"))
		draw_rect(Rect2(-108, -204, 50, 196), wood)
		draw_rect(Rect2(58, -204, 50, 196), wood)
	draw_rect(Rect2(-66, -218, 132, 12), wood.lightened(0.15))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_pile() -> void:
	if pile > 0.05:
		var pts := PackedVector2Array()
		for i in 21:
			var x := lerpf(PILE0, PILE1, float(i) / 20.0)
			pts.append(Vector2(x, -_pile_h(x) * pile))
		pts.append(Vector2(PILE1, 2))
		pts.append(Vector2(PILE0, 2))
		Art.fill(self, pts, Color("c77aa0"))
		for i in 26:
			var x2 := lerpf(PILE0 + 12, PILE1 - 12, float(i) / 25.0)
			var y2 := -_pile_h(x2) * pile * (0.3 + 0.6 * fmod(i * 0.37, 1.0))
			Art.circle(self, Vector2(x2, y2), 12, Color.from_hsv(fmod(i * 0.13, 1.0), 0.5, 0.95))
	for c in clothes:
		draw_set_transform(c["pos"], float(c["rot"]), Vector2.ONE)
		var col: Color = c["col"]
		match int(c["k"]):
			0:
				Art.poly(self, [Vector2(-12, -8), Vector2(12, -8), Vector2(10, 10), Vector2(-10, 10)], col)
				Art.poly(self, [Vector2(-12, -8), Vector2(-20, 0), Vector2(-14, 4)], col)
				Art.poly(self, [Vector2(12, -8), Vector2(20, 0), Vector2(14, 4)], col)
			1:
				Art.poly(self, [Vector2(-4, -10), Vector2(4, -10), Vector2(4, 4), Vector2(12, 4), Vector2(12, 10), Vector2(-4, 10)], col)
			2:
				Art.poly(self, [Vector2(-10, -10), Vector2(10, -10), Vector2(10, 12), Vector2(2, 12), Vector2(0, 0), Vector2(-2, 12), Vector2(-10, 12)], col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if buried:
		var hp := Vector2(buried_x, -_pile_h(buried_x) - 14.0 + sin(t * 10.0) * 4.0)
		draw_line(hp + Vector2(0, 14), hp, Art.SKIN, 7.0)
		Art.circle(self, hp, 7, Art.SKIN)
