class_name AchievementService
extends RefCounted
## Достижения и открытие обликов. Хранится отдельно от забега (user://achievements.json, атомарная запись).
## Условия считает игра через on_*; облики — только косметика, на баланс не влияют.

const FILE := "achievements.json"

const DEFS := [
	{"id": "wave_10", "name": "Первые десять", "desc": "Пройти 10-ю волну", "wave": 10},
	{"id": "wave_30", "name": "Закалка", "desc": "Пройти 30-ю волну (открывает пустынный облик)", "wave": 30},
	{"id": "wave_60", "name": "Ветеран арен", "desc": "Пройти 60-ю волну (открывает ночной облик)", "wave": 60},
	{"id": "wave_100", "name": "Сотня", "desc": "Пройти 100-ю волну (открывает золочёное оружие)", "wave": 100},
	{"id": "wave_130", "name": "Легенда", "desc": "Пройти 130-ю волну", "wave": 130},
	{"id": "boss_cleaver", "name": "Охотник на Секача", "desc": "Убить босса Секача", "boss": "cleaver"},
	{"id": "boss_boilermaster", "name": "Охотник на Котельщика", "desc": "Убить босса Котельщика", "boss": "boilermaster"},
	{"id": "boss_broodmother", "name": "Охотник на Матку", "desc": "Убить босса Матку", "boss": "broodmother"},
	{"id": "no_damage_wave", "name": "Неуязвимый", "desc": "Пройти волну (5-ю и дальше), не получив урона"},
	{"id": "revive_used", "name": "Второй шанс", "desc": "Использовать возрождение"},
	{"id": "medkit_master", "name": "Полевой медик", "desc": "Использовать 8 аптечек за один забег"},
	{"id": "crit_streak", "name": "Точный глаз", "desc": "5 критических выстрелов подряд"},
]

## Облики: id → {достижение, подпись, иконка предпросмотра, id спрайта}
const SKINS := {
	"hero_desert": {"ach": "wave_30", "name": "Пустынный облик", "icon": "icon.skin.hero_desert", "kind": "hero", "sprite": "hero.body.skin_desert"},
	"hero_night": {"ach": "wave_60", "name": "Ночной облик", "icon": "icon.skin.hero_night", "kind": "hero", "sprite": "hero.body.skin_night"},
	"weapon_gold": {"ach": "wave_100", "name": "Золочёное оружие", "icon": "icon.skin.weapon_gold", "kind": "weapon", "sprite": "gold"},
}
const GOLD_WEAPONS := ["pistol", "carbine", "shotgun"]
const RANK_WAVES := [0, 10, 30, 60, 100]          # порог лучшей волны для звания 1..5

static var base_dir_override := ""
static var _cache: Dictionary = {}
static var _loaded := false
static var pending_toasts: Array = []              # id достижений, ещё не показанных плашкой


static func _path() -> String:
	return SaveService.base_dir.path_join(FILE)


static func load_data() -> Dictionary:
	if _loaded:
		return _cache
	_cache = {"unlocked": {}}
	var path := _path()
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("unlocked", null)) == TYPE_DICTIONARY:
			_cache = parsed
	_loaded = true
	return _cache


static func reset_cache() -> void:
	_cache = {}
	_loaded = false
	pending_toasts.clear()


static func save() -> void:
	SaveService.write_json_atomic(FILE, JSON.stringify(load_data()), false)


static func is_unlocked(id: String) -> bool:
	return load_data().unlocked.has(id)


static func unlocked_count() -> int:
	return load_data().unlocked.size()


static func def_of(id: String) -> Dictionary:
	for d in DEFS:
		if d.id == id:
			return d
	return {}


## Выдать достижение один раз; возвращает true, если оно новое.
static func unlock(id: String) -> bool:
	if is_unlocked(id) or def_of(id).is_empty():
		return false
	load_data().unlocked[id] = int(Time.get_unix_time_from_system())
	pending_toasts.append(id)
	save()
	return true


static func on_wave_completed(wave: int, took_damage: bool) -> void:
	for d in DEFS:
		if d.has("wave") and wave >= int(d.wave):
			unlock(str(d.id))
	if wave >= 5 and not took_damage:
		unlock("no_damage_wave")


static func on_boss_killed(boss_id: String) -> void:
	unlock("boss_" + boss_id)


static func on_revive_used() -> void:
	unlock("revive_used")


static func on_medkits_used(count_this_run: int) -> void:
	if count_this_run >= 8:
		unlock("medkit_master")


static func on_crit_streak(streak: int) -> void:
	if streak >= 5:
		unlock("crit_streak")


## Звание по лучшей волне: 1..5.
static func rank_for(best_wave: int) -> int:
	var r := 1
	for i in RANK_WAVES.size():
		if best_wave >= RANK_WAVES[i]:
			r = i + 1
	if best_wave >= 130:
		r = 5
	return r


static func rank_name(r: int) -> String:
	return ["Новичок", "Боец", "Ветеран", "Мастер", "Легенда"][clampi(r, 1, 5) - 1]


# ---- облики --------------------------------------------------------------------
static func skin_unlocked(skin_id: String) -> bool:
	return SKINS.has(skin_id) and is_unlocked(str(SKINS[skin_id].ach))


## Выбранный облик героя: id спрайта атласа (без выбора или не открыт — обычный hero.body).
static func hero_body_id() -> String:
	var sel := str(Settings.data.get("hero_skin", ""))
	if sel != "" and skin_unlocked(sel) and AssetRegistry.file_exists(str(SKINS[sel].sprite)):
		return str(SKINS[sel].sprite)
	return "hero.body"


## Спрайт оружия с учётом золочёного облика (только pistol/carbine/shotgun).
static func weapon_sprite_id(base_id: String) -> String:
	if bool(Settings.data.get("weapon_skin_gold", false)) and skin_unlocked("weapon_gold"):
		var short := base_id.get_slice(".", 1)
		var sid := "weapon.%s.skin_gold" % short
		if short in GOLD_WEAPONS and AssetRegistry.file_exists(sid):
			return sid
	return base_id
