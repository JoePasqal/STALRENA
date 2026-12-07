class_name AchievementsScreen
extends Control
## Достижения, звание и косметические облики (главное меню). Облики открываются достижениями, на баланс не влияют.

signal closed

var _desc: Label
var _skin_box: HBoxContainer


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := PanelContainer.new()
	var sb := UiKit.tex_box("ui.results_panel", 46.0, 30.0)
	if sb != null:
		p.add_theme_stylebox_override("panel", sb)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(900, 0)
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	v.add_child(UiKit.label("Достижения и облики", 28, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	# звание
	var rec := SaveService.load_records()
	var best := int(rec.best_wave)
	var rk := AchievementService.rank_for(best)
	var rh := HBoxContainer.new()
	rh.alignment = BoxContainer.ALIGNMENT_CENTER
	rh.add_theme_constant_override("separation", 14)
	v.add_child(rh)
	if AssetRegistry.file_exists("icon.rank.%d" % rk):
		var ri := TextureRect.new()
		ri.texture = AssetRegistry.get_texture("icon.rank.%d" % rk)
		ri.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ri.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ri.custom_minimum_size = Vector2(56, 56)
		rh.add_child(ri)
	rh.add_child(UiKit.label("Звание: %s · лучшая волна %d · достижений %d из %d" % [AchievementService.rank_name(rk), best, AchievementService.unlocked_count(), AchievementService.DEFS.size()], 20, UiKit.TEXT))
	# достижения
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for d in AchievementService.DEFS:
		var on := AchievementService.is_unlocked(str(d.id))
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(146, 0)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.icon = AssetRegistry.get_texture("icon.achievement.%s_%s" % [d.id, "on" if on else "off"])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 60)
		b.custom_minimum_size = Vector2(0, 66)
		b.pressed.connect(func(): _show_desc(d, on))
		cell.add_child(b)
		var nl := UiKit.label(str(d.name), 14, UiKit.TEXT if on else UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size = Vector2(140, 32)
		cell.add_child(nl)
		grid.add_child(cell)
	_desc = UiKit.label("Нажмите на достижение, чтобы увидеть условие.", 17, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(0, 24)
	v.add_child(_desc)
	v.add_child(UiKit.label("Облики", 24, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	_skin_box = HBoxContainer.new()
	_skin_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_skin_box.add_theme_constant_override("separation", 20)
	v.add_child(_skin_box)
	_build_skins()
	var cb := UiKit.button("Закрыть", Vector2(0, 44))
	cb.pressed.connect(func():
		visible = false
		closed.emit())
	v.add_child(cb)


func _show_desc(d: Dictionary, on: bool) -> void:
	_desc.text = "%s: %s%s" % [d.name, d.desc, "" if on else "  (не получено)"]
	_desc.add_theme_color_override("font_color", UiKit.TEXT if on else UiKit.MUTED)


func _skin_selected(sid: String) -> bool:
	var k := str(AchievementService.SKINS[sid].kind)
	if k == "hero":
		return str(Settings.data.get("hero_skin", "")) == sid
	return bool(Settings.data.get("weapon_skin_gold", false))


func _build_skins() -> void:
	for ch in _skin_box.get_children():
		ch.queue_free()
	for sid in AchievementService.SKINS:
		var s: Dictionary = AchievementService.SKINS[sid]
		var open := AchievementService.skin_unlocked(sid)
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(200, 0)
		col.add_theme_constant_override("separation", 4)
		var tr := TextureRect.new()
		tr.texture = AssetRegistry.get_texture(str(s.icon))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(92, 92)
		tr.modulate = Color.WHITE if open else Color(0.35, 0.35, 0.35)
		col.add_child(tr)
		col.add_child(UiKit.label(str(s.name), 16, UiKit.TEXT if open else UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		var b := UiKit.button("", Vector2(0, 36), 16)
		if not open:
			b.text = "Откроется: %s" % str(AchievementService.def_of(str(s.ach)).name)
			b.disabled = true
		else:
			var on := _skin_selected(sid)
			b.text = "Снять" if on else "Надеть"
			b.pressed.connect(func():
				_toggle_skin(sid)
				_build_skins())
		col.add_child(b)
		_skin_box.add_child(col)


func _toggle_skin(sid: String) -> void:
	var k := str(AchievementService.SKINS[sid].kind)
	var on := _skin_selected(sid)
	if k == "hero":
		Settings.set_value("hero_skin", "" if on else sid)
	else:
		Settings.set_value("weapon_skin_gold", not on)
	Sfx.play("click")
