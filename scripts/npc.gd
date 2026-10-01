extends Node2D
## Hareketsiz karakter (çiçekçi, sevgili).

var opts := {}
var hearts := false
var tt := 0.0


func _process(delta: float) -> void:
	tt += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -56 + sin(tt * 2.2) * 1.2), 0.0, Vector2.ONE)
	Art.person(self, opts)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hearts:
		var k := fmod(tt * 0.5, 1.0)
		Art.heart(self, Vector2(sin(tt * 2.0) * 8.0, -140 - k * 40.0), 9.0, Color(0.9, 0.27, 0.36, 1.0 - k))
