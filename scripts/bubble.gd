extends Node2D
## Konuşma balonu.

var text := ""
var life := 1.6
var age := 0.0


func _ready() -> void:
	# uzun cümle okunacak kadar kalsın
	life = maxf(life, 0.3 + text.length() * 0.055)


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var pop := minf(1.0, age * 8.0)
	var a := clampf((life - age) * 4.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pop, pop))
	var x := get_global_transform_with_canvas().origin.x
	var half := Art.text_width(text, 22) * 0.5 + 24.0
	var shift := clampf(x, half, maxf(half, 1280.0 - half)) - x if x > -80.0 and x < 1360.0 else 0.0
	Art.bubble(self, Vector2.ZERO, text, 22, Color.WHITE, a, shift)
