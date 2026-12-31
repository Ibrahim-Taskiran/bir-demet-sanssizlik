class_name Px
extends RefCounted
## Metin olarak saklanan piksel sanat parçaları (assets/px/*.txt): "= ad px py" başlığı ve satırlar.
## Harfler palet anahtarıdır; aynı parça farklı paletlerle boyanabilir.

static var _files := {}
## file -> part -> {palet: doku}. Palet sözlüğü doğrudan anahtar: hash + eşitlik (çakışma güvenli),
## eskiden her çağrıda tüm paletten string anahtar kuruluyordu. Dokular burada statik tutulur;
## _draw içinde yerel değişkende kalan doku serbest kalırsa beyaz çizilir.
static var _cache := {}
## Simge dokuları (ICON_PAL sabit): part -> doku.
static var _icons := {}

## Sabit renkli simgeler için ortak palet (icons.txt).
const ICON_PAL := {
	"o": Color("1a1320"), "w": Color("ffffff"), "W": Color("f5f0e6"), "g": Color("b8b0c0"), "G": Color("7a7084"),
	"R": Color("e2445c"), "r": Color("a82a44"), "p": Color("ff8fa0"), "Y": Color("ffd166"), "y": Color("e09a3a"),
	"O": Color("ff9a5a"), "N": Color("5fae4f"), "n": Color("3a7a3a"), "M": Color("9be08a"), "B": Color("6c8ed8"),
	"b": Color("3d5aa0"), "K": Color("2b2233"), "e": Color("4a4054"),
	"V": Color("9b6ad6"), "v": Color("6a43a0"), "T": Color("a0694a"), "t": Color("6b4430"), "S": Color("e0b070"), "s": Color("a8743a"),
	"C": Color("3fb8a0"), "c": Color("25806e"), "L": Color("8fd0f5"),
}


static func parts(file: String) -> Dictionary:
	if not _files.has(file):
		var d := {}
		var cur := ""
		for line in FileAccess.get_file_as_string("res://assets/px/%s.txt" % file).split("\n"):
			if line.begins_with("#") or line.strip_edges() == "":
				continue
			if line.begins_with("="):
				var a := line.substr(1).split(" ", false)
				cur = a[0]
				d[cur] = {"pivot": Vector2(int(a[1]), int(a[2])), "rows": PackedStringArray()}
			elif cur != "":
				d[cur]["rows"].append(line)
		_files[file] = d
	return _files[file]


static func has(file: String, part: String) -> bool:
	return parts(file).has(part)


static func pivot(file: String, part: String) -> Vector2:
	return parts(file)[part]["pivot"]


static func image(file: String, part: String, pal: Dictionary) -> Image:
	var rows: PackedStringArray = parts(file)[part]["rows"]
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			if pal.has(r[x]):
				img.set_pixel(x, y, pal[r[x]])
	return img


static func tex(file: String, part: String, pal: Dictionary) -> Texture2D:
	var fc = _cache.get(file)
	if fc == null:
		fc = {}
		_cache[file] = fc
	var pc = fc.get(part)
	if pc == null:
		pc = {}
		fc[part] = pc
	var hit = pc.get(pal)
	if hit != null:
		return hit
	var t := ImageTexture.create_from_image(image(file, part, pal))
	# kopya: çağıran paleti sonradan değiştirirse anahtar bozulmasın
	pc[pal.duplicate()] = t
	return t


## Simgeyi ortası c'ye gelecek şekilde, her pikseli s birim çizer.
static func icon(ci: CanvasItem, part: String, c: Vector2, s: float = 3.0, mod: Color = Color.WHITE) -> void:
	var t: Texture2D = _icons.get(part)
	if t == null:
		if not has("icons", part):
			return
		t = tex("icons", part, ICON_PAL)
		_icons[part] = t
	var sz := Vector2(t.get_width(), t.get_height()) * s
	ci.draw_texture_rect(t, Rect2((c - sz * 0.5).round(), sz), false, mod)
