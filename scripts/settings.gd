extends CanvasLayer
## Ayarlar paneli: müzik/efekt sesi, tam ekran, ekran sarsıntısı, efektleri azaltma. Başlıkta ve duraklatma menüsünde açılır.

signal closed

var first: Control


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.04, 0.11, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.theme = Game.ui_theme
	var sb := StyleBoxFlat.new()
	sb.bg_color = Art.CREAM
	sb.border_color = Art.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var title := Label.new()
	title.text = "AYARLAR"
	title.add_theme_font_override("font", Game.font_title)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Art.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	first = _slider(box, "Müzik", "music")
	_slider(box, "Efektler", "sfx")
	_toggle(box, "Tam ekran  (F11)", "fullscreen")
	_toggle(box, "Ekran sarsıntısı", "shake")
	_toggle(box, "Kol titreşimi", "rumble")
	_toggle(box, "Efektleri azalt", "reduce_fx")

	var ctl := Button.new()
	ctl.text = "Kontroller (klavye ve kol)"
	ctl.pressed.connect(_controls)
	box.add_child(ctl)

	var close := Button.new()
	close.text = "Tamam  [%s]" % Game.label("back")
	close.pressed.connect(_close)
	box.add_child(close)

	panel.reset_size()
	panel.position = (Vector2(1280, 720) - panel.size) * 0.5
	first.grab_focus()


func _row(parent: Node, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(230, 0)
	l.add_theme_color_override("font_color", Art.INK)
	row.add_child(l)
	return row


func _slider(parent: Node, label: String, key: String) -> HSlider:
	var row := _row(parent, label)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Game.settings[key])
	s.custom_minimum_size = Vector2(300, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(70, 0)
	pct.add_theme_color_override("font_color", Art.INK)
	pct.text = "%d%%" % int(round(s.value * 100.0))
	s.value_changed.connect(func(v: float):
		Game.set_setting(key, v)
		pct.text = "%d%%" % int(round(v * 100.0))
		if key == "sfx":
			Sfx.play("select"))
	row.add_child(s)
	row.add_child(pct)
	return s


func _toggle(parent: Node, label: String, key: String) -> void:
	var row := _row(parent, label)
	var b := CheckButton.new()
	b.button_pressed = _get_toggle(key)
	row.add_child(b)
	# durum yalnız düğme konumuyla değil, yazıyla da belli olsun
	var state := Label.new()
	state.custom_minimum_size = Vector2(110, 0)
	state.add_theme_color_override("font_color", Art.INK)
	row.add_child(state)
	var show_state := func(on: bool):
		state.text = "AÇIK" if on else "KAPALI"
	show_state.call(b.button_pressed)
	b.toggled.connect(func(on: bool):
		_set_toggle(key, on)
		show_state.call(on))
	if key == "fullscreen":
		Game.fullscreen_changed.connect(func(on: bool):
			if is_instance_valid(b):
				b.set_pressed_no_signal(on)
				show_state.call(on))


## "reduce_fx" Game'de ayrı bir değişken olarak da tutulabilir; ikisini de destekle.
func _get_toggle(key: String) -> bool:
	if key in Game.settings:
		return bool(Game.settings[key])
	return Game.get(key) == true


func _set_toggle(key: String, on: bool) -> void:
	if key in Game.settings:
		Game.set_setting(key, on)
	if key in Game:
		Game.set(key, on)


func _controls() -> void:
	Sfx.play("select")
	visible = false
	var c: CanvasLayer = load("res://scripts/controls.gd").new()
	c.closed.connect(func():
		visible = true
		first.grab_focus())
	add_sibling(c)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Sfx.play("select")
	Game.save_settings()
	closed.emit()
	queue_free()
