extends Node2D
## Final boss: Evren, robotları yapan mühendis. Uçan kontrol kapsülünden piyano, yıldırım,
## göktaşı ve güvercin yağdırır; günün bütün şanssızlıklarını o tetiklemiştir.
## 1. faz: arenada beliren 5 kalbi topla. 2. faz: Evren sinirlenir, oyuncunun altındaki zemini
## koparıp havaya kaldırır; bulutlu arasahneden sonra 5 kopuk zemin parçası üstünde 3 turluk dövüş.
## Kapsülün kalkanı saldırırken açıktır; saldırı dizisi bitince ısınır, kalkan kısa süre düşer ve kalpler
## yalnız o zaman işler. Canı bitince son darbe: oyuncu sonuncusu hariç bütün canlarını fırlatır. Düşen ölür.

const W := 1280.0
const GOAL := 5
## 1. faz kalp yerleri: platformlar zıplama yüksekliğine göre (≈136), kalpler ayakta erişilir.
const SPOTS := [Vector2(220, -60), Vector2(640, -300), Vector2(1060, -60), Vector2(400, -180), Vector2(880, -180)]
## 2. faz zemin parçaları (sol x, üst kenar y): altta iki, solda ve sağda birer, ortada üstte bir.
const SLABS := [Vector2(360, -40), Vector2(740, -40), Vector2(110, -150), Vector2(990, -150), Vector2(550, -265)]
const SLAB_W := 180.0
const LIFT_T := 2.6
## Kopan zemin parçası: oyuncunun altından kalkar, bulutlar ekranı kaplayana dek yükselir.
const LIFT_W := 200.0
const LIFT_H := 430.0
const CLOUD_T := 2.6
const LAND_T := 2.0
## Kapsül sağ üstte: HUD'un saat ve can kutularının arasındaki boşlukta
const POD := Vector2(960, -460)
## Dövüş: her turda ROUND_HP isabet gerekir; tur ilerledikçe dizi uzar, aralar kısalır.
const ROUNDS := 3
const ROUND_HP := 4
const MAX_AMMO := 6
const OPEN_T := 5.0
const WAVES := [3, 4, 5]
const GAPS := [1.0, 0.75, 0.5]
const KINDS := [["piano", "bolt", "birds"], ["bolt", "beam", "birds", "piano"], ["beam", "bolt", "piano", "birds"]]
## Dayanıksız parça önce titrer, sonra düşer, GONE_T'de geri gelir.
const SHAKE_T := 1.2
const GONE_T := 4.6

var stage: Stage
var tt := 0.0
var started := false
## "collect" -> "lift" -> "clouds" -> "air" -> "outro" -> "land" -> "done"
var phase := "collect"
var lift_x := 0.0
## Bulut arasahnesi: ekran kaplama (0..1) ve başlık görünürlüğü
var cloud_cv := 0.0
var cloud_ta := 0.0
var cloud_node: Node2D
var phase_t := 0.0
var got := 0
var orb_wait := 0.0
var atk_t := 2.0
var objs: Array = []
var orb := Vector2.ZERO
var orb_on := false
var hurt_t := 0.0
var wall_l: Dictionary
var wall_r: Dictionary
var spot_i := 0
var arena: Array = []
var slab_blocks: Array = []
var ride := 0
var hole := {}
var shots: Array = []
var throw_cd := 0.0
var pod_off := Vector2.ZERO
var pod_to := 0.0
var rnd := 0
var hp := ROUNDS * ROUND_HP
var ammo := GOAL
var wave := 0
## > 0 iken kalkan kapalı
var open_t := 0.0
var last_kind := ""
var fall_i := -1
var fall_t := 0.0
var finale := false
var give := 0


func setup_arena() -> void:
	# oyuncunun fiziğinden sonra çalış: kalkan parçada sabit dursun
	process_physics_priority = 10
	var cl := CanvasLayer.new()
	cl.layer = 40
	add_child(cl)
	cloud_node = Node2D.new()
	cl.add_child(cloud_node)
	cloud_node.draw.connect(_draw_clouds)
	var g: Geo = stage.geo
	arena = [g.oneway(position.x + 330, Stage.GROUND - 110, 140), g.oneway(position.x + 810, Stage.GROUND - 110, 140),
		g.oneway(position.x + 570, Stage.GROUND - 230, 140)]
	wall_r = g.solid(position.x + W - 30, Stage.GROUND - 700, 30, 700, "girder", false)


func _lock_arena() -> void:
	started = true
	wall_l = stage.geo.solid(position.x - 10, Stage.GROUND - 700, 30, 700, "girder", false)
	stage.cam_lock = position.x + W * 0.5
	# sokaktaki tehlikeler (martı, köpek) arenaya peşinden girmesin
	for h in stage.hazards:
		h.queue_free()
	stage.hazards.clear()


## Ölünce bölümün başından değil, ulaşılan turdan devam edilir (-1: kalp toplama fazı).
func _checkpoint(r: int) -> void:
	Game.boss_cp = {"round": r, "t": stage.stage_t, "clovers": stage.clovers_got}


func resume(cp: Dictionary) -> void:
	stage.stage_t = cp["t"]
	stage.clovers_got = cp["clovers"]
	stage.player.position.x = position.x + 90.0
	stage.cam_smooth.x = position.x + W * 0.5
	if int(cp["round"]) < 0:
		return
	_lock_arena()
	for b in arena:
		stage.geo.blocks.erase(b)
	got = GOAL
	rnd = cp["round"]
	hp = (ROUNDS - rnd) * ROUND_HP
	_make_slabs()
	_begin_air()
	_put_on(stage.player, 0)


func _process(delta: float) -> void:
	tt += delta
	phase_t += delta
	hurt_t = maxf(0.0, hurt_t - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	var p := stage.player
	var px := p.position.x - position.x
	if not started:
		if px > 80.0:
			_lock_arena()
			_checkpoint(-1)
			Sfx.play("thunder")
			stage.shake_cam(12.0)
			stage.hud.banner("EVREN", "Seni ben yaptım. Aşkı ben eklemedim.", 2.6)
			stage.tip("boss")
			_spawn_orb()
		queue_redraw()
		return
	if Game.debug_auto and phase != "done":
		# test botu takılınca ileri ışınlanır: arenadan çıkmasın
		p.position.x = clampf(p.position.x, position.x + 40.0, position.x + W - 60.0)
	match phase:
		"collect":
			_collect(delta, px)
		"lift":
			_hold_on_lift(p)
			if phase_t >= LIFT_T:
				_begin_clouds()
		"clouds":
			_put_on(p, ride)
			if phase_t >= CLOUD_T:
				_begin_air()
		"air":
			_air(delta, px)
		"outro":
			_update_objs(delta, px)
			_update_shots(delta)
			# Evren giderken düşen ölmez: üstteki parçaya geri konur
			if p.in_hole or p.position.y > position.y + 40.0:
				_put_on(p, _safe_slab())
			if phase_t > 4.2:
				_begin_land()
		"land":
			_ride(p, LAND_T, _landed)
		_:
			_update_objs(delta, px)
	queue_redraw()
	cloud_node.queue_redraw()


# ------------------------------------------------------------ 1. faz: kalpleri topla

func _collect(delta: float, px: float) -> void:
	var p := stage.player
	if not p.alive or stage.finishing:
		_update_objs(delta, px)
		return
	var rage := float(got) / float(GOAL - 1)
	atk_t -= delta
	# saldırılar üst üste binmez: önceki bitmeden yenisi gelmez
	if atk_t <= 0.0 and objs.is_empty():
		_attack(px)
		atk_t = lerpf(3.0, 2.0, rage)
	if orb_wait > 0.0:
		orb_wait -= delta
		if orb_wait <= 0.0:
			_spawn_orb()
	_update_objs(delta, px)
	# otomatik test botu boss'u oynayamaz: kalp onun yanında belirsin
	if Game.debug_auto and orb_on and orb_wait <= 0.0:
		orb = p.position - position + Vector2(0, -60)
	if orb_on and p.hitbox().grow(10).has_point(position + orb):
		orb_on = false
		_got_heart()


func _spawn_orb() -> void:
	spot_i = (spot_i + 1 + randi() % (SPOTS.size() - 1)) % SPOTS.size()
	orb = SPOTS[spot_i]
	orb_on = true
	Sfx.play("ding", -4.0)


func _got_heart() -> void:
	got += 1
	hurt_t = 0.6
	Sfx.play("chime")
	stage.burst(position + orb, "star", 16, Color("ff7aa8"))
	Game.rumble(0.5, 0.4, 0.2)
	if got >= GOAL:
		_begin_lift()
		return
	var lines := ["O kalpler benim kodum!", "Bırak onları!", "Duygu modülü yasak!", "Son uyarı, model 7!"]
	_yell(lines[clampi(got - 1, 0, lines.size() - 1)], 1.6)
	orb_wait = 1.4


# ------------------------------------------------------------ geçiş: zemin havaya kalkar

func _begin_lift() -> void:
	phase = "lift"
	phase_t = 0.0
	objs.clear()
	Sfx.play("thunder")
	Sfx.play("rumble", 0.0, 0.7)
	stage.shake_cam(18.0)
	_yell("Yeter! Seni zemininle birlikte kaldırıyorum!", 2.2)
	for b in arena:
		stage.geo.blocks.erase(b)
	# yalnız oyuncunun altındaki zemin kopar
	var p := stage.player
	lift_x = clampf(p.position.x - position.x - LIFT_W * 0.5, 40.0, W - 40.0 - LIFT_W)
	p.position.y = position.y
	p.control = false
	p.vel = Vector2.ZERO
	stage.burst(position + Vector2(lift_x + LIFT_W * 0.5, 0), "dust", 24)
	var tw := create_tween()
	tw.tween_interval(LIFT_T - 1.1)
	tw.tween_callback(func(): Sfx.play("whirr", 0.0, 0.5))
	tw.tween_property(self, "cloud_cv", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _physics_process(_delta: float) -> void:
	if phase == "lift":
		_hold_on_lift(stage.player)
	elif phase == "clouds":
		_put_on(stage.player, ride)


func _hold_on_lift(p: Player) -> void:
	p.position = position + Vector2(clampf(p.position.x - position.x, lift_x + 30.0, lift_x + LIFT_W - 30.0), _lift_y())
	p.vel = Vector2.ZERO
	p.on_ground = true


## Kopan parçanın yüksekliği: önce yerinde titrer, sonra hızlanarak yükselir.
func _lift_y() -> float:
	if phase_t < 0.6:
		return sin(phase_t * 70.0) * 2.0
	var k := clampf((phase_t - 0.6) / (LIFT_T - 0.6), 0.0, 1.0)
	return -LIFT_H * k * k


## Bulutlar ekranı kapladı: başlık görünür, arkada harita havadaki 5 parçaya döner.
func _begin_clouds() -> void:
	phase = "clouds"
	phase_t = 0.0
	Sfx.play("chime")
	_make_slabs()
	_pick_ride()
	_put_on(stage.player, ride)
	var tw := create_tween()
	tw.tween_property(self, "cloud_ta", 1.0, 0.4)
	tw.tween_interval(CLOUD_T - 0.9)
	tw.tween_property(self, "cloud_ta", 0.0, 0.3)
	tw.tween_property(self, "cloud_cv", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _make_slabs() -> void:
	var g: Geo = stage.geo
	for sl in SLABS:
		slab_blocks.append(g.oneway(position.x + sl.x, Stage.GROUND + sl.y, SLAB_W, "girder"))
	# zemin artık yok: arena boyunca çukur
	hole = {"x0": position.x + 20.0, "x1": position.x + W - 20.0, "hz": self}
	stage.holes.append(hole)


## Oyuncunun bindiği (en yakın) zemin parçası; geçişlerde onunla birlikte taşınır.
func _pick_ride() -> void:
	var p := stage.player
	var px := p.position.x - position.x
	ride = 0
	for i in SLABS.size():
		if absf(px - (SLABS[i].x + SLAB_W * 0.5)) < absf(px - (SLABS[ride].x + SLAB_W * 0.5)):
			ride = i
	p.control = false
	p.vel = Vector2.ZERO


func _slab_y(i: int) -> float:
	var top: float = SLABS[i].y
	var k := 1.0
	match phase:
		"lift":
			k = clampf(phase_t / LIFT_T, 0.0, 1.0)
		"land":
			k = 1.0 - clampf(phase_t / LAND_T, 0.0, 1.0)
		"collect", "done":
			k = 0.0
	return top * k * k * (3.0 - 2.0 * k)


func _put_on(p: Player, i: int) -> void:
	p.in_hole = false
	p.position = position + Vector2(SLABS[i].x + SLAB_W * 0.5, _slab_y(i))
	p.vel = Vector2.ZERO
	p.on_ground = true


func _ride(p: Player, dur: float, done: Callable) -> void:
	_put_on(p, ride)
	if phase_t >= dur:
		done.call()


func _begin_air() -> void:
	phase = "air"
	phase_t = 0.0
	stage.player.control = true
	_start_round()


func _start_round() -> void:
	_checkpoint(rnd)
	wave = 0
	open_t = 0.0
	atk_t = 2.4
	var b: Array = [["Evren'in kalkanı var!", "Kaç, kalp topla. Kalkan düşünce %s ile fırlat!" % Game.label("throw")],
		["Evren sinirlendi!", "Zemin artık sağlam değil. Titreyen parçadan kaç!"],
		["Evren çıldırdı!", "Son tur: kalkanı düşse de durmuyor!"]][rnd]
	stage.hud.banner(b[0], b[1], 3.0)


# ------------------------------------------------------------ 2. faz: havada dövüş

func _pod() -> Vector2:
	return POD + pod_off


func _yell(text: String, dur: float) -> void:
	stage.say(position + _pod() + Vector2(0, 190), text, dur)


func _air(delta: float, px: float) -> void:
	var p := stage.player
	var goal := Vector2(pod_to + sin(tt * 1.1) * 45.0 * rnd, 40.0 if open_t > 0.0 or finale else 0.0)
	pod_off = pod_off.lerp(goal, minf(1.0, delta * 2.5))
	_update_shots(delta)
	if phase != "air":
		return
	if not p.alive or stage.finishing:
		_update_objs(delta, px)
		return
	# düşüş: zemin yok
	if p.in_hole or p.position.y > position.y + 40.0:
		if finale or not stage.hit_player("bosluk", "fall"):
			# tılsım kurtardı (ya da ölümsüz mod): sağlam bir parçaya geri koy
			_put_on(p, _safe_slab())
		return
	_update_slab(delta)
	_update_objs(delta, px)
	var want := Input.is_action_just_pressed("throw") or (Game.debug_auto and (open_t > 0.0 or finale))
	if finale:
		if give > 0:
			if want and throw_cd <= 0.0:
				_give_life()
		elif shots.is_empty():
			_begin_outro()
		return
	_pick_ammo(delta)
	if want and throw_cd <= 0.0 and ammo > 0:
		ammo -= 1
		_throw()
	if objs.is_empty():
		atk_t -= delta
	if open_t > 0.0:
		open_t -= delta
		if open_t <= 0.0:
			_close_shield()
		elif rnd == ROUNDS - 1 and atk_t <= 0.0:
			_air_attack(px)
			atk_t = 1.2
	elif atk_t <= 0.0:
		if wave >= WAVES[rnd]:
			_open_shield()
		else:
			_air_attack(px)
			wave += 1
			atk_t = GAPS[rnd]


func _open_shield() -> void:
	open_t = OPEN_T
	atk_t = 1.0
	Sfx.play("whirr", 0.0, 0.5)
	Sfx.play("crackle")
	stage.shake_cam(6.0)
	stage.burst(position + _pod() + Vector2(0, 60), "spark", 20)
	_yell(["Kalkan ısındı! Bir saniye!", "Yine mi bu kalkan?!", "Kalkana gerek yok!"][rnd], 1.6)


func _close_shield() -> void:
	wave = 0
	atk_t = 1.2
	Sfx.play("whirr", 0.0, 1.2)
	if rnd > 0:
		pod_to = 0.0 if pod_to < 0.0 else -580.0
	_yell("Kalkan yeniden devrede!", 1.2)


## Boş kalan parçalardan birinde kalp belirir; oyuncuyu yerinden oynatır.
func _pick_ammo(delta: float) -> void:
	var p := stage.player
	if not orb_on:
		orb_wait -= delta
		if orb_wait <= 0.0 and ammo < MAX_AMMO:
			var here := _slab_under(p.position.x - position.x)
			var free := range(SLABS.size()).filter(func(i): return i != here and i != fall_i)
			orb = SLABS[free.pick_random()] + Vector2(SLAB_W * 0.5, -62.0)
			orb_on = true
			Sfx.play("ding", -4.0)
	elif Game.debug_auto or p.hitbox().grow(10).has_point(position + orb):
		orb_on = false
		orb_wait = 1.2
		ammo += 1
		Sfx.play("chime")
		stage.burst(position + orb, "star", 12, Color("ff7aa8"))


func _slab_under(px: float) -> int:
	var py := stage.player.position.y - position.y
	for i in SLABS.size():
		if absf(py - SLABS[i].y) < 6.0 and absf(px - SLABS[i].x - SLAB_W * 0.5) < SLAB_W * 0.5 + 16.0:
			return i
	return -1


func _safe_slab() -> int:
	return 4 if fall_i != 4 else 2


func _update_slab(delta: float) -> void:
	if fall_i < 0:
		return
	var was := fall_t
	fall_t += delta
	if was < SHAKE_T and fall_t >= SHAKE_T:
		stage.geo.blocks.erase(slab_blocks[fall_i])
		stage.burst(position + SLABS[fall_i] + Vector2(SLAB_W * 0.5, 20), "dust", 18)
		Sfx.play("crash", -6.0)
	elif fall_t >= GONE_T:
		_restore_slab()


func _restore_slab() -> void:
	if fall_i >= 0 and fall_t >= SHAKE_T:
		stage.geo.blocks.append(slab_blocks[fall_i])
	fall_i = -1


func _throw() -> void:
	throw_cd = 0.3
	var from := stage.player.position - position + Vector2(0, -70)
	shots.append({"p": from, "v": (_pod() - from).normalized() * 520.0, "t": 0.0})
	Sfx.play("pop", 0.0, 1.3)


func _update_shots(delta: float) -> void:
	var target := _pod()
	var shield := phase == "air" and open_t <= 0.0 and not finale
	for s in shots:
		s["t"] = float(s["t"]) + delta
		# hedefe doğru kıvrılan kalp
		var want: Vector2 = (target - s["p"]).normalized() * 900.0
		s["v"] = (s["v"] as Vector2).lerp(want, minf(1.0, delta * 4.0))
		s["p"] = s["p"] + s["v"] * delta
		var at: Vector2 = s["p"]
		if shield and at.distance_to(target + Vector2(0, 40)) < 180.0:
			s["dead"] = true
			Sfx.play("clank", -2.0, 1.4)
			stage.burst(position + at, "spark", 10, Color("7fd8ff"))
			stage.float_text(position + at + Vector2(0, 40), "Kalkan!", Color("7fd8ff"))
		elif at.distance_to(target) < 70.0:
			s["dead"] = true
			hp = maxi(0, hp - 1)
			hurt_t = 0.6
			Sfx.play("chime")
			Sfx.play("kiss", -4.0)
			stage.shake_cam(8.0)
			stage.burst(position + target, "star", 18, Color("ff7aa8"))
			if hp % 2 == 0:
				_yell(["Ay! Bu ne?", "Kalp mi bu?!", "Duygu sızıntısı!", "Durdurun şunu!", "Sistemim...!", "Bu sevimli değil!"].pick_random(), 1.0)
		elif float(s["t"]) > 3.0:
			s["dead"] = true
	shots = shots.filter(func(s): return not s.get("dead", false))
	if phase == "air" and not finale and hp <= (ROUNDS - 1 - rnd) * ROUND_HP:
		# havadaki kalpler boşa gitmesin
		ammo = mini(MAX_AMMO, ammo + shots.size())
		shots.clear()
		_round_won()


func _round_won() -> void:
	objs.clear()
	stage.shake_cam(16.0)
	Sfx.play("thunder")
	stage.burst(position + _pod(), "spark", 30)
	if rnd == ROUNDS - 1:
		finale = true
		give = maxi(1, Game.lives - 1)
		orb_on = false
		open_t = 0.0
		_restore_slab()
		stage.hud.banner("Son darbe!", "%s: şimdi kendi kalbini at.%s" % [Game.label("throw"), " Her atış bir can!" if Game.lives > 1 else ""], 3.0)
		_yell("Kalkan bitti... Dur, konuşalım!", 2.0)
		return
	rnd += 1
	if Game.mode != "tek" and Game.lives < Game.MAX_LIVES:
		Game.lives += 1
		stage.float_text(stage.player.position + Vector2(0, -150), "+1 can", Color("ff7aa8"))
	pod_to = 0.0 if pod_to < 0.0 else -580.0
	_start_round()
	_yell(["", "Demek öyle! Zemin de benim!", "YETER! Her şeyi açıyorum!"][rnd], 2.0)


## Son darbe: oyuncu sonuncusu hariç bütün canlarını verir.
func _give_life() -> void:
	give -= 1
	if Game.lives > 1:
		Game.lives -= 1
		stage.float_text(stage.player.position + Vector2(0, -150), "-1 can", Color("ff7aa8"))
	_throw()


func _air_attack(px: float) -> void:
	var pool: Array = KINDS[rnd].filter(func(k): return k != last_kind)
	last_kind = pool.pick_random()
	var py := stage.player.position.y - position.y
	var here := _slab_under(px)
	if rnd > 0 and wave % 2 == 1 and here >= 0 and fall_i < 0:
		fall_i = here
		fall_t = 0.0
		Sfx.play("rumble", -2.0, 1.2)
	match last_kind:
		"piano":
			for i in rnd + 1:
				_piano(px + randf_range(-60, 60) + (0.0 if i == 0 else 180.0 * (1.0 if i == 1 else -1.0)), 0.8 + i * 0.35)
			Sfx.play("whistle")
		"bolt":
			if rnd < ROUNDS - 1:
				var side := 1.0 if randf() < 0.5 else -1.0
				for i in 2 + rnd:
					_bolt(px + [0.0, 190.0, -190.0][i] * side, 1.1)
			else:
				# arenayı baştan sona tarayan yıldırım dizisi: aralarında dur
				var x0 := randf_range(40, 180)
				var back := randf() < 0.5
				for i in 7:
					_bolt(x0 + i * 180.0, 1.0 + (6 - i if back else i) * 0.22)
			Sfx.play("crackle")
		"beam":
			var rows := [-40.0, -150.0, -265.0]
			rows.sort_custom(func(a, b): return absf(a - py) < absf(b - py))
			for i in rnd:
				objs.append({"k": "beam", "y": rows[i] - 78.0, "warn": 1.2 + i * 0.5, "t": 0.0})
			Sfx.play("whirr", 0.0, 1.6)
			stage.tip("duck")
		"birds":
			# ilk sürü alçaktan (zıpla), ikincisi baş hizasından (eğil)
			for f in 1 if rnd == 0 else 2:
				for i in 4:
					objs.append({"k": "bird", "x": W + 40.0 + i * 34.0, "y": py - (30.0 if f == 0 else 84.0) - (i % 2) * 8.0, "warn": 0.5 + f * 1.1})
			Sfx.play("flap")
			stage.hud.warn(1)


func _piano(x: float, warn: float) -> void:
	objs.append({"k": "piano", "x": clampf(x, 60.0, W - 60.0), "y": -900.0, "vy": 0.0, "warn": warn})


func _bolt(x: float, warn: float) -> void:
	objs.append({"k": "bolt", "x": clampf(x, 40.0, W - 40.0), "warn": warn, "t": 0.0})


# ------------------------------------------------------------ çıkış: Evren gider, zemin iner

func _begin_outro() -> void:
	phase = "outro"
	phase_t = 0.0
	objs.clear()
	stage.hud.banner("Evren yenildi!", "Aşk bir hata değilmiş.", 2.4)
	_yell("Saçmalık! Robotlar sevemez!", 1.8)
	stage.burst(position + _pod(), "confetti", 60)
	var tw := create_tween()
	tw.tween_interval(1.9)
	tw.tween_callback(func(): _yell("...bunu yazılım ekibine soracağım.", 1.8))
	tw.tween_interval(1.0)
	tw.tween_callback(func(): Sfx.play("whirr", 0.0, 0.7))
	tw.tween_property(self, "pod_off", Vector2(900, -700), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _begin_land() -> void:
	phase = "land"
	phase_t = 0.0
	for b in slab_blocks:
		stage.geo.blocks.erase(b)
	slab_blocks.clear()
	_pick_ride()
	Sfx.play("rumble", -4.0, 0.9)


func _landed() -> void:
	phase = "done"
	var p := stage.player
	stage.holes.erase(hole)
	stage.cam_lock = -1.0
	stage.geo.blocks.erase(wall_r)
	stage.geo.blocks.erase(wall_l)
	p.position.y = Stage.GROUND
	stage.shake_cam(8.0)
	Sfx.play("thump")
	stage.burst(position + Vector2(640, 0), "dust", 30)
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(stage.finish_boss)


## Arena çukuru: düşüş _air içinde zaten ölüm sayılır.
func on_fall() -> void:
	pass


# ------------------------------------------------------------ saldırılar

func _attack(px: float) -> void:
	var kinds := ["piano", "bolt", "meteor", "birds"]
	var kind: String = kinds[randi() % mini(kinds.size(), 2 + got)]
	match kind:
		"piano":
			_piano(px + randf_range(-160, 160), 0.8)
			Sfx.play("whistle")
		"bolt":
			for i in 2:
				_bolt(px + (i * 2 - 1) * randf_range(0, 120), 1.1)
			Sfx.play("crackle")
		"meteor":
			objs.append({"k": "meteor", "x": px + 600.0, "y": -800.0, "tx": px, "warn": 1.0, "t": 0.0})
			Sfx.play("whistle", 2.0, 0.7)
		"birds":
			for i in 6:
				objs.append({"k": "bird", "x": W + 40.0 + i * 34.0, "y": -88.0 - (i % 2) * 8.0, "warn": 0.5})
			Sfx.play("flap")
			stage.hud.warn(1)
			stage.tip("duck")


func _update_objs(delta: float, px: float) -> void:
	var pr: Rect2 = stage.player.hitbox()
	pr.position -= position
	var air := phase == "air"
	for o in objs:
		o["warn"] = float(o["warn"]) - delta
		if float(o["warn"]) > 0.0:
			continue
		match o["k"]:
			"piano":
				o["vy"] = float(o["vy"]) + 2600.0 * delta
				o["y"] = float(o["y"]) + float(o["vy"]) * delta
				if Rect2(float(o["x"]) - 60, float(o["y"]) - 90, 120, 90).intersects(pr):
					stage.hit_player("piyano", "squash")
				if air and float(o["y"]) > 400.0:
					o["dead"] = true
				elif not air and float(o["y"]) >= 0.0:
					o["dead"] = true
					Sfx.play("crash", -6.0)
					stage.impact(position + Vector2(float(o["x"]), 0), 10.0, Color("231c26"))
			"bolt":
				o["t"] = float(o["t"]) + delta
				if float(o["t"]) < 0.08:
					Sfx.play("zap", -4.0)
					stage.shake_cam(6.0)
				if float(o["t"]) < 0.25 and absf(px - float(o["x"])) < 28.0:
					stage.hit_player("yildirim", "zap")
				if float(o["t"]) > 0.35:
					o["dead"] = true
			"beam":
				if float(o["t"]) == 0.0:
					Sfx.play("zap", -2.0, 0.7)
					stage.shake_cam(5.0)
				o["t"] = float(o["t"]) + delta
				if float(o["t"]) < 0.4 and Rect2(0, float(o["y"]) - 12, W, 24).intersects(pr):
					stage.hit_player("isin", "zap")
				if float(o["t"]) > 0.55:
					o["dead"] = true
			"meteor":
				o["t"] = float(o["t"]) + delta * 1.4
				var k := minf(1.0, float(o["t"]))
				o["cx"] = lerpf(float(o["x"]), float(o["tx"]), k)
				o["cy"] = lerpf(float(o["y"]), 0.0, k)
				if k >= 1.0:
					o["dead"] = true
					Sfx.play("thunder")
					stage.impact(position + Vector2(float(o["tx"]), 0), 18.0, Color("6b4430"))
					if absf(px - float(o["tx"])) < 90.0 and stage.player.position.y > position.y - 140.0:
						stage.hit_player("gokta", "burn")
			"bird":
				o["x"] = float(o["x"]) - 460.0 * delta
				if Rect2(float(o["x"]) - 12, float(o["y"]) - 16, 24, 16).intersects(pr):
					stage.hit_player("guvercin", "carried")
				if float(o["x"]) < -60.0:
					o["dead"] = true
	objs = objs.filter(func(o): return not o.get("dead", false))


# ------------------------------------------------------------ çizim

func _draw() -> void:
	if not started:
		Art.text(self, Vector2(400, -420), "Burası fazla sessiz...", 24, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 480, true, 5, Art.INK)
		return
	if phase == "lift":
		_draw_lift()
	elif phase in ["clouds", "air", "outro", "land"]:
		_draw_abyss()
		for i in SLABS.size():
			_draw_slab(i)
	if pod_off.y > -650.0:
		_draw_evren()
	if orb_on:
		var op := orb + Vector2(0, sin(tt * 4.0) * 6.0)
		Art.circle(self, op, 30 + sin(tt * 6.0) * 4.0, Color(1.0, 0.5, 0.65, 0.25))
		Art.heart(self, op, 20, Color("e2445c"))
		Art.sparkle(self, op + Vector2(14, -14), 6.0, Color.WHITE)
	# fırlatılan kalpler
	for s in shots:
		Art.circle(self, s["p"], 24, Color(1, 0.5, 0.7, 0.2))
		Art.heart(self, s["p"], 16, Color("ff5c8a"))
	_draw_objs()


## Zemin havadayken: arena gün batımı gökyüzüne döner, bulutlar aşağı akar (yükseliyormuş gibi),
## en altta uzakta kalan şehrin ışıkları.
func _draw_abyss() -> void:
	var k := 1.0
	if phase == "land":
		k = 1.0 - clampf(phase_t / LAND_T, 0.0, 1.0)
	var top := Color("3b2a5c")
	var mid := Color("d9707a")
	var bot := Color("2a1f3d")
	draw_polygon(PackedVector2Array([Vector2(-40, -640), Vector2(W + 40, -640), Vector2(W + 40, -100), Vector2(-40, -100)]),
		PackedColorArray([Color(top, k), Color(top, k), Color(mid, k), Color(mid, k)]))
	draw_polygon(PackedVector2Array([Vector2(-40, -100), Vector2(W + 40, -100), Vector2(W + 40, 400), Vector2(-40, 400)]),
		PackedColorArray([Color(mid, k), Color(mid, k), Color(bot, k), Color(bot, k)]))
	# kalkışta bulutlar hızlı, havada yavaş akar
	var speed := 520.0 if phase == "land" else 90.0
	if phase == "land":
		speed = -speed
	for i in 14:
		var cx := fmod(float(i) * 211.0, W + 200.0) - 100.0
		var cy := fposmod(float(i) * 83.0 + tt * speed, 1040.0) - 640.0
		if Art.actor(self, "a_bulut", Vector2(cx, cy + 50.0), 1.0 if i % 2 == 0 else -1.0, 0.0, Vector2.ONE * (0.7 + 0.25 * (i % 4)), Color(1, 0.9, 0.92, (0.35 + 0.12 * (i % 4)) * k)):
			continue
		Art.ellipse(self, Vector2(cx, cy), 110, 26, Color(1, 0.82, 0.85, 0.35 * k))
		Art.ellipse(self, Vector2(cx + 40, cy - 12), 60, 20, Color(1, 0.9, 0.92, 0.3 * k))
	for i in 30:
		Art.circle(self, Vector2(fmod(float(i) * 97.0, W), 330.0 + fmod(float(i) * 31.0, 60.0)), 2.0, Color(1, 0.85, 0.5, 0.7 * k))


func _draw_slab(i: int) -> void:
	var s: Vector2 = SLABS[i]
	var y := _slab_y(i)
	if i == fall_i:
		if fall_t < SHAKE_T:
			s.x += sin(tt * 70.0) * 3.0
		else:
			# düşer, son yarım saniyede alttan geri yükselir
			var d := fall_t - SHAKE_T
			y += minf(900.0 * d * d, maxf(0.0, GONE_T - fall_t) * 1400.0)
	_draw_chunk(s.x, y, SLAB_W, i)
	if i == fall_i and fall_t < SHAKE_T:
		draw_rect(Rect2(s.x, y, SLAB_W, 40), Color(1, 0.45, 0.15, 0.45 + 0.25 * sin(tt * 24.0)))
		Art.text(self, Vector2(s.x, y + 31), "!   !   !", 33, Art.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, SLAB_W, true, 8, Art.INK)
	if phase in ["air", "outro"]:
		Art.ellipse(self, Vector2(s.x + SLAB_W * 0.5, y + 112), 50, 8, Color(1, 0.6, 0.3, 0.2 + 0.12 * sin(tt * 8.0 + i)))


## Yerden kopmuş kaldırım parçası: üstü arenadaki kaldırımın aynısı (taşlar, açık kenar),
## altı kırık: sarkan toprak, taşlar, kök ve demir çubuk.
func _draw_chunk(x: float, y: float, w: float, sd: int) -> void:
	var base := Color("a79eb0")
	var rr := RandomNumberGenerator.new()
	rr.seed = 7919 + sd * 131
	# kırık alt kenar: ortası sarkan, düzensiz toprak kütlesi
	var pts: Array = [Vector2(x, y + 40)]
	var n := 7
	for j in n + 1:
		var fx := float(j) / float(n)
		var mid := 1.0 - absf(fx - 0.5) * 2.0
		pts.append(Vector2(x + fx * w + rr.randf_range(-6, 6), y + 44.0 + mid * 50.0 + rr.randf_range(0, 22)))
	pts.append(Vector2(x + w, y + 40))
	Art.poly(self, pts, Color("5a3e2e"))
	Art.poly(self, [Vector2(x + 6, y + 40), Vector2(x + w - 6, y + 40), Vector2(x + w * 0.62, y + 70), Vector2(x + w * 0.3, y + 66)], Color("7a5540"))
	for j in 4:
		Art.circle(self, Vector2(x + 20.0 + rr.randf() * (w - 40.0), y + 52.0 + rr.randf() * 20.0), rr.randf_range(4, 8), Color("8b8494"))
	# sarkan kök ve demir çubuk
	var rx := x + w * rr.randf_range(0.2, 0.4)
	draw_polyline(PackedVector2Array([Vector2(rx, y + 60), Vector2(rx - 6, y + 82), Vector2(rx + 2, y + 104)]), Color("4a3226"), 3.0)
	var bx := x + w * rr.randf_range(0.6, 0.8)
	draw_line(Vector2(bx, y + 50), Vector2(bx + 8, y + 92), Color("7d5a4a"), 3.0)
	# üstü: arenadaki kaldırımla aynı taş dizisi
	draw_rect(Rect2(x, y, w, 40), base.darkened(0.22))
	draw_rect(Rect2(x, y, w, 6), base.lightened(0.18))
	var row := 0
	var yy := y + 6.0
	while yy < y + 39.0:
		var h := minf(22.0 + row * 4.0, y + 40.0 - yy)
		var sx := x - float(row % 2) * 30.0
		while sx < x + w:
			var l := maxf(sx, x)
			var r := minf(sx + 60.0, x + w)
			var c := base.lightened(rr.randf_range(-0.05, 0.06))
			if r - l > 6.0:
				draw_rect(Rect2(l + 1, yy + 1, r - l - 2, h - 2), c)
				draw_rect(Rect2(l + 3, yy + 2, r - l - 6, 2), c.lightened(0.12))
			sx += 60.0
		yy += h
		row += 1
	# kopma izi: yanlarda kırık kenar ve bir çatlak
	Art.poly(self, [Vector2(x, y + 6), Vector2(x + 8, y + 14), Vector2(x + 3, y + 26), Vector2(x + 9, y + 40), Vector2(x, y + 40)], Color("5a3e2e"))
	Art.poly(self, [Vector2(x + w, y + 4), Vector2(x + w, y + 40), Vector2(x + w - 2, y + 30), Vector2(x + w - 7, y + 18)], Color("5a3e2e"))
	var cx := x + w * rr.randf_range(0.35, 0.65)
	draw_polyline(PackedVector2Array([Vector2(cx, y + 6), Vector2(cx + 7, y + 18), Vector2(cx - 3, y + 28), Vector2(cx + 4, y + 40)]), base.darkened(0.45), 2.0)


## Kalkış: oyuncunun altındaki zemin kopar ve yükselir, yerinde karanlık bir çukur kalır.
func _draw_lift() -> void:
	var k := clampf((phase_t - 0.6) / 0.4, 0.0, 1.0)
	if k > 0.0:
		draw_rect(Rect2(lift_x, 0, LIFT_W, 160), Color(0.08, 0.05, 0.1, k))
		draw_rect(Rect2(lift_x, 0, LIFT_W, 10), Color(0.25, 0.17, 0.14, k))
	if phase_t < 0.6:
		# henüz kopmadı: kaldırımda parlayan çatlak çizgisi
		var a := 0.5 + 0.5 * sin(tt * 30.0)
		for ex in [lift_x, lift_x + LIFT_W]:
			draw_polyline(PackedVector2Array([Vector2(ex, 0), Vector2(ex + 6, 14), Vector2(ex - 4, 28), Vector2(ex + 3, 44)]), Color(1, 0.6, 0.3, a), 3.0)
		draw_line(Vector2(lift_x, 1), Vector2(lift_x + LIFT_W, 1), Color(1, 0.6, 0.3, a), 2.0)
		return
	_draw_chunk(lift_x, _lift_y(), LIFT_W, 9)
	# kopan parçadan dökülen toprak
	if phase_t > 0.6:
		for j in 6:
			var f := fposmod(phase_t * 1.6 + j * 0.17, 1.0)
			var dx := lift_x + 20.0 + fmod(j * 37.0, LIFT_W - 40.0)
			Art.circle(self, Vector2(dx, _lift_y() + 70.0 + f * 260.0), 4.0, Color(0.35, 0.24, 0.18, 1.0 - f))


## Ekranı kaplayan bulutlar ve "BOSS FIGHT" başlığı (ekran uzayında çizilir).
func _draw_clouds() -> void:
	if cloud_cv <= 0.0:
		return
	var vw := 1280.0
	var vh := 720.0
	var fill := clampf((cloud_cv - 0.55) / 0.45, 0.0, 1.0)
	cloud_node.draw_rect(Rect2(0, 0, vw, vh), Color(0.98, 0.86, 0.9, fill))
	for j in 35:
		var gx := float(j % 7) / 6.0
		var gy := float(j / 7) / 4.0
		var target := Vector2(gx * vw + fmod(j * 53.0, 80.0) - 40.0, gy * vh + fmod(j * 31.0, 60.0) - 30.0)
		var side := -1.0 if gx < 0.5 else 1.0
		var c := target + Vector2(side * (1.0 - cloud_cv) * (vw * 0.75 + j * 6.0), 0.0)
		var r := 150.0 + fmod(j * 41.0, 70.0)
		# üç boğumlu bulut: gölgeli alt, açık gövde, parlak tepe
		for lb in [Vector2(-0.55, 0.15), Vector2(0.55, 0.15), Vector2(0, -0.2)]:
			var lc: Vector2 = c + lb * r
			var lr := r * (0.62 if lb.y > 0.0 else 0.75)
			cloud_node.draw_circle(lc + Vector2(0, 14), lr, Color(0.9, 0.68, 0.78))
		for lb in [Vector2(-0.55, 0.15), Vector2(0.55, 0.15), Vector2(0, -0.2)]:
			var lc: Vector2 = c + lb * r
			var lr := r * (0.62 if lb.y > 0.0 else 0.75)
			cloud_node.draw_circle(lc, lr, Color(1.0, 0.88, 0.92))
			cloud_node.draw_circle(lc + Vector2(-lr * 0.25, -lr * 0.3), lr * 0.5, Color(1.0, 0.92, 0.95))
	if cloud_ta > 0.0:
		var ink := Color(Art.INK, cloud_ta)
		Art.text(cloud_node, Vector2(0, 340), "BOSS FIGHT", 112, Color(Color("e2445c"), cloud_ta), HORIZONTAL_ALIGNMENT_CENTER, vw, true, 12, ink)
		Art.text(cloud_node, Vector2(0, 410), "(Aşk Her Şeyi Yener mi?)", 40, Color(1, 1, 1, cloud_ta), HORIZONTAL_ALIGNMENT_CENTER, vw, true, 8, ink)


## Evren: uçan kontrol kapsülünde laboratuvar önlüklü mühendis.
func lights(l: Isik) -> void:
	if not started:
		return
	if pod_off.y > -650.0:
		var c := position + POD + pod_off
		l.spot(c, 230.0, Color("7fd8ff"), 0.6)
		for s in [-90.0, 90.0]:
			l.spot(c + Vector2(s, 144), 90.0, Color("ff9a3c"), 0.9 + 0.1 * sin(tt * 30.0 + s))
	if orb_on:
		l.spot(position + orb, 170.0, Color("ff6a8e"), 0.95)
	for s in shots:
		l.spot(position + (s["p"] as Vector2), 110.0, Color("ff6a8e"), 0.9)
	for o in objs:
		if float(o["warn"]) > 0.0:
			continue
		if o["k"] == "bolt":
			for i in 5:
				l.spot(position + Vector2(float(o["x"]), -480.0 + i * 120.0), 190.0, Color("fff3a0"), 1.0)
		elif o["k"] == "beam":
			for i in 7:
				l.spot(position + Vector2(100.0 + i * 180.0, float(o["y"])), 170.0, Color("ff7a8a"), 0.9)
		elif o["k"] == "meteor" and o.has("cx"):
			l.spot(position + Vector2(float(o["cx"]), float(o["cy"])), 230.0, Color("ff8a3c"), 1.0)


func _draw_evren() -> void:
	var c := _pod() + Vector2(0, sin(tt * 1.3) * 10.0)
	c += Vector2(randf_range(-6, 6), randf_range(-6, 6)) * (hurt_t / 0.6)
	var px := stage.player.position.x - position.x
	var face := -1.0 if px < c.x else 1.0
	# cam kubbe
	Art.circle(self, c + Vector2(0, -20), 88, Color(0.7, 0.9, 1.0, 0.18))
	Art.ring(self, c + Vector2(0, -20), 88, Color(0.8, 0.95, 1.0, 0.5), 4)
	var mad := phase in ["lift", "air"] or got >= 3
	var look := {"facing": face, "hair_style": "short", "hair": Color("a7adb6"), "shirt": Color("eef0f2"), "outfit": "lab", "inner": Color("2f6f7a"), "extra": ["gozluk"],
		"pants": Color("3a3f4b"), "shoe": Color("2b2b33"), "phase": tt * 2.0,
		"angry": mad and hurt_t <= 0.0 and open_t <= 0.0, "shock": hurt_t > 0.0 or open_t > 0.0 or finale, "pose": "up" if phase == "outro" else "normal"}
	Art.xform(self, c + Vector2(0, 8), 0.0, Vector2(1.6, 1.6))
	Art.person(self, look)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	# kapsül gövdesi ve kontrol paneli (bacakları örter)
	if not Art.actor(self, "h_kapsul", c + Vector2(0, 146), 1.0, sin(tt * 0.9) * 0.03):
		Art.ellipse(self, c + Vector2(0, 70), 150, 46, Color("3c4250"))
		Art.ellipse(self, c + Vector2(0, 58), 150, 30, Color("5a6272"))
	draw_rect(Rect2(c.x - 60, c.y + 62, 120, 26), Color("1c2028"))
	for i in 4:
		var on := int(tt * 4.0 + i) % 3 == 0
		Art.circle(self, c + Vector2(-42 + i * 28, 75), 5, Color("ff5050") if mad and on else Color("5ad0ff"))
	Art.text(self, c + Vector2(-150, 110), "EVREN ROBOTİK", 14, Color("d8e0ea"), HORIZONTAL_ALIGNMENT_CENTER, 300, true, 4)
	# itici alevleri
	for s in [-1.0, 1.0]:
		var fl := 26.0 + sin(tt * 30.0 + s) * 8.0
		Art.poly(self, [c + Vector2(s * 90 - 14, 128), c + Vector2(s * 90 + 14, 128), c + Vector2(s * 90, 128 + fl)], Color("ffb347"))
	if phase == "air":
		var m := c + Vector2(0, 40)
		if open_t > 0.0 or finale:
			# ısınan kapsülden çıkan duman
			for i in 5:
				var f := fposmod(tt * 0.9 + i * 0.2, 1.0)
				Art.circle(self, m + Vector2(-90 + i * 45, 10.0 - f * 130.0), 10 + i % 3 * 4, Color(0.25, 0.2, 0.28, 0.6 * (1.0 - f)))
		else:
			Art.circle(self, m, 170, Color(0.4, 0.8, 1.0, 0.12))
			Art.ring(self, m, 170, Color(0.55, 0.9, 1.0, 0.6 + 0.2 * sin(tt * 5.0)), 6)
	# 1. fazda toplanan kalpler
	if phase == "collect":
		for i in GOAL:
			Art.heart(self, c + Vector2(-80 + i * 40, 174), 12, Color("e2445c") if i < got else Color(1, 1, 1, 0.15))


## Can çubuğu ve kalp sayacı: HUD katmanında çizilir ki ışık efekti rengini bozmasın.
func hud(ci: CanvasItem) -> void:
	if phase != "air":
		return
	var hot := open_t > 0.0 or finale
	var blink := int(tt * 5.0) % 2 == 0
	var r := Rect2(384, 664, 512, 40)
	Art.panel(ci, r, Art.PANEL, Art.YELLOW if hot and blink else Art.PANEL_LINE)
	Art.text(ci, r.position + Vector2(14, 28), "EVREN", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in ROUNDS * ROUND_HP:
		var seg := Rect2(r.position + Vector2(102 + i * 32 + i / ROUND_HP * 8, 12), Vector2(28, 16))
		ci.draw_rect(seg, Color(1, 1, 1, 0.14))
		if i < hp:
			ci.draw_rect(seg, Color("e2445c"))
			ci.draw_rect(Rect2(seg.position, Vector2(28, 4)), Color("ff8fa3"))
	Art.panel(ci, Rect2(16, 664, MAX_AMMO * 30.0 + 20.0, 40), Art.PANEL, Art.YELLOW if hot and blink else Art.PANEL_LINE)
	var have := give if finale else ammo
	for i in MAX_AMMO:
		Px.icon(ci, "heart" if i < have else "heart_empty", Vector2(41 + i * 30, 684), 3.0)
	if ci.tip_t >= 4.5:
		var key: String = Game.label("throw")
		var msg := "SON DARBE!  %s: kalbini at" % key if finale else ("KALKAN DÜŞTÜ!  %s: kalp at" % key if hot else "Kalkan açık: kaç ve kalp topla")
		Art.text(ci, Vector2(0, 650), msg, 22, Art.YELLOW if hot else Color("a9e4ff"), HORIZONTAL_ALIGNMENT_CENTER, 1280, true, 6, Art.INK)


func _draw_objs() -> void:
	for o in objs:
		var warn := float(o["warn"]) > 0.0
		match o["k"]:
			"piano":
				var k := clampf(1.0 - float(o["warn"]), 0.0, 1.0) if warn else 1.0
				if phase == "collect":
					Art.ellipse(self, Vector2(float(o["x"]), 2), 70 * (0.3 + 0.7 * k), 10, Color(0, 0, 0, 0.2 + 0.3 * k))
				elif warn:
					draw_line(Vector2(float(o["x"]), -700), Vector2(float(o["x"]), 200), Color(1, 0.4, 0.4, 0.25 * k), 6.0)
				if not warn:
					var p := Vector2(float(o["x"]), float(o["y"]))
					if Art.actor(self, "h_piyano", p - Vector2(0, 10), 1.0, sin(tt * 9.0) * 0.06):
						continue
					Art.rrect(self, Rect2(p.x - 60, p.y - 90, 120, 72), 8, Color("231c26"))
					draw_rect(Rect2(p.x - 54, p.y - 50, 108, 14), Color("f5f0e6"))
			"bolt":
				var x: float = o["x"]
				if warn:
					var a := 0.45 + 0.3 * sin(tt * 30.0)
					draw_line(Vector2(x, -600), Vector2(x, 200), Color(1, 1, 0.5, a), 4.0)
				else:
					var pts := PackedVector2Array()
					for i in 9:
						pts.append(Vector2(x + (randf_range(-18, 18) if i > 0 and i < 8 else 0.0), -600.0 + i * 100.0))
					draw_polyline(pts, Color(1, 1, 0.7), 8.0, true)
					draw_polyline(pts, Color.WHITE, 3.0, true)
			"beam":
				var y: float = o["y"]
				var fade := clampf((0.55 - float(o["t"])) / 0.15, 0.0, 1.0)
				if warn:
					draw_line(Vector2(0, y), Vector2(W, y), Color(1, 0.35, 0.4, 0.7 + 0.3 * sin(tt * 26.0)), 6.0)
				else:
					draw_rect(Rect2(0, y - 18, W, 36), Color(1, 0.35, 0.45, 0.4 * fade))
					draw_rect(Rect2(0, y - 12, W, 24), Color(1, 0.55, 0.6, fade))
					draw_rect(Rect2(0, y - 4, W, 8), Color(1, 1, 1, fade))
				for ex in [16.0, W - 16.0]:
					Art.circle(self, Vector2(ex, y), 18, Color("2b2f3a"))
					Art.circle(self, Vector2(ex, y), 9, Color("ff5050"))
			"meteor":
				Art.ellipse(self, Vector2(float(o["tx"]), 2), 90, 12, Color(1, 0.4, 0.2, 0.25))
				if not warn and o.has("cx"):
					var mp := Vector2(float(o["cx"]), float(o["cy"]))
					Art.circle(self, mp, 44, Color(1, 0.6, 0.2, 0.35))
					if Art.actor(self, "h_gokta", mp + Vector2(0, 30).rotated(tt * 6.0), 1.0, tt * 6.0):
						continue
					Art.circle(self, mp, 28, Color("8a5a3b"))
			"bird":
				if not warn:
					var bp := Vector2(float(o["x"]), float(o["y"]))
					if Art.actor(self, "h_guvercin", bp + Vector2(0, 6), -1.0, 0.0, Vector2(1.0, 1.0 if int(tt * 14.0) % 2 == 0 else 0.72)):
						continue
					Art.ellipse(self, bp + Vector2(0, -8), 13, 8, Color("8e929c"))
					Art.circle(self, bp + Vector2(-11, -13), 6, Color("5f6b7a"))
					var wy := -24.0 if int(tt * 14.0) % 2 == 0 else 4.0
					Art.poly(self, [bp + Vector2(-6, -10), bp + Vector2(6, -10), bp + Vector2(4, wy)], Color("b7bcc6"))
