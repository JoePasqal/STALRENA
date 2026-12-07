extends Node
## Партия 8: достижения (условия, сохранение), облики (доступ, выбор), варианты врагов B (детерминизм, геометрия, не трогают боевой ГСЧ),
## оттенки секторов, зона касания/плашки. godot --headless --path . res://tests/test_batch8.tscn

var passed := 0
var failed := 0


func check(c: bool, name: String, extra: String = "") -> void:
	if c:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", name, " ", extra)


func _ready() -> void:
	Settings.data.tutorial_done = true
	Settings.data.tutorial_shop_done = true
	GameData.load_all()
	SaveService.base_dir = "user://test_saves_b8"
	DirAccess.make_dir_recursive_absolute("user://test_saves_b8")
	DirAccess.remove_absolute("user://test_saves_b8/achievements.json")
	AchievementService.reset_cache()
	# --- достижения
	check(AchievementService.DEFS.size() == 12, "12 достижений")
	AchievementService.on_wave_completed(9, true)
	check(AchievementService.unlocked_count() == 0, "9-я волна ничего не открывает")
	AchievementService.on_wave_completed(10, false)
	check(AchievementService.is_unlocked("wave_10") and AchievementService.is_unlocked("no_damage_wave"), "10-я волна без урона: wave_10 + no_damage_wave")
	AchievementService.on_wave_completed(4, false)
	AchievementService.reset_cache()
	check(AchievementService.is_unlocked("wave_10"), "достижения сохраняются на диск и читаются заново")
	AchievementService.on_wave_completed(3, false)
	check(AchievementService.unlocked_count() == 2, "волны <5 без урона не дают no_damage_wave повторно")
	AchievementService.pending_toasts.clear()
	check(not AchievementService.unlock("wave_10"), "повторная выдача не происходит")
	check(AchievementService.pending_toasts.is_empty(), "повторная выдача не ставит плашку в очередь")
	AchievementService.on_boss_killed("cleaver")
	check(AchievementService.is_unlocked("boss_cleaver") and AchievementService.pending_toasts.has("boss_cleaver"), "убийство босса")
	AchievementService.on_revive_used()
	AchievementService.on_medkits_used(7)
	check(not AchievementService.is_unlocked("medkit_master"), "7 аптечек — ещё нет")
	AchievementService.on_medkits_used(8)
	check(AchievementService.is_unlocked("medkit_master"), "8 аптечек за забег")
	AchievementService.on_crit_streak(4)
	check(not AchievementService.is_unlocked("crit_streak"), "4 крита подряд — нет")
	AchievementService.on_crit_streak(5)
	check(AchievementService.is_unlocked("crit_streak"), "5 критов подряд")
	for id in ["wave_130", "boss_boilermaster", "boss_broodmother"]:
		check(not AchievementService.is_unlocked(id), id + " ещё закрыто")
	AchievementService.on_wave_completed(130, false)
	check(AchievementService.is_unlocked("wave_130") and AchievementService.is_unlocked("wave_100") and AchievementService.is_unlocked("wave_60"), "130-я волна открывает все волновые разом")
	# ассеты иконок для каждого достижения и состояния
	for d in AchievementService.DEFS:
		check(AssetRegistry.file_exists("icon.achievement.%s_on" % d.id) and AssetRegistry.file_exists("icon.achievement.%s_off" % d.id), "иконки достижения " + str(d.id))
	# --- звания
	check(AchievementService.rank_for(0) == 1 and AchievementService.rank_for(10) == 2 and AchievementService.rank_for(30) == 3 and AchievementService.rank_for(60) == 4 and AchievementService.rank_for(100) == 5 and AchievementService.rank_for(130) == 5, "звания по лучшей волне")
	# --- облики
	AchievementService.reset_cache()
	DirAccess.remove_absolute("user://test_saves_b8/achievements.json")
	AchievementService.reset_cache()
	Settings.data.hero_skin = "hero_desert"
	Settings.data.weapon_skin_gold = true
	check(AchievementService.hero_body_id() == "hero.body", "закрытый облик не применяется")
	check(AchievementService.weapon_sprite_id("weapon.pistol") == "weapon.pistol", "закрытое золочёное оружие не применяется")
	AchievementService.on_wave_completed(100, false)
	check(AchievementService.hero_body_id() == "hero.body.skin_desert", "открытый облик применяется")
	check(AchievementService.weapon_sprite_id("weapon.pistol") == "weapon.pistol.skin_gold" and AchievementService.weapon_sprite_id("weapon.smg") == "weapon.smg", "золото только pistol/carbine/shotgun")
	Settings.data.hero_skin = ""
	Settings.data.weapon_skin_gold = false
	check(AchievementService.hero_body_id() == "hero.body", "без выбора — обычный герой")
	# геометрия обликов = оригинал (сокеты, pivot, кадр)
	for sid in ["hero.body.skin_desert", "hero.body.skin_night"]:
		check(AssetRegistry.get_pivot(sid) == AssetRegistry.get_pivot("hero.body") and AssetRegistry.get_scale(sid) == AssetRegistry.get_scale("hero.body"), "pivot/scale " + sid)
	var f0 := AssetRegistry.get_actor_frame("hero.body", "walk", "E", 2)
	var f1 := AssetRegistry.get_actor_frame("hero.body.skin_night", "walk", "E", 2)
	check(f0.region == f1.region and not f1.placeholder, "кадр walk E 2 совпадает по клетке у облика")
	# --- бой: варианты врагов
	Session.new_run(41)
	Session.run.waves_completed = 29
	var game: Node = load("res://scenes/game.tscn").instantiate()
	game.auto_open_ui = false
	add_child(game)
	await get_tree().process_frame
	ShopService.begin_wave(Session.run)
	game._launch_wave()
	game.state = game.St.COMBAT
	var st0: int = game.rng_combat.state
	var b_count := 0
	var total := 0
	var vs1: Array = []
	for i in 200:
		var v: String = game.visual_variant("drifter")
		vs1.append(v)
		total += 1
		if v == "_b":
			b_count += 1
	check(game.rng_combat.state == st0, "варианты не трогают боевой ГСЧ")
	var frac := float(b_count) / total
	check(frac > 0.3 and frac < 0.5, "доля вариантов B на 30-й волне ≈ 20–50%%", str(frac))
	game._variant_seq = 0
	var vs2: Array = []
	for i in 200:
		vs2.append(game.visual_variant("drifter"))
	check(vs1 == vs2, "выбор варианта детерминирован (сид, волна, порядковый номер)")
	check(game.visual_variant("boss") == "", "боссы без вариантов")
	game.gw = 5
	check(game.visual_variant("drifter") == "", "до 8-й волны вариантов нет")
	game.gw = 30
	# геометрия: тот же bbox/хит-область для A и B
	for id in ["drifter", "runner", "charger", "spitter", "gunner", "brute", "flanker", "carrier"]:
		var vid := str(GameData.enemies[id].visual_id)
		for k in ["walk", "attack", "death"]:
			check(AssetRegistry.file_exists("%s.%s_b" % [vid, k]), "ассет %s.%s_b" % [vid, k])
			check(AssetRegistry.get_pivot("%s.%s_b" % [vid, k]) == AssetRegistry.get_pivot("%s.%s" % [vid, k]), "pivot %s.%s_b как у оригинала" % [vid, k])
		var short := vid.get_slice(".", 1)
		check(AssetRegistry.corpse_offset("corpse.%s_b" % short) == AssetRegistry.corpse_offset("corpse.%s" % short), "смещение трупа %s_b как у оригинала" % short, str(AssetRegistry.corpse_offset("corpse.%s_b" % short)))
	var ea: Enemy = game._spawn_enemy("brute", "", game.arena.start + Vector2(300, 0), false)
	var eb: Enemy = game._spawn_enemy("brute", "", game.arena.start + Vector2(300, 100), false)
	ea.vsuf = ""
	eb.vsuf = "_b"
	for e in [ea, eb]:
		e.state = Enemy.S.MOVE
		e.sprite.visible = true
		e._frame_key = ""
		e._set_dir_frame("E", "walk", 1)
	check(ea.radius == eb.radius and ea.body_h == eb.body_h and ea.body_w == eb.body_w and ea.max_hp == eb.max_hp, "A и B: радиус, хит-область, ХП совпадают")
	check(ea.sprite.texture != eb.sprite.texture and ea.sprite.region_rect == eb.sprite.region_rect, "B использует другую текстуру, но ту же клетку")
	# труп варианта
	eb.take_damage(1e9, false, "player")
	await get_tree().process_frame
	check(game.corpses.size() >= 1, "труп варианта создан")
	if game.corpses.size() >= 1:
		var c = game.corpses[game.corpses.size() - 1]
		check(str(c.vsuf) == "_b", "труп наследует вариант")
	# --- оттенок сектора
	var sectors_with := 0
	for sc in range(2, 40):
		game._apply_sector_grade(sc)
		if game.grade_tex.visible:
			sectors_with += 1
	game._apply_sector_grade(1)
	check(not game.grade_tex.visible, "сектор 1 без оттенка")
	check(sectors_with > 12 and sectors_with < 38, "оттенки на части секторов", str(sectors_with))
	game._apply_sector_grade(7)
	var t7: bool = game.grade_tex.visible
	game._apply_sector_grade(7)
	check(game.grade_tex.visible == t7, "оттенок сектора стабилен")
	# --- UI-анимации и плашка
	var fxl := UiFxLayer.new()
	add_child(fxl)
	fxl.sparkle(Vector2(100, 100))
	fxl.fly_coins(Vector2(0, 0), Vector2(300, 50), 4)
	check(fxl._items.size() == 5, "UI fx: искра + 4 монеты")
	for i in 80:
		fxl._process(0.05)
	check(fxl._items.is_empty(), "UI fx: однократные и полёт монет завершаются")
	check(AssetRegistry.fps_hint("fx.ui_sparkle") == 12.0 and AssetRegistry.get_pivot("fx.ui_press_ring") == Vector2(64, 64), "метаданные UI-анимаций")
	print("ИТОГО (партия 8): passed=%d failed=%d" % [passed, failed])
	DirAccess.remove_absolute("user://test_saves_b8/achievements.json")
	get_tree().quit(1 if failed > 0 else 0)
