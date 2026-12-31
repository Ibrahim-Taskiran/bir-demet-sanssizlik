extends Hazard
## Zambak vazoları polen bulutu saçar. Üst üste üç kez değersen: HAPŞUUU.

const ZONE := 640.0

var puffs: Array = []
var meter := 0.0
var spawn_t := 0.0
var done := false


func configure(k: String) -> void:
	kind = k
	seg_w = 720.0


func _process(delta: float) -> void:
	t += delta
	var p := px()
	if p > -600.0 and p < ZONE + 300.0:
		spawn_t -= delta
		if spawn_t <= 0.0:
			spawn_t = randf_range(0.28, 0.5)
			var vase := randi() % 4
			var vx := 60.0 + vase * 170.0
			puffs.append({"pos": Vector2(vx + randf_range(-20, 20), -120.0), "vel": Vector2(randf_range(-60, 60), randf_range(-10, 45)), "life": 3.2, "r": 4.0})
	for pf in puffs:
		pf["life"] = float(pf["life"]) - delta
		pf["pos"] = pf["pos"] + pf["vel"] * delta
		pf["r"] = minf(22.0, float(pf["r"]) + delta * 30.0)
	puffs = puffs.filter(func(pf): return float(pf["life"]) > 0.0)
	meter = maxf(0.0, meter - delta * 0.3)
	if player.alive and not done:
		var pr := prect()
		for pf in puffs:
			var pos: Vector2 = pf["pos"]
			var r: float = pf["r"] * 0.75
			var cp := Vector2(clampf(pos.x, pr.position.x, pr.end.x), clampf(pos.y, pr.position.y, pr.end.y))
			if cp.distance_to(pos) < r:
				pf["life"] = 0.0
				meter += 1.0
				Sfx.play("sniff")
				if meter >= 2.6:
					done = true
					Sfx.play("sneeze")
					stage.say(player.position + Vector2(0, -130), "HAPŞUUUU!", 1.4)
					if not hit("hapsirik", "sneeze", {"v": Vector2(-player.facing * 1250.0, -380.0), "spin": -player.facing * 5.0}):
						done = false
						meter = 0.0
				else:
					stage.say(player.position + Vector2(0, -130), "Ha..." if meter < 1.6 else "Haaa...!", 0.8)
				break
	queue_redraw()


func _draw() -> void:
	for i in 4:
		var vx := 60.0 + i * 170.0
		if Art.actor(self, "h_cicek_saksi", Vector2(vx, 0), 1.0 if i % 2 == 0 else -1.0, sin(t * 1.6 + i) * 0.02):
			continue
		Art.poly(self, [Vector2(vx - 22, -70), Vector2(vx + 22, -70), Vector2(vx + 16, 0), Vector2(vx - 16, 0)], [Color("7aa6c2"), Color("a58fc9"), Color("e6a5b8"), Color("8fc7a8")][i])
		for j in 4:
			var fp := Vector2(vx - 24 + j * 16, -122 - (j % 2) * 14)
			draw_line(Vector2(vx, -70), fp, Color("4f8a3a"), 3.0)
			for q in 5:
				var a := q * TAU / 5.0 + j
				Art.ellipse(self, fp + Vector2(cos(a), sin(a)) * 8.0, 7, 4, Color("fff4e6"))
			Art.circle(self, fp, 4, Color("f2a33a"))
	for pf in puffs:
		var pos: Vector2 = pf["pos"]
		var r: float = pf["r"]
		var a: float = minf(1.0, float(pf["life"]))
		Art.circle(self, pos, r, Color(1, 0.88, 0.3, 0.45 * a))
		for q in 4:
			Art.circle(self, pos + Vector2(cos(q * 1.7 + t), sin(q * 2.3 + t)) * r * 0.5, 2.5, Color(0.9, 0.7, 0.1, a))
	if meter > 0.05 and player.alive:
		var p := Vector2(px(), -150)
		Art.rrect(self, Rect2(p.x - 32, p.y - 6, 64, 12), 6, Color(0, 0, 0, 0.4))
		Art.rrect(self, Rect2(p.x - 30, p.y - 4, 60.0 * minf(1.0, meter / 2.6), 8), 4, Color("f2d13a"))
