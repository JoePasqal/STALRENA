class_name UiKit
extends RefCounted
## Общая тема и помощники интерфейса. Весь текст живой (кириллица, встроенный шрифт Godot).

const BG := Color(0.09, 0.1, 0.09)
const PANEL := Color(0.14, 0.16, 0.14, 0.96)
const PANEL_LIGHT := Color(0.2, 0.23, 0.2, 0.98)
const ACCENT := Color(0.88, 0.46, 0.17)         # красно-оранжевый: опасность/акцент
const FRIENDLY := Color(0.62, 0.84, 0.93)       # голубой: дружественное
const TEXT := Color(0.9, 0.92, 0.88)
const MUTED := Color(0.62, 0.66, 0.6)
const GOOD := Color(0.5, 0.82, 0.5)
const BAD := Color(0.9, 0.36, 0.3)
const RANK_COLORS := [Color(0.75, 0.75, 0.72), Color(0.55, 0.82, 0.55), Color(0.5, 0.7, 0.95), Color(0.78, 0.55, 0.95), Color(0.98, 0.72, 0.3)]

static var _theme: Theme = null
static var _fonts: Dictionary = {}

const FONT_BODY := "res://assets/fonts/PTSans-Regular.ttf"
const FONT_BOLD := "res://assets/fonts/PTSans-Bold.ttf"
const FONT_TITLE := "res://assets/fonts/RussoOne-Regular.ttf"


## Шрифты игры: "body" (PT Sans), "bold" (PT Sans Bold), "title" (Russo One, заголовки). Нет файла — стандартный шрифт Godot.
## Символы, которых нет в шрифте (★ ✔ ▶ ↑ →), подставляются из стандартного шрифта (fallback).
static func font(kind: String = "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path := FONT_BODY if kind == "body" else (FONT_BOLD if kind == "bold" else FONT_TITLE)
	var f: Font = null
	if ResourceLoader.exists(path):
		var ff := load(path) as FontFile
		if ff != null:
			ff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			ff.hinting = TextServer.HINTING_LIGHT
			ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			ff.fallbacks = [ThemeDB.get_default_theme().get_default_font()]
			f = ff
	if f == null:
		f = ThemeDB.get_default_theme().get_default_font()
	_fonts[kind] = f
	return f


## Ставит шрифты как стандартные: ThemeDB.fallback_font (для draw_string) и шрифт темы.
static func install_fonts() -> void:
	ThemeDB.fallback_font = font("body")


static func box(col: Color, radius: int = 8, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Рамка из арта (9-slice по метаданным партии 6); null, если файла нет — тогда работает плоская заглушка.
static func tex_box(id: String, margin_x: float = 14.0, margin_y: float = 8.0, tint: Color = Color.WHITE) -> StyleBox:
	if not AssetRegistry.file_exists(id):
		return null
	var n: Array = AssetRegistry.nine_slice(id)
	var sb := StyleBoxTexture.new()
	sb.texture = AssetRegistry.get_texture(id)
	if n.size() == 4:
		sb.texture_margin_left = float(n[0])
		sb.texture_margin_top = float(n[1])
		sb.texture_margin_right = float(n[2])
		sb.texture_margin_bottom = float(n[3])
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = tint
	if margin_x >= 0.0:                 # отрицательное значение — оставить поля содержимого по полям 9-slice (нужно ползункам/прокрутке)
		sb.content_margin_left = margin_x
		sb.content_margin_right = margin_x
		sb.content_margin_top = margin_y
		sb.content_margin_bottom = margin_y
	return sb


## Вкладка магазина (партия 7): активная/обычная/наведение/недоступна.
static func style_tab(b: Button, active: bool) -> void:
	var n := "ui.tab_active" if active else "ui.tab_normal"
	var h := "ui.tab_active" if active else "ui.tab_hover"
	var map := {"normal": n, "hover": h, "pressed": "ui.tab_active", "disabled": "ui.tab_disabled"}
	for st in map:
		var sb := tex_box(map[st], 10.0, 6.0)
		if sb != null:
			b.add_theme_stylebox_override(st, sb)
	if active:
		b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))


## Переключатель: дорожка 96×48 + отдельная шляпка, склеены в одну текстуру (off — шляпка слева, on — справа).
static var _toggle_cache: Dictionary = {}


static func toggle_tex(on: bool) -> Texture2D:
	if _toggle_cache.has(on):
		return _toggle_cache[on]
	var tid := "ui.toggle_on" if on else "ui.toggle_off"
	if not (AssetRegistry.file_exists(tid) and AssetRegistry.file_exists("ui.toggle_knob")):
		return null
	var img: Image = AssetRegistry.get_texture(tid).get_image()
	img.convert(Image.FORMAT_RGBA8)
	var knob: Image = AssetRegistry.get_texture("ui.toggle_knob").get_image()
	knob.convert(Image.FORMAT_RGBA8)
	var c := Vector2i(72, 24) if on else Vector2i(24, 24)
	img.blend_rect(knob, Rect2i(0, 0, knob.get_width(), knob.get_height()), c - Vector2i(knob.get_width() / 2, knob.get_height() / 2))
	var t := ImageTexture.create_from_image(img)
	_toggle_cache[on] = t
	return t


## Кнопка «главное действие» (янтарная): начать волну, купить, продолжить.
static func primary(b: Button) -> Button:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := tex_box("ui.btn_primary_" + st, 14.0, 8.0)
		if sb != null:
			b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	install_fonts()
	t.default_font = font("body")
	t.default_font_size = 22
	t.set_font("font", "Button", font("bold"))
	t.set_font("font", "OptionButton", font("bold"))
	t.set_font("font", "CheckButton", font("body"))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.52, 0.48))
	t.set_stylebox("normal", "Button", box(Color(0.22, 0.26, 0.22), 8, Color(0.36, 0.42, 0.34), 2))
	t.set_stylebox("hover", "Button", box(Color(0.28, 0.33, 0.27), 8, ACCENT, 2))
	t.set_stylebox("pressed", "Button", box(Color(0.36, 0.28, 0.2), 8, ACCENT, 2))
	t.set_stylebox("disabled", "Button", box(Color(0.15, 0.16, 0.15), 8, Color(0.22, 0.24, 0.22), 2))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 8, FRIENDLY, 2))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 10, Color(0.3, 0.34, 0.28), 2))
	t.set_stylebox("panel", "Panel", box(PANEL, 10, Color(0.3, 0.34, 0.28), 2))
	# графика партии 6 (если есть): кнопки и панели из набора интерфейса
	for st in ["normal", "hover", "pressed", "disabled"]:
		var bsb := tex_box("ui.btn_secondary_" + st, 14.0, 8.0)
		if bsb != null:
			t.set_stylebox(st, "Button", bsb)
			if st != "disabled":
				t.set_stylebox(st, "OptionButton", bsb)
	# партия 7: переключатели, ползунки, полосы прокрутки, выпадающие списки
	var ton := toggle_tex(true)
	var toff := toggle_tex(false)
	if ton != null and toff != null:
		for nm in ["checked", "checked_disabled", "radio_checked"]:
			t.set_icon(nm, "CheckButton", ton)
		for nm in ["unchecked", "unchecked_disabled", "radio_unchecked"]:
			t.set_icon(nm, "CheckButton", toff)
	var trk := tex_box("ui.slider_track", -1.0, -1.0)
	if trk != null and AssetRegistry.file_exists("ui.slider_grabber"):
		t.set_stylebox("slider", "HSlider", trk)
		var fl := tex_box("ui.slider_fill", -1.0, -1.0)
		if fl != null:
			t.set_stylebox("grabber_area", "HSlider", fl)
			t.set_stylebox("grabber_area_highlight", "HSlider", fl)
		var gr := AssetRegistry.get_texture("ui.slider_grabber")
		for nm in ["grabber", "grabber_highlight", "grabber_disabled"]:
			t.set_icon(nm, "HSlider", gr)
	var sct := tex_box("ui.scroll_track", -1.0, -1.0)
	var scg := tex_box("ui.scroll_grabber", -1.0, -1.0)
	if sct != null and scg != null:
		for cls in ["VScrollBar", "HScrollBar"]:
			t.set_stylebox("scroll", cls, sct)
			for nm in ["grabber", "grabber_highlight", "grabber_pressed"]:
				t.set_stylebox(nm, cls, scg)
	var dn := tex_box("ui.dropdown_normal", 14.0, 8.0)
	var dh := tex_box("ui.dropdown_hover", 14.0, 8.0)
	if dn != null and dh != null:
		t.set_stylebox("normal", "OptionButton", dn)
		t.set_stylebox("hover", "OptionButton", dh)
		t.set_stylebox("pressed", "OptionButton", dh)
		if AssetRegistry.file_exists("icon.hud.arrow_down"):
			t.set_icon("arrow", "OptionButton", AssetRegistry.get_texture("icon.hud.arrow_down"))
			t.set_constant("arrow_margin", "OptionButton", 10)
	var psb := tex_box("ui.panel_frame", 28.0, 24.0)
	if psb != null:
		t.set_stylebox("panel", "PanelContainer", psb)
		t.set_stylebox("panel", "Panel", psb)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_color", "OptionButton", TEXT)
	t.set_stylebox("normal", "OptionButton", box(Color(0.22, 0.26, 0.22), 8, Color(0.36, 0.42, 0.34), 2))
	t.set_stylebox("hover", "OptionButton", box(Color(0.28, 0.33, 0.27), 8, ACCENT, 2))
	t.set_stylebox("pressed", "OptionButton", box(Color(0.28, 0.33, 0.27), 8, ACCENT, 2))
	_theme = t
	return t


static func label(text: String, size: int = 22, col: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if size >= 26:
		l.add_theme_font_override("font", font("title"))      # крупные заголовки — Russo One
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align as HorizontalAlignment
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func button(text: String, min_size: Vector2 = Vector2(0, 52), size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func safe_margins(viewport: Viewport) -> Rect2:
	## Безопасная область (вырезы/скругления) в координатах окна → в логические пиксели.
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0:
		return Rect2()
	var vp_size := viewport.get_visible_rect().size
	var kx := vp_size.x / float(win.x)
	var ky := vp_size.y / float(win.y)
	var left := maxf(safe.position.x * kx, 0.0)
	var top := maxf(safe.position.y * ky, 0.0)
	var right := maxf((win.x - safe.end.x) * kx, 0.0)
	var bottom := maxf((win.y - safe.end.y) * ky, 0.0)
	return Rect2(left, top, right, bottom)    # (left, top, right, bottom)
