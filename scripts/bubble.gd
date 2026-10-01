extends Node2D
## Konuşma balonu.

var text := ""
var life := 1.6
var age := 0.0


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var pop := minf(1.0, age * 8.0)
	var a := clampf((life - age) * 4.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pop, pop))
	Art.bubble(self, Vector2.ZERO, text, 20, Color.WHITE, a)
