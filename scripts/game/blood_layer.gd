class_name BloodLayer
extends Node2D
## Следы боя на полу: брызги крови/кислоты на месте гибели врагов (без коллизий). Копятся до конца раунда,
## число ограничено; старые бледнеют. Рисуется отдельным узлом, чтобы не перерисовывать пол.

const CAP := 70
var splats: Array = []     # {pos, blobs:[[off, rx, ry, a]], col, t}


func _ready() -> void:
	z_index = -6


## Декаль из партии 6 (кровь/кислота/копоть/воронка): плоский спрайт на полу, без урона и коллизий.
## kind: "blood" | "acid" | "scorch" | "crater"; scale — множитель к world_scale из метаданных.
func decal(kind: String, pos: Vector2, scale_k: float, alpha: float = 1.0) -> void:
	var count: int = {"blood": 6, "acid": 3, "scorch": 3, "crater": 2}.get(kind, 0)
	if count == 0 or Settings.low_quality() and splats.size() > 30:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 13.0 + pos.y * 29.0) + splats.size() * 7
	var id := "decal.%s_%02d" % [kind, rng.randi_range(1, count)]
	if not AssetRegistry.file_exists(id):
		return
	splats.append({"art": id, "pos": pos, "ang": rng.randf() * TAU, "scale": AssetRegistry.get_scale(id) * scale_k, "flip": rng.randf() < 0.5, "a": alpha, "n": splats.size()})
	while splats.size() > CAP:
		splats.pop_front()
	queue_redraw()


func splat(pos: Vector2, radius: float, enemy_id: String, boss: bool = false) -> void:
	if AssetRegistry.file_exists("decal.blood_01"):
		var k := (1.6 if boss else 0.85) * clampf(radius / 12.0, 0.8, 1.5)
		decal("acid" if enemy_id in ["spitter", "carrier"] else "blood", pos + Vector2(0, 4), k, 0.95)
		return
	if Settings.low_quality() and splats.size() > 30:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 31.0 + pos.y * 17.0) + splats.size()
	var col := Color(0.30, 0.03, 0.03)
	if enemy_id in ["spitter", "carrier"]:
		col = Color(0.30, 0.38, 0.06)
	elif enemy_id in ["runner", "charger"]:
		col = Color(0.26, 0.05, 0.04)
	var k := (2.4 if boss else 1.0) * clampf(radius / 12.0, 0.8, 1.6)
	var blobs: Array = []
	for i in rng.randi_range(4, 7):
		var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 20.0 * k)
		blobs.append([off, rng.randf_range(8.0, 20.0) * k, rng.randf_range(5.0, 12.0) * k, rng.randf_range(0.30, 0.55)])
	for i in rng.randi_range(2, 5):
		var off2 := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24.0, 44.0) * k
		blobs.append([off2, rng.randf_range(2.0, 5.0) * k, rng.randf_range(2.0, 4.0) * k, rng.randf_range(0.35, 0.6)])
	splats.append({"pos": pos + Vector2(0, 4), "blobs": blobs, "col": col, "ang": rng.randf() * PI, "n": splats.size()})
	while splats.size() > CAP:
		splats.pop_front()
	queue_redraw()


func clear() -> void:
	splats.clear()
	queue_redraw()


func _draw() -> void:
	var n := splats.size()
	for i in n:
		var s: Dictionary = splats[i]
		var age_k := 0.55 + 0.45 * float(i + 1) / float(maxi(n, 1))      # старые слабее
		if s.has("art"):
			var tex := AssetRegistry.get_texture(str(s.art))
			var pv := AssetRegistry.get_pivot(str(s.art))
			draw_set_transform(s.pos, s.ang, Vector2(s.scale * (-1.0 if s.flip else 1.0), s.scale))
			draw_texture(tex, -pv, Color(1, 1, 1, float(s.a) * age_k))
			continue
		for b in s.blobs:
			draw_set_transform(s.pos + b[0], s.ang, Vector2(1.0, float(b[2]) / maxf(float(b[1]), 0.1)))
			draw_circle(Vector2.ZERO, b[1], Color(s.col.r, s.col.g, s.col.b, float(b[3]) * age_k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
