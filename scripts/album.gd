extends Node2D
## Ölüm albümü: bütün ölüm şekilleri, bölüm bölüm.

const COLS := 4
const CW := 280.0
const CH := 150.0
const GAP := 16.0

var scroll := 0.0
var target := 0.0
var content_h := 0.0
var tt := 0.0


func _ready() -> void:
	var ui := Control.new()
	ui.theme = Game.ui_theme
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var back := Button.new()
	back.text = "← Geri"
	back.position = Vector2(24, 20)
	back.pressed.connect(Game.goto_title)
	ui.add_child(back)
	back.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		Game.goto_title()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target += 90.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target -= 90.0
	elif event.is_action_pressed("duck"):
		target += 140.0
	elif event.is_action_pressed("ui_up") or (event.is_action_pressed("jump") and not event.is_action_pressed("confirm")):
		target -= 140.0


func _process(delta: float) -> void:
	tt += delta
	target = clampf(target, 0.0, maxf(0.0, content_h - 560.0))
	scroll = lerpf(scroll, target, 1.0 - exp(-12.0 * delta))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("2b2233"))
	var x0 := (1280.0 - (CW * COLS + GAP * (COLS - 1))) * 0.5
	var y := 130.0 - scroll
	for s in Game.STAGES.size():
		Art.text(self, Vector2(x0, y + 26), "%d · %s" % [s + 1, Game.STAGES[s]["name"]], 24, Art.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		y += 44.0
		var i := 0
		for id in Game.DEATHS:
			var d: Dictionary = Game.DEATHS[id]
			if str(d["s"]) != Game.STAGES[s]["id"]:
				continue
			var r := Rect2(x0 + (i % COLS) * (CW + GAP), y + (i / COLS) * (CH + GAP), CW, CH)
			_card(r, id, d)
			i += 1
		y += ceilf(i / float(COLS)) * (CH + GAP) + 20.0
	content_h = y + scroll - 130.0
	draw_rect(Rect2(0, 0, 1280, 100), Color("2b2233"))
	Art.text(self, Vector2(0, 62), "ÖLÜM ALBÜMÜ", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 8, Color("1a141c"))
	Art.text(self, Vector2(0, 92), "%d / %d  ·  toplam %d ölüm" % [Game.unlocked_count(), Game.DEATHS.size(), Game.total_deaths], 18, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	draw_polygon(PackedVector2Array([Vector2(0, 100), Vector2(1280, 100), Vector2(1280, 120), Vector2(0, 120)]),
		PackedColorArray([Color("2b2233"), Color("2b2233"), Color(0.17, 0.13, 0.2, 0), Color(0.17, 0.13, 0.2, 0)]))


func _card(r: Rect2, id: String, d: Dictionary) -> void:
	if r.end.y < 100.0 or r.position.y > 720.0:
		return
	var n := int(Game.album.get(id, 0))
	if n > 0:
		Art.rrect(self, r, 14, Art.CREAM)
		Art.skull(self, r.position + Vector2(24, 26), 10, Color("e0564a"))
		Art.text(self, r.position + Vector2(42, 34), d["t"], 19, Art.INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90, true)
		Art.text(self, r.position + Vector2(r.size.x - 60, 32), "×%d" % n, 16, Color("e0564a"), HORIZONTAL_ALIGNMENT_RIGHT, 48, true)
		Art.mtext(self, r.position + Vector2(14, 60), d["d"], 13, Color(Art.INK, 0.8), r.size.x - 28, HORIZONTAL_ALIGNMENT_LEFT, 5)
	else:
		Art.rrect(self, r, 14, Color("3d3348"))
		Art.text(self, r.position + Vector2(0, 70), "? ? ?", 30, Color(1, 1, 1, 0.25), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		Art.text(self, r.position + Vector2(0, 104), "Henüz bu şekilde ölmedin.", 14, Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
