class_name Isik
extends SubViewport
## Işık tamponu: lambalar, pencereler, kıvılcımlar küçük bir görüntüye toplanarak çizilir;
## post.gdshader bunu sahneye çarpar. Dünya koordinatı verilir, ekran dışı ışık çizilmez.

const SIZE := Vector2i(320, 180)
const SCALE := 0.25

## {p, r, col, e, lamp}: lamp = true ise akşam kademeli yanar
var fixed: Array = []
## {pts, cols}: pencereden ya da spottan inen ışık huzmesi
var beams: Array = []
## Her karede çağrılır: func(isik) -> isik.spot(...) ile hareketli ışık ekler
var sources: Array[Callable] = []
var lamp := 1.0
var tt := 0.0
var _xf := Transform2D.IDENTITY
var _node: Node2D
static var _glow: Texture2D


func _init() -> void:
	size = SIZE
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS


func _ready() -> void:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_glow = t
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(SIZE)
	add_child(bg)
	_node = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_node.material = m
	add_child(_node)
	_node.draw.connect(_draw_all)


func _process(delta: float) -> void:
	tt += delta
	_node.queue_redraw()


func add(p: Vector2, r: float, col: Color, e: float = 1.0, is_lamp: bool = false) -> void:
	fixed.append({"p": p, "r": r, "col": col, "e": e, "lamp": is_lamp})


func beam(pts: Array, cols: Array) -> void:
	beams.append({"pts": PackedVector2Array(pts), "cols": PackedColorArray(cols)})


## Çizim sırasında tek ışık (sources içinden çağrılır).
func spot(p: Vector2, r: float, col: Color, e: float = 1.0) -> void:
	var c := _xf * p
	var rr := r * SCALE
	if c.x < -rr or c.x > SIZE.x + rr or c.y < -rr or c.y > SIZE.y + rr:
		return
	_node.draw_texture_rect(_glow, Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Color(col.r * e, col.g * e, col.b * e, 1.0))


func _draw_all() -> void:
	var vp := get_parent().get_viewport()
	_xf = Transform2D(0.0, Vector2(SCALE, SCALE), 0.0, Vector2.ZERO) * vp.canvas_transform
	for b in beams:
		var q: PackedVector2Array = _xf * (b["pts"] as PackedVector2Array)
		if maxf(maxf(q[0].x, q[1].x), maxf(q[2].x, q[3].x)) < 0.0 or minf(minf(q[0].x, q[1].x), minf(q[2].x, q[3].x)) > SIZE.x:
			continue
		_node.draw_polygon(q, b["cols"])
	for l in fixed:
		var e: float = l["e"]
		if l["lamp"]:
			# lambalar tek tek, hafif titreyerek yanar
			var ph := fmod(absf((l["p"] as Vector2).x) * 0.013, 1.0)
			e *= smoothstep(ph * 0.5, ph * 0.5 + 0.5, lamp) * (0.95 + 0.05 * sin(tt * 9.0 + ph * 40.0))
		if e > 0.01:
			spot(l["p"], l["r"], l["col"], e)
	for s in sources:
		s.call(self)
