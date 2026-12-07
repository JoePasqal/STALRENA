extends Node
## Звук: процедурный синтез (шум через фильтр + огибающая + «удар»), без внешних файлов и сервисов.
## Если есть файл res://assets/audio/<id>.ogg|.wav|.mp3 — он используется вместо синтеза.
## Громкость эффектов и музыки — из настроек. Отсутствие звука не ломает сцены.

const RATE := 22050
const GUN_RATE := 32000        # выстрелы — выше частота: больше «верха» (треск), остальные звуки хватает 22 кГц
const MUSIC_RATE := 11025
const POOL := 14

var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_play := {}
var _music_player: AudioStreamPlayer
var _music_id := ""
var _music_cache := {}
var _rng := RandomNumberGenerator.new()

## Минимальный интервал между одинаковыми звуками (защита от «каши» при автоогне).
const THROTTLE := {"hit": 0.045, "hit_crit": 0.05, "flame": 0.11, "tele": 0.12, "enemy_die": 0.05, "shot_smg": 0.0, "shot_lmg": 0.0}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 4242
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	apply_volumes()


func apply_volumes() -> void:
	if _music_player == null:
		return
	var v: float = float(Settings.data.music_volume)
	_music_player.volume_db = linear_to_db(maxf(v * 0.55, 0.0001))
	if v <= 0.001 and _music_player.playing:
		_music_player.stream_paused = true
	elif _music_player.stream != null:
		_music_player.stream_paused = false
		if not _music_player.playing:
			_music_player.play()


# ---- синтез ---------------------------------------------------------------------
## layers: Array of {k: "noise"|"sine"|"square"|"tri", f0, f1, dur, vol, cutoff0, cutoff1, delay, decay}
func _render(layers: Array, rate: int = RATE, post: Dictionary = {}) -> AudioStreamWAV:
	var total := 0.0
	for l in layers:
		total = maxf(total, float(l.get("delay", 0.0)) + float(l.dur))
	total += float(post.get("tail", 0.0))                 # место под «комнату» (реверберацию)
	var n := int(rate * total) + 1
	var buf := PackedFloat32Array()
	buf.resize(n)
	for l in layers:
		var dur: float = l.dur
		var delay: float = l.get("delay", 0.0)
		var vol: float = l.get("vol", 0.5)
		var decay: float = l.get("decay", 4.0)
		var f0: float = l.get("f0", 440.0)
		var f1: float = l.get("f1", f0)
		var c0: float = l.get("cutoff0", 8000.0)
		var c1: float = l.get("cutoff1", c0)
		var kind: String = l.k
		var start := int(delay * rate)
		var cnt := int(dur * rate)
		var phase := 0.0
		var lp := 0.0
		var lp2 := 0.0
		var hp_cut: float = l.get("hp", 0.0)               # >0: высокочастотный срез (резкий «щелчок»/«треск» без гула)
		for i in cnt:
			var t := float(i) / cnt
			var env := exp(-decay * t) * (1.0 - t) * minf(1.0, float(i) / 40.0)       # короткая атака без щелчка
			var f := lerpf(f0, f1, t)
			phase += f / rate
			var v := 0.0
			match kind:
				"noise":
					var x := _rng.randf_range(-1.0, 1.0)
					var a := clampf(TAU * lerpf(c0, c1, t) / rate, 0.01, 0.95)    # однополюсный фильтр
					lp += a * (x - lp)
					v = lp * 2.2
					if hp_cut > 0.0:
						lp2 += clampf(TAU * hp_cut / rate, 0.005, 0.95) * (v - lp2)
						v = v - lp2
				"square": v = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				"tri": v = absf(fmod(phase, 1.0) * 4.0 - 2.0) - 1.0
				_: v = sin(TAU * phase)
			var idx := start + i
			if idx < n:
				buf[idx] += v * env * vol
	# пост-обработка: ранние отражения + затухающее эхо комнаты, мягкое насыщение (панч), нормировка пика
	var rv: float = post.get("reverb", 0.0)
	if rv > 0.0:
		var dry := buf.duplicate()
		var taps := [[0.017, 0.55], [0.029, 0.42], [0.047, 0.34], [0.071, 0.26], [0.103, 0.18]]
		var lpr := 0.0
		for tp in taps:
			var d := int(float(tp[0]) * float(post.get("room", 1.0)) * rate)
			var g: float = float(tp[1]) * rv
			for i in range(d, n):
				lpr += 0.45 * (dry[i - d] - lpr)                # отражения приглушённее прямого звука
				buf[i] += lpr * g
	var drive: float = post.get("drive", 1.0)
	var peak := 0.0
	for i in n:
		buf[i] = tanh(buf[i] * drive)
		peak = maxf(peak, absf(buf[i]))
	var target: float = post.get("peak", 0.0)
	if target > 0.0 and peak > 0.0001:
		var k := target / peak
		for i in n:
			buf[i] *= k
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var s := int(clampf(buf[i], -1.0, 1.0) * 32000.0)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	w.data = bytes
	return w


func _noise(dur: float, c0: float, c1: float, vol: float, decay: float = 5.0, delay: float = 0.0, hp: float = 0.0) -> Dictionary:
	return {"k": "noise", "dur": dur, "cutoff0": c0, "cutoff1": c1, "vol": vol, "decay": decay, "delay": delay, "hp": hp}


## Выстрел из четырёх слоёв: 1) «щелчок» капсюля (несколько мс, только верха), 2) «треск» пороховых газов (полоса 1–6 кГц),
## 3) «удар» корпуса оружия (качающийся тон вниз + нижний бас), 4) «хвост» — шум, уходящий в комнату, плюс отражения.
## Параметры задают характер оружия; variant меняет шум и чуть сдвигает высоты, чтобы подряд идущие выстрелы не звучали копией.
func _gun(p: Dictionary, variant: int) -> AudioStreamWAV:
	var j := 1.0 + 0.06 * float(variant % 3 - 1)            # ±6% к высотам по варианту
	var layers: Array = [
		_noise(0.006, 14000, 9000, 0.9, 6.0, 0.0, 3500),
		_noise(float(p.crack_dur), float(p.crack_hi) * j, float(p.crack_lo) * j, float(p.crack_vol), 6.5, 0.0, float(p.crack_hp)),
		_tone("sine", float(p.thump_f0) * j, float(p.thump_f1), float(p.thump_dur), float(p.thump_vol), 5.5),
		_tone("tri", float(p.thump_f0) * 0.55 * j, float(p.thump_f1) * 0.7, float(p.thump_dur) * 1.3, float(p.thump_vol) * 0.4, 5.0),
		_noise(float(p.tail_dur), float(p.tail_hi), 250, float(p.tail_vol), 4.2, 0.012, 120),
	]
	if p.has("extra"):
		layers.append_array(p.extra)
	_rng.seed = 9100 + variant * 77 + int(p.crack_dur * 10000.0)
	return _render(layers, GUN_RATE, {"drive": float(p.drive), "reverb": float(p.reverb), "room": float(p.get("room", 1.0)), "tail": float(p.reverb_tail), "peak": float(p.peak)})


const GUNS := {
	"shot_pistol": {"crack_dur": 0.035, "crack_hi": 7000, "crack_lo": 2400, "crack_hp": 1400, "crack_vol": 0.85, "thump_f0": 170, "thump_f1": 55, "thump_dur": 0.09, "thump_vol": 0.75, "tail_dur": 0.22, "tail_hi": 2200, "tail_vol": 0.32, "drive": 1.9, "reverb": 0.55, "reverb_tail": 0.12, "peak": 0.78},
	"shot_smg": {"crack_dur": 0.028, "crack_hi": 8500, "crack_lo": 3200, "crack_hp": 1800, "crack_vol": 0.8, "thump_f0": 210, "thump_f1": 85, "thump_dur": 0.05, "thump_vol": 0.55, "tail_dur": 0.11, "tail_hi": 2800, "tail_vol": 0.22, "drive": 1.7, "reverb": 0.35, "reverb_tail": 0.07, "peak": 0.6},
	"shot_carbine": {"crack_dur": 0.05, "crack_hi": 6200, "crack_lo": 1900, "crack_hp": 1000, "crack_vol": 0.95, "thump_f0": 140, "thump_f1": 45, "thump_dur": 0.12, "thump_vol": 0.85, "tail_dur": 0.3, "tail_hi": 1800, "tail_vol": 0.38, "drive": 2.1, "reverb": 0.65, "reverb_tail": 0.16, "peak": 0.86},
	"shot_lmg": {"crack_dur": 0.042, "crack_hi": 5200, "crack_lo": 1500, "crack_hp": 800, "crack_vol": 0.9, "thump_f0": 118, "thump_f1": 40, "thump_dur": 0.11, "thump_vol": 0.95, "tail_dur": 0.2, "tail_hi": 1500, "tail_vol": 0.3, "drive": 2.2, "reverb": 0.4, "reverb_tail": 0.1, "peak": 0.76},
	"shot_marksman": {"crack_dur": 0.032, "crack_hi": 10000, "crack_lo": 4200, "crack_hp": 2200, "crack_vol": 1.0, "thump_f0": 105, "thump_f1": 34, "thump_dur": 0.18, "thump_vol": 0.9, "tail_dur": 0.7, "tail_hi": 1700, "tail_vol": 0.42, "drive": 2.4, "reverb": 0.9, "room": 1.6, "reverb_tail": 0.35, "peak": 0.95},
	"shot_shotgun": {"crack_dur": 0.075, "crack_hi": 5200, "crack_lo": 1400, "crack_hp": 600, "crack_vol": 1.0, "thump_f0": 95, "thump_f1": 30, "thump_dur": 0.24, "thump_vol": 1.0, "tail_dur": 0.5, "tail_hi": 1400, "tail_vol": 0.5, "drive": 2.6, "reverb": 0.8, "room": 1.3, "reverb_tail": 0.25, "peak": 0.95,
		"extra": [{"k": "noise", "dur": 0.03, "cutoff0": 4500, "cutoff1": 1500, "vol": 0.4, "decay": 5.0, "delay": 0.34, "hp": 900}, {"k": "tri", "f0": 420, "f1": 180, "dur": 0.04, "vol": 0.28, "decay": 5.0, "delay": 0.34}]},
}


func _tone(kind: String, f0: float, f1: float, dur: float, vol: float, decay: float = 4.0, delay: float = 0.0) -> Dictionary:
	return {"k": kind, "f0": f0, "f1": f1, "dur": dur, "vol": vol, "decay": decay, "delay": delay}


func _make(id: String) -> AudioStreamWAV:
	match id:
		"shot_pistol", "shot_smg", "shot_carbine", "shot_shotgun", "shot_lmg", "shot_marksman": return _gun(GUNS[id], 0)
		"flame": return _render([_noise(0.14, 2500, 1200, 0.45, 3.0), _tone("sine", 70, 60, 0.12, 0.3, 3.0)])
		"hit": return _render([_noise(0.04, 5000, 1500, 0.55, 8.0)])
		"hit_crit": return _render([_noise(0.07, 8000, 2500, 0.7, 6.0), _tone("sine", 900, 500, 0.06, 0.4, 6.0)])
		"hurt": return _render([_noise(0.16, 1800, 300, 0.7, 4.0), _tone("sine", 160, 60, 0.18, 0.8, 4.0)])
		"enemy_die": return _render([_noise(0.22, 2200, 250, 0.6, 3.5), _tone("sine", 220, 60, 0.22, 0.5, 3.5)])
		"tele": return _render([_tone("square", 520, 700, 0.09, 0.22, 3.0), _tone("square", 700, 900, 0.09, 0.22, 3.0, 0.1)])
		"boss_tele": return _render([_tone("sine", 90, 55, 0.5, 0.9, 2.0), _noise(0.5, 900, 200, 0.5, 2.5)])
		"boss_roar": return _render([_tone("sine", 70, 38, 0.9, 0.9, 1.6), _noise(0.9, 1400, 180, 0.55, 2.0), _tone("tri", 110, 50, 0.9, 0.35, 2.0)])
		"explosion": return _render([_noise(0.6, 2600, 150, 1.0, 3.0), _tone("sine", 70, 30, 0.55, 0.95, 3.0)])
		"reload": return _render([_noise(0.03, 6000, 4000, 0.7, 6.0), _noise(0.04, 5000, 3000, 0.7, 6.0, 0.14), _tone("sine", 1400, 900, 0.03, 0.25, 6.0, 0.14)])
		"reload_done": return _render([_noise(0.05, 4500, 2500, 0.8, 5.0), _noise(0.04, 6000, 3500, 0.7, 6.0, 0.09), _tone("sine", 800, 500, 0.05, 0.25, 6.0, 0.09)])
		"empty": return _render([_noise(0.025, 7000, 5000, 0.55, 6.0)])
		"medkit": return _render([_tone("sine", 523, 523, 0.18, 0.45, 3.0), _tone("sine", 659, 659, 0.18, 0.45, 3.0, 0.11), _tone("sine", 784, 784, 0.3, 0.45, 3.0, 0.22)])
		"buy": return _render([_tone("sine", 1318, 1318, 0.22, 0.45, 4.0), _tone("sine", 1976, 1976, 0.3, 0.35, 4.5, 0.07)])
		"deny": return _render([_tone("square", 150, 110, 0.14, 0.35, 3.0), _tone("square", 120, 90, 0.14, 0.35, 3.0, 0.1)])
		"refresh": return _render([_noise(0.26, 1200, 7000, 0.4, 2.5), _tone("sine", 400, 900, 0.22, 0.2, 3.0)])
		"lock": return _render([_noise(0.03, 4000, 2000, 0.6, 7.0), _tone("sine", 600, 400, 0.05, 0.35, 6.0)])
		"levelup": return _render([_tone("tri", 392, 392, 0.14, 0.4, 3.0), _tone("tri", 494, 494, 0.14, 0.4, 3.0, 0.12), _tone("tri", 587, 587, 0.14, 0.4, 3.0, 0.24), _tone("tri", 784, 784, 0.4, 0.45, 2.5, 0.36)])
		"wave": return _render([_tone("tri", 110, 110, 0.5, 0.5, 2.0), _tone("tri", 165, 165, 0.5, 0.35, 2.0, 0.0)])
		"win": return _render([_tone("tri", 523, 523, 0.16, 0.4, 3.0), _tone("tri", 659, 659, 0.16, 0.4, 3.0, 0.14), _tone("tri", 784, 784, 0.16, 0.4, 3.0, 0.28), _tone("tri", 1047, 1047, 0.5, 0.45, 2.5, 0.42)])
		"lose": return _render([_tone("tri", 392, 392, 0.3, 0.45, 2.5), _tone("tri", 330, 330, 0.3, 0.45, 2.5, 0.28), _tone("tri", 262, 262, 0.3, 0.45, 2.5, 0.56), _tone("tri", 196, 196, 0.8, 0.5, 2.0, 0.84)])
		"flip": return _render([_noise(0.16, 1500, 6000, 0.35, 2.5), _tone("sine", 500, 800, 0.1, 0.12, 5.0)])
		"reveal": return _render([_tone("sine", 880, 880, 0.2, 0.3, 4.0), _tone("sine", 1320, 1320, 0.3, 0.2, 4.0, 0.06)])
		"case_open": return _render([_tone("tri", 140, 90, 0.35, 0.4, 3.0), _noise(0.4, 800, 5000, 0.3, 2.0), _tone("sine", 1046, 1046, 0.35, 0.3, 3.0, 0.3), _tone("sine", 1568, 1568, 0.45, 0.28, 3.0, 0.38)])
		# мажорные звуки бафов: светлые арпеджио C5-E5-G5-C6, колокольчики
		"pick_buff": return _render([_tone("tri", 523, 523, 0.16, 0.38, 3.0), _tone("tri", 659, 659, 0.16, 0.38, 3.0, 0.07), _tone("tri", 784, 784, 0.18, 0.38, 3.0, 0.14), _tone("sine", 1047, 1047, 0.4, 0.4, 2.5, 0.21)])
		"reveal_major": return _render([_tone("sine", 659, 659, 0.3, 0.26, 3.0), _tone("sine", 831, 831, 0.3, 0.2, 3.0, 0.0), _tone("sine", 988, 988, 0.35, 0.2, 3.0, 0.0)])
		"buff_done": return _render([_tone("tri", 523, 523, 0.14, 0.36, 3.0), _tone("tri", 659, 659, 0.14, 0.36, 3.0, 0.1), _tone("tri", 784, 784, 0.14, 0.36, 3.0, 0.2), _tone("sine", 1047, 1047, 0.7, 0.4, 2.0, 0.3), _tone("sine", 1319, 1319, 0.7, 0.28, 2.0, 0.3), _tone("sine", 1568, 1568, 0.7, 0.22, 2.0, 0.3)])
		# минорные звуки дебаффов: низкие, тяжёлые, малая терция/тритон
		"pick_debuff": return _render([_tone("tri", 220, 196, 0.22, 0.4, 2.5), _tone("tri", 262, 233, 0.22, 0.38, 2.5, 0.09), _tone("sine", 110, 82, 0.5, 0.5, 2.0, 0.15), _noise(0.4, 600, 150, 0.3, 3.0, 0.1)])
		"reveal_minor": return _render([_tone("sine", 330, 311, 0.35, 0.28, 3.0), _tone("sine", 392, 370, 0.35, 0.22, 3.0), _tone("sine", 466, 440, 0.35, 0.16, 3.0), _noise(0.25, 500, 200, 0.12, 4.0)])
		"curse_done": return _render([_tone("tri", 440, 440, 0.3, 0.4, 2.5), _tone("tri", 349, 349, 0.3, 0.4, 2.5, 0.26), _tone("tri", 294, 294, 0.3, 0.4, 2.5, 0.52), _tone("sine", 110, 98, 0.9, 0.5, 2.0, 0.78), _tone("sine", 131, 117, 0.9, 0.35, 2.0, 0.78)])
		"curse_open": return _render([_noise(0.5, 400, 1800, 0.35, 2.0), _tone("tri", 92, 70, 0.5, 0.5, 2.0), _tone("sine", 220, 208, 0.7, 0.3, 2.0, 0.4), _tone("sine", 262, 247, 0.7, 0.26, 2.0, 0.4), _noise(0.5, 1200, 300, 0.3, 3.0, 0.35)])
		"click": return _render([_tone("sine", 900, 700, 0.04, 0.3, 6.0)])
		"tutorial": return _render([_tone("sine", 880, 880, 0.12, 0.3, 4.0), _tone("sine", 1175, 1175, 0.2, 0.3, 4.0, 0.09)])
		"step_ok": return _render([_tone("sine", 660, 660, 0.1, 0.35, 4.0), _tone("sine", 990, 990, 0.2, 0.35, 4.0, 0.08)])
	return _render([_tone("sine", 400, 400, 0.05, 0.3, 5.0)])


# ---- музыка (короткие зацикленные дорожки, синтез) --------------------------------
func _music(id: String) -> AudioStreamWAV:
	if _music_cache.has(id):
		return _music_cache[id]
	var bpm := 84.0 if id == "shop" else 118.0
	var beat := 60.0 / bpm
	var bars := 4
	var dur := beat * 4.0 * bars
	var n := int(MUSIC_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	# аккордовая прогрессия Am F C G (корни в Гц)
	var roots := [110.0, 87.31, 130.81, 98.0]
	var thirds := [1.189, 1.26, 1.26, 1.26]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for bar in bars:
		var r: float = roots[bar]
		var th: float = thirds[bar]
		var t0 := bar * beat * 4.0
		if id == "shop":
			for note in [1.0, th, 1.5, 2.0]:
				_add_tone(buf, t0, beat * 4.0, r * note * 2.0, 0.07, "sine", true)
			_add_tone(buf, t0, beat * 4.0, r, 0.16, "sine", true)
		else:
			for b in 8:
				var tb := t0 + b * beat * 0.5
				_add_tone(buf, tb, beat * 0.45, r * (1.0 if b % 4 != 3 else 1.5), 0.17, "tri", false)       # пульсирующий бас
				_add_noise_tick(buf, tb + beat * 0.25, 0.035, 0.05, rng)                                  # хэт
			_add_noise_tick(buf, t0, 0.12, 0.25, rng)                                                       # «бочка»-шум
			_add_tone(buf, t0, beat * 4.0, r * 4.0, 0.035, "sine", true)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MUSIC_RATE
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var s := int(clampf(buf[i], -1.0, 1.0) * 26000.0)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	w.data = bytes
	_music_cache[id] = w
	return w


func _add_tone(buf: PackedFloat32Array, t0: float, dur: float, f: float, vol: float, kind: String, pad: bool) -> void:
	var s0 := int(t0 * MUSIC_RATE)
	var cnt := int(dur * MUSIC_RATE)
	for i in cnt:
		var idx := s0 + i
		if idx >= buf.size():
			break
		var t := float(i) / cnt
		var env := 1.0
		if pad:
			env = minf(t / 0.25, 1.0) * minf((1.0 - t) / 0.25, 1.0)      # мягкие вход/выход, без щелчков
		else:
			env = exp(-3.5 * t) * minf(1.0, float(i) / 30.0)
		var ph := f * float(i) / MUSIC_RATE
		var v := sin(TAU * ph) if kind == "sine" else (absf(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0)
		buf[idx] += v * env * vol


func _add_noise_tick(buf: PackedFloat32Array, t0: float, dur: float, vol: float, rng: RandomNumberGenerator) -> void:
	var s0 := int(t0 * MUSIC_RATE)
	var cnt := int(dur * MUSIC_RATE)
	var lp := 0.0
	for i in cnt:
		var idx := s0 + i
		if idx >= buf.size():
			break
		lp += 0.5 * (rng.randf_range(-1.0, 1.0) - lp)
		buf[idx] += lp * exp(-6.0 * float(i) / cnt) * vol


func music(id: String) -> void:
	if id == _music_id:
		return
	_music_id = id
	if id == "":
		_music_player.stop()
		return
	_music_player.stream = _load_override("music_" + id) if _load_override("music_" + id) != null else _music(id)
	_music_player.play()
	apply_volumes()


func _load_override(id: String) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var p := "res://assets/audio/%s.%s" % [id, ext]
		if ResourceLoader.exists(p):
			var s = load(p)
			if s is AudioStream:
				return s
	return null


func play(id: String, pitch: float = 1.0) -> void:
	var vol: float = float(Settings.data.sfx_volume)
	if vol <= 0.001 or _players.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var gap: float = THROTTLE.get(id, 0.0)
	if gap > 0.0 and now - float(_last_play.get(id, -10.0)) < gap:
		return
	_last_play[id] = now
	var key := id
	if GUNS.has(id):
		key = "%s#%d" % [id, _rng.randi() % 3]             # три варианта выстрела: подряд идущие не звучат копией
	if not _cache.has(key):
		var ov := _load_override(id)
		if ov != null:
			_cache[key] = ov
		elif GUNS.has(id):
			_cache[key] = _gun(GUNS[id], int(key.get_slice("#", 1)))
		else:
			_cache[key] = _make(id)
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _cache[key]
	p.pitch_scale = pitch * _rng.randf_range(0.96, 1.04)
	p.volume_db = linear_to_db(vol)
	p.play()


## Заранее собрать звуки боя и интерфейса, но не одним рывком: очередь разбирается в _process с бюджетом ~5 мс на кадр,
## чтобы загрузка сцены не «замирала» (особенно на телефоне). Звук, нужный раньше очереди, синтезируется при первом play().
var _warm_queue: Array = []


func warmup() -> void:
	for id in ["shot_pistol", "shot_smg", "shot_carbine", "shot_shotgun", "shot_lmg", "shot_marksman", "hit", "hurt", "enemy_die", "tele", "reload", "reload_done", "medkit", "buy", "deny", "wave", "win", "lose", "click", "flip", "reveal", "reveal_major", "reveal_minor", "pick_buff", "pick_debuff", "case_open", "curse_open", "buff_done", "curse_done", "explosion", "levelup", "empty"]:
		if GUNS.has(id):
			for v in 3:
				_warm_queue.append(["%s#%d" % [id, v], id, v])
		else:
			_warm_queue.append([id, id, -1])


## Дособрать очередь немедленно (тесты с замером времени анимаций, экран загрузки).
func finish_warmup() -> void:
	while not _warm_queue.is_empty():
		_warm_step(1000000000)


func _process(_delta: float) -> void:
	_warm_step(5000)


func _warm_step(budget_us: int) -> void:
	if _warm_queue.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while not _warm_queue.is_empty() and Time.get_ticks_usec() - t0 < budget_us:
		var it: Array = _warm_queue.pop_front()
		if _cache.has(it[0]):
			continue
		_cache[it[0]] = _gun(GUNS[it[1]], int(it[2])) if int(it[2]) >= 0 else _make(str(it[1]))