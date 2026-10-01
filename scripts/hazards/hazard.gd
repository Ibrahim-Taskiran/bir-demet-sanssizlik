class_name Hazard
extends Node2D
## Tüm tehlikelerin temeli. Yerel koordinatlarda y=0 zemindir, negatif y yukarıdır.

var stage: Stage
var player: Player
var kind := ""
var seg_w := 400.0
var t := 0.0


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
