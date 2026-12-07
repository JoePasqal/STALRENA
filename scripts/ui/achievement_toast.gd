class_name AchievementToast
extends Control
## Всплывающая плашка «Достижение получено» (ui.ach_toast): иконка в icon_rect_px [20,14,64,58], текст в text_safe_rect [80,18,358,54].
## Очередь берётся из AchievementService.pending_toasts; показывается поверх всего, в том числе в магазине.

var _cur := ""
var _t := 0.0
const SHOW := 3.2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	if _cur == "" and not AchievementService.pending_toasts.is_empty():
		_cur = str(AchievementService.pending_toasts.pop_front())
		_t = 0.0
		Sfx.play("pick_buff")
	if _cur != "":
		_t += delta
		if _t >= SHOW:
			_cur = ""
		queue_redraw()


func _draw() -> void:
	if _cur == "":
		return
	var def := AchievementService.def_of(_cur)
	var a := clampf(minf(_t, SHOW - _t) * 4.0, 0.0, 1.0)
	var slide := (1.0 - clampf(_t * 4.0, 0.0, 1.0)) * 40.0
	var org := Vector2(size.x * 0.5 - 192.0, size.y - 120.0 + slide)
	var f := UiKit.font("bold")
	if AssetRegistry.file_exists("ui.ach_toast"):
		draw_style_box(UiKit.tex_box("ui.ach_toast", 0.0, 0.0, Color(1, 1, 1, a)), Rect2(org, Vector2(384, 72)))
	else:
		draw_rect(Rect2(org, Vector2(384, 72)), Color(0.1, 0.12, 0.1, 0.9 * a))
	var iid := "icon.achievement.%s_on" % _cur
	if AssetRegistry.file_exists(iid):
		draw_texture_rect(AssetRegistry.get_texture(iid), Rect2(org + Vector2(20, 14), Vector2(44, 44)), false, Color(1, 1, 1, a))
	draw_string(f, org + Vector2(80, 33), "Достижение получено", HORIZONTAL_ALIGNMENT_LEFT, 278, 13, Color(1.0, 0.8, 0.4, a))
	draw_string(f, org + Vector2(80, 52), str(def.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 278, 17, Color(1, 1, 1, a))
