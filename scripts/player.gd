class_name Player
extends Node2D
## Kahramanımız. Fizik elle yazıldı: düz zemin + çukurlar.

const GRAV := 1900.0
const SHIRT := Color("f08a3c")
const PANTS := Color("34507a")
const HAIR := Color("3b2a20")

var stage: Stage
var vel := Vector2.ZERO
var on_ground := true
var ducking := false
var facing := 1.0
var alive := true
var control := true
var auto_walk := false
var sleeping := false
var bouquet := false
var outfit := "pijama"
var invuln := 0.0
var in_hole := false
var hole: Dictionary = {}
var fell_reported := false
var phase := 0.0
var swing := 0.0
var pose := "normal"
var shock := 0.0

# ölüm animasyonu
var death_style := ""
var dt := 0.0
var rot := 0.0
var rot_target := 0.0
var body_y := -56.0
var body_y_target := -56.0
var sq := Vector2.ONE
var sq_target := Vector2.ONE
var spin := 0.0
var gone := false
var tint := Color.WHITE
var auto_jump_t := 1.0
# canlıyken animasyon: esneme/sıkışma, eğilme, göz kırpma, nefes
var anim_sq := Vector2.ONE
var lean := 0.0
var blink_t := 2.0
var life_t := 0.0
# affedici zıplama: kenardan sonra kısa süre (coyote) ve erken basılan tuşu hatırlama (buffer)
const COYOTE := 0.1
const BUFFER := 0.13
var coyote_t := 0.0
var buffer_t := 0.0
# platform hareketleri
const SLIDE_TIME := 0.5
const SLIDE_SPEED := 460.0
var slide_t := 0.0
var wall_side := 0
var wall_dir := 0
var wall_coyote := 0.0
var wall_slide := false
var wj_lock := 0.0
# Aşk Atılımı: havada bir kez, yerde bekleme süresiyle
const DASH_TIME := 0.16
const DASH_SPEED := 780.0
const DASH_CD := 0.9
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1.0
var air_dash := true
## Atılım izi: {p, o, s, r, by, t}
var ghosts: Array = []
var ghost_t := 0.0
var riding = null
var stuck_t := 0.0
var stuck_x := 0.0


func hitbox() -> Rect2:
	var h := 50.0 if ducking else 112.0
	return Rect2(position.x - 15.0, position.y - h, 30.0, h)


func chest() -> Vector2:
	return position + Vector2(0, -30.0 if ducking else -70.0)


func _physics_process(delta: float) -> void:
	if not alive:
		_dead_update(delta)
		queue_redraw()
		return
	invuln = maxf(0.0, invuln - delta)
	shock = maxf(0.0, shock - delta)
	life_t += delta
	blink_t -= delta
	if blink_t < -0.12:
		blink_t = randf_range(1.8, 4.2)
	anim_sq = anim_sq.lerp(Vector2.ONE, 1.0 - exp(-11.0 * delta))
	var lean_target := 0.0
	if on_ground:
		lean_target = clampf(vel.x / 270.0, -1.2, 1.2) * 0.07
	else:
		lean_target = clampf(vel.x / 270.0, -1.2, 1.2) * 0.04 + clampf(vel.y / 900.0, -1.0, 1.0) * 0.05 * facing
	lean = lerpf(lean, lean_target, 1.0 - exp(-10.0 * delta))
	modulate.a = 0.45 if invuln > 0.0 and int(invuln * 12.0) % 2 == 0 else 1.0
	if sleeping:
		queue_redraw()
		return

	var dir := 0.0
	var want_jump := false
	if control:
		dir = Input.get_axis("left", "right")
		want_jump = Input.is_action_just_pressed("jump")
		if Game.debug_auto:
			dir = 1.0
			auto_jump_t -= delta
			if auto_jump_t <= 0.0:
				want_jump = true
				auto_jump_t = randf_range(0.4, 1.4)
	elif auto_walk:
		dir = 1.0
	var want_dash := control and Input.is_action_just_pressed("dash")
	if Game.debug_auto and want_jump and randf() < 0.3:
		want_dash = true
	if Game.modifier == "ters" and control:
		dir = -dir
	if Game.debug_auto and control:
		# test oyuncusu: takılırsa ileri ışınla
		stuck_t = stuck_t + delta if absf(position.x - stuck_x) < 4.0 else 0.0
		if absf(position.x - stuck_x) >= 4.0:
			stuck_x = position.x
		if stuck_t > 0.7:
			stuck_t = 0.0
			position += Vector2(420.0, -420.0)
			vel = Vector2.ZERO
			in_hole = false
			hole = {}

	# kayma: koşarken eğil
	slide_t = maxf(0.0, slide_t - delta)
	if control and on_ground and not in_hole and slide_t <= 0.0 and absf(vel.x) > 170.0 and Input.is_action_just_pressed("duck"):
		slide_t = SLIDE_TIME
		vel.x = signf(vel.x) * SLIDE_SPEED
		stage.burst(position, "dust", 8, Color.WHITE, Vector2(-signf(vel.x) * 0.6, 0))
		Sfx.play("whirr", -10.0, 1.8)
	var low_ceiling := not can_stand()
	ducking = on_ground and not in_hole and (slide_t > 0.0 or low_ceiling or (control and Input.is_action_pressed("duck")))

	var spd := 270.0 * (1.15 if Game.has_charm("kahve") else 1.0)
	if ducking:
		spd *= 0.3
	var acc := 2600.0 if on_ground else 1500.0
	if Game.modifier == "kaygan" and on_ground:
		acc = 700.0
	wj_lock = maxf(0.0, wj_lock - delta)
	if slide_t > 0.0:
		vel.x = move_toward(vel.x, 0.0, 420.0 * delta)
	elif wj_lock <= 0.0:
		vel.x = move_toward(vel.x, dir * spd, acc * delta)
	if Game.modifier == "ruzgar" and not on_ground:
		vel.x += 260.0 * delta
	if dir != 0.0 and wj_lock <= 0.0 and slide_t <= 0.0:
		facing = signf(dir)
	_update_dash(delta, want_dash, dir, low_ceiling)

	if on_ground:
		coyote_t = COYOTE
	else:
		coyote_t = maxf(0.0, coyote_t - delta)
	if wall_side != 0 and not on_ground:
		wall_coyote = 0.12
		wall_dir = wall_side
	else:
		wall_coyote = maxf(0.0, wall_coyote - delta)
	if want_jump:
		buffer_t = BUFFER
	else:
		buffer_t = maxf(0.0, buffer_t - delta)
	if in_hole and coyote_t > 0.0 and buffer_t > 0.0 and position.y < Stage.GROUND + 28.0:
		# çukura yeni girdi: son anda zıplamaya izin ver
		in_hole = false
		hole = {}
	var jump_v := -720.0 * (1.12 if Game.has_charm("yay") else 1.0)
	if Game.modifier == "hafif":
		jump_v *= 1.12
	if buffer_t > 0.0 and coyote_t > 0.0 and not in_hole and not low_ceiling:
		buffer_t = 0.0
		coyote_t = 0.0
		slide_t = 0.0
		vel.y = jump_v
		on_ground = false
		riding = null
		anim_sq = Vector2(0.8, 1.22)
		stage.burst(position, "dust", 5, Color.WHITE, Vector2(-facing * 0.4, 0))
		Sfx.play("jump")
	elif buffer_t > 0.0 and wall_coyote > 0.0 and not on_ground and not in_hole:
		# duvardan zıplama: duvarın tersine sek
		buffer_t = 0.0
		wall_coyote = 0.0
		vel = Vector2(-wall_dir * 340.0, jump_v * 0.96)
		facing = -wall_dir
		wj_lock = 0.17
		anim_sq = Vector2(0.85, 1.18)
		stage.burst(position + Vector2(wall_dir * 14.0, -50), "dust", 6, Color.WHITE, Vector2(-wall_dir * 0.6, 0))
		Sfx.play("jump", 0.0, 1.15)
	var grav := GRAV * (0.8 if Game.modifier == "hafif" else 1.0)
	if control and vel.y < 0.0 and not Input.is_action_pressed("jump") and not Game.debug_auto:
		vel.y += grav * 0.9 * delta
	# tepe asılması: zıplama tutulurken en üst noktada kısa süre hafifler, nişan almak kolaylaşır
	if absf(vel.y) < 80.0 and not on_ground and control and Input.is_action_pressed("jump"):
		grav *= 0.55
	vel.y += grav * delta
	if dash_t > 0.0:
		vel = Vector2(dash_dir * DASH_SPEED, 0.0)
	if Game.has_charm("pelerin") and control and vel.y > 140.0 and Input.is_action_pressed("jump"):
		vel.y = 140.0
	# duvarda kayarak inme
	if wall_side != 0 and not on_ground and vel.y > 170.0 and dir == wall_side:
		vel.y = 170.0
		wall_slide = true
	else:
		wall_slide = false

	var prev_y := position.y
	var fall_v := vel.y
	var was_ground := on_ground
	var g := Stage.GROUND
	# yatay hareket + duvarlar
	position.x += vel.x * delta
	position.x = clampf(position.x, stage.min_x, stage.max_x)
	if not in_hole:
		_collide_x()
	# dikey hareket + platformlar
	position.y += vel.y * delta
	on_ground = false
	riding = null
	if in_hole:
		position.x = clampf(position.x, float(hole["x0"]) + 16.0, float(hole["x1"]) - 16.0)
		if position.y > g + 170.0 and not fell_reported:
			fell_reported = true
			stage.fell_in_hole(hole)
	else:
		_collide_y(prev_y)
		if not on_ground and position.y >= g:
			var h := stage.hole_at(position.x)
			if not h.is_empty() and prev_y <= g + 2.0:
				in_hole = true
				hole = h
				fell_reported = false
			else:
				position.y = g
				vel.y = 0.0
				on_ground = true
	if on_ground and not was_ground:
		_landed(fall_v)
	_update_wall()

	if on_ground and absf(vel.x) > 20.0 and slide_t <= 0.0:
		phase += delta * absf(vel.x) / 21.0
		swing = move_toward(swing, 1.0, delta * 6.0)
	else:
		swing = move_toward(swing, 0.0, delta * 6.0)
	queue_redraw()


func _landed(fall_v: float) -> void:
	if fall_v > 400.0:
		Sfx.play("land", -6.0)
		var hard := clampf((fall_v - 400.0) / 900.0, 0.0, 1.0)
		anim_sq = Vector2(1.12 + 0.18 * hard, 0.86 - 0.14 * hard)
		stage.burst(position, "dust", 7)
		if fall_v > 1100.0:
			stage.shake_cam(3.0)


## Katı bloklar: yanlardan it.
func _collide_x() -> void:
	var hb := hitbox()
	for b in stage.geo.blocks:
		if b["type"] != "solid":
			continue
		var r: Rect2 = b["r"]
		if not hb.intersects(r):
			continue
		if hb.get_center().x < r.get_center().x:
			position.x = r.position.x - 15.0 - 0.01
		else:
			position.x = r.end.x + 15.0 + 0.01
		if signf(vel.x) == signf(r.get_center().x - position.x):
			vel.x = 0.0
		if slide_t > 0.0:
			slide_t = 0.0
		dash_t = 0.0
		hb = hitbox()


## Katı bloklar üstten/alttan, tek yönlü ve zıplatan platformlar sadece üstten.
func _collide_y(prev_y: float) -> void:
	var hb := hitbox()
	for b in stage.geo.blocks:
		var r: Rect2 = b["r"]
		var top := r.position.y
		var x_over := hb.position.x < r.end.x - 1.0 and hb.end.x > r.position.x + 1.0
		if not x_over:
			continue
		if b["type"] == "solid":
			if not hb.intersects(r):
				continue
			if vel.y >= 0.0 and prev_y <= top + 6.0:
				_land_on(b, top)
			elif vel.y < 0.0:
				# köşe düzeltme: kafa kenara az değdiyse durdurma, yana kaydır
				var left := hb.end.x - r.position.x
				var right := r.end.x - hb.position.x
				if minf(left, right) <= 12.0:
					position.x += -left - 0.5 if left < right else right + 0.5
				else:
					position.y = r.end.y + hb.size.y + 0.01
					vel.y = 0.0
			hb = hitbox()
		else:
			if vel.y >= 0.0 and prev_y <= top + 1.0 and position.y >= top:
				if b["type"] == "bounce":
					position.y = top
					vel.y = -1150.0
					on_ground = false
					anim_sq = Vector2(0.75, 1.3)
					b["squish"] = 1.0
					Sfx.play("squeak", -2.0, 0.7)
					stage.burst(position, "star", 5, Art.YELLOW)
					return
				_land_on(b, top)
				hb = hitbox()


func _land_on(b: Dictionary, top: float) -> void:
	position.y = top
	vel.y = 0.0
	on_ground = true
	if b.has("mv"):
		riding = b


## Ayağa kalkacak yer var mı (üstte alçak pano yok mu)?
func can_stand() -> bool:
	var r := Rect2(position.x - 14.0, position.y - 112.0, 28.0, 110.0)
	for b in stage.geo.blocks:
		if b["type"] == "solid" and r.intersects(b["r"]):
			return false
	return true


func _update_wall() -> void:
	wall_side = 0
	if on_ground or in_hole:
		return
	var hb := hitbox()
	var probe_r := Rect2(hb.end.x, hb.position.y + 10.0, 3.0, hb.size.y - 30.0)
	var probe_l := Rect2(hb.position.x - 3.0, hb.position.y + 10.0, 3.0, hb.size.y - 30.0)
	for b in stage.geo.blocks:
		if b["type"] != "solid" or not b.get("climb", true):
			continue
		if probe_r.intersects(b["r"]):
			wall_side = 1
		elif probe_l.intersects(b["r"]):
			wall_side = -1


func _update_dash(delta: float, want: bool, dir: float, low_ceiling: bool) -> void:
	dash_cd = maxf(0.0, dash_cd - delta)
	if on_ground or wall_side != 0:
		air_dash = true
	if want and dash_cd <= 0.0 and not in_hole and not low_ceiling and (on_ground or air_dash):
		dash_t = DASH_TIME
		dash_cd = DASH_CD
		dash_dir = signf(dir) if dir != 0.0 else facing
		facing = dash_dir
		air_dash = on_ground
		slide_t = 0.0
		ducking = false
		riding = null
		anim_sq = Vector2(1.35, 0.78)
		ghost_t = 0.0
		stage.burst(position + Vector2(0, -50), "heart", 7, Color("ff7a9c"), Vector2(-dash_dir * 0.8, 0))
		stage.shake_cam(2.0)
		Sfx.play("dash")
	elif dash_t > 0.0:
		dash_t -= delta
		if dash_t <= 0.0:
			vel.x = dash_dir * 330.0
	if dash_t > 0.0:
		ghost_t -= delta
		if ghost_t <= 0.0:
			ghost_t = 0.045
			ghosts.append({"p": position, "f": facing, "ph": phase, "t": 0.0})
	for g in ghosts:
		g["t"] = float(g["t"]) + delta
	ghosts = ghosts.filter(func(g): return float(g["t"]) < 0.32)


## Bir şeyin kafasına basınca sek.
func stomp() -> void:
	stage.add_luck(0.15)
	air_dash = true
	vel.y = -820.0 if Input.is_action_pressed("jump") or Game.debug_auto else -620.0
	on_ground = false
	anim_sq = Vector2(1.25, 0.8)
	invuln = maxf(invuln, 0.15)
	Sfx.play("pop", 0.0, 0.8)
	stage.burst(position, "star", 6, Color.WHITE)


func leave_hole(x: float, up: float = -900.0) -> void:
	in_hole = false
	hole = {}
	position = Vector2(x, Stage.GROUND - 2.0)
	vel = Vector2(0, up)
	on_ground = false


func die(style: String, data: Dictionary = {}) -> void:
	alive = false
	control = false
	death_style = style
	dt = 0.0
	ducking = false
	modulate.a = 1.0
	match style:
		"squash":
			sq_target = Vector2(1.8, 0.2)
			vel = Vector2.ZERO
		"launch", "sneeze":
			vel = data.get("v", Vector2(-300, -900))
			spin = data.get("spin", 8.0)
		"trip":
			rot_target = facing * PI * 0.5
			body_y_target = -17.0
			vel = Vector2(facing * 160.0, -150.0)
			on_ground = false
		"slip":
			vel = Vector2(facing * 140.0, -520.0)
			rot_target = -facing * PI * 0.5
			body_y_target = -17.0
			on_ground = false
		"sleep":
			sleeping = true
		"fall":
			pass
		"zap":
			vel = Vector2.ZERO
		"hidden":
			gone = true
		"carried":
			vel = Vector2(-50, -170)
		"swell":
			sq_target = Vector2(1.5, 1.3)
			tint = Color(1.0, 0.72, 0.72)
		"burn":
			tint = Color(0.26, 0.22, 0.22)
			sq_target = Vector2(1.3, 0.55)
	queue_redraw()


func _dead_update(delta: float) -> void:
	dt += delta
	sq = sq.lerp(sq_target, 1.0 - exp(-14.0 * delta))
	body_y = lerpf(body_y, body_y_target, 1.0 - exp(-12.0 * delta))
	match death_style:
		"launch", "sneeze":
			vel.y += GRAV * 0.8 * delta
			position += vel * delta
			rot += spin * delta
		"fall":
			vel.y += GRAV * delta
			position.y += vel.y * delta
			modulate.a = maxf(0.0, 1.0 - (position.y - Stage.GROUND - 150.0) / 200.0)
		"carried":
			position += vel * delta
			vel.y -= 40.0 * delta
		"sleep", "hidden", "squash", "swell", "burn":
			pass
		_:
			if death_style == "zap":
				if dt < 1.0:
					return
				tint = Color(0.24, 0.2, 0.2)
				rot_target = facing * PI * 0.5
				body_y_target = -17.0
			rot = lerp_angle(rot, rot_target, 1.0 - exp(-11.0 * delta))
			if not on_ground:
				vel.y += GRAV * delta
				position += vel * delta
				if position.y >= Stage.GROUND:
					position.y = Stage.GROUND
					vel = Vector2.ZERO
					on_ground = true
			else:
				vel.x = move_toward(vel.x, 0.0, 600.0 * delta)
				position.x += vel.x * delta


func _draw_shadow() -> void:
	if in_hole:
		return
	var h := clampf(Stage.GROUND - position.y, 0.0, 400.0)
	var k := 1.0 - h / 400.0
	Art.ellipse(self, Vector2(0, Stage.GROUND - position.y + 2.0), 26.0 * (0.5 + 0.5 * k), 6.0 * (0.5 + 0.5 * k), Color(0, 0, 0, 0.18 * k))
	# güneşin yönüne uzanan silüet gölge: karakter yere yatırılıp eğilerek çizilir
	var gl := stage.golge
	if stage.floors.is_empty() and h < 260.0 and gl.strength > 0.05 and not ducking and not stage.is_over_pit(position.x):
		var o := Vector2(gl.slope.x, minf(gl.slope.y, 0.3))
		Art.cur_xf = Transform2D(Vector2(1, 0), -o, Vector2(0, Stage.GROUND - position.y + 1.0) + o * (h + 56.0))
		Art.person(self, {"facing": facing, "phase": phase, "swing": swing, "hair_style": "short", "air": not on_ground, "outfit": outfit,
			"tint": Color(0.05, 0.02, 0.12, gl.strength * 1.1 * k)})
		Art.xform(self, Vector2.ZERO)


func _draw() -> void:
	if gone:
		return
	var s := sq
	var r := rot
	var by := body_y
	if alive and not sleeping:
		_draw_shadow()
		s = anim_sq
		if on_ground and swing < 0.2 and not ducking:
			s.y *= 1.0 + sin(life_t * 2.6) * 0.012
		by -= absf(sin(phase)) * 3.0 * swing
		r = lean
	for g in ghosts:
		var gk := 1.0 - float(g["t"]) / 0.32
		Art.xform(self, (g["p"] as Vector2) - position + Vector2(0, -56), 0.0, Vector2(1.1, 0.95))
		Art.person(self, {"facing": g["f"], "phase": g["ph"], "swing": 1.0, "hair_style": "short", "air": true, "outfit": outfit,
			"tint": Color(3.0, 0.9, 1.5, 0.4 * gk)})
	if ducking:
		s = Vector2(1.12, 0.55)
		if slide_t > 0.0:
			s = Vector2(1.3, 0.48)
			r = -facing * 0.25
	if sleeping:
		r = -PI * 0.5
		by = -17.0
	Art.xform(self, Vector2(0, by * s.y), r, s)
	if death_style == "zap" and dt < 1.0 and int(dt * 14.0) % 2 == 0:
		Art.skeleton(self)
	else:
		Art.person(self, {
			"robot": true, "facing": facing, "phase": phase, "swing": swing,
			"shirt": SHIRT, "pants": PANTS, "hair": HAIR,
			"air": not on_ground and alive and not in_hole,
			"dead": not alive and death_style != "sleep",
			"sleep": sleeping,
			"shock": shock > 0.0 or in_hole,
			"bouquet": bouquet,
			"pose": "up" if in_hole or wall_slide else pose,
			"tint": tint,
			"outfit": outfit,
			"look": Game.look[outfit] if Game.look.has(outfit) else "",
			"cape": Game.has_charm("pelerin"),
			"blink": alive and blink_t < 0.0 and shock <= 0.0,
		})
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)

	var tt := Time.get_ticks_msec() / 1000.0
	if alive and stage.shield:
		# şans kalkanı: çevresinde dönen uğur ışıkları
		var sc := Vector2(0, -28.0 if ducking else -58.0)
		Art.ring(self, sc, 62.0 + sin(tt * 5.0) * 2.0, Color(1.0, 0.85, 0.4, 0.35), 3)
		for i in 5:
			var a := tt * 2.6 + i * TAU / 5.0
			Art.sparkle(self, sc + Vector2(cos(a) * 60.0, sin(a) * 60.0), 5.0 + sin(tt * 8.0 + i) * 2.0, Color("ffe28a"))
	if sleeping:
		for i in 3:
			var k := fmod(tt * 0.6 + i * 0.33, 1.0)
			Art.text(self, Vector2(-30 + k * 30.0 + i * 6.0, -60 - k * 60.0), "z", 18 + i * 5, Color(1, 1, 1, 1.0 - k), HORIZONTAL_ALIGNMENT_LEFT, -1, true, 4)
	if death_style == "carried":
		for i in 6:
			var a := tt * 3.0 + i * 1.05
			var bp := Vector2(cos(a) * 34.0, -70.0 + sin(a) * 20.0 - 40.0)
			Art.ellipse(self, bp, 10, 6, Color("8e929c"))
			Art.circle(self, bp + Vector2(8, -4), 4.5, Color("5f6b7a"))
			var wy := -8.0 if int(tt * 16.0 + i) % 2 == 0 else 6.0
			Art.poly(self, [bp + Vector2(-5, -2), bp + Vector2(5, -2), bp + Vector2(-2, wy - 6)], Color("b7bcc6"))
	if death_style == "burn":
		for i in 4:
			var k := fmod(tt * 0.5 + i * 0.25, 1.0)
			Art.circle(self, Vector2(sin(i * 2.0) * 12.0, -40.0 - k * 90.0), 8.0 + k * 14.0, Color(0.3, 0.3, 0.3, 0.5 * (1.0 - k)))
