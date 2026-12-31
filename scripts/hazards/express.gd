extends Hazard
## Ekspres tren: korna ve far ışığıyla uyarır, arka raylardan hızla geçer.
## Geçerken çıkan rüzgâr ayakta duranı savurur; eğilen (↓) kurtulur.

const SPEED := 2600.0
const WARN_TIME := 1.1

var st := 0  # 0 bekliyor, 1 uyarı, 2 geçiyor, 3 bitti
var warn_t := 0.0
var front := 0.0  # trenin ön ucu (yerel)
var gust := 0.0
var checked := false


func configure(k: String) -> void:
	kind = k
	seg_w = 560.0


func setup() -> void:
	# tren arka raylarda: eşyaların ve platformların arkasında kalsın
	z_index = -4


func _process(delta: float) -> void:
	t += delta
	var p := px()
	match st:
		0:
			if p > -300.0:
				st = 1
				warn_t = WARN_TIME
				warn(-1)
				tip("ekspres")
				Sfx.play("horn", 0.0, 0.8)
				say("DÜÜÜÜT!", Vector2(p - 380.0, -200.0), 1.2)
		1:
			warn_t -= delta
			if warn_t <= 0.0:
				st = 2
				front = p - 1000.0
				Sfx.play("rumble", 0.0, 1.4)
				Sfx.play("whirr", -2.0, 0.5)
		2:
			front += SPEED * delta
			var tail := front - MetroTrain.LENGTH
			# rüzgâr: ön uç oyuncuya yaklaştığından kuyruk biraz geçene kadar
			var windy := front > p - 60.0 and tail < p + 200.0
			gust = move_toward(gust, 1.0 if windy else 0.0, delta * 6.0)
			if windy and not checked and player.alive and not player.ducking:
				checked = true
				hit("ekspres", "launch", {"v": Vector2(1100, -420), "spin": 10.0})
			if tail > p + 1400.0:
				st = 3
	if st == 3:
		gust = move_toward(gust, 0.0, delta * 6.0)
	queue_redraw()


func lights(l: Isik) -> void:
	var g := Stage.GROUND - 60.0
	if st == 1:
		var k := 1.0 - warn_t / WARN_TIME
		l.spot(Vector2(player.position.x - 660.0, g), 300.0 + 420.0 * k, Color("fff2c0"), k)
	elif st == 2:
		l.spot(position + Vector2(front + 60.0, g - position.y), 460.0, Color("fff2c0"), 1.0)


func _draw() -> void:
	var p := px()
	if st == 1:
		# tünelden gelen far ışığı: ekranın sol kenarında büyüyen parıltı
		var k := 1.0 - warn_t / WARN_TIME
		var edge := p - 640.0
		var gy := Stage.GROUND - position.y
		Art.poly(self, [Vector2(edge, gy - 150), Vector2(edge + 420.0 * k, gy - 110), Vector2(edge + 420.0 * k, gy - 10), Vector2(edge, gy)],
			Color(1.0, 0.97, 0.75, 0.15 + 0.35 * k))
	elif st == 2:
		# raylar hep zemin katında; tehlike üst kattaysa bile tren aşağıda geçer
		MetroTrain.draw_train(self, front - MetroTrain.LENGTH, Stage.GROUND - position.y, 1.0, 1.0)
	if gust > 0.0:
		# rüzgâr çizgileri: oyuncunun çevresinde sağa akan beyaz şeritler
		var py := prect().end.y
		for i in 9:
			var yy := py - 30.0 - float(i) * 22.0
			var xx := p - 400.0 + fmod(t * 1800.0 + float(i) * 173.0, 800.0)
			draw_rect(Rect2(xx, yy, 60.0 + float(i % 3) * 30.0, 3), Color(1, 1, 1, 0.45 * gust))
