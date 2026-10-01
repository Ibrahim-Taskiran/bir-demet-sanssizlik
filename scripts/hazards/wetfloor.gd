extends Hazard
## Islak zemin (zıpla) + geçince devrilen uyarı levhası (durma!).

const WET1 := 150.0
const SX := 188.0
const SIGN_H := 108.0

var slipped := false
var sign_state := 0
var sw := 0.0
var sign_rot := 0.0
var sign_hit := false


func configure(k: String) -> void:
	kind = k
	seg_w = 480.0


func _process(delta: float) -> void:
	t += delta
	var p := px()
	if not slipped and player.alive and player.on_ground and p > 4.0 and p < WET1 - 4.0:
		slipped = true
		Sfx.play("squeak")
		hit("kaygan", "slip")
	match sign_state:
		0:
			if p > SX + 10.0 and player.on_ground and player.alive:
				sign_state = 1
				sw = 0.0
		1:
			sw += delta
			if sw > 0.4:
				sign_state = 2
				Sfx.play("creak", 0.0, 1.6)
		2:
			sign_rot = minf(PI * 0.5, sign_rot + (2.0 + sign_rot * 9.0) * delta)
			if not sign_hit and player.alive:
				var pr := prect()
				for i in 6:
					var k := 0.35 + i * 0.13
					var pt := Vector2(SX, 0) + Vector2(sin(sign_rot), -cos(sign_rot)) * SIGN_H * k
					if pr.grow(2.0).has_point(pt):
						sign_hit = true
						if not hit("levha", "squash"):
							sign_rot = PI * 0.5
						break
			if sign_rot >= PI * 0.5:
				sign_state = 3
				Sfx.play("thud")
	queue_redraw()


func _draw() -> void:
	Art.ellipse(self, Vector2(WET1 * 0.5, 3), WET1 * 0.55, 8, Color(0.55, 0.8, 1.0, 0.55))
	for i in 4:
		var x := 20.0 + i * 34.0
		draw_line(Vector2(x, 2), Vector2(x + 14, 0), Color(1, 1, 1, 0.7 * (0.5 + 0.5 * sin(t * 3.0 + i))), 2.0)
	var wob := sin(sw * 50.0) * 0.06 if sign_state == 1 else 0.0
	draw_set_transform(Vector2(SX, 0), sign_rot + wob, Vector2.ONE)
	var ink := Art.INK
	Art.poly(self, [Vector2(-28, 0), Vector2(-16, -SIGN_H), Vector2(16, -SIGN_H), Vector2(28, 0)], ink)
	Art.poly(self, [Vector2(-23, -4), Vector2(-13, -SIGN_H + 5), Vector2(13, -SIGN_H + 5), Vector2(23, -4)], Color("ffd23f"))
	Art.circle(self, Vector2(-2, -84), 5, ink)
	draw_line(Vector2(-2, -78), Vector2(4, -60), ink, 3.0)
	draw_line(Vector2(4, -60), Vector2(16, -56), ink, 3.0)
	draw_line(Vector2(4, -60), Vector2(-6, -52), ink, 3.0)
	draw_line(Vector2(0, -72), Vector2(-12, -70), ink, 3.0)
	draw_line(Vector2(-14, -48), Vector2(14, -48), ink, 2.0)
	Art.text(self, Vector2(-24, -30), "DİKKAT", 11, ink, HORIZONTAL_ALIGNMENT_CENTER, 48, true)
	Art.text(self, Vector2(-24, -16), "KAYGAN", 10, ink, HORIZONTAL_ALIGNMENT_CENTER, 48, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
