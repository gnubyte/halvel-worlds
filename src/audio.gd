extends RefCounted
class_name SFX

## Chiptune synthesizer. Music tracks and sound effects are rendered to
## AudioStreamWAV (16-bit PCM) from note sequences — no asset files.

const RATE := 22050

static func _freq(n: int) -> float:
	return 440.0 * pow(2.0, (n - 69) / 12.0)

# wave: 0 square, 1 triangle, 2 saw, 3 noise
static func _sample(wave: int, ph: float, seedv: int) -> float:
	match wave:
		0:
			return 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
		1:
			var t := fmod(ph, 1.0)
			return (2.0 * t - 1.0) if t < 0.5 else (1.0 - 2.0 * (t - 0.5)) * -1.0 + 0.0 if false else absf(2.0 * fmod(ph, 1.0) - 1.0) * 2.0 - 1.0
		2:
			return 2.0 * fmod(ph, 1.0) - 1.0
		_:
			var rng := RandomNumberGenerator.new()
			rng.seed = seedv + int(ph * 977.0)
			return rng.randf_range(-1.0, 1.0)

static func _env(i: int, n: int) -> float:
	var a: int = int(0.004 * RATE)
	var r: int = int(0.05 * RATE)
	if i < a:
		return float(i) / a
	if i > n - r:
		return maxf(0.0, float(n - i) / r)
	return 0.72 + 0.2 * sin(TAU * float(i % 500) / 500.0) * 0.0 + 0.1 * sin(float(i) * 0.001)

# events: {beat, dur, note, vol, wave, octshift}
static func _render(evts: Array, beats: float, bpm: float) -> AudioStreamWAV:
	var spb: float = 60.0 / bpm
	var total: int = int(beats * spb * RATE) + int(0.4 * RATE)
	var buf: PackedFloat32Array = []
	buf.resize(total)
	for e in evts:
		var start: int = int(e.beat * spb * RATE)
		var dur: int = int(e.dur * spb * RATE * 0.94)
		var f: float = _freq(int(e.note)) * pow(2.0, e.get("oct", 0))
		var v: float = e.get("vol", 0.5)
		var w: int = e.get("wave", 0)
		var sd: int = int(e.beat * 1000.0) + 7
		var ph := 0.0
		for i in dur:
			var idx: int = start + i
			if idx >= total:
				break
			ph += f / RATE
			buf[idx] += clampf(_sample(w, ph, sd) * _env(i, dur) * v, -1.0, 1.0)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in total:
		var s: int = int(clampf(buf[i], -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, s)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = total
	st.data = bytes
	return st

# ------------------------------------------------------------- music tracks
# n = midi (60 = C4); b = beat start; d = dur in beats. Rest via gap.
static func _mel(notes: Array, wave: int, vol: float, shift: int = 0) -> Array:
	var out: Array = []
	for x in notes:
		out.append({"beat": x[0], "dur": x[1], "note": x[2] + shift, "vol": vol, "wave": wave})
	return out

static func track(which: String) -> AudioStreamWAV:
	var evts: Array = []
	var beats := 16.0
	var bpm := 104.0
	match which:
		"title":
			bpm = 92.0
			beats = 16.0
			evts += _mel([
				[0.0, 1.0, 72], [1.0, 0.5, 74], [1.5, 0.5, 76], [2.0, 2.0, 77], [4.0, 1.0, 76], [5.0, 1.0, 72], [6.0, 2.0, 69],
				[8.0, 1.0, 72], [9.0, 0.5, 74], [9.5, 0.5, 76], [10.0, 2.0, 79], [12.0, 1.0, 77], [13.0, 1.0, 76], [14.0, 2.0, 72],
			], 0, 0.34)
			evts += _mel([
				[0.0, 2.0, 48], [2.0, 2.0, 45], [4.0, 2.0, 50], [6.0, 2.0, 41],
				[8.0, 2.0, 48], [10.0, 2.0, 53], [12.0, 2.0, 45], [14.0, 2.0, 43],
			], 2, 0.30, 0)
		"village":
			bpm = 116.0
			evts += _mel([
				[0.0, 0.5, 76], [0.5, 0.5, 79], [1.0, 1.0, 81], [2.0, 0.5, 79], [2.5, 0.5, 76], [3.0, 1.0, 74],
				[4.0, 0.5, 72], [4.5, 0.5, 74], [5.0, 1.0, 76], [6.0, 0.5, 74], [6.5, 0.5, 72], [7.0, 1.0, 69],
				[8.0, 0.5, 72], [8.5, 0.5, 76], [9.0, 1.0, 79], [10.0, 0.5, 81], [10.5, 0.5, 79], [11.0, 1.0, 76],
				[12.0, 0.5, 74], [12.5, 0.5, 76], [13.0, 1.0, 77], [14.0, 1.5, 72],
			], 1, 0.30)
			evts += _mel([
				[0.0, 1.0, 48], [1.0, 1.0, 52], [2.0, 1.0, 55], [3.0, 1.0, 52],
				[4.0, 1.0, 45], [5.0, 1.0, 48], [6.0, 1.0, 52], [7.0, 1.0, 45],
				[8.0, 1.0, 48], [9.0, 1.0, 55], [10.0, 1.0, 52], [11.0, 1.0, 48],
				[12.0, 1.0, 50], [13.0, 1.0, 53], [14.0, 1.0, 45], [15.0, 1.0, 48],
			], 0, 0.20)
		"forest":
			bpm = 100.0
			evts += _mel([
				[0.0, 1.5, 71], [2.0, 0.5, 74], [2.5, 0.5, 76], [3.0, 1.0, 71],
				[4.0, 1.5, 69], [6.0, 0.5, 72], [6.5, 0.5, 74], [7.0, 1.0, 76],
				[8.0, 1.5, 71], [10.0, 0.5, 74], [10.5, 0.5, 78], [11.0, 1.0, 79],
				[12.0, 1.0, 76], [13.0, 0.5, 74], [13.5, 0.5, 71], [14.0, 1.5, 69],
			], 1, 0.28)
			evts += _mel([
				[0.0, 2.0, 45], [2.0, 2.0, 47], [4.0, 2.0, 43], [6.0, 2.0, 45],
				[8.0, 2.0, 45], [10.0, 2.0, 50], [12.0, 2.0, 43], [14.0, 2.0, 45],
			], 2, 0.26)
			evts.append({"beat": 0.5, "dur": 0.3, "note": 95, "vol": 0.12, "wave": 0})
			evts.append({"beat": 8.5, "dur": 0.3, "note": 98, "vol": 0.12, "wave": 0})
		"cave":
			bpm = 88.0
			evts += _mel([
				[0.0, 2.0, 60], [3.0, 1.0, 63], [4.0, 2.0, 67], [7.0, 1.0, 65],
				[8.0, 2.0, 58], [11.0, 1.0, 62], [12.0, 2.0, 65], [15.0, 1.0, 63],
			], 0, 0.20)
			evts += _mel([
				[0.0, 3.0, 36], [4.0, 3.0, 31], [8.0, 3.0, 34], [12.0, 3.0, 36],
			], 2, 0.30)
			evts.append({"beat": 2.0, "dur": 1.5, "note": 84, "vol": 0.10, "wave": 3})
			evts.append({"beat": 10.0, "dur": 1.5, "note": 86, "vol": 0.10, "wave": 3})
		"mountain":
			bpm = 128.0
			evts += _mel([
				[0.0, 0.5, 64], [0.5, 0.5, 67], [1.0, 1.0, 71], [2.0, 0.5, 71], [2.5, 0.5, 69], [3.0, 1.0, 67],
				[4.0, 0.5, 71], [4.5, 0.5, 74], [5.0, 1.0, 76], [6.0, 1.5, 74],
				[8.0, 0.5, 72], [8.5, 0.5, 76], [9.0, 1.0, 79], [10.0, 0.5, 79], [10.5, 0.5, 77], [11.0, 1.0, 76],
				[12.0, 0.5, 74], [12.5, 0.5, 71], [13.0, 1.0, 67], [14.0, 1.5, 64],
			], 0, 0.30)
			evts += _mel([
				[0.0, 2.0, 40], [2.0, 2.0, 40], [4.0, 2.0, 45], [6.0, 2.0, 43],
				[8.0, 2.0, 48], [10.0, 2.0, 47], [12.0, 2.0, 43], [14.0, 2.0, 40],
			], 2, 0.30)
			evts.append({"beat": 0.0, "dur": 0.2, "note": 90, "vol": 0.14, "wave": 3})
			evts.append({"beat": 4.0, "dur": 0.2, "note": 90, "vol": 0.14, "wave": 3})
			evts.append({"beat": 8.0, "dur": 0.2, "note": 90, "vol": 0.14, "wave": 3})
			evts.append({"beat": 12.0, "dur": 0.2, "note": 90, "vol": 0.14, "wave": 3})
		"castle":
			bpm = 96.0
			evts += _mel([
				[0.0, 1.0, 57], [1.0, 1.0, 60], [2.0, 1.0, 64], [3.0, 1.0, 60],
				[4.0, 1.0, 57], [5.0, 1.0, 59], [6.0, 1.0, 62], [7.0, 2.0, 58],
				[9.0, 1.0, 60], [10.0, 1.0, 63], [11.0, 1.0, 65], [12.0, 1.0, 63],
				[13.0, 1.0, 59], [14.0, 1.0, 57], [15.0, 1.0, 56],
			], 0, 0.24)
			evts += _mel([
				[0.0, 4.0, 33], [4.0, 4.0, 35], [8.0, 4.0, 36], [12.0, 4.0, 32],
			], 2, 0.30)
			evts.append({"beat": 0.0, "dur": 1.0, "note": 45, "vol": 0.3, "wave": 3})
			evts.append({"beat": 4.0, "dur": 1.0, "note": 47, "vol": 0.3, "wave": 3})
			evts.append({"beat": 8.0, "dur": 1.0, "note": 48, "vol": 0.3, "wave": 3})
			evts.append({"beat": 12.0, "dur": 1.0, "note": 44, "vol": 0.3, "wave": 3})
		"battle":
			bpm = 140.0
			evts += _mel([
				[0.0, 0.5, 69], [0.5, 0.5, 69], [1.0, 1.0, 76], [2.0, 0.5, 74], [2.5, 0.5, 72], [3.0, 1.0, 69],
				[4.0, 0.5, 67], [4.5, 0.5, 69], [5.0, 1.0, 72], [6.0, 0.5, 74], [6.5, 0.5, 72], [7.0, 1.0, 69],
				[8.0, 1.5, 71], [9.5, 0.5, 74], [10.0, 1.0, 76], [11.0, 0.5, 74], [11.5, 0.5, 71], [12.0, 2.0, 69],
			], 0, 0.30)
			evts += _mel([
				[0.0, 1.0, 45], [1.0, 1.0, 45], [2.0, 1.0, 45], [3.0, 1.0, 52],
				[4.0, 1.0, 43], [5.0, 1.0, 43], [6.0, 1.0, 50], [7.0, 1.0, 43],
				[8.0, 1.0, 47], [9.0, 1.0, 47], [10.0, 1.0, 47], [11.0, 1.0, 54],
				[12.0, 1.0, 45], [13.0, 1.0, 45], [14.0, 1.0, 45], [15.0, 1.0, 52],
			], 2, 0.30)
			evts.append({"beat": 0.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 1.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 2.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 3.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 4.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 5.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 6.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 7.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 8.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 9.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 10.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 11.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 12.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 13.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 14.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
			evts.append({"beat": 15.0, "dur": 0.15, "note": 80, "vol": 0.2, "wave": 3})
		_:
			evts += _mel([[0.0, 2.0, 60], [2.0, 2.0, 64], [4.0, 2.0, 67], [6.0, 4.0, 72]], 0, 0.3)
	return _render(evts, beats, bpm)

# ---------------------------------------------------------------- one-shots
static func sfx(kind: String) -> AudioStreamWAV:
	var evts: Array = []
	match kind:
		"hit":
			evts = [{"beat": 0.0, "dur": 0.08, "note": 64, "vol": 0.5, "wave": 3},
				{"beat": 0.06, "dur": 0.10, "note": 52, "vol": 0.4, "wave": 2}]
		"swing":
			evts = [{"beat": 0.0, "dur": 0.09, "note": 90, "vol": 0.30, "wave": 3}]
		"hurt":
			evts = [{"beat": 0.0, "dur": 0.12, "note": 50, "vol": 0.45, "wave": 2},
				{"beat": 0.08, "dur": 0.12, "note": 43, "vol": 0.4, "wave": 2}]
		"pickup":
			evts = [{"beat": 0.0, "dur": 0.05, "note": 84, "vol": 0.35, "wave": 0},
				{"beat": 0.06, "dur": 0.05, "note": 88, "vol": 0.35, "wave": 0},
				{"beat": 0.12, "dur": 0.10, "note": 91, "vol": 0.35, "wave": 0}]
		"levelup":
			evts = [{"beat": 0.00, "dur": 0.09, "note": 72, "vol": 0.4, "wave": 0},
				{"beat": 0.10, "dur": 0.09, "note": 76, "vol": 0.4, "wave": 0},
				{"beat": 0.20, "dur": 0.09, "note": 79, "vol": 0.4, "wave": 0},
				{"beat": 0.30, "dur": 0.22, "note": 84, "vol": 0.4, "wave": 0}]
		"menu":
			evts = [{"beat": 0.0, "dur": 0.04, "note": 88, "vol": 0.25, "wave": 0}]
		"select":
			evts = [{"beat": 0.0, "dur": 0.07, "note": 81, "vol": 0.3, "wave": 1}]
		"chest":
			evts = [{"beat": 0.0, "dur": 0.08, "note": 55, "vol": 0.35, "wave": 2},
				{"beat": 0.09, "dur": 0.08, "note": 62, "vol": 0.35, "wave": 2},
				{"beat": 0.18, "dur": 0.14, "note": 79, "vol": 0.35, "wave": 0}]
		"door":
			evts = [{"beat": 0.0, "dur": 0.16, "note": 45, "vol": 0.4, "wave": 3},
				{"beat": 0.12, "dur": 0.10, "note": 57, "vol": 0.3, "wave": 1}]
		"talk":
			evts = [{"beat": 0.0, "dur": 0.05, "note": 76, "vol": 0.22, "wave": 1}]
		"battle_start":
			evts = [{"beat": 0.0, "dur": 0.10, "note": 45, "vol": 0.5, "wave": 3},
				{"beat": 0.12, "dur": 0.10, "note": 57, "vol": 0.5, "wave": 3},
				{"beat": 0.24, "dur": 0.20, "note": 64, "vol": 0.5, "wave": 3}]
		"victory":
			evts = [{"beat": 0.0, "dur": 0.12, "note": 72, "vol": 0.4, "wave": 0},
				{"beat": 0.13, "dur": 0.12, "note": 76, "vol": 0.4, "wave": 0},
				{"beat": 0.26, "dur": 0.12, "note": 79, "vol": 0.4, "wave": 0},
				{"beat": 0.39, "dur": 0.12, "note": 84, "vol": 0.4, "wave": 0},
				{"beat": 0.55, "dur": 0.45, "note": 88, "vol": 0.4, "wave": 0}]
		"defeat":
			evts = [{"beat": 0.0, "dur": 0.2, "note": 64, "vol": 0.4, "wave": 2},
				{"beat": 0.25, "dur": 0.2, "note": 57, "vol": 0.4, "wave": 2},
				{"beat": 0.5, "dur": 0.5, "note": 45, "vol": 0.4, "wave": 2}]
		"boss_roar":
			evts = [{"beat": 0.0, "dur": 0.5, "note": 36, "vol": 0.5, "wave": 3},
				{"beat": 0.2, "dur": 0.5, "note": 40, "vol": 0.4, "wave": 3}]
		_:
			evts = [{"beat": 0.0, "dur": 0.05, "note": 72, "vol": 0.3, "wave": 0}]
	return _render(evts, 1.2, 120.0)
