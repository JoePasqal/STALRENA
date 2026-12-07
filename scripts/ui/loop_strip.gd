class_name LoopStrip
extends Control
## Зацикленная анимация-полоса поверх элемента интерфейса (например, мерцание бейджа «Рекомендуем»), заполняет родителя.

var _id := ""
var _alpha := 1.0
var _t := 0.0


func _init(id: String = "", alpha: float = 1.0) -> void:
	_id = id
	_alpha = alpha
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _id == "" or not AssetRegistry.file_exists(_id):
		return
	var fr := AssetRegistry.strip_frame(_id, int(_t * AssetRegistry.fps_hint(_id, 12.0)) % int(AssetRegistry.strip_frame(_id, 0).frames))
	draw_texture_rect_region(fr.texture, Rect2(Vector2.ZERO, size), fr.region, Color(1, 1, 1, _alpha))
