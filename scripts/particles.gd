class_name Particles
extends Node2D
## Hafif parçacık sistemi: toz, enkaz, kıvılcım, konfeti, sıçrama, duman.
## Tüm parçacıklar tek bir düğümde tutulur ve tek _draw çağrısıyla çizilir.

const MAX := 600

var parts: Array = []


## preset: "dust", "debris", "spark", "confetti", "splat", "smoke", "star", "leaf"
func burst(pos: Vector2, preset: String, n: int = 10, col: Color = Color.WHITE, dir: Vector2 = Vector2.ZERO) -> void:
	for i in n:
		if parts.size() >= MAX:
			parts.pop_front()
		parts.append(_make(pos, preset, col, dir))


func _make(pos: Vector2, preset: String, col: Color, dir: Vector2) -> Dictionary:
	var p := {"p": pos, "v": Vector2.ZERO, "g": 0.0, "drag": 0.0, "life": 1.0, "t": 0.0,
		"s": 4.0, "s1": 0.0, "col": col, "shape": "circle", "rot": 0.0, "spin": 0.0, "fade": true}
	var a := randf() * TAU
	match preset:
		"dust":
			p["v"] = Vector2(randf_range(-110, 110), randf_range(-70, -10)) + dir * 120.0
			p["drag"] = 3.5
			p["life"] = randf_range(0.35, 0.6)
			p["s"] = randf_range(5, 10)
			p["s1"] = p["s"] * 1.8
			p["col"] = Color(col.r, col.g, col.b, 0.55) if col != Color.WHITE else Color(0.92, 0.88, 0.8, 0.55)
		"smoke":
			p["v"] = Vector2(randf_range(-40, 40), randf_range(-90, -40))
			p["drag"] = 1.2
			p["life"] = randf_range(0.8, 1.4)
			p["s"] = randf_range(10, 18)
			p["s1"] = p["s"] * 2.4
			p["col"] = Color(0.3, 0.28, 0.3, 0.45)
		"debris":
			p["v"] = Vector2(randf_range(-380, 380), randf_range(-620, -200)) + dir * 200.0
			p["g"] = 1900.0
			p["life"] = randf_range(0.6, 1.1)
			p["s"] = randf_range(4, 9)
			p["shape"] = "rect"
			p["spin"] = randf_range(-14, 14)
			p["col"] = col if col != Color.WHITE else Color("6b4430")
			p["floor"] = pos.y
		"spark":
			var sp := randf_range(240, 520)
			p["v"] = Vector2(cos(a), sin(a)) * sp
			p["drag"] = 4.0
			p["life"] = randf_range(0.25, 0.5)
			p["s"] = randf_range(2.5, 5)
			p["shape"] = "streak"
			p["col"] = col if col != Color.WHITE else Color("ffd166")
		"star":
			p["v"] = Vector2(cos(a), sin(a) * 0.6) * randf_range(120, 240) + Vector2(0, -80)
			p["drag"] = 2.5
			p["life"] = randf_range(0.6, 0.9)
			p["s"] = randf_range(6, 10)
			p["shape"] = "star"
			p["spin"] = randf_range(-6, 6)
			p["col"] = col if col != Color.WHITE else Color("ffd166")
		"confetti":
			p["v"] = Vector2(randf_range(-320, 320), randf_range(-760, -320)) + dir * 200.0
			p["g"] = 700.0
			p["drag"] = 1.4
			p["life"] = randf_range(1.4, 2.4)
			p["s"] = randf_range(4, 7)
			p["shape"] = "confetti"
			p["spin"] = randf_range(-12, 12)
			p["col"] = [Color("e2445c"), Color("ffd166"), Color("3fb8a0"), Color("6c8ed8"), Color("f38bb3"), Color.WHITE][randi() % 6]
		"splat":
			p["v"] = Vector2(randf_range(-300, 300), randf_range(-520, -120)) + dir * 160.0
			p["g"] = 1700.0
			p["life"] = randf_range(0.5, 0.9)
			p["s"] = randf_range(3, 7)
			p["col"] = col if col != Color.WHITE else Color("e04a5a")
			p["floor"] = pos.y
		"leaf":
			p["v"] = Vector2(randf_range(-160, 160), randf_range(-260, -80))
			p["g"] = 260.0
			p["drag"] = 1.6
			p["life"] = randf_range(1.0, 1.6)
			p["s"] = randf_range(5, 8)
			p["shape"] = "leaf"
			p["spin"] = randf_range(-8, 8)
			p["col"] = col if col != Color.WHITE else Color("6fae3f")
		"heart":
			p["v"] = Vector2(randf_range(-90, 90), randf_range(-110, 30)) + dir * 200.0
			p["g"] = -90.0
			p["drag"] = 2.6
			p["life"] = randf_range(0.45, 0.8)
			p["s"] = randf_range(5, 9)
			p["shape"] = "heart"
	p["rot"] = randf() * TAU
	return p


func _process(delta: float) -> void:
	if parts.is_empty():
		return
	for p in parts:
		p["t"] = float(p["t"]) + delta
		var v: Vector2 = p["v"]
		v.y += float(p["g"]) * delta
		v *= 1.0 / (1.0 + float(p["drag"]) * delta)
		var pos: Vector2 = p["p"] + v * delta
		if p.has("floor") and pos.y > float(p["floor"]) and v.y > 0.0:
			pos.y = float(p["floor"])
			v = Vector2(v.x * 0.5, -v.y * 0.3)
			p["spin"] = float(p["spin"]) * 0.5
		p["v"] = v
		p["p"] = pos
		p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
	# ömrü dolanları yerinde sil (sıra korunur; her karede yeni dizi ve lambda yok)
	for i in range(parts.size() - 1, -1, -1):
		var p: Dictionary = parts[i]
		if not (float(p["t"]) < float(p["life"])):
			parts.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for p in parts:
		var k := float(p["t"]) / float(p["life"])
		var col: Color = p["col"]
		if p["fade"]:
			col.a *= clampf((1.0 - k) * 2.5, 0.0, 1.0)
		var s := lerpf(float(p["s"]), float(p["s1"]), k) if float(p["s1"]) > 0.0 else float(p["s"])
		var pos: Vector2 = p["p"]
		match p["shape"]:
			"circle":
				Art.circle(self, pos, s, col)
			"rect":
				draw_set_transform(pos, p["rot"], Vector2.ONE)
				draw_rect(Rect2(-s, -s * 0.6, s * 2.0, s * 1.2), col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"confetti":
				draw_set_transform(pos, p["rot"], Vector2(1.0, absf(sin(float(p["rot"]) * 1.7)) + 0.15))
				draw_rect(Rect2(-s, -s * 0.5, s * 2.0, s), col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"streak":
				var v: Vector2 = p["v"]
				draw_line(pos, pos - v * 0.05, Color(col, col.a * 0.3), s * 3.0, true)
				draw_line(pos, pos - v * 0.035, col, s, true)
			"heart":
				Art.heart(self, pos, s, col)
			"star":
				Art.circle(self, pos, s * 1.8, Color(col, col.a * 0.18))
				draw_set_transform(pos, p["rot"], Vector2.ONE)
				var pts: Array = []
				for i in 10:
					var r := s if i % 2 == 0 else s * 0.45
					var a := i * TAU / 10.0
					pts.append(Vector2(cos(a), sin(a)) * r)
				Art.poly(self, pts, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"leaf":
				draw_set_transform(pos, p["rot"], Vector2.ONE)
				Art.ellipse(self, Vector2.ZERO, s, s * 0.45, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
