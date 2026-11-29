class_name GlowLayer
extends Node2D
## Мягкое свечение на земле от выстрелов, огня, взрывов: аддитивные радиальные пятна (наполняет FxLayer каждый кадр).

var items: Array = []        # {pos, r, col}
static var _tex: GradientTexture2D


func _ready() -> void:
	z_index = 39
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 128
		_tex.height = 128


func set_items(list: Array) -> void:
	items = list
	queue_redraw()


func _draw() -> void:
	for it in items:
		var r: float = it.r
		var tex: Texture2D = _tex
		if it.has("tex"):
			tex = AssetRegistry.get_texture(str(it.tex))        # маска света из арта партии 6
		draw_texture_rect(tex, Rect2(it.pos - Vector2(r, r), Vector2(r, r) * 2.0), false, it.col)
