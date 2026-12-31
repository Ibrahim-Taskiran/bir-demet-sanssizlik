class_name MetroTrain
extends Node2D
## Metro: arka plandaki boş raylardan arada bir geçen zararsız tren.
## Yakında bir ekspres tehlikesi varsa yeni tren göndermez (raylar ona kalsın).

const CARS := 6
const CAR_W := 320.0
const LENGTH := CARS * CAR_W

var stage: Stage
var x := 0.0  # trenin sol ucu (dünya)
var v := 0.0
var wait := 3.0


func _process(delta: float) -> void:
	if v == 0.0:
		wait -= delta
		if wait <= 0.0 and not _express_near():
			_start()
		return
	x += v * delta
	var cx := stage.cam.position.x
	if (v > 0.0 and x > cx + 900.0) or (v < 0.0 and x + LENGTH < cx - 900.0):
		v = 0.0
		wait = randf_range(9.0, 16.0)
	queue_redraw()


func _start() -> void:
	var cx := stage.cam.position.x
	var dir := 1.0 if randf() < 0.5 else -1.0
	v = dir * randf_range(520.0, 700.0)
	x = cx - 900.0 - LENGTH if dir > 0.0 else cx + 900.0
	Sfx.play("rumble", -12.0, 0.8)


func _express_near() -> bool:
	var cx := stage.cam.position.x
	for h in stage.hazards:
		if h.kind == "ekspres" and h.st < 3 and absf(h.position.x - cx) < 3200.0:
			return true
	return false


## Geçen trenin vagon pencereleri ve farı perona ışık düşürür.
func lights(l: Isik) -> void:
	if v == 0.0:
		return
	for i in CARS:
		l.spot(Vector2(x + CAR_W * (i + 0.5), Stage.GROUND - 80.0), 210.0, Color("ffe9b0"), 0.6)
	l.spot(Vector2(x + LENGTH + 40.0 if v > 0.0 else x - 40.0, Stage.GROUND - 40.0), 260.0, Color("fff2c0"), 0.9)


func _draw() -> void:
	if v != 0.0:
		draw_train(self, x, Stage.GROUND, signf(v), 0.0)


## Treni sol ucu left, tabanı ground olacak şekilde çizer. glow: ön farların parlaklığı (0-1).
static func draw_train(ci: CanvasItem, left: float, ground: float, dir: float, glow: float) -> void:
	var t := Art.tex("metro_vagon")
	for i in CARS:
		var cx := left + CAR_W * (i + 0.5)
		if t:
			Art.sprite(ci, t, Vector2(cx, ground), Color.WHITE, dir < 0.0)
		else:
			ci.draw_rect(Rect2(cx - CAR_W * 0.5 + 4, ground - 144, CAR_W - 8, 144), Color("c9ced6"))
	# ön uç: far ve ışık huzmesi
	var front := left + LENGTH if dir > 0.0 else left
	var fy := ground - 40.0
	if glow > 0.0:
		var reach := 260.0 * dir
		Art.poly(ci, [Vector2(front, fy - 10), Vector2(front + reach, fy - 60), Vector2(front + reach, fy + 30), Vector2(front, fy + 10)],
			Color(1.0, 0.97, 0.75, 0.35 * glow))
	Art.circle(ci, Vector2(front - 10.0 * dir, fy), 7, Color("fff6c0"))
