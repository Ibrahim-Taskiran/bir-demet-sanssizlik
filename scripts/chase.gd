extends Node2D
## Mağaza kovalamacası: indirim kalabalığı soldan gelir. Hızı mesafeye göre ayarlanır:
## uzaktaysa yetişir, yakındaysa biraz yavaşlar ki kaçma şansı olsun.

var stage: Stage
var x := -400.0
var active := false
var start_delay := 3.2
var tt := 0.0
var shout_t := 0.0
var stop_x := 1e9


func _process(delta: float) -> void:
	tt += delta
	var p := stage.player
	if not active:
		start_delay -= delta
		x = p.position.x - 700.0
		if start_delay <= 0.0:
			active = true
			Sfx.play("thump", 2.0, 0.8)
			stage.say(Vector2(p.position.x - 300.0, Stage.GROUND - 200.0), "İNDİRİİİİM!", 1.6)
			stage.hud.warn(-1)
		queue_redraw()
		return
	if stage.finishing or not p.alive:
		queue_redraw()
		return
	var dist := p.position.x - x
	var spd := clampf(190.0 + (dist - 420.0) * 0.45, 150.0, 340.0)
	x = minf(x + spd * delta, stop_x)
	shout_t -= delta
	if shout_t <= 0.0:
		shout_t = randf_range(2.0, 3.5)
		var lines := ["İNDİRİM!", "Bu beden benim!", "Çekil oğlum!", "%70!!!", "Son beş dakika!"]
		stage.say(Vector2(x + 40.0, Stage.GROUND - 190.0), lines[randi() % lines.size()], 1.1)
		Sfx.play("thump", -6.0, randf_range(0.8, 1.1))
	if dist < 260.0 and int(tt * 4.0) % 4 == 0:
		stage.hud.warn(-1)
	if p.position.x < x + 30.0:
		stage.hit_player("indirim", "launch", {"v": Vector2(700, -900), "spin": 9.0})
	if active and dist < 500.0:
		stage.shake_cam(1.5)
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	# kalabalık duvarı: üst üste binmiş teyzeler, toz bulutu
	for i in 7:
		var bx := x - 60.0 - (i % 4) * 34.0
		var by := Stage.GROUND - (i / 4) * 16.0
		var ph := tt * 14.0 + i * 1.3
		var look := {"facing": 1.0, "phase": ph, "swing": 1.0, "hair_style": ["scarf", "bun", "scarf", "curly"][i % 4], "outfit": ["hirka", "elbise", "", "hirka"][i % 4],
			"hair": [Color("8a5a8a"), Color("c98a2b"), Color("5a4a6a"), Color("7a3b2e")][i % 4],
			"shirt": [Color("6c8ed8"), Color("e86fa4"), Color("5fae7e"), Color("f2a33a")][i % 4], "pants": Color("4a3b5c"), "skirt": true,
			"shock": i % 3 == 0, "pose": "up" if i % 3 == 1 else "normal"}
		Art.xform(self, Vector2(bx, by - 56.0 * 0.9 - absf(sin(ph)) * 6.0), 0.0, Vector2(0.9, 0.9))
		Art.person(self, look)
		Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
		Art.rrect(self, Rect2(bx + 16, by - 50, 20, 22), 3, Color("ffd166"))
	for i in 6:
		var k := fmod(tt * 1.5 + i * 0.17, 1.0)
		Art.circle(self, Vector2(x - 30 - k * 160.0, Stage.GROUND - 10 - k * 30.0), 16 + k * 20.0, Color(0.9, 0.85, 0.8, 0.5 * (1.0 - k)))
	Art.text(self, Vector2(x - 220, Stage.GROUND - 220 + sin(tt * 8.0) * 4.0), "%70", 40, Art.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 200, true, 8, Color("c0392b"))
