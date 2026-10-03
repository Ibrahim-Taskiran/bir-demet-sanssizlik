class_name Art
extends RefCounted
## Ortak çizim yardımcıları. Her şey kodla çizilir.

const INK := Color("2b2233")
const SKIN := Color("f2c29b")
const CREAM := Color("fff4e6")
const YELLOW := Color("ffd166")

const PIJAMA_COL := {"mavi": Color("8fb8e8"), "kalp": Color("f5a5c0"), "yildiz": Color("33407a"), "altin": Color("e8c050")}
const SUIT_COL := {"lacivert": Color("2c3550"), "bordo": Color("7a2238"), "beyaz": Color("eeeae2")}

## Kontur geçişi: 0'dan büyükse şekiller bu kadar büyütülüp mürekkep rengiyle çizilir.
static var ol := 0.0
static var ol_col := INK
## Dolgulara hacim veren dikey ışık degradesi (üst açık, alt koyu).
static var shade := true


## AI ile üretilmiş piksel görseller (assets/ai). Yoksa null döner, çağıran kodla çizer.
## Bir görsel pikseli dünyada PIX birimdir: oyunun sanal piksel ızgarasıyla aynı.
const PIX := 1280.0 / 480.0
static var _tex := {}


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := "res://assets/ai/%s.png" % n
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]


## Görseli alt orta noktasından, piksel ızgarasına oturtarak çizer. Döndürür: dünyadaki boyutu.
static func sprite(ci: CanvasItem, t: Texture2D, bottom: Vector2, mod: Color = Color.WHITE, flip: bool = false) -> Vector2:
	var sz := Vector2(t.get_width(), t.get_height()) * PIX
	var pos := ((bottom - Vector2(sz.x * 0.5, sz.y)) / PIX).round() * PIX
	if flip:
		ci.draw_texture_rect(t, Rect2(pos + Vector2(sz.x, 0), Vector2(-sz.x, sz.y)), false, mod)
	else:
		ci.draw_texture_rect(t, Rect2(pos, sz), false, mod)
	return sz


## Dikey degrade dolgulu yuvarlak dikdörtgen (üst açık, alt koyu).
static func grad_rect(ci: CanvasItem, r: Rect2, rad: float, top: Color, bottom: Color) -> void:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	if rad <= 0.5:
		pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	else:
		var cs := [
			Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
			Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad),
		]
		for k in 4:
			var c: Vector2 = cs[k]
			var a0 := -PI * 0.5 + k * PI * 0.5
			for i in 5:
				var a := a0 + PI * 0.5 * float(i) / 4.0
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
	var cols := PackedColorArray()
	for q in pts:
		cols.append(top.lerp(bottom, clampf((q.y - r.position.y) / maxf(r.size.y, 1.0), 0.0, 1.0)))
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	ci.draw_polygon(pts, cols)


static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	# Ardışık tekrar eden noktaları at, üçgenlenemeyen (dejenere) çokgeni çizme.
	var clean := PackedVector2Array()
	for q in pts:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(q) > 0.01:
			clean.append(q)
	if clean.size() > 3 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
		clean.remove_at(clean.size() - 1)
	if clean.size() < 3:
		return
	var area := 0.0
	for i in clean.size():
		area += clean[i].cross(clean[(i + 1) % clean.size()])
	if absf(area) < 8.0:
		return
	if Geometry2D.triangulate_polygon(clean).is_empty():
		return
	if not shade or ol > 0.0 or col.a < 0.05:
		ci.draw_colored_polygon(clean, col)
		return
	var y0 := INF
	var y1 := -INF
	for q in clean:
		y0 = minf(y0, q.y)
		y1 = maxf(y1, q.y)
	var hgt := maxf(y1 - y0, 1.0)
	var top := Color(col.lightened(0.1), col.a)
	var bot := Color(col.darkened(0.13), col.a)
	var cols := PackedColorArray()
	cols.resize(clean.size())
	for i in clean.size():
		cols[i] = top.lerp(bot, (clean[i].y - y0) / hgt)
	ci.draw_polygon(clean, cols)


static func circle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if ol > 0.0:
		r += ol
		col = Color(ol_col, ol_col.a * col.a)
	ci.draw_circle(c, r, col, true, -1.0, true)
	if shade and ol <= 0.0 and r >= 7.0 and col.a > 0.5:
		# hacim: alt yarıya gölge hilali, üstte küçük parlama
		ci.draw_circle(c + Vector2(0, r * 0.28), r * 0.7, Color(0, 0, 0, 0.07 * col.a), true, -1.0, true)
		ci.draw_circle(c + Vector2(-r * 0.32, -r * 0.38), r * 0.26, Color(1, 1, 1, 0.16 * col.a), true, -1.0, true)


static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w: float = 2.0) -> void:
	ci.draw_arc(c, r, 0.0, TAU, 32, col, w, true)


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, seg: int = 24) -> void:
	if absf(rx) < 0.5 or absf(ry) < 0.5:
		return
	if ol > 0.0:
		rx += ol * signf(rx)
		ry += ol * signf(ry)
		col = Color(ol_col, ol_col.a * col.a)
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * float(i) / float(seg)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	fill(ci, pts, col)


static func rrect(ci: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	if ol > 0.0:
		r = r.grow(ol)
		rad += ol
		col = Color(ol_col, ol_col.a * col.a)
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	if rad <= 0.5:
		ci.draw_rect(r, col)
		return
	var pts := PackedVector2Array()
	var cs := [
		Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad),
	]
	for k in 4:
		var c: Vector2 = cs[k]
		var a0 := -PI * 0.5 + k * PI * 0.5
		for i in 7:
			var a := a0 + PI * 0.5 * float(i) / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
	fill(ci, pts, col)


static func limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	if ol > 0.0:
		ci.draw_line(a, b, Color(ol_col, ol_col.a * col.a), w + ol * 2.0, true)
	else:
		ci.draw_line(a, b, col, w, true)
	circle(ci, a, w * 0.5, col)
	circle(ci, b, w * 0.5, col)


static func poly(ci: CanvasItem, pts: Array, col: Color) -> void:
	if ol > 0.0:
		var cen := Vector2.ZERO
		for q in pts:
			cen += q
		cen /= float(pts.size())
		var grown: Array = []
		for q in pts:
			var v: Vector2 = q
			grown.append(v + (v - cen).normalized() * ol)
		fill(ci, PackedVector2Array(grown), Color(ol_col, ol_col.a * col.a))
		return
	fill(ci, PackedVector2Array(pts), col)


static func arc_cap(ci: CanvasItem, c: Vector2, r: float, from: float, to: float, f: float, col: Color, extra: Array = []) -> void:
	if ol > 0.0:
		r += ol
		col = Color(ol_col, ol_col.a * col.a)
	var pts := PackedVector2Array()
	for i in 19:
		var a := lerpf(from, to, float(i) / 18.0)
		pts.append(c + Vector2(cos(a) * r * f, sin(a) * r))
	for e in extra:
		var v: Vector2 = e
		pts.append(c + Vector2(v.x * f, v.y))
	fill(ci, pts, col)


# ------------------------------------------------------------ yazı

static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, title: bool = false, outline: int = 0, ocol: Color = INK) -> void:
	var fnt: Font = Game.font_title if title else Game.font_body
	if outline > 0:
		ci.draw_string_outline(fnt, pos, s, align, width, size, outline, ocol)
	ci.draw_string(fnt, pos, s, align, width, size, col)


static func mtext(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, max_lines: int = -1, title: bool = false) -> void:
	var fnt: Font = Game.font_title if title else Game.font_body
	ci.draw_multiline_string(fnt, pos, s, align, width, size, max_lines, col)


static func text_width(s: String, size: int, title: bool = false) -> float:
	var fnt: Font = Game.font_title if title else Game.font_body
	return fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func bubble(ci: CanvasItem, anchor: Vector2, s: String, size: int = 20, bg: Color = Color.WHITE, alpha: float = 1.0) -> void:
	var fnt: Font = Game.font_body
	var ts := fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var pad := Vector2(14, 8)
	var h := fnt.get_height(size)
	var r := Rect2(anchor.x - ts.x * 0.5 - pad.x, anchor.y - h - pad.y * 2.0 - 14.0, ts.x + pad.x * 2.0, h + pad.y * 2.0)
	var ink := Color(INK, alpha)
	var fill := Color(bg, alpha)
	rrect(ci, Rect2(r.position + Vector2(3, 4), r.size), 14, Color(0, 0, 0, 0.18 * alpha))
	rrect(ci, r.grow(3), 15, ink)
	poly(ci, [anchor + Vector2(-9, -17), anchor + Vector2(9, -17), anchor + Vector2(0, -1)], ink)
	rrect(ci, r, 12, fill)
	poly(ci, [anchor + Vector2(-6, -18), anchor + Vector2(6, -18), anchor + Vector2(0, -5)], fill)
	ci.draw_string(fnt, Vector2(r.position.x + pad.x, r.position.y + pad.y + fnt.get_ascent(size)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


# ------------------------------------------------------------ karakter

## Önce mürekkep konturu, sonra karakterin kendisi.
static func person(ci: CanvasItem, o: Dictionary) -> void:
	if o.get("outline", true):
		var tint: Color = o.get("tint", Color.WHITE)
		ol = 2.4
		ol_col = Color(INK, 0.9 * tint.a)
		_person(ci, o)
		ol = 0.0
	_person(ci, o)


static func _person(ci: CanvasItem, o: Dictionary) -> void:
	var f: float = o.get("facing", 1.0)
	var ph: float = o.get("phase", 0.0)
	var sw: float = o.get("swing", 0.0)
	var skin: Color = o.get("skin", SKIN)
	var hair: Color = o.get("hair", Color("3b2a20"))
	var shirt: Color = o.get("shirt", Color("f08a3c"))
	var pants: Color = o.get("pants", Color("34507a"))
	var shoe: Color = o.get("shoe", INK)
	var style: String = o.get("hair_style", "short")
	var pose: String = o.get("pose", "normal")
	var air: bool = o.get("air", false)
	var dead: bool = o.get("dead", false)
	var tint: Color = o.get("tint", Color.WHITE)
	var outfit: String = o.get("outfit", "")
	var lk: String = o.get("look", "")
	match outfit:
		"pijama":
			shirt = PIJAMA_COL.get(lk, PIJAMA_COL["mavi"])
			pants = shirt
			shoe = Color("a0694a")
		"suit":
			shirt = SUIT_COL.get(lk, SUIT_COL["lacivert"])
			pants = shirt.darkened(0.12)
			shoe = Color("1a141c") if lk != "beyaz" else Color("8a5a3b")
	if tint != Color.WHITE:
		skin *= tint
		hair *= tint
		shirt *= tint
		pants *= tint
		shoe *= tint

	var la := sin(ph) * 0.62 * sw
	var a_front := la
	var a_back := -la
	if air:
		a_front = 0.55
		a_back = -0.35
	var hip := Vector2(0, 10)
	var legl := 46.0
	var fb := hip + Vector2(-2.0 * f, 0) + Vector2(sin(a_back) * f, cos(a_back)) * legl
	var ff := hip + Vector2(2.0 * f, 0) + Vector2(sin(a_front) * f, cos(a_front)) * legl
	# diz çökme: arka diz yerde, ön bacak 90 derece. Ayaklar y=36'da (çağıran 20 px aşağı kaydırır).
	var kneel := pose == "kneel"
	var kb := hip + Vector2(-2.0 * f, 26)
	var kf := hip + Vector2(f * 22.0, 0)
	if kneel:
		fb = kb + Vector2(-f * 22.0, 0)
		ff = kf + Vector2(f * 2.0, 26)
	var sh := Vector2(0, -14)
	var arm := 30.0
	var hb: Vector2
	var hf: Vector2
	match pose:
		"give":
			hb = sh + Vector2(sin(0.25) * f, cos(0.25)) * arm
			hf = sh + Vector2(f * 31.0, -8.0)
		"hug":
			hb = sh + Vector2(f * 25.0, -4.0)
			hf = sh + Vector2(f * 29.0, 3.0)
		"kneel":
			hb = sh + Vector2(f * 20.0, 4.0)
			hf = sh + Vector2(f * 31.0, -6.0)
		"cheeks":
			hb = Vector2(-f * 15.0, -33.0)
			hf = Vector2(f * 15.0, -33.0)
		"up":
			var wv := sin(ph * 3.0) * 4.0
			hb = sh + Vector2(-f * 17.0, -27.0 + wv)
			hf = sh + Vector2(f * 17.0, -29.0 - wv)
		_:
			var aa := -la * 0.9
			if air:
				aa = -0.9
			hb = sh + Vector2(sin(-aa) * f, cos(-aa)) * arm
			hf = sh + Vector2(sin(aa) * f, cos(aa)) * arm

	if style == "long":
		rrect(ci, Rect2(-20, -58, 40, 56), 17, hair.darkened(0.08))
	if o.get("cape", false) and not dead:
		var fl := sin(ph * 0.5) * 4.0 * sw + (10.0 if air else 0.0)
		poly(ci, [Vector2(-8 * f, -24), Vector2(8 * f, -24), Vector2(-f * (20.0 + fl), 20.0), Vector2(-f * (8.0 + fl * 0.4), 24.0)], Color("d6334a").darkened(0.1) * tint)

	# arka kol & bacak
	limb(ci, sh + Vector2(-3.0 * f, 0), hb, 8.0, shirt.darkened(0.2))
	circle(ci, hb, 5.0, skin.darkened(0.1))
	if kneel:
		limb(ci, hip + Vector2(-2.0 * f, 0), kb, 10.0, pants.darkened(0.18))
		limb(ci, kb, fb, 10.0, pants.darkened(0.18))
		ellipse(ci, fb + Vector2(-2.0 * f, -2), 5.0, 8.0, shoe)
	else:
		limb(ci, hip + Vector2(-2.0 * f, 0), fb, 10.0, pants.darkened(0.18))
		ellipse(ci, fb + Vector2(4.0 * f, 1), 8.5, 5.0, shoe)

	# gövde
	if o.get("skirt", false):
		poly(ci, [Vector2(-12, -2), Vector2(12, -2), Vector2(21, 26), Vector2(-21, 26)], shirt.darkened(0.08))
	rrect(ci, Rect2(-13, -24, 26, 36), 10, shirt)
	if ol <= 0.0:
		match outfit:
			"pijama":
				match lk:
					"kalp":
						for hp in [Vector2(-6, -14), Vector2(5, -6), Vector2(-4, 4)]:
							heart(ci, hp, 3.0, Color("e2445c") * tint)
					"yildiz":
						for sp in [Vector2(-6, -15), Vector2(6, -8), Vector2(-3, 3)]:
							sparkle(ci, sp, 4.0, Color("ffd166") * tint)
					"altin":
						for i in 3:
							ci.draw_line(Vector2(-7 + i * 7, -22), Vector2(-7 + i * 7, 10), Color(1, 1, 0.8, 0.55) * tint, 2.0)
						sparkle(ci, Vector2(6, -14), 4.0, Color.WHITE * tint)
					_:
						for i in 3:
							ci.draw_line(Vector2(-7 + i * 7, -22), Vector2(-7 + i * 7, 10), Color(1, 1, 1, 0.45) * tint, 2.0)
				ci.draw_line(Vector2(-12, -22), Vector2(12, -22), shirt.darkened(0.25), 3.0)
				for i in 3:
					circle(ci, Vector2(f * 3.0, -14 + i * 9), 1.6, Color.WHITE * tint)
			"suit":
				# beyaz gömlek, kırmızı kravat, yaka
				poly(ci, [Vector2(-6, -24), Vector2(6, -24), Vector2(0, -6)], Color.WHITE * tint)
				poly(ci, [Vector2(-2, -22), Vector2(2, -22), Vector2(3, -10), Vector2(0, -6), Vector2(-3, -10)], Color("d6334a") * tint)
				ci.draw_line(Vector2(-6, -24), Vector2(-1, -4), shirt.lightened(0.18), 2.0)
				ci.draw_line(Vector2(6, -24), Vector2(1, -4), shirt.lightened(0.18), 2.0)
				circle(ci, Vector2(0, 2), 1.6, Color("e0b44a") * tint)
				rrect(ci, Rect2(-f * 11.0 - 3.0, -16, 6, 3), 1, Color.WHITE * tint)
			_:
				if o.get("stripe", false):
					ci.draw_line(Vector2(-12, -8), Vector2(12, -8), shirt.lightened(0.35), 3.0)
				ci.draw_line(Vector2(-4 * f, -22), Vector2(-4 * f, 8), shirt.darkened(0.1), 2.0)

	# ön bacak
	if kneel:
		limb(ci, hip + Vector2(2.0 * f, 0), kf, 10.0, pants)
		limb(ci, kf, ff, 10.0, pants)
	else:
		limb(ci, hip + Vector2(2.0 * f, 0), ff, 10.0, pants)
	if outfit == "pijama" and ol <= 0.0 and not kneel:
		ci.draw_line(hip + Vector2(2.0 * f, 0), ff, Color(1, 1, 1, 0.3) * tint, 2.0)
	ellipse(ci, ff + Vector2(4.0 * f, 1), 8.5, 5.0, shoe)

	# kafa
	var hc := Vector2(0, -42)
	match style:
		"scarf":
			circle(ci, hc + Vector2(-f * 2.0, 1), 21.0, hair)
			poly(ci, [hc + Vector2(-f * 14.0, 12), hc + Vector2(-f * 22.0, 30), hc + Vector2(-f * 4.0, 20)], hair)
			circle(ci, hc + Vector2(f * 3.0, 3), 14.5, skin)
			for i in 5:
				var a := -2.6 + i * 0.55
				circle(ci, hc + Vector2(-f * 2.0, 1) + Vector2(cos(a) * f, sin(a)) * 17.0, 2.2, hair.lightened(0.45))
		_:
			circle(ci, hc, 18.0, skin)
	match style:
		"short":
			arc_cap(ci, hc + Vector2(-f * 1.0, -1), 19.5, PI - 0.75, TAU + 0.12, f, hair, [Vector2(5, -7)])
			circle(ci, hc + Vector2(f * 4.0, -17), 5.0, hair)
			if ol <= 0.0:
				ci.draw_arc(hc + Vector2(-f * 3.0, -4), 13.0, PI * 1.15, PI * 1.45, 6, Color(1, 1, 1, 0.22), 2.5, true)
		"long":
			arc_cap(ci, hc + Vector2(0, -1), 20.0, PI - 0.9, TAU + 0.25, f, hair, [Vector2(9, -4), Vector2(2, -9)])
			circle(ci, hc + Vector2(-f * 10.0, -15), 5.0, Color("ff7aa8"))
			circle(ci, hc + Vector2(-f * 10.0, -15), 2.0, YELLOW)
		"cap":
			arc_cap(ci, hc + Vector2(0, -2), 20.0, PI - 0.2, TAU + 0.2, f, hair)
			rrect(ci, Rect2(minf(f * 6.0, f * 26.0), -47, 20, 5), 2, hair.darkened(0.2))
		"bald":
			pass

	var eye := hc + Vector2(f * 7.0, 1.0)
	if dead:
		ci.draw_line(eye + Vector2(-3, -3), eye + Vector2(3, 3), INK, 2.2, true)
		ci.draw_line(eye + Vector2(-3, 3), eye + Vector2(3, -3), INK, 2.2, true)
	elif o.get("blink", false):
		ci.draw_line(eye + Vector2(-3, 0.5), eye + Vector2(3, 0.5), INK, 2.2, true)
	elif o.get("happy", false) or o.get("sleep", false):
		ci.draw_arc(eye + Vector2(0, 2), 3.2, PI + 0.3, TAU - 0.3, 8, INK, 2.2, true)
	else:
		var shd := shade
		shade = false
		ellipse(ci, eye + Vector2(-0.4 * f, -0.4), 3.9, 4.6, Color.WHITE * tint, 12)
		circle(ci, eye + Vector2(0.7 * f, 0.2), 2.6, INK)
		circle(ci, eye + Vector2(1.4 * f, -1.0), 0.9, Color.WHITE)
		shade = shd
	# kaşlar ifadeyi taşır
	if not dead and ol <= 0.0:
		var by := -6.5
		var tilt := 0.0
		if o.get("shock", false):
			by = -8.5
		elif o.get("sad", false):
			tilt = -1.6
		elif pose == "kneel" or o.get("angry", false):
			tilt = 1.4
		ci.draw_line(eye + Vector2(-3.5 * f, by + tilt), eye + Vector2(3.0 * f, by - tilt), hair.darkened(0.2), 2.0, true)
	circle(ci, hc + Vector2(f * 16.5, 3), 3.4, skin.darkened(0.12))
	ellipse(ci, hc + Vector2(f * 6.0, 9), 4.2, 2.6, Color(1, 0.42, 0.42, 0.35))
	if dead or o.get("shock", false):
		circle(ci, hc + Vector2(f * 9.0, 10), 3.0, INK)
	elif o.get("sad", false):
		ci.draw_arc(hc + Vector2(f * 8.0, 13), 4.0, PI + 0.4, TAU - 0.4, 8, INK, 2.0, true)
	else:
		ci.draw_arc(hc + Vector2(f * 8.0, 7), 4.0, 0.35, PI - 0.35, 8, INK, 2.0, true)

	# ön kol
	limb(ci, sh + Vector2(3.0 * f, 0), hf, 8.0, shirt.darkened(0.06))
	circle(ci, hf, 5.0, skin)
	if o.get("bouquet", false):
		bouquet(ci, hf + Vector2(f * 2.0, -2.0))
	if o.has("ring_box"):
		ring_box(ci, hf + Vector2(f * 6.0, -4.0), float(o["ring_box"]))


## Yüzük kutusu. open: 0 kapalı, 1 tamamen açık (pırlanta parlar).
static func ring_box(ci: CanvasItem, p: Vector2, open: float, s: float = 1.0) -> void:
	var red := Color("b0243c")
	rrect(ci, Rect2(p.x - 9 * s, p.y - 8 * s, 18 * s, 10 * s), 3 * s, red)
	if open <= 0.05:
		rrect(ci, Rect2(p.x - 9 * s, p.y - 14 * s, 18 * s, 7 * s), 3 * s, red.lightened(0.1))
		return
	rrect(ci, Rect2(p.x - 9 * s, p.y - 8 * s - 12 * s * open, 18 * s, 10 * s * open), 3 * s, red.darkened(0.2))
	if ol > 0.0:
		return
	rrect(ci, Rect2(p.x - 7 * s, p.y - 8 * s, 14 * s, 4 * s), 1, Color("f5e6ea"))
	ci.draw_arc(p + Vector2(0, -10) * s, 4.5 * s, 0.0, TAU, 14, Color("e0b44a"), 2.0 * s, true)
	poly(ci, [p + Vector2(-3, -15) * s, p + Vector2(3, -15) * s, p + Vector2(0, -19) * s], Color("d8f4ff"))
	var tw := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	sparkle(ci, p + Vector2(4, -20) * s, (3.0 + 4.0 * tw) * s * open, Color(1, 1, 1, 0.9))


static func sparkle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	poly(ci, [c + Vector2(0, -r), c + Vector2(r * 0.22, 0), c + Vector2(0, r), c + Vector2(-r * 0.22, 0)], col)
	poly(ci, [c + Vector2(-r, 0), c + Vector2(0, -r * 0.22), c + Vector2(r, 0), c + Vector2(0, r * 0.22)], col)


## Hikâye eşyası simgeleri (HUD): "suit", "ring", "bouquet".
static func quest_icon(ci: CanvasItem, id: String, c: Vector2, have: bool) -> void:
	var a := 1.0 if have else 0.3
	circle(ci, c, 15, Color(INK, 0.8))
	circle(ci, c, 13, Color(CREAM, a) if have else Color(1, 1, 1, 0.12))
	match id:
		"suit":
			poly(ci, [c + Vector2(-8, -7), c + Vector2(8, -7), c + Vector2(9, 9), c + Vector2(-9, 9)], Color(Color("2c3550"), a))
			poly(ci, [c + Vector2(-3, -7), c + Vector2(3, -7), c + Vector2(0, 1)], Color(1, 1, 1, a))
			poly(ci, [c + Vector2(-1.5, -5), c + Vector2(1.5, -5), c + Vector2(1.5, 3), c + Vector2(-1.5, 3)], Color(Color("d6334a"), a))
		"ring":
			ci.draw_arc(c + Vector2(0, 3), 6.5, 0.0, TAU, 16, Color(Color("e0b44a"), a), 2.5, true)
			poly(ci, [c + Vector2(-4, -4), c + Vector2(4, -4), c + Vector2(0, -10)], Color(Color("7cc3ff"), a))
		"bouquet":
			for i in 3:
				circle(ci, c + Vector2(-5 + i * 5, -4 - (i % 2) * 3), 3.5, Color([Color("e2445c"), Color("ffd35a"), Color("f38bb3")][i], a))
			poly(ci, [c + Vector2(-6, 0), c + Vector2(6, 0), c + Vector2(1.5, 10), c + Vector2(-1.5, 10)], Color(Color("f3cadb"), a))


static func skeleton(ci: CanvasItem) -> void:
	var bone := Color("f7f3e8")
	rrect(ci, Rect2(-15, -26, 30, 40), 10, Color(0.1, 0.1, 0.12))
	circle(ci, Vector2(0, -42), 19.0, Color(0.1, 0.1, 0.12))
	circle(ci, Vector2(0, -42), 15.0, bone)
	circle(ci, Vector2(5, -44), 4.0, INK)
	circle(ci, Vector2(-5, -44), 4.0, INK)
	ci.draw_line(Vector2(-6, -33), Vector2(6, -33), INK, 2.0)
	ci.draw_line(Vector2(0, -26), Vector2(0, 12), bone, 3.0)
	for i in 4:
		ci.draw_line(Vector2(-10, -20 + i * 7), Vector2(10, -20 + i * 7), bone, 2.0)
	limb(ci, Vector2(-3, 10), Vector2(-7, 56), 3.0, bone)
	limb(ci, Vector2(3, 10), Vector2(7, 56), 3.0, bone)
	limb(ci, Vector2(-10, -14), Vector2(-26, -40), 3.0, bone)
	limb(ci, Vector2(10, -14), Vector2(26, -40), 3.0, bone)


static func bouquet(ci: CanvasItem, p: Vector2, s: float = 1.0) -> void:
	var stem := Color("4f8a3a")
	for i in 5:
		ci.draw_line(p + Vector2((i - 2) * 1.5, 8) * s, p + Vector2((i - 2) * 4.0, -20) * s, stem, 2.0 * s, true)
	ellipse(ci, p + Vector2(-12, -18) * s, 7 * s, 3 * s, Color("5fae4f"))
	ellipse(ci, p + Vector2(12, -19) * s, 7 * s, 3 * s, Color("5fae4f"))
	var cols := [Color("e2445c"), Color("f38bb3"), Color("ffd35a"), Color("ffffff"), Color("e2445c"), Color("c7477f")]
	var offs := [Vector2(-9, -24), Vector2(0, -30), Vector2(9, -24), Vector2(-4, -20), Vector2(5, -19), Vector2(-13, -17)]
	for i in offs.size():
		var o: Vector2 = offs[i]
		circle(ci, p + o * s, 6.0 * s, cols[i])
		circle(ci, p + o * s, 2.2 * s, Color("c4661f") if i == 2 else Color("ffe08a"))
	poly(ci, [p + Vector2(-14, -16) * s, p + Vector2(14, -16) * s, p + Vector2(4, 14) * s, p + Vector2(-4, 14) * s], Color("f9e3ee"))
	poly(ci, [p + Vector2(-14, -16) * s, p + Vector2(0, -16) * s, p + Vector2(-4, 14) * s], Color("f3cadb"))
	ci.draw_line(p + Vector2(-8, 0) * s, p + Vector2(8, 0) * s, Color("e2445c"), 3.0 * s)


static func heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	circle(ci, c + Vector2(-s * 0.5, -s * 0.25), s * 0.56, col)
	circle(ci, c + Vector2(s * 0.5, -s * 0.25), s * 0.56, col)
	poly(ci, [c + Vector2(-s * 1.04, -s * 0.12), c + Vector2(s * 1.04, -s * 0.12), c + Vector2(0, s * 1.05)], col)


static func skull(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	circle(ci, c, s, col)
	rrect(ci, Rect2(c.x - s * 0.55, c.y + s * 0.4, s * 1.1, s * 0.6), s * 0.15, col)
	circle(ci, c + Vector2(-s * 0.38, s * 0.05), s * 0.27, INK)
	circle(ci, c + Vector2(s * 0.38, s * 0.05), s * 0.27, INK)
	poly(ci, [c + Vector2(0, s * 0.3), c + Vector2(-s * 0.12, s * 0.5), c + Vector2(s * 0.12, s * 0.5)], INK)


static func tombstone(ci: CanvasItem, base: Vector2, w: float, h: float) -> void:
	var stone := Color("9aa0ab")
	ellipse(ci, base + Vector2(0, 4), w * 0.8, 16, Color("4f8a3a"))
	rrect(ci, Rect2(base.x - w * 0.5 + 8, base.y - h + 8, w, h), w * 0.45, Color(0, 0, 0, 0.25))
	rrect(ci, Rect2(base.x - w * 0.5, base.y - h, w, h), w * 0.45, stone)
	rrect(ci, Rect2(base.x - w * 0.5, base.y - h * 0.35, w, h * 0.35), 4, stone)
	rrect(ci, Rect2(base.x - w * 0.5 + 10, base.y - h + 10, w - 20, h - 10), w * 0.4, stone.lightened(0.12))
	for i in 7:
		var gx := base.x - w * 0.55 + i * w * 0.18
		poly(ci, [Vector2(gx, base.y + 2), Vector2(gx + 6, base.y - 16), Vector2(gx + 12, base.y + 2)], Color("5fae4f"))


# ------------------------------------------------------------ tılsım ikonları

static func charm_icon(ci: CanvasItem, id: String, c: Vector2, r: float) -> void:
	var col: Color = Game.CHARMS[id]["col"]
	circle(ci, c, r + 3.0, INK)
	circle(ci, c, r, col.lightened(0.55))
	var k := r / 30.0
	ci.draw_set_transform(c, 0.0, Vector2(k, k))
	match id:
		"kask":
			arc_cap(ci, Vector2(0, 6), 20, PI, TAU, 1.0, col)
			ci.draw_rect(Rect2(-22, 4, 44, 5), col.darkened(0.3))
			ci.draw_line(Vector2(-8, -12), Vector2(-4, 2), Color.WHITE, 3.0)
			ci.draw_line(Vector2(4, -13), Vector2(6, 2), Color.WHITE, 3.0)
		"terlik":
			ellipse(ci, Vector2(0, 6), 20, 8, col)
			rrect(ci, Rect2(-8, -8, 18, 12), 5, col.darkened(0.3))
		"corap":
			poly(ci, [Vector2(-8, -20), Vector2(6, -20), Vector2(6, 6), Vector2(18, 6), Vector2(18, 18), Vector2(-8, 18)], col)
			ci.draw_rect(Rect2(-8, -14, 14, 4), Color.WHITE)
			ci.draw_rect(Rect2(-8, -6, 14, 4), Color.WHITE)
		"parasut":
			arc_cap(ci, Vector2(0, -4), 20, PI, TAU, 1.0, col)
			for x in [-18, -6, 6, 18]:
				ci.draw_line(Vector2(x, -4), Vector2(0, 16), INK, 1.5)
			ci.draw_rect(Rect2(-5, 14, 10, 8), col.darkened(0.3))
		"biskuvi":
			ci.draw_rect(Rect2(-12, -5, 24, 10), col)
			for p in [Vector2(-14, -6), Vector2(-14, 6), Vector2(14, -6), Vector2(14, 6)]:
				circle(ci, p, 7.0, col)
		"kulaklik":
			ci.draw_arc(Vector2(0, 4), 17, PI, TAU, 16, INK, 4.0, true)
			rrect(ci, Rect2(-22, 0, 10, 16), 4, col)
			rrect(ci, Rect2(12, 0, 10, 16), 4, col)
		"yelek":
			poly(ci, [Vector2(-16, -18), Vector2(-5, -18), Vector2(0, -6), Vector2(5, -18), Vector2(16, -18), Vector2(18, 20), Vector2(-18, 20)], col)
			ci.draw_rect(Rect2(-17, 4, 34, 5), Color("f5f5f5"))
		"ilac":
			ci.draw_set_transform(c, -0.7, Vector2(k, k))
			rrect(ci, Rect2(-20, -8, 20, 16), 8, col)
			rrect(ci, Rect2(0, -8, 20, 16), 8, Color.WHITE)
			ci.draw_rect(Rect2(-2, -8, 4, 16), Color.WHITE)
		"cizme":
			poly(ci, [Vector2(-10, -20), Vector2(6, -20), Vector2(6, 6), Vector2(20, 8), Vector2(20, 20), Vector2(-10, 20)], col)
			ci.draw_rect(Rect2(-12, -22, 20, 5), col.darkened(0.25))
		"nazar":
			circle(ci, Vector2.ZERO, 20.0, Color("1f4fb5"))
			circle(ci, Vector2.ZERO, 13.0, Color.WHITE)
			circle(ci, Vector2.ZERO, 8.0, Color("7cc3ff"))
			circle(ci, Vector2.ZERO, 4.5, INK)
		"kahve":
			rrect(ci, Rect2(-14, -6, 24, 24), 5, Color.WHITE)
			ci.draw_arc(Vector2(12, 5), 6, -PI * 0.5, PI * 0.5, 10, Color.WHITE, 3.0)
			ci.draw_rect(Rect2(-12, -4, 20, 5), col)
			for x in [-6, 2]:
				ci.draw_line(Vector2(x, -10), Vector2(x + 3, -20), Color(1, 1, 1, 0.8), 2.0)
		"sigorta":
			rrect(ci, Rect2(-16, -20, 32, 40), 4, Color.WHITE)
			for i in 4:
				ci.draw_line(Vector2(-10, -10 + i * 7), Vector2(10, -10 + i * 7), Color(INK, 0.5), 2.0)
			circle(ci, Vector2(8, 12), 7.0, col)
		"pelerin":
			poly(ci, [Vector2(-10, -18), Vector2(10, -18), Vector2(20, 20), Vector2(-20, 20)], col)
			circle(ci, Vector2(0, -18), 5.0, YELLOW)
		"para":
			circle(ci, Vector2.ZERO, 20.0, col.darkened(0.2))
			circle(ci, Vector2.ZERO, 16.0, col)
			ci.draw_string(Game.font_title, Vector2(-8, 10), "₺", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col.darkened(0.45))
		"yay":
			var pts := PackedVector2Array()
			for i in 9:
				pts.append(Vector2(-8 + (i % 2) * 16, 18 - i * 3.5))
			ci.draw_polyline(pts, INK, 2.5)
			ellipse(ci, Vector2(0, -16), 18, 7, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
