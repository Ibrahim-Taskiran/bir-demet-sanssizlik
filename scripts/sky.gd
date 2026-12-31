extends ColorRect
## Ekrana sabit gökyüzü (shaders/sky.gdshader) ve uzaktan geçen kuş sürüsü. Renkler Gun paletinden.

const COVER := {"sokak": 0.5, "pazar": 0.4, "park": 0.65, "kopru": 0.75, "son": 0.85}

var theme_id := ""
var cam_x := 0.0
var tt := 0.0
var flock := Vector2(-200.0, 180.0)
var bird_col := Color.BLACK


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader")
	m.set_shader_parameter("cover", COVER.get(theme_id, 0.5))
	material = m
	var birds := Node2D.new()
	add_child(birds)
	birds.draw.connect(_draw_birds.bind(birds))
	set_process(true)


func apply(pal: Dictionary, sun: Vector2) -> void:
	var m: ShaderMaterial = material
	for k in ["top", "mid", "bot"]:
		m.set_shader_parameter(k, pal[k])
	m.set_shader_parameter("sun_col", pal["sun"])
	m.set_shader_parameter("night", pal["night"])
	m.set_shader_parameter("sun", sun)
	bird_col = Color((pal["top"] as Color).darkened(0.55), 0.8)


func _process(delta: float) -> void:
	tt += delta
	var m: ShaderMaterial = material
	m.set_shader_parameter("tt", tt)
	m.set_shader_parameter("scroll", cam_x)
	flock.x += 46.0 * delta
	if flock.x > 1700.0:
		flock = Vector2(-260.0, randf_range(110.0, 230.0))
	get_child(0).queue_redraw()


func _draw_birds(ci: Node2D) -> void:
	for i in 7:
		var row := (i + 1) / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := flock + Vector2(-row * 26.0 - cam_x * 0.03, row * 13.0 * side + sin(tt * 1.3 + i) * 5.0)
		p = (p / 2.0).round() * 2.0
		var up := sin(tt * 7.0 + i * 1.7) > 0.0
		var w := -4.0 if up else 3.0
		ci.draw_rect(Rect2(p.x - 2, p.y, 4, 2), bird_col)
		ci.draw_rect(Rect2(p.x - 6, p.y + w * 0.5, 4, 2), bird_col)
		ci.draw_rect(Rect2(p.x + 2, p.y + w * 0.5, 4, 2), bird_col)
		ci.draw_rect(Rect2(p.x - 8, p.y + w, 2, 2), bird_col)
		ci.draw_rect(Rect2(p.x + 6, p.y + w, 2, 2), bird_col)
