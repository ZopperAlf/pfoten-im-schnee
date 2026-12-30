extends Node
## Autoload: Prozedurale Musik-Box-Melodie, dynamisches Fahr-/Wind-Ambience & Charakter-SFX.

const MIX_RATE := 22050
const POOL_SIZE := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

var _music_player: AudioStreamPlayer
var _glide_player: AudioStreamPlayer
var _ice_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer

var _race_ambience_active: bool = false
var _bell_timer: float = 0.0

func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_build_sounds()

	# Warme, entspannte Winter-Celesta-Musik (G-Dur / e-Moll mit Pad & sanftem Hall)
	_music_player = AudioStreamPlayer.new()
	_music_player.stream = _make_winter_music_loop()
	_music_player.volume_db = -13.5
	add_child(_music_player)

	# Dynamische Ambience-Loops für das Rennen
	_glide_player = AudioStreamPlayer.new()
	_glide_player.stream = _make_filtered_noise_loop(1.4, 0.16, 0.18)
	_glide_player.volume_db = -60.0
	add_child(_glide_player)

	_ice_player = AudioStreamPlayer.new()
	_ice_player.stream = _make_filtered_noise_loop(1.1, 0.14, 0.62)
	_ice_player.volume_db = -60.0
	add_child(_ice_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.stream = _make_wind_loop(2.4, 0.18)
	_wind_player.volume_db = -60.0
	add_child(_wind_player)

	sync_mute()

func sync_mute() -> void:
	if GameData.muted:
		_music_player.stop()
		_glide_player.stop()
		_ice_player.stop()
		_wind_player.stop()
	else:
		if GameData.music_enabled:
			if not _music_player.playing:
				_music_player.play()
		else:
			_music_player.stop()
		if _race_ambience_active:
			_ensure_ambience_playing()

func start_race_ambience() -> void:
	_race_ambience_active = true
	_bell_timer = 0.35
	_music_player.volume_db = -16.5
	if not GameData.muted:
		if GameData.music_enabled and not _music_player.playing:
			_music_player.play()
		_ensure_ambience_playing()

func stop_race_ambience() -> void:
	_race_ambience_active = false
	_glide_player.stop()
	_ice_player.stop()
	_wind_player.stop()
	_music_player.volume_db = -13.5

func _ensure_ambience_playing() -> void:
	if not _glide_player.playing:
		_glide_player.play()
	if not _ice_player.playing:
		_ice_player.play()
	if not _wind_player.playing:
		_wind_player.play()

func update_race_ambience(delta: float, speed: float, on_ice: bool, wind_strength: float, is_pushing: bool) -> void:
	if GameData.muted or not _race_ambience_active:
		return
	_ensure_ambience_playing()
	var spd_norm: float = clampf((speed - 100.0) / 360.0, 0.0, 1.0)
	_glide_player.volume_db = lerpf(-34.0, -17.0, spd_norm) - (6.0 if on_ice else 0.0)
	_glide_player.pitch_scale = lerpf(0.82, 1.25, spd_norm)
	_ice_player.volume_db = lerpf(-36.0, -18.0, spd_norm) if on_ice else -60.0
	_wind_player.volume_db = lerpf(-44.0, -16.0, clampf(wind_strength, 0.0, 1.2) / 1.2)

	# Rhythmische Schlittenglöckchen
	_bell_timer -= delta
	if _bell_timer <= 0.0:
		_bell_timer = lerpf(0.62, 0.28, spd_norm) if not is_pushing else maxf(0.22, lerpf(0.45, 0.22, spd_norm))
		play("bell", -19.0 + spd_norm * 5.0, randf_range(0.95, 1.12))

func play(sound_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if GameData.muted:
		return
	if not _streams.has(sound_name):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stop()
	p.stream = _streams[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()

func play_bark(dog_id: String) -> void:
	var pitch: float = 1.0
	match dog_id:
		"koda": pitch = 0.72
		"nala": pitch = 0.88
		"mina": pitch = 1.02
		"flocke": pitch = 1.10
		"yuki": pitch = 1.22
		"brezel": pitch = 1.42
	play("bark", -8.0, pitch * randf_range(0.97, 1.03))

func _build_sounds() -> void:
	_streams["ui_click"] = _make_tones([{"f": 620.0, "d": 0.045, "w": "sine", "a": 0.35}])
	_streams["lane"] = _make_noise_whoosh(0.09, 0.22)
	_streams["brake"] = _make_noise_whoosh(0.16, 0.30)
	_streams["brush"] = _make_noise_whoosh(0.24, 0.19)
	_streams["feed"] = _make_tones([
		{"f": 420.0, "d": 0.04, "w": "triangle", "a": 0.32},
		{"f": 560.0, "d": 0.045, "w": "triangle", "a": 0.30},
		{"f": 700.0, "d": 0.075, "w": "sine", "a": 0.30},
	])
	_streams["rest"] = _make_tones([
		{"f": 523.25, "d": 0.10, "w": "sine", "a": 0.24},
		{"f": 392.00, "d": 0.20, "w": "sine", "a": 0.22},
	])
	_streams["bell"] = _make_chord([2093.0, 2637.0, 3136.0], 0.14, 0.09)
	_streams["bark"] = _make_bark_wave()
	_streams["coin"] = _make_tones([
		{"f": 880.0, "d": 0.06, "w": "sine", "a": 0.32},
		{"f": 1318.5, "d": 0.11, "w": "sine", "a": 0.28},
	])
	_streams["treat"] = _make_tones([
		{"f": 523.25, "d": 0.055, "w": "triangle", "a": 0.35},
		{"f": 659.25, "d": 0.055, "w": "triangle", "a": 0.35},
		{"f": 783.99, "d": 0.09, "w": "sine", "a": 0.3},
	])
	_streams["cheer_good"] = _make_tones([
		{"f": 698.46, "d": 0.08, "w": "sine", "a": 0.3},
		{"f": 880.0, "d": 0.12, "w": "sine", "a": 0.28},
	])
	_streams["cheer_perfect"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.28, 0.16)
	_streams["cheer_miss"] = _make_tones([{"f": 210.0, "d": 0.075, "w": "triangle", "a": 0.22}])
	_streams["skill"] = _make_tones([
		{"f": 587.33, "d": 0.07, "w": "triangle", "a": 0.34},
		{"f": 783.99, "d": 0.07, "w": "triangle", "a": 0.34},
		{"f": 1174.66, "d": 0.18, "w": "sine", "a": 0.32},
	])
	_streams["gate"] = _make_tones([
		{"f": 659.25, "d": 0.07, "w": "sine", "a": 0.32},
		{"f": 987.77, "d": 0.09, "w": "sine", "a": 0.32},
		{"f": 1318.5, "d": 0.16, "w": "sine", "a": 0.28},
	])
	_streams["hit"] = _make_sweep(170.0, 72.0, 0.16, 0.42)
	_streams["unlock"] = _make_tones([
		{"f": 523.25, "d": 0.08, "w": "triangle", "a": 0.32},
		{"f": 659.25, "d": 0.08, "w": "triangle", "a": 0.32},
		{"f": 783.99, "d": 0.08, "w": "triangle", "a": 0.32},
		{"f": 1046.5, "d": 0.26, "w": "sine", "a": 0.34},
	])
	_streams["finish"] = _make_tones([
		{"f": 523.25, "d": 0.10, "w": "triangle", "a": 0.34},
		{"f": 659.25, "d": 0.10, "w": "triangle", "a": 0.34},
		{"f": 783.99, "d": 0.10, "w": "triangle", "a": 0.34},
		{"f": 1046.5, "d": 0.13, "w": "sine", "a": 0.36},
		{"f": 783.99, "d": 0.09, "w": "sine", "a": 0.28},
		{"f": 1046.5, "d": 0.12, "w": "sine", "a": 0.34},
		{"f": 1318.5, "d": 0.38, "w": "sine", "a": 0.36},
	])
	_streams["rhythm_warn"] = _make_tones([
		{"f": 659.25, "d": 0.09, "w": "sine", "a": 0.30},
		{"f": 830.61, "d": 0.16, "w": "sine", "a": 0.32},
	])
	_streams["rhythm_start"] = _make_tones([
		{"f": 523.25, "d": 0.065, "w": "triangle", "a": 0.34},
		{"f": 659.25, "d": 0.065, "w": "triangle", "a": 0.34},
		{"f": 783.99, "d": 0.065, "w": "triangle", "a": 0.34},
		{"f": 1046.5, "d": 0.18, "w": "sine", "a": 0.36},
	])
	_streams["beat_tick"] = _make_tones([{"f": 440.0, "d": 0.04, "w": "triangle", "a": 0.28}])
	_streams["beat_cue"] = _make_chord([783.99, 1174.66], 0.12, 0.22)
	_streams["rhythm_win"] = _make_tones([
		{"f": 659.25, "d": 0.075, "w": "triangle", "a": 0.34},
		{"f": 783.99, "d": 0.075, "w": "triangle", "a": 0.34},
		{"f": 987.77, "d": 0.075, "w": "triangle", "a": 0.34},
		{"f": 1318.5, "d": 0.26, "w": "sine", "a": 0.36},
	])
	# --- Erweiterte Aktions-, Wisch- & Renn-SFX ---
	_streams["cmd_push"] = _make_sweep(340.0, 920.0, 0.14, 0.34)
	_streams["cmd_brake"] = _make_noise_whoosh(0.24, 0.36)
	_streams["cmd_praise"] = _make_tones([
		{"f": 523.25, "d": 0.06, "w": "sine", "a": 0.30},
		{"f": 659.25, "d": 0.06, "w": "sine", "a": 0.32},
		{"f": 783.99, "d": 0.12, "w": "sine", "a": 0.30},
	])
	_streams["cmd_warm"] = _make_noise_whoosh(0.22, 0.24)
	_streams["mode_neutral"] = _make_tones([
		{"f": 420.0, "d": 0.04, "w": "sine", "a": 0.16},
		{"f": 340.0, "d": 0.06, "w": "sine", "a": 0.14},
	])
	_streams["swipe_ui"] = _make_noise_whoosh(0.06, 0.15)
	_streams["ice_step"] = _make_sweep(1150.0, 680.0, 0.10, 0.24)
	_streams["wind_nudge"] = _make_noise_whoosh(0.11, 0.28)
	_streams["curve_whoosh"] = _make_noise_whoosh(0.28, 0.20)
	_streams["milestone"] = _make_chord([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.36, 0.14)
	_streams["warn_low"] = _make_tones([
		{"f": 392.0, "d": 0.08, "w": "triangle", "a": 0.24},
		{"f": 329.63, "d": 0.12, "w": "triangle", "a": 0.22},
	])
	_streams["lantern_miss"] = _make_noise_whoosh(0.08, 0.12)
	_streams["snack_crunch"] = _make_noise_whoosh(0.10, 0.32)

	# Eigene realistische / KI-generierte Audiodateien in res://assets/sfx/<name>.(wav|ogg|mp3)
	# überschreiben automatisch den jeweiligen prozeduralen Fallback-Sound!
	_load_custom_sfx_overrides()

func _load_custom_sfx_overrides() -> void:
	for sound_name in _streams.keys():
		for ext in ["ogg", "wav", "mp3"]:
			var path: String = "res://assets/sfx/%s.%s" % [str(sound_name), ext]
			if ResourceLoader.exists(path):
				var res: Resource = load(path)
				if res is AudioStream:
					_streams[sound_name] = res
					break

func _pack_samples(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var byte_data := PackedByteArray()
	byte_data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(v * 32767.0))
		byte_data.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = byte_data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _make_tones(notes: Array) -> AudioStreamWAV:
	var total := 0
	for n in notes:
		total += int(float(n["d"]) * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(total)
	var offset := 0
	for n in notes:
		var freq: float = n["f"]
		var count: int = int(float(n["d"]) * MIX_RATE)
		var wave: String = n["w"]
		var amp: float = n["a"]
		for i in range(count):
			var t := float(i) / float(MIX_RATE)
			var u := float(i) / maxf(1.0, float(count))
			var env := minf(1.0, u * 18.0) * pow(1.0 - u, 1.35)
			var ph := TAU * freq * t
			var val := (2.0 / PI) * asin(sin(ph)) if wave == "triangle" else sin(ph)
			samples[offset + i] = val * amp * env
		offset += count
	return _pack_samples(samples)

func _make_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var u := float(i) / maxf(1.0, float(count))
		var env := minf(1.0, u * 22.0) * pow(1.0 - u, 1.8)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t)
		samples[i] = s * amp * env
	return _pack_samples(samples)

func _make_sweep(f_start: float, f_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var u := float(i) / maxf(1.0, float(count))
		var freq := lerpf(f_start, f_end, u)
		phase += TAU * freq / float(MIX_RATE)
		var env := minf(1.0, u * 30.0) * pow(1.0 - u, 1.6)
		samples[i] = sin(phase) * amp * env
	return _pack_samples(samples)

func _make_noise_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(count):
		var u := float(i) / maxf(1.0, float(count))
		var env := sin(PI * u)
		var n := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, 0.28)
		samples[i] = prev * amp * env
	return _pack_samples(samples)

func _make_bark_wave() -> AudioStreamWAV:
	# Kurzes, niedliches „Wuff!“ (Auf-/Ab-Ton mit weichem Atem)
	var count := int(0.145 * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in range(count):
		var u := float(i) / maxf(1.0, float(count))
		var freq := 310.0 + sin(u * PI) * 240.0 - u * 110.0
		phase += TAU * freq / float(MIX_RATE)
		var env := minf(1.0, u * 26.0) * pow(1.0 - u, 1.55)
		var tone := sin(phase) * 0.65 + sin(phase * 2.0) * 0.22
		var breath := rng.randf_range(-1.0, 1.0) * 0.14
		samples[i] = (tone + breath) * 0.36 * env
	return _pack_samples(samples)

func _make_filtered_noise_loop(duration: float, amp: float, alpha: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	for i in range(count):
		var n := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, alpha)
		var fade := 1.0
		var edge := 1200
		if i < edge:
			fade = float(i) / float(edge)
		elif i > count - edge:
			fade = float(count - i) / float(edge)
		samples[i] = prev * amp * fade
	return _pack_samples(samples, true)

func _make_wind_loop(duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for i in range(count):
		var u := float(i) / float(count)
		var swell := 0.55 + 0.45 * sin(TAU * u)
		var n := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, 0.09)
		samples[i] = prev * amp * swell
	return _pack_samples(samples, true)

func _make_winter_music_loop() -> AudioStreamWAV:
	# Warmer, träumerischer Winter-Soundtrack: G-Dur / e-Moll / C-Dur / D6
	# Mit weichen überlappenden Felt-Piano-Tönen, warmem Pad & nahtlosem Hall!
	var bpm: float = 84.0
	var beat_sec: float = 60.0 / bpm
	var beats_total: int = 32 # 8 Takte à 4 Schläge (~22.8 Sekunden Loop)
	var total: int = int(round(float(beats_total) * beat_sec * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(total)

	# 1. Warme Pad-Akkorde (jeweils 2 Takte = 8 Schläge, sanftes Ein-/Ausblenden!)
	var chords := [
		[0.0, 8.0, [196.00, 246.94, 293.66, 369.99]],  # Gmaj7
		[8.0, 8.0, [164.81, 246.94, 293.66, 369.99]],  # Em9
		[16.0, 8.0, [130.81, 196.00, 246.94, 329.63]], # Cmaj7
		[24.0, 8.0, [146.83, 220.00, 246.94, 369.99]], # D6
	]
	for ch in chords:
		var start_i: int = int(float(ch[0]) * beat_sec * float(MIX_RATE))
		var len_i: int = int(float(ch[1]) * beat_sec * float(MIX_RATE))
		var freqs: Array = ch[2]
		for i in range(len_i):
			var idx: int = (start_i + i) % total
			var u: float = float(i) / float(len_i)
			var env: float = sin(PI * u) * sin(PI * u)
			var t: float = float(i) / float(MIX_RATE)
			var s: float = 0.0
			for f in freqs:
				var ff: float = float(f)
				# Sanftes Chorus-Detune für warmen, organischen Klang
				s += sin(TAU * ff * t) * 0.55 + sin(TAU * (ff * 1.0025) * t) * 0.45
			samples[idx] += s * 0.042 * env

	# 2. Sanfte gezupfte Felt-Piano-Arpeggien (durchlaufende Begleitung)
	var arp_patterns := [
		[196.00, 293.66, 369.99, 293.66, 246.94, 293.66, 369.99, 493.88], # Gmaj7
		[164.81, 246.94, 369.99, 246.94, 293.66, 369.99, 493.88, 369.99], # Em9
		[130.81, 196.00, 329.63, 246.94, 196.00, 246.94, 329.63, 392.00], # Cmaj7
		[146.83, 220.00, 369.99, 293.66, 220.00, 293.66, 369.99, 440.00], # D6
	]
	for bar_grp in range(4):
		var pat: Array = arp_patterns[bar_grp]
		for k in range(8):
			var b_start: float = float(bar_grp) * 8.0 + float(k) * 1.0
			var nf: float = float(pat[k])
			_add_piano_note(samples, total, b_start * beat_sec, nf, 2.4 * beat_sec, 0.072)

	# 3. Lyrische, ruhige Celesta-Melodie mit Pausen & Dynamik
	var mel_notes := [
		[0.0, 587.33, 2.6, 0.105],   # D5
		[2.5, 493.88, 2.0, 0.088],   # B4
		[4.0, 739.99, 3.0, 0.108],   # F#5
		[7.0, 659.25, 1.5, 0.075],   # E5
		[8.0, 587.33, 2.8, 0.100],   # D5
		[11.0, 493.88, 2.2, 0.085],  # B4
		[13.0, 587.33, 2.5, 0.092],  # D5
		[16.0, 659.25, 2.8, 0.106],  # E5
		[19.0, 739.99, 2.0, 0.095],  # F#5
		[20.5, 783.99, 3.0, 0.112],  # G5
		[23.5, 739.99, 1.5, 0.082],  # F#5
		[24.5, 659.25, 2.4, 0.098],  # E5
		[27.0, 587.33, 2.2, 0.090],  # D5
		[29.5, 493.88, 2.5, 0.080],  # B4
	]
	for mn in mel_notes:
		_add_celesta_note(samples, total, float(mn[0]) * beat_sec, float(mn[1]), float(mn[2]) * beat_sec, float(mn[3]))

	# 4. Sanfter zirkulärer Hall (Echo-Delay über den Loop-Rand -> kein Klick!)
	var d1: int = int(0.36 * float(MIX_RATE))
	var d2: int = int(0.68 * float(MIX_RATE))
	var wet := PackedFloat32Array()
	wet.resize(total)
	for i in range(total):
		var s: float = samples[i]
		var prev1: float = samples[(i - d1 + total) % total]
		var prev2: float = samples[(i - d2 + total) % total]
		wet[i] = s * 0.78 + prev1 * 0.18 + prev2 * 0.10

	# Sehr weicher Ein-Pol-Tiefpass für warmen, runden Studio-Klang
	var lp: float = 0.0
	for i in range(total):
		lp = lerpf(lp, wet[i], 0.34)
		wet[i] = clampf(lp * 1.18, -0.95, 0.95)

	return _pack_samples(wet, true)

func _add_piano_note(buf: PackedFloat32Array, total: int, start_sec: float, freq: float, dur_sec: float, amp: float) -> void:
	var start_i: int = int(start_sec * float(MIX_RATE))
	var count: int = int(dur_sec * float(MIX_RATE))
	for i in range(count):
		var idx: int = (start_i + i) % total
		var t: float = float(i) / float(MIX_RATE)
		var u: float = float(i) / float(count)
		var attack: float = minf(1.0, t / 0.018)
		var decay: float = exp(-u * 3.4) * (1.0 - u * 0.12)
		var env: float = attack * decay
		var s: float = sin(TAU * freq * t) * 0.76 + sin(TAU * freq * 2.0 * t) * 0.18 * exp(-u * 5.0) + sin(TAU * freq * 3.0 * t) * 0.06 * exp(-u * 8.0)
		buf[idx] += s * amp * env

func _add_celesta_note(buf: PackedFloat32Array, total: int, start_sec: float, freq: float, dur_sec: float, amp: float) -> void:
	var start_i: int = int(start_sec * float(MIX_RATE))
	var count: int = int(dur_sec * float(MIX_RATE))
	for i in range(count):
		var idx: int = (start_i + i) % total
		var t: float = float(i) / float(MIX_RATE)
		var u: float = float(i) / float(count)
		var attack: float = minf(1.0, t / 0.014)
		var decay: float = exp(-u * 2.8)
		var env: float = attack * decay
		var s: float = sin(TAU * freq * t) * 0.70 + sin(TAU * freq * 2.0 * t) * 0.22 * exp(-u * 4.5) + sin(TAU * freq * 4.0 * t) * 0.08 * exp(-u * 9.0)
		buf[idx] += s * amp * env
