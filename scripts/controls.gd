extends CanvasLayer
## Tuş atama: her eylem için iki klavye tuşu ve bir kol düğmesi. Hücreye bas, sonra yeni tuşa bas.

signal closed

var grid: GridContainer
var cells := {}
var waiting := {}
var wait_t := 0.0
var info: Label
var first: Button


func _ready() -> void:
	layer = 61
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.04, 0.11, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.theme = Game.ui_theme
	var sb := StyleBoxFlat.new()
	sb.bg_color = Art.CREAM
	sb.border_color = Art.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_label("KONTROLLER", 36, true, HORIZONTAL_ALIGNMENT_CENTER))

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for h in ["Eylem", "Tuş 1", "Tuş 2", "Kol"]:
		grid.add_child(_label(h, 18, true, HORIZONTAL_ALIGNMENT_CENTER if h != "Eylem" else HORIZONTAL_ALIGNMENT_LEFT))
	for a in Game.BINDABLE:
		var l := _label(Game.ACTION_NAMES[a], 20, false, HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size = Vector2(210, 0)
		grid.add_child(l)
		for slot in ["0", "1", "pad"]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(170, 0)
			b.add_theme_font_size_override("font_size", 19)
			b.pressed.connect(_start_wait.bind(a, slot))
			grid.add_child(b)
			cells[a + ":" + slot] = b
			if first == null:
				first = b

	info = _label("", 16, false, HORIZONTAL_ALIGNMENT_CENTER)
	info.custom_minimum_size = Vector2(780, 44)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var reset := Button.new()
	reset.text = "Varsayılana Dön"
	reset.pressed.connect(func():
		Game.reset_binds()
		Sfx.play("select")
		_refresh())
	row.add_child(reset)
	var close := Button.new()
	close.text = "Tamam"
	close.pressed.connect(_close)
	row.add_child(close)

	_refresh()
	panel.reset_size()
	panel.position = (Vector2(1280, 720) - panel.size) * 0.5
	first.grab_focus()


func _label(text: String, size: int, title: bool, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Art.INK)
	if title:
		l.add_theme_font_override("font", Game.font_title)
	return l


func _refresh() -> void:
	for a in Game.BINDABLE:
		for slot in ["0", "1", "pad"]:
			var b: Button = cells[a + ":" + slot]
			if slot == "pad":
				b.text = Game.pad_name(int(Game.binds[a]["pad"]))
			else:
				b.text = Game.key_name(int(Game.binds[a]["keys"][int(slot)]))
	var pads := Input.get_connected_joypads()
	var pad_txt := "Kol bağlı değil." if pads.is_empty() else "Bağlı kol: %s" % Input.get_joy_name(pads[0])
	info.text = "Değiştirmek için bir kutuya bas, sonra yeni tuşa bas. Sol analog çubuk ve ↑ ok her zaman çalışır.\n" + pad_txt


func _start_wait(action: String, slot: String) -> void:
	Sfx.play("select")
	waiting = {"a": action, "s": slot}
	wait_t = 0.0
	var b: Button = cells[action + ":" + slot]
	b.text = "Kola bas..." if slot == "pad" else "Tuşa bas..."
	info.text = "Yeni %s bekleniyor: %s.  (5 saniye içinde basılmazsa iptal olur)" % ["düğme" if slot == "pad" else "tuş", Game.ACTION_NAMES[action]]


func _process(delta: float) -> void:
	if waiting.is_empty():
		return
	wait_t += delta
	if wait_t > 5.0:
		waiting = {}
		_refresh()


func _input(event: InputEvent) -> void:
	if waiting.is_empty():
		return
	# basıp bırakılan seçim tuşunu yakalamamak için kısa bekleme
	if wait_t < 0.15:
		if event is InputEventKey or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	var slot: String = waiting["s"]
	if slot == "pad" and event is InputEventJoypadButton and event.pressed:
		Game.rebind(waiting["a"], "pad", event.button_index)
		_done()
	elif slot != "pad" and event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if code == KEY_F11:
			return
		Game.rebind(waiting["a"], slot, code)
		_done()
	elif event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _done() -> void:
	var b: Button = cells[waiting["a"] + ":" + waiting["s"]]
	waiting = {}
	get_viewport().set_input_as_handled()
	Sfx.play("chime")
	_refresh()
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not waiting.is_empty():
		return
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Sfx.play("select")
	closed.emit()
	queue_free()
