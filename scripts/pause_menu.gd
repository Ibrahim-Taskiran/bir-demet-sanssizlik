extends CanvasLayer
## Duraklatma menüsü: oyunu dondurur. Ana menüye dönüş onay ister çünkü tur kaybolur.

var t := 0.0
var canvas: Node2D
var box: VBoxContainer
var resume_btn: Button
var menu_btn: Button
var confirm_menu := false
var in_settings := false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Sfx.duck(true)
	Sfx.play("select")
	canvas = Node2D.new()
	add_child(canvas)
	canvas.draw.connect(_on_draw)

	var ui := Control.new()
	ui.theme = Game.ui_theme
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	ui.add_child(box)
	resume_btn = _btn("Devam Et  [%s]" % Game.label("back"), _resume)
	_btn("Bölümü Yeniden Başlat", _restart)
	_btn("Ayarlar", _settings)
	menu_btn = _btn("Ana Menü", _menu)
	box.reset_size()
	box.position = Vector2((1280.0 - box.size.x) * 0.5, 300)
	resume_btn.grab_focus()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 0)
	b.pressed.connect(cb)
	box.add_child(b)
	return b


func _process(delta: float) -> void:
	t += delta
	canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if in_settings:
		return
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_resume()


func _resume() -> void:
	Sfx.play("select")
	Sfx.duck(false)
	get_tree().paused = false
	queue_free()


func _restart() -> void:
	Sfx.play("select")
	get_tree().paused = false
	Game.boss_cp = {}
	Game.retry_stage()


func _settings() -> void:
	Sfx.play("select")
	in_settings = true
	box.visible = false
	Game.open_settings(self, func():
		in_settings = false
		box.visible = true
		# "Efektleri azalt" değiştiyse bölümün post efektini hemen güncelle
		if get_parent() and get_parent().has_method("apply_fx_settings"):
			get_parent().apply_fx_settings()
		resume_btn.grab_focus())


func _menu() -> void:
	if not confirm_menu:
		confirm_menu = true
		Sfx.play("select")
		menu_btn.text = "Emin misin? Bu bölüm baştan başlar"
		menu_btn.add_theme_color_override("font_color", Color("c0392b"))
		menu_btn.add_theme_color_override("font_focus_color", Color("c0392b"))
		return
	get_tree().paused = false
	Game.goto_title()


func _on_draw() -> void:
	var a := clampf(t * 6.0, 0.0, 1.0)
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.04, 0.11, 0.62 * a))
	if in_settings:
		return
	Art.text(canvas, Vector2(0, 210), "DURAKLATILDI", 64, Color(Art.YELLOW, a), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 12, Art.INK)
	var sub := "Evren de bir nefes alıyor. Piyanolar havada asılı kaldı."
	Art.text(canvas, Vector2(0, 256), sub, 20, Color(1, 1, 1, 0.75 * a), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	var info := "Bölüm %d/%d · %s  ·  Saat %s" % [Game.stage_index + 1, Game.route.size(), Game.cur()["name"], Game.fmt_clock(Game.clock)]
	Art.text(canvas, Vector2(0, 640), info, 18, Color(1, 1, 1, 0.55 * a), HORIZONTAL_ALIGNMENT_CENTER, 1280)
