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
	ducking = control and on_ground and not in_hole and Input.is_action_pressed("duck")

	var spd := 270.0 * (1.15 if Game.has_charm("kahve") else 1.0)
	if ducking:
		spd *= 0.3
	var acc := 2600.0 if on_ground else 1500.0
	vel.x = move_toward(vel.x, dir * spd, acc * delta)
	if dir != 0.0:
		facing = signf(dir)

	if on_ground:
		coyote_t = COYOTE
	else:
		coyote_t = maxf(0.0, coyote_t - delta)
	if want_jump:
		buffer_t = BUFFER
	else:
		buffer_t = maxf(0.0, buffer_t - delta)
	if in_hole and coyote_t > 0.0 and buffer_t > 0.0 and position.y < Stage.GROUND + 28.0:
		# çukura yeni girdi: son anda zıplamaya izin ver
		in_hole = false
		hole = {}
	if buffer_t > 0.0 and coyote_t > 0.0 and not in_hole:
		buffer_t = 0.0
		coyote_t = 0.0
		vel.y = -720.0 * (1.12 if Game.has_charm("yay") else 1.0)
		on_ground = false
		anim_sq = Vector2(0.8, 1.22)
		stage.burst(position, "dust", 5, Color.WHITE, Vector2(-facing * 0.4, 0))
		Sfx.play("jump")
	if control and vel.y < 0.0 and not Input.is_action_pressed("jump") and not Game.debug_auto:
		vel.y += GRAV * 0.9 * delta
	vel.y += GRAV * delta

	var prev_y := position.y
	position += vel * delta
	var g := Stage.GROUND
	if in_hole:
		position.x = clampf(position.x, float(hole["x0"]) + 16.0, float(hole["x1"]) - 16.0)
		if position.y > g + 170.0 and not fell_reported:
			fell_reported = true
			stage.fell_in_hole(hole)
	elif position.y >= g:
		var h := stage.hole_at(position.x)
		if not h.is_empty() and prev_y <= g + 2.0:
			in_hole = true
			hole = h
			on_ground = false
			fell_reported = false
		else:
			if not on_ground and vel.y > 400.0:
				Sfx.play("land", -6.0)
				var hard := clampf((vel.y - 400.0) / 900.0, 0.0, 1.0)
				anim_sq = Vector2(1.12 + 0.18 * hard, 0.86 - 0.14 * hard)
				stage.burst(Vector2(position.x, g), "dust", 7)
				if vel.y > 1100.0:
					stage.shake_cam(3.0)
			position.y = g
			vel.y = 0.0
			on_ground = true
	else:
		on_ground = false
	position.x = clampf(position.x, stage.min_x, stage.max_x)

	if on_ground and absf(vel.x) > 20.0:
		phase += delta * absf(vel.x) / 21.0
		swing = move_toward(swing, 1.0, delta * 6.0)
	else:
		swing = move_toward(swing, 0.0, delta * 6.0)
	queue_redraw()


func leave_hole(x: float) -> void:
	in_hole = false
	hole = {}
	position = Vector2(x, Stage.GROUND - 2.0)
	vel = Vector2(0, -900)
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
	if ducking:
		s = Vector2(1.12, 0.55)
	if sleeping:
		r = -PI * 0.5
		by = -17.0
	draw_set_transform(Vector2(0, by * s.y), r, s)
	if death_style == "zap" and dt < 1.0 and int(dt * 14.0) % 2 == 0:
		Art.skeleton(self)
	else:
		Art.person(self, {
			"facing": facing, "phase": phase, "swing": swing,
			"shirt": SHIRT, "pants": PANTS, "hair": HAIR,
			"air": not on_ground and alive and not in_hole,
			"dead": not alive and death_style != "sleep",
			"sleep": sleeping,
			"shock": shock > 0.0 or in_hole,
			"bouquet": bouquet,
			"pose": "up" if in_hole else pose,
			"tint": tint,
			"stripe": true,
			"blink": alive and blink_t < 0.0 and shock <= 0.0,
		})
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var tt := Time.get_ticks_msec() / 1000.0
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
