extends Node
## Проверка графики в реальной игре. Нужен дисплей (xvfb) и opengl3.
## godot --path . res://tests/art_gallery.tscn -- --out=/dir [--mode=hero|armor|enemies|props|walk|death|all]
## Сохраняет PNG-листы и последовательности кадров (для GIF).

var args := {}
var game: Node
var out := "/tmp/gallery"

const EMPTY := {"id": "g_empty", "location_id": "sawmill", "size": [1600, 1000], "start": [800, 500], "walls": [], "water": [], "hazard_slots": []}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	out = str(args.get("out", "/tmp/gallery"))
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	Settings.data.autoaim = false
	Settings.data.tutorial_done = true            # без оверлея обучения (в памяти, файл не сохраняется)
	Settings.data.tutorial_shop_done = true
	Session.new_run(3)
	game = load("res://scenes/game.tscn").instantiate()
	game.auto_open_ui = false
	add_child(game)
	await _f(2)
	var mode := str(args.get("mode", "all"))
	await _begin(EMPTY)
	if mode in ["hero", "all"]: await hero_sheet()
	if mode in ["armor", "all"]: await armor_sheet()
	if mode in ["enemies", "all"]: await enemies_shot()
	if mode in ["walk", "all"]: await walk_frames()
	if mode in ["death", "all"]: await death_frames()
	if mode == "locations": await locations_shots()
	if mode == "pipes": await pipes_shots()
	if mode == "b8": await b8_shots()
	if mode == "b8b": await b8b_shots()
	if mode == "b8c": await b8c_shots()
	if mode == "b8d": await b8d_shots()
	if mode == "boss7": await boss7_shots()
	if mode == "fx7": await fx7_shots()
	if mode == "widgets": await widgets_shot()
	if mode == "heal": await heal_shot()
	if mode == "atm6": await atm6_shots()
	if mode == "hud6": await hud6_shots()
	if mode == "weaponfx": await weapon_fx_sheets()
	if mode == "fx6": await fx6_shots()
	if mode == "fight": await fight_shots()
	if mode == "hitbox": await hitbox_shot()
	if mode == "enemyanim": await enemy_anim_sheet()
	if mode == "corpses": await corpse_frames()
	if mode == "fxsheet": await fx_shot()
	if mode == "cards": await cards_frames()
	if mode in ["bosses", "all"]: await bosses_sheet()
	if mode in ["flash", "all"]: await flash_sheet()
	if mode in ["walkn", "all"]: await walk_n_weapons()
	if mode in ["floors", "all"]: await floors_shot()
	if mode in ["props", "all"]:
		await props_shot()
	get_tree().quit()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _begin(arena: Dictionary, wave_done: int = 0) -> void:
	Session.run.phase = "shop"
	Session.run.waves_completed = wave_done
	ShopService.begin_wave(Session.run)
	game._launch_wave()
	game.queue.clear()
	game.suppress_win = true
	game.state = game.St.COMBAT
	if not arena.is_empty():
		game.arena = ArenaModel.new()
		game.arena.load_layout(arena)
	if arena.has("walls") and arena.walls.is_empty():
		game._clear_arena_nodes()            # убрать визуальные стены реальной раскладки
	game.set_physics_process(false)          # шаги симуляции — только вручную (иначе _poll_input обнуляет ввод)
	game.results_ui.visible = false
	game.player.position = game.arena.start
	game.hud.visible = false
	game.touch.visible = false
	game.cam.zoom = Vector2(2, 2)
	game.cam.position = game.player.position
	game.cam.limit_left = -2000
	game.cam.limit_top = -2000
	game.cam.limit_right = 4000
	game.cam.limit_bottom = 4000


func _setup_player(weapon: String, armor: String, dir: Vector2) -> void:
	var run: RunState = Session.run
	run.weapons[weapon] = {"rank": 1, "mastery": 0}
	run.equipped_weapon = weapon
	if armor != "":
		run.armors[armor] = {"rank": 1, "mastery": 0}
	run.equipped_armor = armor
	var pl: Player = game.player
	pl.setup(game, run)
	pl.position = game.arena.start
	pl.aim_dir = dir
	pl.vel = Vector2.ZERO
	pl.move_input = Vector2.ZERO
	pl.debug_muzzle = true
	pl._frame_key = ""
	pl._update_visuals(0.0)


func _crop() -> Image:
	var img := get_viewport().get_texture().get_image()
	var c := img.get_size() / 2
	return img.get_region(Rect2i(c.x - 150, c.y - 190, 300, 300))


func _crop_tall() -> Image:
	var img := get_viewport().get_texture().get_image()
	var c := img.get_size() / 2
	return img.get_region(Rect2i(c.x - 150, c.y - 260, 300, 300))


func _sheet(rows: Array, cols: int, name: String) -> void:
	var rowsn := int(ceil(rows.size() / float(cols)))
	var sheet := Image.create(300 * cols, 300 * rowsn, false, Image.FORMAT_RGBA8)
	for i in rows.size():
		sheet.blit_rect(rows[i], Rect2i(0, 0, 300, 300), Vector2i((i % cols) * 300, (i / cols) * 300))
	sheet.save_png("%s/%s.png" % [out, name])


func hero_sheet() -> void:
	var crops: Array = []
	for weapon in GameData.weapon_ids:
		for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			_setup_player(weapon, "", dir)
			await _f(3)
			crops.append(_crop())
	_sheet(crops, 4, "hero_weapons_SENW_all7")


func armor_sheet() -> void:
	var crops: Array = []
	for armor in ["light", "field", "heavy"]:
		for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			_setup_player("carbine", armor, dir)
			await _f(3)
			crops.append(_crop())
	_sheet(crops, 4, "armor_light_field_heavy_SENW")
	# рука/перчатки при ходьбе и ударе в E
	crops = []
	for armor in ["light", "field", "heavy"]:
		_setup_player("pistol", armor, Vector2.RIGHT)
		game.player.hit_flash = 0.1
		game.player._frame_key = ""
		game.player._update_visuals(0.0)
		await _f(3)
		crops.append(_crop())
		game.player.hit_flash = 0.0
		for k in 3:
			game.player.move_input = Vector2(1, 0)
			game.player.walk_t = 0.13 * (k + 1) * 2
			game.player.vel = Vector2(150, 0)
			game.player._frame_key = ""
			game.player._update_visuals(0.0)
			await _f(3)
			crops.append(_crop())
	_sheet(crops, 4, "armor_E_hit_and_walk")


func enemies_shot() -> void:
	game.player.visible = false
	var ids: Array = GameData.enemies.keys()
	var dirs := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
	var crops: Array = []
	for id in ids:
		for d in dirs:
			var e: Enemy = game._spawn_enemy(id, "", game.arena.start, false)
			e.state = Enemy.S.MOVE
			e.sprite.visible = true
			e.face = d
			e.hp = e.max_hp
			e._update_visual(0.0)
			await _f(3)
			crops.append(_crop())
			game.enemies.erase(e)
			e.queue_free()
	_sheet(crops, 4, "enemies_all8_SENW")
	game.player.visible = true


func props_shot() -> void:
	await _begin({}, 0)
	game.cam.zoom = Vector2(1, 1)
	game.cam.position = Vector2(800, 500)
	game.player.visible = false
	await _f(4)
	get_viewport().get_texture().get_image().save_png("%s/props_sawmill.png" % out)
	game._build_arena({"layout_id": "sawmill_b", "location_id": "sawmill", "tint_index": 0, "sector": 1})
	game.cam.position = Vector2(800, 500)
	await _f(4)
	get_viewport().get_texture().get_image().save_png("%s/props_sawmill_b.png" % out)


func _seq(name: String, n: int, steps_between: int, setup_each: Callable) -> void:
	for i in n:
		setup_each.call(i)
		for s in steps_between:
			game.sim_step(1.0 / 60.0)
		await _f(2)
		_crop().save_png("%s/%s_%02d.png" % [out, name, i])


func walk_frames() -> void:
	for pair in [["E", Vector2.RIGHT], ["S", Vector2.DOWN], ["N", Vector2.UP]]:
		_setup_player("carbine", "field", pair[1])
		game.player.position = Vector2(500, 500)
		var dir: Vector2 = pair[1]
		await _seq("walk_" + pair[0], 20, 6, func(_i):
			game.player.move_input = dir
			game.player.aim_dir = dir)
		game.player.position = game.arena.start
	game.player.move_input = Vector2.ZERO


func death_frames() -> void:
	_setup_player("carbine", "field", Vector2.RIGHT)
	var pl: Player = game.player
	pl.position = game.arena.start
	game.cam.position = pl.position
	await _f(2)
	pl.dead = true
	pl.death_t = 0.0
	pl.move_input = Vector2.ZERO
	pl.medkit.clear_effect()
	for i in 14:
		pl.tick(0.1)
		await _f(2)
		_crop().save_png("%s/death_%02d.png" % [out, i])


## Ходьба/hit на N с каждым оружием: проверка видимой перчатки и покадровых сокетов.
func walk_n_weapons() -> void:
	for weapon in GameData.weapon_ids:
		var crops: Array = []
		_setup_player(weapon, "field", Vector2.UP)
		for k in 4:
			game.player.vel = Vector2(0, -150)
			game.player.walk_t = (k + 0.1) / 8.0
			game.player._frame_key = ""
			game.player._update_visuals(0.0)
			await _f(3)
			crops.append(_crop())
		game.player.vel = Vector2.ZERO
		game.player.hit_flash = 0.1
		game.player._frame_key = ""
		game.player._update_visuals(0.0)
		await _f(3)
		crops.append(_crop())
		game.player.hit_flash = 0.0
		game.player._frame_key = ""
		game.player._update_visuals(0.0)
		await _f(3)
		crops.append(_crop())
		_sheet(crops, 6, "N_walk_hit_idle_" + weapon)


func floors_shot() -> void:
	for loc in ["sawmill", "pumping", "flooded"]:
		var tex := AssetRegistry.get_texture("floor." + loc)
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var big := Image.create(1536, 1536, false, Image.FORMAT_RGBA8)
		for x in 3:
			for y in 3:
				big.blit_rect(img, Rect2i(0, 0, 512, 512), Vector2i(x * 512, y * 512))
		big.resize(900, 900)
		big.save_png("%s/floor_3x3_%s.png" % [out, loc])
	# реальные арены трёх локаций
	for pair in [["sawmill_a", "sawmill"], ["pumping_a", "pumping"], ["flooded_a", "flooded"]]:
		await _begin({}, 0)
		game._build_arena({"layout_id": pair[0], "location_id": pair[1], "tint_index": 0, "sector": 1})
		game.cam.zoom = Vector2(0.8, 0.8)
		game.cam.position = Vector2(800, 500)
		game.player.position = Vector2(800, 500)
		game.player.visible = true
		await _f(4)
		get_viewport().get_texture().get_image().save_png("%s/arena_%s.png" % [out, pair[1]])


func bosses_sheet() -> void:
	game.player.visible = false
	var crops: Array = []
	game.cam.zoom = Vector2(1.2, 1.2)
	for id in ["cleaver", "boilermaster", "broodmother"]:
		for d in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			var b := Boss.new()
			b.setup_boss(game, id, 1, game.arena.start)
			game.entities.add_child(b)
			game.enemies.append(b)
			b.state = Enemy.S.MOVE
			b.sprite.visible = true
			b.face = d
			b._update_visual(0.0)
			await _f(3)
			var img := get_viewport().get_texture().get_image()
			var c := img.get_size() / 2
			crops.append(img.get_region(Rect2i(c.x - 150, c.y - 215, 300, 300)))
			game.enemies.erase(b)
			b.queue_free()
	game.cam.zoom = Vector2(2, 2)
	_sheet(crops, 4, "bosses_SENW")
	game.player.visible = true


## Вспышка выстрела у дула каждого из семи оружий (E и W) — для проверки точки привязки.
func flash_sheet() -> void:
	var crops: Array = []
	for weapon in GameData.weapon_ids:
		for dir in [Vector2.RIGHT, Vector2.LEFT]:
			_setup_player(weapon, "", dir)
			game.player.debug_muzzle = true
			game.fx.muzzles.clear()
			game.fx.muzzle(game.player.muzzle_point(), dir.angle(), dir.x < 0.0)
			game.fx.queue_redraw()
			await _f(1)
			crops.append(_crop())
	_sheet(crops, 4, "muzzle_flash_all7_EW")


## Все шесть раскладок целиком (зум 0.75) с героем и врагами — для визуальной оценки укрытий.
func locations_shots() -> void:
	var items := [["sawmill_a", "sawmill"], ["sawmill_b", "sawmill"], ["pumping_a", "pumping"], ["pumping_b", "pumping"], ["flooded_a", "flooded"], ["flooded_b", "flooded"]]
	for it in items:
		await _begin({}, 0)
		game._build_arena({"layout_id": it[0], "location_id": it[1], "tint_index": 0, "sector": 1})
		game.arena = ArenaModel.from_layout(it[0])
		game.cam.zoom = Vector2(0.52, 0.52)
		game.cam.position = game.arena.size * 0.5
		game.player.position = game.arena.start
		game.player.visible = true
		game.player.aim_dir = Vector2.RIGHT
		game.player._frame_key = ""
		game.player._update_visuals(0.0)
		var cs: Vector2 = game.arena.start
		var spots := [cs + Vector2(-420, -240), cs + Vector2(380, -250), cs + Vector2(-480, 260), cs + Vector2(420, 280), cs + Vector2(40, -420), cs + Vector2(-760, 20), cs + Vector2(760, 40)]
		var ids := ["drifter", "runner", "spitter", "gunner", "brute", "charger", "flanker"]
		for i in spots.size():
			if game.arena.is_point_free(spots[i], 24.0):
				var e: Enemy = game._spawn_enemy(ids[i], "", spots[i], false)
				e.state = Enemy.S.MOVE
				e.sprite.visible = true
				e.face = Vector2.DOWN
		await _f(5)
		get_viewport().get_texture().get_image().save_png("%s/loc_%s.png" % [out, it[0]])


## Листы анимаций врагов в игре: idle S, ходьба E×4, замах E×3, смерть×4 — для каждого из восьми врагов и боссов.
func enemy_anim_sheet() -> void:
	game.player.visible = false
	game.cam.zoom = Vector2(1.5, 1.5)
	var cols := 12
	for group in [["drifter", "runner", "charger", "spitter"], ["gunner", "brute", "flanker", "carrier"], ["cleaver", "boilermaster", "broodmother"]]:
		var crops: Array = []
		for id in group:
			var e: Enemy
			if id in ["cleaver", "boilermaster", "broodmother"]:
				e = Boss.new()
				e.setup_boss(game, id, 1, game.arena.start)
				game.entities.add_child(e)
				game.enemies.append(e)
			else:
				e = game._spawn_enemy(id, "", game.arena.start, false)
			e.state = Enemy.S.MOVE
			e.sprite.visible = true
			var seq: Array = [["idle", "S", 0], ["walk", "E", 0], ["walk", "E", 1], ["walk", "E", 2], ["walk", "E", 3], ["attack", "E", 0], ["attack", "E", 1], ["attack", "E", 2], ["death", "E", 0], ["death", "E", 1], ["death", "E", 2], ["death", "E", 3]]
			var boss: bool = id in ["cleaver", "boilermaster", "broodmother"]
			for sq in seq:
				if boss and sq[0] == "attack":
					crops.append(Image.create(200, 240, false, Image.FORMAT_RGBA8))
					continue
				e._frame_key = ""
				if sq[0] == "death":
					var fr := AssetRegistry.strip_frame(str(e.def.visual_id) + ".death", sq[2])
					e.sprite.texture = fr.texture
					e.sprite.region_enabled = true
					e.sprite.region_rect = fr.region
					e.sprite.offset = -AssetRegistry.get_pivot(str(e.def.visual_id) + ".death")
				else:
					e._set_dir_frame(sq[1], sq[0], sq[2])
				await _f(2)
				var img := get_viewport().get_texture().get_image()
				var c := img.get_size() / 2
				crops.append(img.get_region(Rect2i(c.x - 100, c.y - 170 if not boss else c.y - 200, 200, 240)))
			game.enemies.erase(e)
			e.queue_free()
		var sheet := Image.create(200 * cols, 240 * group.size(), false, Image.FORMAT_RGBA8)
		for i in crops.size():
			sheet.blit_rect(crops[i], Rect2i(0, 0, 200, 240), Vector2i((i % cols) * 200, (i / cols) * 240))
		sheet.save_png("%s/enemy_anim_%s.png" % [out, group[0]])
	game.cam.zoom = Vector2(2, 2)
	game.player.visible = true


## Смерть → лежащий труп (кадры по 0,1 с) для обычного врага и босса.
func corpse_frames() -> void:
	game.player.visible = false
	game.cam.zoom = Vector2(1.3, 1.3)
	for id in ["drifter", "brute", "carrier", "gunner"]:
		var e: Enemy = game._spawn_enemy(id, "", game.arena.start, false)
		e.state = Enemy.S.MOVE
		e.sprite.visible = true
		e.face = Vector2.RIGHT
		e._update_visual(0.0)
		await _f(2)
		_crop().save_png("%s/corpse_%s_00.png" % [out, id])
		e.take_damage(1e12, false, "player")
		for i in range(1, 22):
			game.sim_step(0.1)
			await _f(2)
			var img := get_viewport().get_texture().get_image()
			var c := img.get_size() / 2
			img.get_region(Rect2i(c.x - 150, c.y - 190, 300, 300)).save_png("%s/corpse_%s_%02d.png" % [out, id, i])
		game.corpses.clear()
	game.cam.zoom = Vector2(2, 2)
	game.player.visible = true


## Эффекты: огонь, пар, взрыв, искры, исцеление героя.
func fx_shot() -> void:
	game.cam.zoom = Vector2(1.2, 1.2)
	var s: Vector2 = game.arena.start
	game.player.position = s
	game.player.hp = 50.0
	game.player.use_medkit()
	game.hazards.add({"shape": "circle", "pos": s + Vector2(-260, 0), "radius": 95.0, "delay": 0.1, "life": 8.0, "damage": 0.0, "tick": 1.0, "palette": "fire", "tag": "molotov"})
	game.hazards.add({"shape": "circle", "pos": s + Vector2(260, 0), "radius": 80.0, "delay": 0.1, "life": 8.0, "damage": 0.0, "tick": 1.0, "palette": "steam", "tag": "boss_steam"})
	game.hazards.add({"shape": "circle", "pos": s + Vector2(0, 200), "radius": 90.0, "delay": 0.1, "life": 0.2, "damage": 0.0, "once": true, "tag": "explosion", "palette": "enemy"})
	for i in 30:
		game.hazards.step(1.0 / 60.0)
		game.fx.step(1.0 / 60.0)
	game.fx.spark(s + Vector2(60, -40))
	game.fx.spark(s + Vector2(-80, -60))
	await _f(3)
	get_viewport().get_texture().get_image().save_png("%s/fx_all.png" % out)
	game.cam.zoom = Vector2(2, 2)


## Переворот карточек и открытие ящика в реальном времени (кадры для GIF).
func cards_frames() -> void:
	for kind in ["buff", "debuff"]:
		var rn: RunState = Session.run
		rn.waves_completed = 9 if kind == "buff" else 11
		rn.phase = "combat"
		rn.coins_at_wave_start = rn.coins
		Economy.complete_wave(rn)
		game._enter_shop()
		await _f(4)
		var ui: BonusCaseScreen = game.bonus_ui
		var cnt := [0]
		var shot := func():
			get_viewport().get_texture().get_image().save_png("%s/case_%s_%03d.png" % [out, kind, cnt[0]])
			cnt[0] += 1
		await _f(2)
		shot.call()
		ui._on_btn()
		var t := 0.0
		while ui.state != "choosing" and t < 3.0:
			await get_tree().create_timer(0.1).timeout
			t += 0.1
			shot.call()
		await get_tree().create_timer(0.6).timeout
		shot.call()
		ui._on_card(ui.cards[1])
		t = 0.0
		while ui.state != "done" and t < 9.0:
			await get_tree().create_timer(0.12).timeout
			t += 0.12
			shot.call()
		await get_tree().create_timer(0.5).timeout
		shot.call()
		ui._on_btn()
		await _f(3)


## Крупный план труб и воды на каждой локации, где они есть (проверка «висят в воздухе» и стыков воды).
func pipes_shots() -> void:
	for lid in ["pumping_a", "pumping_b", "flooded_a", "flooded_b"]:
		var loc: String = lid.split("_")[0]
		await _begin({}, 0)
		game._build_arena({"layout_id": lid, "location_id": loc, "tint_index": 0, "sector": 1})
		game.arena = ArenaModel.from_layout(lid)
		game.player.visible = false
		var pipes: Array = []
		for i in game.arena.walls.size():
			if game.arena.wall_kinds[i] == "pipe":
				pipes.append(game.arena.walls[i])
		if pipes.size() > 0:
			var r: Rect2 = pipes[0]
			game.cam.zoom = Vector2(1.6, 1.6)
			game.cam.position = r.get_center()
			await _f(4)
			get_viewport().get_texture().get_image().save_png("%s/pipe_%s.png" % [out, lid])
		if game.arena.water.size() > 0:
			var wr: Rect2 = game.arena.water[0]
			game.cam.zoom = Vector2(0.9, 0.9)
			game.cam.position = wr.get_center()
			await _f(4)
			get_viewport().get_texture().get_image().save_png("%s/water_%s.png" % [out, lid])


## Область попадания поверх моделей: экранные круги = центры «капсулы тела» из ProjectileManager.seg_body_t.
class HitDbg extends Node2D:
	var list: Array = []
	func _draw() -> void:
		for e in list:
			var r: float = float(e.radius) + 3.0
			var top: float = ProjectileManager.HEIGHT - float(e.body_h) + r
			var bottom: float = maxf(ProjectileManager.HEIGHT - 6.0 - r, top)
			var n := int(ceil((bottom - top) / maxf(r * 0.9, 1.0))) + 1
			var rx: float = maxf(r, float(e.body_w) * 0.42)
			for k in n:
				var f := 0.0 if n == 1 else float(k) / float(n - 1)
				draw_set_transform(e.position + Vector2(0.0, lerpf(top, bottom, f) - ProjectileManager.HEIGHT), 0.0, Vector2(rx / r, 1.0))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(1, 0.1, 0.9, 0.9), 1.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(e.position, 2.5, Color(0.2, 1, 0.2))


func hitbox_shot() -> void:
	game.player.visible = false
	game.cam.zoom = Vector2(2.2, 2.2)
	var s: Vector2 = game.arena.start
	var dbg := HitDbg.new()
	game.add_child(dbg)
	dbg.z_index = 100
	var ids := ["drifter", "runner", "charger", "spitter", "gunner", "brute", "flanker", "carrier"]
	var faces := [Vector2.DOWN, Vector2.RIGHT]
	for fi in faces.size():
		for i in ids.size():
			var e: Enemy = game._spawn_enemy(ids[i], "", s + Vector2(-380 + i * 110, -60 + fi * 150), false)
			e.state = Enemy.S.MOVE
			e.sprite.visible = true
			e.face = faces[fi]
			dbg.list.append(e)
	await _f(3)
	for e in dbg.list:
		e._frame_key = ""
		e._update_visual(0.0)
	dbg.queue_redraw()
	await _f(3)
	get_viewport().get_texture().get_image().save_png("%s/hitbox_enemies.png" % out)


## Живой бой ботом: свет от выстрелов, кровь, гильзы, трупы (снимки каждые ~1,3 с симуляции).
func fight_shots() -> void:
	game.player.visible = true
	game.cam.zoom = Vector2(1.6, 1.6)
	var s: Vector2 = game.arena.start
	game.player.position = s
	game.bot = BotInput.new()
	Settings.data.autoaim = true
	game.set_physics_process(false)
	var ids := ["drifter", "runner", "drifter", "gunner", "brute", "flanker", "charger", "drifter"]
	for i in ids.size():
		var a := TAU * i / ids.size()
		var p: Vector2 = s + Vector2.from_angle(a) * (260.0 + 20.0 * (i % 3))
		if game.arena.is_point_free(p, 20.0):
			var e: Enemy = game._spawn_enemy(ids[i], "", p, false)
			e.state = Enemy.S.MOVE
			e.sprite.visible = true
	var shot_n := 0
	for i in 1500:
		game.player.hp = game.player.max_hp
		game.sim_step(1.0 / 60.0)
		game.cam.position = game.player.position
		if i % 70 == 40 and shot_n < 14:
			await _f(2)
			get_viewport().get_texture().get_image().save_png("%s/fight_%02d.png" % [out, shot_n])
			shot_n += 1


## Вспышки дула и трассеры всех оружий в четырёх направлениях (кадры симуляции вручную: 2 шага после выстрела).
func weapon_fx_sheets() -> void:
	game.cam.zoom = Vector2(2.0, 2.0)
	game.player.visible = true
	var muz: Array = []
	var trc: Array = []
	for weapon in GameData.weapon_ids:
		for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			_setup_player(weapon, "", dir)
			game.player.debug_muzzle = false
			game.player.cooldown = 0.0
			game.player.ammo = 99.0
			game.projectiles.clear_all()
			game.fx.muzzles.clear()
			game.fx.casings.clear()
			game.player._fire() if weapon != "flamethrower" else game.player._flame(0.016)
			game.fx.step(0.02)
			await _f(2)
			muz.append(_crop())
			for k in 5:
				game.sim_step(1.0 / 60.0)
				if weapon == "flamethrower":
					game.player._flame(0.016)
			game.fx.step(0.0)
			await _f(2)
			trc.append(_crop())
			game.projectiles.clear_all()
	_sheet(muz, 4, "weapon_muzzle_SENW_all7")
	_sheet(trc, 4, "weapon_tracer_SENW_all7")


## Попадания по 5 материалам (серия кадров), гильзы, декали, кольца элиты.
func fx6_shots() -> void:
	game.cam.zoom = Vector2(1.25, 1.25)
	game.player.visible = false
	var s: Vector2 = game.arena.start
	for i in 5:
		var surf: String = ["concrete", "metal", "dirt", "flesh", "wood"][i]
		game.fx.anim_once("fx.impact." + surf, s + Vector2(-240 + i * 120, -40), 1.6, 5.0)
	for i in 3:
		game.fx.casings.append({"kind": ["pistol", "rifle", "shotgun"][i], "pos": s + Vector2(-60 + i * 60, 60), "vel": Vector2.ZERO, "t": 0.0, "ang": 0.5 * i, "spin": 0.0})
	for i in 6:
		game.blood.decal("blood", s + Vector2(-300 + i * 120, 120), 1.0)
	for i in 3:
		game.blood.decal("acid", s + Vector2(-240 + i * 150, 215), 1.0)
		game.blood.decal("scorch", s + Vector2(-150 + i * 150, 290), 1.0)
	game.blood.decal("crater", s + Vector2(350, 220), 0.7)
	var elites: Array = []
	for i in 3:
		var tr: String = ["swift", "sturdy", "unstable"][i]
		var e: Enemy = game._spawn_enemy("drifter", tr, s + Vector2(150 + i * 110, -140), false)
		e.state = Enemy.S.MOVE
		e.sprite.visible = true
		e.face = Vector2.DOWN
		elites.append(e)
	for k in 5:
		for e in elites:
			e._anim_t = 0.18 * k
			e._update_visual(0.0)
		game.fx.queue_redraw()
		await _f(3)
		get_viewport().get_texture().get_image().save_png("%s/fx6_sampler_%d.png" % [out, k])
		game.fx.step(0.05)


## HUD с настоящими стиками: ХП 100/55/15 %, стики в покое и при касании, перезарядка, аптечка.
func hud6_shots() -> void:
	Settings.data.touch_ui = "on"
	game.player.visible = true
	game.hud.visible = true
	game.touch.visible = true
	game.cam.zoom = Vector2(1.4, 1.4)
	game.set_physics_process(false)
	game.hud.set_process(true)
	var pl: Player = game.player
	var crops: Array = []
	for i in 3:
		pl.hp = pl.max_hp * [1.0, 0.55, 0.15][i]
		if i == 1:
			pl.start_reload()
		if i == 2:
			pl.use_medkit()
		await _f(4)
		var img := get_viewport().get_texture().get_image()
		crops.append(img.get_region(Rect2i(0, 0, 1280, 140)))
		if i == 2:
			img.save_png("%s/hud6_idle.png" % out)
	# касание: левый стик отклонён, правый удерживается
	game.touch._left = 1
	game.touch._left_o = Vector2(220, 540)
	game.touch._left_p = Vector2(290, 500)
	game.touch._right = 2
	game.touch._right_o = Vector2(1050, 560)
	game.touch._right_p = Vector2(1100, 520)
	game.touch._btn[3] = "medkit"
	await _f(4)
	get_viewport().get_texture().get_image().save_png("%s/hud6_touch.png" % out)
	var sheet := Image.create(1280, 140 * crops.size(), false, Image.FORMAT_RGBA8)
	for i in crops.size():
		sheet.blit_rect(crops[i], Rect2i(0, 0, 1280, 140), Vector2i(0, 140 * i))
	sheet.save_png("%s/hud6_hp_states.png" % out)


## Туман, частицы и свет на трёх локациях (5 с симуляции эффектов).
func atm6_shots() -> void:
	for it in [["sawmill_a", "sawmill"], ["pumping_a", "pumping"], ["flooded_a", "flooded"]]:
		await _begin({}, 0)
		game._build_arena({"layout_id": it[0], "location_id": it[1], "tint_index": 0, "sector": 1})
		game.arena = ArenaModel.from_layout(it[0])
		game.cam.zoom = Vector2(1.1, 1.1)
		game.cam.position = game.arena.start
		game.player.position = game.arena.start
		game.player.visible = true
		var fake_light := false
		if game.lights.is_empty():
			game.lights.append({"pos": game.arena.start + Vector2(160, -70), "col": Color(1.0, 0.85, 0.55, 0.42), "r": 170.0, "flicker": 0.0})
			game.lights.append({"pos": game.arena.start + Vector2(-200, -40), "col": Color(1.0, 0.55, 0.2, 0.5), "r": 150.0, "flicker": 1.0})
			fake_light = true
		for i in 120:
			game.fx.step(0.05)
		await _f(3)
		get_viewport().get_texture().get_image().save_png("%s/atm_%s%s.png" % [out, it[1], "_demo_lights" if fake_light else ""])


## Значок лечения над героем: аптечка (крупный) и регенерация модуля (мелкий).
func heal_shot() -> void:
	game.cam.zoom = Vector2(2.0, 2.0)
	game.player.visible = true
	var pl: Player = game.player
	_setup_player("carbine", "", Vector2.RIGHT)
	pl.debug_muzzle = false
	pl.hp = pl.max_hp * 0.4
	pl.medkit.stock = 2
	pl.use_medkit()
	game.sim_step(0.1)
	await _f(3)
	var a := _crop_tall()
	pl.medkit.clear_effect()
	pl.regen_on = true
	pl._update_visuals(0.0)
	await _f(3)
	var b := _crop_tall()
	_sheet([a, b], 2, "heal_icons")


## Виджеты темы партии 7 отдельно: ползунки, прокрутка, переключатели, список, вкладки.
func widgets_shot() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.1)
	bg.size = Vector2(1280, 720)
	cl.add_child(bg)
	var root := VBoxContainer.new()
	root.theme = UiKit.theme()
	root.position = Vector2(60, 40)
	root.size = Vector2(600, 600)
	root.add_theme_constant_override("separation", 14)
	cl.add_child(root)
	for v in [0.0, 0.3, 0.8, 1.0]:
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = v
		s.custom_minimum_size = Vector2(400, 40)
		root.add_child(s)
	var c := CheckButton.new()
	c.text = "Переключатель"
	c.button_pressed = true
	root.add_child(c)
	var ob := OptionButton.new()
	ob.add_item("Высокое")
	ob.add_item("Низкое")
	root.add_child(ob)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(500, 140)
	var vb := VBoxContainer.new()
	for i in 12:
		vb.add_child(Label.new())
		(vb.get_child(i) as Label).text = "Строка %d" % i
	sc.add_child(vb)
	root.add_child(sc)
	await _f(6)
	get_viewport().get_texture().get_image().save_png("%s/widgets.png" % out)


## Баннер выхода босса с карточками из партии 7 (волны 12, 24, 36).
func boss7_shots() -> void:
	for wd in [11, 23, 35]:
		await _begin({}, wd)
		game.hud.visible = true
		game.hud.set_process(true)
		game.set_physics_process(false)
		game.hud.show_wave_intro(Session.run, wd + 1, game.plan)
		await _f(4)
		get_viewport().get_texture().get_image().save_png("%s/boss_card_w%d.png" % [out, wd + 1])
		game.hud._banner_t = 0.0


## Эффекты партии 7: возрождение + кольцо, пульс лечения, монеты, обломки, огонь/пар на земле (кадры серии).
func fx7_shots() -> void:
	game.cam.zoom = Vector2(1.6, 1.6)
	var pl: Player = game.player
	pl.visible = true
	_setup_player("carbine", "", Vector2.RIGHT)
	pl.debug_muzzle = false
	var s: Vector2 = game.arena.start
	var frames: Array = []
	game.fx.revive_burst(pl.position)
	pl.invuln_left = 2.0
	game.fx.coin_burst(pl.position + Vector2(200, 0))
	game.fx.heal_pulse(pl.position + Vector2(-200, 0))
	game.fx.debris(s + Vector2(0, -160), "concrete")
	game.fx.debris(s + Vector2(80, -160), "wood")
	game.fx.debris(s + Vector2(160, -160), "metal")
	game.fx.debris(s + Vector2(240, -160), "dirt")
	game.hazards.add({"shape": "circle", "pos": s + Vector2(-320, 150), "radius": 95.0, "delay": 0.05, "life": 20.0, "damage": 0.0, "tick": 1.0, "palette": "fire", "source": "test", "tag": "molotov"})
	game.hazards.add({"shape": "circle", "pos": s + Vector2(320, 150), "radius": 80.0, "delay": 0.05, "life": 20.0, "damage": 0.0, "tick": 1.0, "palette": "steam", "source": "test", "tag": "boss_steam"})
	for k in 8:
		for i in 3:
			game.hazards.step(1.0 / 60.0)
			game.fx.step(0.06)
		pl._update_visuals(0.0)
		pl.queue_redraw()
		await _f(2)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/fx7_%d.png" % [out, k])


## Партия 8: оттенки секторов, варианты B врагов, облики героя и оружия, плашка достижения, экран достижений, UI-анимации.
func b8_shots() -> void:
	Settings.data.hero_skin = ""
	AchievementService.reset_cache()
	# 1. оттенки: одна арена под тремя оттенками
	await _begin({}, 0)
	game.cam.zoom = Vector2(1.0, 1.0)
	game.player.visible = true
	game.hud.visible = true
	game.hud.set_process(true)
	for g in ["dusk", "night", "rain"]:
		game.grade_tex.texture = AssetRegistry.get_texture("ui.grade_" + g)
		game.grade_tex.visible = true
		game.vignette.visible = true
		await _f(4)
		get_viewport().get_texture().get_image().save_png("%s/grade_%s.png" % [out, g])
	game.grade_tex.visible = false
	# 2. варианты врагов A/B рядом (для всех восьми): ходьба E, атака, смерть, труп
	game.player.visible = false
	game.hud.visible = false
	game.cam.zoom = Vector2(1.6, 1.6)
	var s: Vector2 = game.arena.start
	var ids := ["drifter", "runner", "charger", "spitter", "gunner", "brute", "flanker", "carrier"]
	var enemies: Array = []
	for i in ids.size():
		for v in 2:
			var e: Enemy = game._spawn_enemy(ids[i], "", s + Vector2(-450 + i * 130, -60 + v * 160), false)
			e.vsuf = "_b" if v == 1 else ""
			e.state = Enemy.S.MOVE
			e.sprite.visible = true
			e.face = Vector2.DOWN
			e.vel = Vector2(1, 0)
			e._frame_key = ""
			enemies.append(e)
	for k in 3:
		for e in enemies:
			e._anim_t = 0.13 * k
			e._frame_key = ""
			e._update_visual(0.0)
		await _f(3)
		get_viewport().get_texture().get_image().save_png("%s/variants_walk_%d.png" % [out, k])
	# замах (поза 1) вариантов B
	for e in enemies:
		e.state = Enemy.S.TELEGRAPH
		e.telegraph_total = 1.0
		e.t_state = 0.95
		e.vel = Vector2.ZERO
		e._frame_key = ""
		e._update_visual(0.0)
	await _f(3)
	get_viewport().get_texture().get_image().save_png("%s/variants_attack.png" % out)
	# смерть и труп вариантов
	for e in enemies:
		game.enemies.erase(e)
		game._spawn_corpse(e)
		e.queue_free()
	for k in 3:
		for i in 4:
			game.sim_step(0.13)
		await _f(2)
		get_viewport().get_texture().get_image().save_png("%s/variants_death_%d.png" % [out, k])
	for i in 80:
		game.sim_step(0.1)
	await _f(2)
	get_viewport().get_texture().get_image().save_png("%s/variants_corpses.png" % out)


## Облики: герой (обычный/пустынный/ночной) × 4 направления с оружием и золочёные пистолет/карабин/дробовик (хват и дуло).
func b8b_shots() -> void:
	AchievementService.reset_cache()
	for id in ["wave_30", "wave_60", "wave_100"]:
		AchievementService.load_data().unlocked[id] = 1
	game.cam.zoom = Vector2(2, 2)
	game.player.visible = true
	var crops: Array = []
	for skin in ["", "hero_desert", "hero_night"]:
		Settings.data.hero_skin = skin
		Settings.data.weapon_skin_gold = false
		for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			_setup_player("carbine", "field", dir)
			game.player.debug_muzzle = false
			await _f(3)
			crops.append(_crop())
	_sheet(crops, 4, "skins_hero_SENW")
	crops = []
	Settings.data.hero_skin = ""
	Settings.data.weapon_skin_gold = true
	for w in ["pistol", "carbine", "shotgun"]:
		for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			_setup_player(w, "", dir)
			game.player.debug_muzzle = true
			await _f(3)
			crops.append(_crop())
	_sheet(crops, 4, "skins_weapon_gold_SENW")
	Settings.data.weapon_skin_gold = false
	Settings.data.hero_skin = ""


## Экран достижений и плашка достижения.
func b8c_shots() -> void:
	AchievementService.reset_cache()
	for d in AchievementService.DEFS:
		AchievementService.load_data().unlocked[d.id] = 1
	var scr0 := AchievementsScreen.new()
	var cl0 := CanvasLayer.new()
	cl0.layer = 80
	add_child(cl0)
	cl0.add_child(scr0)
	scr0.size = Vector2(1280, 720)
	await _f(6)
	get_viewport().get_texture().get_image().save_png("%s/achievements_all_on.png" % out)
	scr0.queue_free()
	cl0.queue_free()
	AchievementService.reset_cache()
	for id in ["wave_10", "wave_30", "boss_cleaver", "revive_used"]:
		AchievementService.load_data().unlocked[id] = 1
	var scr := AchievementsScreen.new()
	var cl := CanvasLayer.new()
	cl.layer = 80
	add_child(cl)
	cl.add_child(scr)
	scr.size = Vector2(1280, 720)
	await _f(6)
	get_viewport().get_texture().get_image().save_png("%s/achievements_screen.png" % out)
	scr.queue_free()
	cl.queue_free()
	AchievementService.pending_toasts.append("wave_30")
	var tl := CanvasLayer.new()
	tl.layer = 80
	add_child(tl)
	tl.add_child(AchievementToast.new())
	await get_tree().create_timer(0.9).timeout
	get_viewport().get_texture().get_image().save_png("%s/achievement_toast.png" % out)


## Анимации магазина: полёт монет, искра покупки, кольцо «Начать волну», мерцание бейджа «Рекомендуем» (кадры серии).
func b8d_shots() -> void:
	var run: RunState = Session.run
	run.coins = 300
	run.waves_completed = 3
	run.phase = "shop"
	run.last_reward = {"wave": 3, "total": 40}
	ShopService.generate_offers(run, false)
	game.hud.visible = false
	game._enter_shop()
	await _f(6)
	var ui = game.shop_ui
	var vs := get_viewport().get_visible_rect().size
	var fxl: UiFxLayer = ui._fx_ui
	var n := 0
	var go: Button = null
	for k in 12:
		if k == 4:
			fxl.sparkle(Vector2(150, 290))
			fxl.press_ring(Vector2(1060, 560), 1.4)
		await get_tree().create_timer(0.09).timeout
		get_viewport().get_texture().get_image().save_png("%s/shopfx_%02d.png" % [out, k])
