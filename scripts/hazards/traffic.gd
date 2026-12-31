extends Hazard
## Yaya geçidi. Kırmızıda araçlar ekrandan sana doğru geçer.
## Yeşil yanınca arkadan bir motokurye gelir: zıpla.

const R0 := 70.0
const R1 := 400.0
const CARS := ["h_araba_kirmizi", "h_araba_taksi", "h_araba_mavi"]

var light := 0
var lt := 0.0
var dur := 3.0
var cars: Array = []
var car_t := 0.0
var courier := {}
var courier_done := false
var front: Node2D


func configure(k: String) -> void:
	kind = k
	seg_w = 580.0


func setup() -> void:
	dur = randf_range(2.6, 4.0)
	front = Node2D.new()
	front.z_index = 10
	front.z_as_relative = false
	add_child(front)
	front.draw.connect(_draw_front)


func _process(delta: float) -> void:
	t += delta
	lt += delta
	var p := px()
	var near := p > -1000.0 and p < R1 + 600.0
	if light == 0:
		car_t -= delta
		if car_t <= 0.0 and near:
			car_t = randf_range(0.8, 1.3)
			cars.append({"x": randf_range(R0 + 50.0, R1 - 50.0), "y": -130.0, "k": "kamyon" if randf() < 0.4 else "araba",
				"col": [Color("e0453a"), Color("3a86c8"), Color("f2d13a"), Color("5fae4f"), Color("f5f5f0")][randi() % 5], "look": randi(), "hit": false})
		if lt > dur:
			light = 1
			lt = 0.0
			courier_done = false
			Sfx.play("ding", -4.0)
	else:
		if not courier_done and lt > 0.9 and p > -700.0 and p < R1 + 40.0:
			courier_done = true
			courier = {"x": p - 820.0, "hit": false}
			warn(-1)
			Sfx.play("vroom")
		if lt > 4.6:
			light = 0
			lt = 0.0
			dur = randf_range(2.6, 4.0)
	for c in cars:
		var y: float = c["y"]
		var s := _scale(y)
		c["y"] = y + (160.0 + 700.0 * s) * delta
		if not c["hit"] and player.alive and absf(float(c["y"])) < 26.0:
			var hw := (70.0 if c["k"] == "kamyon" else 52.0) * s
			var pr := prect()
			if pr.end.x > float(c["x"]) - hw and pr.position.x < float(c["x"]) + hw and (c["k"] == "kamyon" or pr.end.y > -100.0):
				c["hit"] = true
				hit("kirmizi", "launch", {"v": Vector2(randf_range(-300, 300), -1300.0), "spin": 12.0})
	cars = cars.filter(func(c): return float(c["y"]) < 260.0)
	if not courier.is_empty():
		if courier.get("fall", false):
			courier["vy"] = float(courier["vy"]) + 1900.0 * delta
			courier["y"] = float(courier["y"]) + float(courier["vy"]) * delta
			courier["x"] = float(courier["x"]) + 300.0 * delta
		else:
			courier["x"] = float(courier["x"]) + 980.0 * delta
			if over_pit(float(courier["x"]), 30.0):
				courier["fall"] = true
				courier["hit"] = true
				courier["vy"] = -200.0
				courier["y"] = 0.0
				pit_fall_fx(float(courier["x"]), "Siparişiniz... düştü!")
		if float(courier.get("y", 0.0)) > 420.0:
			courier = {}
		elif not courier["hit"] and player.alive:
			graze(Rect2(float(courier["x"]) - 48, -68, 96, 68))
			if Rect2(float(courier["x"]) - 48, -68, 96, 68).intersects(prect()):
				courier["hit"] = true
				hit("kurye", "launch", {"v": Vector2(900, -700), "spin": 10.0})
		if not courier.is_empty() and float(courier["x"]) > p + 1200.0:
			courier = {}
	queue_redraw()
	front.queue_redraw()


func _scale(y: float) -> float:
	return clampf(0.35 + (y + 130.0) / 130.0 * 0.65, 0.35, 1.8)


func _draw() -> void:
	draw_rect(Rect2(R0, -130, R1 - R0, 130), Color("45424f"))
	var y := -120.0
	while y < 0.0:
		draw_rect(Rect2(R0 + 20, y, R1 - R0 - 40, 10), Color(1, 1, 1, 0.75))
		y += 22.0
	draw_rect(Rect2(R0, 0, R1 - R0, 130), Color("45424f"))
	var yy := 8.0
	while yy < 120.0:
		draw_rect(Rect2(R0 + 20, yy, R1 - R0 - 40, 12), Color(1, 1, 1, 0.8))
		yy += 26.0
	var lx := R0 - 36.0
	draw_rect(Rect2(lx - 4, -270, 8, 270), Color("3c3f4a"))
	Art.rrect(self, Rect2(lx - 22, -330, 44, 80), 8, Color("2b2233"))
	var red_on := light == 0
	Art.circle(self, Vector2(lx, -308), 14, Color("ff4040") if red_on else Color("5a2020"))
	Art.circle(self, Vector2(lx, -272), 14, Color("40e070") if not red_on else Color("1e4a2c"))
	if red_on:
		Art.circle(self, Vector2(lx, -312), 4, Color(0.25, 0, 0))
		draw_line(Vector2(lx, -308), Vector2(lx, -298), Color(0.25, 0, 0), 4.0)
	else:
		Art.circle(self, Vector2(lx + 1, -280), 3.5, Color(0, 0.25, 0.1))
		draw_line(Vector2(lx, -277), Vector2(lx - 4, -264), Color(0, 0.25, 0.1), 3.0)
		draw_line(Vector2(lx, -272), Vector2(lx + 6, -266), Color(0, 0.25, 0.1), 3.0)
	if light == 1:
		Art.text(self, Vector2(lx - 40, -342), "%d" % ceili(4.6 - lt), 20, Color("40e070"), HORIZONTAL_ALIGNMENT_CENTER, 80, true, 4)
	for c in cars:
		if float(c["y"]) < 0.0:
			_draw_car(c)
	if not courier.is_empty():
		_draw_courier(float(courier["x"]), float(courier.get("y", 0.0)))


func _draw_front() -> void:
	for c in cars:
		if float(c["y"]) >= 0.0:
			_draw_car_on(front, c)


func _draw_car(c: Dictionary) -> void:
	_draw_car_on(self, c)


func _draw_car_on(ci: CanvasItem, c: Dictionary) -> void:
	var y: float = c["y"]
	var s := _scale(y)
	var x: float = c["x"]
	var col: Color = c["col"]
	var truck: bool = c["k"] == "kamyon"
	var img: String = "h_kamyon" if truck else CARS[int(c.get("look", 0)) % CARS.size()]
	if Art.actor(ci, img, Vector2(x, y + 4.0 * s), 1.0, 0.0, Vector2(s, s)):
		return
	var w := 140.0 * s
	var h := (130.0 if truck else 80.0) * s
	Art.rrect(ci, Rect2(x - w * 0.5, y - h, w, h), 12.0 * s, col if not truck else Color("e8e3d9"))
	Art.rrect(ci, Rect2(x - w * 0.4, y - h + 8.0 * s, w * 0.8, h * 0.4), 8.0 * s, Color("233a55"))
	Art.circle(ci, Vector2(x - w * 0.34, y - h * 0.25), 10.0 * s, Color("fff2a8"))
	Art.circle(ci, Vector2(x + w * 0.34, y - h * 0.25), 10.0 * s, Color("fff2a8"))
	ci.draw_rect(Rect2(x - w * 0.2, y - h * 0.2, w * 0.4, 8.0 * s), Color("8a8f99"))
	ci.draw_rect(Rect2(x - w * 0.45, y - 6.0 * s, 20.0 * s, 10.0 * s), Art.INK)
	ci.draw_rect(Rect2(x + w * 0.45 - 20.0 * s, y - 6.0 * s, 20.0 * s, 10.0 * s), Art.INK)


func _draw_courier(x: float, y: float = 0.0) -> void:
	if Art.actor(self, "h_kurye", Vector2(x, y - absf(sin(t * 16.0)) * 3.0)):
		for i in 3:
			draw_line(Vector2(x - 70 - i * 14, -30 - i * 10 + y), Vector2(x - 100 - i * 14, -30 - i * 10 + y), Color(1, 1, 1, 0.6), 2.0)
		return
	for wx in [-32.0, 32.0]:
		Art.circle(self, Vector2(x + wx, -16 + y), 16, Art.INK)
		Art.circle(self, Vector2(x + wx, -16 + y), 7, Color("8a8f99"))
	Art.rrect(self, Rect2(x - 36, -44 + y, 72, 22), 8, Color("e0453a"))
	Art.rrect(self, Rect2(x - 52, -84 + y, 40, 36), 6, Color("f2a33a"))
	Art.text(self, Vector2(x - 52, -60 + y), "YEMEK", 10, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 40, true)
	Art.xform(self, Vector2(x, -70 + y), 0.0, Vector2(0.7, 0.7))
	Art.person(self, {"facing": 1.0, "hair_style": "cap", "hair": Color("e0453a"), "shirt": Color("f2a33a"), "pants": Color("3c3f4a"), "pose": "give"})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 3:
		draw_line(Vector2(x - 60 - i * 14, -30 - i * 10 + y), Vector2(x - 90 - i * 14, -30 - i * 10 + y), Color(1, 1, 1, 0.6), 2.0)
