extends Node2D
## Ana menü.

var tt := 0.0
var start_btn: Button
var tek_btn: Button
var mode_hint := "normal"
var ui_draw: Node2D
var ui: Control
var admin_panel: PanelContainer


func _ready() -> void:
	Sfx.music("main")
	Sfx.duck(false)
	ui = Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	ui.add_child(box)
	var box2 := HBoxContainer.new()
	box2.add_theme_constant_override("separation", 12)
	ui.add_child(box2)
	if Game.has_saved_run():
		var cont := _btn(box, "Devam Et", func():
			Sfx.play("select")
			Game.continue_run())
		cont.add_theme_color_override("font_color", Color("3f8a3a"))
		cont.focus_entered.connect(func(): mode_hint = "devam")
		cont.mouse_entered.connect(func(): mode_hint = "devam")
	start_btn = _btn(box, "Yola Çık", _start.bind("normal"))
	tek_btn = _btn(box, "Tek Can", _start.bind("tek"))
	tek_btn.add_theme_color_override("font_color", Color("c0392b"))
	var kotu_btn := _btn(box, "Kötü Gün" if Game.wins > 0 else "Kötü Gün (kilitli)", _start.bind("kotu"))
	kotu_btn.disabled = Game.wins == 0
	kotu_btn.focus_entered.connect(func(): mode_hint = "kotu")
	kotu_btn.mouse_entered.connect(func(): mode_hint = "kotu")
	start_btn.focus_entered.connect(func(): mode_hint = "normal")
	start_btn.mouse_entered.connect(func(): mode_hint = "normal")
	tek_btn.focus_entered.connect(func(): mode_hint = "tek")
	tek_btn.mouse_entered.connect(func(): mode_hint = "tek")
	_btn(box2, "Ölüm Albümü", Game.goto_album)
	_btn(box2, "Gardırop", Game.goto_wardrobe)
	_btn(box2, "Ayarlar", _open_settings)
	if Game.admin_allowed():
		_btn(box2, "Admin", _toggle_admin)
	_btn(box2, "Çıkış", get_tree().quit)
	box.reset_size()
	box.position = Vector2((1280.0 - box.size.x) * 0.5, 498)
	box2.reset_size()
	box2.position = Vector2((1280.0 - box2.size.x) * 0.5, 562)
	Game.pixelate(self, ui)
	# pixelate arayüzü yeniden yerleştirir; odak ondan sonra verilmeli
	(box.get_child(0) as Button).grab_focus.call_deferred()
	ui_draw = Node2D.new()
	ui.get_parent().add_child(ui_draw)
	ui_draw.draw.connect(func(): _draw_ui(ui_draw))


func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _open_settings() -> void:
	Sfx.play("select")
	Game.open_settings(self, func(): start_btn.grab_focus())


## Admin: istenen bölüme doğrudan gir, ölümsüzlüğü aç/kapat.
func _toggle_admin() -> void:
	Sfx.play("select")
	if admin_panel:
		admin_panel.queue_free()
		admin_panel = null
		start_btn.grab_focus()
		return
	admin_panel = PanelContainer.new()
	admin_panel.add_theme_stylebox_override("panel", Game._box(Color("fff4e6"), Art.INK, 3))
	ui.add_child(admin_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	admin_panel.add_child(v)
	var head := Label.new()
	head.text = "Admin: bölüme git"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Art.INK)
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var first: Button
	for i in Game.STAGES.size():
		var s: Dictionary = Game.STAGES[i]
		var b := _btn(grid, "%d. %s" % [i + 1, s["name"]], _admin_go.bind(s["id"]))
		b.add_theme_font_size_override("font_size", 18)
		if first == null:
			first = b
	var fin := _btn(grid, "Final Sahnesi", _admin_go.bind("final"))
	fin.add_theme_font_size_override("font_size", 18)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var god := _btn(row, "", func(): pass)
	god.add_theme_font_size_override("font_size", 18)
	var upd := func(): god.text = "Ölümsüz: %s" % ("AÇIK" if Game.debug_god else "kapalı")
	upd.call()
	god.pressed.connect(func():
		Game.debug_god = not Game.debug_god
		upd.call())
	var close := _btn(row, "Kapat", _toggle_admin)
	close.add_theme_font_size_override("font_size", 18)
	admin_panel.reset_size()
	admin_panel.position = (Vector2(1280, 720) - admin_panel.size) * 0.5
	first.grab_focus()


func _admin_go(id: String) -> void:
	if not Game.admin_allowed():
		return
	Sfx.play("select")
	Game.admin_start(id)


func _start(m: String) -> void:
	Sfx.play("select")
	Game.new_run(m)


func _process(delta: float) -> void:
	tt += delta
	queue_redraw()
	ui_draw.queue_redraw()


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("ff9a8b"), Color("ffcf8b"), Color("ffe9c9"), Color("ffb8c6")]))
	for i in 12:
		var k := fmod(tt * 0.08 + i * 0.083, 1.0)
		Art.heart(self, Vector2(fmod(i * 173.0, 1280.0), 720.0 - k * 800.0), 8 + (i % 3) * 4, Color(1, 1, 1, 0.35))
	Art.ellipse(self, Vector2(640, 520), 700, 60, Color("f2a5a0"))
	draw_rect(Rect2(0, 520, 1280, 200), Color("f2a5a0"))

	# sallanan piyano
	var sway := sin(tt * 1.6) * 0.12
	var top := Vector2(250, -10)
	var pp := top + Vector2(sin(sway), cos(sway)) * 300.0
	draw_line(top, pp, Color("6b4430"), 3.0)
	Art.xform(self, pp, -sway, Vector2(0.8, 0.8))
	Art.rrect(self, Rect2(-65, 0, 130, 75), 8, Color("231c26"))
	draw_rect(Rect2(-70, -6, 140, 12), Color("3a2f40"))
	draw_rect(Rect2(-58, 32, 116, 16), Color("f5f0e6"))
	for i in 9:
		draw_rect(Rect2(-52 + i * 12, 32, 6, 9), Color("1a141c"))
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)

	# kahraman (farkında değil)
	Art.xform(self, Vector2(260, 520 - 56), 0.0, Vector2(1.3, 1.3))
	Art.person(self, {"robot": true, "facing": 1.0, "phase": tt * 9.0, "swing": 1.0, "outfit": "suit", "look": Game.look["suit"], "hair": Player.HAIR, "bouquet": true})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	Art.ellipse(self, Vector2(260, 522), 40, 7, Color(0, 0, 0, 0.12))
	# sevgili
	Art.xform(self, Vector2(900, 520 - 56), 0.0, Vector2(1.3, 1.3))
	Art.person(self, Stage.girl_look())
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	Art.heart(self, Vector2(900, 330 + sin(tt * 3.0) * 6.0), 14, Color("e2445c"))

	Art.text(self, Vector2(0, 118), "Bir Demet", 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 10, Art.INK)
	Art.text(self, Vector2(0, 208), "ŞANSSIZLIK", 96, Art.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 16, Art.INK)


## Küçük yazılar piksel katmanının üstünde net çizilir.
func _draw_ui(ci: CanvasItem) -> void:
	Art.text(ci, Vector2(0, 252), "Evlenme teklif etmek hiç bu kadar ölümcül olmamıştı.", 22, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 1280)

	var stats := "Ölüm albümü: %d/%d   ·   Toplam ölüm: %d   ·   Evet: %d" % [Game.unlocked_count(), Game.DEATHS.size(), Game.total_deaths, Game.wins]
	if Game.best_run >= 0:
		stats += "   ·   En az ölüm: %d" % Game.best_run
	if Game.best_time >= 0.0:
		stats += "   ·   En iyi süre: %s" % Game.fmt_time(Game.best_time)
	if Game.medal_count() > 0:
		stats += "   ·   Madalya: %d/%d" % [Game.medal_count(), Game.STAGES.size() * 3]
	if Game.tek_wins > 0:
		stats += "   ·   Tek canla evet: %d" % Game.tek_wins
	var md: Dictionary = Game.MODES.get(mode_hint, Game.MODES["normal"])
	if mode_hint == "devam":
		md = {"n": "Devam Et", "d": "Yarım kalan turun kaldığın bölümün başından sürer."}
	if mode_hint == "kotu" and Game.wins == 0:
		md = {"n": "Kötü Gün", "d": "Oyunu bir kez bitirince açılır."}
	Art.text(ci, Vector2(0, 630), "%s: %s" % [md["n"], md["d"]], 17, Color(Art.INK, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 1280, true)
	Art.text(ci, Vector2(0, 664), stats, 18, Color(Art.INK, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	var help := "%s %s  yürü     %s  zıpla     %s  eğil     %s  tekrar dene     %s  duraklat" % [Game.label("left"), Game.label("right"), Game.label("jump"), Game.label("duck"), Game.label("restart"), Game.label("back")]
	if not Game.using_pad:
		help += "     F11  tam ekran"
	Art.text(ci, Vector2(0, 694), help, 17, Color(Art.INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1280)
