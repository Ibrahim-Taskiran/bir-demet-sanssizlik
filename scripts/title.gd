extends Node2D
## Ana menü.

const MENU_X := 64.0
const MENU_W := 300.0
## Arka plan görselindeki çiftin başlarının üstü (1280x720 ekranda)
const COUPLE := Vector2(832, 345)

var tt := 0.0
var bg_tex: Texture2D = load("res://assets/menu/ana_menu.jpg")
var start_btn: Button
var tek_btn: Button
var mode_hint := "normal"
var ui_draw: Node2D
var ui: Control
var admin_panel: PanelContainer
var bg: TextureRect
var look := Vector2.ZERO
var petals: Array = []


func _ready() -> void:
	# görsel ekranı kaplar; çizimler (_draw) üstünde kalsın diye ebeveynin arkasında
	bg = TextureRect.new()
	bg.texture = bg_tex
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var w := 720.0 * float(bg_tex.get_width()) / float(bg_tex.get_height())
	bg.position = Vector2((1280.0 - w) * 0.5, 0)
	bg.size = Vector2(w, 720)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/menu.gdshader")
	m.set_shader_parameter("motion", 0.0 if Game.settings.get("reduce_fx", false) else 1.0)
	bg.material = m
	add_child(bg)
	for i in 26:
		petals.append({"p": Vector2(randf() * 1280.0, randf() * 720.0), "ph": randf() * TAU, "k": randf_range(0.6, 1.5)})
	Sfx.music("main")
	Sfx.duck(false)
	ui = Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	# seçenekler sol kenarda, karakterlerden uzakta alt alta
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	ui.add_child(box)
	var box2 := box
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
	box.position = Vector2(MENU_X, maxf(222.0, 600.0 - box.size.y))
	Game.pixelate(self, ui)
	# pixelate arayüzü yeniden yerleştirir; odak ondan sonra verilmeli
	(box.get_child(0) as Button).grab_focus.call_deferred()
	ui_draw = Node2D.new()
	ui.get_parent().add_child(ui_draw)
	ui_draw.draw.connect(func(): _draw_ui(ui_draw))


func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 21)
	if parent is VBoxContainer:
		# dikey menü: ince düğmeler, hepsi aynı genişlikte
		b.custom_minimum_size = Vector2(MENU_W, 0)
		b.add_theme_font_size_override("font_size", 19)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb: StyleBox = Game.ui_theme.get_stylebox(st, "Button")
			if sb:
				sb = sb.duplicate()
				sb.content_margin_top = 3
				sb.content_margin_bottom = 3
				b.add_theme_stylebox_override(st, sb)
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
	var mouse := (get_viewport().get_mouse_position() / Vector2(1280, 720) - Vector2(0.5, 0.5)) * 2.0
	look = look.lerp(mouse.clampf(-1.0, 1.0), 1.0 - exp(-3.0 * delta))
	var m: ShaderMaterial = bg.material
	m.set_shader_parameter("tt", tt)
	m.set_shader_parameter("look", look)
	for q in petals:
		var k: float = q["k"]
		q["p"] = (q["p"] as Vector2) + Vector2(-34.0 + sin(tt * 1.2 + q["ph"]) * 26.0, 30.0) * k * delta
		if q["p"].y > 730.0 or q["p"].x < -20.0:
			q["p"] = Vector2(randf_range(100.0, 1500.0), -10.0)
	queue_redraw()
	ui_draw.queue_redraw()


func _draw() -> void:
	# rüzgârda süzülen gül yaprakları
	for q in petals:
		var k: float = q["k"]
		var pw := 5.0 * k * (0.35 + absf(sin(tt * 1.9 + q["ph"])))
		var pp: Vector2 = q["p"] - look * 10.0 * k
		draw_rect(Rect2(pp, Vector2(maxf(2.0, pw * 1.6), 4.0 * k)), Color("ff6f8f", 0.9))
		draw_rect(Rect2(pp, Vector2(maxf(2.0, pw), 2.0)), Color("ffc2cf", 0.9))
	# sol kenarda menünün okunması için yumuşak karartma
	var dk := Color(0.09, 0.05, 0.14, 0.62)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(MENU_X + MENU_W + 120.0, 0), Vector2(MENU_X + MENU_W + 120.0, 720), Vector2(0, 720)]),
		PackedColorArray([dk, Color(dk, 0.0), Color(dk, 0.0), dk]))
	# alttaki bilgi şeridi
	draw_rect(Rect2(0, 616, 1280, 104), Color(0.09, 0.05, 0.14, 0.55))

	# çiftin üstünde yükselen kalpler
	for i in 6:
		var k := fmod(tt * 0.22 + i / 6.0, 1.0)
		var hp := COUPLE + Vector2(sin(tt * 1.5 + i * 2.0) * 26.0 + (i - 2.5) * 10.0, -k * 90.0)
		Art.heart(self, hp, 7 + (i % 3) * 3, Color(1.0, 0.45, 0.6, 0.85 * sin(k * PI)))

	Art.text(self, Vector2(MENU_X, 78), "Bir Demet", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true, 9, Art.INK)
	_draw_logo()
	# boss arasahnesindeki soru, çiftin başının üstünde
	var bob := sin(tt * 1.8) * 4.0
	Art.text(self, Vector2(COUPLE.x - 400.0, COUPLE.y - 112.0 + bob), "Aşk Her Şeyi Yener mi?", 34, Color("ffd1dc"), HORIZONTAL_ALIGNMENT_CENTER, 800, true, 9, Art.INK)


## Harfler tek tek düşüp zıplar; son harf şanssızdır, tek köşesinden sallanır.
func _draw_logo() -> void:
	var word := "ŞANSSIZLIK"
	var x := MENU_X - 4.0
	for i in word.length():
		var ch := word[i]
		var t := clampf((tt - 0.25 - i * 0.07) / 0.55, 0.0, 1.0)
		var y: float = 156.0 - (1.0 - Tween.interpolate_value(0.0, 1.0, t, 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)) * 240.0
		y += sin(tt * 2.0 + i * 0.6) * 2.0 * t
		if i == word.length() - 1:
			var swing := smoothstep(1.6, 2.0, tt) * (0.3 + sin(tt * 2.3) * 0.1)
			draw_set_transform(Vector2(x + 4.0 + 46.0 * swing, y - 52.0), swing)
			Art.text(self, Vector2(-4, 52), ch, 72, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true, 14, Art.INK)
			draw_set_transform(Vector2.ZERO)
		else:
			Art.text(self, Vector2(x, y), ch, 72, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true, 14, Art.INK)
		x += Art.text_width(ch, 72, true)


## Küçük yazılar piksel katmanının üstünde net çizilir.
func _draw_ui(ci: CanvasItem) -> void:
	Art.text(ci, Vector2(MENU_X, 192), "Evlenme teklif etmek hiç bu kadar ölümcül olmamıştı.", 17, Color(1, 0.93, 0.88, 0.92), HORIZONTAL_ALIGNMENT_LEFT, -1, false, 5, Art.INK)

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
	Art.text(ci, Vector2(0, 642), "%s: %s" % [md["n"], md["d"]], 17, Art.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 1280, true)
	Art.text(ci, Vector2(0, 670), stats, 18, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	var help := "%s %s  yürü     %s  zıpla     %s  eğil     %s  atıl     %s  tekrar dene     %s  duraklat" % [Game.label("left"), Game.label("right"), Game.label("jump"), Game.label("duck"), Game.label("dash"), Game.label("restart"), Game.label("back")]
	if not Game.using_pad:
		help += "     F11  tam ekran"
	Art.text(ci, Vector2(0, 700), help, 17, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1280)
