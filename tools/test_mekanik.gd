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
	# iki bölüm ayrı süreçlerde paralel koşabilsin: -- temel | -- boss
	var part := " ".join(OS.get_cmdline_user_args())
	if part != "boss":
		await basic_test()
	if part != "temel":
		await boss_test()
	Engine.time_scale = 1.0
	print("mekanik: %s" % ("TAMAM" if fails == 0 else "%d HATA" % fails))
	get_tree().quit(1 if fails else 0)


func basic_test() -> void:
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


## Boss bölümünü son kayıtlı turdan açar.
func open_boss() -> Stage:
	Engine.time_scale = 1.0
	Game.retry_stage()
	await frames(5)
	var st: Stage = Game.current
	st.sleeping = false
	st.player.sleeping = false
	await frames(2)
	return st


## Final boss: kalkan kuralı, turlar, ölünce kaldığı turdan devam, dövüşün uzunluğu.
func boss_test() -> void:
	Game.game_over = false
	Game.lives = 3
	Game.charms = {}
	Game.route = ["son"]
	Game.stage_index = 0
	Game.boss_cp = {"round": 0, "t": 42.0, "clovers": 2}
	var st := await open_boss()
	var b := st.boss
	var p := st.player
	check(p.on_ground and is_equal_approx(p.position.y, b.position.y - 40.0), "devam edince parçanın üstünde durur")
	check(b.phase == "air" and b.hp == 12 and st.stage_t >= 42.0 and st.clovers_got == 2, "ölünce kaldığı turdan devam eder")
	b.atk_t = 99.0
	b._throw()
	await frames(150)
	check(p.alive and st.hazards.is_empty(), "sokaktaki tehlikeler arenaya girmez")
	check(b.hp == 12 and b.shots.is_empty(), "kalkan açıkken kalp işlemez")

	# ışın: ayakta duran vurulur, eğilen kurtulur
	for duck in [true, false]:
		b._put_on(p, 0)
		b.objs = [{"k": "beam", "y": -118.0, "warn": 0.2, "t": 0.0}]
		if duck:
			Input.action_press("duck")
		await frames(50)
		Input.action_release("duck")
		check(p.alive == duck, "ışın: eğilen kurtulur" if duck else "ışın: ayaktaki vurulur")

	st = await open_boss()
	b = st.boss
	Game.debug_god = true
	b.wave = 3
	b.atk_t = 0.0
	await frames(3)
	check(b.open_t > 0.0, "saldırı dizisi bitince kalkan düşer")
	for i in 5:
		b._throw()
		await frames(10)
	await frames(60)
	check(b.rnd == 1 and b.hp == 8 and int(Game.boss_cp["round"]) == 1, "4 isabet turu bitirir (can %d)" % b.hp)

	# zemin parçası düşer ve geri gelir
	var n := st.geo.blocks.size()
	b.fall_i = 0
	b.fall_t = 0.0
	await frames(90)
	check(st.geo.blocks.size() == n - 1, "dayanıksız parça düşer")
	await frames(220)
	check(st.geo.blocks.size() == n, "parça geri gelir")

	# bot bütün dövüşü oynar: kusursuz atışla bile kısa sürmemeli
	st = await open_boss()
	b = st.boss
	b.rnd = 0
	b.hp = 12
	Game.debug_auto = true
	var t := 0
	while b.phase == "air" and t < 60 * 180:
		await frames(1)
		t += 1
	Game.debug_auto = false
	Game.debug_god = false
	check(b.phase == "outro" and b.hp == 0 and Game.lives == 1, "dövüş son darbeyle biter")
	check(t > 60 * 35 and t < 60 * 120, "dövüş süresi makul (%d sn)" % (t / 60))
