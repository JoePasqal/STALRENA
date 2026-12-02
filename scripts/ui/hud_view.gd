class_name HudView
extends Control
## HUD: ХП, боезапас, волна/сектор, аптечка и прогресс лечения, пауза, указатели
## атак за пределами экрана, баннеры. Рисуется одним _draw, обновляется из состояния игры.

var game
var _flash := 0.0
var _banner_title := ""
var _banner_boss := ""       # id босса для карточки на баннере
var _banner_sub := ""
var _banner_t := 0.0
var _banner_total := 1.0
var _pause_btn: Button
var _fps_acc := 0.0
var _fps_frames := 0
var _fps_val := 0.0


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_btn = UiKit.button("Пауза", Vector2(110, 46), 20)
	_pause_btn.pressed.connect(func(): game.open_pause())
	add_child(_pause_btn)


func on_hurt() -> void:
	_flash = 0.28


func show_wave_intro(run: RunState, gw: int, plan: Dictionary) -> void:
	var info: Dictionary = plan.sector_info
	var loc: String = GameData.locations[info.location_id].name
	var local := run.local_wave_of(gw)
	_banner_title = "Сектор %d · Волна %d/%d" % [run.sector_of(gw), local, int(GameData.B.waves.sector_length)]
	var sub := loc
	_banner_boss = ""
	if plan.boss:
		_banner_boss = str(plan.boss_id)
		_banner_title = "БОСС · " + GameData.bosses[plan.boss_id].name
	else:
		sub += " · " + WaveDirector.archetype_title(plan.archetype)
	var hint := _new_enemy_hint(gw)
	if hint != "" and bool(Settings.data.hints):
		sub += "\n" + hint
	if info.modifier != "":
		sub += "\nОпасность арены: " + str(GameData.modifiers[info.modifier].name)
	elif info.native_hazard != "":
		sub += "\nОпасность арены: " + str(GameData.modifiers[info.native_hazard].name)
	_banner_sub = sub
	_banner_total = 2.4
	_banner_t = _banner_total


func show_banner_msg(title: String, sub: String) -> void:
	_banner_boss = ""
	_banner_title = title
	_banner_sub = sub
	_banner_total = 2.4
	_banner_t = _banner_total


func show_wave_complete(res: Dictionary) -> void:
	_banner_boss = ""
	var rw: Dictionary = res.reward
	_banner_title = "Волна %d пройдена" % int(res.wave)
	if bool(res.get("timeout", false)):
		_banner_title = "Время раунда вышло — волна %d засчитана" % int(res.wave)
	_banner_sub = "+%d монет (база %d, рост %d, процент %d%s%s)" % [int(rw.total), int(rw.base), int(rw.growth), int(rw.interest), (", босс %d" % int(rw.boss)) if int(rw.boss) > 0 else "", (", бонус %d" % int(rw.bonus)) if int(rw.get("bonus", 0)) > 0 else ""]
	if BonusService.has_case(game.run):
		_banner_sub += "\nВ магазине вас ждёт %s!" % ("ящик с проклятием (выбор обязателен)" if BonusService.case_kind(game.run) == "debuff" else "кейс бонуса")
	_banner_total = 2.4
	_banner_t = _banner_total


const HINTS := {
	"drifter": "Бродяга: медленный, бьёт после замаха.",
	"runner": "Новый: Бегун — быстрый, кусает после короткой остановки.",
	"charger": "Новый: Таран — готовит рывок по прямой. Отойдите вбок.",
	"spitter": "Новый: Плевун — держит дистанцию, плевок летит в отмеченную точку.",
	"gunner": "Новый: Стрелок — очередь из трёх пуль, не стреляет сквозь стены. Двигайтесь поперёк линии.",
	"brute": "Новый: Громила — тяжёлый удар по кругу. Выйдите из круга до удара.",
	"flanker": "Новый: Загонщик — заходит сбоку.",
	"carrier": "Новый: Носитель — после смерти выпускает двух бегунов.",
}


func _new_enemy_hint(gw: int) -> String:
	for id in GameData.enemies:
		if int(GameData.enemies[id].first_wave) == gw and gw > 1:
			return HINTS.get(id, "")
	return ""


func _process(delta: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_flash = maxf(_flash - delta, 0.0)
	_banner_t = maxf(_banner_t - delta, 0.0)
	_fps_acc += delta
	_fps_frames += 1
	if _fps_acc >= 0.5:
		_fps_val = _fps_frames / _fps_acc
		_fps_acc = 0.0
		_fps_frames = 0
	var touch_on: bool = game.touch != null and game.touch.visible
	_pause_btn.visible = visible and not touch_on and game.state == game.St.COMBAT
	var sm := UiKit.safe_margins(get_viewport())
	_pause_btn.position = Vector2(size.x - 126.0 - sm.size.x, 14.0 + sm.position.y)
	if visible:
		queue_redraw()


func _w2s(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * p


func _draw() -> void:
	if game == null or game.player == null or not game.player.visible:
		return
	var pl: Player = game.player
	var f := UiKit.font("bold")
	var sm := UiKit.safe_margins(get_viewport())
	var m := Vector2(18.0 + sm.position.x, 14.0 + sm.position.y)
	var touch_on: bool = game.touch != null and game.touch.visible
	# ---- ХП
	var bw := 340.0
	var frac := clampf(pl.hp / maxf(pl.max_hp, 1.0), 0.0, 1.0)
	var hp_art := AssetRegistry.file_exists("ui.hp_bar_frame") and AssetRegistry.file_exists("ui.hp_bar_fill")
	if hp_art:
		_draw_hp_art(Rect2(m, Vector2(bw, 36)), frac)
	else:
		draw_rect(Rect2(m, Vector2(bw, 28)), Color(0, 0, 0, 0.6))
		var col := Color(0.5, 0.82, 0.45).lerp(Color(0.9, 0.3, 0.25), 1.0 - frac)
		draw_rect(Rect2(m + Vector2(2, 2), Vector2((bw - 4) * frac, 24)), col)
	var hp_h := 36.0 if hp_art else 28.0
	if pl.medkit.active:
		var heal_k := pl.medkit.progress()
		draw_rect(Rect2(m + Vector2(4, hp_h + 2), Vector2((bw - 8) * heal_k, 5)), Color(0.55, 0.85, 1.0))
	var hp_txt := "ХП %d / %d" % [mini(int(ceil(pl.hp)), int(ceil(pl.max_hp))), int(ceil(pl.max_hp))]
	draw_string(f, m + Vector2(1, hp_h * 0.5 + 8.0), hp_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 19, Color(0, 0, 0, 0.7))
	draw_string(f, m + Vector2(0, hp_h * 0.5 + 7.0), hp_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 19, Color.WHITE)
	# ---- оружие и патроны
	var wname := "%s %s" % [str(pl.weapon_def.name), GameData.rank_roman(int(pl.wstats.rank))]
	var ammo_txt := ""
	if pl.reloading:
		ammo_txt = "Перезарядка…"
		var rk := 1.0 - clampf(pl.reload_left / maxf(float(pl.wstats.reload_time), 0.01), 0.0, 1.0)
		draw_rect(Rect2(m + Vector2(0, 74), Vector2(bw * rk, 4)), Color(1.0, 0.8, 0.4))
	else:
		ammo_txt = "%d / %d" % [int(ceil(pl.ammo)), int(pl.wstats.magazine)]
	var ix := 0.0
	var aicon := "icon.hud.reload" if pl.reloading else "icon.hud.ammo"
	if AssetRegistry.file_exists(aicon):
		draw_texture_rect(AssetRegistry.get_texture(aicon), Rect2(m + Vector2(0, 46), Vector2(28, 28)), false)
		ix = 32.0
	draw_string(f, m + Vector2(ix, 66), "%s   %s" % [wname, ammo_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.92, 0.88))
	# ---- волна/сектор/монеты
	var run: RunState = game.run
	var gwv: int = game.gw
	var top := "Сектор %d · Волна %d/%d  (№%d)" % [run.sector_of(gwv), run.local_wave_of(gwv), int(GameData.B.waves.sector_length), gwv]
	if AssetRegistry.file_exists("ui.title_banner"):
		draw_style_box(UiKit.tex_box("ui.title_banner", 0.0, 0.0), Rect2(size.x * 0.5 - 250.0, m.y - 6.0, 500.0, 46.0))
	draw_string(UiKit.font("title"), Vector2(0, m.y + 25), top, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color.WHITE)
	var coin_x := size.x * 0.5 - 14.0 - f.get_string_size("Монеты: %d" % run.coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x - 26.0
	if AssetRegistry.file_exists("ui.coin"):
		draw_texture_rect(AssetRegistry.get_texture("ui.coin"), Rect2(coin_x, m.y + 38, 22, 22), false)
	draw_string(f, Vector2(0, m.y + 54), "Монеты: %d" % run.coins, HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.5 - 14.0, 18, Color(1.0, 0.9, 0.5))
	var left_s: float = maxf(float(game.round_limit) - float(game.wave_time), 0.0)
	if game.state == game.St.WAVE_INTRO:
		left_s = float(game.round_limit)
	var tcol := Color(1.0, 0.45, 0.35) if left_s < 15.0 else Color(0.85, 0.95, 1.0)
	var tx := size.x * 0.5 + 14.0
	if AssetRegistry.file_exists("icon.hud.timer"):
		draw_texture_rect(AssetRegistry.get_texture("icon.hud.timer"), Rect2(tx, m.y + 36.0, 24, 24), false)
		tx += 28.0
	draw_string(f, Vector2(tx, m.y + 54.0), "Осталось %d:%02d" % [int(left_s) / 60, int(left_s) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tcol)
	if AssetRegistry.file_exists("ui.timer_bar_frame") and AssetRegistry.file_exists("ui.timer_bar_fill"):
		_draw_timer_bar(Rect2(size.x * 0.5 - 150.0, m.y + 62.0, 300.0, 26.0), left_s / maxf(float(game.round_limit), 1.0), left_s < 15.0)
	var ab := BonusService.active_def(run)
	if not ab.is_empty():
		draw_string(f, Vector2(0, m.y + 72), "Бонус: %s · осталось волн: %d" % [ab.name, int(run.active_bonus.waves_left)], HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.6, 1.0, 0.6))
	var dbf := BonusService.active_debuff_def(run)
	if not dbf.is_empty():
		draw_string(f, Vector2(0, m.y + (72 if ab.is_empty() else 94)), "Дебафф: %s · только этот раунд" % dbf.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(1.0, 0.5, 0.4))
	# ---- аптечка
	var mk := "Аптечек: %d" % pl.medkit.stock
	if run.revives > 0:
		var ry := m.y + (100.0 if touch_on else 144.0)
		var rx := 0.0
		if AssetRegistry.file_exists("icon.hud.revive"):
			draw_texture_rect(AssetRegistry.get_texture("icon.hud.revive"), Rect2(m.x, ry - 18.0, 24, 24), false)
			rx = 28.0
		draw_string(f, Vector2(m.x + rx, ry), "Возрождений: %d" % run.revives, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.82, 0.45))
	if not touch_on:
		draw_rect(Rect2(m + Vector2(0, 86), Vector2(176, 32)), Color(0, 0, 0, 0.5))
		var mx := 8.0
		if AssetRegistry.file_exists("icon.hud.medkit"):
			draw_texture_rect(AssetRegistry.get_texture("icon.hud.medkit"), Rect2(m + Vector2(4, 88), Vector2(28, 28)), false)
			mx = 36.0
		draw_string(f, m + Vector2(mx, 109), mk + "  [F]", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.9, 1.0) if pl.medkit.stock > 0 else Color(0.5, 0.5, 0.5))
		if pl.medkit.active:
			draw_rect(Rect2(m + Vector2(0, 118), Vector2(176.0 * pl.medkit.progress(), 4)), Color(0.55, 0.85, 1.0))
		if bool(Settings.data.hints) and game.wave_time < 25.0:
			draw_string(f, Vector2(m.x, size.y - 20.0), "WASD — движение · ЛКМ — стрельба · R — перезарядка · F — аптечка · Esc — пауза", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
	# ---- босс
	if game.boss != null and is_instance_valid(game.boss) and game.boss.state != Enemy.S.DEAD:
		var b: Boss = game.boss
		var bwid := 520.0
		var bx := (size.x - bwid) * 0.5
		draw_rect(Rect2(bx, m.y + 90, bwid, 18), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(bx + 2, m.y + 92, (bwid - 4) * clampf(b.hp / b.max_hp, 0.0, 1.0), 14), Color(0.88, 0.3, 0.18))
		draw_string(f, Vector2(bx, m.y + 124), str(b.bdef.name), HORIZONTAL_ALIGNMENT_CENTER, bwid, 18, Color.WHITE)
	# ---- указатели атак за пределами экрана
	_draw_indicators(f)
	# ---- баннер
	if _banner_t > 0.0:
		var a := clampf(minf(_banner_t, _banner_total - _banner_t + 0.0) * 3.0, 0.0, 1.0)
		var lines := _banner_sub.split("\n")
		var y := size.y * 0.30
		var cid := "ui.boss_card_" + _banner_boss
		if _banner_boss != "" and AssetRegistry.file_exists(cid):
			_draw_boss_card(f, cid, lines, a, y)
			lines = PackedStringArray()
		elif AssetRegistry.file_exists("ui.title_banner"):
			var bh := 70.0 + 28.0 * lines.size()
			draw_style_box(UiKit.tex_box("ui.title_banner", 0.0, 0.0, Color(1, 1, 1, a)), Rect2(size.x * 0.5 - 420.0, y - 56.0, 840.0, bh))
		if _banner_boss == "" or not AssetRegistry.file_exists(cid):
			draw_string(UiKit.font("title"), Vector2(2, y + 2), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Color(0, 0, 0, a))
			draw_string(UiKit.font("title"), Vector2(0, y), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Color(1, 0.85, 0.6, a))
		for i in lines.size():
			draw_string(f, Vector2(0, y + 38 + i * 28), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1, 1, 1, a))
	if _flash > 0.0:
		var fa := _flash / 0.28 * 0.35
		var t := 26.0
		draw_rect(Rect2(0, 0, size.x, t), Color(0.9, 0.1, 0.05, fa))
		draw_rect(Rect2(0, size.y - t, size.x, t), Color(0.9, 0.1, 0.05, fa))
		draw_rect(Rect2(0, 0, t, size.y), Color(0.9, 0.1, 0.05, fa))
		draw_rect(Rect2(size.x - t, 0, t, size.y), Color(0.9, 0.1, 0.05, fa))
	if bool(Settings.data.show_fps):
		draw_string(f, Vector2(size.x - 120.0, size.y - 14.0), "FPS %d" % int(_fps_val), HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 16, Color(1, 1, 1, 0.7))


func _draw_indicators(f: Font) -> void:
	var rect := Rect2(Vector2.ZERO, size).grow(-40.0)
	var center := size * 0.5
	var last_few: bool = game.queue.is_empty() and game.enemies.size() <= 2
	for e in game.enemies:
		var danger: bool = e.state == Enemy.S.TELEGRAPH and (e.role == "ranged" or e.role == "charge" or e.role == "boss")
		var warn_spawn: bool = e.state == Enemy.S.SPAWN_WARNING and e.summoned
		if not (danger or last_few or warn_spawn):
			continue
		var sp := _w2s(e.position)
		if Rect2(Vector2.ZERO, size).has_point(sp):
			continue
		var dir := (sp - center).normalized()
		var tx := INF if absf(dir.x) < 0.001 else (size.x * 0.5 - 40.0) / absf(dir.x)
		var ty := INF if absf(dir.y) < 0.001 else (size.y * 0.5 - 40.0) / absf(dir.y)
		var p := center + dir * minf(tx, ty)
		var col := Color(1.0, 0.45, 0.12) if (danger or warn_spawn) else Color(0.62, 0.84, 0.93)
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([p + dir * 16.0, p - dir * 10.0 + side * 12.0, p - dir * 10.0 - side * 12.0]), col)
		draw_polyline(PackedVector2Array([p + dir * 16.0, p - dir * 10.0 + side * 12.0, p - dir * 10.0 - side * 12.0, p + dir * 16.0]), Color(0, 0, 0, 0.8), 2.0)


## Варианты заливки ХП: зелёный (оригинал), жёлтый, красный — пересчёт яркости арта в оттенок (modulate затемнил бы зелёный).
var _hp_tex: Array = []


func _hp_variants() -> Array:
	if not _hp_tex.is_empty():
		return _hp_tex
	var src := AssetRegistry.get_texture("ui.hp_bar_fill")
	var img: Image = src.get_image()
	_hp_tex.append(src)
	for tint in [Color(1.0, 0.85, 0.12), Color(0.95, 0.16, 0.1)]:
		var im2 := img.duplicate() as Image
		for y in im2.get_height():
			for x in im2.get_width():
				var c := im2.get_pixel(x, y)
				var lum := clampf((c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * 1.7, 0.0, 1.0)
				im2.set_pixel(x, y, Color(clampf(tint.r * lum * 1.1, 0.0, 1.0), clampf(tint.g * lum * 1.1, 0.0, 1.0), clampf(tint.b * lum * 1.1, 0.0, 1.0), c.a))
		_hp_tex.append(ImageTexture.create_from_image(im2))
	return _hp_tex


## Полоса ХП из арта: рамка 9-slice, заливка внутри `fill_rect_px` (12,12,500,52 из 512×64) без перекрытия кромки.
func _draw_hp_art(r: Rect2, frac: float) -> void:
	draw_style_box(UiKit.tex_box("ui.hp_bar_frame", 0.0, 0.0), r)
	var inner := Rect2(r.position + Vector2(12.0, 12.0 * r.size.y / 64.0), Vector2(r.size.x - 24.0, r.size.y - 24.0 * r.size.y / 64.0))
	var w := inner.size.x * frac
	if w <= 1.0:
		return
	var vars := _hp_variants()
	var base := 0
	var over := 0
	var t := 0.0
	if frac > 0.6:
		base = 0
	elif frac > 0.3:
		base = 0
		over = 1
		t = 1.0 - (frac - 0.3) / 0.3
	else:
		base = 1
		over = 2
		t = 1.0 - frac / 0.3
	var tex: Texture2D = vars[base]
	var src := Rect2(0, 0, minf(float(tex.get_width()), w / inner.size.x * tex.get_width()), tex.get_height())
	var dst := Rect2(inner.position, Vector2(w, inner.size.y))
	draw_texture_rect_region(tex, dst, src)
	if over != base and t > 0.0:
		draw_texture_rect_region(vars[over], dst, src, Color(1, 1, 1, t))


## Карточка босса (партия 7): масштаб целиком и равномерно; название — строго в text_safe_rect [32,64,416,192) (LTRB exclusive).
## Остальные строки баннера — под карточкой.
func _draw_boss_card(f: Font, cid: String, lines: PackedStringArray, a: float, y: float) -> void:
	var k := minf(0.95, (size.x - 40.0) / 768.0)
	var org := Vector2(size.x * 0.5 - 384.0 * k, y - 60.0)
	draw_texture_rect(AssetRegistry.get_texture(cid), Rect2(org, Vector2(768.0, 256.0) * k), false, Color(1, 1, 1, a))
	var sr := Rect2(org + Vector2(32.0, 64.0) * k, Vector2(384.0, 128.0) * k)       # Rect2(32,64,384,128) в координатах карточки
	var name := str(GameData.bosses[_banner_boss].name)
	var tf := UiKit.font("title")
	var fs := 40
	while fs > 20 and tf.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * k)).x > sr.size.x:
		fs -= 2
	draw_string(tf, Vector2(sr.position.x, sr.position.y + 26.0 * k), "БОСС", HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, int(22 * k), Color(1.0, 0.55, 0.3, a))
	draw_string(tf, Vector2(sr.position.x + 2, sr.position.y + sr.size.y * 0.62 + 2), name, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, int(fs * k), Color(0, 0, 0, a))
	draw_string(tf, Vector2(sr.position.x, sr.position.y + sr.size.y * 0.62), name, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, int(fs * k), Color(1.0, 0.92, 0.75, a))
	var by := org.y + 256.0 * k + 26.0
	for i in lines.size():
		draw_string(f, Vector2(0, by + i * 26.0), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, a))


## Шкала времени раунда (партия 7): рамка 9-slice, заливка внутри fill_rect_px [18,8,366,32] (в долях рамки 384×40).
func _draw_timer_bar(r: Rect2, frac: float, urgent: bool) -> void:
	draw_style_box(UiKit.tex_box("ui.timer_bar_frame", 0.0, 0.0), r)
	var kx := r.size.x / 384.0
	var ky := r.size.y / 40.0
	var inner := Rect2(r.position + Vector2(18.0 * kx, 8.0 * ky), Vector2((366.0 - 18.0) * kx, (32.0 - 8.0) * ky))
	var w := inner.size.x * clampf(frac, 0.0, 1.0)
	if w > 1.0:
		var tex := AssetRegistry.get_texture("ui.timer_bar_fill")
		var src := Rect2(0, 0, minf(float(tex.get_width()), w / inner.size.x * tex.get_width()), tex.get_height())
		draw_texture_rect_region(tex, Rect2(inner.position, Vector2(w, inner.size.y)), src, Color(1.0, 0.4, 0.3) if urgent else Color.WHITE)
