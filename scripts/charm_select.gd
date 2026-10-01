extends Node2D
## Bölüm arası: 3 tılsımdan birini seç.

const CW := 330.0
const CH := 320.0
const GAP := 40.0
const Y := 190.0

var offers: Array = []
var sel := 0
var hover := -1
var picked := -1
var tt := 0.0


func _ready() -> void:
	Sfx.duck(false)
	Sfx.play("pickup")
	var hints: Array = Game.CHARM_HINTS.get(Game.stage_id(), []).duplicate()
	hints.shuffle()
	var pool: Array = []
	for id in Game.CHARMS:
		if Game.CHARMS[id].get("passive", false) and Game.has_charm(id):
			continue
		if not Game.is_unlocked(id):
			continue
		pool.append(id)
	pool.shuffle()
	for id in hints:
		if offers.size() >= 2:
			break
		if id in pool and not id in offers:
			offers.append(id)
	for id in pool:
		if offers.size() >= 3:
			break
		if id == "nazar" and randf() < 0.6:
			continue
		if not id in offers:
			offers.append(id)
	offers.shuffle()


func _card_rect(i: int) -> Rect2:
	var x0 := (1280.0 - (CW * 3.0 + GAP * 2.0)) * 0.5
	return Rect2(x0 + i * (CW + GAP), Y, CW, CH)


func _process(delta: float) -> void:
	tt += delta
	hover = -1
	var m := get_global_mouse_position()
	for i in offers.size():
		if _card_rect(i).has_point(m):
			hover = i
			if sel != i:
				sel = i
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if picked >= 0 or tt < 0.4:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hover >= 0:
		_pick(hover)
	elif event.is_action_pressed("left"):
		sel = (sel + offers.size() - 1) % offers.size()
		Sfx.play("select")
	elif event.is_action_pressed("right"):
		sel = (sel + 1) % offers.size()
		Sfx.play("select")
	elif event.is_action_pressed("confirm") or event.is_action_pressed("jump"):
		_pick(sel)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_3:
			_pick(k - KEY_1)


func _pick(i: int) -> void:
	if i < 0 or i >= offers.size():
		return
	picked = i
	Game.add_charm(offers[i])
	Sfx.play("chime")
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(Game.after_charm)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("3b2a5c"), Color("5b3a6e"), Color("2b2233"), Color("2b2233")]))
	for i in 30:
		var p := Vector2(fmod(i * 211.0, 1280.0), fmod(i * 97.0, 720.0))
		Art.circle(self, p, 1.5 + (i % 3), Color(1, 1, 1, 0.2 + 0.2 * sin(tt * 2.0 + i)))
	var done_name: String = Game.stage_info(Game.route[Game.stage_index - 1])["name"]
	Art.text(self, Vector2(0, 80), "%s atlatıldı!" % done_name, 44, Art.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 8, Art.INK)
	var next_name: String = "yol seçimi" if Game.route[Game.stage_index] == "?" else Game.cur()["name"]
	Art.text(self, Vector2(0, 128), "Sıradaki: %s. Yanına bir şey al:" % next_name, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1280)
	if Game.last_stage_time >= 0.0:
		var done_id: String = Game.route[Game.stage_index - 1]
		var tl := "Bölüm süresi: %s" % Game.fmt_time(Game.last_stage_time)
		if Game.last_stage_record:
			tl += "   YENİ REKOR!"
		else:
			tl += "   (rekor %s)" % Game.fmt_time(float(Game.stage_best.get(done_id, -1.0)))
		Art.text(self, Vector2(0, 166), tl, 20, Art.YELLOW if Game.last_stage_record else Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1280, true)

	for i in offers.size():
		var id: String = offers[i]
		var c: Dictionary = Game.CHARMS[id]
		var r := _card_rect(i)
		var focus := i == sel
		var lift := -10.0 if focus else 0.0
		if picked >= 0:
			lift = -30.0 if i == picked else 30.0
		r.position.y += lift
		var alpha := 1.0 if picked < 0 or i == picked else 0.35
		Art.rrect(self, Rect2(r.position + Vector2(6, 8), r.size), 22, Color(0, 0, 0, 0.3 * alpha))
		Art.rrect(self, r.grow(4), 24, Color(Art.YELLOW if focus else Art.INK, alpha))
		Art.rrect(self, r, 20, Color(Art.CREAM, alpha))
		Art.rrect(self, Rect2(r.position, Vector2(r.size.x, 120)), 20, Color(c["col"].lightened(0.3), alpha))
		Art.charm_icon(self, id, r.position + Vector2(CW * 0.5, 70), 44)
		Art.text(self, r.position + Vector2(0, 160), c["n"], 26, Color(Art.INK, alpha), HORIZONTAL_ALIGNMENT_CENTER, CW, true)
		Art.mtext(self, r.position + Vector2(24, 196), c["d"], 19, Color(Art.INK, 0.8 * alpha), CW - 48, HORIZONTAL_ALIGNMENT_CENTER)
		Art.text(self, r.position + Vector2(0, CH - 16), "[%d]" % (i + 1), 16, Color(Art.INK, 0.4 * alpha), HORIZONTAL_ALIGNMENT_CENTER, CW)

	# madalyalar
	var mnames := ["Ölmeden", "Süre hedefi", "3 yonca"]
	for i in 3:
		var got: bool = Game.last_medals.size() == 3 and Game.last_medals[i]
		var mx := 470.0 + i * 120.0
		Art.circle(self, Vector2(mx, 548), 16, Art.YELLOW if got else Color(1, 1, 1, 0.12))
		Art.sparkle(self, Vector2(mx, 548), 9.0, Color.WHITE if got else Color(1, 1, 1, 0.2))
		if Game.new_medals.size() == 3 and Game.new_medals[i]:
			Art.text(self, Vector2(mx + 10, 534), "YENİ", 11, Color("ff9ec4"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		Art.text(self, Vector2(mx - 60, 578), mnames[i], 14, Color(1, 1, 1, 0.75 if got else 0.35), HORIZONTAL_ALIGNMENT_CENTER, 120, true)
	var inv := []
	for id in Game.CHARMS:
		var n := int(Game.charms.get(id, 0))
		if n > 0:
			inv.append("%s ×%d" % [Game.CHARMS[id]["n"], n])
	var inv_text := "Çantan: " + (", ".join(inv) if inv.size() > 0 else "boş")
	Art.text(self, Vector2(0, 614), inv_text, 20, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	var life_text := "Tek can modundasın. Hata yok." if Game.mode == "tek" else "Bölüm bonusu: +%d can  ·  Canın: %d/%d" % [2 if Game.has_charm("para") else 1, Game.lives, Game.MAX_LIVES]
	Art.text(self, Vector2(0, 644), life_text, 20, Color("ff9ec4"), HORIZONTAL_ALIGNMENT_CENTER, 1280, true)
	Art.text(self, Vector2(0, 680), "Bu turda %d kez öldün.  %s/%s seç · %s al · ya da tıkla" % [Game.run_deaths, Game.label("left"), Game.label("right"), Game.label("confirm")], 18, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 1280)
