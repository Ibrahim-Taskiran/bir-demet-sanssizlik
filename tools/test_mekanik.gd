extends Node
## Atılım, Kıl Payı, Şans kalkanı ve kapalı alan kuralları için ekransız öz-sınama.
## Çalıştırma: godot --headless --path . res://tools/test_mekanik.tscn

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "HATA", what])
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


func _ready() -> void:
	Game.shot = "test" # gerçek kayda yazmasın
	Game.root = self
	Game.force_kinds = ["muz"]
	Game.new_run("normal")
	Game.route = ["sokak"]
	Game.stage_index = 0
	var st: Stage = Game.change(load("res://scripts/stage.gd"))
	await frames(5)
	var p := st.player
	st.sleeping = false
	p.sleeping = false
	p.control = true
	p.position = Vector2(200, Stage.GROUND)
	await frames(3)

	# yerde atılım: yürüyüşten belirgin hızlı, bekleme süresi var
	var x0 := p.position.x
	await tap("dash")
	await frames(10)
	check(p.position.x - x0 > 90.0, "atılım ileri taşır (%.0f)" % (p.position.x - x0))
	x0 = p.position.x
	p.vel.x = 0.0
	await tap("dash")
	check(p.dash_t <= 0.0, "bekleme süresinde ikinci atılım yok")

	# havada yalnız bir kez ve düşüş durur
	await frames(70)
	p.position.y = Stage.GROUND - 400.0
	p.on_ground = false
	p.vel = Vector2(0, 300)
	await tap("dash")
	check(p.dash_t > 0.0 and is_zero_approx(p.vel.y), "havada atılım düşüşü keser")
	p.dash_cd = 0.0
	p.dash_t = 0.0
	p.position.y = Stage.GROUND - 400.0
	p.on_ground = false
	await tap("dash")
	check(p.dash_t <= 0.0, "havada ikinci atılım yok")

	# kıl payı: yakından geçen sayılır, çarpan sayılmaz, aynı nesne iki kez sayılmaz
	await frames(90)
	var h := Hazard.new()
	h.stage = st
	h.player = p
	add_child(h)
	var hb := h.prect()
	var near := Rect2(hb.end.x + 10.0, hb.position.y, 20, 20)
	var far := Rect2(hb.end.x + 400.0, hb.position.y, 20, 20)
	st.luck = 0.0
	h.graze(near, 1)
	check(st.luck == 0.0, "nesne uzaklaşmadan kıl payı verilmez")
	h.graze(far, 1)
	var once := st.luck
	check(once > 0.0, "sıyırıp geçen nesne şans verir")
	h.graze(near, 1)
	h.graze(far, 1)
	check(st.luck == once, "aynı nesne bir kez sayılır")
	h.graze(Rect2(hb.position, Vector2(5, 5)), 2)
	h.graze(far, 2)
	check(st.luck == once, "çarpan nesne sayılmaz")

	# şans dolunca kalkan: bir vuruşu yutar, ikincisi öldürür
	Game.charms = {}
	st.add_luck(1.0)
	check(st.shield and st.luck == 0.0, "gösterge dolunca kalkan açılır")
	p.invuln = 0.0
	check(not st.hit_player("muz", "slip") and p.alive and not st.shield, "kalkan bir vuruşu yutar")
	check(not st.hit_player("muz", "slip") and p.alive, "kalkan sonrası kısa dokunulmazlık")
	p.invuln = 0.0
	check(st.hit_player("muz", "slip") and not p.alive, "kalkansız vuruş öldürür")

	Engine.time_scale = 1.0
	print("mekanik: %s" % ("TAMAM" if fails == 0 else "%d HATA" % fails))
	get_tree().quit(1 if fails else 0)
