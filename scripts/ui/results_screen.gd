extends Control
## Итоги забега после поражения. Забег уже помечен завершённым и продолжить его нельзя.

var game


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)


func open(rec: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	var run: RunState = game.run
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := PanelContainer.new()
	var psb := UiKit.tex_box("ui.results_panel", 52.0, 38.0)
	if psb != null:
		p.add_theme_stylebox_override("panel", psb)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(540, 0)
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(UiKit.label("Забег окончен", 36, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	var reached := run.waves_completed
	var src := str(run.stats.get("deaths_by", ""))
	var src_name: String = GameData.enemies[src].name if GameData.enemies.has(src) else (GameData.bosses[src].name if GameData.bosses.has(src) else (str(GameData.modifiers[src.trim_prefix("mod_")].name) if src.begins_with("mod_") and GameData.modifiers.has(src.trim_prefix("mod_")) else ("взрыв" if src == "unstable" else src)))
	var mins := int(run.play_time) / 60
	var secs := int(run.play_time) % 60
	var best := int(rec.best_wave)
	var new_record := reached > 0 and reached >= best
	# звание и лента рекорда
	var rk := AchievementService.rank_for(best)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	if AssetRegistry.file_exists("icon.rank.%d" % rk):
		var ri := TextureRect.new()
		ri.texture = AssetRegistry.get_texture("icon.rank.%d" % rk)
		ri.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ri.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ri.custom_minimum_size = Vector2(64, 64)
		top.add_child(ri)
	top.add_child(UiKit.label("Звание: %s" % AchievementService.rank_name(rk), 20, Color(1.0, 0.9, 0.5)))
	if new_record:
		var rb := PanelContainer.new()
		rb.custom_minimum_size = Vector2(190, 44)
		var rsb := UiKit.tex_box("ui.record_ribbon", 18.0, 4.0)
		if rsb != null:
			rb.add_theme_stylebox_override("panel", rsb)
		rb.add_child(UiKit.label("Новый рекорд!", 20, Color(1.0, 0.95, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
		top.add_child(rb)
	var rows := [
		["Пройдено волн", "%d (сектор %d)" % [reached, run.sector_of(maxi(reached, 1))]],
		["Погибли от", src_name],
		["Время в бою", "%d:%02d" % [mins, secs]],
		["Убийств", str(int(run.stats.get("kills", 0)))],
		["Лучший результат", "%d волн" % best],
	]
	if int(run.stats.get("revives_used", 0)) > 0:
		rows.append(["Возрождений использовано", str(int(run.stats.revives_used))])
	for i in rows.size():
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(0, 40)             # высота ассета ui.stat_row — иначе 9-slice сплющивается
		var ssb: StyleBox = UiKit.tex_box("ui.stat_row", 26.0, 4.0) if i % 2 == 0 else null
		if ssb == null:
			var eb := StyleBoxEmpty.new()
			eb.content_margin_left = 26
			eb.content_margin_right = 26
			eb.content_margin_top = 4
			eb.content_margin_bottom = 4
			ssb = eb
		row.add_theme_stylebox_override("panel", ssb)
		var hb := HBoxContainer.new()
		var l1 := UiKit.label(str(rows[i][0]), 18, UiKit.MUTED)
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l1)
		hb.add_child(UiKit.label(str(rows[i][1]), 18, UiKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT))
		row.add_child(hb)
		v.add_child(row)
	var hist := ""
	for h in rec.history.slice(0, 3):
		hist += "волн пройдено %d · %d:%02d    " % [int(h.wave), int(float(h.time)) / 60, int(float(h.time)) % 60]
	var hl := UiKit.label("Последние забеги: " + hist, 14, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hl)
	var nb := UiKit.button("Новый забег", Vector2(0, 54), 24)
	UiKit.primary(nb)
	nb.pressed.connect(func():
		Session.new_run()
		Session.go_game())
	v.add_child(nb)
	var mb := UiKit.button("В меню", Vector2(0, 52))
	mb.pressed.connect(func(): Session.go_menu())
	v.add_child(mb)
	visible = true


func _process(_d: float) -> void:
	if visible:
		position = Vector2.ZERO
		size = get_viewport_rect().size
