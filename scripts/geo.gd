class_name Geo
extends Node2D
## Bölüm geometrisi: katı bloklar, tek yönlü ve zıplatan platformlar, hareketli platformlar,
## ölümcül olmayan çukurlar ve uğurlu yoncalar. Odalar temaya göre kaplanır.

const G := 600.0

var stage: Stage
var theme_id := ""
## {r: Rect2, type: "solid" | "oneway" | "bounce", skin, climb?, mv?: {a, b, period, t}, squish?}
var blocks: Array = []
var pits: Array = []
var clovers: Array = []
var flowers: Array = []
## Uğur böcekleri: odalardaki doğru yolu gösterir, Şans göstergesini doldurur.
var bugs: Array = []
## Takılan oyuncuya yardım: duvar odasında uzun süre kalırsa merdiven gelir.
var helpers: Array = []
var tt := 0.0
var rng := RandomNumberGenerator.new()

## Çizim iki katmanda: statik bloklar Geo'nun kendisinde (yalnızca blok listesi değişince yeniden
## çizilir), hareketli/animasyonlu öğeler üstteki küçük _dyn katmanında her karede çizilir.
## Çizim yardımcıları `ci` hedefine çizer; _dyn çizerken ci geçici olarak o katmandır.
var ci: CanvasItem = self
var _dyn: _Layer
## Statik katman: [blok, sadece_gövde] (sadece_gövde: panonun animasyonu _dyn'de).
var _stat_list: Array = []
## Dinamik katman: [blok, sadece_animasyon]; blok sırası korunur.
var _dyn_list: Array = []
## Su dalgası çizilen çukurlar (dinamik).
var _wave_pits: Array = []
var _laid_n := -1


class _Layer extends Node2D:
	var geo: Geo

	func _draw() -> void:
		geo.ci = self
		geo._draw_dyn()
		geo.ci = geo

# temaya göre oda sırası ve kaplamalar
const ROOMS := {
	"yatak": ["bounce", "tunnel", "steps", "wall"],
	"sokak": ["steps", "gap", "tunnel", "wall", "bounce"],
	"magaza": ["steps", "tunnel", "bounce", "wall"],
	"pazar": ["bounce", "steps", "gap", "tunnel", "wall"],
	"park": ["gap", "lift", "steps", "bounce"],
	"kuyumcu": ["steps", "tunnel", "wall", "lift"],
	"metro": ["lift", "gap", "tunnel", "wall"],
	"cicekci": ["steps", "bounce", "lift", "tunnel"],
	"kopru": ["gap", "lift", "wall", "steps"],
	"son": ["steps", "gap", "bounce", "wall"],
}
const SKINS := {
	"yatak": {"block": "wood", "plat": "shelf", "bounce": "bed", "low": "bedframe"},
	"apartman": {"block": "brick", "plat": "stair", "bounce": "cushion", "low": "pipe"},
	"sokak": {"block": "dumpster", "plat": "scaffold", "bounce": "awning", "low": "scaffold_low"},
	"magaza": {"block": "table", "plat": "shelf", "bounce": "cushion", "low": "rack"},
	"pazar": {"block": "crate", "plat": "stall", "bounce": "awning", "low": "stall_low"},
	"park": {"block": "hedge", "plat": "lily", "bounce": "tramp", "low": "slide"},
	"kuyumcu": {"block": "case", "plat": "glass", "bounce": "cushion", "low": "velvet"},
	"metro": {"block": "machine", "plat": "metal", "bounce": "cushion", "low": "bar"},
	"cicekci": {"block": "planter", "plat": "shelf", "bounce": "cushion", "low": "arch"},
	"kopru": {"block": "girder", "plat": "boat", "bounce": "tramp", "low": "girder_low"},
	"son": {"block": "car", "plat": "scaffold", "bounce": "awning", "low": "scaffold_low"},
}

# tırmanılan eşyalar: rol -> çizim
const PROPS := {
	"yatak": {"low": "koli", "mid": "komodin", "tall": "kitaplik", "pole": "lambader"},
	"apartman": {"low": "koli", "mid": "komodin", "tall": "kitaplik", "pole": "lambader"},
	"sokak": {"low": "cop", "mid": "elektrik", "tall": "bufe", "pole": "trafik"},
	"magaza": {"low": "koli", "mid": "raf", "tall": "raf", "pole": "lambader"},
	"pazar": {"low": "crate", "mid": "crate", "tall": "crate", "pole": "fener"},
	"park": {"low": "cop", "mid": "elektrik", "tall": "bufe", "pole": "fener"},
	"kuyumcu": {"low": "koli", "mid": "case", "tall": "case", "pole": "lambader"},
	"metro": {"low": "cop", "mid": "otomat", "tall": "otomat", "pole": "tabela"},
	"cicekci": {"low": "planter", "mid": "raf", "tall": "raf", "pole": "lambader"},
	"kopru": {"low": "cop", "mid": "elektrik", "tall": "bufe", "pole": "fener"},
	"son": {"low": "cop", "mid": "car", "tall": "bufe", "pole": "trafik"},
}
# alçak geçitler artık asılı pano: yazı, alt yazı, zemin rengi
const BOARDS := {
	"yatak": ["GÜNAYDIN!", "bugün o gün", "8fb8e8"],
	"apartman": ["APARTMAN DUYURU", "asansör yine bozuk", "e0b44a"],
	"sokak": ["BİR DEMET KOLA", "buz gibi mutluluk", "e0453a"],
	"magaza": ["%70 İNDİRİM", "takım elbise reyonu", "c0392b"],
	"pazar": ["TAZE MEYVE", "kilosu bir gülümseme", "3fae5f"],
	"park": ["PİKNİK GÜNÜ", "çimlere basmayın", "5fae7e"],
	"kuyumcu": ["24 AYAR AŞK", "yüzükte kampanya", "4a3b5c"],
	"metro": ["PERON 2 >", "kapılara yaslanmayın", "2f5fae"],
	"cicekci": ["ÇİÇEK DÜNYASI", "gül, papatya, lale", "e86fa4"],
	"kopru": ["BOĞAZ TURU", "her saat başı", "2f7fae"],
	"son": ["BUGÜN O GÜN", "geç kalma!", "e2445c"],
}


func setup(s: Stage) -> void:
	stage = s
	theme_id = s.theme_id
	rng.seed = hash(theme_id + "geo")


func skin(kind: String) -> String:
	return SKINS.get(theme_id, SKINS["sokak"])[kind]


# ------------------------------------------------------------ yapı taşları

func solid(x: float, y: float, w: float, h: float, sk: String = "", climb: bool = true) -> Dictionary:
	var b := {"r": Rect2(x, y, w, h), "type": "solid", "skin": sk if sk != "" else skin("block"), "climb": climb}
	blocks.append(b)
	return b


func oneway(x: float, y: float, w: float, sk: String = "") -> Dictionary:
	var b := {"r": Rect2(x, y, w, 14), "type": "oneway", "skin": sk if sk != "" else skin("plat")}
	blocks.append(b)
	return b


func bounce(x: float, w: float) -> Dictionary:
	var b := {"r": Rect2(x, G - 34, w, 34), "type": "bounce", "skin": skin("bounce"), "squish": 0.0}
	blocks.append(b)
	return b


func mover(a: Vector2, b: Vector2, w: float, period: float, t0: float = -1.0, sk: String = "") -> Dictionary:
	var d := {"r": Rect2(a, Vector2(w, 16)), "type": "oneway", "skin": sk if sk != "" else skin("plat"),
		"mv": {"a": a, "b": b, "period": period, "t": t0 if t0 >= 0.0 else rng.randf() * period}}
	blocks.append(d)
	return d


func pit(x0: float, x1: float) -> void:
	pits.append({"x0": x0, "x1": x1})
	stage.add_hole(x0, x1, self)


func clover(p: Vector2) -> void:
	clovers.append({"p": p, "taken": false})


func flower(p: Vector2) -> void:
	flowers.append({"p": p, "taken": false})


## a'dan b'ye n uğur böceği; lift > 0 ise zıplama kavisi gibi yukarı bombeli dizilir.
func bug_line(a: Vector2, b: Vector2, n: int, lift: float = 0.0) -> void:
	for i in n:
		var k := float(i) / maxf(1.0, n - 1.0)
		bugs.append({"p": a.lerp(b, k) - Vector2(0, sin(k * PI) * lift), "taken": false})


## Zeminde duran tema eşyası (çöp kovası, dolap, raf...). role: low | mid | tall
func prop(x: float, w: float, h: float, role: String) -> Dictionary:
	return solid(x, G - h, w, h, PROPS.get(theme_id, PROPS["sokak"])[role])


## Direk ve tepesindeki başlık (trafik lambası, sokak lambası, lambader): üstüne basılır.
func pole(x: float, w: float, top: float, head_h: float) -> void:
	var k: String = PROPS.get(theme_id, PROPS["sokak"])["pole"]
	solid(x, top, w, head_h, "head:" + k)
	solid(x + w * 0.5 - 8.0, top + head_h, 16, G - top - head_h, "pole:" + k)


# ------------------------------------------------------------ odalar

## Odayı x0'dan başlayarak kurar, genişliğini döndürür. with_clover: zor bir yere yonca koy.
func room(kind: String, x0: float, with_clover: bool) -> float:
	match kind:
		"steps":
			# sırayla yükselen eşyalar ve yüksek bir raf
			prop(x0 + 40, 100, 60, "low")
			prop(x0 + 170, 110, 120, "mid")
			prop(x0 + 300, 100, 180, "tall")
			oneway(x0 + 440, G - 270, 150)
			bug_line(Vector2(x0 + 90, G - 150), Vector2(x0 + 350, G - 270), 3)
			bug_line(Vector2(x0 + 600, G - 300), Vector2(x0 + 680, G - 80), 3)
			if with_clover:
				clover(Vector2(x0 + 515, G - 310))
			return 660.0
		"gap":
			# düşmeyen çukur: üstünde platformlar
			pit(x0 + 120, x0 + 560)
			oneway(x0 + 190, G - 90, 110)
			oneway(x0 + 370, G - 150, 110)
			bug_line(Vector2(x0 + 110, G - 70), Vector2(x0 + 245, G - 130), 3, 50.0)
			bug_line(Vector2(x0 + 480, G - 200), Vector2(x0 + 610, G - 60), 3, 30.0)
			if theme_id in ["park", "kopru", "metro"]:
				mover(Vector2(x0 + 150, G - 40), Vector2(x0 + 420, G - 40), 110, 3.2)
			if with_clover:
				clover(Vector2(x0 + 425, G - 250))
			return 680.0
		"tunnel":
			# alçak asılı pano: altından eğil ya da kay
			solid(x0 + 120, G - 360, 320, 296, skin("low"), false)
			bug_line(Vector2(x0 + 160, G - 26), Vector2(x0 + 400, G - 26), 4)
			if with_clover:
				clover(Vector2(x0 + 280, G - 30))
			return 560.0
		"wall":
			# eşyaların üstünden zıplayarak yukarı: alçak, orta, sonra direğin tepesi
			helpers.append({"x0": x0, "t": 0.0, "done": false})
			prop(x0 + 60, 70, 90, "low")
			prop(x0 + 210, 90, 190, "mid")
			pole(x0 + 350, 56, G - 300, 80)
			bug_line(Vector2(x0 + 95, G - 130), Vector2(x0 + 255, G - 240), 2, 30.0)
			bug_line(Vector2(x0 + 440, G - 300), Vector2(x0 + 500, G - 90), 3)
			if with_clover:
				clover(Vector2(x0 + 378, G - 350))
			return 520.0
		"bounce":
			# zıplatan minder olmadan aşılamayan duvar
			bounce(x0 + 150, 110)
			prop(x0 + 360, 100, 270, "tall")
			oneway(x0 + 230, G - 350, 110)
			bug_line(Vector2(x0 + 205, G - 130), Vector2(x0 + 205, G - 310), 4)
			if with_clover:
				clover(Vector2(x0 + 285, G - 400))
			return 620.0
		"bascule":
			# açılan köprü: iki yarı sırayla kalkar, altında tekne gidip gelir
			pit(x0 + 100, x0 + 700)
			mover(Vector2(x0 + 100, G - 14), Vector2(x0 + 100, G - 250), 300, 4.4, 0.0, "metal")
			mover(Vector2(x0 + 400, G - 14), Vector2(x0 + 400, G - 250), 300, 4.4, 2.2, "metal")
			mover(Vector2(x0 + 130, G - 20), Vector2(x0 + 560, G - 20), 110, 6.0, 1.0, "boat")
			if with_clover:
				clover(Vector2(x0 + 400, G - 330))
			return 800.0
		"lift":
			# dikey hareketli platform ve yüksek çıkıntı
			mover(Vector2(x0 + 160, G - 40), Vector2(x0 + 160, G - 290), 120, 3.6)
			oneway(x0 + 320, G - 300, 180)
			bug_line(Vector2(x0 + 340, G - 330), Vector2(x0 + 480, G - 330), 3)
			prop(x0 + 520, 60, 170, "mid")
			if with_clover:
				clover(Vector2(x0 + 410, G - 345))
			return 680.0
	return 0.0


## Apartman: katlar üst üste, merdivenler sırayla sağda ve solda. Döndürür: her katın zemin y'si.
func apartment_floors(x0: float, width: float, floors: int) -> Array:
	var ys := []
	for k in floors:
		var y := G - k * 300.0
		ys.append(y)
		if k == floors - 1:
			break
		var slab_y := y - 300.0
		var hole_right := k % 2 == 0
		var hole_x := x0 + width - 300.0 if hole_right else x0 + 40.0
		# döşeme: merdiven boşluğu hariç
		if hole_right:
			solid(x0 - 400, slab_y, hole_x - (x0 - 400), 30, "slab", false)
			solid(hole_x + 260, slab_y, x0 + width + 400 - (hole_x + 260), 30, "slab", false)
		else:
			solid(x0 - 400, slab_y, hole_x - (x0 - 400), 30, "slab", false)
			solid(hole_x + 260, slab_y, x0 + width + 400 - (hole_x + 260), 30, "slab", false)
		# merdiven basamakları
		for i in 5:
			var sx := hole_x + (i * 50.0 if hole_right else 210.0 - i * 50.0)
			oneway(sx, y - 60.0 - i * 60.0, 70, "stair")
	return ys


# ------------------------------------------------------------ döngü

func _physics_process(delta: float) -> void:
	tt += delta
	for b in blocks:
		if b.has("squish"):
			b["squish"] = maxf(0.0, float(b["squish"]) - delta * 4.0)
		if not b.has("mv"):
			continue
		var mv: Dictionary = b["mv"]
		mv["t"] = float(mv["t"]) + delta
		var k := 0.5 - 0.5 * cos(float(mv["t"]) * TAU / float(mv["period"]))
		var np: Vector2 = (mv["a"] as Vector2).lerp(mv["b"], k)
		var r: Rect2 = b["r"]
		var d := np - r.position
		r.position = np
		b["r"] = r
		if is_same(stage.player.riding, b):
			stage.player.position += d
	var p: Player = stage.player
	for hp in helpers:
		if hp["done"]:
			continue
		var rx := p.position.x - float(hp["x0"])
		if rx > 60.0 and rx < 300.0 and p.position.y > G - 240.0:
			hp["t"] = float(hp["t"]) + delta
			if float(hp["t"]) > 20.0:
				hp["done"] = true
				var bx := float(hp["x0"]) + 300.0
				oneway(float(hp["x0"]) + 140.0, G - 150.0, 60, "stair")
				oneway(bx, G - 250.0, 50, "stair")
				stage.say(Vector2(bx + 30.0, G - 300.0), "Kapıcı merdiven bıraktı. Rica ederim.", 2.2)
				Sfx.play("clank")
	if p.alive:
		var hb := p.hitbox()
		for c in clovers:
			if not c["taken"] and hb.grow(6).has_point(c["p"]):
				c["taken"] = true
				stage.clover_taken(c["p"])
		for bg in bugs:
			if not bg["taken"] and hb.grow(14).has_point(bg["p"]):
				bg["taken"] = true
				stage.bug_taken(bg["p"])
		for fl in flowers:
			if not fl["taken"] and hb.grow(8).has_point(fl["p"]):
				fl["taken"] = true
				stage.flower_taken(fl["p"])
	if blocks.size() != _laid_n:
		_layout()
	_dyn.queue_redraw()


## Ölümcül olmayan çukur: oyuncuyu kenara geri koy.
func on_fall() -> void:
	var p: Player = stage.player
	var back := float(p.hole.get("x0", p.position.x)) - 50.0
	p.leave_hole(back, -700.0)
	p.fell_reported = false
	p.invuln = 1.0
	stage.pit_penalty(Vector2(back, G - 120))


# ------------------------------------------------------------ çizim

func _ready() -> void:
	_dyn = _Layer.new()
	_dyn.geo = self
	_dyn.name = "Dyn"
	add_child(_dyn)
	_layout()


## Blokları katmanlara ayırır. Tek katmanlı eski çizimle aynı görüntü için: zamanla değişen bir
## öğeden sonra çizilen ve onunla çakışabilen statik blok da dinamik katmana alınır.
func _layout() -> void:
	_laid_n = blocks.size()
	_stat_list.clear()
	_dyn_list.clear()
	_wave_pits.clear()
	var dyn_rects: Array = []
	if theme_id in WATER:
		for pt in pits:
			_wave_pits.append(pt)
			dyn_rects.append(Rect2(float(pt["x0"]), G, float(pt["x1"]) - float(pt["x0"]), 200.0))
	for b in blocks:
		var vr := _vis_rect(b)
		var dyn := _animated(b)
		if not dyn:
			for dr in dyn_rects:
				if vr.intersects(dr):
					dyn = true
					break
		if dyn:
			_dyn_list.append([b, false])
			dyn_rects.append(vr)
		elif _board_anim(b):
			_stat_list.append([b, true])
			_dyn_list.append([b, true])
			dyn_rects.append(vr)
		else:
			_stat_list.append([b, false])
	queue_redraw()


## Kendisi her karede değişen blok: hareketli, zıplatan, yanıp sönen lamba başlığı (ve direği).
func _animated(b: Dictionary) -> bool:
	if b.has("mv") or b["type"] == "bounce":
		return true
	var sk: String = b["skin"]
	return b["type"] == "solid" and sk in ["head:trafik", "head:fener", "pole:trafik", "pole:fener"]


## Doku yoksa _draw_solid panoyu çizer: ampuller ve çiçek animasyonu dinamik katmanda.
func _board_anim(b: Dictionary) -> bool:
	var sk: String = b["skin"]
	if b["type"] != "solid" or not sk in BOARD_SKINS:
		return false
	if Art.tex("p_%s_%s" % [sk, theme_id]) or Art.tex("p_" + sk):
		return false
	return _nine_box(sk, 4) == null


## Bloğun çizimde kaplayabileceği alanın cömert üst sınırı (gölge, ok, ışık, bacak, zincir...).
func _vis_rect(b: Dictionary) -> Rect2:
	var r: Rect2 = b["r"]
	if b.has("mv"):
		r = Rect2(b["mv"]["a"], r.size).merge(Rect2(b["mv"]["b"], r.size))
	r = r.grow(40.0)
	var sk: String = b["skin"]
	if sk in BOARD_SKINS:
		r = r.grow_individual(0.0, 440.0, 0.0, 0.0)
	if b["type"] != "solid" or sk in BOARD_SKINS or sk.begins_with("pole:"):
		r = r.merge(Rect2(r.position.x, r.position.y, r.size.x, maxf(0.0, G + 10.0 - r.position.y)))
	return r


func _draw() -> void:
	for pt in pits:
		_draw_pit(float(pt["x0"]), float(pt["x1"]))
	for e in _stat_list:
		if e[1]:
			_draw_board_body(e[0]["r"])
		else:
			_draw_block(e[0])


func _draw_dyn() -> void:
	for pt in _wave_pits:
		_draw_waves(float(pt["x0"]), float(pt["x1"]))
	for e in _dyn_list:
		if e[1]:
			_draw_board_anim(e[0]["r"])
		else:
			_draw_block(e[0])
	for c in clovers:
		if not c["taken"]:
			_draw_clover(c["p"] + Vector2(0, sin(tt * 3.0 + c["p"].x) * 4.0))
	for bg in bugs:
		if not bg["taken"]:
			_draw_bug(bg["p"] + Vector2(0, sin(tt * 3.5 + bg["p"].x * 0.02) * 3.0))
	for fl in flowers:
		if not fl["taken"]:
			_draw_daisy(fl["p"] + Vector2(0, sin(tt * 2.5 + fl["p"].x) * 3.0))


func _draw_block(b: Dictionary) -> void:
	var r: Rect2 = b["r"]
	match b["type"]:
		"solid":
			_draw_solid(r, b["skin"])
		"oneway":
			_draw_plat(r, b["skin"], b.has("mv"))
		"bounce":
			_draw_bounce(r, b["skin"], float(b["squish"]))


func _shade(r: Rect2, col: Color, rad: float = 6.0) -> void:
	Art.rrect(ci, Rect2(r.position + Vector2(5, 6), r.size), rad, Color(0, 0, 0, 0.16))
	Art.rrect(ci, r.grow(2), rad + 1, Art.INK)
	Art.grad_rect(ci, r, rad, col.lightened(0.12), col.darkened(0.14))
	ci.draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, 3)), Color(1, 1, 1, 0.28))


## Piksel sanat 9 dilim dokusu (assets/px/nine_<ad>.png): kenarlar sabit, orta döşenir. Yoksa false.
static var _nines := {}


func _nine_box(n: String, margin: int) -> StyleBoxTexture:
	if not _nines.has(n):
		var p := "res://assets/px/nine_%s.png" % n
		var sb: StyleBoxTexture = null
		if ResourceLoader.exists(p):
			sb = StyleBoxTexture.new()
			sb.texture = load(p)
			sb.set_texture_margin_all(margin)
			sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		_nines[n] = sb
	return _nines[n]


func _nine(n: String, r: Rect2, margin: int = 4) -> bool:
	var st := _nine_box(n, margin)
	if st == null:
		return false
	var u := PxPerson.U
	ci.draw_set_transform((r.position / u).round() * u, 0.0, Vector2(u, u))
	ci.draw_style_box(st, Rect2(Vector2.ZERO, (r.size / u).round()))
	ci.draw_set_transform(Vector2.ZERO)
	return true


func _draw_solid(r: Rect2, sk: String) -> void:
	if sk.begins_with("pole:"):
		_draw_pole(r, sk.substr(5))
		return
	if sk.begins_with("head:"):
		_draw_head(r, sk.substr(5))
		return
	# AI ile üretilmiş eşya görseli varsa onu çiz (önce temaya özel)
	var pt := Art.tex("p_%s_%s" % [sk, theme_id])
	if not pt:
		pt = Art.tex("p_" + sk)
	if pt:
		ci.draw_texture_rect(pt, r, false, Color("c8b4cc") if theme_id == "son" else Color.WHITE)
		return
	if _nine(sk, r):
		return
	match sk:
		"slab":
			ci.draw_rect(r, Color("8a7f66"))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color("b8ae90"))
		"wood":
			_shade(r, Color("a0694a"))
			var y := r.position.y + 26.0
			while y < r.end.y - 8.0:
				ci.draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6, y), Color(0, 0, 0, 0.18), 2.0)
				Art.circle(ci, Vector2(r.get_center().x, y - 12), 3, Color("e0b44a"))
				y += 34.0
		"brick":
			if theme_id == "apartman" and _nine("apt_step", r):
				return
			_shade(r, Color("b5534b"), 2.0)
			var by := r.position.y + 14.0
			var row := 0
			while by < r.end.y:
				ci.draw_line(Vector2(r.position.x, by), Vector2(r.end.x, by), Color(0, 0, 0, 0.15), 2.0)
				var bx := r.position.x + (0.0 if row % 2 == 0 else 16.0)
				while bx < r.end.x:
					ci.draw_line(Vector2(bx, by - 14), Vector2(bx, by), Color(0, 0, 0, 0.15), 2.0)
					bx += 32.0
				by += 14.0
				row += 1
		"dumpster", "machine":
			var c := Color("3f8a5a") if sk == "dumpster" else Color("6c8ed8")
			_shade(r, c, 8.0)
			if sk == "machine":
				Art.rrect(ci, Rect2(r.position + Vector2(10, 14), Vector2(r.size.x - 20, minf(80.0, r.size.y * 0.4))), 4, Color("cfe7f2"))
			else:
				ci.draw_rect(Rect2(r.position + Vector2(-4, 0), Vector2(r.size.x + 8, 10)), c.darkened(0.3))
		"table":
			_shade(Rect2(r.position, Vector2(r.size.x, 18)), Color("c9a06b"))
			ci.draw_rect(Rect2(r.position + Vector2(8, 18), Vector2(10, r.size.y - 18)), Color("8a6a48"))
			ci.draw_rect(Rect2(Vector2(r.end.x - 18, r.position.y + 18), Vector2(10, r.size.y - 18)), Color("8a6a48"))
			for i in int(r.size.x / 30.0):
				Art.rrect(ci, Rect2(r.position.x + 6 + i * 30, r.position.y - 10, 24, 10), 3, [Color("e0453a"), Color("6c8ed8"), Color("ffd166")][i % 3])
		"crate":
			_shade(r, Color("c48c5c"), 3.0)
			var cy := r.position.y
			while cy < r.end.y - 4.0:
				ci.draw_rect(Rect2(r.position.x + 2, cy + 2, r.size.x - 4, 4), Color("9b6b43"))
				cy += 40.0
			if r.size.y >= 40.0:
				for i in int(r.size.x / 24.0):
					Art.circle(ci, Vector2(r.position.x + 12 + i * 24, r.position.y - 6), 9, Color("f2a33a"))
		"hedge":
			Art.rrect(ci, Rect2(r.position + Vector2(5, 6), r.size), 18, Color(0, 0, 0, 0.16))
			Art.grad_rect(ci, r, 18, Color("6fbf5a"), Color("3f8a3a"))
			for i in int(r.size.x / 22.0) + 1:
				Art.circle(ci, Vector2(r.position.x + 8 + i * 22, r.position.y + 6), 14, Color("6fbf5a"))
		"case":
			_shade(r, Color("4a3b5c"), 4.0)
			Art.rrect(ci, Rect2(r.position + Vector2(6, 8), Vector2(r.size.x - 12, minf(48.0, r.size.y - 12))), 4, Color(0.75, 0.9, 1.0, 0.4))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color("e0b44a"))
		"planter":
			_shade(r, Color("c8693f"), 6.0)
			for i in int(r.size.x / 26.0):
				var fp := Vector2(r.position.x + 13 + i * 26, r.position.y - 10)
				ci.draw_line(fp + Vector2(0, 10), fp, Color("4f8a3a"), 3.0)
				Art.circle(ci, fp, 8, [Color("e2445c"), Color("ffd35a"), Color("f38bb3")][i % 3])
		"girder":
			_shade(r, Color("c0392b"), 2.0)
			var gx := r.position.x
			while gx < r.end.x - 10.0:
				ci.draw_line(Vector2(gx, r.position.y), Vector2(minf(gx + 30, r.end.x), r.end.y), Color(0, 0, 0, 0.2), 3.0)
				gx += 30.0
		"car":
			_draw_van(r)
		"bedframe", "pipe", "scaffold_low", "rack", "stall_low", "slide", "velvet", "bar", "arch", "girder_low":
			_draw_board_body(r)
			_draw_board_anim(r)
		"cop", "elektrik", "bufe", "koli", "komodin", "kitaplik", "raf", "otomat":
			_draw_prop(r, sk)
		_:
			_shade(r, Color("8a8f99"))


## Park etmiş kargo minibüsü (arkadan): cam, kapılar, stoplar, plaka, tekerlek.
func _draw_van(r: Rect2) -> void:
	var body := Color("d8483e")
	for wx in [r.position.x + 8.0, r.end.x - 28.0]:
		ci.draw_rect(Rect2(wx, r.end.y - 16, 20, 16), Color("17151d"))
	var b := Rect2(r.position, r.size - Vector2(0, 8))
	Art.rrect(ci, b.grow(2), 10, Art.INK)
	Art.grad_rect(ci, b, 9, body.lightened(0.16), body.darkened(0.2))
	var gl := Rect2(b.position + Vector2(10, 12), Vector2(b.size.x - 20, b.size.y * 0.3))
	Art.rrect(ci, gl.grow(3), 5, Color("2a1c22"))
	Art.grad_rect(ci, gl, 4, Color("9fd0ea"), Color("4c6f92"))
	Art.poly(ci, [gl.position + Vector2(8, gl.size.y), gl.position + Vector2(26, 0), gl.position + Vector2(38, 0), gl.position + Vector2(20, gl.size.y)], Color(1, 1, 1, 0.35))
	var mx := b.get_center().x
	ci.draw_rect(Rect2(mx - 1, b.position.y + 6, 2, b.size.y - 26), Color("7a1f22"))
	ci.draw_rect(Rect2(mx + 6, gl.end.y + 14, 12, 4), Color("ffd9d0"))
	Art.heart(ci, Vector2(b.position.x + b.size.x * 0.27, gl.end.y + 20), 9, Color("ffd1dc"))
	for lx in [b.position.x + 4.0, b.end.x - 14.0]:
		ci.draw_rect(Rect2(lx, gl.end.y + 8, 10, 22), Color("7a1010"))
		ci.draw_rect(Rect2(lx + 2, gl.end.y + 10, 6, 10), Color("ff5a4a"))
		ci.draw_rect(Rect2(lx + 2, gl.end.y + 22, 6, 6), Color("ffb347"))
	ci.draw_rect(Rect2(b.position.x - 2, b.end.y - 14, b.size.x + 4, 10), Color("2c2a34"))
	ci.draw_rect(Rect2(mx - 18, b.end.y - 24, 36, 10), Color("f4f1e6"))
	Art.text(ci, Vector2(mx - 18, b.end.y - 15), "34 ASK", 9, Art.INK, HORIZONTAL_ALIGNMENT_CENTER, 36, true)


const BOARD_SKINS := ["bedframe", "pipe", "scaffold_low", "rack", "stall_low", "slide", "velvet", "bar", "arch", "girder_low"]


## Alçak geçit: asılı reklam panosu. İçeride tavandan zincirle, dışarıda iki direkle durur.
## Gövde statik; ampuller ve dönen çiçek _draw_board_anim'de (yazılarla çakışmazlar).
func _draw_board_body(r: Rect2) -> void:
	var bd: Array = BOARDS.get(theme_id, BOARDS["sokak"])
	var bg := Color(bd[2])
	if stage.indoor:
		for cx in [r.position.x + 40.0, r.end.x - 40.0]:
			var cy := r.position.y
			while cy > r.position.y - 420.0:
				Art.ring(ci, Vector2(cx, cy - 8.0), 6.0, Color("8a8f99"), 3.0)
				cy -= 14.0
	else:
		for px in [r.position.x + 34.0, r.end.x - 46.0]:
			Art.grad_rect(ci, Rect2(px, r.position.y + 20.0, 12, G - r.position.y - 20.0), 2, Color("7d8590"), Color("4a5059"))
		# üstte projektörler
		for i in 3:
			var lp := Vector2(r.position.x + 60.0 + i * (r.size.x - 120.0) * 0.5, r.position.y - 6.0)
			ci.draw_line(lp, lp + Vector2(0, -14), Art.INK, 3.0)
			Art.rrect(ci, Rect2(lp + Vector2(-12, -26), Vector2(24, 14)), 4, Color("3c3f4a"))
			Art.poly(ci, [lp + Vector2(-10, -12), lp + Vector2(10, -12), lp + Vector2(40, 60), lp + Vector2(-40, 60)], Color(1, 0.95, 0.7, 0.10))
	# çerçeve ve afiş
	Art.rrect(ci, Rect2(r.position + Vector2(6, 8), r.size), 10, Color(0, 0, 0, 0.18))
	Art.rrect(ci, r.grow(3), 10, Art.INK)
	Art.rrect(ci, r, 8, Color("eeeae2"))
	var inner := r.grow(-10)
	Art.grad_rect(ci, inner, 6, bg.lightened(0.18), bg.darkened(0.22))
	# afiş resmi: tema simgesi
	var c := Vector2(inner.position.x + inner.size.x * 0.5, inner.position.y + inner.size.y * 0.36)
	Art.circle(ci, c, 54, Color(1, 1, 1, 0.16))
	match theme_id:
		"sokak":
			Art.rrect(ci, Rect2(c + Vector2(-18, -44), Vector2(36, 88)), 12, Color("2b2233"))
			Art.rrect(ci, Rect2(c + Vector2(-18, -6), Vector2(36, 22)), 2, Color.WHITE)
		"pazar":
			Art.circle(ci, c + Vector2(-20, 6), 26, Color("f2a33a"))
			Art.circle(ci, c + Vector2(22, 10), 22, Color("e0453a"))
			ci.draw_line(c + Vector2(22, -12), c + Vector2(28, -26), Color("4f8a3a"), 4.0)
		"magaza":
			Art.poly(ci, [c + Vector2(-34, -30), c + Vector2(-12, -42), c + Vector2(12, -42), c + Vector2(34, -30), c + Vector2(26, 44), c + Vector2(-26, 44)], Color("2c3550"))
			Art.poly(ci, [c + Vector2(-12, -42), c + Vector2(0, -10), c + Vector2(12, -42)], Color.WHITE)
		"kuyumcu":
			Art.ring(ci, c + Vector2(0, 10), 26, Color("e0b44a"), 8)
			Art.sparkle(ci, c + Vector2(0, -24), 14, Color("cfe7f2"))
		"metro":
			Art.circle(ci, c, 40, Color.WHITE)
			Art.text(ci, c + Vector2(-40, 18), "M", 52, bg, HORIZONTAL_ALIGNMENT_CENTER, 80, true)
	Art.text(ci, Vector2(inner.position.x, inner.position.y + inner.size.y * 0.72), bd[0], 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, true, 6, bg.darkened(0.5))
	Art.text(ci, Vector2(inner.position.x, inner.position.y + inner.size.y * 0.72 + 34.0), bd[1], 24, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER, inner.size.x)


func _draw_board_anim(r: Rect2) -> void:
	if not theme_id in ["sokak", "pazar", "magaza", "kuyumcu", "metro"]:
		# afiş resmi (diğer temalar): dönen çiçek
		var inner := r.grow(-10)
		var c := Vector2(inner.position.x + inner.size.x * 0.5, inner.position.y + inner.size.y * 0.36)
		for i in 6:
			var a := i * TAU / 6.0 + tt * 0.3
			Art.ellipse(ci, c + Vector2(cos(a), sin(a)) * 22.0, 14, 14, Color("ffd6e4"))
		Art.circle(ci, c, 14, Color("ffd35a"))
	# alt kenarda sıra ampuller: panonun nerede bittiğini gösterir
	var bx := r.position.x + 16.0
	var bi := 0
	while bx < r.end.x - 8.0:
		var on := int(tt * 4.0 + bi) % 3 != 0
		Art.circle(ci, Vector2(bx, r.end.y - 2.0), 5.0, Art.YELLOW if on else Color("8a6a30"))
		bx += 24.0
		bi += 1


## Tırmanılan eşyalar: dikdörtgeni tam doldurur ki çarpışma ile görüntü uyuşsun.
func _draw_prop(r: Rect2, sk: String) -> void:
	match sk:
		"cop":
			var body := Rect2(r.position + Vector2(5, 12), r.size - Vector2(10, 12))
			_shade(body, Color("4f8a5a"), 6.0)
			var x := body.position.x + 12.0
			while x < body.end.x - 8.0:
				ci.draw_line(Vector2(x, body.position.y + 8), Vector2(x, body.end.y - 8), Color(0, 0, 0, 0.18), 3.0)
				x += 14.0
			Art.rrect(ci, Rect2(r.position, Vector2(r.size.x, 14)), 5, Color("2f6a3a"))
			Art.rrect(ci, Rect2(r.get_center().x - 12, r.position.y - 6, 24, 8), 3, Color("2f6a3a"))
			Art.circle(ci, Vector2(r.get_center().x, r.position.y + r.size.y * 0.55), 11, Color(1, 1, 1, 0.7))
			# kenarından sarkan muz kabuğu
			Art.poly(ci, [r.position + Vector2(8, 4), r.position + Vector2(-6, 18), r.position + Vector2(2, 20)], Color("f2d13a"))
		"elektrik":
			_shade(r, Color("9aa1ab"), 4.0)
			ci.draw_line(Vector2(r.get_center().x, r.position.y + 10), Vector2(r.get_center().x, r.end.y - 10), Color(0, 0, 0, 0.25), 2.0)
			for hx in [r.get_center().x - 10.0, r.get_center().x + 6.0]:
				ci.draw_rect(Rect2(hx, r.position.y + r.size.y * 0.45, 4, 18), Color("5f6b7a"))
			var t0 := Vector2(r.get_center().x, r.position.y + 20)
			Art.poly(ci, [t0 + Vector2(0, -2), t0 + Vector2(16, 26), t0 + Vector2(-16, 26)], Art.YELLOW)
			Art.poly(ci, [t0 + Vector2(2, 6), t0 + Vector2(-5, 16), t0 + Vector2(0, 16), t0 + Vector2(-2, 24), t0 + Vector2(5, 13), t0 + Vector2(0, 13)], Art.INK)
			for k in 3:
				ci.draw_line(Vector2(r.position.x + 8, r.end.y - 14 - k * 6), Vector2(r.position.x + 24, r.end.y - 14 - k * 6), Color(0, 0, 0, 0.2), 2.0)
		"bufe":
			_shade(r, Color("3a6fb0"), 4.0)
			var win := Rect2(r.position.x + 8, r.position.y + 48, r.size.x - 16, minf(90.0, r.size.y * 0.35))
			Art.rrect(ci, win, 3, Color("cfe7f2"))
			for k in int(win.size.x / 18.0):
				Art.rrect(ci, Rect2(win.position.x + 4 + k * 18, win.position.y + 8, 14, 20), 2, [Color("e0453a"), Color("ffd166"), Color("5fae7e"), Color("e86fa4")][k % 4])
				Art.rrect(ci, Rect2(win.position.x + 4 + k * 18, win.position.y + 34, 14, 20), 2, [Color("6c8ed8"), Color("f2a33a"), Color("e0453a")][k % 3])
			var x := r.position.x
			var i := 0
			while x < r.end.x:
				Art.poly(ci, [Vector2(x, r.position.y + 18), Vector2(minf(x + 16, r.end.x), r.position.y + 18), Vector2(minf(x + 16, r.end.x), r.position.y + 36), Vector2(x, r.position.y + 40)],
					Color("e0453a") if i % 2 == 0 else Color.WHITE)
				x += 16.0
				i += 1
			Art.rrect(ci, Rect2(r.position, Vector2(r.size.x, 18)), 4, Color("2b4f80"))
			Art.text(ci, Vector2(r.position.x, r.position.y + 15), "BÜFE", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		"koli":
			# üst üste koliler, her biri biraz kaymış
			var n := maxi(1, int(round(r.size.y / 55.0)))
			var bh := r.size.y / n
			for k in n:
				var off := 4.0 if k % 2 == 0 else -2.0
				var br := Rect2(r.position.x + 4 + off, r.end.y - (k + 1) * bh, r.size.x - 8, bh - 2)
				if k == n - 1:
					br = Rect2(r.position.x + 2 + off, r.position.y, r.size.x - 4, bh - 2)
				_shade(br, Color("c99a62"), 3.0)
				ci.draw_rect(Rect2(br.get_center().x - 6, br.position.y, 12, br.size.y), Color("e0c08a"))
				Art.rrect(ci, Rect2(br.position.x + 8, br.end.y - 16, 18, 10), 2, Color(1, 1, 1, 0.5))
		"komodin":
			_shade(r, Color("a0694a"), 4.0)
			var n := maxi(2, int(r.size.y / 44.0))
			var dh := (r.size.y - 16.0) / n
			for k in n:
				var dr := Rect2(r.position.x + 8, r.position.y + 10 + k * dh, r.size.x - 16, dh - 6)
				Art.rrect(ci, dr, 3, Color("b97c56"))
				Art.circle(ci, dr.get_center(), 4, Color("e0b44a"))
			# üstünde küçük saksı
			Art.rrect(ci, Rect2(r.end.x - 28, r.position.y - 16, 16, 16), 3, Color("c8693f"))
			Art.circle(ci, Vector2(r.end.x - 20, r.position.y - 22), 8, Color("5fae7e"))
		"kitaplik":
			_shade(r, Color("8a5a3b"), 3.0)
			var y := r.position.y + 10.0
			var row := 0
			while y < r.end.y - 30.0:
				var bx := r.position.x + 10.0
				var bi := row * 3
				while bx < r.end.x - 16.0:
					var bw := 8.0 + float((bi * 7) % 6)
					var bh := 26.0 + float((bi * 5) % 10)
					Art.rrect(ci, Rect2(bx, y + 38.0 - bh, bw, bh), 2, [Color("e0453a"), Color("6c8ed8"), Color("ffd166"), Color("5fae7e"), Color("e86fa4")][bi % 5])
					bx += bw + 2.0
					bi += 1
				ci.draw_rect(Rect2(r.position.x + 6, y + 38.0, r.size.x - 12, 6), Color("6b4430"))
				y += 48.0
				row += 1
		"raf":
			# metal raf: dikmeler ve ürün dolu katlar
			ci.draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), Color("8a8f99"))
			ci.draw_rect(Rect2(r.end.x - 6, r.position.y, 6, r.size.y), Color("8a8f99"))
			var y := r.position.y
			var row := 0
			while y < r.end.y - 10.0:
				Art.rrect(ci, Rect2(r.position.x - 2, y, r.size.x + 4, 8), 2, Color("b7bcc6"))
				if y + 50.0 < r.end.y:
					var px := r.position.x + 10.0
					var pi := row
					while px < r.end.x - 20.0:
						var col: Color = [Color("e0453a"), Color("6c8ed8"), Color("ffd166"), Color("5fae7e"), Color("e86fa4")][pi % 5]
						if theme_id == "cicekci":
							Art.rrect(ci, Rect2(px, y + 30, 18, 18), 3, Color("c8693f"))
							Art.circle(ci, Vector2(px + 9, y + 24), 9, col)
						else:
							Art.rrect(ci, Rect2(px, y + 16, 18, 32), 3, col)
						px += 24.0
						pi += 1
				y += 54.0
				row += 1
			ci.draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), Color("8a8f99"))
		"otomat":
			_shade(r, Color("c0392b"), 6.0)
			var gl := Rect2(r.position.x + 8, r.position.y + 14, r.size.x * 0.62, r.size.y - 50)
			Art.rrect(ci, gl, 3, Color(0.8, 0.92, 1.0, 0.85))
			var y := gl.position.y + 8.0
			var k := 0
			while y < gl.end.y - 22.0:
				for j in int(gl.size.x / 16.0):
					Art.rrect(ci, Rect2(gl.position.x + 4 + j * 16, y, 12, 20), 3, [Color("ffd166"), Color("5fae7e"), Color("e86fa4"), Color("6c8ed8")][(j + k) % 4])
				y += 30.0
				k += 1
			Art.rrect(ci, Rect2(gl.end.x + 6, r.position.y + 30, r.end.x - gl.end.x - 14, 22), 3, Color("2b2233"))
			ci.draw_rect(Rect2(gl.end.x + 10, r.position.y + 64, 6, 18), Color("e0b44a"))
			Art.rrect(ci, Rect2(r.position.x + 10, r.end.y - 30, r.size.x * 0.6, 18), 3, Color("2b2233"))


## Direk: sadece ince gövde katı.
func _draw_pole(r: Rect2, k: String) -> void:
	var col: Color = {"trafik": Color("4a5059"), "fener": Color("2f5a45"), "lambader": Color("c9a24a"), "tabela": Color("7d8590")}.get(k, Color("4a5059"))
	Art.rrect(ci, r.grow(2), 4, Art.INK)
	Art.grad_rect(ci, r, 3, col.lightened(0.2), col.darkened(0.15))
	if k == "lambader":
		Art.ellipse(ci, Vector2(r.get_center().x, r.end.y - 4), 26, 7, col.darkened(0.2))
	else:
		Art.rrect(ci, Rect2(r.position.x - 6, r.end.y - 18, r.size.x + 12, 18), 3, col.darkened(0.2))
	if k == "trafik":
		# yaya butonu
		Art.rrect(ci, Rect2(r.end.x - 2, r.end.y - 110, 14, 22), 3, Color("ffd166"))


## Direğin tepesi: üstüne basılan başlık.
func _draw_head(r: Rect2, k: String) -> void:
	match k:
		"trafik":
			Art.rrect(ci, r.grow(2), 10, Art.INK)
			Art.grad_rect(ci, r, 9, Color("3c3f4a"), Color("23252d"))
			var lit := int(tt / 2.0) % 3
			var cols := [Color("e0453a"), Color("ffd166"), Color("3fae5f")]
			for i in 3:
				var c := Vector2(r.get_center().x, r.position.y + 15 + i * (r.size.y - 30) * 0.5)
				var on := i == lit
				if on:
					Art.circle(ci, c, 16, Color(cols[i], 0.25))
				Art.circle(ci, c, 9, cols[i] if on else Color(cols[i]).darkened(0.65))
				ci.draw_arc(c + Vector2(0, -2), 12, PI * 1.1, PI * 1.9, 8, Color("1a1c22"), 4.0)
		"fener":
			Art.rrect(ci, r.grow(2), 6, Art.INK)
			Art.grad_rect(ci, Rect2(r.position, Vector2(r.size.x, 14)), 4, Color("3f7a5e"), Color("2f5a45"))
			var gl := Rect2(r.position.x + 6, r.position.y + 14, r.size.x - 12, r.size.y - 24)
			Art.circle(ci, gl.get_center(), 34, Color(1, 0.9, 0.5, 0.18 + 0.05 * sin(tt * 3.0)))
			Art.rrect(ci, gl, 3, Color("ffe8a0"))
			ci.draw_line(Vector2(gl.get_center().x, gl.position.y), Vector2(gl.get_center().x, gl.end.y), Color("2f5a45"), 3.0)
			ci.draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color("2f5a45"))
		"lambader":
			# abajur: üstü düz, basılabilir
			Art.circle(ci, Vector2(r.get_center().x, r.end.y), 30, Color(1, 0.9, 0.6, 0.15))
			Art.poly(ci, [r.position + Vector2(4, -2), Vector2(r.end.x - 4, r.position.y - 2), r.end + Vector2(6, 2), Vector2(r.position.x - 6, r.end.y + 2)], Art.INK)
			Art.poly(ci, [r.position + Vector2(6, 0), Vector2(r.end.x - 6, r.position.y), r.end + Vector2(4, 0), Vector2(r.position.x - 4, r.end.y)], Color("f2d6a2"))
			for i in 3:
				ci.draw_line(Vector2(r.position.x + 2, r.position.y + 20 + i * 20), Vector2(r.end.x - 2, r.position.y + 20 + i * 20), Color(0, 0, 0, 0.08), 3.0)
		"tabela":
			Art.rrect(ci, r.grow(2), 8, Art.INK)
			Art.grad_rect(ci, r, 7, Color("3f7fd0"), Color("2f5fae"))
			Art.circle(ci, r.get_center(), minf(r.size.x, r.size.y) * 0.36, Color.WHITE)
			Art.text(ci, Vector2(r.position.x, r.get_center().y + 12), "M", 30, Color("2f5fae"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)


func _draw_plat(r: Rect2, sk: String, moving: bool) -> void:
	if _nine(sk, Rect2(r.position, Vector2(r.size.x, 14)), 3):
		if not moving:
			for bx in [r.position.x + 16, r.end.x - 22]:
				ci.draw_rect(Rect2(bx, r.position.y + 14, 6, 14), Art.INK)
				ci.draw_rect(Rect2(bx + 2, r.position.y + 14, 2, 12), Color("7a5232"))
		sk = "_done"
	match sk:
		"_done":
			pass
		"lily":
			Art.ellipse(ci, r.get_center() + Vector2(0, 4), r.size.x * 0.55, 12, Color("4f9a4a"))
			Art.ellipse(ci, r.get_center() + Vector2(0, 0), r.size.x * 0.5, 9, Color("6fbf5a"))
			Art.circle(ci, r.get_center() + Vector2(14, -6), 6, Color("f38bb3"))
		"boat":
			Art.poly(ci, [r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - 16, r.position.y + 24), Vector2(r.position.x + 16, r.position.y + 24)], Color("8a5a3b"))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color("c48c5c"))
		"stair":
			_shade(r, Color("b8ae90"), 2.0)
		"glass":
			Art.rrect(ci, r, 4, Color(0.75, 0.9, 1.0, 0.6))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color("e0b44a"))
		"stall":
			_shade(r, Color("9b6b43"), 3.0)
			for i in int(r.size.x / 22.0):
				Art.circle(ci, Vector2(r.position.x + 11 + i * 22, r.position.y - 6), 8, [Color("e0453a"), Color("f2a33a"), Color("3fae5f")][i % 3])
		"scaffold":
			_shade(r, Color("e0b44a"), 2.0)
			ci.draw_line(Vector2(r.position.x + 10, r.end.y), Vector2(r.position.x + 10, G), Color(0.5, 0.5, 0.55, 0.6), 4.0)
			ci.draw_line(Vector2(r.end.x - 10, r.end.y), Vector2(r.end.x - 10, G), Color(0.5, 0.5, 0.55, 0.6), 4.0)
		"metal":
			_shade(r, Color("8a8f99"), 3.0)
		_:
			_shade(r, Color("9b6b43"), 4.0)
			if not moving:
				ci.draw_line(Vector2(r.position.x + 14, r.end.y), Vector2(r.position.x + 24, r.end.y + 20), Color("7a5232"), 4.0)
				ci.draw_line(Vector2(r.end.x - 14, r.end.y), Vector2(r.end.x - 24, r.end.y + 20), Color("7a5232"), 4.0)
	if moving:
		for i in 3:
			Art.circle(ci, Vector2(r.position.x + 20 + i * (r.size.x - 40) * 0.5, r.end.y + 4), 3, Art.YELLOW)


func _draw_bounce(r: Rect2, sk: String, squish: float) -> void:
	var sq := r
	sq.position.y += squish * 12.0
	sq.size.y -= squish * 12.0
	if sk == "bed" and _nine("bed", sq, 4):
		var pw := 34.0
		_nine("pillow", Rect2(sq.position + Vector2(6, -8), Vector2(pw, 14)), 3)
		sk = "_done"
	match sk:
		"_done":
			pass
		"bed":
			_shade(Rect2(sq.position + Vector2(0, 12), sq.size - Vector2(0, 12)), Color("8a5a3b"))
			Art.rrect(ci, Rect2(sq.position.x - 4, sq.position.y, sq.size.x + 8, 20), 10, Color("e8e0f0"))
			Art.rrect(ci, Rect2(sq.position.x + 6, sq.position.y - 10, 40, 16), 8, Color.WHITE)
		"awning":
			ci.draw_line(Vector2(sq.position.x + 6, sq.end.y), Vector2(sq.position.x + 6, G), Color("6b6b6b"), 3.0)
			ci.draw_line(Vector2(sq.end.x - 6, sq.end.y), Vector2(sq.end.x - 6, G), Color("6b6b6b"), 3.0)
			var x := sq.position.x
			var i := 0
			while x < sq.end.x:
				Art.poly(ci, [Vector2(x, sq.position.y), Vector2(minf(x + 18, sq.end.x), sq.position.y), Vector2(minf(x + 18, sq.end.x), sq.position.y + 18), Vector2(x, sq.position.y + 22)],
					Color("e0453a") if i % 2 == 0 else Color.WHITE)
				x += 18.0
				i += 1
		"tramp":
			ci.draw_line(Vector2(sq.position.x + 8, sq.position.y + 6), Vector2(sq.position.x + 2, G), Art.INK, 4.0)
			ci.draw_line(Vector2(sq.end.x - 8, sq.position.y + 6), Vector2(sq.end.x - 2, G), Art.INK, 4.0)
			Art.rrect(ci, Rect2(sq.position.x, sq.position.y, sq.size.x, 10), 5, Color("3fb8a0"))
		_:
			Art.rrect(ci, sq.grow(2), 14, Art.INK)
			Art.grad_rect(ci, sq, 12, Color("ff9ec4"), Color("e86fa4"))
			Art.circle(ci, sq.get_center(), 4, Color("c7477f"))
	# ok işareti: zıplatır
	var a := 0.5 + 0.5 * sin(tt * 5.0)
	var c := Vector2(r.get_center().x, r.position.y - 26 - a * 6.0)
	Art.poly(ci, [c + Vector2(-10, 6), c + Vector2(10, 6), c + Vector2(0, -8)], Color(Art.YELLOW, 0.5 + 0.4 * a))


func _draw_pit(x0: float, x1: float) -> void:
	var t := _pit_tex(x0, x1)
	var u := PxPerson.U
	ci.draw_texture_rect(t, Rect2(Vector2(x0, G - 4.0), Vector2(t.get_width(), t.get_height()) * u), false)
	if theme_id in WATER:
		return  # dalgalar _draw_waves (dinamik katman)
	# kenarlarda uyarı konileri
	for cx in [x0 - 16.0, x1 + 16.0]:
		var ct := Px.tex("icons", "cone", Px.ICON_PAL)
		ci.draw_texture_rect(ct, Rect2(Vector2(cx - ct.get_width() * u * 0.5, G - ct.get_height() * u + 2.0), Vector2(ct.get_width(), ct.get_height()) * u), false)


## Su çukurunda kayan dalga parıltıları (her karede).
func _draw_waves(x0: float, x1: float) -> void:
	var u := PxPerson.U
	# dalga parıltıları: piksel ızgarasında kayan kısa çizgiler
	var wy := G - 4.0 + WATER_Y * u
	var i := 0
	var wx := x0 + 14.0
	while wx < x1 - 30.0:
		var k := fmod(tt * 0.6 + i * 0.37, 1.0)
		var ox := roundf((sin(tt * 1.4 + i) * 6.0) / u) * u
		var row := float(2 + (i % 3) * 4) * u
		var ln := roundf((10.0 + 8.0 * sin(k * PI)) / u) * u
		ci.draw_rect(Rect2(roundf((wx + ox) / u) * u, wy + row, ln, u), Color(1, 1, 1, 0.55 * sin(k * PI)))
		wx += 46.0
		i += 1


## Çukur kesiti: kırık kenar, katmanlı toprak (içeride beton), taşlar, kökler, derine doğru basamaklı karanlık.
## Bir kez üretilir, saklanır.
static var _pits := {}
const WATER := ["kopru", "park"]
## Su yüzeyinin doku içindeki satırı (kenardan aşağı)
const WATER_Y := 7


func _pit_tex(x0: float, x1: float) -> Texture2D:
	var indoor := theme_id in Stage.INDOOR
	var key := "%s:%d:%d" % [theme_id, int(x0), int(x1)]
	if _pits.has(key):
		return _pits[key]
	var w := int(roundf((x1 - x0) / PxPerson.U))
	var h := 84
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var ink := Color("1a1320")
	var dark := Color("0b080e")
	var top := Color("7a5638") if not indoor else Color("7a7680")
	var lip := {"pazar": Color("9a8f80"), "sokak": Color("8a8a92"), "son": Color("6e6680"), "yatak": Color("b07a52"),
		"apartman": Color("b8ae90"), "metro": Color("8a8f99")}.get(theme_id, Color("8f8577")) as Color
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# kenar profili: her sütunda kırık kenar kalınlığı
	var lipd := PackedInt32Array()
	var ld := 3
	for x in w:
		ld = clampi(ld + r.randi_range(-1, 1), 2, 5)
		lipd.append(ld)
	var jag := 0
	for x in w:
		# bant kenarları yavaşça dalgalanır (sütun sütun gürültü yerine)
		if x % 3 == 0:
			jag = clampi(jag + r.randi_range(-1, 1), -2, 2)
		for y in h:
			var c: Color
			var ly := lipd[x]
			if y < ly:
				c = lip.lightened(0.12) if y == 0 else lip
			elif y == ly:
				c = ink
			else:
				# derinlik bantları: sütuna göre biraz kayık, 6 basamak
				var d := clampf(float(y - ly + jag) / float(h - 24), 0.0, 1.0)
				var band := floorf(pow(d, 0.75) * 6.0) / 6.0
				c = top.lerp(dark, band)
				if not indoor and (y + x / 9) % 11 == 0 and band < 0.6:
					c = c.darkened(0.12)
				if indoor and band < 0.6 and (y - ly) % 14 == 0:
					c = c.darkened(0.2)
				# yan duvarlar: sol aydınlık, sağ gölgede
				if x < 5:
					c = c.lightened(0.14 * (1.0 - band))
				elif x >= w - 5:
					c = c.darkened(0.25)
			img.set_pixel(x, y, c)
	# taşlar (dışarıda) / borular (içeride)
	if indoor:
		var py := 22 + r.randi_range(0, 6)
		for x in range(2, w - 2):
			for k in 4:
				var pc := Color("5f6b7a")
				if k == 0:
					pc = pc.lightened(0.3)
				elif k == 3:
					pc = pc.darkened(0.35)
				img.set_pixel(x, py + k, pc)
			if x % 24 == 4:
				for k in 6:
					img.set_pixel(x, py - 1 + k, Color("8a96a6"))
	else:
		for i in maxi(2, w / 14):
			var sx := r.randi_range(3, w - 6)
			var sy := r.randi_range(8, 34)
			var sw := r.randi_range(3, 6)
			var sh := r.randi_range(2, 4)
			var sc := Color("8a8578").lerp(dark, float(sy) / 70.0)
			for yy in range(-1, sh + 1):
				for xx in range(-1, sw + 1):
					var edge := yy < 0 or yy >= sh or xx < 0 or xx >= sw
					if edge and (yy < 0 or yy >= sh) and (xx < 0 or xx >= sw):
						continue
					var cc := ink if edge else (sc.lightened(0.2) if yy == 0 and xx < 2 else sc)
					if sx + xx >= 0 and sx + xx < w and sy + yy < h:
						img.set_pixel(sx + xx, sy + yy, cc)
		# kökler
		for i in maxi(1, w / 30):
			var rx := r.randi_range(4, w - 5)
			var ry := lipd[rx] + 1
			for k in r.randi_range(6, 14):
				if rx >= 0 and rx < w:
					img.set_pixel(rx, ry, Color("4a3020"))
				ry += 1
				rx += r.randi_range(-1, 1)
	if theme_id in WATER:
		_water(img, w, h, r)
	var t := ImageTexture.create_from_image(img)
	_pits[key] = t
	return t


## Su çukuru: kıyı kenarı (parkta çimen, köprüde taş rıhtım), yüzey köpüğü, derine doğru koyulaşan su.
func _water(img: Image, w: int, h: int, r: RandomNumberGenerator) -> void:
	var ink := Color("1a1320")
	var park := theme_id == "park"
	var bank := Color("6fae4f") if park else Color("9a958c")
	var shallow := Color("5ab4e0")
	var deep := Color("12385e")
	for x in w:
		for y in h:
			var c: Color
			if y < WATER_Y:
				# kıyıdan suya inen eğim: yanlarda toprak/taş duvar, ortada boşluk (arka kıyı)
				c = (Color("4f8a3a") if park else Color("7a756c")) if y > 1 else bank
				if y == WATER_Y - 1:
					c = ink
			elif y == WATER_Y:
				c = Color("e8f6ff") if (x + r.randi_range(0, 1)) % 5 != 0 else shallow.lightened(0.3)
			else:
				var d := clampf(float(y - WATER_Y) / float(h - WATER_Y - 8), 0.0, 1.0)
				var band := floorf(pow(d, 0.8) * 5.0) / 5.0
				c = shallow.lerp(deep, band)
				# titreşimli bant kenarı
				if (x + y) % 2 == 0 and fmod(pow(d, 0.8) * 5.0, 1.0) > 0.85:
					c = shallow.lerp(deep, minf(1.0, band + 0.2))
			# yan kıyılar
			if x < 4 or x >= w - 4:
				var side := x if x < 4 else w - 1 - x
				c = (bank.darkened(0.15) if side > 0 else ink) if y < h else c
				if side == 3 and y >= WATER_Y:
					c = Color(c, 1.0).darkened(0.1)
			img.set_pixel(x, y, c)
	# köpük ve parıltı noktaları
	for i in w / 6:
		var sx := r.randi_range(5, w - 6)
		var sy := r.randi_range(WATER_Y + 3, WATER_Y + 26)
		img.set_pixel(sx, sy, shallow.lightened(0.45))
	if park:
		# kıyıda nilüfer ve saz
		for i in maxi(1, w / 40):
			var lx := r.randi_range(8, w - 14)
			for xx in 5:
				img.set_pixel(lx + xx, WATER_Y + 1, Color("4f9a4a"))
			img.set_pixel(lx + 2, WATER_Y, Color("f38bb3"))


func _draw_clover(p: Vector2) -> void:
	Art.circle(ci, p, 26, Color(0.6, 1.0, 0.6, 0.18 + 0.08 * sin(tt * 4.0)))
	ci.draw_line(p + Vector2(0, 4), p + Vector2(4, 22), Color("2f6a2a"), 3.0)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var lp := p + Vector2(cos(a), sin(a)) * 8.0
		Art.circle(ci, lp + Vector2(cos(a + 0.5), sin(a + 0.5)) * 3.0, 6.5, Color("3fae5f"))
		Art.circle(ci, lp + Vector2(cos(a - 0.5), sin(a - 0.5)) * 3.0, 6.5, Color("3fae5f"))
	Art.circle(ci, p, 3, Color("9fe0a8"))
	Art.sparkle(ci, p + Vector2(10, -12), 4.0 + 2.0 * sin(tt * 6.0), Color(1, 1, 1, 0.9))


## Uğur böceği: 2 birimlik piksellerle, arada bir kanat açar.
func _draw_bug(p: Vector2) -> void:
	p = (p / 2.0).round() * 2.0
	var open := fmod(tt + p.x * 0.01, 2.4) < 0.5 and int(tt * 24.0) % 2 == 0
	if open:
		ci.draw_rect(Rect2(p + Vector2(-14, -10), Vector2(10, 6)), Color(1, 1, 1, 0.6))
		ci.draw_rect(Rect2(p + Vector2(4, -10), Vector2(10, 6)), Color(1, 1, 1, 0.6))
	ci.draw_rect(Rect2(p + Vector2(-8, -4), Vector2(16, 8)), Art.INK)
	ci.draw_rect(Rect2(p + Vector2(-6, -6), Vector2(12, 12)), Art.INK)
	ci.draw_rect(Rect2(p + Vector2(-6, -4), Vector2(12, 8)), Color("e8323c"))
	ci.draw_rect(Rect2(p + Vector2(-4, -4), Vector2(4, 2)), Color("ff8a7a"))
	ci.draw_rect(Rect2(p + Vector2(4, -4), Vector2(4, 8)), Art.INK)
	for d in [Vector2(-4, 0), Vector2(0, -2), Vector2(0, 2)]:
		ci.draw_rect(Rect2(p + d, Vector2(2, 2)), Art.INK)


func _draw_daisy(p: Vector2) -> void:
	Art.circle(ci, p, 22, Color(1, 1, 1, 0.15 + 0.08 * sin(tt * 4.0)))
	ci.draw_line(p + Vector2(0, 6), p + Vector2(-2, 24), Color("4f8a3a"), 3.0)
	for i in 8:
		var a := i * TAU / 8.0 + tt * 0.5
		Art.ellipse(ci, p + Vector2(cos(a), sin(a)) * 8.0, 6, 6, Color.WHITE)
	Art.circle(ci, p, 5.5, Color("ffd35a"))
