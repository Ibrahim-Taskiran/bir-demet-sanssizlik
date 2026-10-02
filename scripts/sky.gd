extends Control
## Ekrana sabit gökyüzü: degrade, güneş, süzülen bulutlar.

var theme_id := ""
var tt := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	tt += delta
	queue_redraw()


func _draw() -> void:
	var top := Color("7ec8f2")
	var bot := Color("e6f6ff")
	var sun := Vector2(1040, 120)
	var sun_col := Color("fff2a8")
	if theme_id == "park":
		top = Color("8fd3f5")
		bot = Color("f0fbff")
		sun = Vector2(220, 110)
	elif theme_id == "kopru":
		top = Color("6fa8dc")
		bot = Color("ffd9a0")
		sun = Vector2(1080, 250)
		sun_col = Color("ffc070")
	elif theme_id == "son":
		top = Color("4b3f7a")
		bot = Color("ffc07a")
		sun = Vector2(900, 420)
		sun_col = Color("ff9a5a")
	var mid := top.lerp(bot, 0.55)
	if theme_id == "son":
		mid = Color("f07a6a")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 300), Vector2(0, 300)]), PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, 300), Vector2(1280, 300), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([mid, mid, bot, bot]))
	# güneş: yumuşak hale ve dönen ışınlar
	for i in 4:
		Art.circle(self, sun, 160.0 - i * 26.0, Color(sun_col, 0.05 + i * 0.03))
	for i in 12:
		var a := tt * 0.05 + i * TAU / 12.0
		Art.poly(self, [sun + Vector2(cos(a - 0.06), sin(a - 0.06)) * 70.0, sun + Vector2(cos(a + 0.06), sin(a + 0.06)) * 70.0, sun + Vector2(cos(a), sin(a)) * 210.0], Color(sun_col, 0.07))
	Art.circle(self, sun, 48, sun_col)
	for i in 5:
		var x := fmod(i * 330.0 + tt * (8.0 + i * 3.0), 1600.0) - 160.0
		var y := 70.0 + (i % 3) * 55.0
		var c := Color(1, 1, 1, 0.85) if theme_id != "son" else Color(1, 0.8, 0.75, 0.6)
		Art.ellipse(self, Vector2(x, y), 60, 18, c)
		Art.circle(self, Vector2(x - 18, y - 10), 22, c)
		Art.circle(self, Vector2(x + 16, y - 14), 26, c)
