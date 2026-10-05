class_name PxPerson
extends RefCounted
## Piksel sanat karakterler: assets/px/person.txt parçaları kişinin renklerine boyanır,
## iki kemikli kol/bacak iskeletine takılır. Koordinatlar sprite pikseli, karakter sağa bakar.

## Bir sprite pikseli dünyada U birimdir (640x360 piksel ızgarası).
const U := 2.0
const OUT := Color("241a22")
const BACK := Color(0.76, 0.76, 0.82)
## Robot karakterler (oyuncu ve sevgilisi, Evren Robotik yapımı)
const ROBOT_SKIN := Color("b9c6d4")
const ROBOT_EYE := Color("2fd0ff")

const HIP := Vector2(0, 7)
const SHOULDER := Vector2(0, -9)
const HEAD := Vector2(0, -20)
const THIGH := 10.0
const SHIN := 11.0
const UPPER := 8.0
const FORE := 5.0

## Renk seçenekleri + saç stiline göre bir kez kurulan paletler ve parça dokuları.
## Anahtar seçenek değerlerinin dizisi (hash + eşitlik). Dokular Px._cache'te statik kalır.
static var _kits := {}
const _KITS_MAX := 512


## Bir palet ve o paletle boyanmış parçalar: part -> [doku, hedef dikdörtgen] (parça yoksa []).
static func _sub(pal: Dictionary) -> Dictionary:
	return {"pal": pal, "parts": {}}


static func _kit(o: Dictionary, style: String) -> Dictionary:
	var key := [o.get("skin"), o.get("hair"), o.get("shirt"), o.get("pants"), o.get("shoe"), o.get("look"), o.get("outfit"), style, o.get("robot", false)]
	var kit = _kits.get(key)
	if kit != null:
		return kit
	if _kits.size() >= _KITS_MAX:
		_kits.clear()
	var pal := palette(o)
	# kafa: şapkalılarda şapka rengi gömlek kanalına
	var hp := pal
	if style == "cap":
		hp = pal.duplicate()
		var cap: Color = o.get("hair", Color("2b3550"))
		hp["C"] = cap
		hp["c"] = cap.darkened(0.3)
		hp["l"] = cap.lightened(0.3)
		hp["H"] = Color("3b2a20")
		hp["h"] = Color("5a3e2c")
		hp["d"] = Color("22160f")
	# yüz (ve ön kol, çanta): şapka/eşarpta kaş rengi sabit
	var fp := pal
	if style == "cap" or style == "scarf":
		fp = hp.duplicate()
		fp["d"] = Color("3b2a20")
	var cp := fp.duplicate()
	cp["F"] = Color("6b4430")
	cp["f"] = Color("4a2e20")
	var head := "head_" + style
	if not Px.has("person", head):
		head = "head_short"
	kit = {"body": _sub(pal), "head": _sub(hp), "face": _sub(fp), "case": _sub(cp), "head_part": head}
	_kits[key] = kit
	return kit


## Parçayı pivotu "at" noktasına gelecek, "ang" kadar dönmüş çizer. sk: _sub() kaydı.
static func _part(ci: CanvasItem, base: Transform2D, part: String, sk: Dictionary, at: Vector2, ang: float = 0.0, mod: Color = Color.WHITE) -> void:
	var cache: Dictionary = sk["parts"]
	var e = cache.get(part)
	if e == null:
		e = []
		if Px.has("person", part):
			var t := Px.tex("person", part, sk["pal"])
			e = [t, Rect2(-Px.pivot("person", part) * U, Vector2(t.get_width(), t.get_height()) * U)]
		cache[part] = e
	if e.is_empty():
		return
	ci.draw_set_transform_matrix(base * Transform2D(ang, at * U))
	ci.draw_texture_rect(e[0], e[1], false, mod)


## İki kemikli uzuv: kökten hedefe; bend +1 dirsek/diz öne (sağa), -1 geriye.
static func _ik(a: Vector2, t: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var v := t - a
	var d := clampf(v.length(), 0.01, l1 + l2 - 0.01)
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var base_ang := v.angle()
	var j1 := a + Vector2.from_angle(base_ang + acos(c)) * l1
	var j2 := a + Vector2.from_angle(base_ang - acos(c)) * l1
	return j1 if (j1.x - j2.x) * bend > 0.0 else j2


static func _limb(ci: CanvasItem, base: Transform2D, up: String, lo: String, sk: Dictionary, a: Vector2, t: Vector2, l1: float, l2: float, bend: float, mod: Color) -> Vector2:
	var j := _ik(a, t, l1, l2, bend)
	var end := j + (t - j).normalized() * l2
	_part(ci, base, up, sk, a, (j - a).angle() - PI * 0.5, mod)
	_part(ci, base, lo, sk, j, (end - j).angle() - PI * 0.5, mod)
	return end


static func palette(o: Dictionary) -> Dictionary:
	var skin: Color = o.get("skin", Art.SKIN)
	var hair: Color = o.get("hair", Color("3b2a20"))
	var shirt: Color = o.get("shirt", Color("f08a3c"))
	var pants: Color = o.get("pants", Color("34507a"))
	var shoe: Color = o.get("shoe", Art.INK)
	var stripe := shirt.lightened(0.45)
	var lk: String = o.get("look", "")
	match o.get("outfit", ""):
		"pijama":
			shirt = Art.PIJAMA_COL.get(lk, Art.PIJAMA_COL["mavi"])
			pants = shirt
			shoe = Color("a0694a")
			stripe = {"kalp": Color("e2445c"), "yildiz": Color("ffd166"), "altin": Color("fff6d0")}.get(lk, shirt.lightened(0.55))
		"suit":
			shirt = Art.SUIT_COL.get(lk, Art.SUIT_COL["lacivert"])
			pants = shirt.darkened(0.12)
			shoe = Color("1a141c") if lk != "beyaz" else Color("8a5a3b")
			stripe = shirt.lightened(0.15)
	var eye := OUT
	var mouth := Color("a04848")
	if o.get("robot", false):
		# robot: metal gövde rengi, mavi LED gözler
		skin = o.get("skin", ROBOT_SKIN)
		eye = ROBOT_EYE
		mouth = Color("3a4a5c")
	return {
		"o": OUT, "e": eye, "w": Color.WHITE, "m": mouth, "W": Color("f5f3ee"),
		"R": Color("d6334a"), "r": Color("962036"), "Y": Color("e0b44a"),
		"H": hair, "h": hair.lightened(0.22), "d": hair.darkened(0.38),
		"S": skin, "s": skin.darkened(0.14), "k": skin.lerp(Color("e0505a"), 0.35),
		"C": shirt, "c": shirt.darkened(0.22), "l": stripe,
		"P": pants, "p": pants.darkened(0.22), "q": stripe if o.get("outfit", "") == "pijama" else pants,
		"F": shoe, "f": shoe.darkened(0.35),
	}


## Art.person ile aynı seçenekler. base: çağıranın çizim dönüşümü.
static func draw(ci: CanvasItem, base: Transform2D, o: Dictionary) -> void:
	var f: float = o.get("facing", 1.0)
	var ph: float = o.get("phase", 0.0)
	var sw: float = o.get("swing", 0.0)
	var pose: String = o.get("pose", "normal")
	var air: bool = o.get("air", false)
	var dead: bool = o.get("dead", false)
	var tint: Color = o.get("tint", Color.WHITE)
	var outfit: String = o.get("outfit", "")
	var style: String = o.get("hair_style", "short")
	var kit := _kit(o, style)
	var body: Dictionary = kit["body"]
	var b := base * Transform2D(0.0, Vector2(signf(f) if f != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)
	var back := BACK * tint

	# bacaklar: eski poz sisteminin ayak hedefleri (dünya / 2)
	var la := sin(ph) * 0.62 * sw
	var a_front := la
	var a_back := -la
	if air:
		a_front = 0.55
		a_back = -0.35
	var reach := THIGH + SHIN - 0.6
	var hb := HIP + Vector2(-1, 0)
	var hf := HIP + Vector2(1, 0)
	var fb := hb + Vector2(sin(a_back), cos(a_back)) * reach
	var ff := hf + Vector2(sin(a_front), cos(a_front)) * reach
	if air:
		fb = hb + Vector2(-3, 13)
		ff = hf + Vector2(5, 11)
	var kneel := pose == "kneel"
	if kneel:
		fb = hb + Vector2(-9, 12)
		ff = hf + Vector2(10, 12)

	# kollar: el hedefleri
	var sb := SHOULDER + Vector2(-2, 0)
	var sf := SHOULDER + Vector2(2, 0)
	var arm := UPPER + FORE - 0.5
	var eb: Vector2
	var ef: Vector2
	match pose:
		"give":
			eb = sb + Vector2(sin(0.25), cos(0.25)) * arm
			ef = sf + Vector2(13, -4)
		"hug":
			eb = sb + Vector2(12, -2)
			ef = sf + Vector2(12, 2)
		"kneel":
			eb = sb + Vector2(9, 2)
			ef = sf + Vector2(12, -3)
		"cheeks":
			eb = Vector2(-6, -16)
			ef = Vector2(7, -16)
		"up":
			var wv := sin(ph * 3.0) * 1.5
			eb = sb + Vector2(-6, -11 + wv)
			ef = sf + Vector2(6, -12 - wv)
		_:
			var aa := -la * 0.9
			if air:
				aa = -0.9
			eb = sb + Vector2(sin(-aa), cos(-aa)) * arm
			ef = sf + Vector2(sin(aa), cos(aa)) * arm

	if o.get("cape", false) and not dead:
		var fl := sin(ph * 0.5) * 2.0 * sw + (5.0 if air else 0.0)
		ci.draw_set_transform_matrix(b * Transform2D(0.0, Vector2.ZERO).scaled(Vector2(U, U)))
		Art.poly(ci, [Vector2(-4, -11), Vector2(4, -11), Vector2(-(10.0 + fl), 10.0), Vector2(-(4.0 + fl * 0.4), 12.0)], Color("b82a3e") * tint)

	var bhand := _limb(ci, b, "arm_up", "arm_lo", body, sb, eb, UPPER, FORE, -1.0, back)
	_limb(ci, b, "leg_up", "leg_lo", body, hb, fb, THIGH, SHIN, 1.0, back)
	_limb(ci, b, "leg_up", "leg_lo", body, hf, ff, THIGH, SHIN, 1.0, tint)
	var torso := "torso_plain"
	if outfit == "pijama" or o.get("stripe", false):
		torso = "torso_pj"
	elif outfit == "suit":
		torso = "torso_suit"
	_part(ci, b, torso, body, Vector2.ZERO, 0.0, tint)
	if o.get("skirt", false):
		_part(ci, b, "skirt", body, Vector2.ZERO, 0.0, tint)

	# kafa
	_part(ci, b, kit["head_part"], kit["head"], HEAD, 0.0, tint)
	var face := "face_normal"
	if dead:
		face = "face_dead"
	elif o.get("blink", false):
		face = "face_blink"
	elif o.get("sleep", false):
		face = "face_sleep"
	elif o.get("happy", false):
		face = "face_happy"
	elif o.get("shock", false):
		face = "face_shock"
	elif o.get("sad", false):
		face = "face_sad"
	elif o.get("angry", false):
		face = "face_angry"
	var fsk: Dictionary = kit["face"]
	_part(ci, b, face, fsk, HEAD, 0.0, tint)
	if style == "long":
		_part(ci, b, "flower", fsk, HEAD, 0.0, tint)

	if o.get("robot", false):
		_antenna(ci, b, o, tint)

	if o.get("case", false):
		# arka elde evrak çantası: tutamak elde, çanta altında sallanır
		_part(ci, b, "case", kit["case"], bhand.round(), 0.0, tint)
	var hand := _limb(ci, b, "arm_up", "arm_lo", fsk, sf, ef, UPPER, FORE, -1.0, tint)
	ci.draw_set_transform_matrix(b)
	var hw := hand * U
	if o.get("bouquet", false):
		Art.bouquet(ci, hw + Vector2(2.0, -2.0))
	if o.has("ring_box"):
		Art.ring_box(ci, hw + Vector2(6.0, -4.0), float(o["ring_box"]))
	ci.draw_set_transform_matrix(base)


## Robot anteni: başın tepesinde ince çubuk ve yanıp sönen LED.
static func _antenna(ci: CanvasItem, b: Transform2D, o: Dictionary, tint: Color) -> void:
	ci.draw_set_transform_matrix(b)
	var top := (HEAD + Vector2(1, -11)) * U
	ci.draw_rect(Rect2(top + Vector2(-1, -12), Vector2(U, 12)), OUT * tint)
	var on := fmod(float(o.get("phase", 0.0)) * 0.25, 2.0) < 1.4
	var led := Color("ff5c8a") if o.get("happy", false) else ROBOT_EYE
	ci.draw_rect(Rect2(top + Vector2(-3, -17), Vector2(3 * U, 3 * U)), OUT * tint)
	ci.draw_rect(Rect2(top + Vector2(-1, -15), Vector2(U, U)), (led if on else led.darkened(0.5)) * tint)
