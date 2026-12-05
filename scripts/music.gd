extends Node
## Procedural theme soundtrack (autoload "Music").
## One looping track for the menus and one per regional stage, plus win/lose stingers.
## Everything is synthesised in code (gamelan/kulintang-flavoured pentatonic loops),
## so there are no audio assets. Tracks render on a worker thread at startup.

var _rate := 22050   # 11025 on web (cheaper to synthesise)
const BASE_DB := -13.0

# scale = semitone offsets, root = Hz, bpm, perc = soft hand-drum ticks, seed = melody seed.
const TRACKS := {
	"menu":   {"scale": [0, 2, 5, 7, 9],  "root": 220.0, "bpm": 84.0,  "perc": false, "seed": 11},
	"stage0": {"scale": [0, 1, 3, 7, 8],  "root": 247.0, "bpm": 100.0, "perc": true,  "seed": 21},
	"stage1": {"scale": [0, 2, 3, 7, 8],  "root": 196.0, "bpm": 92.0,  "perc": true,  "seed": 31},
	"stage2": {"scale": [0, 2, 4, 7, 9],  "root": 262.0, "bpm": 118.0, "perc": true,  "seed": 41},
	"stage3": {"scale": [0, 2, 3, 7, 8],  "root": 220.0, "bpm": 108.0, "perc": true,  "seed": 51},
	"stage4": {"scale": [0, 3, 5, 7, 10], "root": 233.0, "bpm": 96.0,  "perc": true,  "seed": 61},
}

var _music: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _streams := {}          # name -> AudioStreamWAV, filled by the worker thread
var _mutex := Mutex.new()
var _thread: Thread
var _want := ""             # track the game wants playing
var _playing := ""          # track actually playing
var _tween: Tween
var _notes := {}            # note cache; touched only by the render thread
var _lazy := false          # no threads: tracks render on demand on the main thread

func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.volume_db = BASE_DB
	add_child(_music)
	_sting = AudioStreamPlayer.new()
	_sting.volume_db = -6.0
	add_child(_sting)
	var web := OS.has_feature("web")
	if web:
		_rate = 11025
	if not web or OS.has_feature("threads"):
		_thread = Thread.new()
		_thread.start(_render_all)
	else:
		_lazy = true             # single-threaded web build: render on demand
		_render_lazy("menu")

func _exit_tree() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()

func _process(_delta: float) -> void:
	_music.stream_paused = not App.sound_on

# ------------------------------------------------------------------ public API
## Start (or keep) a looping track: "menu" or "stage0".."stage4". No-op if already playing.
func play(track: String) -> void:
	_want = track
	if _playing == track and _music.playing:
		return
	_mutex.lock()
	var s: AudioStreamWAV = _streams.get(track)
	_mutex.unlock()
	if s != null:
		_start(track, s)
	elif _lazy:
		_render_lazy(track)

## Stop the loop and play a one-shot jingle: "win" or "lose".
func stinger(kind: String) -> void:
	stop()
	if not App.sound_on:
		return
	_mutex.lock()
	var s: AudioStreamWAV = _streams.get(kind)
	_mutex.unlock()
	if s == null and _lazy:
		await _render_lazy(kind)
		_mutex.lock()
		s = _streams.get(kind)
		_mutex.unlock()
	if s != null:
		_sting.stream = s
		_sting.play()

func stop() -> void:
	_want = ""
	_playing = ""
	if _tween != null:
		_tween.kill()
	if _music.playing:
		_tween = create_tween()
		_tween.tween_property(_music, "volume_db", -60.0, 0.35)
		_tween.tween_callback(_music.stop)

# ------------------------------------------------------------------ playback
func _start(track: String, s: AudioStreamWAV) -> void:
	if _tween != null:
		_tween.kill()
	_playing = track
	_sting.stop()
	_music.stream = s
	_music.volume_db = -60.0
	_music.play()
	_tween = create_tween()
	_tween.tween_property(_music, "volume_db", BASE_DB, 0.8)

func _on_rendered(track: String, s: AudioStreamWAV) -> void:
	if _want == track and _playing != track:
		_start(track, s)

# ------------------------------------------------------------------ rendering
func _render_all() -> void:
	var order: Array = ["menu", "stage0", "stage1", "stage2", "stage3", "stage4"]
	for t in order:
		_store(t, _render_loop(TRACKS[t]))
	_store("win", _render_sting(true))
	_store("lose", _render_sting(false))

## No threads: render just the track asked for, after one frame so the screen transition
## has started (the fade hides the short stall). Already-rendered tracks are skipped.
func _render_lazy(track: String) -> void:
	await get_tree().process_frame
	_mutex.lock()
	var have := _streams.has(track)
	_mutex.unlock()
	if have:
		return
	if TRACKS.has(track):
		_store(track, _render_loop(TRACKS[track]))
	else:
		_store(track, _render_sting(track == "win"))

func _store(track: String, s: AudioStreamWAV) -> void:
	_mutex.lock()
	_streams[track] = s
	_mutex.unlock()
	_on_rendered.call_deferred(track, s)

func _hz(root: float, semis: int) -> float:
	return root * pow(2.0, semis / 12.0)

## Add a metallic, gamelan-like struck tone. Index wraps so loop tails fold back to the start.
func _bell(buf: PackedFloat32Array, start: int, freq: float, dur: float, amp: float, decay: float, wrap: bool) -> void:
	var note := _note(freq, dur, decay)
	var size := buf.size()
	for i in note.size():
		var idx := start + i
		if idx >= size:
			if not wrap:
				break
			idx %= size
		buf[idx] += note[i] * amp

## Unit-amplitude note, cached (the motif repeats). Cut where the decay is inaudible.
func _note(freq: float, dur: float, decay: float) -> PackedFloat32Array:
	var key := "%.2f_%.2f_%.2f" % [freq, dur, decay]
	if _notes.has(key):
		return _notes[key]
	var n := int(minf(dur, 5.5 / decay) * _rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var w1 := freq * TAU / _rate
	var w2 := w1 * 2.76
	var k := decay / _rate
	for i in n:
		var env := exp(-float(i) * k) * minf(1.0, float(i) / 60.0)
		out[i] = (sin(w1 * i) + 0.35 * sin(w2 * i)) * env
	_notes[key] = out
	return out

func _tick(buf: PackedFloat32Array, start: int, amp: float, rng: RandomNumberGenerator) -> void:
	var n := int(0.05 * _rate)
	for i in n:
		var idx := (start + i) % buf.size()
		buf[idx] += (rng.randf() * 2.0 - 1.0) * exp(-float(i) / n * 7.0) * amp

func _to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var peak := 0.001
	for v in buf:
		peak = maxf(peak, absf(v))
	var gain := 0.85 / peak
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = _rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w

func _render_loop(cfg: Dictionary) -> AudioStreamWAV:
	_notes.clear()   # cached notes only repeat within one track
	var scale: Array = cfg["scale"]
	var root: float = cfg["root"]
	var step_s: float = 30.0 / float(cfg["bpm"])   # one eighth note
	var steps := 64                                  # 8 bars of 8 eighths
	var step_n := int(step_s * _rate)
	var buf := PackedFloat32Array()
	buf.resize(step_n * steps)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])

	# Two-bar motif (16 steps) of scale degrees, -1 = rest; repeated with a varied ending.
	var motif: Array = []
	var deg := 2
	for s in 16:
		if s % 8 == 0 or rng.randf() < 0.62:
			deg = clampi(deg + rng.randi_range(-2, 2), 0, scale.size() * 2 - 1)
			motif.append(deg)
		else:
			motif.append(-1)
	for rep in 4:
		for s in 16:
			var d: int = motif[s]
			if rep == 3 and s >= 12:   # cadence: walk down to the root
				d = maxi(0, 4 - (s - 12) * 2) if s % 2 == 0 else -1
			if d < 0:
				continue
			var semis: int = int(scale[d % scale.size()]) + 12 * (d / scale.size())
			var accent := 1.0 if s % 4 == 0 else 0.7
			_bell(buf, (rep * 16 + s) * step_n, _hz(root * 2.0, semis), 1.1, 0.34 * accent, 3.6, true)

	# Soft arpeggio shimmer an octave up on offbeats (kulintang-like).
	for s in range(1, steps, 2):
		if rng.randf() < 0.45:
			var semis2: int = int(scale[rng.randi_range(0, scale.size() - 1)])
			_bell(buf, s * step_n, _hz(root * 4.0, semis2), 0.5, 0.1, 6.0, true)

	# Bass: root on each bar start, a scale tone on the third beat; gong every four bars.
	for bar in 8:
		_bell(buf, bar * 8 * step_n, root * 0.5, step_s * 4.0, 0.45, 1.6, true)
		_bell(buf, (bar * 8 + 4) * step_n, _hz(root * 0.5, int(scale[2])), step_s * 3.0, 0.3, 2.0, true)
	for g in [0, 32]:
		_bell(buf, g * step_n, root * 0.25, step_s * 14.0, 0.5, 0.9, true)

	if cfg["perc"]:
		for s in steps:
			if s % 4 == 2:
				_tick(buf, s * step_n, 0.16, rng)
			elif s % 8 == 0:
				_tick(buf, s * step_n, 0.1, rng)
	return _to_wav(buf, true)

func _render_sting(win: bool) -> AudioStreamWAV:
	var root := 262.0
	var scale := [0, 4, 7, 12, 16] if win else [12, 7, 3, 0]
	var gap := 0.14 if win else 0.3
	var total := int((gap * scale.size() + 1.8) * _rate)
	var buf := PackedFloat32Array()
	buf.resize(total)
	for i in scale.size():
		_bell(buf, int(i * gap * _rate), _hz(root * (2.0 if win else 1.0), scale[i]), 1.4, 0.4, 2.6 if win else 1.8, false)
	return _to_wav(buf, false)
