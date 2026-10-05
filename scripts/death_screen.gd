extends CanvasLayer
## Ölüm kartı: mezar taşı, komik açıklama, ipucu, yeniden dene.

var death_id := ""
var is_new := false
## Daha önce görülmüş ölüm: alt kısımda küçük kart, hemen tekrar.
var compact := false
var ready_t := 0.9
var t := 0.0
var canvas: Node2D
var retry_btn: Button
var box: HBoxContainer
var menu_btn: Button
## Ana menüye dönüş onayı: ilk basış sorar, ikincisi gider (duraklatma menüsündeki gibi).
var confirm_menu := false


func _ready() -> void:
	layer = 10
	canvas = Node2D.new()
	add_child(canvas)
	canvas.draw.connect(_on_draw)

	var ui := Control.new()
	ui.theme = Game.ui_theme
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	box = HBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.position = Vector2(540 if Game.game_over else 560, 630)
	if compact:
		ready_t = 0.2
		box.position = Vector2(820, 640)
	ui.add_child(box)
	retry_btn = Button.new()
	retry_btn.text = ("Baştan Başla  [%s]" if Game.game_over else "Tekrar Dene  [%s]") % Game.label("restart")
	retry_btn.pressed.connect(_retry)
	box.add_child(retry_btn)
	menu_btn = Button.new()
	menu_btn.text = "Ana Menü  [%s]" % Game.label("back")
	menu_btn.pressed.connect(_menu)
	box.add_child(menu_btn)
	retry_btn.disabled = true
	menu_btn.disabled = true


func _process(delta: float) -> void:
	t += delta
	if t > ready_t and retry_btn.disabled:
		retry_btn.disabled = false
		menu_btn.disabled = false
		retry_btn.grab_focus()
	canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if t < ready_t:
		return
	if event.is_action_pressed("restart"):
		# işlendi say: yoksa aynı R olayı Stage._unhandled_input'a da gider ve bölüm iki kez yeniden başlar
		get_viewport().set_input_as_handled()
		_retry()
	elif event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		_menu()


func _menu() -> void:
	if not confirm_menu:
		confirm_menu = true
		Sfx.play("select")
		menu_btn.text = ("Emin misin? Ana menüye dön  [%s]" if Game.game_over else "Emin misin? Tur kayıtlı, sonra devam et  [%s]") % Game.label("back")
		menu_btn.add_theme_color_override("font_color", Color("c0392b"))
		menu_btn.add_theme_color_override("font_focus_color", Color("c0392b"))
		menu_btn.grab_focus()
		# uzayan yazı ekrandan taşmasın (küçük kart sağda duruyor)
		box.reset_size()
		box.position.x = minf(box.position.x, 1280.0 - box.size.x - 24.0)
		return
	Game.goto_title()


func _retry() -> void:
	Sfx.play("select")
	if Game.game_over:
		Game.new_run()
	else:
		Game.retry_stage()


func _on_draw() -> void:
	if compact:
		_draw_compact()
		return
	var c := canvas
	var a := clampf(t * 3.0, 0.0, 1.0)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.04, 0.11, 0.78 * a))
	var d: Dictionary = Game.DEATHS[death_id]

	# mezar taşı + hayalet
	var rise := minf(1.0, t * 1.5)
	var base := Vector2(290, 590 + (1.0 - rise) * 300.0)
	Art.tombstone(c, base, 230, 300)
	Art.text(c, base + Vector2(-115, -212), "R.I.P.", 40, Color("5d636e"), HORIZONTAL_ALIGNMENT_CENTER, 230, true)
	Art.text(c, base + Vector2(-100, -166), "Burada yatıyor", 18, Color("4a4f59"), HORIZONTAL_ALIGNMENT_CENTER, 200)
	Art.mtext(c, base + Vector2(-95, -130), d["t"], 24, Color("2f333b"), 190, HORIZONTAL_ALIGNMENT_CENTER, 2, true)
	Art.text(c, base + Vector2(-100, -50), "Bu turdaki %d. ölüm" % Game.run_deaths, 16, Color("4a4f59"), HORIZONTAL_ALIGNMENT_CENTER, 200)
	if t > 0.6:
		var gk := minf(1.0, (t - 0.6) * 0.5)
		var gp := base + Vector2(sin(t * 2.0) * 12.0, -330 - gk * 80.0)
		var ga := 0.75 * minf(1.0, (t - 0.6) * 2.0)
		Art.circle(c, gp, 26, Color(1, 1, 1, ga))
		Art.rrect(c, Rect2(gp.x - 26, gp.y, 52, 44), 6, Color(1, 1, 1, ga))
		for i in 3:
			Art.circle(c, gp + Vector2(-17 + i * 17, 44), 9, Color(1, 1, 1, ga))
		Art.circle(c, gp + Vector2(-8, -4), 4, Color(Art.INK, ga))
		Art.circle(c, gp + Vector2(8, -4), 4, Color(Art.INK, ga))
		c.draw_arc(gp + Vector2(0, -34), 18, 0, TAU, 24, Color(Art.YELLOW, ga), 4.0, true)

	# yazılar
	var x := 540.0
	var slide := (1.0 - minf(1.0, t * 2.5)) * 60.0
	Art.text(c, Vector2(x + slide, 150), "ÖLÜM #%d" % Game.total_deaths, 20, Color(1, 1, 1, 0.55 * a), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	Art.text(c, Vector2(x + slide, 214), d["t"], 56, Color(Art.YELLOW, a), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 10, Art.INK)
	Art.mtext(c, Vector2(x, 272), d["d"], 26, Color(1, 1, 1, a), 680)

	var fnt: Font = Game.font_body
	var ch := fnt.get_multiline_string_size(d["d"], HORIZONTAL_ALIGNMENT_LEFT, 680, 26).y
	var y := 272.0 + ch + 24.0
	if t > 0.5:
		var txt := ""
		var col := Color("e86fa4")
		if is_new:
			txt = "YENİ! Ölüm albümüne eklendi  (%d/%d)" % [Game.unlocked_count(), Game.DEATHS.size()]
		else:
			txt = "Bu şekilde toplam %d kez öldün." % int(Game.album.get(death_id, 0))
			col = Color("6c5b8a")
		var pop := minf(1.0, (t - 0.5) * 6.0)
		var w := Art.text_width(txt, 20, true) + 36.0
		Art.rrect(c, Rect2(x, y, w * pop, 40), 12, col)
		if pop >= 1.0:
			Art.text(c, Vector2(x + 18, y + 28), txt, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if t > 0.8:
		Art.mtext(c, Vector2(x, y + 72), "İpucu: " + d["h"], 20, Color("9fd8ff"), 680)
	if t > 1.0:
		var uy := y + 130.0
		if Game.insured:
			Art.text(c, Vector2(x, uy), "Sigorta ödedi: can gitmedi!", 20, Color("7cc3ff"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			uy += 30.0
		for u in Game.just_unlocked:
			var pulse2 := 0.75 + 0.25 * sin(t * 6.0)
			Art.text(c, Vector2(x, uy), "AÇILDI: %s" % Game.unlock_name(u), 22, Color(Art.YELLOW, pulse2), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 5, Art.INK)
			uy += 30.0
	if t > 0.9:
		var ly := 596.0
		if Game.game_over:
			var msg := "TEK CAN BİTTİ!" if Game.mode == "tek" else "CANIN BİTTİ!"
			var pulse := 1.0 + 0.04 * sin(t * 6.0)
			Art.text(c, Vector2(x, ly - 8), msg, int(30 * pulse), Color("ff6b6b"), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 6, Art.INK)
			Art.text(c, Vector2(x + Art.text_width(msg, 30, true) + 16, ly - 10), "Yolculuk en baştan başlıyor.", 18, Color(1, 1, 1, 0.8))
		else:
			Art.text(c, Vector2(x, ly - 10), "Kalan can:", 20, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			for i in Game.MAX_LIVES:
				Art.heart(c, Vector2(x + 140 + i * 30, ly - 18), 10, Color("e2445c") if i < Game.lives else Color(1, 1, 1, 0.15))


func _draw_compact() -> void:
	var c := canvas
	var d: Dictionary = Game.DEATHS[death_id]
	var a := clampf(t * 5.0, 0.0, 1.0)
	var slide := (1.0 - a) * 60.0
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.04, 0.11, 0.35 * a))
	Art.rrect(c, Rect2(40, 540 + slide, 1200, 160), 22, Color(0.1, 0.07, 0.15, 0.88 * a))
	Art.skull(c, Vector2(92, 600 + slide), 22, Color(Art.CREAM, a))
	Art.text(c, Vector2(134, 598 + slide), d["t"], 34, Color(Art.YELLOW, a), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 6, Art.INK)
	var tw := Art.text_width(d["t"], 34, true)
	Art.text(c, Vector2(146 + tw, 596 + slide), "×%d" % int(Game.album.get(death_id, 0)), 22, Color(1, 1, 1, 0.6 * a), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	Art.mtext(c, Vector2(134, 636 + slide), "İpucu: " + d["h"], 19, Color(0.62, 0.85, 1.0, a), 640)
	if Game.insured:
		Art.text(c, Vector2(820, 636 + slide), "Sigorta ödedi: can gitmedi!", 17, Color(0.5, 0.76, 1.0, a), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	Art.text(c, Vector2(820, 600 + slide), "Kalan can:", 18, Color(1, 1, 1, 0.8 * a), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in Game.MAX_LIVES:
		Art.heart(c, Vector2(950 + i * 28, 592 + slide), 9, Color("e2445c") if i < Game.lives else Color(1, 1, 1, 0.15))
