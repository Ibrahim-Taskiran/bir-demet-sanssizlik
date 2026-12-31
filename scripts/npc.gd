extends Node2D
## Hareketsiz karakter (çiçekçi, sevgili).

var opts := {}
var hearts := false
var tt := 0.0


func _process(delta: float) -> void:
	tt += delta
	queue_redraw()


func _draw() -> void:
	Art.xform(self, Vector2(0, -56), 0.0, Vector2.ONE)
	opts["blink"] = fmod(tt + float(get_instance_id() % 7) * 0.4, 3.3) < 0.12
	opts["breath"] = sin(tt * 2.2) > 0.0
	Art.person(self, opts)
	Art.xform(self, Vector2.ZERO, 0.0, Vector2.ONE)
	if hearts:
		var k := fmod(tt * 0.5, 1.0)
		Art.heart(self, Vector2(sin(tt * 2.0) * 8.0, -140 - k * 40.0), 9.0, Color(0.9, 0.27, 0.36, 1.0 - k))
