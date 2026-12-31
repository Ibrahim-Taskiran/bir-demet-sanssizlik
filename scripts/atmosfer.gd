class_name Atmosfer
extends Node2D
## Havadaki parçacıklar (toz, yaprak, polen, kor) ve oyuncunun önünden hızla geçen koyu ön plan
## siluetleri. Derinlik hissini bunlar verir; çarpışmaları yoktur.

const G := 600.0
## Ön plan kamerdan bu kadar hızlı kayar
const PARALLAX := 1.45
## tema -> [adet, renkler, boyut, hız, salınım, parlama]
const AIR := {
	"yatak": [34, ["ffe9b8", "fff6dc"], 2.0, Vector2(-5, 4), 9.0, 0.5],
	"apartman": [22, ["ffe2a8"], 2.0, Vector2(4, 5), 8.0, 0.35],
	"sokak": [16, ["d98a3a", "c65f3a", "8fae4a"], 5.0, Vector2(-52, 34), 26.0, 0.0],
	"magaza": [18, ["fff0fa", "ffd6ec"], 2.0, Vector2(3, 6), 6.0, 0.7],
	"pazar": [20, ["ffd166", "e2445c", "8fcf6a"], 4.0, Vector2(-40, 26), 20.0, 0.0],
	"park": [44, ["fdf6b8", "fffbe6", "ffd9ec"], 3.0, Vector2(-16, -6), 22.0, 0.75],
	"kuyumcu": [30, ["ffe08a", "fff6d0", "bfe8ff"], 2.0, Vector2(0, 5), 6.0, 1.0],
	"metro": [26, ["cfd8e6"], 2.0, Vector2(-30, 3), 8.0, 0.2],
	"cicekci": [34, ["ff9ec4", "ffc9dd", "fff3f7"], 5.0, Vector2(-14, 24), 24.0, 0.15],
	"kopru": [30, ["ffe6b0", "fff7e0"], 2.0, Vector2(-34, -4), 14.0, 0.8],
	"son": [46, ["ff5f7e", "ff9ab0", "ffc46b"], 5.0, Vector2(-38, 26), 30.0, 0.5],
}

var stage: Stage
var tt := 0.0
var air: Array = []
var spec: Array = []
var front: Node2D
var front_col := Color(0.07, 0.04, 0.12)


func setup(s: Stage) -> void:
	stage = s
	spec = AIR.get(s.theme_id, [])
	if not spec.is_empty():
		for i in int(spec[0]):
			air.append({"p": Vector2(randf() * 1400.0, randf() * 760.0), "ph": randf() * TAU, "k": randf_range(0.5, 1.3),
				"c": Color(str(spec[1][i % spec[1].size()]))})
	front_col = (Gun.palette(s.theme_id)["shadow"] as Color).lerp(Color("4a3a68"), 0.15)
	front = Node2D.new()
	front.z_index = 30
	front.z_as_relative = false
	s.add_child(front)
	front.draw.connect(_draw_front)
	s.isik.sources.append(_light)


func _process(delta: float) -> void:
	tt += delta
	for a in air:
		var k: float = a["k"]
		a["p"] = (a["p"] as Vector2) + ((spec[3] as Vector2) * k + Vector2(sin(tt * 1.1 + a["ph"]), cos(tt * 0.8 + a["ph"]) * 0.6) * float(spec[4]) * k) * delta
	front.position.x = stage.cam.position.x * (1.0 - PARALLAX)
	queue_redraw()


## Parçacıklar dünyada durur ama ekranın çevresinde sarılır: kamera nereye giderse dolu görünür.
func _screen(a: Dictionary) -> Vector2:
	var c := stage.cam.position - Vector2(700, 380)
	var p: Vector2 = a["p"]
	return c + Vector2(fposmod(p.x - c.x, 1400.0), fposmod(p.y - c.y, 760.0))


func _light(l: Isik) -> void:
	if spec.is_empty() or float(spec[5]) <= 0.0:
		return
	for i in air.size():
		if i % 3 == 0:
			var a: Dictionary = air[i]
			l.spot(_screen(a), 34.0, a["c"], 0.32 * float(spec[5]) * (0.5 + 0.5 * sin(tt * 2.0 + a["ph"])))


func _draw() -> void:
	if spec.is_empty():
		return
	var s: float = spec[2]
	var glow: float = spec[5]
	for a in air:
		var p := (_screen(a) / 2.0).round() * 2.0
		var c: Color = a["c"]
		var tw := 0.5 + 0.5 * sin(tt * 2.0 + float(a["ph"]) * 3.0)
		if s >= 4.0:
			# yaprak / taç yaprağı: dönerken incelir
			var w := s * (0.4 + absf(sin(tt * 1.8 + float(a["ph"])))) * float(a["k"])
			draw_rect(Rect2(p, Vector2(maxf(2.0, w), maxf(2.0, s * 0.7))), Color(c, 0.9))
			draw_rect(Rect2(p, Vector2(maxf(2.0, w * 0.5), 2.0)), Color(c.lightened(0.35), 0.9))
		else:
			draw_rect(Rect2(p, Vector2(s, s)), Color(c, (0.25 + 0.65 * tw) * maxf(0.5, glow)))


# ------------------------------------------------------------ ön plan siluetleri

func _draw_front() -> void:
	var th := stage.theme_id
	if th == "apartman":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(th + "front")
	var end := stage.length * PARALLAX + 800.0
	var x := 260.0
	while x < end:
		match th:
			"yatak":
				_books(Vector2(x, 726), rng)
			"sokak", "son":
				_pot(Vector2(x, 728), rng)
				_branch(Vector2(x + 420.0, -8), rng)
			"pazar":
				_crate(Vector2(x, 728), rng)
			"park":
				_grass(Vector2(x, 726), rng, 9)
				_grass(Vector2(x + 210.0, 730), rng, 6)
				_branch(Vector2(x + 380.0, -8), rng)
			"cicekci":
				_leaves(Vector2(x, 734), rng)
			"magaza":
				_rail(Vector2(x, 726), rng)
			"kuyumcu":
				_rope(Vector2(x, 728))
			"metro":
				_pillar(x)
			"kopru":
				_bucket(Vector2(x, 728), rng)
		x += rng.randf_range(620.0, 980.0) if th != "kuyumcu" else 720.0


func _c(k: float = 0.0) -> Color:
	return front_col.lightened(k)


func _pot(p: Vector2, r: RandomNumberGenerator) -> void:
	front.draw_polygon(PackedVector2Array([p + Vector2(-30, -44), p + Vector2(30, -44), p + Vector2(22, 0), p + Vector2(-22, 0)]), PackedColorArray([_c()]))
	front.draw_rect(Rect2(p + Vector2(-34, -50), Vector2(68, 10)), _c(0.05))
	for i in 9:
		var a := -PI * 0.5 + (i - 4) * 0.27
		var tip := p + Vector2(0, -48) + Vector2(cos(a), sin(a)) * r.randf_range(26, 46)
		front.draw_line(p + Vector2(0, -48), tip, _c(), 5.0)
		front.draw_circle(tip, r.randf_range(7, 11), _c(0.02))
		if i % 3 == 0:
			front.draw_circle(tip + Vector2(0, -3), 5.0, Color("5a1f3c"))


func _branch(p: Vector2, r: RandomNumberGenerator) -> void:
	var tip := p + Vector2(r.randf_range(150, 230), r.randf_range(26, 48))
	front.draw_line(p, tip, _c(), 7.0)
	for i in 15:
		var k := i / 14.0
		var q := p.lerp(tip, k) + Vector2(r.randf_range(-12, 12), r.randf_range(-6, 26) * (0.4 + k))
		front.draw_set_transform(q, r.randf_range(-0.9, 1.2), Vector2.ONE)
		front.draw_rect(Rect2(-12, -5, 24, 10), _c(0.03 if i % 2 == 0 else 0.0))
		front.draw_rect(Rect2(-8, -7, 16, 14), _c(0.03 if i % 2 == 0 else 0.0))
	front.draw_set_transform(Vector2.ZERO)


func _grass(p: Vector2, r: RandomNumberGenerator, n: int) -> void:
	for i in n * 3:
		var bx := p.x + r.randf_range(-120, 120)
		var h := r.randf_range(24, 66)
		var lean := r.randf_range(-16, 16)
		front.draw_polygon(PackedVector2Array([Vector2(bx - 4, p.y), Vector2(bx + 4, p.y), Vector2(bx + lean, p.y - h)]), PackedColorArray([_c()]))
		if i % 5 == 0:
			front.draw_rect(Rect2(bx + lean - 5, p.y - h - 5, 10, 10), Color("5c2446"))
			front.draw_rect(Rect2(bx + lean - 2, p.y - h - 2, 4, 4), Color("a8783a"))


func _leaves(p: Vector2, r: RandomNumberGenerator) -> void:
	for i in 9:
		var a := -PI * 0.5 + (i - 4) * 0.33
		var l := r.randf_range(60, 104)
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x) * 12.0
		front.draw_polygon(PackedVector2Array([p, p + d * l * 0.5 + n, p + d * l, p + d * l * 0.5 - n]), PackedColorArray([_c(0.04 if i % 2 == 0 else 0.0)]))


func _crate(p: Vector2, r: RandomNumberGenerator) -> void:
	front.draw_rect(Rect2(p + Vector2(-64, -40), Vector2(128, 44)), _c())
	front.draw_rect(Rect2(p + Vector2(-64, -26), Vector2(128, 4)), _c(0.07))
	for i in 7:
		front.draw_circle(p + Vector2(-50 + i * 17, -42 - r.randf_range(0, 7)), 11.0, [Color("4a1420"), Color("4a2a12"), Color("213a1a")][i % 3])


func _rail(p: Vector2, r: RandomNumberGenerator) -> void:
	front.draw_line(p + Vector2(-110, -58), p + Vector2(110, -58), _c(0.06), 5.0)
	for i in 9:
		var w := r.randf_range(9, 13)
		front.draw_polygon(PackedVector2Array([p + Vector2(-96 + i * 24 - 4, -58), p + Vector2(-96 + i * 24 + 4, -58), p + Vector2(-96 + i * 24 + w, 0), p + Vector2(-96 + i * 24 - w, 0)]),
			PackedColorArray([[Color("3a1530"), Color("1b2144"), Color("33203a")][i % 3]]))


func _rope(p: Vector2) -> void:
	for sx in [-150.0, 150.0]:
		front.draw_rect(Rect2(p.x + sx - 4, p.y - 74, 8, 78), Color("4a3614"))
		front.draw_circle(Vector2(p.x + sx, p.y - 78), 8.0, Color("7a5a22"))
	var prev := p + Vector2(-150, -66)
	for i in range(1, 13):
		var k := i / 12.0
		var q := p + Vector2(-150 + 300 * k, -66 + sin(k * PI) * 34.0)
		front.draw_line(prev, q, Color("4a0f22"), 8.0)
		prev = q


func _pillar(x: float) -> void:
	front.draw_rect(Rect2(x - 13, -20, 26, 780), Color("14161c"))
	front.draw_rect(Rect2(x - 13, -20, 4, 780), Color("333a48"))
	front.draw_rect(Rect2(x - 13, 250, 26, 10), Color("6a1a1a"))


func _bucket(p: Vector2, r: RandomNumberGenerator) -> void:
	front.draw_polygon(PackedVector2Array([p + Vector2(-24, -40), p + Vector2(24, -40), p + Vector2(18, 0), p + Vector2(-18, 0)]), PackedColorArray([_c()]))
	front.draw_arc(p + Vector2(0, -40), 22.0, PI, TAU, 12, _c(0.08), 3.0)
	var top := p + Vector2(r.randf_range(110, 150), -150)
	front.draw_line(p + Vector2(34, 0), top, _c(0.03), 5.0)
	front.draw_line(top, top + Vector2(12, 96), _c(0.1), 1.5)


func _books(p: Vector2, r: RandomNumberGenerator) -> void:
	for i in 3:
		var w := r.randf_range(70, 110)
		front.draw_rect(Rect2(p.x - w * 0.5 + i * 4, p.y - 14 * (i + 1), w, 13), [Color("2a1a3a"), Color("3a1a24"), Color("1a2a3a")][i])
	front.draw_rect(Rect2(p.x - 12, p.y - 66, 24, 24), _c(0.04))
	front.draw_arc(p + Vector2(14, -54), 7.0, -PI * 0.5, PI * 0.5, 8, _c(0.04), 4.0)
