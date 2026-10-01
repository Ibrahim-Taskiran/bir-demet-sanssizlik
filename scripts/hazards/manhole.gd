extends Hazard
## Kapalı görünen rögar kapağı. Basınca döner.

var flipped := false
var ft := 0.0
var falling := false


func configure(k: String) -> void:
	kind = k
	seg_w = 320.0


func _process(delta: float) -> void:
	t += delta
	if flipped:
		ft += delta
	if px() > -320.0 and px() < 0.0:
		tip("pit")
	if not flipped and player.alive and player.on_ground and absf(px()) < 40.0:
		flipped = true
		Sfx.play("clank")
		stage.add_hole(position.x - 48.0, position.x + 48.0, self)
	queue_redraw()


func on_fall() -> void:
	if falling:
		return
	falling = true
	if hit("rogar", "fall"):
		return
	player.leave_hole(position.x + 90.0)
	player.fell_reported = false
	falling = false


func _draw() -> void:
	if not flipped:
		Art.ellipse(self, Vector2(0, 2), 48, 7, Color("3f4148"))
		Art.ellipse(self, Vector2(0, 1), 42, 5, Color("5a5d66"))
		for i in 5:
			draw_line(Vector2(-30 + i * 15, -2), Vector2(-34 + i * 15, 5), Color("3f4148"), 2.0)
		return
	draw_rect(Rect2(-48, 0, 96, 130), Color("0e0b12"))
	draw_rect(Rect2(-48, 0, 6, 130), Color("2b2233"))
	draw_rect(Rect2(42, 0, 6, 130), Color("2b2233"))
	for i in 5:
		draw_rect(Rect2(-30, 20 + i * 22, 60, 4), Color("3a3440"))
	var a := minf(1.0, ft / 0.15) * -1.95
	draw_set_transform(Vector2(48, 0), a, Vector2.ONE)
	Art.rrect(self, Rect2(-96, -6, 96, 12), 5, Color("5a5d66"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
