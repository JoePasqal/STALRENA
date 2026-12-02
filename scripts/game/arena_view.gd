class_name ArenaView
extends Node2D
## Пол, вода и границы арены. Одна текстура на пол (бесшовная, 512×512, через AssetRegistry).

var model: ArenaModel
var floor_id := "floor.sawmill"
var tint := Color(1, 1, 1)
var _tex: Texture2D
var _marks: Array = []
var _decals: Array = []
var _water_nodes: Array = []
var _blotches: Array = []
var _tex_variants: Array = []      # A/B/C плитки пола одной локации (края совместимы; без поворотов и отражений)
var _tile_seed := 0
var _overlays: Array = []          # редкие прозрачные наложения пола: {pos, id, a}


func setup(m: ArenaModel, location_id: String, p_tint: Color, seed_v: int) -> void:
	model = m
	floor_id = "floor." + location_id
	tint = p_tint
	_tex = AssetRegistry.get_texture(floor_id)
	_tex_variants = [_tex]
	for suf in ["_b", "_c"]:
		if AssetRegistry.file_exists(floor_id + suf):
			_tex_variants.append(AssetRegistry.get_texture(floor_id + suf))
	_tile_seed = seed_v
	z_index = -20
	_marks.clear()
	_decals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var area_k := m.size.x * m.size.y / 1600000.0
	for i in int(70 * area_k):
		_marks.append([Vector2(rng.randf_range(20, m.size.x - 20), rng.randf_range(20, m.size.y - 20)), rng.randf_range(10, 40), rng.randf_range(0, TAU)])
	# декали по локации (код, без файлов): пятна, трещины, камешки; опилки / масло / ил
	for i in int(95 * area_k):
		var p := Vector2(rng.randf_range(30, m.size.x - 30), rng.randf_range(30, m.size.y - 30))
		if not m.is_point_free(p, 10.0):
			continue
		var kind := rng.randi() % 4
		var col := Color(0, 0, 0, 0.14)
		match location_id:
			"sawmill": col = [Color(0.85, 0.72, 0.5, 0.20), Color(0.1, 0.07, 0.04, 0.16), Color(0.7, 0.55, 0.35, 0.16), Color(0, 0, 0, 0.12)][kind]
			"pumping": col = [Color(0.05, 0.05, 0.07, 0.25), Color(0.4, 0.3, 0.2, 0.14), Color(0.02, 0.02, 0.03, 0.22), Color(0.55, 0.55, 0.55, 0.12)][kind]
			"flooded": col = [Color(0.12, 0.16, 0.08, 0.28), Color(0.2, 0.25, 0.12, 0.2), Color(0.05, 0.08, 0.05, 0.25), Color(0.3, 0.32, 0.2, 0.14)][kind]
		_decals.append({"p": p, "rx": rng.randf_range(14, 60), "ry": rng.randf_range(8, 34), "a": rng.randf() * PI, "col": col, "crack": kind == 3 and rng.randf() < 0.6, "seed": rng.randi()})
	_overlays.clear()
	for i in int(3 * area_k):
		var oid := "floor.overlay_stain" if rng.randf() < 0.55 else "floor.overlay_wear"
		if AssetRegistry.file_exists(oid):
			_overlays.append({"pos": Vector2(rng.randf_range(0.0, m.size.x), rng.randf_range(0.0, m.size.y)), "id": oid, "a": rng.randf_range(0.2, 0.35)})
	_blotches.clear()
	for i in int(16 * area_k):
		var warm := rng.randf() < 0.5
		_blotches.append([Vector2(rng.randf_range(0, m.size.x), rng.randf_range(0, m.size.y)), rng.randf_range(160.0, 340.0), Color(0.0, 0.0, 0.0, 0.07) if warm else Color(1.0, 0.95, 0.8, 0.035)])
	for c in _water_nodes:
		c.queue_free()
	_water_nodes.clear()
	if floor_id == "floor.flooded" and AssetRegistry.file_exists("water.flooded"):
		for i in m.water.size():
			var wp := WaterPatch.new()
			add_child(wp)
			wp.setup(m.water[i], seed_v + i * 31)
			_water_nodes.append(wp)
		if AssetRegistry.file_exists("prop.reeds"):
			var rd := ReedsDecor.new()
			add_child(rd)
			rd.setup(m.water, seed_v)
			_water_nodes.append(rd)
	queue_redraw()


func _draw() -> void:
	if model == null:
		return
	var sz := model.size
	var ts := _tex.get_size()
	var y := 0.0
	while y < sz.y:
		var x := 0.0
		while x < sz.x:
			var w := minf(ts.x, sz.x - x)
			var h := minf(ts.y, sz.y - y)
			var vi := absi(hash(Vector3i(int(x / ts.x), int(y / ts.y), _tile_seed))) % _tex_variants.size()
			draw_texture_rect_region(_tex_variants[vi], Rect2(x, y, w, h), Rect2(0, 0, w, h), tint)
			x += ts.x
		y += ts.y
	# наложения пола (партия 7): тёмные пятна и светлая потёртость, редко и со смещением
	for ov in _overlays:
		var ot := AssetRegistry.get_texture(str(ov.id))
		var opv := AssetRegistry.get_pivot(str(ov.id))
		draw_texture(ot, ov.pos - opv, Color(tint.r, tint.g, tint.b, float(ov.a) * 0.8))
	# крупные мягкие пятна света/тени: ломают повтор плитки пола на большой арене
	for bl in _blotches:
		for ring in 4:
			var rr: float = float(bl[1]) * (1.0 - ring * 0.2)
			var bc: Color = bl[2]
			bc.a *= 0.5
			draw_circle(bl[0], rr, bc)
	# мелкие пятна/трещины — только для разнообразия, без собственного света
	for m in _marks:
		var p: Vector2 = m[0]
		var l: float = m[1]
		var a: float = m[2]
		draw_line(p, p + Vector2(cos(a), sin(a)) * l, Color(0, 0, 0, 0.12), 2.0)
	for d in _decals:
		var pts := PackedVector2Array()
		for i in 18:
			var t := TAU * i / 18.0
			var q := Vector2(cos(t) * d.rx, sin(t) * d.ry).rotated(d.a)
			pts.append(d.p + q)
		draw_colored_polygon(pts, d.col)
		if d.crack:
			var cr := RandomNumberGenerator.new()
			cr.seed = d.seed
			var pos: Vector2 = d.p
			for s in 6:
				var np: Vector2 = pos + Vector2.from_angle(cr.randf() * TAU) * cr.randf_range(10, 26)
				draw_line(pos, np, Color(0, 0, 0, 0.3), 1.5)
				pos = np
	var water_art := AssetRegistry.file_exists("water.flooded")
	for w in model.water:
		if water_art:
			continue
		draw_rect(w, Color(0.16, 0.3, 0.34, 0.62))
		draw_rect(w, Color(0.45, 0.65, 0.7, 0.55), false, 3.0)
		var yy := w.position.y + 18.0
		while yy < w.end.y - 6.0:
			draw_line(Vector2(w.position.x + 14, yy), Vector2(w.end.x - 14, yy), Color(0.6, 0.8, 0.85, 0.16), 2.0)
			yy += 26.0
	# декор без коллизии: паровые клапаны у слотов опасностей (Насосная), камыш по краям воды (Двор)
	if floor_id == "floor.pumping":
		# паровые выходы: решётка в полу (вместо одиноко стоящего клапана, который «висел в воздухе»)
		for sl in model.hazard_slots:
			var c := Vector2(sl.x, sl.y)
			draw_circle(c, 30.0, Color(0.03, 0.03, 0.04, 0.55))
			draw_arc(c, 30.0, 0.0, TAU, 28, Color(0.35, 0.3, 0.25, 0.8), 3.0)
			for k in range(-2, 3):
				var hw := 24.0 * cos(asin(k * 0.18))
				draw_line(c + Vector2(-hw, k * 9.0), c + Vector2(hw, k * 9.0), Color(0.3, 0.27, 0.24, 0.8), 2.0)
	# граница арены
	var b := 60.0
	var dark := Color(0.04, 0.045, 0.04, 1)
	draw_rect(Rect2(-b, -b, sz.x + b * 2, b), dark)
	draw_rect(Rect2(-b, sz.y, sz.x + b * 2, b), dark)
	draw_rect(Rect2(-b, 0, b, sz.y), dark)
	draw_rect(Rect2(sz.x, 0, b, sz.y), dark)
	draw_rect(Rect2(0, 0, sz.x, sz.y), Color(0.7, 0.6, 0.4, 0.55), false, 4.0)
