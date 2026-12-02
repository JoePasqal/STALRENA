class_name FxLayer
extends Node2D
## Лёгкие эффекты одним _draw: сгруппированные числа урона (без сотен Label),
## искры, частицы огнемёта, вспышки. Не скрывают телеграфы.

const NUM_CAP := 36
const GROUP_WINDOW := 0.25

var numbers: Array = []           # {pos, value, t, key, crit}
var sparks: Array = []            # {pos, t}
var flames: Array = []            # {pos, vel, t, life}
var flashes: Array = []           # {pos, t, color, r}
var heals: Array = []
var anims: Array = []             # однократные покадровые эффекты: {id, pos, t, fps, scale, frames}
var motes: Array = []            # пыль/туман у камеры: {pos, vel, r, a, kind}
var muzzles: Array = []
var ambient_kind := "sawmill"           # {pos, ang, flip, t}
const MUZZLE_ANCHOR_DEFAULT := Vector2(29, 69)
const MUZZLE_SCALE := 0.3
const MUZZLE_LIFE := 0.07
var low_quality := false
var glow: GlowLayer
var casings: Array = []       # гильзы: {pos, vel, t, ang, spin}
var game


func _ready() -> void:
	z_index = 40
	glow = GlowLayer.new()
	add_child(glow)
	glow.top_level = false


func configure(g) -> void:
	game = g
	low_quality = Settings.low_quality()


func clear() -> void:
	numbers.clear(); sparks.clear(); flames.clear(); flashes.clear(); heals.clear()
	queue_redraw()


func damage_number(pos: Vector2, value: float, key: int, crit: bool) -> void:
	for n in numbers:
		if n.key == key and n.t < GROUP_WINDOW:
			n.value += value
			n.crit = n.crit or crit
			n.t = 0.0
			return
	if numbers.size() >= NUM_CAP:
		numbers.pop_front()
	numbers.append({"pos": pos + Vector2(randf_range(-6, 6), -50), "value": value, "t": 0.0, "key": key, "crit": crit})


## Покадровый одноразовый эффект из листа-полосы (взрыв, вспышка огня, искры).
func anim_once(id: String, pos: Vector2, scale_f: float, fps: float = 14.0, pivot: Vector2 = Vector2(-1, -1)) -> void:
	if not AssetRegistry.file_exists(id) or anims.size() >= 24:
		return
	var f := AssetRegistry.strip_frame(id, 0)
	var fp: Vector2 = f.frame_px
	anims.append({"id": id, "pos": pos, "t": 0.0, "fps": fps, "scale": scale_f, "frames": int(f.frames), "pivot": pivot if pivot.x >= 0.0 else fp * 0.5})


## Эффект партии 7 по метаданным: масштаб, частота и точка привязки (pivot) берутся из batch_07.json один раз.
func anim_meta(id: String, pos: Vector2, scale_mult: float = 1.0) -> void:
	anim_once(id, pos, AssetRegistry.get_scale(id) * scale_mult, AssetRegistry.fps_hint(id, 12.0), AssetRegistry.get_pivot(id))


func revive_burst(feet: Vector2) -> void:
	anim_meta("fx.revive", feet)


func heal_pulse(feet: Vector2) -> void:
	if low_quality and anims.size() > 10:
		return
	anim_meta("fx.heal_pulse", feet)


func coin_burst(pos: Vector2) -> void:
	anim_meta("fx.coin_burst", pos + Vector2(0, -30))


func debris(pos: Vector2, surface: String) -> void:
	if low_quality:
		return
	anim_meta("fx.debris." + surface, pos + Vector2(0, -ProjectileManager.HEIGHT))


func hit_spark(pos: Vector2) -> void:
	if low_quality and anims.size() > 6:
		return
	if AssetRegistry.file_exists("fx.impact.flesh"):
		anim_once("fx.impact.flesh", pos + Vector2(0, -ProjectileManager.HEIGHT), 0.5, 22.0)      # попадание в врага: плоть/кровь
		return
	anim_once("fx.hit_spark", pos + Vector2(0, -ProjectileManager.HEIGHT), 0.55, 22.0)


## Попадание пули в препятствие: анимация по материалу (concrete, metal, dirt, wood).
func impact(pos: Vector2, surface: String) -> void:
	var id := "fx.impact." + surface
	if low_quality and anims.size() > 8:
		return
	if AssetRegistry.file_exists(id):
		anim_once(id, pos + Vector2(0, -ProjectileManager.HEIGHT), 0.5, 22.0)
		debris(pos, surface)         # крошка/щепки/искры/комья поверх попадания (партия 7)
	else:
		spark(pos)


func spark(pos: Vector2) -> void:
	if AssetRegistry.file_exists("fx.hit_spark"):
		anim_once("fx.hit_spark", pos + Vector2(0, -ProjectileManager.HEIGHT), 0.45, 22.0)
		return
	if low_quality and sparks.size() > 12:
		return
	if sparks.size() < 40:
		sparks.append({"pos": pos + Vector2(0, -ProjectileManager.HEIGHT), "t": 0.0})


## Настоящая вспышка выстрела: точка привязки к дулу из метаданных (по умолчанию (29,69)).
func muzzle(world_pos: Vector2, ang: float, flip: bool, weapon: String = "") -> void:
	if muzzles.size() < 10:
		var sid := "fx.muzzle." + weapon
		muzzles.append({"pos": world_pos + Vector2(0, -ProjectileManager.HEIGHT), "ang": ang, "flip": flip, "t": 0.0, "id": sid if (weapon != "" and AssetRegistry.file_exists(sid)) else ""})


## Струя огнемёта (визуальный цикл 12 к/с; зона урона — прежний конус): обновляется каждый кадр стрельбы.
func flame_stream(world_pos: Vector2, ang: float, flip: bool) -> void:
	if not AssetRegistry.file_exists("fx.flame_stream"):
		return
	_stream = {"pos": world_pos + Vector2(0, -ProjectileManager.HEIGHT), "ang": ang, "flip": flip, "life": 0.12}


var _stream: Dictionary = {}
var _clock := 0.0


func flash(pos: Vector2, color: Color, r: float = 18.0) -> void:
	if flashes.size() < 24:
		flashes.append({"pos": pos, "t": 0.0, "color": color, "r": r})


func flame_puff(pos: Vector2, dir: Vector2) -> void:
	var cap := 20 if low_quality else 60
	if flames.size() >= cap:
		return
	flames.append({"pos": pos + Vector2(0, -ProjectileManager.HEIGHT), "vel": dir * randf_range(150.0, 260.0) + Vector2(randf_range(-30, 30), randf_range(-30, 30)), "t": 0.0, "life": randf_range(0.25, 0.45)})


func step(dt: float) -> void:
	_ambient_step(dt)
	for n in numbers:
		n.t += dt
		n.pos.y -= 28.0 * dt
	numbers = numbers.filter(func(n): return n.t < 0.8)
	for s in sparks:
		s.t += dt
	sparks = sparks.filter(func(s): return s.t < 0.15)
	for f in flames:
		f.t += dt
		f.pos += f.vel * dt
	flames = flames.filter(func(f): return f.t < f.life)
	for fl in flashes:
		fl.t += dt
	flashes = flashes.filter(func(fl): return fl.t < 0.12)
	for a in anims:
		a.t += dt
	anims = anims.filter(func(a): return int(a.t * a.fps) < a.frames)
	for m in muzzles:
		m.t += dt
	muzzles = muzzles.filter(func(m): return m.t < MUZZLE_LIFE)
	_clock += dt
	if not _stream.is_empty():
		_stream.life -= dt
		if _stream.life <= 0.0:
			_stream = {}
	for c in casings:
		c.t += dt
		c.vel *= maxf(1.0 - 5.0 * dt, 0.0)
		c.pos += c.vel * dt
		c.ang += c.spin * dt * maxf(1.0 - c.t * 1.6, 0.0)
	casings = casings.filter(func(c): return c.t < 2.2)
	_update_glow()
	queue_redraw()


## Гильза: вылетает вбок от дула, тормозит и лежит ~2 с, затем исчезает.
func casing(pos: Vector2, aim: Vector2, kind: String = "") -> void:
	if low_quality or casings.size() >= 36:
		return
	var side := Vector2(-aim.y, aim.x) * (1.0 if randf() < 0.85 else -1.0)
	casings.append({"kind": kind, "pos": pos + Vector2(0, -ProjectileManager.HEIGHT + 6.0), "vel": side * randf_range(70.0, 130.0) + aim * randf_range(-30.0, 10.0), "t": 0.0, "ang": randf() * TAU, "spin": randf_range(-18.0, 18.0)})


func _update_glow() -> void:
	if glow == null:
		return
	if low_quality:
		glow.set_items([])
		return
	var list: Array = []
	for m in muzzles:
		var k: float = 1.0 - m.t / MUZZLE_LIFE
		list.append({"pos": m.pos, "r": 70.0, "col": Color(1.0, 0.65, 0.3, 0.55 * k)})
	for a in anims:
		if a.id == "fx.explosion":
			var f: float = clampf(float(a.t) * float(a.fps) / maxf(float(a.frames), 1.0), 0.0, 1.0)
			var s: float = a.scale
			list.append({"pos": a.pos, "r": 150.0 * s, "col": Color(1.0, 0.55, 0.2, 0.6 * (1.0 - f))})
		elif a.id == "fx.hit_spark":
			list.append({"pos": a.pos, "r": 34.0, "col": Color(1.0, 0.7, 0.35, 0.35)})
	if game != null and AssetRegistry.file_exists("atm.light_spot"):
		for lt in game.lights:
			var fk: float = 1.0 - 0.25 * float(lt.flicker) * (0.5 + 0.5 * sin(_clock * 11.0 + float(lt.pos.x)))
			var vr: Rect2 = game.camera_rect().grow(float(lt.r))
			if vr.has_point(lt.pos):
				list.append({"pos": lt.pos, "r": float(lt.r), "col": Color(lt.col.r, lt.col.g, lt.col.b, lt.col.a * fk), "tex": "atm.light_spot"})
	for fl in flashes:
		var k2: float = 1.0 - fl.t / 0.12
		list.append({"pos": fl.pos, "r": float(fl.r) * 3.0, "col": Color(fl.color.r, fl.color.g, fl.color.b, 0.35 * k2)})
	glow.set_items(list)


func _draw() -> void:
	_draw_ambient()
	for c in casings:
		var a2: float = clampf((2.2 - c.t) / 0.6, 0.0, 1.0)
		var cid := "fx.casing." + str(c.kind)
		if str(c.kind) != "" and AssetRegistry.file_exists(cid):
			var ct := AssetRegistry.get_texture(cid)
			var cs := AssetRegistry.get_scale(cid) * 1.5          # мелкая деталь: чуть крупнее мирового масштаба, чтобы читалась
			draw_set_transform(c.pos, c.ang, Vector2(cs, cs))
			draw_texture(ct, -AssetRegistry.get_pivot(cid), Color(1, 1, 1, a2))
		else:
			draw_set_transform(c.pos, c.ang, Vector2.ONE)
			draw_rect(Rect2(-2.5, -1.2, 5.0, 2.4), Color(0.85, 0.65, 0.25, a2))
			draw_rect(Rect2(1.0, -1.2, 1.5, 2.4), Color(1.0, 0.85, 0.45, a2))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _stream.is_empty():
		var sfr := AssetRegistry.strip_frame("fx.flame_stream", int(_clock * 12.0) % 6)
		var ss := AssetRegistry.get_scale("fx.flame_stream")
		draw_set_transform(_stream.pos, _stream.ang, Vector2(ss, ss * (-1.0 if _stream.flip else 1.0)))
		draw_texture_rect_region(sfr.texture, Rect2(-AssetRegistry.get_pivot("fx.flame_stream"), sfr.frame_px), sfr.region)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for a in anims:
		var fr := AssetRegistry.strip_frame(a.id, int(a.t * a.fps))
		var fp: Vector2 = fr.frame_px
		var s: float = a.scale
		var pv: Vector2 = a.pivot
		draw_texture_rect_region(fr.texture, Rect2(a.pos - pv * s, fp * s), fr.region)
	for f in flames:
		var k: float = f.t / f.life
		var small := AssetRegistry.file_exists("fx.flame_stream")       # струя из арта несёт картинку; искры-частицы — лишь лёгкий шлейф
		var col := Color(1.0, 0.75 - 0.5 * k, 0.2, (0.35 if small else 0.75) * (1.0 - k))
		draw_circle(f.pos, (3.0 + 4.0 * k) if small else (7.0 + 9.0 * k), col)
	for s in sparks:
		var k2: float = s.t / 0.15
		draw_circle(s.pos, 5.0 * (1.0 - k2) + 1.0, Color(1.0, 0.95, 0.7, 1.0 - k2))
	for fl in flashes:
		var k3: float = fl.t / 0.12
		draw_circle(fl.pos, fl.r * (1.0 - 0.4 * k3), Color(fl.color.r, fl.color.g, fl.color.b, 0.8 * (1.0 - k3)))
	for m in muzzles:
		if str(m.id) == "":
			continue
		var mfr := AssetRegistry.strip_frame(str(m.id), clampi(int(m.t / MUZZLE_LIFE * 4.0), 0, 3))
		var ms := AssetRegistry.get_scale(str(m.id))                  # масштаб из метаданных применяем один раз
		draw_set_transform(m.pos, m.ang, Vector2(ms, ms * (-1.0 if m.flip else 1.0)))
		draw_texture_rect_region(mfr.texture, Rect2(-AssetRegistry.get_pivot(str(m.id)), mfr.frame_px), mfr.region)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var old_muz := false
	for m0 in muzzles:
		if str(m0.id) == "":
			old_muz = true
	if old_muz:
		var tex := AssetRegistry.get_texture("fx.muzzle")
		var anchor: Vector2 = AssetRegistry.get_muzzle_flash_anchor()
		for m in muzzles:
			if str(m.id) != "":
				continue
			var k: float = 1.0 - m.t / MUZZLE_LIFE
			var sc := MUZZLE_SCALE * (0.8 + 0.4 * k)
			draw_set_transform(m.pos, m.ang, Vector2(sc, sc * (-1.0 if m.flip else 1.0)))
			draw_texture(tex, -anchor, Color(1, 1, 1, clampf(k * 1.4, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	for n in numbers:
		var a := 1.0 - clampf((n.t - 0.4) / 0.4, 0.0, 1.0)
		var txt := str(int(round(n.value)))
		var col2 := Color(1.0, 0.95, 0.5, a) if n.crit else Color(1, 1, 1, a)
		var sz := 24 if n.crit else 18
		draw_string(font, n.pos + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, sz, Color(0, 0, 0, a))
		draw_string(font, n.pos, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, sz, col2)


## Лёгкая атмосфера: пылинки вокруг камеры; на Затопленном дворе — медленный туман, в Насосной — редкие клубы пара.
func _ambient_step(dt: float) -> void:
	if game == null or game.cam == null:
		return
	var part_id := _particle_id()
	var art := part_id != ""
	var cap := 0 if low_quality else (26 if art else 45)
	var view: Rect2 = game.camera_rect().grow(120.0)
	while motes.size() < cap:
		var fog := not art and ambient_kind == "flooded" and motes.size() % 6 == 0
		var steam := not art and ambient_kind == "pumping" and motes.size() % 9 == 0
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y))
		motes.append({"pos": p, "vel": Vector2(randf_range(4, 14), randf_range(-6, 4)) * (0.4 if fog else 1.0), "r": randf_range(2, 4) if not (fog or steam) else randf_range(60, 110), "a": randf_range(0.10, 0.28) if not (fog or steam) else randf_range(0.03, 0.06), "fog": fog or steam, "ph": randf() * 8.0, "sc": randf_range(0.7, 1.3), "rot": randf() * TAU, "spin": randf_range(-0.6, 0.6)})
	for m in motes:
		m.pos += m.vel * dt
		m.rot += m.spin * dt
	motes = motes.filter(func(m): return view.has_point(m.pos))


## Частицы локации из арта партии 6: опилки (лесопилка), клубки пара (насосная), листья (двор).
func _particle_id() -> String:
	var id: String = {"sawmill": "atm.sawdust", "pumping": "atm.steam_wisp", "flooded": "atm.leaf"}.get(ambient_kind, "")
	return id if (id != "" and AssetRegistry.file_exists(id)) else ""


## Туман-маска (бесшовная, 512 px): две дрейфующие в разные стороны копии, цвет и плотность по локации.
func _draw_fog() -> void:
	if low_quality or game == null or game.cam == null or not AssetRegistry.file_exists("atm.fog_tile"):
		return
	var tint: Color = {"flooded": Color(0.72, 0.88, 0.72, 0.36), "pumping": Color(0.82, 0.9, 1.0, 0.24), "sawmill": Color(1.0, 0.92, 0.78, 0.13)}.get(ambient_kind, Color(1, 1, 1, 0.1))
	var tex := AssetRegistry.get_texture("atm.fog_tile")
	var ts := 512.0 * AssetRegistry.get_scale("atm.fog_tile")
	var view: Rect2 = game.camera_rect().grow(ts)
	for layer in 2:
		var drift := Vector2(_clock * (9.0 if layer == 0 else -6.0), _clock * (3.0 if layer == 0 else 5.0)) + Vector2(layer * 211.0, layer * 97.0)
		var col := Color(tint.r, tint.g, tint.b, tint.a * (1.0 if layer == 0 else 0.6))
		var x0 := floorf((view.position.x - drift.x) / ts)
		var y0 := floorf((view.position.y - drift.y) / ts)
		var x1 := ceilf((view.end.x - drift.x) / ts)
		var y1 := ceilf((view.end.y - drift.y) / ts)
		var yy := y0
		while yy < y1:
			var xx := x0
			while xx < x1:
				draw_texture_rect(tex, Rect2(Vector2(xx, yy) * ts + drift, Vector2(ts, ts)), false, col)
				xx += 1.0
			yy += 1.0


func _draw_ambient() -> void:
	_draw_fog()
	var col := Color(1.0, 0.95, 0.8) if ambient_kind == "sawmill" else (Color(0.85, 0.92, 1.0) if ambient_kind == "pumping" else Color(0.75, 0.9, 0.75))
	var pid := _particle_id()
	for m in motes:
		if pid != "" and not m.fog:
			var fr := AssetRegistry.strip_frame(pid, int(_clock * AssetRegistry.fps_hint(pid, 8.0) + float(m.ph)) % 8)
			var sc: float = AssetRegistry.get_scale(pid) * float(m.sc) * (2.2 if ambient_kind == "pumping" else 1.0)
			var a := 0.55 if ambient_kind != "pumping" else 0.3
			draw_set_transform(m.pos, m.rot, Vector2(sc, sc))
			draw_texture_rect_region(fr.texture, Rect2(-fr.frame_px * 0.5, fr.frame_px), fr.region, Color(col.r, col.g, col.b, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(m.pos, m.r, Color(col.r, col.g, col.b, m.a))
