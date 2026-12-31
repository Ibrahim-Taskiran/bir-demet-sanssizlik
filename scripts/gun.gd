class_name Gun
extends RefCounted
## Günün saati -> ışık paleti. Oyun saati (Game.clock, dakika) ilerledikçe gökyüzü, güneş,
## ortam ışığı ve lambalar birlikte değişir: sabah serin, öğlen net, gün batımı kızıl, sonrası gece.

## Anahtar kareler: [dakika, gök üst, gök orta, gök alt, güneş, ortam ışığı, gölge tonu, ışın, lamba, gece]
const KEYS := [
	[450.0, "7088cf", "f3b9ab", "ffe3b4", "ffd9a0", "e3d0de", "2a2350", 0.55, 0.15, 0.0],
	[540.0, "5fa8e6", "a9d8f2", "f1f8f4", "fff4c8", "f6f1ee", "10203a", 0.30, 0.0, 0.0],
	[720.0, "4aa0ea", "92d0f5", "dff3ff", "fffbe0", "fffdf8", "0a1830", 0.16, 0.0, 0.0],
	[900.0, "4f9fe0", "a8d6ee", "f6eedb", "fff0c0", "fdf2e4", "1a1c38", 0.32, 0.0, 0.0],
	[1020.0, "5c86cf", "f0c79a", "ffd98f", "ffd27a", "f4d8bb", "2d1c44", 0.70, 0.3, 0.0],
	[1095.0, "5a4f9e", "f08a6c", "ffbf6b", "ffab52", "dfae9f", "36164a", 1.0, 0.75, 0.05],
	[1140.0, "43357f", "e2596a", "ff8a54", "ff7d42", "bd889e", "2c1250", 0.9, 1.0, 0.3],
	[1185.0, "221f57", "7a3f83", "d9697a", "ff5c50", "8d78a8", "1a1048", 0.3, 1.0, 0.7],
	[1260.0, "0d1033", "1c2458", "3b3f7a", "cfd8ff", "6c6fae", "0c0c3a", 0.0, 1.0, 1.0],
]
const NAMES := ["dk", "top", "mid", "bot", "sun", "amb", "shadow", "ray", "lamp", "night"]
## Hikâyesi gün batımında geçen bölümler: saat erken de olsa en az bu kadar geç görünür.
const FLOOR := {"kopru": 1030.0, "son": 1112.0}
## İç mekânların kendi ortam ışığı; pencereden giren günışığı bununla karışır.
const INDOOR := {"yatak": "aaa2c8", "apartman": "9d8ba0", "magaza": "a893ac", "kuyumcu": "a598c6", "metro": "8e98ab", "cicekci": "9fb8ac"}
const DAYLIGHT := {"yatak": 0.4, "apartman": 0.1, "magaza": 0.1, "kuyumcu": 0.0, "metro": 0.0, "cicekci": 0.3}


static func minute(theme: String) -> float:
	if Game.debug_clock >= 0.0:
		return Game.debug_clock
	return maxf(Game.clock, float(FLOOR.get(theme, 0.0)))


static func palette(theme: String) -> Dictionary:
	var p := at(minute(theme))
	if INDOOR.has(theme):
		p["amb"] = Color(str(INDOOR[theme])).lerp(p["amb"], float(DAYLIGHT[theme]))
		p["ray"] = 0.0
		p["lamp"] = 1.0
	return p


static func at(m: float) -> Dictionary:
	var i := 0
	while i < KEYS.size() - 2 and m > float(KEYS[i + 1][0]):
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var k := clampf((m - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var out := {}
	for j in range(1, NAMES.size()):
		if a[j] is String:
			out[NAMES[j]] = Color(a[j]).lerp(Color(b[j]), k)
		else:
			out[NAMES[j]] = lerpf(a[j], b[j], k)
	return out


## Güneşin ekrandaki yeri (1280x720): sabah solda, öğlen tepede, gün batımında sağda ufka iner.
static func sun_pos(theme: String) -> Vector2:
	var k := clampf((minute(theme) - 420.0) / (1165.0 - 420.0), 0.0, 1.0)
	var low := 250.0 if theme in ["sokak", "pazar", "son"] else 330.0
	return Vector2(lerpf(150.0, 1130.0, k), low - sin(k * PI) * (low - 86.0))
