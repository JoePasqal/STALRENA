extends Node
## «Возрождение»: продаётся после 10-й волны за 50–100 монет, при гибели та же волна начинается заново,
## без возрождений — обычный конец забега. godot --headless --path . res://tests/test_revive.tscn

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
	SaveService.base_dir = "user://test_saves"
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	Session.new_run(5)
	var run: RunState = Session.run
	run.phase = "shop"
	run.coins = 500
	run.waves_completed = 5
	check(not ShopService.revive_status(run).ok, "до 10-й волны возрождение недоступно")
	for pair in [[10, 50], [30, 60], [60, 75], [110, 100], [200, 100]]:
		run.waves_completed = pair[0]
		check(ShopService.revive_price(run) == pair[1], "цена на %d пройденных волнах = %d" % [pair[0], pair[1]], str(ShopService.revive_price(run)))
	run.waves_completed = 12
	run.coins = 40
	check(not ShopService.revive_status(run).ok and run.revives == 0, "не хватает монет — не купить")
	run.coins = 300
	var price := ShopService.revive_price(run)
	var r := ShopService.buy_revive(run)
	check(r.ok and run.revives == 1 and run.coins == 300 - price, "покупка списывает цену и даёт возрождение")
	for i in 5:
		ShopService.buy_revive(run)
	check(run.revives == int(GameData.B.revive.max_stock), "запас ограничен max_stock", str(run.revives))
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	check(back.revives == run.revives, "запас возрождений сохраняется в сохранении")
	# рекомендуемая покупка: до 5-го уровня магазина; предпочитает части активного оружия, мощное базовое оружие вместо тупика
	var rr := RunState.new_run(9)
	rr.phase = "shop"
	rr.coins = 200
	rr.shop_level = 2
	rr.offers = [
		{"uid": 1, "kind": "module", "type": "", "id": "amplifier", "fam": "", "target_rank": 0, "price": 18, "bought": false},
		{"uid": 2, "kind": "base", "type": "weapon", "id": "carbine", "fam": "", "target_rank": 0, "price": 36, "bought": false},
		{"uid": 3, "kind": "part", "type": "weapon", "id": "pistol", "fam": "weapon:pistol", "target_rank": 2, "price": 10, "bought": false},
	]
	var rec := ShopService.recommend(rr)
	check(not rec.is_empty() and int(rec.uid) == 2, "рекомендация: мощное базовое оружие выше частей слабого пистолета", str(rec))
	rr.weapons["carbine"] = {"rank": 1, "mastery": 0}
	rec = ShopService.recommend(rr)
	check(not rec.is_empty() and int(rec.uid) == 3, "рекомендация: часть активного оружия, когда сильное уже куплено", str(rec))
	rr.shop_level = 5
	check(ShopService.recommend(rr).is_empty(), "рекомендации нет с 5-го уровня магазина")
	# бой: гибель с возрождением
	run.coins = 100
	run.revives = 1
	var game: Node = load("res://scenes/game.tscn").instantiate()
	game.auto_open_ui = false
	add_child(game)
	await get_tree().process_frame
	run = Session.run
	run.waves_completed = 11
	run.revives = 1
	ShopService.begin_wave(run)
	game._launch_wave()
	game.state = game.St.COMBAT
	var wave_before: int = game.gw
	var coins_before := run.coins
	for i in 120:
		game.sim_step(1.0 / 60.0)
	var enemies_mid: int = game.enemies.size()
	game.player.hp = 0.0
	game.player.dead = true
	game._on_player_dead()
	check(game.state == game.St.WAVE_INTRO, "после гибели с возрождением — та же волна, вступление", str(game.state))
	check(run.revives == 0, "возрождение израсходовано")
	check(game.gw == wave_before and run.waves_completed == 11, "номер волны и прогресс не изменились")
	check(run.coins == coins_before, "монеты не изменились")
	check(not game.player.dead and game.player.hp >= game.player.max_hp - 0.01, "герой жив и с полным ХП")
	check(game.player.invuln_left > 1.5, "короткая неуязвимость после возрождения")
	game.player.take_damage(50.0, "test", false)
	check(game.player.hp >= game.player.max_hp - 0.01, "в неуязвимости урон не проходит")
	check(game.enemies.size() <= 1 and enemies_mid > 0 and game.wave_time == 0.0, "арена и враги сброшены (волна заново)", "%d %d" % [game.enemies.size(), enemies_mid])
	check(game.state != game.St.GAMEOVER and not run.over, "забег не закончен")
	# второй раз: возрождений нет — обычная гибель
	game.state = game.St.COMBAT
	game.player.dead = true
	game.player.hp = 0.0
	game._on_player_dead()
	check(game.state == game.St.GAMEOVER and run.over, "без возрождений гибель завершает забег")
	print("ИТОГО (возрождение): passed=%d failed=%d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
