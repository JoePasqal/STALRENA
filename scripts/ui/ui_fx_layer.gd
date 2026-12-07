class_name UiFxLayer
extends Control
## Анимации интерфейса из партии 8: искра награды (fx.ui_sparkle), кольцо нажатия (fx.ui_press_ring), полёт монет (fx.ui_coin_fly).
## Только вид: частоты кадров — подсказки (fps_hint), на таймеры покупок и наград не влияют. Положение/полёт задаёт код.

var _items: Array = []     # {id, pos, t, fps, once, to, dur, scale}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func sparkle(pos: Vector2, scale_f: float = 1.0) -> void:
	_add("fx.ui_sparkle", pos, scale_f)


func press_ring(pos: Vector2, scale_f: float = 1.0) -> void:
	_add("fx.ui_press_ring", pos, scale_f)


## Монеты летят из from в to по дуге; n штук с небольшой задержкой.
func fly_coins(from: Vector2, to: Vector2, n: int = 6) -> void:
	if not AssetRegistry.file_exists("fx.ui_coin_fly"):
		return
	for i in n:
		_items.append({"id": "fx.ui_coin_fly", "pos": from, "from": from, "to": to, "t": -0.07 * i, "fps": AssetRegistry.fps_hint("fx.ui_coin_fly", 12.0), "once": false, "dur": 0.7, "scale": 0.7, "arc": randf_range(-60.0, 60.0)})


func _add(id: String, pos: Vector2, scale_f: float) -> void:
	if not AssetRegistry.file_exists(id) or _items.size() > 30:
		return
	_items.append({"id": id, "pos": pos, "t": 0.0, "fps": AssetRegistry.fps_hint(id, 12.0), "once": true, "scale": scale_f})


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	var keep: Array = []
	for it in _items:
		it.t += delta
		if it.has("to"):
			var k := clampf(float(it.t) / float(it.dur), 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			var mid: Vector2 = (it.from + it.to) * 0.5 + Vector2(0, -80.0 - absf(float(it.arc)))
			it.pos = it.from * (1 - e) * (1 - e) + mid * 2 * e * (1 - e) + it.to * e * e
			if k >= 1.0:
				continue
		elif it.once:
			var f: Dictionary = AssetRegistry.strip_frame(str(it.id), 0)
			if int(float(it.t) * float(it.fps)) >= int(f.frames):
				continue
		keep.append(it)
	_items = keep
	queue_redraw()


func _draw() -> void:
	for it in _items:
		if float(it.t) < 0.0:
			continue
		var fr := AssetRegistry.strip_frame(str(it.id), int(float(it.t) * float(it.fps)) % 6 if not it.once else int(float(it.t) * float(it.fps)))
		var pv := AssetRegistry.get_pivot(str(it.id))
		var sc: float = float(it.scale)
		draw_texture_rect_region(fr.texture, Rect2(it.pos - pv * sc, fr.frame_px * sc), fr.region)
