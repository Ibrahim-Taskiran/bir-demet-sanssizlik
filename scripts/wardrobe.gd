extends Node2D
## Gardırop: albümle açılan pijama ve takım seçimi, açılım listesi.

const ROWS := ["pijama", "suit"]

var row := 0
var col := 0
var tt := 0.0
var hover := Vector2i(-1, -1)


func _ready() -> void:
	Sfx.duck(false)
	var ui := Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var back := Button.new()
	back.text = "← Geri"
	back.position = Vector2(24, 20)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(Game.goto_title)
	ui.add_child(back)
	col = _options(ROWS[0]).find(Game.look["pijama"])


func _options(kind: String) -> Array:
	return Game.PIJAMAS.keys() if kind == "pijama" else Game.SUITS.keys()


func _need(kind: String, id: String) -> int:
	for u in Game.UNLOCKS:
		if u["type"] == kind and u["id"] == id:
			return int(u["need"])
	return 0


func _opt_rect(r: int, i: int) -> Rect2:
	return Rect2(560 + i * 168, 150 + r * 210, 152, 180)


func _process(delta: float) -> void:
	tt += delta
	hover = Vector2i(-1, -1)
	var m := get_global_mouse_position()
	for r in ROWS.size():
		for i in _options(ROWS[r]).size():
			if _opt_rect(r, i).has_point(m):
				hover = Vector2i(r, i)
				row = r
				col = i
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		Game.goto_title()
		return
	var n := _options(ROWS[row]).size()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hover.x >= 0:
		_pick()
	elif event.is_action_pressed("left"):
		col = (col + n - 1) % n
		Sfx.play("select")
	elif event.is_action_pressed("right"):
		col = (col + 1) % n
		Sfx.play("select")
	elif event.is_action_pressed("duck") or event.is_action_pressed("ui_up"):
		row = (row + 1) % ROWS.size()
		col = clampi(col, 0, _options(ROWS[row]).size() - 1)
		Sfx.play("select")
	elif event.is_action_pressed("confirm") or event.is_action_pressed("jump"):
		_pick()


func _pick() -> void:
	var kind: String = ROWS[row]
	var id: String = _options(kind)[col]
	if Game.unlocked_count() < _need(kind, id):
		Sfx.play("ouch", -6.0)
		return
	Game.look[kind] = id
	Game.save()
	Sfx.play("chime")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("2b2233"))
	for i in 24:
		var p := Vector2(fmod(i * 211.0, 1280.0), fmod(i * 97.0, 720.0))
		Art.circle(self, p, 1.5 + (i % 3), Color(1, 1, 1, 0.12 + 0.1 * sin(tt * 2.0 + i)))
	Art.text(self, Vector2(0, 62), "GARDIROP", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 8, Color("1a141c"))
	Art.text(self, Vector2(0, 94), "Farklı ölümler topladıkça yeni kıyafetler ve tılsımlar açılır.  (%d/%d farklı ölüm)" % [Game.unlocked_count(), Game.DEATHS.size()],
		18, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1280)

	# önizleme: seçili pijama ve takım
	Art.rrect(self, Rect2(40, 140, 470, 400), 24, Color("3d3348"))
	var pv_p: String = _options("pijama")[col] if row == 0 else Game.look["pijama"]
	var pv_s: String = _options("suit")[col] if row == 1 else Game.look["suit"]
	Art.xform(self, Vector2(170, 420), 0.0, Vector2(1.8, 1.8))
	Art.person(self, {"robot": true, "facing": 1.0, "outfit": "pijama", "look": pv_p, "hair": Player.HAIR, "phase": tt * 2.0, "blink": fmod(tt, 3.1) < 0.12})
	Art.xform(self, Vector2(380, 420), 0.0, Vector2(1.8, 1.8))
	Art.person(self, {"robot": true, "facing": -1.0, "outfit": "suit", "look": pv_s, "hair": Player.HAIR, "bouquet": true, "blink": fmod(tt + 1.0, 3.4) < 0.12})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(60, 520, 430, 4), Color(1, 1, 1, 0.15))
	Art.text(self, Vector2(40, 180), "Sabah", 20, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 260, true)
	Art.text(self, Vector2(250, 180), "Teklif günü", 20, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 260, true)

	# seçenekler
	for r in ROWS.size():
		var kind: String = ROWS[r]
		Art.text(self, Vector2(560, 138 + r * 210), "PİJAMA" if kind == "pijama" else "TAKIM ELBİSE", 20, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var opts := _options(kind)
		for i in opts.size():
			var id: String = opts[i]
			var rr := _opt_rect(r, i)
			var need := _need(kind, id)
			var locked := Game.unlocked_count() < need
			var focus := r == row and i == col
			var worn: bool = Game.look[kind] == id
			Art.rrect(self, rr.grow(4), 18, Art.YELLOW if focus else (Color("9fe0a8") if worn else Art.INK))
			Art.rrect(self, rr, 14, Art.CREAM if not locked else Color("4a4057"))
			if locked:
				Art.text(self, rr.position + Vector2(0, 80), "?", 48, Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, true)
				Art.mtext(self, rr.position + Vector2(10, 120), "%d farklı ölümde açılır" % need, 15, Color(1, 1, 1, 0.55), rr.size.x - 20, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				Art.xform(self, rr.position + Vector2(76, 84), 0.0, Vector2(0.8, 0.8))
				Art.person(self, {"robot": true, "facing": 1.0, "outfit": kind, "look": id, "hair": Player.HAIR, "outline": false})
				Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
				var nm: String = Game.PIJAMAS[id] if kind == "pijama" else Game.SUITS[id]
				Art.mtext(self, rr.position + Vector2(6, 156), nm, 14, Art.INK, rr.size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, 2, true)
				if worn:
					Art.circle(self, rr.position + Vector2(rr.size.x - 16, 16), 11, Color("3fae5f"))
					draw_line(rr.position + Vector2(rr.size.x - 21, 16), rr.position + Vector2(rr.size.x - 17, 21), Color.WHITE, 3.0)
					draw_line(rr.position + Vector2(rr.size.x - 17, 21), rr.position + Vector2(rr.size.x - 10, 11), Color.WHITE, 3.0)

	# tılsım açılımları
	Art.text(self, Vector2(40, 590), "AÇILAN TILSIMLAR", 20, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var x := 40.0
	for u in Game.UNLOCKS:
		if u["type"] != "charm":
			continue
		var id2: String = u["id"]
		var open := Game.unlocked_count() >= int(u["need"])
		var w := 380.0
		Art.rrect(self, Rect2(x, 604, w, 92), 14, Color("3d3348"))
		if open:
			Art.charm_icon(self, id2, Vector2(x + 34, 650), 20)
			Art.text(self, Vector2(x + 66, 636), Game.CHARMS[id2]["n"], 18, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			Art.mtext(self, Vector2(x + 66, 658), Game.CHARMS[id2]["d"], 14, Color(1, 1, 1, 0.65), w - 80)
		else:
			Art.circle(self, Vector2(x + 34, 650), 22, Color(1, 1, 1, 0.1))
			Art.text(self, Vector2(x + 22, 660), "?", 26, Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 24, true)
			Art.text(self, Vector2(x + 66, 656), "%d farklı ölümde açılır" % int(u["need"]), 16, Color(1, 1, 1, 0.5))
		x += w + 20.0
	Art.text(self, Vector2(0, 714), "%s/%s seç · %s satır değiştir · %s giy · %s geri" % [Game.label("left"), Game.label("right"), Game.label("duck"), Game.label("confirm"), Game.label("back")], 14, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1280)
