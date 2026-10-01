extends Node2D
## Yukarı süzülüp kaybolan yazı.

var text := ""
var color := Color.WHITE
var age := 0.0


func _process(delta: float) -> void:
	age += delta
	position.y -= 40.0 * delta
	if age > 1.8:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := clampf((1.8 - age) * 2.0, 0.0, 1.0)
	Art.text(self, Vector2(-300, 0), text, 26, Color(color, a), HORIZONTAL_ALIGNMENT_CENTER, 600.0, true, 6, Color(Art.INK, a))
