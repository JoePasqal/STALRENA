extends Node
## Сенсорное управление через настоящие события экрана (InputEventScreenTouch/Drag) на 1280×720 и 2400×1080:
## левый стик = движение, правый = прицел и огонь, кнопки аптечки/перезарядки/паузы, мультитач, области касания.
## godot --headless --path . res://tests/test_touch.tscn

var passed := 0
var failed := 0
var game: Node


func check(c: bool, name: String, extra: String = "") -> void:
	if c:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", name, " ", extra)


func touch(tc: Control, idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	tc._gui_input(e)


func drag(tc: Control, idx: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	tc._gui_input(e)


func _ready() -> void:
	Settings.data.tutorial_done = true
	Settings.data.tutorial_shop_done = true
	Settings.data.autoaim = false
	Settings.data.touch_ui = "on"
	GameData.load_all()
	SaveService.base_dir = "user://test_saves"
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	for vs in [Vector2i(1280, 720), Vector2i(2400, 1080)]:
		get_window().size = vs
		await get_tree().process_frame
		Session.new_run(31)
		game = load("res://scenes/game.tscn").instantiate()
		game.auto_open_ui = false
		add_child(game)
		await get_tree().process_frame
		ShopService.begin_wave(Session.run)
		game._launch_wave()
		game.state = game.St.COMBAT
		game.touch.visible = true
		await get_tree().process_frame
		await get_tree().process_frame
		var tc: TouchControls = game.touch
		var sz: Vector2 = tc.size
		var tag := " @%dx%d" % [vs.x, vs.y]
		# левый стик: движение вправо, отпускание сбрасывает
		touch(tc, 0, Vector2(200, sz.y - 200), true)
		drag(tc, 0, Vector2(290, sz.y - 200))
		check(tc.move_vec.x > 0.5 and absf(tc.move_vec.y) < 0.2, "левый стик задаёт движение" + tag, str(tc.move_vec))
		check(not tc.aim_active, "левый стик не включает стрельбу" + tag)
		# правый стик одновременно (мультитач): прицел вверх и огонь
		touch(tc, 1, Vector2(sz.x - 220, sz.y - 200), true)
		drag(tc, 1, Vector2(sz.x - 220, sz.y - 300))
		check(tc.aim_active and tc.aim_vec.y < -0.9, "правый стик: прицел вверх и огонь, параллельно левому" + tag, str(tc.aim_vec))
		check(tc.move_vec.x > 0.5, "левый стик продолжает работать при правом" + tag)
		game._poll_input()
		check(game.player.manual_fire and game.player.aim_input.y < -0.9, "ввод доходит до героя" + tag)
		touch(tc, 1, Vector2.ZERO, false)
		check(not tc.aim_active, "отпустили правый стик — огня нет" + tag)
		touch(tc, 0, Vector2.ZERO, false)
		check(tc.move_vec == Vector2.ZERO, "отпустили левый — стоп" + tag)
		# кнопки: области касания из defs (радиус + запас), не из размера арта
		var defs: Dictionary = tc._btn_defs()
		var stock0: int = game.player.medkit.stock
		game.player.hp = game.player.max_hp * 0.5
		touch(tc, 2, defs.medkit.c, true)
		touch(tc, 2, defs.medkit.c, false)
		check(game.player.medkit.stock == stock0 - 1 or stock0 == 0, "кнопка аптечки срабатывает" + tag, "%d→%d" % [stock0, game.player.medkit.stock])
		game.player.ammo = 3.0
		touch(tc, 3, defs.reload.c + Vector2(defs.reload.r + 6.0, 0), true)
		touch(tc, 3, Vector2.ZERO, false)
		check(game.player.reloading, "кнопка перезарядки (касание у края круга) срабатывает" + tag)
		check(tc._hit_button(Vector2(sz.x * 0.5, sz.y * 0.5)) == "", "центр экрана не кнопка" + tag)
		check(tc._hit_button(defs.pause.c) == "pause", "область паузы найдена" + tag)
		# кнопка не перехватывает стик: касание кнопки не включает стики
		touch(tc, 4, defs.medkit.c, true)
		check(tc._left == -1 and tc._right == -1, "касание кнопки не запускает стик" + tag)
		touch(tc, 4, Vector2.ZERO, false)
		game.queue_free()
		await get_tree().process_frame
	print("ИТОГО (тач-управление): passed=%d failed=%d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
