extends Hazard
## Yerdeki tuzaklar: lego, kablo, muz (ikincisi tam iniş noktasında).

var items: Array = []


func configure(k: String) -> void:
	kind = k
	match k:
		"lego":
			seg_w = 260.0
			items = [{"x": 0.0, "used": false}]
		"kablo":
			seg_w = 320.0
			items = [{"x": 0.0, "used": false}]
		"muz":
			seg_w = 400.0
			items = [{"x": 0.0, "used": false}, {"x": 196.0, "used": false}]


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if not player.alive or not player.on_ground:
		return
	var p := px()
	for it in items:
		if it["used"]:
			continue
		var x: float = it["x"]
		var x0 := x - 14.0
		var x1 := x + 14.0
		if kind == "kablo":
			x0 = -8.0
			x1 = 118.0
		if p > x0 - 9.0 and p < x1 + 9.0:
			it["used"] = true
			match kind:
				"lego":
					Sfx.play("ouch")
					hit("lego", "launch", {"v": Vector2(-player.facing * 160.0, -1050.0), "spin": 7.0})
				"kablo":
					hit("kablo", "trip")
				"muz":
					Sfx.play("squeak")
					hit("muz", "slip")


func _draw() -> void:
	match kind:
		"lego":
			var it: Dictionary = items[0]
			if it["used"]:
				draw_set_transform(Vector2(30, -3), 0.8, Vector2.ONE)
			Art.rrect(self, Rect2(-13, -14, 26, 14), 3, Color("e0453a"))
			draw_rect(Rect2(-10, -19, 7, 6), Color("e0453a"))
			draw_rect(Rect2(3, -19, 7, 6), Color("e0453a"))
			draw_rect(Rect2(-11, -12, 22, 3), Color(1, 1, 1, 0.3))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"kablo":
			draw_rect(Rect2(-54, -74, 26, 34), Color("fffaf2"))
			Art.circle(self, Vector2(-45, -58), 2.5, Art.INK)
			Art.circle(self, Vector2(-37, -58), 2.5, Art.INK)
			var used: bool = items[0]["used"]
			var pts := PackedVector2Array()
			var end := Vector2(118, -4) if not used else Vector2(150, -4)
			for i in 21:
				var k := float(i) / 20.0
				var a := Vector2(-41, -54).lerp(Vector2(-20, -4), minf(1.0, k * 3.0))
				var b := Vector2(-20, -4).lerp(end, clampf(k * 1.5 - 0.5, 0.0, 1.0))
				var pt := a if k < 0.34 else b
				if k > 0.4 and k < 0.8:
					pt.y -= sin((k - 0.4) / 0.4 * PI) * 12.0
				pts.append(pt)
			draw_polyline(pts, Color("f5f5f5"), 4.0, true)
			Art.rrect(self, Rect2(end.x, -10, 26, 10), 3, Art.INK)
			draw_rect(Rect2(end.x + 3, -8, 20, 5), Color("7de0a0"))
		"muz":
			for i in items.size():
				var it2: Dictionary = items[i]
				var x: float = it2["x"]
				if it2["used"]:
					draw_set_transform(Vector2(x + 50, -4), 2.5, Vector2.ONE)
				else:
					draw_set_transform(Vector2(x, 0), 0.0, Vector2.ONE)
				Art.ellipse(self, Vector2(0, -5), 12, 6, Color("f2d13a"))
				Art.poly(self, [Vector2(-4, -8), Vector2(-22, -2), Vector2(-6, -2)], Color("f2d13a"))
				Art.poly(self, [Vector2(4, -8), Vector2(22, -1), Vector2(6, -2)], Color("f2d13a"))
				Art.poly(self, [Vector2(-3, -9), Vector2(2, -22), Vector2(4, -8)], Color("e6c42f"))
				Art.circle(self, Vector2(1, -10), 2.5, Color("6b4430"))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
