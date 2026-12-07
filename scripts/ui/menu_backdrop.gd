class_name MenuBackdrop
extends Control
## Живой фон меню из слоёв партии 8 (sky → far → mid → fore) + дым цеха. Слои — точное разложение ui.menu_bg;
## по заявлению поставки parallax_ready = false (скрытые области не дорисованы), поэтому сдвиги крошечные (≤4 px)
## и только вниз по глубине, чтобы не открыть пустоты. Без слоёв — обычный ui.menu_bg.

const LAYERS := [["ui.menu_layer_sky", 4.0], ["ui.menu_layer_far", 2.5], ["ui.menu_layer_mid", 1.0], ["ui.menu_layer_fore", 0.0]]
const SMOKE_SPOTS := [Vector2(0.70, 0.30), Vector2(0.86, 0.22)]      # доли изображения: у цеха/трубы

var _rects: Array = []
var _t := 0.0
var _use_layers := false
var _smoke: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_use_layers = true
	for l in LAYERS:
		if not AssetRegistry.file_exists(l[0]):
			_use_layers = false
	if not _use_layers:
		if AssetRegistry.file_exists("ui.menu_bg"):
			var bgt := TextureRect.new()
			bgt.texture = AssetRegistry.get_texture("ui.menu_bg")
			bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bgt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bgt.set_anchors_preset(Control.PRESET_FULL_RECT)
			add_child(bgt)
		return
	for l in LAYERS:
		var tr := TextureRect.new()
		tr.texture = AssetRegistry.get_texture(l[0])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_rects.append(tr)
	_smoke = Control.new()                 # дым — отдельный верхний узел (рисуется поверх слоёв, а не под ними)
	_smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke.set_anchors_preset(Control.PRESET_FULL_RECT)
	_smoke.draw.connect(_draw_smoke)
	add_child(_smoke)
	_layout()


func _layout() -> void:
	for i in _rects.size():
		var amp: float = LAYERS[i][1]
		var dx := sin(_t * 0.35) * amp
		var dy := cos(_t * 0.27) * amp * 0.5
		var tr: TextureRect = _rects[i]
		tr.position = Vector2(-6.0 + dx, -6.0 + dy)             # запас по краям, чтобы сдвиг не открывал фон
		tr.size = size + Vector2(12.0, 12.0)


func _process(delta: float) -> void:
	_t += delta
	if _use_layers:
		_layout()
		_smoke.queue_redraw()


func _draw_smoke() -> void:
	if not _use_layers or not AssetRegistry.file_exists("fx.menu_smoke") or Settings.low_quality():
		return
	# рисуем дым поверх слоя mid (под fore не помещается без порядка узлов — достаточно лёгкой дымки)
	var img := Vector2(1920, 1080)
	var k := maxf(size.x / img.x, size.y / img.y)
	var org := (size - img * k) * 0.5
	for i in SMOKE_SPOTS.size():
		var fr := AssetRegistry.strip_frame("fx.menu_smoke", int(_t * AssetRegistry.fps_hint("fx.menu_smoke", 8.0) + i * 3) % 8)
		var pv := AssetRegistry.get_pivot("fx.menu_smoke")
		var sc := k * 1.6
		var p: Vector2 = org + SMOKE_SPOTS[i] * img * k
		_smoke.draw_texture_rect_region(fr.texture, Rect2(p - pv * sc, fr.frame_px * sc), fr.region, Color(1, 1, 1, 0.5))
