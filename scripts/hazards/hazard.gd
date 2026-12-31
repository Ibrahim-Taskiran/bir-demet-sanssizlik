class_name Hazard
extends Node2D
## Tüm tehlikelerin temeli. Yerel koordinatlarda y=0 zemindir, negatif y yukarıdır.

var stage: Stage
var player: Player
var kind := ""
var seg_w := 400.0
var t := 0.0
## Kıl payı takibi: nesne -> 1 yakınından geçiyor, 2 sayıldı ya da çarptı
var _graze := {}


func configure(k: String) -> void:
	kind = k


func setup() -> void:
	pass


## Oyuncunun bu tehlikeye göre yatay konumu.
func px() -> float:
	return player.position.x - position.x


## Oyuncunun çarpışma kutusu, yerel koordinatlarda.
func prect() -> Rect2:
	var r: Rect2 = player.hitbox()
	r.position -= position
	return r


## Yerel x bir çukurun (ya da suyun) üstünde mi? Kenarlardan biraz içeride sayılır.
func over_pit(x: float, margin: float = 10.0) -> bool:
	var wx := position.x + x
	for pt in stage.geo.pits:
		if wx > float(pt["x0"]) + margin and wx < float(pt["x1"]) - margin:
			return true
	return false


## Çukura düşen canlı: suya düşerse sıçrar, yoksa toz kalkar; bir kez çağrılır.
func pit_fall_fx(x: float, line: String) -> void:
	var wp := position + Vector2(x, -20.0)
	if stage.theme_id in ["kopru", "park"]:
		stage.burst(wp, "splat", 14, Color("8fd0f0"))
		Sfx.play("splash")
	else:
		stage.burst(wp, "dust", 10)
		Sfx.play("whistle", -6.0, 1.6)
	say(line, Vector2(x, -110.0), 1.0)


## Oyuncu bu tehlikenin bulunduğu zeminde mi duruyor?
func on_floor() -> bool:
	return player.on_ground and absf(player.position.y - position.y) < 4.0


## Yerel dikdörtgen bir katı bloğa (eşya, duvar, asılı pano) çarpıyor mu?
## Koşan canlılar bununla kat farkında geri döner; boyu pano altına sığmayan geçemez.
func blocked(r: Rect2) -> bool:
	var wr := Rect2(r.position + position, r.size)
	for b in stage.geo.blocks:
		if b["type"] == "solid" and wr.intersects(b["r"]):
			return true
	return false


## Kafaya basma: düşen oyuncu, yerel dikdörtgenin üst kenarına yakınsa sekip kurtulur.
func stomp_check(r: Rect2) -> bool:
	if player.vel.y < 60.0 or not player.alive:
		return false
	var pr := prect()
	if pr.end.y > r.position.y + 22.0 or pr.end.y < r.position.y - 10.0:
		return false
	if pr.end.x < r.position.x or pr.position.x > r.end.x:
		return false
	player.stomp()
	return true


## Kıl payı: ölümcül kutu oyuncuyu sıyırıp uzaklaştıysa şans kazandırır; her nesne bir kez sayılır.
func graze(r: Rect2, key: Variant = 0) -> void:
	var s: int = _graze.get(key, 0)
	if s == 2 or not player.alive:
		return
	var pr := prect()
	if pr.intersects(r) or player.invuln > 0.0:
		_graze[key] = 2
	elif pr.grow(26.0).intersects(r):
		_graze[key] = 1
	elif s == 1:
		_graze[key] = 2
		stage.near_miss()


func hit(id: String, style: String = "squash", data: Dictionary = {}) -> bool:
	return stage.hit_player(id, style, data)


func say(text: String, local_pos: Vector2, dur: float = 1.6) -> void:
	stage.say(position + local_pos, text, dur)


func warn(side: int) -> void:
	stage.hud.warn(side)
	stage.tip("warn")


func tip(id: String) -> void:
	stage.tip(id)


func shadow(x: float, w: float, k: float) -> void:
	Art.ellipse(self, Vector2(x, 3), w * (0.3 + 0.7 * k), 7.0 + 3.0 * k, Color(0, 0, 0, 0.12 + 0.3 * k))


func on_fall() -> void:
	pass
