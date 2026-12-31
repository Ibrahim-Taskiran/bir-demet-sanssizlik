class_name PxPerson
extends RefCounted
## Piksel sanat karakterler: assets/px/person.txt parçaları kişinin renklerine boyanır,
## kol ve bacaklar iki kemikli iskeletten çizilir, her poz tek dokuya işlenip saklanır.
## Koordinatlar sprite pikseli, karakter sağa bakar.

## Bir sprite pikseli dünyada U birimdir (640x360 piksel ızgarası).
const U := 2.0
const OUT := Color("241a22")
const BACK := Color(0.76, 0.76, 0.82)
## Robot karakterler (oyuncu ve sevgilisi, Evren Robotik yapımı)
const ROBOT_SKIN := Color("b9c6d4")
const ROBOT_EYE := Color("2fd0ff")

const HIP := Vector2(0, 7)
const SHOULDER := Vector2(0, -9)
const HEAD := Vector2(0, -21)
const ANKLE := 22.0
const THIGH := 7.6
const SHIN := 7.6
const UPPER := 6.5
const FORE := 5.5

## İşlenen karenin boyu, karakter merkezinin karedeki yeri ve yürüyüş döngüsündeki kare sayısı.
const CANVAS := Vector2i(72, 84)
const ORIGIN := Vector2i(36, 46)
const STEPS := 12

const TORSO := {"pijama": "torso_pj", "suit": "torso_suit", "takim": "torso_suit", "onluk": "torso_apron", "uniforma": "torso_uniform",
	"lab": "torso_lab", "hirka": "torso_coat", "yelek": "torso_vest", "elbise": "torso_dress", "iskelet": "torso_kaburga"}
const TAIL := {"onluk": "apron_tail", "lab": "lab_tail"}
const FACES := ["dead", "blink", "sleep", "happy", "shock", "sad", "angry"]
## Kendi rengi "hair" ile verilen başlıklar: altındaki saç sabit kahverengi.
const HATS := ["cap", "kasket", "sapka"]

## Görünüm -> paletler ve işlenmiş kareler. Silinmez: serbest kalan doku, yeniden çizilmeyen düğümde beyaz görünür.
static var _kits := {}
## Poz -> kol/bacak pikselleri ve bağlantı noktaları (renkten bağımsız, herkes paylaşır).
static var _poses := {}


static func _kit(o: Dictionary, style: String) -> Dictionary:
	var key := [o.get("skin"), o.get("hair"), o.get("shirt"), o.get("pants"), o.get("shoe"), o.get("look"), o.get("outfit"), style,
		o.get("robot", false), o.get("skirt", false), o.get("extra"), o.get("apron"), o.get("inner"), o.get("stripe", false)]
	var kit = _kits.get(key)
	if kit != null:
		return kit
	var pal := palette(o)
	# kafa: şapkalılarda şapka rengi gömlek kanalına
	var hp := pal
	if style in HATS:
		hp = pal.duplicate()
		var cap: Color = o.get("hair", Color("2b3550"))
		hp["C"] = cap
		hp["c"] = cap.darkened(0.3)
		hp["l"] = cap.lightened(0.3)
		var under: Color = o.get("under", Color("3b2a20"))
		hp["H"] = under
		hp["h"] = under.lightened(0.18)
		hp["d"] = under.darkened(0.4)
	# yüz: eşarpta kaş rengi sabit
	var fp := hp
	if style == "scarf":
		fp = hp.duplicate()
		fp["d"] = Color("3b2a20")
	var cp := pal.duplicate()
	cp["F"] = Color("8a5a3a")
	cp["f"] = Color("5e3a26")
	var bp := {}
	for k in pal:
		bp[k] = pal[k] * BACK
	var head := "head_" + style
	kit = {"body": pal, "head": hp, "face": fp, "case": cp, "back": bp, "frames": {}, "outfit": o.get("outfit", ""),
		"head_part": head if Px.has("person", head) else "head_short", "style": style, "skirt": o.get("skirt", false),
		"robot": o.get("robot", false), "extra": o.get("extra", []), "torso": TORSO.get(o.get("outfit", ""), "torso_pj" if o.get("stripe", false) else "torso_plain")}
	_kits[key] = kit
	return kit


## İki kemikli uzuv: kökten hedefe; bend +1 dirsek/diz öne (sağa), -1 geriye.
static func _ik(a: Vector2, t: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var v := t - a
	var d := clampf(v.length(), 0.01, l1 + l2 - 0.01)
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var base_ang := v.angle()
	var j1 := a + Vector2.from_angle(base_ang + acos(c)) * l1
	var j2 := a + Vector2.from_angle(base_ang - acos(c)) * l1
	return j1 if (j1.x - j2.x) * bend > 0.0 else j2


## Uzvu piksellere döker: [uç, pikseller, roller]. Rol: 0 kontur, 1 taban, 2 gölge, 3 ışık.
static func _limb(a: Vector2, t: Vector2, l1: float, l2: float, r1: float, r2: float, bend: float) -> Array:
	var j := _ik(a, t, l1, l2, bend)
	var end := j + (t - j).normalized() * l2
	var pts := PackedVector2Array()
	var roles := PackedByteArray()
	var box := Rect2(a, Vector2.ZERO).expand(j).expand(end).grow(r1 + 1.5)
	for y in range(floori(box.position.y), ceili(box.end.y)):
		for x in range(floori(box.position.x), ceili(box.end.x)):
			var p := Vector2(x + 0.5, y + 0.5)
			var n := Geometry2D.get_closest_point_to_segment(p, a, j)
			var r := r1
			var n2 := Geometry2D.get_closest_point_to_segment(p, j, end)
			if p.distance_to(n2) - r2 < p.distance_to(n) - r1:
				n = n2
				r = r2
			var d := p.distance_to(n) - r
			if d >= 0.95:
				continue
			var role := 0
			if d < 0.0:
				role = 2 if p.x - n.x < -r * 0.4 else (3 if p.x - n.x > r * 0.55 else 1)
			pts.append(Vector2(x, y))
			roles.append(role)
	return [end, pts, roles]


## Pozun iskeleti: kol ve bacak pikselleri, ayaklar, gövde alçalması.
static func _pose(key: Array) -> Dictionary:
	var hit = _poses.get(key)
	if hit != null:
		return hit
	var ph := TAU * float(key[0]) / STEPS
	var sw: float = key[1]
	var pose: String = key[2]
	var air: bool = key[3]
	# yürüyüş: basan ayak yerde kayar, öne gelen ayak kalkar, açık adımda gövde alçalır
	var la := sin(ph) * sw
	var bob := Vector2(0, roundf(absf(la) * 2.4))
	var xs := [-la * 9.0, la * 9.0]
	var lifts := [maxf(0.0, -cos(ph)) * 4.0 * sw, maxf(0.0, cos(ph)) * 4.0 * sw]
	var feet := []
	for i in 2:
		var part := "foot"
		if lifts[i] > 1.2 or xs[i] < -5.0:
			part = "foot_toe"
		elif xs[i] > 5.0:
			part = "foot_heel"
		feet.append([Vector2((-2.0 if i == 0 else 2.0) + xs[i], ANKLE - lifts[i]), part])
	if air:
		feet = [[Vector2(-7, 17), "foot_toe"], [Vector2(6, 16), "foot"]]
	elif pose == "kneel":
		feet = [[Vector2(-11, 13), "foot_toe"], [Vector2(9, 12), "foot"]]
	var hb := HIP + Vector2(-2, 0) + bob
	var hf := HIP + Vector2(2, 0) + bob

	# kollar: el hedefleri
	var sb := SHOULDER + Vector2(-3, 0) + bob
	var sf := SHOULDER + Vector2(1, 0) + bob
	var arm := UPPER + FORE - 0.6 - 2.0 * sw
	var eb: Vector2
	var ef: Vector2
	match pose:
		"give":
			eb = sb + Vector2(sin(0.25), cos(0.25)) * arm
			ef = sf + Vector2(11, -3)
		"hug":
			eb = sb + Vector2(11, -2)
			ef = sf + Vector2(11, 2)
		"kneel":
			eb = sb + Vector2(9, 2)
			ef = sf + Vector2(11, -3)
		"cheeks":
			eb = Vector2(-6, -16)
			ef = Vector2(7, -16)
		"up":
			var wv := sin(ph * 3.0) * 1.5
			eb = sb + Vector2(-7, -9 + wv)
			ef = sf + Vector2(10, -9 - wv)
		_:
			var aa := -la * 0.75
			if air:
				aa = -0.9
			eb = sb + Vector2(sin(-aa), cos(-aa)) * arm
			ef = sf + Vector2(sin(aa), cos(aa)) * arm
	# yarıçaplar: arka kol, ön kol, bilek, kalça, ayak bileği (iskelette hepsi ince kemik)
	var r := [0.9, 0.9, 0.8, 1.0, 0.9] if key[4] else [1.6, 1.8, 1.5, 2.6, 2.0]
	hit = {"bob": bob, "feet": feet,
		"arm_b": _limb(sb, eb, UPPER, FORE, r[0], r[2], -1.0), "arm_f": _limb(sf, ef, UPPER, FORE, r[1], r[2], -1.0),
		"leg_b": _limb(hb, feet[0][0], THIGH, SHIN, r[3], r[4], 1.0), "leg_f": _limb(hf, feet[1][0], THIGH, SHIN, r[3], r[4], 1.0)}
	_poses[key] = hit
	return hit


static func _stamp(img: Image, part: String, pal: Dictionary, at: Vector2) -> void:
	var im := Px.image("person", part, pal)
	img.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), ORIGIN + Vector2i(at.round() - Px.pivot("person", part)))


static func _paint(img: Image, limb: Array, cols: Array, min_y: float = -99.0) -> void:
	var pts: PackedVector2Array = limb[1]
	var roles: PackedByteArray = limb[2]
	for i in pts.size():
		if pts[i].y >= min_y:
			img.set_pixelv(ORIGIN + Vector2i(pts[i]), cols[roles[i]])


## Bir pozu kişinin renkleriyle tek dokuya işler: [doku, el, kafa kayması].
static func _bake(kit: Dictionary, key: Array) -> Array:
	var ps := _pose(key.slice(0, 5))
	var img := Image.create(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
	var bob: Vector2 = ps["bob"]
	var pal: Dictionary = kit["body"]
	var bp: Dictionary = kit["back"]
	var hand_b: Vector2 = ps["arm_b"][0]
	var hand: Vector2 = ps["arm_f"][0]
	_paint(img, ps["arm_b"], [bp["o"], bp["C"], bp["c"], bp["l"]])
	_stamp(img, "hand", bp, hand_b)
	_paint(img, ps["leg_b"], [bp["o"], bp["P"], bp["p"], bp["q"]])
	_stamp(img, ps["feet"][0][1], bp, ps["feet"][0][0])
	_stamp(img, "hips_kemik" if key[4] else "hips", pal, bob)
	_paint(img, ps["leg_f"], [pal["o"], pal["P"], pal["p"], pal["q"]], HIP.y + bob.y)
	_stamp(img, ps["feet"][1][1], pal, ps["feet"][1][0])
	_stamp(img, kit["torso"], pal, bob)
	if TAIL.has(kit["outfit"]):
		_stamp(img, TAIL[kit["outfit"]], pal, bob)
	if kit["skirt"]:
		_stamp(img, "skirt", pal, bob)
	# kafa: nefeste bir piksel iner
	var nod := bob + Vector2(0, 1 if key[7] else 0)
	var at := HEAD + nod
	var fp: Dictionary = kit["face"]
	_stamp(img, kit["head_part"], kit["head"], at)
	if not key[4]:
		_stamp(img, "face_" + str(key[5]), fp, at)
	var over: Array = (kit["extra"] as Array).duplicate()
	if kit["style"] in ["long", "bun", "scarf"] and key[5] in ["normal", "happy", "shock"]:
		over.append("kirpik")
	if kit["style"] == "long":
		over.append("flower")
	elif kit["robot"]:
		over.append("robot_kulak")
	for e in over:
		_stamp(img, e, fp, at)
	if key[6]:
		_stamp(img, "case", kit["case"], hand_b)
	_paint(img, ps["arm_f"], [pal["o"], pal["C"], pal["c"], pal["l"]])
	_stamp(img, "hand", pal, hand)
	return [ImageTexture.create_from_image(img), hand, nod]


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
	var apron: Color = o.get("apron", Color("3f7a5a"))
	var inner: Color = o.get("inner", Color("6b7a4a"))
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
		"F": shoe, "f": shoe.darkened(0.35), "K": Color("3a2a26"),
		"A": apron, "a": apron.darkened(0.24), "B": inner, "b": inner.darkened(0.28),
		"G": skin.lightened(0.25), "g": skin.darkened(0.3), "i": ROBOT_EYE,
	}


## Art.person ile aynı seçenekler. base: çağıranın çizim dönüşümü.
static func draw(ci: CanvasItem, base: Transform2D, o: Dictionary) -> void:
	var f: float = o.get("facing", 1.0)
	var ph: float = o.get("phase", 0.0)
	var sw := snappedf(clampf(o.get("swing", 0.0), 0.0, 1.0), 0.5)
	var pose: String = o.get("pose", "normal")
	var air: bool = o.get("air", false)
	var tint: Color = o.get("tint", Color.WHITE)
	var kit := _kit(o, o.get("hair_style", "short"))
	var b := base * Transform2D(0.0, Vector2(signf(f) if f != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)

	var face := "normal"
	for n in FACES:
		if o.get(n, false):
			face = n
			break
	# duruşta ve havada adım karesi yok: önbellek boşuna büyümesin
	var step := 0
	if pose == "up" or (sw > 0.0 and not air):
		step = int(roundf(fposmod(ph, TAU) / TAU * STEPS)) % STEPS
	var key := [step, sw, pose, air, kit["outfit"] == "iskelet", face, o.get("case", false), o.get("breath", false)]
	var fr = kit["frames"].get(key)
	if fr == null:
		fr = _bake(kit, key)
		kit["frames"][key] = fr

	if o.get("cape", false) and face != "dead":
		var fl := sin(ph * 0.5) * 2.0 * sw + (5.0 if air else 0.0)
		ci.draw_set_transform_matrix(b * Transform2D(0.0, Vector2.ZERO).scaled(Vector2(U, U)))
		Art.poly(ci, [Vector2(-4, -11), Vector2(4, -11), Vector2(-(10.0 + fl), 10.0), Vector2(-(4.0 + fl * 0.4), 12.0)], Color("b82a3e") * tint)
	ci.draw_set_transform_matrix(b)
	if kit["robot"]:
		_antenna(ci, o, fr[2], tint)
	ci.draw_texture_rect(fr[0], Rect2(-Vector2(ORIGIN) * U, Vector2(CANVAS) * U), false, tint)
	var hw: Vector2 = fr[1] * U
	if o.get("bouquet", false):
		Art.bouquet(ci, hw + Vector2(2.0, -2.0))
	if o.has("ring_box"):
		Art.ring_box(ci, hw + Vector2(6.0, -4.0), float(o["ring_box"]))
	ci.draw_set_transform_matrix(base)


## Robot anteni: başın tepesinde ince çubuk ve yanıp sönen LED.
static func _antenna(ci: CanvasItem, o: Dictionary, nod: Vector2, tint: Color) -> void:
	var top := (HEAD + nod + Vector2(1, -11)) * U
	ci.draw_rect(Rect2(top + Vector2(-1, -12), Vector2(U, 12)), OUT * tint)
	var on := fmod(float(o.get("phase", 0.0)) * 0.25, 2.0) < 1.4
	var led := Color("ff5c8a") if o.get("happy", false) else ROBOT_EYE
	ci.draw_rect(Rect2(top + Vector2(-3, -17), Vector2(3 * U, 3 * U)), OUT * tint)
	ci.draw_rect(Rect2(top + Vector2(-1, -15), Vector2(U, U)), (led if on else led.darkened(0.5)) * tint)
