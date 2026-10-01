extends Node2D
## Final: çiçeği verir, sarılırlar. Zaman çizelgesiyle oynatılır.

const GROUND := 560.0

var tt := 0.0
var hearts: Array = []
var gave := false
var hugged := false
var ui: Control
var shown_ui := false
var piano_y := -200.0
var piano_done := false
var parts: Particles


func _ready() -> void:
	Sfx.duck(false)
	Sfx.music("love")
	parts = Particles.new()
	add_child(parts)
	ui = Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	add_child(ui)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	ui.add_child(box)
	var again := Button.new()
	again.text = "Yeniden Oyna"
	again.pressed.connect(func(): Game.new_run())
	box.add_child(again)
	var menu := Button.new()
	menu.text = "Ana Menü"
	menu.pressed.connect(Game.goto_title)
	box.add_child(menu)
	box.reset_size()
	box.position = Vector2((1280.0 - box.size.x) * 0.5, 600)


func _process(delta: float) -> void:
	tt += delta
	if tt > 8.8 and not gave:
		gave = true
		Sfx.play("chime")
		for i in 14:
			hearts.append({"p": Vector2(760, 420), "v": Vector2(randf_range(-160, 160), randf_range(-320, -120)), "t": 0.0, "s": randf_range(8, 16)})
	if tt > 11.0 and not hugged:
		hugged = true
		Sfx.play("kiss")
		parts.burst(Vector2(800, 420), "confetti", 70)
		for i in 26:
			hearts.append({"p": Vector2(800, 430), "v": Vector2(randf_range(-260, 260), randf_range(-420, -160)), "t": 0.0, "s": randf_range(10, 22)})
	if hugged and fmod(tt, 0.35) < delta:
		hearts.append({"p": Vector2(800 + randf_range(-40, 40), 400), "v": Vector2(randf_range(-60, 60), randf_range(-160, -80)), "t": 0.0, "s": randf_range(8, 14)})
	for h in hearts:
		h["t"] = float(h["t"]) + delta
		h["v"] = h["v"] + Vector2(0, 60) * delta
		h["p"] = h["p"] + h["v"] * delta
	hearts = hearts.filter(func(h): return float(h["t"]) < 3.0)
	if tt > 14.0 and not shown_ui:
		shown_ui = true
		ui.visible = true
		ui.get_child(0).get_child(0).grab_focus()
	if tt > 17.0 and not piano_done:
		piano_y += 1400.0 * delta
		if piano_y >= GROUND - 170.0:
			piano_y = GROUND - 170.0
			piano_done = true
			Sfx.play("crash", -14.0)
			parts.burst(Vector2(150, piano_y), "dust", 8)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tt < 3.0 and (event.is_action_pressed("confirm") or event.is_action_pressed("jump")):
		pass
	if event.is_action_pressed("back"):
		Game.goto_title()


func _draw() -> void:
	var top := Color("4b3f7a")
	var mid := Color("f07a6a")
	var bot := Color("ffc07a")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 320), Vector2(0, 320)]), PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, 320), Vector2(1280, 320), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([mid, mid, bot, bot]))
	Art.circle(self, Vector2(300, 400), 110, Color(1, 0.8, 0.5, 0.3))
	Art.circle(self, Vector2(300, 400), 80, Color("ffb070"))
	for i in 20:
		Art.circle(self, Vector2(fmod(i * 137.0, 1280.0), fmod(i * 53.0, 220.0)), 1.5, Color(1, 1, 1, 0.3 + 0.3 * sin(tt * 2.0 + i)))

	# uzaktaki piyano şakası
	if tt > 17.0:
		var px := 150.0
		draw_rect(Rect2(px - 18, piano_y - 26, 36, 22), Color("231c26"))
		draw_rect(Rect2(px - 14, piano_y - 16, 28, 4), Color("f5f0e6"))
		if piano_done:
			Art.text(self, Vector2(40, 420), "...uzakta bir yerde bir piyano düştü.", 14, Color(1, 1, 1, 0.7))

	# ev
	var hx := 920.0
	draw_rect(Rect2(hx - 60, 290, 360, 270), Color("f6d1c1"))
	Art.poly(self, [Vector2(hx - 90, 296), Vector2(hx + 330, 296), Vector2(hx + 120, 170)], Color("b5534b"))
	draw_rect(Rect2(hx - 30, 400, 84, 160), Color("8a5a3b"))
	Art.heart(self, Vector2(hx + 12, 430), 12, Color("e2445c"))
	for wx in [hx + 110.0, hx + 210.0]:
		draw_rect(Rect2(wx - 6, 356, 72, 72), Color("fffaf2"))
		draw_rect(Rect2(wx, 362, 60, 60), Color("ffe08a"))
	draw_rect(Rect2(0, GROUND, 1280, 200), Color("a79eb0"))
	draw_rect(Rect2(0, GROUND, 1280, 4), Color(1, 1, 1, 0.4))

	# karakterler
	var boy_x := minf(-60.0 + tt * 250.0, 690.0)
	var walking := boy_x < 690.0
	var girl_x := 900.0
	if tt > 2.0:
		girl_x = maxf(830.0, 900.0 - (tt - 2.0) * 120.0)
	if tt > 10.2:
		boy_x = minf(690.0 + (tt - 10.2) * 160.0, 792.0)
		walking = boy_x < 792.0
	var pose := "normal"
	if tt > 7.6 and tt < 10.2:
		pose = "give"
	if hugged:
		pose = "hug"
	var girl := Stage.girl_look()
	girl["bouquet"] = gave
	girl["happy"] = gave
	girl["pose"] = "hug" if hugged else ("normal" if not gave else "give")
	girl["phase"] = tt * 8.0
	girl["swing"] = 1.0 if tt > 2.0 and girl_x > 830.0 else 0.0
	draw_set_transform(Vector2(girl_x, GROUND - 56 * 1.3), 0.0, Vector2(1.3, 1.3))
	Art.person(self, girl)
	draw_set_transform(Vector2(boy_x, GROUND - 56 * 1.3), 0.0, Vector2(1.3, 1.3))
	Art.person(self, {"facing": 1.0, "phase": tt * 9.0, "swing": 1.0 if walking else 0.0, "shirt": Player.SHIRT, "pants": Player.PANTS,
		"hair": Player.HAIR, "bouquet": not gave, "pose": pose, "happy": hugged, "stripe": true})
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for h in hearts:
		var a := 1.0 - float(h["t"]) / 3.0
		Art.heart(self, h["p"], float(h["s"]), Color(0.93, 0.28, 0.4, a))

	# konuşmalar
	if tt > 3.2 and tt < 5.4:
		Art.bubble(self, Vector2(girl_x, GROUND - 170), "Nerede kaldın?!", 22)
	if tt > 5.6 and tt < 7.6:
		Art.bubble(self, Vector2(boy_x, GROUND - 170), "Uzun hikâye...", 22)
	if tt > 7.6 and tt < 9.8:
		var line := "Sadece %d kez öldüm." % Game.run_deaths if Game.run_deaths > 0 else "Bir kere bile ölmedim!"
		Art.bubble(self, Vector2(boy_x, GROUND - 170), line, 22)
	if tt > 9.4 and tt < 11.0:
		Art.bubble(self, Vector2(girl_x, GROUND - 190), "Çok güzeller!", 22)
	if tt > 11.4 and tt < 13.6:
		Art.bubble(self, Vector2(girl_x - 20, GROUND - 200), "İyi ki geldin.", 22)

	if tt > 12.8:
		var a2 := minf(1.0, (tt - 12.8) * 1.2)
		Art.rrect(self, Rect2(340, 40, 600, 220), 24, Color(0.12, 0.08, 0.16, 0.7 * a2))
		Art.text(self, Vector2(340, 118), "SON", 72, Color(Art.YELLOW, a2), HORIZONTAL_ALIGNMENT_CENTER, 600, true, 12, Color(Art.INK, a2))
		var lines := ["Bu turdaki ölüm: %d" % Game.run_deaths]
		if Game.mode == "tek":
			lines = ["TEK CANLA KAVUŞTUN! Efsanesin."]
		var fav := Game.most_common_death()
		if fav != "":
			lines.append("En çok öldüren: %s (%d kez)" % [Game.DEATHS[fav]["t"], int(Game.run_log[fav])])
		lines.append("Ölüm albümü: %d/%d" % [Game.unlocked_count(), Game.DEATHS.size()])
		for i in lines.size():
			Art.text(self, Vector2(340, 164 + i * 30), lines[i], 22, Color(1, 1, 1, a2), HORIZONTAL_ALIGNMENT_CENTER, 600)
