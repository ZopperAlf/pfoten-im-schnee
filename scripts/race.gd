extends Control
## Taktisches Schlittenrennen auf einer kurvigen Strecke mit Tempo-Modi, Kurven-Bremsen,
## Rhythmus-Minispielen, Weggabelungen, Checkpunkten & aktiven Hunde-Fähigkeiten.

const VectorArt := preload("res://scripts/vector_art.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Race3DView := preload("res://scripts/race_3d_view.gd")

const VIEW_W := 540.0
const VIEW_H := 960.0
const SLED_Y := 598.0
const DOCK_Y := 720.0
const ROAD_W := 240.0

# 4 aktive Fahrmodi (per Swipe in alle 4 Richtungen) + Neutral-Grundstellung!
const PACE_NEUTRAL := 0
const PACE_PUSH := 1   # Hoch / W / ↑  : Anfeuern (schneller, kostet Ausdauer)
const PACE_BRAKE := 2  # Runter / S / ↓: Bremsen (sicher in Kurven, schont Ausdauer)
const PACE_PRAISE := 3 # Links / A / ← : Loben (Laune hoch, Fähigkeiten 2x schneller)
const PACE_WARM := 4   # Rechts / D / →: Wärmen (Kälte & Wind schützen)
const MODE_DURATION := 2.2

var stage: Dictionary
var _segments: Array = []
var _seg_starts: Array[float] = []
var _total_dist: float = 10000.0
var _current_seg_idx: int = 0
var _last_seg_idx: int = -1

var _team_dogs: Array = []
var _rivals: Array = []
var _lead_id: String = "mina"

# Abgeleitete Team-Werte aus Pflege, Training & Skills
var _avg_speed_stat: float = 2.0
var _avg_stamina_stat: float = 2.0
var _avg_corner_stat: float = 2.0
var _avg_cold_stat: float = 2.0
var _avg_energy_care: float = 100.0
var _avg_hunger_care: float = 90.0
var _avg_mood_care: float = 90.0
var _ice_grip_lvl: int = 0
var _cold_shield_lvl: int = 0
var _storm_focus_lvl: int = 0
var _night_sight_lvl: int = 0

# Laufzustand
var _countdown: float = 1.7
var _countdown_last_int: int = 3
var _running: bool = false
var _finished: bool = false
var _finish_timer: float = 0.0
var _paused: bool = false
var _time_elapsed: float = 0.0
var _anim_time: float = 0.0
var _distance: float = 0.0
var _scroll_y: float = 0.0

# Bewegung & Kurven
var _pace: int = PACE_NEUTRAL
var _mode_timer: float = 0.0
var _speed: float = 255.0
var _base_speed: float = 265.0
var _stamina: float = 100.0
var _warmth: float = 100.0
var _mood: float = 85.0
var _mode_fx_timer: float = 0.0
var _halfway_done: bool = false
var _final_stretch_done: bool = false
var _warn_stam_cd: float = 0.0
var _warn_warm_cd: float = 0.0
var _warn_mood_cd: float = 0.0
var _delayed_bark_timer: float = 0.0
var _curve_amount: float = 0.0      # aktuell gezeichnete Krümmung (-1..+1)
var _drift_offset: float = 0.0      # seitliches Rutschen (-95..+95)
var _curve_slip_timer: float = 0.0
var _curve_good_accum: float = 0.0
var _curve_bad_accum: float = 0.0
var _curve_rewarded: bool = false
var _shake: float = 0.0

# Boosts & Fähigkeiten
var _sprint_timer: float = 0.0
var _plow_timer: float = 0.0
var _rhythm_buff_timer: float = 0.0
var _lucky_timer: float = 0.0
var _curve_zip_timer: float = 0.0
var _event_boost_timer: float = 0.0
var _skill_cd: Array[float] = []
var _skill_cd_max: Array[float] = []
var _skill_flash: Array[float] = []

# Rhythmus-Minispiel (nur in "rhythm"-Abschnitten!)
var _rhythm_active: bool = false
var _rhythm_beats_total: int = 5
var _rhythm_beats_done: int = 0
var _rhythm_results: Array[int] = [] # 0=miss, 1=good, 2=perfect
var _rhythm_phase: float = 0.0
var _rhythm_speed: float = 0.85
var _rhythm_locked: bool = false
var _rhythm_hits_total: int = 0
var _rhythm_tick_stage: int = 0
var _rhythm_warned_segs: Dictionary = {}

# 3 weitere Mini-Spiele für spätere Etappen!
var _dodge_active: bool = false
var _dodge_lane: int = 1 # 0=links, 1=mitte, 2=rechts
var _dodge_blocks: Array = [] # {lane, y, hit, passed}
var _dodge_spawn_t: float = 0.0
var _dodge_hits: int = 0
var _dodge_btn_left := Rect2(20.0, 736.0, 240.0, 62.0)
var _dodge_btn_right := Rect2(280.0, 736.0, 240.0, 62.0)

var _wind_active: bool = false
var _wind_needle: float = 0.0 # -1.0..+1.0
var _wind_vel: float = 0.0
var _wind_gust_dir: float = 1.0
var _wind_gust_t: float = 0.0
var _wind_good_t: float = 0.0
var _wind_total_t: float = 0.0

var _lantern_active: bool = false
var _lanterns: Array = [] # {pos: Vector2, life: float, max_life: float, lit: bool}
var _lantern_spawn_t: float = 0.0
var _lantern_lit_count: int = 0

# Swipe-Steuerung für die 3 Tempo-Stadien
var _dragging: bool = false
var _drag_start := Vector2.ZERO
var _drag_used: bool = false

# Weggabelung & Checkpunkt Modals
var _choice_active: bool = false
var _choice_type: String = "" # "fork" or "checkpoint"
var _choice_overlay: Control
var _choice_done_segs: Dictionary = {}

# Score & Statistik
var _bonus_coins: int = 0
var _perfect_curves: int = 0
var _snack_used: bool = false
var _snack_btn_rect := Rect2(376.0, 132.0, 150.0, 28.0)

# Szenen-Elemente
var _trees: Array = []
var _flakes: Array = []
var _particles: Array = []
var _popups: Array = []
var _pawprints: Array = []
var _bushes: Array = []
var _paw_timer: float = 0.0
var _breath_timer: float = 0.0

# UI-Hitboxes im Canvas (4 Richtungs-Fahrmodi: Links | Hoch | Runter | Rechts)
var _pause_btn_rect := Rect2(16.0, 14.0, 42.0, 38.0)
var _pace_rects: Array[Rect2] = [
	Rect2(14.0, 736.0, 122.0, 64.0),
	Rect2(144.0, 736.0, 122.0, 64.0),
	Rect2(274.0, 736.0, 122.0, 64.0),
	Rect2(404.0, 736.0, 122.0, 64.0),
]
var _pace_rect_modes: Array[int] = [PACE_PRAISE, PACE_PUSH, PACE_BRAKE, PACE_WARM]
var _rhythm_btn_rect := Rect2(56.0, 734.0, 428.0, 66.0)
var _skill_rects: Array[Rect2] = []
var _pause_overlay: Control
var _vp_container: SubViewportContainer
var _vp: SubViewport
var _view_3d: Node3D

func _ready() -> void:
	stage = GameData.get_stage(GameData.selected_stage_id)
	_segments = stage["segments"]
	_total_dist = 0.0
	_seg_starts.clear()
	for seg in _segments:
		_seg_starts.append(_total_dist)
		_total_dist += float(seg["len"])

	_setup_team_stats()
	_setup_rivals()
	_setup_scenery()
	_build_skill_layout()
	_apply_view_mode()
	Sfx.start_race_ambience()

func _apply_view_mode() -> void:
	var use_3d: bool = (GameData.view_mode != "2d")
	if use_3d:
		if not _vp_container:
			_vp_container = SubViewportContainer.new()
			_vp_container.position = Vector2.ZERO
			_vp_container.size = Vector2(VIEW_W, DOCK_Y)
			_vp_container.stretch = true
			_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_vp_container.show_behind_parent = true
			add_child(_vp_container)

			_vp = SubViewport.new()
			_vp.size = Vector2i(int(VIEW_W), int(DOCK_Y))
			_vp.own_world_3d = true
			_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			_vp_container.add_child(_vp)

			_view_3d = Race3DView.new()
			_vp.add_child(_view_3d)
			_view_3d.call("setup", stage, _team_dogs)
		_vp_container.visible = true
		_sync_3d(0.016)
	elif _vp_container:
		_vp_container.visible = false

func _sync_3d(delta: float) -> void:
	if GameData.view_mode == "2d" or not _view_3d:
		return
	var seg_now: Dictionary = _segments[mini(_current_seg_idx, _segments.size() - 1)]
	_view_3d.call("sync_state", {
		"view_mode": GameData.view_mode,
		"curve_amount": _curve_amount,
		"drift_offset": _drift_offset,
		"scroll_y": _scroll_y,
		"anim_time": _anim_time,
		"is_ice": bool(seg_now.get("ice", false)),
		"is_curve": str(seg_now["type"]) == "curve",
		"rem_dist": _total_dist - _distance,
		"dodge_blocks": _dodge_blocks if _dodge_active else [],
		"wind_strength": 1.2 if (str(seg_now["type"]) == "wind" or _wind_active) else float(stage["wind_strength"]),
		"night_sight_lvl": _night_sight_lvl,
		"plow_active": _plow_timer > 0.0,
		"drift_active": _curve_zip_timer > 0.0,
		"praise_active": _pace == PACE_PRAISE,
		"warm_active": _pace == PACE_WARM,
	}, delta)

func _exit_tree() -> void:
	Sfx.stop_race_ambience()

func _setup_team_stats() -> void:
	_team_dogs.clear()
	_skill_cd.clear()
	_skill_cd_max.clear()
	_skill_flash.clear()

	for id in GameData.active_team:
		var d := GameData.get_dog(id)
		_team_dogs.append(d)
		var base_cd: float = float(d["skill_cooldown"])
		_skill_cd_max.append(base_cd)
		_skill_cd.append(base_cd * 0.25)
		_skill_flash.append(0.0)

	_lead_id = str(GameData.get_lead_dog()["id"])
	_avg_speed_stat = GameData.get_team_avg_stat("speed")
	_avg_stamina_stat = GameData.get_team_avg_stat("stamina")
	_avg_corner_stat = GameData.get_team_avg_stat("corner")
	_avg_cold_stat = GameData.get_team_avg_stat("cold")
	_avg_energy_care = GameData.get_team_avg_care("energy")
	_avg_hunger_care = GameData.get_team_avg_care("hunger")
	_avg_mood_care = GameData.get_team_avg_care("mood")

	_ice_grip_lvl = GameData.get_skill_level("ice_grip")
	_cold_shield_lvl = GameData.get_skill_level("cold_shield")
	_storm_focus_lvl = GameData.get_skill_level("storm_focus")
	_night_sight_lvl = GameData.get_skill_level("night_sight")

	# Grundtempo hängt spürbar von Training, Pflege, Bindung & Teamgröße ab!
	var care_factor := 0.78 + 0.22 * ((_avg_energy_care + _avg_hunger_care + _avg_mood_care) / 300.0)
	var team_bonus := float(maxi(0, _team_dogs.size() - 2)) * 12.0
	var bond_speed_mult: float = 1.0 + GameData.get_team_avg_bond_speed_bonus()
	_base_speed = (212.0 + _avg_speed_stat * 18.0 + team_bonus) * care_factor * bond_speed_mult
	if _lead_id == "mina":
		_base_speed *= 1.07
	_speed = _base_speed
	_stamina = clampf(44.0 + _avg_energy_care * 0.56, 44.0, 100.0)
	_mood = clampf(_avg_mood_care, 35.0, 100.0)
	_rhythm_speed = 1.00 + float(int(stage["index"]) - 1) * 0.08

func _setup_rivals() -> void:
	_rivals.clear()
	var colors := [Color("#C97A8F"), Color("#D9A441"), Color("#6F8F7D")]
	var names: Array = stage["rival_names"]
	var times: Array = stage["rival_times"]
	for i in range(names.size()):
		_rivals.append({
			"name": str(names[i]),
			"finish_time": float(times[i]),
			"col": colors[i % colors.size()],
		})

func _setup_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	_trees.clear()
	_bushes.clear()
	for i in range(22):
		var side := -1 if i % 2 == 0 else 1
		var offset := rng.randf_range(160.0, 235.0) * float(side)
		_trees.append({"off": offset, "y": float(i) * 44.0 - 40.0, "r": rng.randf_range(20.0, 32.0)})
	for i in range(12):
		var side_b := -1 if i % 2 == 0 else 1
		var off_b := rng.randf_range(138.0, 162.0) * float(side_b)
		_bushes.append({"off": off_b, "y": float(i) * 76.0 - 20.0, "r": rng.randf_range(10.0, 15.0)})

	_flakes.clear()
	var fcount := 48 if float(stage["wind_strength"]) > 0.5 else 26
	for i in range(fcount):
		_flakes.append({
			"x": rng.randf_range(0.0, VIEW_W),
			"y": rng.randf_range(0.0, DOCK_Y),
			"r": rng.randf_range(1.6, 3.6),
			"s": rng.randf_range(42.0, 120.0),
		})

func _build_skill_layout() -> void:
	_skill_rects.clear()
	var n := _team_dogs.size()
	var btn_w := 104.0 if n <= 3 else 98.0
	var btn_h := 104.0
	var gap := 18.0 if n <= 2 else (14.0 if n == 3 else 10.0)
	var total_w := float(n) * btn_w + float(n - 1) * gap
	var start_x := (VIEW_W - total_w) * 0.5
	var y := 818.0
	for i in range(n):
		_skill_rects.append(Rect2(start_x + float(i) * (btn_w + gap), y, btn_w, btn_h))

func _get_seg_index_for_dist(d: float) -> int:
	for i in range(_segments.size() - 1, -1, -1):
		if d >= _seg_starts[i]:
			return i
	return 0

func _process(delta: float) -> void:
	if _paused or _choice_active:
		return

	_anim_time += delta
	_shake = maxf(0.0, _shake - delta * 26.0)

	if not _running and not _finished:
		_countdown -= delta
		var ci := int(ceil(_countdown))
		if ci < _countdown_last_int and ci >= 1:
			_countdown_last_int = ci
			Sfx.play("ui_click", -5.0, 1.0 + float(3 - ci) * 0.14)
		if _countdown <= 0.0:
			_running = true
			Sfx.play("gate", -4.0)
			Sfx.play_bark(_lead_id)
			_spawn_popup("Los geht's!", VIEW_W * 0.5, 420.0, GameData.COL_BERRY)
		_update_flakes(delta)
		_sync_3d(delta)
		queue_redraw()
		return

	if _finished:
		_finish_timer += delta
		_scroll_y += 120.0 * delta
		_curve_amount = lerpf(_curve_amount, 0.0, delta * 3.0)
		_drift_offset = lerpf(_drift_offset, 0.0, delta * 5.0)
		_update_particles(delta)
		_update_popups(delta)
		_update_flakes(delta)
		_sync_3d(delta)
		if _finish_timer >= 1.65:
			get_tree().change_scene_to_file("res://scenes/results.tscn")
		queue_redraw()
		return

	_time_elapsed += delta
	_update_buffs(delta)

	_current_seg_idx = _get_seg_index_for_dist(_distance)
	var seg: Dictionary = _segments[_current_seg_idx]
	var seg_type: String = str(seg["type"])

	if _current_seg_idx != _last_seg_idx:
		_last_seg_idx = _current_seg_idx
		_on_enter_segment(_current_seg_idx, seg)

	# Vorab-Ankündigung für den nächsten Takt-Sprint (mit Sound!)
	var upcoming_idx := _current_seg_idx + 1
	var warn_ahead: float = 1200.0 if _night_sight_lvl >= 2 else (1050.0 if _night_sight_lvl >= 1 else 720.0)
	if upcoming_idx < _segments.size() and (_seg_starts[upcoming_idx] - _distance) < warn_ahead:
		var useg: Dictionary = _segments[upcoming_idx]
		if str(useg["type"]) == "rhythm" and not _rhythm_warned_segs.has(upcoming_idx):
			_rhythm_warned_segs[upcoming_idx] = true
			Sfx.play("rhythm_warn", -4.0)
			_spawn_popup("Gleich: Takt-Sprint!", VIEW_W * 0.5, 360.0, GameData.COL_GOLD)

	# Fahrmodus-Timer -> springt immer wieder automatisch auf Neutral zurück!
	if _pace != PACE_NEUTRAL:
		_mode_timer -= delta
		if _mode_timer <= 0.0:
			_mode_timer = 0.0
			_pace = PACE_NEUTRAL
			Sfx.play("mode_neutral", -12.0)

	# Einmalige Meilenstein-Sounds (50% Halbzeit & 90% Endspurt)
	var prog_now: float = _distance / maxf(1.0, _total_dist)
	if not _halfway_done and prog_now >= 0.50:
		_halfway_done = true
		Sfx.play("milestone", -5.5, 1.0)
		Sfx.play("bell", -7.0, 1.1)
		_spawn_popup("Halbzeit!", VIEW_W * 0.5, 360.0, GameData.COL_GOLD)
	elif not _final_stretch_done and prog_now >= 0.88:
		_final_stretch_done = true
		Sfx.play("milestone", -4.0, 1.12)
		Sfx.play_bark(_lead_id)
		_spawn_popup("Endspurt zum Ziel!", VIEW_W * 0.5, 355.0, GameData.COL_BERRY)

	# Sanfte Warn-Sounds bei kritischen Werten (mit 12 s Cooldown)
	_warn_stam_cd = maxf(0.0, _warn_stam_cd - delta)
	_warn_warm_cd = maxf(0.0, _warn_warm_cd - delta)
	_warn_mood_cd = maxf(0.0, _warn_mood_cd - delta)
	if _delayed_bark_timer > 0.0:
		_delayed_bark_timer -= delta
		if _delayed_bark_timer <= 0.0:
			Sfx.play_bark(_lead_id)
	if _stamina < 24.0 and _warn_stam_cd <= 0.0 and _pace != PACE_BRAKE:
		_warn_stam_cd = 12.0
		Sfx.play("warn_low", -8.0, 1.0)
	elif _warmth < 32.0 and _warn_warm_cd <= 0.0 and _pace != PACE_WARM:
		_warn_warm_cd = 12.0
		Sfx.play("warn_low", -8.0, 0.90)
	elif _mood < 38.0 and _warn_mood_cd <= 0.0 and _pace != PACE_PRAISE:
		_warn_mood_cd = 12.0
		Sfx.play("warn_low", -8.0, 0.82)

	# Kälte- & Wind-Effekt (mit Skill-Schutz & Wärmen-Kommando!)
	var cold_rate := float(stage["cold_rate"])
	var cold_resist := _avg_cold_stat * 0.14 + float(_cold_shield_lvl) * 0.36 + (0.18 if _lead_id == "koda" else 0.0)
	if _plow_timer > 0.0:
		cold_resist = 1.0
	var effective_cold := maxf(0.0, cold_rate * (1.0 - minf(0.95, cold_resist)))
	if _pace == PACE_WARM:
		effective_cold *= 0.15
		_warmth = minf(100.0, _warmth + 8.5 * delta)
	elif effective_cold > 0.05:
		_warmth = maxf(0.0, _warmth - effective_cold * 4.5 * delta)
	else:
		_warmth = minf(100.0, _warmth + 6.0 * delta)

	# Tempo, Ausdauer & Laune nach Fahrmodus berechnen
	var speed_mult: float = 1.0
	var stam_delta: float = -3.8
	var mood_delta: float = -0.35
	match _pace:
		PACE_BRAKE:
			speed_mult = 0.58
			stam_delta = 1.0
			mood_delta = 0.4
		PACE_PUSH:
			speed_mult = 1.38
			stam_delta = -14.5
			mood_delta = -7.5 if _stamina < 25.0 else -1.8
		PACE_PRAISE:
			speed_mult = 0.90
			stam_delta = -2.6
			mood_delta = 9.5
		PACE_WARM:
			speed_mult = 0.85
			stam_delta = -2.2
			mood_delta = 1.2
		_:
			speed_mult = 1.0
			stam_delta = -3.8
			mood_delta = -0.35

	if _warmth < 30.0 and _pace != PACE_WARM:
		mood_delta -= 2.4
	_mood = clampf(_mood + mood_delta * delta, 0.0, 100.0)

	var stam_resist := maxf(0.55, 1.0 - (_avg_stamina_stat - 1.0) * 0.08 - (0.15 if _lead_id == "flocke" else 0.0))
	if stam_delta < 0.0:
		stam_delta *= stam_resist
	_stamina = clampf(_stamina + stam_delta * delta, 0.0, 100.0)

	# Kleine Feedback-Partikel für Loben & Wärmen
	if _pace == PACE_PRAISE or _pace == PACE_WARM:
		_mode_fx_timer -= delta
		if _mode_fx_timer <= 0.0:
			_mode_fx_timer = 0.24
			var fx_x: float = _road_center_at(SLED_Y) + _drift_offset + randf_range(-28.0, 28.0)
			var fx_col: Color = Color("#D98695", 0.90) if _pace == PACE_PRAISE else Color("#F5DCA0", 0.85)
			_particles.append({
				"x": fx_x,
				"y": SLED_Y - 78.0 + randf_range(-10.0, 10.0),
				"vx": randf_range(-12.0, 12.0),
				"vy": -42.0,
				"life": 0.65, "max_life": 0.65,
				"r": 5.5 if _pace == PACE_PRAISE else 6.5,
				"col": fx_col,
			})
	else:
		_mode_fx_timer = 0.0

	var target_speed := _base_speed * speed_mult
	if _mood >= 80.0:
		target_speed *= 1.04
	elif _mood < 40.0:
		target_speed *= 0.86
	if _stamina < 20.0:
		target_speed *= 0.64
	if _warmth < 35.0:
		target_speed *= 0.78
	if (seg_type == "wind" or seg_type == "wind_hold") and _plow_timer <= 0.0:
		var wind_pen := maxf(0.08, 0.34 - float(_storm_focus_lvl) * 0.12 - (0.12 if _lead_id == "koda" else 0.0))
		if _pace == PACE_WARM:
			wind_pen = maxf(0.04, wind_pen - 0.18)
		target_speed *= (1.0 - wind_pen)
	if bool(stage.get("night", false)):
		if _night_sight_lvl == 0:
			target_speed *= 0.88
		elif _night_sight_lvl >= 2:
			target_speed *= 1.06
	if bool(seg.get("ice", false)) and _ice_grip_lvl >= 2:
		target_speed += 24.0
	if seg_type == "curve" and _lead_id == "brezel":
		target_speed *= 1.12

	# Boosts
	if _sprint_timer > 0.0:
		target_speed += 130.0
	if _event_boost_timer > 0.0:
		target_speed += 100.0
	if _curve_zip_timer > 0.0:
		target_speed += 65.0
	if _curve_slip_timer > 0.0:
		target_speed *= 0.52

	# Kurven-Dynamik
	var target_curve := 0.0
	if seg_type == "curve":
		target_curve = float(seg["dir"]) * float(seg["sharp"])
		_handle_curve_logic(delta, seg)
	elif _dodge_active:
		var target_dx: float = (float(_dodge_lane) - 1.0) * 74.0
		var dodge_resp: float = 12.0 if _ice_grip_lvl > 0 else 8.0
		_drift_offset = lerpf(_drift_offset, target_dx, clampf(delta * dodge_resp, 0.0, 1.0))
	else:
		_drift_offset = lerpf(_drift_offset, 0.0, delta * 4.5)

	_curve_amount = lerpf(_curve_amount, target_curve, clampf(delta * 2.8, 0.0, 1.0))

	# Aktive Mini-Spiele aktualisieren
	if _rhythm_active:
		_update_rhythm_minigame(delta)
	if _dodge_active:
		_update_ice_dodge(delta, _speed * delta)
	if _wind_active:
		_update_wind_hold(delta)
	if _lantern_active:
		_update_lantern_tap(delta)

	_speed = lerpf(_speed, clampf(target_speed, 115.0, 560.0), clampf(delta * 4.5, 0.0, 1.0))
	var dy := _speed * delta
	_distance += dy
	_scroll_y += dy

	# Partikel, Pfotenabdrücke, Atemwölkchen & Bäume
	var is_ice_cur := bool(seg.get("ice", false))
	var wind_now: float = 1.2 if seg_type == "wind" else float(stage["wind_strength"])
	Sfx.update_race_ambience(delta, _speed, is_ice_cur, wind_now, _pace == PACE_PUSH)

	_paw_timer -= delta
	if _paw_timer <= 0.0 and not is_ice_cur:
		_paw_timer = 0.09
		var sx_p := _road_center_at(SLED_Y) + _drift_offset
		_pawprints.append({"x": sx_p - 22.0 + _curve_amount * 6.0, "y": SLED_Y - 52.0, "a": 0.34})
		_pawprints.append({"x": sx_p + 22.0 + _curve_amount * 6.0, "y": SLED_Y - 58.0, "a": 0.34})
	var next_paws: Array = []
	for pw in _pawprints:
		pw["y"] = float(pw["y"]) + dy
		pw["a"] = float(pw["a"]) - delta * 0.42
		if float(pw["y"]) < DOCK_Y and float(pw["a"]) > 0.03:
			next_paws.append(pw)
	_pawprints = next_paws

	_breath_timer -= delta
	if _breath_timer <= 0.0:
		_breath_timer = 0.48
		var bx_p := _road_center_at(SLED_Y) + _drift_offset
		_particles.append({
			"x": bx_p + randf_range(-20.0, 20.0),
			"y": SLED_Y - 82.0,
			"vx": randf_range(-16.0, 16.0) + wind_now * 14.0,
			"vy": -18.0,
			"life": 0.60, "max_life": 0.60,
			"r": 7.0, "col": Color("#FFFFFF", 0.42),
		})

	if randf() < 0.36 or _pace == PACE_BRAKE:
		var spray_col := Color("#E7F6F8", 0.80) if is_ice_cur else Color("#FFFFFF", 0.72)
		_particles.append({
			"x": VIEW_W * 0.5 + _drift_offset + randf_range(-20.0, 20.0),
			"y": SLED_Y + 26.0,
			"vx": -_curve_amount * 28.0 + randf_range(-24.0, 24.0) * (1.8 if _pace == PACE_BRAKE else 1.0),
			"vy": _speed * 0.32,
			"life": 0.45,
			"max_life": 0.45,
			"r": randf_range(3.2, 6.2) * (1.3 if _pace == PACE_BRAKE else 1.0),
			"col": spray_col,
		})
	for tr in _trees:
		tr["y"] = float(tr["y"]) + dy
		if float(tr["y"]) > DOCK_Y + 45.0:
			tr["y"] = -45.0
	for b in _bushes:
		b["y"] = float(b["y"]) + dy
		if float(b["y"]) > DOCK_Y + 30.0:
			b["y"] = -30.0
	_update_particles(delta)
	_update_popups(delta)
	_update_flakes(delta)
	_sync_3d(delta)

	if _distance >= _total_dist:
		_finish_race()

	queue_redraw()

func _on_enter_segment(idx: int, seg: Dictionary) -> void:
	var seg_type: String = str(seg["type"])
	# Vorherige Mini-Spiele sauber abschließen & belohnen
	if _wind_active and seg_type != "wind_hold":
		_finish_wind_hold()
	if _dodge_active and seg_type != "ice_dodge":
		if _dodge_hits == 0:
			var dgain: int = _apply_coin_bonus(16)
			_bonus_coins += dgain
			_event_boost_timer = 1.4
			Sfx.play("rhythm_win", -4.0)
			_spawn_popup("Perfekter Slalom! +%d" % dgain, VIEW_W * 0.5, 360.0, GameData.COL_GOLD)
	if _lantern_active and seg_type != "lantern_tap":
		if _lantern_lit_count >= 4:
			var lgain: int = _apply_coin_bonus(16)
			_bonus_coins += lgain
			_event_boost_timer = 1.5
			Sfx.play("rhythm_win", -4.0)
			_spawn_popup("Lichter-Profi! +%d" % lgain, VIEW_W * 0.5, 360.0, GameData.COL_GOLD)

	_curve_good_accum = 0.0
	_curve_bad_accum = 0.0
	_curve_rewarded = false
	_rhythm_active = false
	_dodge_active = false
	_wind_active = false
	_lantern_active = false
	_dodge_blocks.clear()
	_lanterns.clear()

	match seg_type:
		"rhythm":
			_rhythm_active = true
			_rhythm_beats_total = int(seg.get("beats", 5))
			_rhythm_beats_done = 0
			_rhythm_results.clear()
			_rhythm_phase = 0.0
			_rhythm_locked = false
			_rhythm_tick_stage = 0
			Sfx.play("rhythm_start", -3.0)
			_spawn_popup(str(seg.get("label", "Takt-Sprint!")), VIEW_W * 0.5, 360.0, GameData.COL_GOLD)
		"ice_dodge":
			_dodge_active = true
			_dodge_lane = 1
			_dodge_spawn_t = 0.25
			_dodge_hits = 0
			Sfx.play("rhythm_start", -4.0, 1.12)
			_spawn_popup(str(seg.get("label", "Eisschollen-Slalom!")), VIEW_W * 0.5, 360.0, Color("#6FA3AE"))
		"wind_hold":
			_wind_active = true
			_wind_needle = 0.0
			_wind_vel = 0.0
			_wind_gust_dir = 1.0 if randf() < 0.5 else -1.0
			_wind_gust_t = 0.9
			_wind_good_t = 0.0
			_wind_total_t = 0.0
			Sfx.play("rhythm_start", -4.0, 0.85)
			_spawn_popup(str(seg.get("label", "Böen-Balance!")), VIEW_W * 0.5, 360.0, GameData.COL_BERRY)
		"lantern_tap":
			_lantern_active = true
			_lantern_spawn_t = 0.2
			_lantern_lit_count = 0
			Sfx.play("rhythm_start", -4.0, 1.2)
			_spawn_popup(str(seg.get("label", "Laternen-Leuchten!")), VIEW_W * 0.5, 360.0, GameData.COL_GOLD)
		"curve":
			var c_sev: String = str(seg.get("severity", ""))
			if c_sev == "hairpin":
				Sfx.play("rhythm_warn", -4.0, 0.85)
				_spawn_popup(str(seg["label"]) + " Bremsen!", VIEW_W * 0.5, 355.0, GameData.COL_ERROR)
			else:
				Sfx.play("curve_whoosh", -6.5, 1.0 if c_sev == "mild" else 0.92)
				_spawn_popup(str(seg["label"]), VIEW_W * 0.5, 355.0, GameData.COL_SAGE if c_sev == "mild" else GameData.COL_BERRY)
		"wind":
			Sfx.play("lane", -6.0, 0.75)
			var wmsg := "Gegenwind!" if _storm_focus_lvl > 0 else "Eis-Sturm! (Sturmfest hilft)"
			_spawn_popup(wmsg, VIEW_W * 0.5, 355.0, GameData.COL_ERROR if _storm_focus_lvl == 0 else GameData.COL_SAGE)
		"fork":
			if not _choice_done_segs.has(idx):
				_choice_done_segs[idx] = true
				_open_choice_modal("fork", seg)
		"checkpoint":
			if not _choice_done_segs.has(idx):
				_choice_done_segs[idx] = true
				_open_choice_modal("checkpoint", seg)

func _handle_curve_logic(delta: float, seg: Dictionary) -> void:
	var dir := float(seg["dir"])
	var sharp := float(seg["sharp"])
	var is_ice := bool(seg.get("ice", false))
	var severity: String = str(seg.get("severity", ""))
	var is_mild: bool = (severity == "mild")
	var is_hairpin: bool = (severity == "hairpin")

	# Sichere Kurvengeschwindigkeit anhand Kurventyp, Training, Eis-Halt & Fähigkeiten
	var safe_bonus := _avg_corner_stat * 16.0 + float(_ice_grip_lvl) * (42.0 if is_ice else 18.0)
	if _lead_id == "brezel":
		safe_bonus += 48.0
	var sev_mod: float = 38.0 if is_mild else (-44.0 if is_hairpin else 0.0)
	var safe_speed := 192.0 + safe_bonus + sev_mod - sharp * 52.0 - (54.0 if (is_ice and _ice_grip_lvl == 0) else 0.0)

	var ignore_slip := (_curve_zip_timer > 0.0) or (_lucky_timer > 0.0)
	if ignore_slip or _speed <= safe_speed or _pace == PACE_BRAKE:
		_drift_offset = lerpf(_drift_offset, dir * (12.0 if is_mild else 22.0), delta * 3.8)
		_curve_good_accum += delta
		if _curve_good_accum >= (1.0 if is_mild else 1.15) and not _curve_rewarded:
			_curve_rewarded = true
			_perfect_curves += 1
			var base_rew: int = 20 if is_hairpin else (10 if is_mild else 12)
			var c_gain: int = _apply_coin_bonus(base_rew)
			_bonus_coins += c_gain
			_event_boost_timer = 1.4 if is_hairpin else 1.0
			_stamina = minf(100.0, _stamina + 2.0)
			Sfx.play("cheer_perfect", -4.5 if is_hairpin else -5.5)
			_burst(VIEW_W * 0.5, SLED_Y - 25.0, GameData.COL_GOLD, 14 if is_hairpin else 9)
			var ok_lbl: String = "Perfekte Kehre! +%d" % c_gain if is_hairpin else "Perfekte Kurve! +%d" % c_gain
			_spawn_popup(ok_lbl, VIEW_W * 0.5, 420.0, GameData.COL_GOLD)
	else:
		# Zu schnell in die Kurve -> nach außen rutschen!
		var slip_power := (1.5 if (is_ice and _ice_grip_lvl == 0) else 1.0) * (1.35 if is_hairpin else (0.75 if is_mild else 1.0))
		_drift_offset = lerpf(_drift_offset, -dir * (92.0 if is_hairpin else 68.0), delta * 2.8 * slip_power)
		_curve_bad_accum += delta
		var trigger_t: float = 0.42 if is_hairpin else (0.72 if is_mild else 0.52)
		if _curve_bad_accum >= trigger_t:
			_curve_bad_accum = 0.0
			_curve_slip_timer = 1.25 if is_hairpin else (0.85 if is_mild else 1.05)
			_shake = 11.0 if is_hairpin else 7.0
			_stamina = maxf(0.0, _stamina - (18.0 if is_hairpin else 11.0))
			Sfx.play("hit", -3.5 if is_hairpin else -4.5)
			var msg: String = "Haarnadel-Rutscher! Bremsen!" if is_hairpin else ("Zu schnell – Bremsen!" if (not is_ice or _ice_grip_lvl > 0) else "Glatteis-Rutscher! (Eis-Halt)")
			_spawn_popup(msg, VIEW_W * 0.5, 420.0, GameData.COL_ERROR)

func _update_rhythm_minigame(delta: float) -> void:
	_rhythm_phase += delta * _rhythm_speed
	# Begleitender Takt: Tick -> Tick -> goldenes Glöckchen beim Zielbereich!
	if _rhythm_tick_stage == 0 and _rhythm_phase >= 0.08:
		_rhythm_tick_stage = 1
		Sfx.play("beat_tick", -7.0, 0.92)
	elif _rhythm_tick_stage == 1 and _rhythm_phase >= 0.42:
		_rhythm_tick_stage = 2
		Sfx.play("beat_tick", -6.0, 1.08)
	elif _rhythm_tick_stage == 2 and _rhythm_phase >= 0.71:
		_rhythm_tick_stage = 3
		Sfx.play("beat_cue", -5.0, 1.0)
	if _rhythm_phase >= 1.0:
		if not _rhythm_locked:
			_register_rhythm_hit(0)
		_rhythm_phase -= 1.0
		_rhythm_locked = false
		_rhythm_tick_stage = 0

func _try_rhythm_hit() -> void:
	if not _rhythm_active or _rhythm_locked or not _running or _finished or _paused:
		return
	var extra := float(_storm_focus_lvl) * 0.025 + (0.055 if _rhythm_buff_timer > 0.0 else 0.0)
	var dist := absf(_rhythm_phase - 0.80)
	if dist <= 0.085 + extra:
		_register_rhythm_hit(2)
	elif dist <= 0.165 + extra:
		_register_rhythm_hit(1)
	else:
		_register_rhythm_hit(0)

func _register_rhythm_hit(tier: int) -> void:
	_rhythm_locked = true
	_rhythm_results.append(tier)
	_rhythm_beats_done += 1

	var yuki_mult := 1.2 if _lead_id == "yuki" else 1.0
	if tier == 2:
		_rhythm_hits_total += 1
		_event_boost_timer = 1.25 * yuki_mult
		_stamina = minf(100.0, _stamina + 2.0)
		var coin_gain: int = _apply_coin_bonus(6)
		_bonus_coins += coin_gain
		_charge_skills(1.1)
		Sfx.play("cheer_perfect", -4.0)
		_burst(VIEW_W * 0.5, SLED_Y - 40.0, GameData.COL_GOLD, 10)
		_spawn_popup("Perfekt! +%d" % coin_gain, VIEW_W * 0.5, 420.0, GameData.COL_GOLD)
	elif tier == 1:
		_rhythm_hits_total += 1
		_event_boost_timer = 0.75 * yuki_mult
		_charge_skills(0.55)
		Sfx.play("cheer_good", -5.0)
		_spawn_popup("Guter Takt!", VIEW_W * 0.5, 420.0, GameData.COL_SAGE)
	else:
		Sfx.play("cheer_miss", -8.0)
		_spawn_popup("Knapp!", VIEW_W * 0.5, 420.0, GameData.COL_INK_SOFT)

	if _rhythm_beats_done >= _rhythm_beats_total:
		_rhythm_active = false
		Sfx.play("rhythm_win", -3.0)
		_spawn_popup("Takt-Sprint geschafft!", VIEW_W * 0.5, 365.0, GameData.COL_BERRY)

# ---------------- NEUE MINI-SPIELE ----------------
func _update_ice_dodge(delta: float, move_dy: float) -> void:
	_dodge_spawn_t -= delta
	if _dodge_spawn_t <= 0.0:
		_dodge_spawn_t = clampf(0.82 - float(int(stage["index"]) - 2) * 0.08, 0.58, 0.85)
		var lanes: Array[int] = [0, 1, 2]
		lanes.shuffle()
		# 1 oder 2 Eisschollen, mindestens 1 Spur immer frei!
		var count: int = 2 if (int(stage["index"]) >= 3 and randf() < 0.65) else 1
		for i in range(count):
			_dodge_blocks.append({"lane": lanes[i], "y": -55.0, "hit": false, "passed": false})

	var next_blocks: Array = []
	for blk in _dodge_blocks:
		blk["y"] = float(blk["y"]) + move_dy * 1.15
		var by: float = float(blk["y"])
		var blane: int = int(blk["lane"])
		if not bool(blk["hit"]) and blane == _dodge_lane and by > SLED_Y - 108.0 and by < SLED_Y + 22.0:
			blk["hit"] = true
			if _plow_timer > 0.0 or _curve_zip_timer > 0.0:
				Sfx.play("lane", -4.0, 1.3)
				_burst(_road_center_at(by) + (float(blane) - 1.0) * 74.0, by, Color("#E7F6F8"), 10)
				_spawn_popup("Ausgewichen!", VIEW_W * 0.5, 420.0, GameData.COL_GOLD)
			else:
				_dodge_hits += 1
				_curve_slip_timer = 0.90
				_shake = 8.5
				_stamina = maxf(0.0, _stamina - 12.0)
				_warmth = maxf(0.0, _warmth - 8.0)
				Sfx.play("hit", -3.0)
				_burst(_road_center_at(by) + (float(blane) - 1.0) * 74.0, by, Color("#BBDDE1"), 12)
				_spawn_popup("Eisscholle!", VIEW_W * 0.5, 420.0, GameData.COL_ERROR)
		elif not bool(blk["passed"]) and not bool(blk["hit"]) and by > SLED_Y + 34.0:
			blk["passed"] = true
			var dg: int = _apply_coin_bonus(5)
			_bonus_coins += dg
			Sfx.play("coin", -10.0, 1.15)
		if by < DOCK_Y + 40.0:
			next_blocks.append(blk)
	_dodge_blocks = next_blocks

func _update_wind_hold(delta: float) -> void:
	_wind_total_t += delta
	_wind_gust_t -= delta
	if _wind_gust_t <= 0.0:
		_wind_gust_t = randf_range(0.65, 1.25)
		_wind_gust_dir = -_wind_gust_dir if randf() < 0.72 else _wind_gust_dir
		Sfx.play("lane", -9.0, 0.7)
	var resist: float = 0.60 if _plow_timer > 0.0 else maxf(0.45, 1.0 - float(_storm_focus_lvl) * 0.24)
	var push: float = _wind_gust_dir * 1.48 * resist
	_wind_vel = lerpf(_wind_vel, push, delta * 2.5)
	_wind_needle = clampf(_wind_needle + _wind_vel * delta, -1.0, 1.0)
	_drift_offset = lerpf(_drift_offset, _wind_needle * 66.0, delta * 6.0)
	var safe_half: float = 0.34 + float(_storm_focus_lvl) * 0.08
	if absf(_wind_needle) <= safe_half:
		_wind_good_t += delta
	else:
		_stamina = maxf(0.0, _stamina - 14.0 * delta)
		_warmth = maxf(0.0, _warmth - 10.0 * delta)

func _nudge_wind(dir: float) -> void:
	_wind_vel += dir * 1.55
	_wind_needle = clampf(_wind_needle + dir * 0.20, -1.0, 1.0)
	Sfx.play("wind_nudge", -6.5, 0.92 if dir < 0.0 else 1.12)

func _finish_wind_hold() -> void:
	if _wind_total_t > 1.0 and (_wind_good_t / _wind_total_t) >= 0.55:
		var wg: int = _apply_coin_bonus(18)
		_bonus_coins += wg
		_event_boost_timer = 1.6
		Sfx.play("rhythm_win", -4.0)
		_spawn_popup("Sturm gemeistert! +%d" % wg, VIEW_W * 0.5, 360.0, GameData.COL_GOLD)
	else:
		_spawn_popup("Sturm durchgestanden!", VIEW_W * 0.5, 360.0, GameData.COL_INK_SOFT)

func _update_lantern_tap(delta: float) -> void:
	_lantern_spawn_t -= delta
	if _lantern_spawn_t <= 0.0:
		_lantern_spawn_t = 0.95
		var max_life: float = 2.15 + float(_night_sight_lvl) * 0.55
		_lanterns.append({
			"pos": Vector2(randf_range(110.0, VIEW_W - 110.0), randf_range(240.0, 480.0)),
			"life": max_life,
			"max_life": max_life,
			"lit": false,
		})
	var alive: Array = []
	for lt in _lanterns:
		if not bool(lt["lit"]):
			lt["life"] = float(lt["life"]) - delta
			if float(lt["life"]) <= 0.0:
				_warmth = maxf(0.0, _warmth - 9.0)
				_curve_slip_timer = maxf(_curve_slip_timer, 0.5)
				Sfx.play("cheer_miss", -7.0)
				var lp: Vector2 = lt["pos"]
				_spawn_popup("Erloschen!", lp.x, lp.y, GameData.COL_ERROR)
			else:
				alive.append(lt)
	_lanterns = alive

func _try_tap_lantern(pos: Vector2) -> bool:
	for i in range(_lanterns.size()):
		var lt: Dictionary = _lanterns[i]
		if not bool(lt["lit"]):
			var lp: Vector2 = lt["pos"]
			if lp.distance_to(pos) <= 52.0:
				lt["lit"] = true
				_lantern_lit_count += 1
				var lg: int = _apply_coin_bonus(8)
				_bonus_coins += lg
				_warmth = minf(100.0, _warmth + 7.0)
				_event_boost_timer = 0.9
				Sfx.play("cheer_perfect", -5.0, 1.15)
				_burst(lp.x, lp.y, GameData.COL_GOLD_LIGHT, 10)
				_spawn_popup("+%d" % lg, lp.x, lp.y - 20.0, GameData.COL_GOLD)
				return true
	return false

func _update_buffs(delta: float) -> void:
	_curve_slip_timer = maxf(0.0, _curve_slip_timer - delta)
	_sprint_timer = maxf(0.0, _sprint_timer - delta)
	_plow_timer = maxf(0.0, _plow_timer - delta)
	_rhythm_buff_timer = maxf(0.0, _rhythm_buff_timer - delta)
	_lucky_timer = maxf(0.0, _lucky_timer - delta)
	_curve_zip_timer = maxf(0.0, _curve_zip_timer - delta)
	_event_boost_timer = maxf(0.0, _event_boost_timer - delta)
	var cd_speed: float = 2.0 if _pace == PACE_PRAISE else 1.0
	for i in range(_skill_cd.size()):
		if _skill_cd[i] > 0.0:
			_skill_cd[i] = maxf(0.0, _skill_cd[i] - delta * cd_speed)
		if _skill_flash[i] > 0.0:
			_skill_flash[i] = maxf(0.0, _skill_flash[i] - delta * 2.5)

func _charge_skills(amount: float) -> void:
	for i in range(_skill_cd.size()):
		_skill_cd[i] = maxf(0.0, _skill_cd[i] - amount)

func _apply_coin_bonus(base: int) -> int:
	var mult: float = 1.0
	if _lucky_timer > 0.0:
		mult *= 2.0
	if _rhythm_buff_timer > 0.0:
		mult *= 1.5
	return int(round(float(base) * mult))

func _is_dog_buff_active(skill_id: String) -> bool:
	match skill_id:
		"sprint": return _sprint_timer > 0.0
		"plow": return _plow_timer > 0.0
		"rhythm_boost": return _rhythm_buff_timer > 0.0
		"lucky": return _lucky_timer > 0.0
		"curve_zip": return _curve_zip_timer > 0.0
		_: return false

func _activate_skill(idx: int) -> void:
	if not _running or _finished or _paused or _choice_active:
		return
	if idx < 0 or idx >= _team_dogs.size():
		return
	if _skill_cd[idx] > 0.0:
		Sfx.play("cheer_miss", -10.0)
		return

	var dog: Dictionary = _team_dogs[idx]
	var mult := GameData.get_dog_bonus_multiplier(str(dog["id"]))
	var skill_id: String = str(dog["skill_id"])

	_skill_cd[idx] = _skill_cd_max[idx]
	_skill_flash[idx] = 1.0
	Sfx.play("skill", -3.0)
	Sfx.play_bark(str(dog["id"]))
	_burst(VIEW_W * 0.5 + _drift_offset, SLED_Y - 58.0, dog["accent"], 12)

	match skill_id:
		"sprint":
			_sprint_timer = 3.0 * mult
			_spawn_popup("%s: Sprint-Ruf!" % dog["name"], VIEW_W * 0.5, 420.0, dog["accent"])
		"cheer_heal":
			_stamina = minf(100.0, _stamina + 22.0 * mult)
			_warmth = minf(100.0, _warmth + 18.0)
			_spawn_popup("Wohlfühl-Bellen!", VIEW_W * 0.5, 420.0, GameData.COL_BERRY)
		"plow":
			_plow_timer = 4.0 * mult
			_warmth = minf(100.0, _warmth + 20.0)
			_spawn_popup("Schneepflug!", VIEW_W * 0.5, 420.0, GameData.COL_PINE)
		"rhythm_boost":
			_rhythm_buff_timer = 5.0 * mult
			_event_boost_timer = maxf(_event_boost_timer, 1.5)
			_spawn_popup("Takt-Wunder!", VIEW_W * 0.5, 420.0, GameData.COL_GOLD)
		"lucky":
			_lucky_timer = 5.0 * mult
			_curve_slip_timer = 0.0
			_spawn_popup("Glückspfote!", VIEW_W * 0.5, 420.0, GameData.COL_BERRY)
		"curve_zip":
			_curve_zip_timer = 4.0 * mult
			_curve_slip_timer = 0.0
			_spawn_popup("Brezel-Drift!", VIEW_W * 0.5, 420.0, GameData.COL_WOOD)

# ---------------- WEGGABELUNG & CHECKPUNKT ----------------
func _open_choice_modal(ctype: String, seg: Dictionary) -> void:
	_choice_active = true
	_choice_type = ctype
	Sfx.play("gate", -6.0)

	if _choice_overlay:
		_choice_overlay.queue_free()
	_choice_overlay = ColorRect.new()
	_choice_overlay.color = Color(0.14, 0.19, 0.17, 0.58)
	_choice_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_choice_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_overlay.add_child(center)

	var card := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_GOLD, 3, 20, 18)
	card.custom_minimum_size = Vector2(476, 0)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	# Aktueller Team-Status oben für klare Entscheidung!
	var status_lbl := UITheme.make_label(
		"Aktuell:  Ausdauer %d%%  ·  Wärme %d%%  ·  Laune %d%%" % [int(round(_stamina)), int(round(_warmth)), int(round(_mood))],
		14,
		GameData.COL_PINE,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	status_lbl.add_theme_stylebox_override("normal", UITheme.make_box(Color("#EFEBE1"), 12, GameData.COL_SNOW_DEEP, 1, 10, 6))

	if ctype == "fork":
		var risk_skill: String = str(seg.get("risk_skill", "ice_grip"))
		var has_skill: bool = GameData.get_skill_level(risk_skill) > 0
		var sk_name: String = str(GameData.get_team_skill(risk_skill)["name"])
		var safe_coins: int = _apply_coin_bonus(10)
		var risk_coins_ok: int = _apply_coin_bonus(22)
		var risk_coins_gamble: int = _apply_coin_bonus(26)
		# Echte Erfolgschance ohne Skill (steigt leicht mit Kurven-Halt / Kälte-Training!)
		var relevant_stat: float = _avg_corner_stat if risk_skill == "ice_grip" else _avg_cold_stat
		var chance_pct: int = clampi(int(round(45.0 + relevant_stat * 6.0)), 45, 72)

		v.add_child(UITheme.make_label("Weggabelung!", 24, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(status_lbl)

		_add_choice_option_card(
			v,
			str(seg["safe_label"]),
			"Sicherer Umweg",
			GameData.COL_SAGE,
			"Strecke/Zeit: +350 m länger (langsamer)",
			"Werte: +12 Ausdauer · +%d Münzen" % safe_coins,
			"Sicher wählen",
			GameData.COL_SAGE,
			Color("#FFFDF8"),
			func():
				Sfx.play("treat")
				_distance = maxf(0.0, _distance - 350.0)
				_stamina = minf(100.0, _stamina + 12.0)
				_bonus_coins += safe_coins
				_close_choice_modal("Sicherer Umweg! +%d" % safe_coins)
		)

		if has_skill:
			_add_choice_option_card(
				v,
				str(seg["risk_label"]),
				"Skill %s: 100%%" % sk_name,
				GameData.COL_BERRY,
				"Strecke/Zeit: +550 m Vorsprung · 1,8 s Turbo!",
				"Preis: -14 Ausdauer · -10 Wärme · +%d M" % risk_coins_ok,
				"Abkürzung nehmen!",
				GameData.COL_BERRY,
				Color("#FFFDF8"),
				func():
					Sfx.play("cheer_perfect")
					_distance += 550.0
					_event_boost_timer = 1.8
					_stamina = maxf(0.0, _stamina - 14.0)
					_warmth = maxf(0.0, _warmth - 10.0)
					_bonus_coins += risk_coins_ok
					_close_choice_modal("Abkürzung! +%d" % risk_coins_ok)
			)
		else:
			_add_choice_option_card(
				v,
				str(seg["risk_label"]),
				"Chance: %d%% (Skill fehlt)" % chance_pct,
				GameData.COL_GOLD,
				"Erfolg: +550 m · Turbo · +%d M · -10 Ausd." % risk_coins_gamble,
				"Pech: 1,6 s Rutscher · -16 Ausdauer · 0 M",
				"Risiko eingehen (%d%%)" % chance_pct,
				GameData.COL_GOLD,
				GameData.COL_INK,
				func():
					if randi() % 100 < chance_pct:
						Sfx.play("cheer_perfect")
						_distance += 550.0
						_event_boost_timer = 1.8
						_stamina = maxf(0.0, _stamina - 10.0)
						_bonus_coins += risk_coins_gamble
						_close_choice_modal("Geschafft! +%d" % risk_coins_gamble)
					else:
						Sfx.play("hit")
						_curve_slip_timer = 1.6
						_stamina = maxf(0.0, _stamina - 16.0)
						_close_choice_modal("Ausgerutscht! (%s fehlt)" % sk_name)
			)
	else:
		v.add_child(UITheme.make_label("Rast-Checkpunkt: %s" % str(seg.get("label", "Rast")), 22, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(status_lbl)

		_add_choice_option_card(
			v,
			"Kurze Verschnaufpause",
			"Zeit gegen Erholung",
			GameData.COL_SAGE,
			"Preis: +2,0 s Pause (Zeitverlust)",
			"Vorteil: +18 Ausdauer · +24 Wärme",
			"Pause machen (+2,0 s)",
			GameData.COL_SAGE,
			Color("#FFFDF8"),
			func():
				Sfx.play("treat")
				_time_elapsed += 2.0
				_stamina = minf(100.0, _stamina + 18.0)
				_warmth = minf(100.0, _warmth + 24.0)
				_close_choice_modal("Kurz verschnauft!")
		)

		_add_choice_option_card(
			v,
			"Durchfahren & anheizen",
			"Ausdauer gegen Tempo",
			GameData.COL_BERRY,
			"Vorteil: 0 s Pause · 2,8 s Turbo-Schub!",
			"Preis: -12 Ausdauer · Fähigk. +3,5 s",
			"Anheizen! (-12 Ausd.)",
			GameData.COL_BERRY,
			Color("#FFFDF8"),
			func():
				Sfx.play("skill")
				_event_boost_timer = 2.8
				_stamina = maxf(0.0, _stamina - 12.0)
				_charge_skills(3.5)
				_close_choice_modal("Voller Schwung!")
		)

func _add_choice_option_card(parent: VBoxContainer, title: String, badge_txt: String, border_col: Color, time_line: String, stat_line: String, btn_txt: String, btn_bg: Color, btn_tc: Color, on_pick: Callable) -> void:
	var oc := UITheme.make_card(Color("#FAF7F0"), 16, border_col, 2, 14, 12)
	parent.add_child(oc)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	oc.add_child(ov)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	ov.add_child(hdr)
	var tl := UITheme.make_label(title, 17, GameData.COL_PINE)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tl)
	var badge := UITheme.make_label(badge_txt, 11, Color("#FFFDF8"), HORIZONTAL_ALIGNMENT_CENTER)
	badge.add_theme_stylebox_override("normal", UITheme.make_box(border_col, 8, Color(0, 0, 0, 0), 0, 8, 3))
	hdr.add_child(badge)

	ov.add_child(UITheme.make_label(time_line, 14, GameData.COL_INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	ov.add_child(UITheme.make_label(stat_line, 14, GameData.COL_BERRY if stat_line.contains("-") else GameData.COL_SAGE, HORIZONTAL_ALIGNMENT_LEFT, true))

	var b := Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(0, 46)
	UITheme.style_button(b, btn_bg, btn_tc, 13, 16)
	b.pressed.connect(on_pick)
	ov.add_child(b)

func _close_choice_modal(popup_msg: String) -> void:
	if _choice_overlay:
		_choice_overlay.queue_free()
		_choice_overlay = null
	_choice_active = false
	_spawn_popup(popup_msg, VIEW_W * 0.5, 420.0, GameData.COL_GOLD)

func _get_current_place() -> int:
	var my_prog := clampf(_distance / maxf(1.0, _total_dist), 0.0, 1.0)
	var place := 1
	for r in _rivals:
		var rp := clampf(_time_elapsed / float(r["finish_time"]), 0.0, 1.0)
		if rp > my_prog:
			place += 1
	return place

func _finish_race() -> void:
	_finished = true
	_running = false
	_finish_timer = 0.0
	Sfx.stop_race_ambience()
	Sfx.play("finish", -2.5)
	Sfx.play_bark(_lead_id)
	var confetti := [GameData.COL_GOLD, GameData.COL_BERRY, GameData.COL_SAGE, Color("#FFFDF8")]
	for i in range(4):
		_burst(110.0 + float(i) * 105.0, SLED_Y - 70.0, confetti[i], 10)
	GameData.record_race_result(stage["id"], _time_elapsed, _bonus_coins, _perfect_curves, _rhythm_hits_total)
	_spawn_popup("Ziel erreicht!", VIEW_W * 0.5, 410.0, GameData.COL_GOLD)

func _burst(x: float, y: float, col: Color, count: int) -> void:
	for i in range(count):
		var a := TAU * float(i) / float(count) + randf_range(-0.2, 0.2)
		var spd := randf_range(55.0, 160.0)
		_particles.append({
			"x": x, "y": y,
			"vx": cos(a) * spd, "vy": sin(a) * spd,
			"life": 0.48, "max_life": 0.48,
			"r": randf_range(3.2, 6.2), "col": col,
		})

func _spawn_popup(text: String, x: float, y: float, col: Color) -> void:
	_popups.append({"text": text, "x": clampf(x, 120.0, VIEW_W - 120.0), "y": y, "life": 1.05, "col": col})

func _update_particles(delta: float) -> void:
	var alive: Array = []
	for p in _particles:
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) > 0.0:
			p["x"] = float(p["x"]) + float(p["vx"]) * delta
			p["y"] = float(p["y"]) + float(p["vy"]) * delta
			alive.append(p)
	_particles = alive

func _update_popups(delta: float) -> void:
	var alive: Array = []
	for pop in _popups:
		pop["life"] = float(pop["life"]) - delta
		if float(pop["life"]) > 0.0:
			pop["y"] = float(pop["y"]) - 36.0 * delta
			alive.append(pop)
	_popups = alive

func _update_flakes(delta: float) -> void:
	var wind_x := 16.0 + float(stage["wind_strength"]) * 85.0
	for f in _flakes:
		f["y"] = float(f["y"]) + float(f["s"]) * delta
		f["x"] = float(f["x"]) + wind_x * delta
		if float(f["y"]) > DOCK_Y:
			f["y"] = -10.0
			f["x"] = randf_range(0.0, VIEW_W)
		if float(f["x"]) > VIEW_W + 10.0:
			f["x"] = -10.0

func _try_use_snack() -> void:
	if not _running or _finished or _paused or _choice_active:
		return
	if _snack_used:
		Sfx.play("cheer_miss", -8.0)
		_spawn_popup("Snack schon benutzt!", VIEW_W * 0.5, 420.0, GameData.COL_INK_SOFT)
		return
	if GameData.coins < 15:
		Sfx.play("cheer_miss", -8.0)
		_spawn_popup("Nicht genug Münzen!", VIEW_W * 0.5, 420.0, GameData.COL_ERROR)
		return
	GameData.coins -= 15
	GameData.save_game()
	_snack_used = true
	_stamina = minf(100.0, _stamina + 18.0)
	Sfx.play("snack_crunch", -4.5)
	Sfx.play("feed", -5.5)
	_burst(VIEW_W * 0.5, SLED_Y - 40.0, GameData.COL_GOLD, 8)
	_spawn_popup("Mini-Snack! +18 Ausdauer", VIEW_W * 0.5, 420.0, GameData.COL_GOLD)

func _set_mode(mode: int) -> void:
	if not _running or _finished or _paused or _choice_active:
		return
	_pace = mode
	_mode_timer = MODE_DURATION
	match mode:
		PACE_BRAKE:
			Sfx.play("cmd_brake", -4.5, 0.96)
			_spawn_popup("Bremsen!", VIEW_W * 0.5, SLED_Y - 115.0, Color("#6FA3AE"))
		PACE_PUSH:
			Sfx.play("cmd_push", -4.5, 1.0)
			_delayed_bark_timer = 0.24
			_spawn_popup("Anfeuern!", VIEW_W * 0.5, SLED_Y - 115.0, GameData.COL_BERRY)
		PACE_PRAISE:
			Sfx.play("cmd_praise", -5.0, 1.04)
			_spawn_popup("Loben! Laune & Fähigk. x2", VIEW_W * 0.5, SLED_Y - 115.0, Color("#C97A8F"))
		PACE_WARM:
			Sfx.play("cmd_warm", -5.0, 0.88)
			_spawn_popup("Wärmen! Schutz & Wärme+", VIEW_W * 0.5, SLED_Y - 115.0, GameData.COL_GOLD)

func _step_dodge(dir: int) -> void:
	var nxt: int = clampi(_dodge_lane + dir, 0, 2)
	if nxt != _dodge_lane:
		_dodge_lane = nxt
		Sfx.play("ice_step", -6.0, 0.96 if dir < 0 else 1.10)
	else:
		Sfx.play("swipe_ui", -10.0, 0.85)

func _input(event: InputEvent) -> void:
	if _paused or _choice_active:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc == KEY_UP or kc == KEY_W:
			if _rhythm_active: _try_rhythm_hit()
			else: _set_mode(PACE_PUSH)
			return
		elif kc == KEY_DOWN or kc == KEY_S:
			_set_mode(PACE_BRAKE)
			return
		elif kc == KEY_LEFT or kc == KEY_A:
			if _dodge_active: _step_dodge(-1)
			elif _wind_active: _nudge_wind(-1.0)
			else: _set_mode(PACE_PRAISE)
			return
		elif kc == KEY_RIGHT or kc == KEY_D:
			if _dodge_active: _step_dodge(1)
			elif _wind_active: _nudge_wind(1.0)
			else: _set_mode(PACE_WARM)
			return
		elif kc == KEY_SPACE:
			if _rhythm_active: _try_rhythm_hit()
			elif _lantern_active and not _lanterns.is_empty():
				var lp0: Vector2 = _lanterns[0]["pos"]
				_try_tap_lantern(lp0)
			else: _set_mode(PACE_PUSH)
			return
	elif event.is_action_pressed("skill_1"):
		_activate_skill(0)
	elif event.is_action_pressed("skill_2"):
		_activate_skill(1)
	elif event.is_action_pressed("skill_3"):
		_activate_skill(2)
	elif event.is_action_pressed("skill_4"):
		_activate_skill(3)

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if event.pressed:
			if _pause_btn_rect.has_point(pos):
				_toggle_pause()
				return
			if _snack_btn_rect.has_point(pos):
				_try_use_snack()
				return
			for i in range(_skill_rects.size()):
				if _skill_rects[i].has_point(pos):
					_activate_skill(i)
					return
			if _lantern_active:
				if _try_tap_lantern(pos):
					return
				elif pos.y > 160.0 and pos.y < DOCK_Y:
					Sfx.play("lantern_miss", -11.0)
			if _dodge_active:
				if _dodge_btn_left.has_point(pos):
					_step_dodge(-1)
					return
				elif _dodge_btn_right.has_point(pos):
					_step_dodge(1)
					return
			if _wind_active:
				if _dodge_btn_left.has_point(pos):
					_nudge_wind(-1.0)
					return
				elif _dodge_btn_right.has_point(pos):
					_nudge_wind(1.0)
					return
			if _rhythm_active and _rhythm_btn_rect.has_point(pos):
				_try_rhythm_hit()
				return
			if not _rhythm_active and not _dodge_active and not _wind_active:
				for i in range(_pace_rects.size()):
					if _pace_rects[i].has_point(pos):
						_set_mode(_pace_rect_modes[i])
						return
			if pos.y > 106.0 and pos.y < DOCK_Y:
				_dragging = true
				_drag_start = pos
				_drag_used = false
		else:
			if _dragging and not _drag_used and _rhythm_active:
				_try_rhythm_hit()
			_dragging = false
	elif event is InputEventMouseMotion and _dragging and not _drag_used:
		var dx: float = event.position.x - _drag_start.x
		var dy: float = event.position.y - _drag_start.y
		if maxf(absf(dx), absf(dy)) >= 28.0:
			if absf(dx) >= absf(dy):
				var step_dir: int = 1 if dx > 0.0 else -1
				if _dodge_active:
					_step_dodge(step_dir)
				elif _wind_active:
					_nudge_wind(float(step_dir))
				else:
					_set_mode(PACE_WARM if step_dir > 0 else PACE_PRAISE)
			else:
				if not _dodge_active and not _wind_active:
					_set_mode(PACE_PUSH if dy < 0.0 else PACE_BRAKE)
			_drag_used = true

func _toggle_pause() -> void:
	if _finished:
		return
	Sfx.play("ui_click")
	_paused = not _paused
	if _paused:
		_show_pause_overlay()
	elif _pause_overlay:
		_pause_overlay.queue_free()
		_pause_overlay = null

func _show_pause_overlay() -> void:
	if _pause_overlay:
		_pause_overlay.queue_free()
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.14, 0.19, 0.17, 0.56)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_SAGE, 3, 28, 24)
	card.custom_minimum_size = Vector2(310, 0)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(UITheme.make_label("Kurze Pause", 24, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))

	var resume_b := Button.new()
	resume_b.text = "Weiterfahren"
	resume_b.custom_minimum_size = Vector2(0, 46)
	UITheme.style_button(resume_b, GameData.COL_BERRY, Color("#FFFDF8"), 16, 16)
	resume_b.pressed.connect(_toggle_pause)
	v.add_child(resume_b)

	var view_b := Button.new()
	view_b.text = "Ansicht: " + GameData.get_view_mode_label()
	view_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(view_b, GameData.COL_GOLD_LIGHT, GameData.COL_INK, 16, 15, GameData.COL_GOLD, 2)
	view_b.pressed.connect(func():
		GameData.cycle_view_mode()
		_apply_view_mode()
		Sfx.play("ui_click")
		_show_pause_overlay()
	)
	v.add_child(view_b)

	var restart_b := Button.new()
	restart_b.text = "Neu starten"
	restart_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(restart_b, GameData.COL_SAGE, Color("#FFFDF8"), 16, 16)
	restart_b.pressed.connect(func():
		Sfx.play("ui_click")
		get_tree().change_scene_to_file("res://scenes/race.tscn")
	)
	v.add_child(restart_b)

	var menu_b := Button.new()
	menu_b.text = "Zurück zum Hundehof"
	menu_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(menu_b, GameData.COL_SNOW_SHADOW, GameData.COL_INK, 16, 16)
	menu_b.pressed.connect(func():
		Sfx.play("ui_click")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	v.add_child(menu_b)

func _road_center_at(y: float) -> float:
	# Je weiter oben (in Fahrtrichtung), desto stärker biegt die Strecke in die Kurve!
	var t := clampf((SLED_Y - y) / SLED_Y, -0.3, 1.2)
	return VIEW_W * 0.5 + _curve_amount * 155.0 * t * t

func _draw() -> void:
	var shake_off := Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.2 else Vector2.ZERO
	draw_set_transform(shake_off)

	var bg_snow: Color = stage["bg_snow"]
	var bg_track: Color = stage["bg_track"]
	var bg_edge: Color = stage["bg_edge"]
	var seg: Dictionary = _segments[mini(_current_seg_idx, _segments.size() - 1)]
	var is_ice_seg := bool(seg.get("ice", false))
	var use_3d: bool = (GameData.view_mode != "2d")

	if not use_3d:
		# Schnee-Hintergrund
		draw_rect(Rect2(-20, -20, VIEW_W + 40, DOCK_Y + 40), bg_snow)

		# Einzigartige Atmosphäre pro Etappe
		if bool(stage.get("night", false)):
			VectorArt.draw_starfield(self, VIEW_W, DOCK_Y, _anim_time)
		if bool(stage.get("aurora", false)):
			VectorArt.draw_aurora_ribbons(self, VIEW_W, _anim_time)
		elif str(stage["id"]) == "tannenwald":
			VectorArt.draw_sun_rays(self, VIEW_W, DOCK_Y, _anim_time)
		elif str(stage["id"]) == "eissee":
			VectorArt.draw_ice_crystals(self, VIEW_W, DOCK_Y, _anim_time)

		# Geschwungene 1-Spur-Strecke zeichnen
		var strips := 24
		var strip_h := DOCK_Y / float(strips)
		for i in range(strips):
			var y0 := float(i) * strip_h
			var y1 := y0 + strip_h + 2.0
			var c0 := _road_center_at(y0)
			var c1 := _road_center_at(y1)
			var hw := ROAD_W * 0.5
			var edge_pts := PackedVector2Array([
				Vector2(c0 - hw - 10, y0), Vector2(c0 + hw + 10, y0),
				Vector2(c1 + hw + 10, y1), Vector2(c1 - hw - 10, y1),
			])
			draw_colored_polygon(edge_pts, bg_edge)
			var road_col := Color("#C3E1E6") if is_ice_seg else bg_track
			var road_pts := PackedVector2Array([
				Vector2(c0 - hw, y0), Vector2(c0 + hw, y0),
				Vector2(c1 + hw, y1), Vector2(c1 - hw, y1),
			])
			draw_colored_polygon(road_pts, road_col)

		# Mittel-Spuren / Schlittenkufen-Linien
		var dash_off := fmod(_scroll_y, 68.0)
		var dy := -68.0 + dash_off
		while dy < DOCK_Y:
			var c := _road_center_at(dy)
			var c2 := _road_center_at(dy + 30.0)
			var line_col := Color("#EBF8FA", 0.75) if is_ice_seg else Color("#D5CCBC", 0.85)
			draw_line(Vector2(c - 18.0, dy), Vector2(c2 - 18.0, dy + 30.0), line_col, 3.0, true)
			draw_line(Vector2(c + 18.0, dy), Vector2(c2 + 18.0, dy + 30.0), line_col, 3.0, true)
			dy += 68.0

		# Pfotenabdrücke im Schnee
		for pw in _pawprints:
			VectorArt.draw_pawprint(self, Vector2(float(pw["x"]), float(pw["y"])), float(pw["a"]))

		# Ziel-Bogen wenn wir nahe am Ziel sind
		var rem_d := _total_dist - _distance
		if rem_d < 780.0:
			var fin_y := SLED_Y - rem_d
			VectorArt.draw_finish_arch(self, _road_center_at(fin_y), fin_y, ROAD_W, _anim_time)

		# Kurven-Wimpel-Pfosten bei Kurven
		if str(seg["type"]) == "curve":
			var py := -50.0 + fmod(_scroll_y, 120.0)
			while py < DOCK_Y:
				var pc := _road_center_at(py)
				VectorArt.draw_curve_post(self, Vector2(pc - ROAD_W * 0.5 - 12.0, py), is_ice_seg, _anim_time)
				VectorArt.draw_curve_post(self, Vector2(pc + ROAD_W * 0.5 + 12.0, py + 48.0), is_ice_seg, _anim_time)
				py += 120.0

		# Büsche & Bäume entlang der kurvigen Strecke
		for b in _bushes:
			var by := float(b["y"])
			var bx := _road_center_at(by) + float(b["off"])
			VectorArt.draw_snow_bush(self, Vector2(bx, by), float(b["r"]), stage["tree_color"])
		for tr in _trees:
			var ty := float(tr["y"])
			var tx := _road_center_at(ty) + float(tr["off"])
			VectorArt.draw_pine_tree(self, Vector2(tx, ty), float(tr["r"]), stage["tree_color"], stage["tree_dark"])

	# Vorschau-Schild für nächste Kurve ODER nächsten Takt-Sprint (mit Vorab-Sound!)
	var next_idx := _current_seg_idx + 1
	var warn_dist := 1050.0 if _night_sight_lvl > 0 else 720.0
	if next_idx < _segments.size() and (_seg_starts[next_idx] - _distance) < warn_dist:
		var nseg: Dictionary = _segments[next_idx]
		var ntype: String = str(nseg["type"])
		if ntype == "curve":
			VectorArt.draw_curve_sign(self, Vector2(VIEW_W * 0.5, 194.0), int(nseg["dir"]), float(nseg["sharp"]), 0.5 + 0.5 * sin(_anim_time * 9.0), str(nseg.get("severity", "")))
		elif ntype == "rhythm":
			var pulse_w := 0.5 + 0.5 * sin(_anim_time * 10.0)
			var br_w := Rect2(VIEW_W * 0.5 - 115.0, 144.0, 230.0, 40.0)
			VectorArt.draw_round_box(self, br_w, 16.0, Color(0.85, 0.64, 0.25, 0.82 + 0.16 * pulse_w), Color("#FFFDF8"), 3)
			draw_string(ThemeDB.fallback_font, Vector2(br_w.position.x, br_w.position.y + 26.0), "Gleich: Takt-Sprint!", HORIZONTAL_ALIGNMENT_CENTER, br_w.size.x, 16, GameData.COL_INK)
	elif str(seg["type"]) == "curve":
		VectorArt.draw_curve_sign(self, Vector2(VIEW_W * 0.5, 194.0), int(seg["dir"]), float(seg["sharp"]), 0.5 + 0.5 * sin(_anim_time * 9.0), str(seg.get("severity", "")))

	if not use_3d:
		# Laternen-Kegel auf Nacht-Etappe (wächst mit Nacht-Blick Lv.1 -> Lv.2!)
		if bool(stage.get("night", false)):
			var cone_w: float = 220.0 if _night_sight_lvl >= 2 else (170.0 if _night_sight_lvl >= 1 else 95.0)
			var cone_h: float = 460.0 if _night_sight_lvl >= 2 else (390.0 if _night_sight_lvl >= 1 else 210.0)
			var sx := _road_center_at(SLED_Y) + _drift_offset
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx - 18.0, SLED_Y - 20.0),
				Vector2(sx + 18.0, SLED_Y - 20.0),
				Vector2(sx + cone_w + _curve_amount * 70.0, SLED_Y - cone_h),
				Vector2(sx - cone_w + _curve_amount * 70.0, SLED_Y - cone_h),
			]), Color("#F5DCA0", 0.24 if _night_sight_lvl >= 2 else (0.20 if _night_sight_lvl >= 1 else 0.14)))

		# Team & Schlitten
		_draw_player_team()

		# Eisschollen im Slalom-Minispiel zeichnen
		if _dodge_active:
			for blk in _dodge_blocks:
				var by: float = float(blk["y"])
				var bx: float = _road_center_at(by) + (float(int(blk["lane"])) - 1.0) * 74.0
				VectorArt.draw_round_box(self, Rect2(bx - 27.0, by - 22.0, 54.0, 44.0), 12.0, Color("#B8DCE2"), Color("#6FA3AE"), 3)
				draw_line(Vector2(bx - 16.0, by + 10.0), Vector2(bx + 14.0, by - 12.0), Color("#FFFFFF", 0.85), 4.0, true)

	# Leuchtende Laternen im Nacht-Minispiel
	if _lantern_active:
		for lt in _lanterns:
			if bool(lt["lit"]):
				continue
			var lp: Vector2 = lt["pos"]
			var frac: float = clampf(float(lt["life"]) / float(lt["max_life"]), 0.0, 1.0)
			draw_circle(lp, 44.0, Color("#F5DCA0", 0.24))
			draw_arc(lp, 34.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 28, GameData.COL_GOLD_LIGHT, 5.0, true)
			VectorArt.draw_round_box(self, Rect2(lp.x - 14.0, lp.y - 18.0, 28.0, 36.0), 8.0, GameData.COL_GOLD, Color("#8B5E3C"), 2)
			draw_circle(lp, 7.0, Color("#FFF7DF"))

	# Wind-Streifen & (in 2D) Flocken
	if float(stage["wind_strength"]) > 0.4 or str(seg["type"]) == "wind":
		VectorArt.draw_wind_streaks(self, VIEW_W, DOCK_Y, _anim_time, 1.2 if str(seg["type"]) == "wind" else float(stage["wind_strength"]))
	if not use_3d:
		for f in _flakes:
			draw_circle(Vector2(f["x"], f["y"]), float(f["r"]), Color("#FFFFFF", 0.65))

	# Partikel
	for p in _particles:
		var a := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var c: Color = p["col"]
		draw_circle(Vector2(p["x"], p["y"]), float(p["r"]) * a, Color(c.r, c.g, c.b, c.a * a))

	# Popups
	var font := ThemeDB.fallback_font
	for pop in _popups:
		var a := clampf(float(pop["life"]) / 1.05, 0.0, 1.0)
		var c: Color = pop["col"]
		draw_string(font, Vector2(float(pop["x"]) - 120.0, float(pop["y"])), str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 19, Color(c.r, c.g, c.b, a))

	draw_set_transform(Vector2.ZERO)

	# --- HUD ---
	_draw_top_hud(font, seg)
	if not _running and not _finished:
		var txt := str(maxi(1, int(ceil(_countdown))))
		VectorArt.draw_ellipse(self, Vector2(VIEW_W * 0.5, 420.0), 56.0, 56.0, Color("#FFFDF8", 0.94), 32)
		draw_arc(Vector2(VIEW_W * 0.5, 420.0), 56.0, 0.0, TAU, 36, GameData.COL_BERRY, 5.0, true)
		draw_string(font, Vector2(VIEW_W * 0.5 - 50.0, 438.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 50, GameData.COL_PINE)

	_draw_bottom_dock(font)

func _draw_player_team() -> void:
	var n := _team_dogs.size()
	var sled_x := _road_center_at(SLED_Y) + _drift_offset
	var scarf_col: Color = GameData.get_scarf_style()["color"]
	var run_phase := _scroll_y * 0.088
	var base_scale := 0.94 if n <= 2 else (0.86 if n == 3 else 0.78)
	var tilt := clampf(_curve_amount * 0.65 - _drift_offset * 0.01, -1.0, 1.0)

	var spread: float = 0.68 if _pace == PACE_WARM else 1.0
	var dog_pos: Array[Vector2] = []
	if n == 1:
		dog_pos.append(Vector2(sled_x + _curve_amount * 8.0, SLED_Y - 72.0))
	elif n == 2:
		dog_pos.append(Vector2(sled_x - 24.0 * spread + _curve_amount * 8.0, SLED_Y - 70.0))
		dog_pos.append(Vector2(sled_x + 24.0 * spread + _curve_amount * 8.0, SLED_Y - 70.0))
	elif n == 3:
		dog_pos.append(Vector2(sled_x + _curve_amount * 14.0, SLED_Y - 106.0))
		dog_pos.append(Vector2(sled_x - 26.0 * spread + _curve_amount * 6.0, SLED_Y - 60.0))
		dog_pos.append(Vector2(sled_x + 26.0 * spread + _curve_amount * 6.0, SLED_Y - 60.0))
	else:
		dog_pos.append(Vector2(sled_x - 24.0 * spread + _curve_amount * 14.0, SLED_Y - 104.0))
		dog_pos.append(Vector2(sled_x + 24.0 * spread + _curve_amount * 14.0, SLED_Y - 104.0))
		dog_pos.append(Vector2(sled_x - 26.0 * spread + _curve_amount * 6.0, SLED_Y - 58.0))
		dog_pos.append(Vector2(sled_x + 26.0 * spread + _curve_amount * 6.0, SLED_Y - 58.0))

	for dp in dog_pos:
		draw_line(Vector2(sled_x, SLED_Y - 26.0), dp + Vector2(0.0, 6.0), Color("#8B5E3C", 0.78), 2.4, true)
	for i in range(n):
		VectorArt.draw_dog_topdown(self, dog_pos[i], _team_dogs[i], scarf_col, run_phase + float(i) * 1.4, base_scale)
	VectorArt.draw_sled_topdown(self, Vector2(sled_x, SLED_Y), GameData.get_sled_style(), GameData.get_musher_style(), tilt, run_phase, 0.96)

	# Aktive Aura um das Gespann bei Koda (Kraft-Zug), Brezel (Kurven-Flitzer), Wärmen oder Loben
	if _plow_timer > 0.0:
		draw_arc(Vector2(sled_x, SLED_Y - 40.0), 64.0, PI, TAU, 24, GameData.COL_SAGE, 5.0, true)
	if _curve_zip_timer > 0.0:
		draw_arc(Vector2(sled_x, SLED_Y - 30.0), 58.0, 0.0, TAU, 28, GameData.COL_GOLD, 3.0, true)
	if _pace == PACE_WARM:
		draw_arc(Vector2(sled_x, SLED_Y - 48.0), 56.0, 0.0, TAU, 28, Color("#F5DCA0", 0.85), 4.0, true)
	elif _pace == PACE_PRAISE:
		draw_arc(Vector2(sled_x, SLED_Y - 48.0), 58.0, 0.0, TAU, 28, Color("#D98695", 0.85), 4.0, true)

	if _sprint_timer > 0.0 or _event_boost_timer > 0.0 or _pace == PACE_PUSH:
		for k in range(3):
			var lx := sled_x - 32.0 + float(k) * 32.0
			var ly := SLED_Y + 42.0 + fmod(_anim_time * 380.0 + float(k) * 24.0, 44.0)
			draw_line(Vector2(lx, ly), Vector2(lx, ly + 20.0), Color("#D9A441", 0.62), 3.0, true)

func _draw_top_hud(font: Font, seg: Dictionary) -> void:
	# Klar strukturiertes 3-Reihen-HUD (mit Ausdauer, Wärme & Laune)
	VectorArt.draw_round_box(self, Rect2(8, 8, VIEW_W - 16, 118), 18.0, Color("#FFFDF8", 0.94), GameData.COL_SNOW_DEEP, 2)

	# Reihe 1: Pause | Platz | Zeit | Münzen
	VectorArt.draw_round_box(self, _pause_btn_rect, 11.0, GameData.COL_SNOW_SHADOW)
	draw_rect(Rect2(_pause_btn_rect.position.x + 13, _pause_btn_rect.position.y + 10, 5, 18), GameData.COL_PINE)
	draw_rect(Rect2(_pause_btn_rect.position.x + 24, _pause_btn_rect.position.y + 10, 5, 18), GameData.COL_PINE)

	var place := _get_current_place()
	VectorArt.draw_round_box(self, Rect2(66, 14, 98, 40), 12.0, GameData.COL_BERRY if place == 1 else GameData.COL_SAGE)
	draw_string(font, Vector2(66, 41), "%d. Platz" % place, HORIZONTAL_ALIGNMENT_CENTER, 98.0, 17, Color("#FFFDF8"))

	draw_string(font, Vector2(168, 42), GameData.format_time(_time_elapsed), HORIZONTAL_ALIGNMENT_CENTER, 192.0, 24, GameData.COL_PINE)

	VectorArt.draw_round_box(self, Rect2(366, 14, 70, 40), 12.0, Color("#EFEBE1"))
	draw_string(font, Vector2(366, 40), "%d km/h" % int(round(_speed * 0.115)), HORIZONTAL_ALIGNMENT_CENTER, 70.0, 13, GameData.COL_PINE)

	VectorArt.draw_round_box(self, Rect2(442, 14, 80, 40), 12.0, Color("#F6EFE2"), GameData.COL_GOLD, 2)
	draw_string(font, Vector2(442, 41), "+%d" % _bonus_coins, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 17, GameData.COL_GOLD)

	# Reihe 2: Etappen-Fortschritt (volle Breite mit Prozent)
	var bar_x := 20.0
	var bar_w := 446.0
	var bar_y := 66.0
	VectorArt.draw_round_box(self, Rect2(bar_x, bar_y, bar_w, 10), 5.0, GameData.COL_SNOW_SHADOW)
	var my_prog := clampf(_distance / maxf(1.0, _total_dist), 0.0, 1.0)
	VectorArt.draw_round_box(self, Rect2(bar_x, bar_y, maxf(10.0, bar_w * my_prog), 10), 5.0, GameData.COL_SAGE)
	for r in _rivals:
		var rp := clampf(_time_elapsed / float(r["finish_time"]), 0.0, 1.0)
		draw_circle(Vector2(bar_x + bar_w * rp, bar_y + 5.0), 5.0, r["col"])
	draw_circle(Vector2(bar_x + bar_w * my_prog, bar_y + 5.0), 7.5, GameData.COL_BERRY)
	draw_circle(Vector2(bar_x + bar_w * my_prog, bar_y + 5.0), 3.0, Color("#FFFDF8"))
	draw_string(font, Vector2(472, 76), "%d%%" % int(round(my_prog * 100.0)), HORIZONTAL_ALIGNMENT_RIGHT, 48.0, 13, GameData.COL_INK_SOFT)

	# Reihe 3: 3 gleichbreite Statusleisten (Ausdauer | Wärme | Laune)
	var col_w: float = 158.0
	var cols := [
		["Ausdauer", _stamina, GameData.COL_SAGE if _stamina >= 35.0 else GameData.COL_ERROR, 20.0],
		["Wärme", _warmth, GameData.COL_GOLD if _warmth >= 40.0 else Color("#6FA3AE"), 191.0],
		["Laune", _mood, Color("#C97A8F") if _mood >= 45.0 else GameData.COL_ERROR, 362.0],
	]
	for cl in cols:
		var cx: float = float(cl[3])
		var cv: float = float(cl[1])
		draw_string(font, Vector2(cx, 97), str(cl[0]), HORIZONTAL_ALIGNMENT_LEFT, 95.0, 13, GameData.COL_INK_SOFT)
		draw_string(font, Vector2(cx + 96.0, 97), "%d%%" % int(round(cv)), HORIZONTAL_ALIGNMENT_RIGHT, 62.0, 12, GameData.COL_PINE)
		VectorArt.draw_round_box(self, Rect2(cx, 102, col_w, 12), 6.0, GameData.COL_SNOW_SHADOW)
		VectorArt.draw_round_box(self, Rect2(cx, 102, maxf(6.0, col_w * (cv / 100.0)), 12), 6.0, cl[2])

	# Abschnitts-Pill + aktive Buff-Pills direkt unter dem HUD
	VectorArt.draw_round_box(self, Rect2(14, 132, 148, 28), 14.0, Color("#F4E9EC", 0.96), GameData.COL_SNOW_DEEP, 1)
	draw_string(font, Vector2(20, 151), str(seg.get("label", "Weggabelung")), HORIZONTAL_ALIGNMENT_CENTER, 136.0, 12, GameData.COL_BERRY)

	var buffs: Array = []
	if _sprint_timer > 0.0: buffs.append(["Sprint %.1fs" % _sprint_timer, Color("#88B4C4")])
	if _plow_timer > 0.0: buffs.append(["Pflug %.1fs" % _plow_timer, GameData.COL_PINE])
	if _rhythm_buff_timer > 0.0: buffs.append(["Takt+ %.1fs" % _rhythm_buff_timer, GameData.COL_GOLD])
	if _lucky_timer > 0.0: buffs.append(["Glück x2 %.1fs" % _lucky_timer, GameData.COL_BERRY])
	if _curve_zip_timer > 0.0: buffs.append(["Drift %.1fs" % _curve_zip_timer, GameData.COL_WOOD])
	var bx := 168.0
	for b in buffs:
		var bw := 98.0
		if bx + bw > _snack_btn_rect.position.x - 4.0:
			break
		VectorArt.draw_round_box(self, Rect2(bx, 132, bw, 28), 14.0, b[1], Color("#FFFDF8"), 1)
		draw_string(font, Vector2(bx, 151), str(b[0]), HORIZONTAL_ALIGNMENT_CENTER, bw, 12, Color("#FFFDF8"))
		bx += bw + 5.0

	# Einmaliger Mini-Snack für Ausdauer (1x pro Rennen mit Münzen!)
	var can_snack: bool = (not _snack_used) and GameData.coins >= 15
	var s_bg: Color = GameData.COL_GOLD if can_snack else Color("#8E8A82", 0.72)
	var s_tc: Color = GameData.COL_INK if can_snack else Color("#EFECE6")
	var s_txt: String = "Snack 15M (+18)" if not _snack_used else "Snack leer (0/1)"
	VectorArt.draw_round_box(self, _snack_btn_rect, 14.0, s_bg, Color("#FFFDF8"), 2 if can_snack else 1)
	draw_string(font, Vector2(_snack_btn_rect.position.x, _snack_btn_rect.position.y + 19.0), s_txt, HORIZONTAL_ALIGNMENT_CENTER, _snack_btn_rect.size.x, 12, s_tc)

func _draw_bottom_dock(font: Font) -> void:
	VectorArt.draw_round_box(self, Rect2(0, DOCK_Y, VIEW_W, VIEW_H - DOCK_Y), 0.0, Color("#2F453B"))
	draw_line(Vector2(0, DOCK_Y), Vector2(VIEW_W, DOCK_Y), GameData.COL_GOLD, 3.0)

	if _rhythm_active:
		# Rhythmus-Minispiel Leiste!
		var r := _rhythm_btn_rect
		var extra := float(_storm_focus_lvl) * 0.025 + (0.055 if _rhythm_buff_timer > 0.0 else 0.0)
		var in_gold := absf(_rhythm_phase - 0.80) <= (0.085 + extra) and not _rhythm_locked
		VectorArt.draw_round_box(self, r, 24.0, GameData.COL_GOLD if in_gold else Color("#40594E"), GameData.COL_GOLD_LIGHT, 3)

		# Beat-Punkte oben
		for i in range(_rhythm_beats_total):
			var px := r.position.x + r.size.x * 0.5 + (float(i) - float(_rhythm_beats_total - 1) * 0.5) * 24.0
			var col := Color(1, 1, 1, 0.28)
			if i < _rhythm_results.size():
				col = GameData.COL_GOLD_LIGHT if _rhythm_results[i] == 2 else (GameData.COL_SAGE_LIGHT if _rhythm_results[i] == 1 else GameData.COL_ERROR)
			draw_circle(Vector2(px, r.position.y + 15.0), 6.0, col)

		draw_string(font, Vector2(r.position.x, r.position.y + 42.0), "TAKT-SPRINT!  Tippen / Leertaste", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, GameData.COL_INK if in_gold else Color("#FFFDF8"))

		var bar_r := Rect2(r.position.x + 28.0, r.position.y + r.size.y - 14.0, r.size.x - 56.0, 7.0)
		VectorArt.draw_round_box(self, bar_r, 3.5, Color(0, 0, 0, 0.28))
		var zs := bar_r.position.x + bar_r.size.x * clampf(0.80 - 0.085 - extra, 0.0, 1.0)
		var ze := bar_r.position.x + bar_r.size.x * clampf(0.80 + 0.085 + extra, 0.0, 1.0)
		VectorArt.draw_round_box(self, Rect2(zs, bar_r.position.y - 1.0, ze - zs, 9.0), 4.0, GameData.COL_GOLD_LIGHT)
		# Kleiner Zielpunkt-Zeiger genau bei 0.80
		var sweet_x := bar_r.position.x + bar_r.size.x * 0.80
		draw_colored_polygon(PackedVector2Array([
			Vector2(sweet_x, bar_r.position.y - 2.0),
			Vector2(sweet_x - 5.0, bar_r.position.y - 8.0),
			Vector2(sweet_x + 5.0, bar_r.position.y - 8.0),
		]), Color("#FFFDF8"))
		draw_circle(Vector2(bar_r.position.x + bar_r.size.x * _rhythm_phase, bar_r.position.y + 3.5), 7.5, Color("#FFFDF8"))
	elif _dodge_active:
		VectorArt.draw_round_box(self, _dodge_btn_left, 16.0, Color("#6FA3AE"), Color("#FFFDF8"), 2)
		draw_string(font, Vector2(_dodge_btn_left.position.x, _dodge_btn_left.position.y + 39.0), "<- Links ausweichen", HORIZONTAL_ALIGNMENT_CENTER, _dodge_btn_left.size.x, 18, Color("#FFFDF8"))
		VectorArt.draw_round_box(self, _dodge_btn_right, 16.0, Color("#6FA3AE"), Color("#FFFDF8"), 2)
		draw_string(font, Vector2(_dodge_btn_right.position.x, _dodge_btn_right.position.y + 39.0), "Rechts ausweichen ->", HORIZONTAL_ALIGNMENT_CENTER, _dodge_btn_right.size.x, 18, Color("#FFFDF8"))
	elif _wind_active:
		# Balance-Anzeige zwischen den beiden Drück-Buttons
		VectorArt.draw_round_box(self, _dodge_btn_left, 16.0, Color("#567465"), Color("#FFFDF8"), 2)
		draw_string(font, Vector2(_dodge_btn_left.position.x, _dodge_btn_left.position.y + 42.0), "<- Gegenhalten", HORIZONTAL_ALIGNMENT_CENTER, _dodge_btn_left.size.x, 16, Color("#FFFDF8"))
		VectorArt.draw_round_box(self, _dodge_btn_right, 16.0, Color("#567465"), Color("#FFFDF8"), 2)
		draw_string(font, Vector2(_dodge_btn_right.position.x, _dodge_btn_right.position.y + 42.0), "Gegenhalten ->", HORIZONTAL_ALIGNMENT_CENTER, _dodge_btn_right.size.x, 16, Color("#FFFDF8"))
		# Schmale Wind-Zeiger-Leiste direkt darüber
		var wb := Rect2(44.0, 690.0, VIEW_W - 88.0, 22.0)
		var safe_h: float = 0.34 + float(_storm_focus_lvl) * 0.08
		VectorArt.draw_round_box(self, wb, 11.0, Color("#B85050", 0.85), Color("#FFFDF8"), 2)
		var sx0: float = wb.position.x + wb.size.x * (0.5 - safe_h * 0.46)
		VectorArt.draw_round_box(self, Rect2(sx0, wb.position.y + 2.0, wb.size.x * safe_h * 0.92, wb.size.y - 4.0), 9.0, GameData.COL_SAGE)
		var nx: float = wb.position.x + wb.size.x * (0.5 + _wind_needle * 0.46)
		draw_circle(Vector2(nx, wb.position.y + wb.size.y * 0.5), 11.0, GameData.COL_GOLD_LIGHT)
		draw_circle(Vector2(nx, wb.position.y + wb.size.y * 0.5), 6.0, GameData.COL_PINE)
	elif _lantern_active:
		VectorArt.draw_round_box(self, _rhythm_btn_rect, 20.0, Color("#4C4332"), GameData.COL_GOLD, 3)
		draw_string(font, Vector2(_rhythm_btn_rect.position.x, _rhythm_btn_rect.position.y + 40.0), "LATERNEN ANTIPPEN! (%d angezündet)" % _lantern_lit_count, HORIZONTAL_ALIGNMENT_CENTER, _rhythm_btn_rect.size.x, 17, GameData.COL_GOLD_LIGHT)
	else:
		# 4 Swipe-Fahrmodi: Loben | Anfeuern | Bremsen | Wärmen (mit Rückkehr-Timer zu Neutral!)
		var labels := ["<- Loben\nLaune & Fähigk.", "Anfeuern\n[Hoch] Tempo", "Bremsen\n[Runter] Kurve", "Wärmen ->\nKälte & Wind"]
		var active_cols := [Color("#C97A8F"), Color("#C86D4A"), Color("#6FA3AE"), GameData.COL_GOLD]
		var active_tcs := [Color("#FFFDF8"), Color("#FFFDF8"), Color("#FFFDF8"), GameData.COL_INK]
		for i in range(4):
			var br: Rect2 = _pace_rects[i]
			var mode_id: int = _pace_rect_modes[i]
			var act: bool = (_pace == mode_id)
			var tc_top: Color = active_tcs[i] if act else Color("#FFFDF8")
			var tc_sub: Color = active_tcs[i] if act else Color("#E9EFEA")
			VectorArt.draw_round_box(
				self, br, 14.0,
				active_cols[i] if act else Color("#3E564B"),
				Color("#FFFDF8") if act else Color("#5C786B"),
				3 if act else 1
			)
			var lines: PackedStringArray = str(labels[i]).split("\n")
			draw_string(font, Vector2(br.position.x, br.position.y + 26.0), lines[0], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 15, tc_top)
			draw_string(font, Vector2(br.position.x, br.position.y + 45.0), lines[1], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 11, tc_sub)
			if act:
				var tf: float = clampf(_mode_timer / MODE_DURATION, 0.0, 1.0)
				VectorArt.draw_round_box(self, Rect2(br.position.x + 12.0, br.position.y + 52.0, (br.size.x - 24.0) * tf, 5.0), 2.5, Color("#FFFDF8") if i == 3 else GameData.COL_GOLD_LIGHT)
		if _pace == PACE_NEUTRAL:
			draw_string(font, Vector2(0.0, 813.0), "Modus: Neutral (Swipe: <- Loben | Hoch | Runter | Wärmen ->)", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 11, Color("#C6D3CC"))
		else:
			draw_string(font, Vector2(0.0, 813.0), "Zurück auf Neutral in %.1f s" % _mode_timer, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 11, GameData.COL_GOLD_LIGHT)

	# Hunde-Fähigkeits-Buttons (2..4)
	var scarf_col: Color = GameData.get_scarf_style()["color"]
	for i in range(_team_dogs.size()):
		var dog: Dictionary = _team_dogs[i]
		var br: Rect2 = _skill_rects[i]
		var cd := _skill_cd[i]
		var ready := cd <= 0.0
		var is_active_buff := _is_dog_buff_active(str(dog["skill_id"]))
		var bg := Color("#FFFDF8") if ready else Color("#3B5247")
		var border_col := GameData.COL_BERRY if is_active_buff else (GameData.COL_GOLD if ready else Color("#5A7568"))
		if _skill_flash[i] > 0.0 or is_active_buff:
			bg = Color(dog["accent"]).lerp(Color("#FFFDF8"), 0.55)
		VectorArt.draw_round_box(self, br, 18.0, bg, border_col, 4 if (ready or is_active_buff) else 2)
		VectorArt.draw_dog_portrait(self, Vector2(br.position.x + br.size.x * 0.5, br.position.y + 36.0), 25.0, dog, scarf_col, (not ready) and (not is_active_buff))
		if is_active_buff:
			draw_string(font, Vector2(br.position.x, br.position.y + 84.0), "AKTIV!", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 14, GameData.COL_PINE)
		elif not ready:
			var frac := 1.0 - clampf(cd / maxf(0.1, _skill_cd_max[i]), 0.0, 1.0)
			var lr := Rect2(br.position.x + 12.0, br.position.y + 68.0, br.size.x - 24.0, 6.0)
			VectorArt.draw_round_box(self, lr, 3.0, Color(0, 0, 0, 0.3))
			VectorArt.draw_round_box(self, Rect2(lr.position.x, lr.position.y, lr.size.x * frac, 6.0), 3.0, GameData.COL_GOLD_LIGHT)
			draw_string(font, Vector2(br.position.x, br.position.y + 92.0), "%ds" % int(ceil(cd)), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 15, Color("#DDE5E0"))
		else:
			draw_string(font, Vector2(br.position.x, br.position.y + 80.0), str(dog["skill_short"]), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 16, GameData.COL_PINE)
			draw_string(font, Vector2(br.position.x, br.position.y + 97.0), "[%d] Bereit!" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 12, GameData.COL_BERRY)
