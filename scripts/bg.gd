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
## AI görsellerine uygulanan ışık (akşam sahnesinde koyu)
var ai_mod := Color.WHITE
const BUILDINGS := ["bina_pembe", "bina_mavi", "bina_sari", "bina_pembe2", "bina_sari2", "bina_mavi2"]
const STALLS := ["tezgah_kirmizi", "tezgah_yesil", "tezgah_mavi"]


func setup(s: Stage, m: String) -> void:
	stage = s
	mode = m
	theme_id = s.theme_id
	length = s.length
	X1 = length + 900.0
	if mode == "far":
		X1 = length * 0.5 + 1400.0
	# piksel dokular yan yana döşenir; başlangıç doku ızgarasına oturur
	X0 = floorf(X0 / 480.0) * 480.0


func _process(_delta: float) -> void:
	if mode == "far" and stage.cam:
		position.x = stage.cam.position.x * 0.5


func _draw() -> void:
	rng.seed = hash(theme_id + mode)
	ai_mod = Color("b8a0c0") if theme_id == "son" else Color.WHITE
	if mode == "far":
		_draw_far()
		# hava perspektifi: uzak katman gökyüzü rengine karışır
		var haze := _haze()
		draw_polygon(PackedVector2Array([Vector2(X0, -200), Vector2(X1, -200), Vector2(X1, G), Vector2(X0, G)]),
			PackedColorArray([Color(haze, _haze_alpha(-200)), Color(haze, _haze_alpha(-200)), Color(haze, _haze_alpha(G)), Color(haze, _haze_alpha(G))]))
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


## AI görseli varsa alt orta noktasından çizer ve true döner.
func _ai(n: String, bottom: Vector2) -> bool:
	var t := Art.tex(n)
	if t:
		Art.sprite(self, t, bottom, ai_mod)
	return t != null


## assets/px/tex_<ad>.png dokusunu r dikdörtgenine döşer (1 doku pikseli = 2 dünya birimi).
## Çizim komutları dokuya referans tutmaz: dokular burada canlı kalmalı.
static var _texs := {}


func _tile(n: String, r: Rect2, mod: Color = Color.WHITE) -> bool:
	if not _texs.has(n):
		var p := "res://assets/px/tex_%s.png" % n
		_texs[n] = load(p) if ResourceLoader.exists(p) else null
	var t: Texture2D = _texs[n]
	if t == null:
		return false
	var ts := t.get_size() * PxPerson.U
	var y := r.position.y
	while y < r.end.y:
		var h := minf(ts.y, r.end.y - y)
		var x := r.position.x
		while x < r.end.x:
			var w := minf(ts.x, r.end.x - x)
			draw_texture_rect_region(t, Rect2(x, y, w, h), Rect2(Vector2.ZERO, Vector2(w, h) / PxPerson.U), mod)
			x += ts.x
		y += ts.y
	return true


## Dikey degrade bant (üst rengi alta doğru başka renge).
func _vgrad(y0: float, y1: float, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(X0, y0), Vector2(X1, y0), Vector2(X1, y1), Vector2(X0, y1)]),
		PackedColorArray([top, top, bottom, bottom]))


## Pencereden içeri düşen güneş ışığı: eğik, yumuşak kenarlı huzme ve yerde aydınlık leke.
func _sunbeam(x0: float, x1: float, top: float, slant: float, a: float = 0.2) -> void:
	var warm := Color(1.0, 0.93, 0.72)
	for i in 3:
		var g := i * 14.0
		var c := Color(warm, a * (0.45 if i > 0 else 1.0))
		draw_polygon(PackedVector2Array([Vector2(x0 - g, top), Vector2(x1 + g, top), Vector2(x1 + g - slant, G + 40), Vector2(x0 - g - slant, G + 40)]),
			PackedColorArray([c, c, Color(c, 0.0), Color(c, 0.0)]))
	Art.ellipse(self, Vector2((x0 + x1) * 0.5 - slant, G + 26), (x1 - x0) * 0.75, 14, Color(warm, a * 1.4))


func _free_at(x: float, w: float) -> bool:
	for r in stage.avoid:
		var v: Vector2 = r
		if x + w > v.x and x < v.y:
			return false
	return true


func _on_crossing(x: float, half: float) -> bool:
	for h in stage.hazards:
		if h.kind == "trafik" and x + half > h.position.x and x - half < h.position.x + h.seg_w:
			return true
	return false


## Uzak katmanın sis rengi ve y'deki opaklığı (-200'de 1.3a, zeminde 0.6a).
func _haze() -> Color:
	if theme_id == "son":
		return Color(0.96, 0.62, 0.55, 0.2)
	if theme_id == "kopru":
		return Color(1.0, 0.86, 0.7, 0.2)
	return Color(0.86, 0.94, 1.0, 0.14)


func _haze_alpha(y: float) -> float:
	return _haze().a * lerpf(1.3, 0.6, (y + 200.0) / (G + 200.0))


## Ön katmanda, uzak katmandaki sisli rengin aynısı (iki katman ek yeri belli olmasın).
func _hazed(col: Color, y: float) -> Color:
	return col.lerp(Color(_haze(), 1.0), _haze_alpha(y))


func _fill(y0: float, y1: float, col: Color) -> void:
	draw_rect(Rect2(X0, y0, X1 - X0, y1 - y0), col)


# ------------------------------------------------------------ yatak odası

func _bedroom() -> void:
	if not _tile("duvar_yatak", Rect2(X0, 0, X1 - X0, 400)):
		_bedroom_old()
		return
	_fill(-400, 0, Color("8f97ad"))
	_tile("lambri_yatak", Rect2(X0, 400, X1 - X0, 178))
	_tile("supurge_yatak", Rect2(X0, 576, X1 - X0, 24))
	_tile("parke", Rect2(X0, G, X1 - X0, 160))
	_fill(0, 10, Color("6e4a34"))
	_fill(10, 14, Color("a0704c"))
	_fill(14, 16, Color("4a3024"))
	# tavana yakın gölge, zeminde duvar dibi gölgesi
	_vgrad(16, 260, Color(0.2, 0.16, 0.3, 0.22), Color(0.2, 0.16, 0.3, 0.0))
	_vgrad(G, G + 26, Color(0.18, 0.1, 0.06, 0.35), Color(0.18, 0.1, 0.06, 0.0))
	var wx := 520.0
	var wins: Array = []
	while wx < length:
		wins.append(wx + 90.0)
		if not _ai("y_pencere", Vector2(wx + 90.0, 404)):
			_window(Vector2(wx, 170), Color("bfe6ff"))
		wx += 820.0
	var deco := ["y_cerceve", "y_raf", "y_saat", "y_poster", "y_pano"]
	var di := 0
	var x := 950.0
	while x < length - 200.0:
		var m := fmod(x - 520.0, 820.0)
		if m > 220.0 and m < 700.0:
			var dn: String = deco[di % deco.size()]
			di += 1
			var bottom := {"y_raf": 290.0, "y_saat": 210.0}.get(dn, 330.0) as float
			if not _ai(dn, Vector2(x, bottom)):
				_wall_deco(Vector2(x, 250))
		x += 430.0
	if not _ai("y_yatak", Vector2(172, G + 2)):
		_bed_old()
	_ai("y_hali", Vector2(700, G + 52))
	for c in wins:
		_sunbeam(c - 70.0, c + 40.0, 120.0, 150.0)


func _bedroom_old() -> void:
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
	_bed_old()


func _bed_old() -> void:
	draw_rect(Rect2(34, 440, 22, 160), Color("7a5232"))
	Art.rrect(self, Rect2(34, 430, 22, 30), 8, Color("9b6b43"))
	draw_rect(Rect2(50, 560, 10, 40), Color("7a5232"))
	draw_rect(Rect2(296, 560, 10, 40), Color("7a5232"))
	Art.rrect(self, Rect2(46, 516, 264, 48), 10, Color("f7f3ea"))
	Art.ellipse(self, Vector2(96, 512), 36, 14, Color.WHITE)
	Art.rrect(self, Rect2(120, 500, 196, 60), 14, Color("6c8ed8"))
	for i in 5:
		Art.circle(self, Vector2(150 + i * 36, 530), 6, Color("8fb0ee"))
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
			Art.text(self, Vector2(p.x - 44, p.y + 44), "SEN + BEN", 17, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 88)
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
	if not _tile("duvar_apartman", Rect2(X0, 0, X1 - X0, 420)):
		_fill(0, G, Color("e8dfc4"))
	_fill(-400, 0, Color("cfc6a9"))
	_tile("lambri_apartman", Rect2(X0, 420, X1 - X0, 180))
	_tile("mozaik", Rect2(X0, G, X1 - X0, 160))
	_fill(G, G + 4, Color("a8987c"))

	# tavan aydınlatma aplikleri ve ışık huzmeleri
	var lx := X0 + 160.0
	while lx < X1:
		_ai("apt_lamba", Vector2(lx, 200))
		Art.poly(self, [Vector2(lx - 20, 208), Vector2(lx + 20, 208), Vector2(lx + 90, 420), Vector2(lx - 90, 420)], Color(1, 0.95, 0.75, 0.08))
		lx += 480.0

	# giriş alanı: posta kutuları, zil paneli ve yönetim panosu
	_ai("apt_pano", Vector2(280, 310))
	_ai("apt_posta", Vector2(460, 390))

	var dx := 720.0
	var n := 2
	while dx < length - 380.0:
		if _free_at(dx - 60.0, 120.0):
			_apt_door(dx, n)
		n += 1
		dx += 640.0


## Katlı apartman: her katın duvarı, kapıları ve lambaları kendi aralığında.
func _apartment_tower() -> void:
	if not _tile("duvar_apartman", Rect2(X0, stage.top_y - 900.0, X1 - X0, G - (stage.top_y - 900.0))):
		_fill(stage.top_y - 900.0, G, Color("e8dfc4"))
	var segs := [Vector2(X0, G)]
	for f in stage.floors:
		segs.append(f)
	for i in segs.size():
		var s0: Vector2 = segs[i]
		var x_end: float = (segs[i + 1] as Vector2).x - 250.0 if i + 1 < segs.size() else X1
		var dy := s0.y - G
		draw_set_transform(Vector2(0, dy))
		_tile("lambri_apartman", Rect2(s0.x, 420, x_end - s0.x, 180))
		Art.text(self, Vector2(s0.x + 40, 150), "KAT %d" % (i + 1), 36, Color("2b2233", 0.3), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		if i == 0:
			_ai("apt_pano", Vector2(s0.x + 280, 310))
			_ai("apt_posta", Vector2(s0.x + 460, 390))
		var dx := s0.x + 320.0
		var n := i * 4 + 1
		while dx < x_end - 160.0:
			if _free_at(dx - 60.0, 120.0) or i > 0:
				_apt_door(dx, n)
			n += 1
			dx += 560.0
		var lx := s0.x + 200.0
		while lx < x_end:
			_ai("apt_lamba", Vector2(lx, 200))
			Art.poly(self, [Vector2(lx - 20, 208), Vector2(lx + 20, 208), Vector2(lx + 90, 420), Vector2(lx - 90, 420)], Color(1, 0.95, 0.75, 0.08))
			lx += 520.0
	draw_set_transform(Vector2.ZERO)
	_tile("mozaik", Rect2(X0, G, X1 - X0, 160))
	_fill(G, G + 4, Color("a8987c"))


func _apt_door(x: float, n: int) -> void:
	if _ai("apt_kapi", Vector2(x, G + 2)):
		Art.text(self, Vector2(x - 20, 412), str(n), 13, Color("2b2233"), HORIZONTAL_ALIGNMENT_CENTER, 40, true)
		_ai("apt_zil", Vector2(x + 46, 520))
		# paspas
		Art.rrect(self, Rect2(x - 34, G - 2, 68, 7), 2, Color("b5534b"))
		# kapı önü ayakkabılar
		Art.ellipse(self, Vector2(x + 46, G - 2), 6, 3, Color("2b2233"))
		Art.ellipse(self, Vector2(x + 58, G - 2), 6, 3, Color("2b2233"))
		return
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
	_pavers(G, 760, Color("c9c3b8") if not evening else Color("a79eb0"))
	x = 300.0
	while x < length + 400.0:
		_lamp(x, evening)
		x += 700.0
	x = 640.0
	while x < length + 300.0:
		if rng.randf() < 0.7:
			var tx := x + rng.randf_range(-60, 60)
			var ts := rng.randf_range(0.8, 1.1)
			# yaya geçidinin üstüne düşen ağaç geçidin arkasında kalıyordu: orada ağaç yok
			if not _on_crossing(tx, 170.0):
				_tree(Vector2(tx, G), ts)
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
	var tt0 := Art.tex("agac" if rng.randf() < 0.5 else "agac2")
	if tt0:
		Art.sprite(self, tt0, p, ai_mod, rng.randf() < 0.5)
		return
	draw_rect(Rect2(p.x - 11 * s, p.y - 150 * s, 22 * s, 150 * s), Art.INK)
	draw_rect(Rect2(p.x - 9 * s, p.y - 150 * s, 18 * s, 150 * s), Color("7a5232"))
	draw_rect(Rect2(p.x - 9 * s, p.y - 150 * s, 5 * s, 150 * s), Color("94673f"))
	var c0 := p + Vector2(0, -170 * s)
	var offs: Array = []
	for i in 6:
		offs.append(Vector2(cos(i * 1.1) * 42.0, sin(i * 1.7) * 26.0 - 30.0) * s)
	# kontur, gölgeli taban, ışıklı üst
	for o in offs:
		Art.circle(self, c0 + o, 47.0 * s, Color("2f5a2a"))
	for o in offs:
		Art.circle(self, c0 + o, 44.0 * s, Color("4f9a4a"))
	for o in offs:
		Art.circle(self, c0 + o + Vector2(-6, -8) * s, 32.0 * s, Color("62b052"))
	for o in offs:
		Art.circle(self, c0 + o + Vector2(-12, -16) * s, 14.0 * s, Color("86cc66"))


func _simit_cart(p: Vector2) -> void:
	if _ai("simit", p):
		return
	Art.rrect(self, Rect2(p.x - 50, p.y - 110, 100, 70), 6, Color("c0392b"))
	draw_rect(Rect2(p.x - 44, p.y - 104, 88, 40), Color("fff4e6"))
	for i in 3:
		Art.ring(self, Vector2(p.x - 26 + i * 26, p.y - 84), 10, Color("c68642"), 6)
	Art.circle(self, Vector2(p.x - 30, p.y - 20), 18, Art.INK)
	Art.circle(self, Vector2(p.x + 30, p.y - 20), 18, Art.INK)
	draw_rect(Rect2(p.x - 56, p.y - 124, 112, 16), Color("f2a33a"))
	Art.text(self, Vector2(p.x - 56, p.y - 111), "SİMİT", 18, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 112, true)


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
	# Üst çim zemin (ufuk 440'ta başlar, üstünde gökyüzü ve uzak tepeler görünür)
	if not _tile("cim", Rect2(X0, 440, X1 - X0, G - 440)):
		_fill(440, G, Color("629e4d"))

	# Arka ahşap çit hattı (ağaçların ve çalıların arkasından uzanır)
	var fx := X0 + 40.0
	while fx < X1:
		_ai("park_cit", Vector2(fx, 462))
		fx += 96.0

	# Gölet (900-1340 aralığında organik piksel gölet)
	var pond_r := Rect2(820, 480, 480, 68)
	draw_rect(pond_r.grow(4), Color("3d5a2d"))
	draw_rect(pond_r, Color("1d4157"))
	# Su derinlik katmanları ve ışıltılar
	draw_rect(Rect2(pond_r.position.x + 8, pond_r.position.y + 6, pond_r.size.x - 16, pond_r.size.y - 12), Color("265f7c"))
	draw_rect(Rect2(pond_r.position.x + 18, pond_r.position.y + 14, pond_r.size.x - 36, pond_r.size.y - 28), Color("32789c"))
	for py in [pond_r.position.y + 12, pond_r.position.y + 28, pond_r.position.y + 44]:
		var px := pond_r.position.x + 24.0
		while px < pond_r.end.x - 30.0:
			draw_rect(Rect2(px, py, rng.randf_range(16, 36), 2), Color(1, 1, 1, 0.4))
			px += rng.randf_range(50, 90)

	# Nilüferler
	_ai("park_nilufer", Vector2(880, 508))
	_ai("park_nilufer", Vector2(1010, 524))
	_ai("park_nilufer", Vector2(1160, 502))
	_ai("park_nilufer", Vector2(1240, 520))

	# Gölette yüzen piksel ördekler
	for d in [Vector2(940, 504), Vector2(1080, 514)]:
		draw_rect(Rect2(d.x - 8, d.y - 4, 16, 8), Color("f4efe6"))
		draw_rect(Rect2(d.x + 6, d.y - 10, 8, 8), Color("2e6b3f"))
		draw_rect(Rect2(d.x + 12, d.y - 8, 6, 4), Color("e09228"))
		draw_rect(Rect2(d.x + 8, d.y - 9, 2, 2), Art.INK)

	# Çalı kümeleri
	var bx := X0 + 80.0
	while bx < X1:
		if bx < pond_r.position.x - 40.0 or bx > pond_r.end.x + 40.0:
			_ai("park_cali", Vector2(bx, 480))
		bx += rng.randf_range(160, 320)

	# Ağaçlar ve banklar
	var x := 200.0
	while x < length + 400.0:
		if rng.randf() < 0.65:
			_tree(Vector2(x, 506), rng.randf_range(0.85, 1.05))
		else:
			_bench(Vector2(x, G))
		x += rng.randf_range(340, 520)

	# Park lambaları (düzenli aralıklarla)
	var lx := 320.0
	while lx < length + 400.0:
		if _free_at(lx - 20.0, 40.0):
			_ai("park_lamba", Vector2(lx, G))
		lx += 480.0

	# Yürüyüş yolu: toprak / çakıl yol dokusu
	if not _tile("toprak_yol", Rect2(X0, G, X1 - X0, 32)):
		_fill(G, G + 32, Color("c9b27f"))
	# Yol sınır çizgileri
	draw_rect(Rect2(X0, G, X1 - X0, 3), Color("4a331c", 0.6))
	draw_rect(Rect2(X0, G + 29, X1 - X0, 3), Color("3d2714", 0.7))

	# Yol altındaki çim alan
	if not _tile("cim", Rect2(X0, G + 32, X1 - X0, 160)):
		_fill(G + 32, 760, Color("5a9e48"))

	# Çimen üstündeki minik çiçekler
	for i in int((X1 - X0) / 70.0):
		var cp := Vector2(rng.randf_range(X0, X1), rng.randf_range(G + 36, 720))
		var col: Color = [Color("fff5ea"), Color("ffd166"), Color("f596ad"), Color("f27141")][rng.randi() % 4]
		draw_rect(Rect2(cp.x, cp.y, 4, 4), col)
		draw_rect(Rect2(cp.x + 1, cp.y + 1, 2, 2), Color("fff8d4"))



func _bench(p: Vector2) -> void:
	if _ai("bank", p):
		return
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
	if _ai("cicek_tezgahi", p + Vector2(0, 112)):
		return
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
	if _ai("askilik", p + Vector2(0, 162)):
		return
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
	if _ai("ayna", p):
		return
	Art.rrect(self, Rect2(p.x - 46, p.y - 230, 92, 220), 40, Color("c9a86a"))
	Art.rrect(self, Rect2(p.x - 38, p.y - 222, 76, 204), 34, Color("cfe7f2"))
	draw_line(p + Vector2(-20, -190), p + Vector2(10, -150), Color(1, 1, 1, 0.6), 4.0)
	draw_line(p + Vector2(-20, -160), p + Vector2(0, -134), Color(1, 1, 1, 0.4), 3.0)


func _shelf_stack(p: Vector2) -> void:
	if _ai("giysi_rafi", p):
		return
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
	if _ai("vitrin", p):
		return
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
		var st := Art.tex(STALLS[rng.randi() % STALLS.size()])
		if st:
			var ssz := Art.sprite(self, st, Vector2(x + st.get_width() * Art.PIX * 0.5, 592))
			x += ssz.x + rng.randf_range(20, 90)
			continue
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
	_cobbles(G, 760, Color("a89a86"))


func _back_stall(p: Vector2, col: Color) -> void:
	var wood := Color("8a5a3b")
	# direkler
	for px in [p.x + 8.0, p.x + 196.0]:
		draw_rect(Rect2(px - 2, p.y - 182, 10, 182), Art.INK)
		draw_rect(Rect2(px, p.y - 180, 6, 180), Color("7a5232"))
		draw_rect(Rect2(px, p.y - 180, 2, 180), Color("a8744c"))
	# çizgili tente, alt kenarı fırfırlı
	var aw := Rect2(p.x, p.y - 200, 210, 34)
	draw_rect(aw.grow(2), Art.INK)
	var sx := aw.position.x
	var i := 0
	while sx < aw.end.x:
		draw_rect(Rect2(sx, aw.position.y, minf(15.0, aw.end.x - sx), aw.size.y), col if i % 2 == 0 else Color("f4efe6"))
		sx += 15.0
		i += 1
	draw_rect(Rect2(aw.position.x, aw.position.y, aw.size.x, 4), Color(1, 1, 1, 0.25))
	draw_rect(Rect2(aw.position.x, aw.end.y - 4, aw.size.x, 4), Color(0, 0, 0, 0.18))
	for k in 14:
		var fx := aw.position.x + k * 15.0
		Art.poly(self, [Vector2(fx, aw.end.y), Vector2(fx + 15, aw.end.y), Vector2(fx + 11, aw.end.y + 8), Vector2(fx + 4, aw.end.y + 8)],
			col.darkened(0.15) if k % 2 == 0 else Color("e2dccf"))
	# tezgah: çuval bezi örtü ve tahta ön yüz
	var tb := Rect2(p.x + 10, p.y - 78, 190, 14)
	draw_rect(tb.grow(2), Art.INK)
	draw_rect(tb, Color("c9b08a"))
	draw_rect(Rect2(tb.position.x, tb.position.y, tb.size.x, 3), Color("e0caa0"))
	var front := Rect2(p.x + 14, p.y - 64, 182, 64)
	draw_rect(front.grow(2), Art.INK)
	draw_rect(front, wood)
	var py := front.position.y + 12.0
	while py < front.end.y:
		draw_rect(Rect2(front.position.x, py, front.size.x, 2), wood.darkened(0.3))
		py += 14.0
	for vx in [front.position.x + 60.0, front.position.x + 122.0]:
		draw_rect(Rect2(vx, front.position.y, 2, front.size.y), wood.darkened(0.3))
	# sandıklar içinde meyve
	var fruit: Array = [Color("e0453a"), Color("f2a33a"), Color("f2d13a"), Color("5fae4f"), Color("8e5ea2")]
	for j in 3:
		var fc: Color = fruit[rng.randi() % fruit.size()]
		var bx := p.x + 22 + j * 60
		draw_rect(Rect2(bx - 2, p.y - 96, 50, 20), Art.INK)
		draw_rect(Rect2(bx, p.y - 94, 46, 16), Color("b07a4c"))
		for k in 5:
			var c := Vector2(bx + 6 + k * 9, p.y - 96 - (k % 2) * 4)
			Art.circle(self, c, 6, fc.darkened(0.25))
			Art.circle(self, c + Vector2(-1, -1), 5, fc)
			draw_rect(Rect2(c.x - 3, c.y - 3, 2, 2), Color(1, 1, 1, 0.6))
	# yerde sepet
	if rng.randf() < 0.5:
		var bp := Vector2(p.x + rng.randf_range(20, 170), p.y)
		Art.poly(self, [bp + Vector2(-22, -30), bp + Vector2(22, -30), bp + Vector2(16, 0), bp + Vector2(-16, 0)], Art.INK)
		Art.poly(self, [bp + Vector2(-20, -28), bp + Vector2(20, -28), bp + Vector2(15, -2), bp + Vector2(-15, -2)], Color("c48c5c"))
		for k in 3:
			draw_rect(Rect2(bp.x - 18 + k, bp.y - 22 + k * 8, 36 - k * 2, 2), Color("8a5a3b"))
		var fc2: Color = fruit[rng.randi() % fruit.size()]
		for k in 4:
			Art.circle(self, bp + Vector2(-12 + k * 8, -32), 6, fc2)


## Arnavut kaldırımı: sıra sıra taşlar, aralarında koyu derz, arada ot.
func _cobbles(y0: float, y1: float, base: Color) -> void:
	_fill(y0, y1, base.darkened(0.38))
	draw_rect(Rect2(X0, y0, X1 - X0, 4), base.lightened(0.2))
	var y := y0 + 4.0
	var row := 0
	while y < y1:
		var h := 18.0 + row * 3.0
		var x := X0 - float(row % 2) * 18.0
		while x < X1:
			var w := rng.randf_range(26.0, 46.0) + row * 2.0
			var c := base.lightened(rng.randf_range(-0.12, 0.12))
			if rng.randf() < 0.15:
				c = c.lerp(Color("8aa0a8") if rng.randf() < 0.5 else Color("b89a7a"), 0.3)
			var hh := h - rng.randf_range(2.0, 6.0)
			var yy := y + rng.randf_range(0.0, 2.0)
			# köşeleri kırpılmış taş: iki üst üste dikdörtgen
			draw_rect(Rect2(x + 5, yy + 1, w - 10, hh - 2), c)
			draw_rect(Rect2(x + 2, yy + 4, w - 4, hh - 8), c)
			draw_rect(Rect2(x + 6, yy + 2, w - 14, 3), c.lightened(0.18))
			draw_rect(Rect2(x + 5, yy + hh - 5, w - 10, 3), c.darkened(0.18))
			x += w
		y += h
		row += 1
	# ot tutamları
	for k in int((X1 - X0) / 140.0):
		var gp := Vector2(rng.randf_range(X0, X1), rng.randf_range(y0 + 10, y1 - 30))
		for m in 3:
			Art.poly(self, [gp + Vector2(m * 4 - 6, 0), gp + Vector2(m * 4 - 2, 0), gp + Vector2(m * 5 - 5, -8 - m % 2 * 4)], Color("6faa4a") if m != 1 else Color("8cc45c"))


## Kaldırım karoları.
func _pavers(y0: float, y1: float, base: Color) -> void:
	_fill(y0, y1, base.darkened(0.22))
	draw_rect(Rect2(X0, y0, X1 - X0, 6), base.lightened(0.18))
	var y := y0 + 6.0
	var row := 0
	while y < y1:
		var h := 22.0 + row * 4.0
		var x := X0 - float(row % 2) * 30.0
		while x < X1:
			var c := base.lightened(rng.randf_range(-0.05, 0.06))
			draw_rect(Rect2(x + 1, y + 1, 58, h - 2), c)
			draw_rect(Rect2(x + 3, y + 2, 54, 2), c.lightened(0.12))
			if rng.randf() < 0.06:
				draw_line(Vector2(x + 14, y + 4), Vector2(x + 30, y + h - 6), c.darkened(0.25), 2.0)
			x += 60.0
		y += h
		row += 1


## Uzak bina: çerçeveli pencereler, denizlikler, saksılar, korniş ve dükkân katı.
func _building(r: Rect2, col: Color, evening: bool) -> void:
	draw_rect(r.grow(2), col.darkened(0.55))
	draw_rect(r, col)
	# tuğla dokusu
	for k in int(r.size.x * r.size.y / 900.0):
		var bp := Vector2(rng.randf_range(r.position.x + 4, r.end.x - 14), rng.randf_range(r.position.y + 14, r.end.y - 8))
		draw_rect(Rect2(bp, Vector2(10, 4)), col.darkened(0.07))
	# korniş
	draw_rect(Rect2(r.position.x - 6, r.position.y - 4, r.size.x + 12, 12), col.darkened(0.55))
	draw_rect(Rect2(r.position.x - 4, r.position.y - 2, r.size.x + 8, 8), col.darkened(0.12))
	draw_rect(Rect2(r.position.x - 4, r.position.y - 2, r.size.x + 8, 2), col.lightened(0.2))
	var cols := maxi(1, int((r.size.x - 16.0) / 34.0))
	var gap := (r.size.x - cols * 22.0) / (cols + 1)
	var flowers := rng.randf() < 0.45
	var wy := r.position.y + 24.0
	while wy < r.end.y - 70.0:
		for c in cols:
			var wx := r.position.x + gap + c * (22.0 + gap)
			var lit := evening and rng.randf() < 0.5
			draw_rect(Rect2(wx - 2, wy - 2, 26, 32), col.darkened(0.45))
			draw_rect(Rect2(wx, wy, 22, 28), Color("f4efe6"))
			var glass := Color("ffe08a") if lit else (Color("6f9bc8") if not evening else Color("3a3f66"))
			draw_rect(Rect2(wx + 3, wy + 3, 16, 22), glass)
			draw_rect(Rect2(wx + 10, wy + 3, 2, 22), Color("f4efe6"))
			if not lit:
				draw_rect(Rect2(wx + 4, wy + 4, 2, 8), Color(1, 1, 1, 0.55))
			draw_rect(Rect2(wx - 3, wy + 28, 28, 4), col.darkened(0.35))
			if flowers and rng.randf() < 0.6:
				draw_rect(Rect2(wx - 1, wy + 22, 24, 6), Color("a0522d"))
				for f in 4:
					draw_rect(Rect2(wx + f * 6, wy + 18, 4, 4), [Color("e0453a"), Color("5fae4f"), Color("f38bb3"), Color("5fae4f")][f])
		wy += 44.0
	# zemin kat: dükkân ya da kapı
	if rng.randf() < 0.55 and not evening:
		var aw := Rect2(r.position.x + 8, r.end.y - 52, r.size.x - 16, 14)
		draw_rect(aw.grow(1), col.darkened(0.55))
		var sx := aw.position.x
		var i := 0
		while sx < aw.end.x:
			draw_rect(Rect2(sx, aw.position.y, minf(10.0, aw.end.x - sx), aw.size.y), Color("e0564a") if i % 2 == 0 else Color.WHITE)
			sx += 10.0
			i += 1
		draw_rect(Rect2(r.position.x + 12, r.end.y - 36, r.size.x - 24, 36), Color("6f9bc8"))
		draw_rect(Rect2(r.position.x + 12, r.end.y - 36, r.size.x - 24, 3), Color(1, 1, 1, 0.4))
	else:
		var dx := r.get_center().x - 14.0
		draw_rect(Rect2(dx - 2, r.end.y - 46, 32, 46), col.darkened(0.55))
		draw_rect(Rect2(dx, r.end.y - 44, 28, 44), Color("7a5232"))
		draw_rect(Rect2(dx + 3, r.end.y - 40, 10, 16), Color("6f9bc8"))
		draw_rect(Rect2(dx + 15, r.end.y - 40, 10, 16), Color("6f9bc8"))


# ------------------------------------------------------------ metro

## Metro peronu kolon aralığı ve kolon genişliği (kolonlar, kablolar ve bölmeler buna göre dizilir).
const METRO_BAY := 544.0
const METRO_COL_W := 84.0


func _metro() -> void:
	# Tavan: koyu beton döşeme, boydan boya çelik kiriş
	_fill(-200, 64, Color("1d1f23"))
	draw_rect(Rect2(X0, 30, X1 - X0, 6), Color("2b2e33"))
	draw_rect(Rect2(X0, 96, X1 - X0, 12), Color("3b3e44"))
	draw_rect(Rect2(X0, 96, X1 - X0, 2), Color("565a61"))
	draw_rect(Rect2(X0, 106, X1 - X0, 2), Color("24262a"))

	# Üst duvar: kirli brüt beton; alt duvar: grimsi metro fayansı
	if not _tile("beton", Rect2(X0, 64, X1 - X0, 320)):
		_fill(64, 384, Color("aba38c"))
	draw_rect(Rect2(X0, 64, X1 - X0, 6), Color(0, 0, 0, 0.25))
	if not _tile("metro_fayans", Rect2(X0, 384, X1 - X0, G - 384), Color("cfccc4")):
		_fill(384, G, Color("d8d4ca"))
	draw_rect(Rect2(X0, 382, X1 - X0, 4), Color("6f6a5d"))
	draw_rect(Rect2(X0, G - 34, X1 - X0, 34), Color("3a3d43"))

	# Kolonlar arası bölmeler: sarkan kablolar, tavan donanımı, duvar donanımı
	var first := floorf(X0 / METRO_BAY) * METRO_BAY + 150.0
	var bx := first
	var bay := 0
	while bx < X1:
		var nx := bx + METRO_BAY
		var mid := (bx + METRO_COL_W + nx) * 0.5
		for k in 3:
			_metro_cable(bx + METRO_COL_W, nx, 176.0 + k * 9.0, 38.0 + k * 10.0)
		match bay % 3:
			0:
				_metro_grille(Vector2(mid - 150, 118))
			1:
				_metro_fans(Vector2(mid + 60, 118))
			2:
				_metro_pipe(nx, mid)
		if bay % 2 == 0:
			_metro_panel(Vector2(mid - 110, 384))
		else:
			_metro_tube(Vector2(mid - 70, 336))
		bx = nx
		bay += 1

	# Beton kolonlar; kırmızı hat şeridi kolonların önünden geçer
	bx = first
	while bx < X1:
		_metro_column(bx)
		bx += METRO_BAY
	_fill(246, 286, Color("d62828"))
	draw_rect(Rect2(X0, 246, X1 - X0, 3), Color("a81818"))
	draw_rect(Rect2(X0, 283, X1 - X0, 3), Color("8c1212"))
	draw_rect(Rect2(X0, 252, X1 - X0, 3), Color(1, 1, 1, 0.45))

	# İstasyon isim levhaları
	var sx := 560.0
	while sx < length:
		Art.rrect(self, Rect2(sx, 252, 260, 28), 6, Color("1c1f26"))
		Art.text(self, Vector2(sx, 273), "ŞANSSIZLAR İSTASYONU", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 260, true)
		sx += 880.0

	# Şeridin altında boydan boya dikmeli kablo kanalı
	draw_rect(Rect2(X0, 304, X1 - X0, 10), Color("3a3d43"))
	draw_rect(Rect2(X0, 304, X1 - X0, 2), Color("62666d"))
	draw_rect(Rect2(X0, 314, X1 - X0, 2), Color(0, 0, 0, 0.3))
	var rx := floorf(X0 / 120.0) * 120.0
	while rx < X1:
		draw_rect(Rect2(rx, 298, 6, 22), Color("2b2e33"))
		rx += 120.0

	# Kolon duvar lambaları (sıcak ışık)
	bx = first
	while bx < X1:
		var lc := Vector2(bx + METRO_COL_W * 0.5, 342)
		Art.circle(self, lc, 40, Color(1.0, 0.9, 0.6, 0.08))
		Art.rrect(self, Rect2(lc.x - 9, lc.y - 14, 18, 28), 4, Color("2b2e33"))
		Art.rrect(self, Rect2(lc.x - 6, lc.y - 11, 12, 22), 3, Color("fff1c4"))
		bx += METRO_BAY

	# Reklam panoları (alt kısmı trenin arkasında kalır)
	var ax := 720.0
	while ax < length - 220.0:
		if _free_at(ax - 80.0, 160.0):
			_metro_ad(Vector2(ax, 396), rng.randi() % 3)
		ax += 1080.0

	# Hat haritası panosu
	draw_rect(Rect2(120, 400, 310, 96), Color("f7f7fa"))
	draw_rect(Rect2(120, 400, 310, 96), Color("2e3240"), false, 4.0)
	draw_line(Vector2(140, 466), Vector2(410, 466), Color("d62828"), 6.0)
	for i in 5:
		Art.circle(self, Vector2(150 + i * 62, 466), 7, Color.WHITE)
		Art.ring(self, Vector2(150 + i * 62, 466), 7, Color("d62828"), 3)
	Art.text(self, Vector2(130, 428), "M9 · Ev → Çiçekçi → Sevgili", 19, Art.INK, HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	# İstasyon girişi turnikeleri
	_ai("metro_turnike", Vector2(240, G))
	_ai("metro_turnike", Vector2(300, G))
	_ai("metro_turnike", Vector2(360, G))

	# Boş raylar (trenler metro_trains.gd ve ekspres tehlikesiyle geçer)
	draw_rect(Rect2(X0, G - 34, X1 - X0, 34), Color("2a2c31"))
	draw_rect(Rect2(X0, G - 20, X1 - X0, 4), Color("8a8f99"))
	draw_rect(Rect2(X0, G - 8, X1 - X0, 4), Color("8a8f99"))
	var tx := floorf(X0 / 40.0) * 40.0
	while tx < X1:
		draw_rect(Rect2(tx, G - 24, 14, 24), Color("3d3a35"))
		tx += 40.0

	# Zemin: sarı hissedilir kabartma şerit (peron güvenlik çizgisi)
	if not _tile("hissedilir_serit", Rect2(X0, G, X1 - X0, 18)):
		_fill(G, G + 18, Color("f2d13a"))

	# Zemin: pürüzsüz beton peron kaplaması
	if not _tile("peron", Rect2(X0, G + 18, X1 - X0, 150)):
		_fill(G + 18, 760, Color("8d94a0"))
	draw_rect(Rect2(X0, G + 16, X1 - X0, 2), Color("3d414a", 0.7))


## Beton kolon: açık ön yüz, gölgeli yan yüz, başlık, kaide ve tepede iki çapraz destek.
func _metro_column(x: float) -> void:
	var w := METRO_COL_W
	for sgn in [-1.0, 1.0]:
		var top := Vector2(x + w * 0.5 + sgn * (w * 0.5 + 120.0), 64)
		var bot := Vector2(x + w * 0.5 + sgn * w * 0.5, 170)
		draw_line(top, bot, Color("2b2e33"), 10.0)
		draw_line(top + Vector2(0, -3), bot + Vector2(0, -3), Color("4a4d54"), 3.0)
	if not _tile("beton", Rect2(x, 64, w, G - 64)):
		draw_rect(Rect2(x, 64, w, G - 64), Color("aba38c"))
	# kolon ön yüzü duvardan açık: öne çıktığı belli olsun
	draw_rect(Rect2(x, 64, w, G - 64), Color(1, 0.97, 0.9, 0.18))
	draw_rect(Rect2(x + w - 16, 64, 16, G - 64), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(x, 64, 3, G - 64), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(x - 8, 64, w + 16, 14), Color("8e8774"))
	draw_rect(Rect2(x - 8, 76, w + 16, 2), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(x - 6, G - 40, w + 12, 40), Color("7d776a"))
	draw_rect(Rect2(x - 6, G - 40, w + 12, 2), Color(1, 1, 1, 0.15))


## İki kolon arasında sarkan kablo (parabol).
func _metro_cable(x0: float, x1: float, y: float, sag: float) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		pts.append(Vector2(lerpf(x0, x1, t), y + sag * 4.0 * t * (1.0 - t)))
	draw_polyline(pts, Color("1c1d20"), 5.0)
	draw_polyline(pts, Color("3a3c40"), 1.5)


func _metro_grille(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(120, 70)), Color("2b2e33"))
	draw_rect(Rect2(p + Vector2(6, 6), Vector2(108, 58)), Color("16171a"))
	for i in 9:
		draw_rect(Rect2(p + Vector2(10, 10 + i * 6), Vector2(100, 3)), Color("4a4d54"))


func _metro_fans(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(150, 72)), Color("2b2e33"))
	draw_rect(Rect2(p + Vector2(4, 4), Vector2(142, 64)), Color("3f4248"))
	for i in 2:
		var c := p + Vector2(40 + i * 70, 36)
		Art.circle(self, c, 28, Color("16171a"))
		for a in 4:
			var ang := a * PI * 0.5 + 0.4
			draw_line(c, c + Vector2(cos(ang), sin(ang)) * 24.0, Color("55585e"), 6.0)
		Art.circle(self, c, 5, Color("6a6d73"))


## Tavandan inen, dirsekle dönüp sağdaki kolona kadar giden boru.
func _metro_pipe(x1: float, mid: float) -> void:
	var col := Color("55595f")
	var hi := Color("7c8087")
	draw_rect(Rect2(mid - 8, 64, 16, 120), col)
	draw_rect(Rect2(mid - 8, 64, 4, 120), hi)
	Art.rrect(self, Rect2(mid - 12, 170, 28, 28), 8, col)
	draw_rect(Rect2(mid, 176, x1 - mid, 16), col)
	draw_rect(Rect2(mid, 176, x1 - mid, 4), hi)
	for cx in [mid + 60.0, mid + 160.0]:
		if cx < x1:
			draw_rect(Rect2(cx, 172, 8, 24), Color("3a3d43"))


## Uyarı üçgeni levhası ve kablolu elektrik panosu (p: alt duvarın üst kenarı).
func _metro_panel(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(0, -60), Vector2(54, 50)), Color("2b2e33"))
	draw_rect(Rect2(p + Vector2(4, -56), Vector2(46, 42)), Color("7c8087"))
	Art.poly(self, [p + Vector2(27, -52), p + Vector2(46, -20), p + Vector2(8, -20)], Color("f2c230"))
	draw_rect(Rect2(p + Vector2(25, -44), Vector2(4, 14)), Art.INK)
	draw_rect(Rect2(p + Vector2(25, -27), Vector2(4, 4)), Art.INK)
	draw_line(p + Vector2(110, -230), p + Vector2(110, 0), Color("1c1d20"), 4.0)
	draw_line(p + Vector2(120, -230), p + Vector2(120, 0), Color("1c1d20"), 4.0)
	draw_rect(Rect2(p + Vector2(80, 0), Vector2(76, 74)), Color("2b2e33"))
	draw_rect(Rect2(p + Vector2(84, 4), Vector2(68, 66)), Color("6f747b"))
	draw_rect(Rect2(p + Vector2(84, 4), Vector2(68, 3)), Color("8d9299"))
	for i in 3:
		Art.circle(self, p + Vector2(98 + i * 20, 18), 4, Color("7bd35a"))
	Art.poly(self, [p + Vector2(118, 34), p + Vector2(132, 58), p + Vector2(104, 58)], Color("f2c230"))
	draw_rect(Rect2(p + Vector2(116, 42), Vector2(4, 10)), Art.INK)


## Duvara asılı floresan lamba.
func _metro_tube(p: Vector2) -> void:
	Art.circle(self, p + Vector2(70, 8), 70, Color(1, 1, 0.92, 0.05))
	draw_rect(Rect2(p, Vector2(140, 12)), Color("3a3d43"))
	draw_rect(Rect2(p + Vector2(6, 8), Vector2(128, 6)), Color("fffdf0"))


func _metro_ad(p: Vector2, n: int) -> void:
	draw_rect(Rect2(p.x - 80, p.y - 10, 160, 200), Color("2e3240"))
	draw_rect(Rect2(p.x - 72, p.y - 2, 144, 184), [Color("ffd166"), Color("bfe6ff"), Color("f9c5d1")][n])
	match n:
		0:
			Art.text(self, p + Vector2(-72, 40), "HAYAT", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 66), "SİGORTASI", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 100), "Sana özel", 20, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144)
			Art.text(self, p + Vector2(-72, 126), "%300 zam!", 20, Color("c0392b"), HORIZONTAL_ALIGNMENT_CENTER, 144, true)
		1:
			Art.text(self, p + Vector2(-72, 40), "KASK AL", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.circle(self, p + Vector2(0, 110), 34, Color("e0564a"))
			draw_rect(Rect2(p.x - 38, p.y + 108, 76, 10), Color("bfe6ff"))
			Art.text(self, p + Vector2(-72, 170), "Bugün lazım olur.", 17, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144)
		2:
			Art.heart(self, p + Vector2(0, 70), 30, Color("e2445c"))
			Art.text(self, p + Vector2(-72, 140), "Çiçek götür,", 20, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)
			Art.text(self, p + Vector2(-72, 166), "kalbini kazan!", 20, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 144, true)


# ------------------------------------------------------------ köprü

## Köprü: uzak panoramanın alt kenarı ve ön suyun başladığı y. Korkuluğun üst demiri (G - 68)
## hizasında: panoramadaki yamaç/ev kesiği demirin arkasında kalır.
const BRIDGE_SEA_Y := 534.0


func _bridge() -> void:
	# Boğaz suyu: uzak panoramadaki (kopru_panorama.png) deniz rengi, üstüne uzak katmanın
	# sisi aynı oranda uygulanır; yoksa ek yerinde iki farklı deniz görünür
	var sea := Color("5b9698")
	draw_polygon(PackedVector2Array([Vector2(X0, BRIDGE_SEA_Y - 4), Vector2(X1, BRIDGE_SEA_Y - 4), Vector2(X1, G), Vector2(X0, G)]),
		PackedColorArray([_hazed(sea, BRIDGE_SEA_Y), _hazed(sea, BRIDGE_SEA_Y), _hazed(sea, G), _hazed(sea, G)]))
	# Su dalgaları ve gün batımı altın parıltıları (yalnız korkuluğun arkasındaki şeritte)
	for r in 3:
		var wy := BRIDGE_SEA_Y + 6.0 + r * 20.0
		var wx := X0 + (r % 2) * 30.0
		while wx < X1:
			var ww := rng.randf_range(24, 60)
			draw_rect(Rect2(wx, wy, ww, 3), Color(_hazed(Color("86b8b6"), wy), 0.6))
			if rng.randf() < 0.4:
				draw_rect(Rect2(wx + 4, wy + 1, ww - 8, 2), Color("fed494", 0.45))
			wx += ww + rng.randf_range(30, 70)

	# Köprü ayakları (korkuluk taş sütunları)
	var px := X0 + 240.0
	while px < X1:
		Art.nine(self, "pier", Rect2(px - 14, G - 68, 28, 68), 4)
		px += 520.0

	# Köprü korkuluğu (Galata köprüsü demir korkulukları)
	if not Art.nine(self, "kopru_korkuluk", Rect2(X0, G - 68, X1 - X0, 68), 4):
		_fill(G - 68, G - 60, Color("3d4b58"))
		_fill(G - 34, G - 30, Color("3d4b58"))

	# Korkuluğa dayalı yaşlı balıkçı (once_sonra_kopru.png hedefindeki balıkçı)
	var bx := 340.0
	while bx < length + 200.0:
		if _free_at(bx - 20.0, 40.0):
			_ai("kopru_balikci_adam", Vector2(bx, G - 4))
		bx += rng.randf_range(440, 640)

	# Korkulukta açmış çiçek saksıları (once_sonra_kopru.png hedefindeki saksılar)
	var fx := 260.0
	while fx < length + 200.0:
		if _free_at(fx - 20.0, 40.0):
			_ai("kopru_cicek", Vector2(fx, G - 4))
		fx += rng.randf_range(480, 720)

	# Korkuluk üzerinde dinlenen martılar
	var mx := 420.0
	while mx < length + 300.0:
		if _free_at(mx - 20.0, 40.0):
			_ai("kopru_marti", Vector2(mx, G - 68))
		mx += rng.randf_range(380, 560)

	# Köprü sokak lambaları
	var lx := 300.0
	while lx < length + 400.0:
		_lamp(lx, true)
		lx += 620.0

	# Kaldırım bordürü / beton kenar
	draw_rect(Rect2(X0, G - 6, X1 - X0, 6), Color("7a6d63"))
	draw_rect(Rect2(X0, G - 6, X1 - X0, 2), Color("9e8e82"))
	draw_rect(Rect2(X0, G - 1, X1 - X0, 1), Color("2e2723"))

	# Asfalt yol yüzeyi
	if not _tile("asfalt", Rect2(X0, G, X1 - X0, 160)):
		_fill(G, 760, Color("4a4c54"))

	# Şerit çizgileri
	var rx := X0
	while rx < X1:
		draw_rect(Rect2(rx, G + 54, 48, 5), Color(1, 1, 1, 0.75))
		rx += 110.0


func _far_bridge() -> void:
	# Tarihi yarımada panoraması (once_sonra_kopru.png hedefi birebir)
	var t := Art.tex("kopru_panorama")
	if t:
		var pw := t.get_width() * Art.PIX
		var x := floorf(X0 / pw) * pw
		while x < X1 + pw:
			Art.sprite(self, t, Vector2(x + pw * 0.5, BRIDGE_SEA_Y))
			x += pw
	else:
		_fill(430, 480, Color("1e3d54"))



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
				var bt := Art.tex(BUILDINGS[rng.randi() % BUILDINGS.size()])
				if bt:
					# AI binası: akşam koyulaşır
					var bsz := Art.sprite(self, bt, Vector2(x + bt.get_width() * Art.PIX * 0.5, 476), Color("8a7fb0") if evening else Color.WHITE)
					x += bsz.x + rng.randf_range(-6, 20)
					continue
				_building(Rect2(x, 470 - h, w, h), col, evening)
				x += w + rng.randf_range(4, 30)
		"park":
			_fill(340, G, Color("6e9e5b"))
			# 1. Uzak tepe katmanı
			var pts1 := PackedVector2Array([Vector2(X0, G)])
			var hx := X0
			while hx <= X1 + 100.0:
				var hy := 370.0 + sin(hx * 0.003) * 35.0 + cos(hx * 0.007) * 20.0
				pts1.append(Vector2(hx, hy))
				hx += 50.0
			pts1.append(Vector2(X1, G))
			draw_polygon(pts1, PackedColorArray([Color("7ea86d")]))

			# 2. Şehir binaları silueti (tepelerin arasından yükselen)
			var bx := X0 + 60.0
			while bx < X1:
				var bw := rng.randf_range(40, 90)
				var bh := rng.randf_range(60, 130)
				draw_rect(Rect2(bx, 380 - bh, bw, bh), Color("8cb2c4", 0.4))
				var wy := 380 - bh + 8
				while wy < 370:
					for wi in int(bw / 16.0):
						draw_rect(Rect2(bx + 4 + wi * 14, wy, 6, 6), Color(1, 1, 1, 0.25))
					wy += 16
				bx += bw + rng.randf_range(20, 80)

			# 3. Yakın tepe katmanı
			var pts2 := PackedVector2Array([Vector2(X0, G)])
			hx = X0
			while hx <= X1 + 100.0:
				var hy2 := 410.0 + sin(hx * 0.004 + 1.2) * 28.0 + cos(hx * 0.009) * 15.0
				pts2.append(Vector2(hx, hy2))
				hx += 50.0
			pts2.append(Vector2(X1, G))
			draw_polygon(pts2, PackedColorArray([Color("669654")]))

			# Tepeler üzerinde minik uzak ağaç kümeleri
			hx = X0 + 40.0
			while hx < X1:
				var th := rng.randf_range(18, 32)
				var ty := 405.0 + sin(hx * 0.004 + 1.2) * 28.0 + cos(hx * 0.009) * 15.0
				draw_rect(Rect2(hx - 2, ty - 6, 4, 8), Color("4a331c"))
				draw_rect(Rect2(hx - th * 0.5, ty - th - 4, th, th), Color("46733a"))
				hx += rng.randf_range(80, 200)

