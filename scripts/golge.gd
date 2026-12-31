class_name Golge
extends Node2D
## Zemine düşen uzun gölgeler: güneşin yönüne göre eğilir, güneş alçaldıkça uzar.
## Eşyalar ve ağaçlar için; oyuncununki player.gd içinde aynı eğimle çizilir.

const G := 600.0

var stage: Stage
## bg'nin eklediği sabit gölgeler: {x, w, h, soft}
var items: Array = []
## 1 birim yükseklik zeminde (x, y) kadar gölge yapar
var slope := Vector2(0.0, 0.1)
var strength := 0.25
var _t := 0.0


func add(x: float, w: float, h: float, round_top: bool = false) -> void:
	items.append({"x": x, "w": w, "h": h, "round": round_top})


func set_sun(sun: Vector2, amount: float) -> void:
	if stage.indoor:
		slope = Vector2(0.12, 0.16)
	else:
		# alçak güneş = uzun gölge; ekranın ortasına göre güneşin tersine düşer
		var low := clampf((sun.y - 60.0) / 270.0, 0.0, 1.0)
		slope = Vector2(clampf((640.0 - sun.x) / 520.0, -1.0, 1.0) * lerpf(0.35, 1.1, low), lerpf(0.16, 0.34, low))
	strength = amount


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		queue_redraw()


func _draw() -> void:
	if stage.floors.size() > 0:
		return
	for it in items:
		if it["round"]:
			_blob(it["x"], it["w"], it["h"])
		else:
			_box(it["x"], it["w"], it["h"])
	for b in stage.geo.blocks:
		var r: Rect2 = b["r"]
		if b["type"] == "solid" and absf(r.end.y - G) < 3.0:
			var h := r.size.y
			if str(b["skin"]).begins_with("pole:"):
				h = G - r.position.y + 70.0
			_box(r.position.x, r.size.x, h)
		elif r.end.y < G - 40.0 and not stage.is_over_pit(r.get_center().x):
			# havadaki platform: altında yumuşak leke
			var k := clampf(1.0 - (G - r.end.y) / 420.0, 0.15, 1.0)
			Art.ellipse(self, Vector2(r.get_center().x, G + 7.0), r.size.x * 0.46, 5.0, Color(0.05, 0.02, 0.12, strength * 0.6 * k))


func _box(x: float, w: float, h: float) -> void:
	var far := Vector2(slope.x * h, minf(slope.y * h, 116.0))
	var c := Color(0.05, 0.02, 0.12, strength)
	draw_polygon(PackedVector2Array([Vector2(x, G), Vector2(x + w, G), Vector2(x + w, G) + far, Vector2(x, G) + far]),
		PackedColorArray([c, c, Color(c, c.a * 0.25), Color(c, c.a * 0.25)]))


func _blob(x: float, w: float, h: float) -> void:
	var far := Vector2(slope.x * h * 0.8, minf(slope.y * h * 0.8, 92.0))
	var c := Color(0.05, 0.02, 0.12, strength)
	draw_polygon(PackedVector2Array([Vector2(x - 9, G), Vector2(x + 9, G), Vector2(x + 7, G) + far, Vector2(x - 7, G) + far]), PackedColorArray([c, c, c, c]))
	# yaprak öbeği: birkaç parçalı leke
	for i in 7:
		var a := i * 2.4
		Art.ellipse(self, Vector2(x, G + 2.0) + far + Vector2(cos(a) * w * 0.3, sin(a) * 9.0), w * 0.26, 9.0, Color(c, c.a * 0.45), 12)
