extends Node2D
## Bölüm arka planları. "main": oyuncunun yürüdüğü katman, "far": parallax uzak katman.

const G := 600.0

var stage: Stage
var mode := "main"
var theme_id := ""
var length := 3000.0
var X0 := -700.0
var X1 := 3700.0
var rng := RandomNumberGenerator.new()


func setup(s: Stage, m: String) -> void:
	stage = s
	mode = m
	theme_id = s.theme_id
	length = s.length
	X1 = length + 900.0
	if mode == "far":
		X1 = length * 0.5 + 1400.0


func _process(_delta: float) -> void:
	if mode == "far" and stage.cam:
		position.x = stage.cam.position.x * 0.5


func _draw() -> void:
	rng.seed = hash(theme_id + mode)
	if mode == "far":
		_draw_far()
		# hava perspektifi: uzak katman gökyüzü rengine karışır
		var haze := Color(0.86, 0.94, 1.0, 0.38)
		if theme_id == "son":
			haze = Color(0.96, 0.62, 0.55, 0.32)
		elif theme_id == "kopru":
			haze = Color(1.0, 0.86, 0.7, 0.32)
		draw_polygon(PackedVector2Array([Vector2(X0, -200), Vector2(X1, -200), Vector2(X1, G), Vector2(X0, G)]),
			PackedColorArray([Color(haze, haze.a * 1.3), Color(haze, haze.a * 1.3), Color(haze, haze.a * 0.6), Color(haze, haze.a * 0.6)]))
		return
	match theme_id:
		"yatak":
			_bedroom()
		"apartman":
			_apartment()
		"sokak":
			_street(false)
		"pazar":
			_market()
		"park":
			_park()
		"metro":
			_metro()
		"kopru":
			_bridge()
		"cicekci":
			_shop()
		"magaza":
			_clothing()
		"kuyumcu":
			_jewelry()
		"son":
			_street(true)
	_exit_sign()


func _free_at(x: float, w: float) -> bool:
	for r in stage.avoid:
		var v: Vector2 = r
		if x + w > v.x and x < v.y:
			return false
	return true


func _fill(y0: float, y1: float, col: Color) -> void:
	draw_rect(Rect2(X0, y0, X1 - X0, y1 - y0), col)


# ------------------------------------------------------------ yatak odası

func _bedroom() -> void:
	_fill(0, G, Color("f3dcc8"))
	var x := X0
	while x < X1:
		draw_rect(Rect2(x, 70, 22, 515), Color("eed2bb"))
		x += 56.0
	_fill(0, 70, Color("e2bfa2"))
	_fill(64, 73, Color("fff1e3"))
	_fill(578, G, Color("fff1e3"))
	_fill(576, 579, Color("e0cbb6"))
	_wood_floor(Color("b07a52"), Color("8f5f3e"))
	var wx := 520.0
	while wx < length:
		_window(Vector2(wx, 170), Color("bfe6ff"))
		wx += 820.0
	x = 950.0
	while x < length - 200.0:
		var m := fmod(x - 520.0, 820.0)
		if m > 220.0 and m < 700.0:
			_wall_deco(Vector2(x, 250))
		x += 430.0
	# yatak
	draw_rect(Rect2(34, 440, 22, 160), Color("7a5232"))
	Art.rrect(self, Rect2(34, 430, 22, 30), 8, Color("9b6b43"))
	draw_rect(Rect2(50, 560, 10, 40), Color("7a5232"))
	draw_rect(Rect2(296, 560, 10, 40), Color("7a5232"))
	Art.rrect(self, Rect2(46, 516, 264, 48), 10, Color("f7f3ea"))
	Art.ellipse(self, Vector2(96, 512), 36, 14, Color.WHITE)
	Art.rrect(self, Rect2(120, 500, 196, 60), 14, Color("6c8ed8"))
	for i in 5:
		Art.circle(self, Vector2(150 + i * 36, 530), 6, Color("8fb0ee"))
	# halı
	Art.ellipse(self, Vector2(620, 606), 130, 10, Color("d97a8c"))


func _wood_floor(col: Color, line: Color) -> void:
	_fill(G, 760, col)
	for row in 5:
		var y := G + row * 28.0
		draw_line(Vector2(X0, y), Vector2(X1, y), line, 2.0)
		var x := X0 + (row % 2) * 70.0
		while x < X1:
			draw_line(Vector2(x, y), Vector2(x, y + 28), line, 2.0)
			x += 140.0


func _window(p: Vector2, sky: Color) -> void:
	draw_rect(Rect2(p.x - 10, p.y - 10, 200, 240), Color("fffaf2"))
	draw_rect(Rect2(p.x, p.y, 180, 220), sky)
	draw_rect(Rect2(p.x, p.y + 120, 180, 100), sky.lightened(0.25))
	Art.circle(self, p + Vector2(140, 50), 22, Color("fff2a8"))
	Art.ellipse(self, p + Vector2(60, 70), 34, 12, Color(1, 1, 1, 0.9))
	draw_rect(Rect2(p.x + 86, p.y, 8, 220), Color("fffaf2"))
	draw_rect(Rect2(p.x, p.y + 106, 180, 8), Color("fffaf2"))
	draw_rect(Rect2(p.x - 20, p.y + 222, 220, 12), Color("e8d9c4"))
	Art.poly(self, [p + Vector2(-28, -18), p + Vector2(20, -18), p + Vector2(4, 120), p + Vector2(-24, 230)], Color("e88aa0"))
	Art.poly(self, [p + Vector2(160, -18), p + Vector2(208, -18), p + Vector2(204, 230), p + Vector2(176, 120)], Color("e88aa0"))
	draw_rect(Rect2(p.x - 34, p.y - 24, 248, 8), Color("9b6b43"))


func _wall_deco(p: Vector2) -> void:
	match rng.randi() % 4:
		0:
			draw_rect(Rect2(p.x - 50, p.y - 70, 100, 130), Color("2b2233"))
			draw_rect(Rect2(p.x - 44, p.y - 64, 88, 118), Color("ffd166"))
			Art.heart(self, p + Vector2(0, -10), 22, Color("e2445c"))
			Art.text(self, Vector2(p.x - 44, p.y + 44), "SEN + BEN", 13, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 88)
		1:
			draw_rect(Rect2(p.x - 60, p.y + 40, 120, 10), Color("9b6b43"))
			for i in 4:
				draw_rect(Rect2(p.x - 50 + i * 16, p.y - 4, 13, 44), [Color("e0564a"), Color("3fb8a0"), Color("6c8ed8"), Color("f2a33a")][i])
			draw_rect(Rect2(p.x + 20, p.y + 16, 22, 24), Color("c8693f"))
			Art.circle(self, p + Vector2(31, 6), 14, Color("5fae4f"))
		2:
			draw_rect(Rect2(p.x - 44, p.y - 44, 88, 70), Color("9b6b43"))
			draw_rect(Rect2(p.x - 38, p.y - 38, 76, 58), Color("bfe6ff"))
			Art.circle(self, p + Vector2(-10, -8), 11, Art.SKIN)
			Art.circle(self, p + Vector2(12, -8), 11, Art.SKIN)
			Art.arc_cap(self, p + Vector2(-10, -10), 12, PI, TAU, 1.0, Color("3b2a20"))
			Art.arc_cap(self, p + Vector2(12, -10), 13, PI - 0.6, TAU + 0.6, 1.0, Color("7a3b2e"))
			Art.heart(self, p + Vector2(1, 12), 6, Color("e2445c"))
		3:
			Art.circle(self, p, 34, Color("fffaf2"))
			Art.ring(self, p, 34, Art.INK, 4)
			draw_line(p, p + Vector2(0, -22), Art.INK, 3)
			draw_line(p, p + Vector2(15, 6), Art.INK, 3)


# ------------------------------------------------------------ apartman

func _apartment() -> void:
	if not stage.floors.is_empty():
		_apartment_tower()
		return
	_fill(0, G, Color("e8dfc4"))
	_fill(380, 582, Color("8fa77f"))
	_fill(376, 382, Color("6e8660"))
	_fill(0, 70, Color("cfc6a9"))
	_fill(66, 72, Color("b8ae90"))
	_fill(582, G, Color("5c6e50"))
	var x := X0
	while x < X1:
		draw_rect(Rect2(x, 70, 60, 10), Color("f5f5f0"))
		Art.poly(self, [Vector2(x - 20, 80), Vector2(x + 80, 80), Vector2(x + 130, 260), Vector2(x - 70, 260)], Color(1, 1, 0.85, 0.12))
		x += 520.0
	_fill(G, 760, Color("cdbb9f"))
	for i in int((X1 - X0) / 6.0):
		Art.circle(self, Vector2(rng.randf_range(X0, X1), rng.randf_range(G + 4, 720)), rng.randf_range(1.5, 3.5), [Color("8a7a62"), Color("efe6d4"), Color("a05a3c")][rng.randi() % 3])
	_fill(G, G + 4, Color("a8987c"))
	# ilan panosu
	draw_rect(Rect2(250, 190, 160, 120), Color("7a5232"))
	draw_rect(Rect2(258, 198, 144, 104), Color("c9a06b"))
	draw_rect(Rect2(270, 206, 60, 44), Color.WHITE)
	draw_rect(Rect2(338, 212, 54, 60), Color("fff3a8"))
	Art.text(self, Vector2(272, 226), "AİDAT", 13, Color("c0392b"))
	Art.text(self, Vector2(272, 242), "Daire 7!", 11, Art.INK)
	Art.text(self, Vector2(341, 232), "Asansör", 11, Art.INK)
	Art.text(self, Vector2(341, 248), "bozuk.", 11, Art.INK)
	Art.text(self, Vector2(341, 264), "Yine.", 11, Art.INK)
	var dx := 720.0
	var n := 2
	while dx < length - 380.0:
		if _free_at(dx - 60.0, 120.0):
			_apt_door(dx, n)
		n += 1
		dx += 640.0


## Katlı apartman: her katın duvarı, kapıları ve lambaları kendi aralığında.
func _apartment_tower() -> void:
	_fill(stage.top_y - 900.0, G, Color("e8dfc4"))
	var segs := [Vector2(X0, G)]
	for f in stage.floors:
		segs.append(f)
	for i in segs.size():
		var s0: Vector2 = segs[i]
		var x_end: float = (segs[i + 1] as Vector2).x - 250.0 if i + 1 < segs.size() else X1
		var dy := s0.y - G
		draw_set_transform(Vector2(0, dy))
		draw_rect(Rect2(s0.x, 380, x_end - s0.x, 202), Color("8fa77f"))
		draw_rect(Rect2(s0.x, 376, x_end - s0.x, 6), Color("6e8660"))
		Art.text(self, Vector2(s0.x + 40, 150), "KAT %d" % (i + 1), 40, Color(0, 0, 0, 0.12), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var dx := s0.x + 320.0
		var n := i * 4 + 1
		while dx < x_end - 160.0:
			if _free_at(dx - 60.0, 120.0) or i > 0:
				_apt_door(dx, n)
			n += 1
			dx += 560.0
		var lx := s0.x + 200.0
		while lx < x_end:
			draw_rect(Rect2(lx, 330 - 300 + 300 - 270, 60, 10), Color("f5f5f0"))
			lx += 520.0
	draw_set_transform(Vector2.ZERO)
	_fill(G, 760, Color("cdbb9f"))
	_fill(G, G + 4, Color("a8987c"))


func _apt_door(x: float, n: int) -> void:
	draw_rect(Rect2(x - 50, 400, 100, 200), Color("5e3b24"))
	draw_rect(Rect2(x - 42, 408, 84, 192), Color("8a5a3b"))
	draw_rect(Rect2(x - 32, 420, 64, 70), Color("7a4e32"))
	draw_rect(Rect2(x - 32, 500, 64, 80), Color("7a4e32"))
	Art.circle(self, Vector2(x + 30, 505), 5, Color("e0b44a"))
	Art.rrect(self, Rect2(x - 22, 372, 44, 22), 4, Color("e0b44a"))
	Art.text(self, Vector2(x - 22, 389), str(n), 16, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 44)
	Art.rrect(self, Rect2(x - 46, 596, 92, 8), 3, Color("b5534b"))
	Art.ellipse(self, Vector2(x + 64, 596), 12, 5, Art.INK)
	Art.ellipse(self, Vector2(x + 84, 596), 12, 5, Art.INK)


# ------------------------------------------------------------ sokak / son viraj

func _street(evening: bool) -> void:
	var road := Color("5b5f6b") if not evening else Color("4a4658")
	_fill(470, 588, road)
	var x := X0
	while x < X1:
		draw_rect(Rect2(x, 526, 60, 6), Color(1, 1, 1, 0.8))
		x += 120.0
	_fill(582, G, Color("d8d8d8") if not evening else Color("b9b0c4"))
	_fill(G, 760, Color("c9c3b8") if not evening else Color("a79eb0"))
	x = X0
	while x < X1:
		draw_line(Vector2(x, G), Vector2(x - 30, 720), Color(0, 0, 0, 0.12), 2.0)
		x += 80.0
	_fill(G, G + 3, Color(1, 1, 1, 0.5))
	x = 300.0
	while x < length + 400.0:
		_lamp(x, evening)
		x += 700.0
	x = 640.0
	while x < length + 300.0:
		if rng.randf() < 0.7:
			_tree(Vector2(x + rng.randf_range(-60, 60), G), rng.randf_range(0.8, 1.1))
		x += 560.0
	if not evening:
		_simit_cart(Vector2(420, G))
	if evening and stage.girl_x > 0.0:
		_girl_house(stage.girl_x)


func _lamp(x: float, lit: bool) -> void:
	draw_rect(Rect2(x - 4, 330, 8, 270), Color("3c3f4a"))
	draw_rect(Rect2(x - 4, 330, 40, 6), Color("3c3f4a"))
	Art.rrect(self, Rect2(x + 22, 330, 30, 14), 5, Color("3c3f4a"))
	if lit:
		Art.poly(self, [Vector2(x + 26, 344), Vector2(x + 48, 344), Vector2(x + 110, 600), Vector2(x - 36, 600)], Color(1, 0.9, 0.55, 0.14))
		Art.circle(self, Vector2(x + 37, 346), 7, Color("fff2a8"))


func _tree(p: Vector2, s: float) -> void:
	draw_rect(Rect2(p.x - 9 * s, p.y - 150 * s, 18 * s, 150 * s), Color("7a5232"))
	var greens := [Color("4f9a4a"), Color("5fae4f"), Color("6fc05c")]
	for i in 6:
		var o := Vector2(cos(i * 1.1) * 42.0, sin(i * 1.7) * 26.0 - 30.0) * s
		Art.circle(self, p + Vector2(0, -170 * s) + o, 44.0 * s, greens[i % 3])


func _simit_cart(p: Vector2) -> void:
	Art.rrect(self, Rect2(p.x - 50, p.y - 110, 100, 70), 6, Color("c0392b"))
	draw_rect(Rect2(p.x - 44, p.y - 104, 88, 40), Color("fff4e6"))
	for i in 3:
		Art.ring(self, Vector2(p.x - 26 + i * 26, p.y - 84), 10, Color("c68642"), 6)
	Art.circle(self, Vector2(p.x - 30, p.y - 20), 18, Art.INK)
	Art.circle(self, Vector2(p.x + 30, p.y - 20), 18, Art.INK)
	draw_rect(Rect2(p.x - 56, p.y - 124, 112, 16), Color("f2a33a"))
	Art.text(self, Vector2(p.x - 56, p.y - 111), "SİMİT", 13, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 112, true)


func _girl_house(x: float) -> void:
	var b := Rect2(x - 40, 330, 330, 270)
	draw_rect(b, Color("f6d1c1"))
	Art.poly(self, [Vector2(b.position.x - 30, 336), Vector2(b.end.x + 30, 336), Vector2(b.position.x + b.size.x * 0.5, 210)], Color("b5534b"))
	draw_rect(Rect2(x - 22, 440, 80, 160), Color("8a5a3b"))
	Art.circle(self, Vector2(x + 44, 525), 5, Color("e0b44a"))
	Art.heart(self, Vector2(x + 18, 470), 12, Color("e2445c"))
	for wx in [x + 110.0, x + 200.0]:
		draw_rect(Rect2(wx - 6, 396, 72, 72), Color("fffaf2"))
		draw_rect(Rect2(wx, 402, 60, 60), Color("ffe08a"))
		draw_rect(Rect2(wx + 27, 402, 6, 60), Color("fffaf2"))
		draw_rect(Rect2(wx - 8, 468, 76, 14), Color("9b6b43"))
		for i in 5:
			Art.circle(self, Vector2(wx + 4 + i * 13, 466), 6, [Color("e2445c"), Color("ffd35a"), Color("f38bb3")][i % 3])
	draw_rect(Rect2(x - 40, 588, 330, 12), Color("d9b8a8"))


# ------------------------------------------------------------ park

func _park() -> void:
	_fill(440, G, Color("9bd67f"))
	Art.ellipse(self, Vector2(900, 505), 240, 30, Color("7cc6e8"))
	Art.ellipse(self, Vector2(900, 500), 200, 18, Color("a9dcf2"))
	for d in [Vector2(840, 498), Vector2(900, 504), Vector2(960, 497)]:
		Art.ellipse(self, d, 12, 7, Color.WHITE)
		Art.circle(self, d + Vector2(10, -7), 5, Color("2e7d4a"))
		Art.poly(self, [d + Vector2(14, -7), d + Vector2(20, -6), d + Vector2(14, -4)], Color("f2a33a"))
	var x := X0
	while x < X1:
		Art.circle(self, Vector2(x, 470), 36, Color("7cc26b"))
		x += rng.randf_range(90, 220)
	x = 200.0
	while x < length + 400.0:
		if rng.randf() < 0.65:
			_tree(Vector2(x, 520), rng.randf_range(0.7, 1.0))
		else:
			_bench(Vector2(x, G))
		x += rng.randf_range(380, 560)
	_fill(G, 760, Color("79c267"))
	_fill(G, G + 22, Color("e2cf9f"))
	_fill(G + 22, G + 26, Color("c9b27f"))
	for i in int((X1 - X0) / 30.0):
		var p := Vector2(rng.randf_range(X0, X1), rng.randf_range(G + 34, 715))
		draw_line(p, p + Vector2(-3, -9), Color("5a9e4c"), 2.0)
		draw_line(p, p + Vector2(3, -8), Color("5a9e4c"), 2.0)
	for i in int((X1 - X0) / 90.0):
		var p2 := Vector2(rng.randf_range(X0, X1), rng.randf_range(450, 590))
		Art.circle(self, p2, 3.5, [Color.WHITE, Color("ffd35a"), Color("f38bb3")][rng.randi() % 3])


func _bench(p: Vector2) -> void:
	draw_rect(Rect2(p.x - 60, p.y - 50, 120, 10), Color("9b6b43"))
	draw_rect(Rect2(p.x - 60, p.y - 80, 120, 8), Color("9b6b43"))
	draw_rect(Rect2(p.x - 60, p.y - 66, 120, 8), Color("9b6b43"))
	draw_rect(Rect2(p.x - 54, p.y - 42, 6, 42), Color("3c3f4a"))
	draw_rect(Rect2(p.x + 48, p.y - 42, 6, 42), Color("3c3f4a"))


# ------------------------------------------------------------ çiçekçi

func _shop() -> void:
	_fill(0, G, Color("d7efe2"))
	_fill(360, 582, Color("b9dcc8"))
	_fill(356, 362, Color("93c1a8"))
	_fill(0, 70, Color("c4e2d2"))
	_fill(66, 72, Color("fffaf2"))
	_fill(578, G, Color("fffaf2"))
	var x := 300.0
	while x < length:
		_window(Vector2(x, 150), Color("bfe6ff"))
		x += 900.0
	x = X0
	while x < X1:
		var rope := rng.randf_range(60, 140)
		draw_line(Vector2(x, 70), Vector2(x, 70 + rope), Color("6b6b6b"), 2.0)
		draw_rect(Rect2(x - 16, 70 + rope, 32, 24), Color("c8693f"))
		for i in 5:
			var a := -0.4 + i * 0.3
			draw_line(Vector2(x, 70 + rope + 4), Vector2(x, 70 + rope + 4) + Vector2(sin(a) * 30.0, 40.0 + i * 6.0), Color("4f9a4a"), 4.0)
		x += rng.randf_range(260, 420)
	x = X0 + 100.0
	while x < X1:
		_flower_shelf(Vector2(x, 470))
		x += rng.randf_range(260, 380)
	_fill(G, 760, Color("f2efe9"))
	x = X0
	var odd := false
	while x < X1:
		draw_rect(Rect2(x, G + (30.0 if odd else 0.0), 60, 30), Color("d9d3c8"))
		draw_rect(Rect2(x + 60, G + (0.0 if odd else 30.0), 60, 30), Color("d9d3c8"))
		x += 120.0
	for r in 2:
		draw_rect(Rect2(X0, G + 60 + r * 60, X1 - X0, 60), Color("e8e3d9") if r == 0 else Color("f2efe9"))


func _flower_shelf(p: Vector2) -> void:
	draw_rect(Rect2(p.x - 70, p.y, 140, 10), Color("9b6b43"))
	draw_rect(Rect2(p.x - 64, p.y + 10, 8, 102), Color("7a5232"))
	draw_rect(Rect2(p.x + 56, p.y + 10, 8, 102), Color("7a5232"))
	for i in 3:
		var c := p + Vector2(-44 + i * 44, 0)
		draw_rect(Rect2(c.x - 14, c.y - 30, 28, 30), [Color("7aa6c2"), Color("c8693f"), Color("a58fc9")][i])
		for j in 5:
			var fp := c + Vector2(-12 + j * 6, -40 - (j % 2) * 10)
			draw_line(c + Vector2(0, -28), fp, Color("4f8a3a"), 2.0)
			Art.circle(self, fp, 6, [Color("e2445c"), Color("ffd35a"), Color("f38bb3"), Color.WHITE, Color("f2a33a")][(i + j) % 5])


# ------------------------------------------------------------ giyim mağazası

func _clothing() -> void:
	_fill(0, G, Color("f4e9f0"))
	_fill(0, 70, Color("e9d6e2"))
	_fill(66, 72, Color("fffaf2"))
	_fill(560, 582, Color("e0c9d6"))
	_fill(578, G, Color("fffaf2"))
	# tavandan sarkan indirim afişleri
	var x := X0 + 120.0
	while x < X1:
		draw_line(Vector2(x - 40, 70), Vector2(x - 40, 110), Color("8a8f99"), 2.0)
		draw_line(Vector2(x + 40, 70), Vector2(x + 40, 110), Color("8a8f99"), 2.0)
		Art.rrect(self, Rect2(x - 70, 110, 140, 56), 8, Color("e0453a"))
		Art.text(self, Vector2(x - 70, 150), "%70", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 140, true)
		x += rng.randf_range(560, 760)
	# raflar, askılar, aynalar
	x = X0 + 60.0
	while x < X1:
		var kind := rng.randi() % 3
		if kind == 0:
			_clothes_rail(Vector2(x, 420))
		elif kind == 1:
			_mirror(Vector2(x, 560))
		else:
			_shelf_stack(Vector2(x, 560))
		x += rng.randf_range(220, 320)
	_fill(G, 760, Color("e6dccf"))
	x = X0
	while x < X1:
		draw_rect(Rect2(x, G, 2, 160), Color(0, 0, 0, 0.05))
		x += 80.0
	_fill(G, G + 3, Color(1, 1, 1, 0.5))


func _clothes_rail(p: Vector2) -> void:
	draw_line(p + Vector2(-90, 0), p + Vector2(90, 0), Color("8a8f99"), 4.0)
	draw_line(p + Vector2(-86, 0), p + Vector2(-86, 162), Color("8a8f99"), 4.0)
	draw_line(p + Vector2(86, 0), p + Vector2(86, 162), Color("8a8f99"), 4.0)
	var cols := [Color("e0453a"), Color("6c8ed8"), Color("ffd166"), Color("5fae7e"), Color("e86fa4"), Color("2c3550")]
	for i in 7:
		var hx := p.x - 72 + i * 24.0
		var col: Color = cols[rng.randi() % cols.size()]
		draw_arc(Vector2(hx, p.y + 4), 5, PI, TAU, 6, Color("6b6b6b"), 2.0)
		Art.poly(self, [Vector2(hx - 13, p.y + 8), Vector2(hx + 13, p.y + 8), Vector2(hx + 15, p.y + 90), Vector2(hx - 15, p.y + 90)], col)


func _mirror(p: Vector2) -> void:
	Art.rrect(self, Rect2(p.x - 46, p.y - 230, 92, 220), 40, Color("c9a86a"))
	Art.rrect(self, Rect2(p.x - 38, p.y - 222, 76, 204), 34, Color("cfe7f2"))
	draw_line(p + Vector2(-20, -190), p + Vector2(10, -150), Color(1, 1, 1, 0.6), 4.0)
	draw_line(p + Vector2(-20, -160), p + Vector2(0, -134), Color(1, 1, 1, 0.4), 3.0)


func _shelf_stack(p: Vector2) -> void:
	draw_rect(Rect2(p.x - 80, p.y - 150, 160, 150), Color("c9b0a0"))
	for r in 3:
		var y := p.y - 140 + r * 48
		draw_rect(Rect2(p.x - 80, y + 36, 160, 6), Color("a88a78"))
		for i in 4:
			var col: Color = [Color("e0453a"), Color("6c8ed8"), Color("f2efe9"), Color("5fae7e"), Color("2c3550")][rng.randi() % 5]
			Art.rrect(self, Rect2(p.x - 72 + i * 37, y + 14, 32, 22), 4, col)


# ------------------------------------------------------------ kuyumcu

func _jewelry() -> void:
	_fill(0, G, Color("3b2a4a"))
	_fill(0, 70, Color("2b1f38"))
	_fill(66, 72, Color("e0b44a"))
	_fill(330, 336, Color("e0b44a"))
	_fill(578, G, Color("2b1f38"))
	# duvar deseni
	var x := X0
	while x < X1:
		var y := 110.0
		while y < 320.0:
			Art.poly(self, [Vector2(x, y - 10), Vector2(x + 8, y), Vector2(x, y + 10), Vector2(x - 8, y)], Color(1, 0.85, 0.5, 0.08))
			y += 60.0
		x += 70.0
	# vitrinler
	x = X0 + 80.0
	while x < X1:
		_showcase(Vector2(x, 578))
		x += rng.randf_range(300, 380)
	# tavan lambaları
	x = X0
	while x < X1:
		draw_line(Vector2(x, 70), Vector2(x, 100), Color("e0b44a"), 2.0)
		Art.circle(self, Vector2(x, 106), 8, Color("ffe08a"))
		Art.circle(self, Vector2(x, 106), 22, Color(1, 0.9, 0.5, 0.15))
		x += 260.0
	_fill(G, 760, Color("e9e2d6"))
	x = X0
	var odd := false
	while x < X1:
		draw_rect(Rect2(x, G, 60, 60), Color("d8cfc0") if odd else Color("efe8dc"))
		draw_rect(Rect2(x, G + 60, 60, 60), Color("efe8dc") if odd else Color("d8cfc0"))
		odd = not odd
		x += 60.0
	_fill(G, G + 3, Color(1, 1, 1, 0.6))


func _showcase(p: Vector2) -> void:
	draw_rect(Rect2(p.x - 80, p.y - 120, 160, 120), Color("4a3b5c"))
	draw_rect(Rect2(p.x - 80, p.y - 124, 160, 6), Color("e0b44a"))
	Art.rrect(self, Rect2(p.x - 76, p.y - 190, 152, 66), 4, Color(0.75, 0.9, 1.0, 0.22))
	draw_rect(Rect2(p.x - 76, p.y - 190, 152, 3), Color(1, 1, 1, 0.5))
	for i in 4:
		var c := Vector2(p.x - 54 + i * 36, p.y - 140)
		Art.ellipse(self, c + Vector2(0, 8), 14, 4, Color("2b1f38"))
		draw_arc(c, 7, 0.0, TAU, 12, Color("e0b44a"), 2.5, true)
		if rng.randf() < 0.6:
			Art.poly(self, [c + Vector2(-3, -6), c + Vector2(3, -6), c + Vector2(0, -11)], Color("d8f4ff"))
	draw_line(p + Vector2(-60, -184), p + Vector2(-30, -130), Color(1, 1, 1, 0.25), 3.0)


# ------------------------------------------------------------ semt pazarı

func _market() -> void:
	_fill(470, G, Color("c9b79a"))
	var cols: Array = [Color("e0453a"), Color("3fae5f"), Color("6c8ed8"), Color("f2a33a")]
	var x := X0
	while x < X1:
		_back_stall(Vector2(x, 588), cols[rng.randi() % cols.size()])
		x += rng.randf_range(250, 330)
	# bayraklar
	x = X0
	while x < X1:
		draw_line(Vector2(x, 110), Vector2(x + 300, 110), Color("6b6b6b"), 2.0)
		for i in 10:
			var fx := x + 10 + i * 29.0
			Art.poly(self, [Vector2(fx, 110), Vector2(fx + 22, 110), Vector2(fx + 11, 136)], [Color("e0453a"), Color("ffd166"), Color("3fb8a0"), Color.WHITE][i % 4])
		x += 300.0
	_fill(582, G, Color("bfae92"))
	_fill(G, 760, Color("d9c9a8"))
	for i in int((X1 - X0) / 7.0):
		var p := Vector2(rng.randf_range(X0, X1), rng.randf_range(G + 6, 715))
		Art.ellipse(self, p, rng.randf_range(10, 16), 5, Color(0, 0, 0, 0.07))
	_fill(G, G + 3, Color(1, 1, 1, 0.4))


func _back_stall(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p.x + 8, p.y - 180, 6, 180), Color("6b4430"))
	draw_rect(Rect2(p.x + 196, p.y - 180, 6, 180), Color("6b4430"))
	var aw := Rect2(p.x, p.y - 196, 210, 30)
	draw_rect(aw, col)
	var sx := aw.position.x
	while sx < aw.end.x - 10.0:
		draw_rect(Rect2(sx, aw.position.y, 14, 30), Color(1, 1, 1, 0.85))
		sx += 28.0
	for i in 7:
		Art.poly(self, [Vector2(p.x + i * 30, p.y - 166), Vector2(p.x + i * 30 + 30, p.y - 166), Vector2(p.x + i * 30 + 15, p.y - 152)], col)
	draw_rect(Rect2(p.x + 14, p.y - 70, 182, 70), Color("8a5a3b"))
	draw_rect(Rect2(p.x + 8, p.y - 76, 194, 10), Color("a8744c"))
	var fruit: Array = [Color("e0453a"), Color("f2a33a"), Color("f2d13a"), Color("5fae4f"), Color("8e5ea2")]
	for j in 3:
		var fc: Color = fruit[rng.randi() % fruit.size()]
		for i in 4:
			Art.circle(self, Vector2(p.x + 30 + j * 60 + (i % 2) * 14, p.y - 84 - (i / 2) * 10), 8, fc)


# ------------------------------------------------------------ metro

func _metro() -> void:
	_fill(0, G, Color("ece7da"))
	var y := 90.0
	while y < 580.0:
		draw_line(Vector2(X0, y), Vector2(X1, y), Color("d8d1c0"), 2.0)
		y += 24.0
	var x := X0
	while x < X1:
		draw_line(Vector2(x, 70), Vector2(x, 580), Color("d8d1c0"), 2.0)
		x += 48.0
	_fill(0, 70, Color("4a4f59"))
	_fill(66, 72, Color("2e3240"))
	x = X0 + 80.0
	while x < X1:
		Art.rrect(self, Rect2(x, 76, 140, 10), 4, Color("fffbe8"))
		Art.poly(self, [Vector2(x, 86), Vector2(x + 140, 86), Vector2(x + 200, 300), Vector2(x - 60, 300)], Color(1, 1, 0.85, 0.08))
		x += 420.0
	_fill(250, 290, Color("e0453a"))
	_fill(256, 260, Color(1, 1, 1, 0.5))
	x = 560.0
	while x < length:
		Art.rrect(self, Rect2(x, 256, 250, 28), 6, Color("2e3240"))
		Art.text(self, Vector2(x, 278), "ŞANSSIZLAR İSTASYONU", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 250, true)
		x += 900.0
	x = 700.0
	while x < length - 200.0:
		if _free_at(x - 80.0, 160.0):
			_metro_ad(Vector2(x, 340), rng.randi() % 3)
		x += 560.0
	# hat haritası
	draw_rect(Rect2(120, 330, 300, 90), Color.WHITE)
	draw_rect(Rect2(120, 330, 300, 90), Art.INK, false, 3.0)
	draw_line(Vector2(140, 390), Vector2(400, 390), Color("e0453a"), 6.0)
	for i in 5:
		Art.circle(self, Vector2(150 + i * 62, 390), 7, Color.WHITE)
		Art.ring(self, Vector2(150 + i * 62, 390), 7, Color("e0453a"), 3)
	Art.text(self, Vector2(130, 356), "M9 · Ev → Çiçekçi → Sevgili", 14, Art.INK, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_fill(560, G, Color("6b6f7a"))
	_fill(G, 760, Color("9aa0aa"))
	_fill(G, G + 16, Color("f2d13a"))
	x = X0
	while x < X1:
		for i in 4:
			Art.circle(self, Vector2(x + 8 + i * 16, G + 8), 3, Color("d9b82a"))
		x += 64.0
	x = X0
	while x < X1:
		draw_line(Vector2(x, G + 16), Vector2(x - 40, 720), Color(0, 0, 0, 0.1), 2.0)
		x += 90.0


func _metro_ad(p: Vector2, n: int) -> void:
	draw_rect(Rect2(p.x - 80, p.y - 10, 160, 200), Color("2e3240"))
	draw_rect(Rect2(p.x - 72, p.y - 2, 144, 184), [Color("ffd166"), Color("bfe6ff"), Color("f9c5d1")][n])
	match n:
		0:
			Art.text(self, p + Vector2(-72, 40), "HAYAT", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 66), "SİGORTASI", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 100), "Sana özel", 15, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144)
			Art.text(self, p + Vector2(-72, 120), "%300 zam!", 15, Color("c0392b"), HORIZONTAL_ALIGNMENT_CENTER, 144, true)
		1:
			Art.text(self, p + Vector2(-72, 40), "KASK AL", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.circle(self, p + Vector2(0, 110), 34, Color("e0564a"))
			draw_rect(Rect2(p.x - 38, p.y + 108, 76, 10), Color("bfe6ff"))
			Art.text(self, p + Vector2(-72, 170), "Bugün lazım olur.", 13, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144)
		2:
			Art.heart(self, p + Vector2(0, 70), 30, Color("e2445c"))
			Art.text(self, p + Vector2(-72, 140), "Çiçek götür,", 16, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 162), "kalbini kazan!", 16, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)


# ------------------------------------------------------------ köprü

func _bridge() -> void:
	_fill(470, G, Color("4f8fc0"))
	for i in int((X1 - X0) / 40.0):
		var p := Vector2(rng.randf_range(X0, X1), rng.randf_range(480, 580))
		draw_line(p, p + Vector2(rng.randf_range(16, 40), 0), Color(1, 1, 1, 0.35), 2.0)
	var x := X0
	while x < X1:
		if rng.randf() < 0.3:
			var bp := Vector2(x, rng.randf_range(490, 520))
			Art.poly(self, [bp + Vector2(-50, 0), bp + Vector2(50, 0), bp + Vector2(36, 16), bp + Vector2(-40, 16)], Color("f5f0e6"))
			draw_rect(Rect2(bp.x - 14, bp.y - 20, 30, 20), Color("e0453a"))
		x += 400.0
	_fill(G - 6, 760, Color("8a8f99"))
	_fill(G, 760, Color("6b6f7a"))
	x = X0
	while x < X1:
		draw_rect(Rect2(x, G + 60, 50, 6), Color(1, 1, 1, 0.5))
		x += 110.0
	# korkuluk
	_fill(G - 84, G - 76, Color("5f6b7a"))
	_fill(G - 44, G - 40, Color("5f6b7a"))
	x = X0
	while x < X1:
		draw_rect(Rect2(x, G - 84, 5, 84), Color("5f6b7a"))
		x += 36.0
	x = 300.0
	while x < length + 400.0:
		_lamp(x, false)
		x += 700.0
	x = X0
	while x < X1:
		Art.text(self, Vector2(x, 160 + rng.randf_range(-30, 30)), "v", 18, Color(1, 1, 1, 0.7))
		x += rng.randf_range(220, 420)


func _far_bridge() -> void:
	var col := Color("b9a3c9")
	var x := X0
	while x < X1:
		var w := rng.randf_range(160, 300)
		var h := rng.randf_range(60, 120)
		Art.ellipse(self, Vector2(x + w * 0.5, 470), w * 0.6, h, Color("a9c79a"))
		if rng.randf() < 0.45:
			var c := Vector2(x + w * 0.5, 470 - h - 20)
			draw_rect(Rect2(c.x - 60, c.y, 120, 60), col)
			Art.circle(self, c, 52, col)
			Art.circle(self, c + Vector2(-70, 20), 26, col)
			Art.circle(self, c + Vector2(70, 20), 26, col)
			for mx in [c.x - 110.0, c.x + 110.0]:
				draw_rect(Rect2(mx - 6, c.y - 90, 12, 150), col)
				Art.poly(self, [Vector2(mx - 8, c.y - 90), Vector2(mx + 8, c.y - 90), Vector2(mx, c.y - 130)], col)
		x += w + rng.randf_range(20, 120)


# ------------------------------------------------------------ çıkış tabelası

func _exit_sign() -> void:
	if stage.girl_x > 0.0:
		return
	if stage.cabin_x > 0.0:
		return
	var labels := {"yatak": "DIŞARI", "apartman": "SOKAK", "sokak": "MAĞAZA", "pazar": "PARK", "park": "KUYUMCU",
		"kuyumcu": "METRO", "metro": "ÇİÇEKÇİ", "cicekci": "ÇIKIŞ", "kopru": "SON VİRAJ"}
	var x := stage.exit_x + 60.0
	draw_set_transform(Vector2(0, stage.top_y - G))
	if stage.indoor:
		draw_rect(Rect2(x - 55, 400, 110, 200), Color("5e3b24"))
		draw_rect(Rect2(x - 47, 408, 94, 192), Color("a8d8e8") if theme_id != "yatak" else Color("8a5a3b"))
		Art.circle(self, Vector2(x + 34, 505), 5, Color("e0b44a"))
		Art.rrect(self, Rect2(x - 60, 348, 120, 36), 6, Color("3fae5f"))
		Art.text(self, Vector2(x - 60, 374), labels.get(theme_id, "ÇIKIŞ") + " →", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120, true)
	else:
		draw_rect(Rect2(x - 4, 420, 8, 180), Color("7a5232"))
		Art.poly(self, [Vector2(x - 70, 420), Vector2(x + 60, 420), Vector2(x + 84, 444), Vector2(x + 60, 468), Vector2(x - 70, 468)], Color("f2d13a"))
		Art.text(self, Vector2(x - 66, 452), labels.get(theme_id, "→"), 20, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 130, true)
	draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------ uzak katman

func _draw_far() -> void:
	match theme_id:
		"kopru":
			_far_bridge()
		"sokak", "son", "pazar":
			var evening := theme_id == "son"
			var x := X0
			while x < X1:
				var w := rng.randf_range(110, 210)
				var h := rng.randf_range(170, 360)
				var col: Color = [Color("f4b6a0"), Color("a8d0e6"), Color("f6e3a1"), Color("c7b8e0"), Color("b5dcb3")][rng.randi() % 5]
				if evening:
					col = col.darkened(0.45).lerp(Color("5b4a8a"), 0.35)
				draw_rect(Rect2(x, 470 - h, w, h), col)
				draw_rect(Rect2(x, 470 - h, w, 8), col.darkened(0.15))
				var wy := 470 - h + 24
				while wy < 430:
					var wx := x + 14
					while wx < x + w - 24:
						var lit := evening and rng.randf() < 0.5
						draw_rect(Rect2(wx, wy, 18, 24), Color("ffe08a") if lit else Color(1, 1, 1, 0.55 if not evening else 0.15))
						wx += 32
					wy += 44
				if rng.randf() < 0.4 and not evening:
					var aw := Rect2(x + 10, 430, w - 20, 16)
					draw_rect(aw, Color("e0564a"))
					var sx := aw.position.x
					while sx < aw.end.x - 10:
						draw_rect(Rect2(sx, 430, 10, 16), Color.WHITE)
						sx += 20
				x += w + rng.randf_range(4, 30)
		"park":
			Art.ellipse(self, Vector2(300, 470), 520, 120, Color("a9dc8f"))
			var x2 := X0
			while x2 < X1:
				Art.ellipse(self, Vector2(x2, 470), rng.randf_range(260, 420), rng.randf_range(70, 130), Color("b6e39c"))
				x2 += rng.randf_range(300, 500)
			x2 = X0
			while x2 < X1:
				var h2 := rng.randf_range(60, 140)
				draw_rect(Rect2(x2, 440 - h2, rng.randf_range(40, 80), h2), Color(0.6, 0.7, 0.85, 0.35))
				x2 += rng.randf_range(60, 150)
