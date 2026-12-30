extends Control
## Hundehof-Hub von "Pfoten im Schnee": Etappen, Rudel & Pflege, Fertigkeiten, Styling.

const UITheme := preload("res://scripts/ui_theme.gd")
const Widgets := preload("res://scripts/widgets.gd")
const Hero3DBanner := preload("res://scripts/hero_3d_banner.gd")

var _current_tab: int = 0
var _coin_label: Label
var _mute_btn: Button
var _hero_holder: Control
var _hero_3d: Control
var _hero_2d: Control
var _tab_buttons: Array[Button] = []
var _content_box: VBoxContainer
var _scroll: ScrollContainer
var _profile_overlay: Control
var _toast_label: Label
var _toast_timer: float = 0.0

func _ready() -> void:
	_current_tab = GameData.requested_hub_tab
	GameData.requested_hub_tab = 0
	_build_ui()
	_switch_tab(_current_tab, false)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label:
			_toast_label.visible = false

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = GameData.COL_SNOW
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# --- TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_v.add_child(top_bar)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", -2)
	top_bar.add_child(title_v)
	title_v.add_child(UITheme.make_label("Pfoten im Schnee", 26, GameData.COL_PINE))
	title_v.add_child(UITheme.make_label("Schlittenhund-Hundehof", 14, GameData.COL_SAGE))

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", UITheme.make_box(GameData.COL_CARD, 18, GameData.COL_GOLD, 2, 12, 8))
	top_bar.add_child(coin_pill)
	var coin_h := HBoxContainer.new()
	coin_h.add_theme_constant_override("separation", 6)
	coin_pill.add_child(coin_h)
	coin_h.add_child(Widgets.CoinIcon.new(22.0))
	_coin_label = UITheme.make_label(str(GameData.coins), 19, GameData.COL_INK)
	coin_h.add_child(_coin_label)

	_mute_btn = Button.new()
	_mute_btn.text = "Optionen"
	_mute_btn.custom_minimum_size = Vector2(96, 44)
	_mute_btn.pressed.connect(func():
		Sfx.play("ui_click")
		_open_options_modal()
	)
	top_bar.add_child(_mute_btn)

	# --- ANIMIERTE TEAM-VORSCHAU (3D Hero-Banner oder 2D-Stil) ---
	_hero_holder = Control.new()
	_hero_holder.custom_minimum_size = Vector2(0, 186)
	root_v.add_child(_hero_holder)
	_sync_hero_banner()

	# --- 4 TABS ---
	var tab_h := HBoxContainer.new()
	tab_h.add_theme_constant_override("separation", 6)
	root_v.add_child(tab_h)

	var tab_names := ["Etappen", "Rudel", "Skills", "Styling"]
	_tab_buttons.clear()
	for i in range(tab_names.size()):
		var b := Button.new()
		b.text = tab_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		var idx := i
		b.pressed.connect(func(): _switch_tab(idx, true))
		tab_h.add_child(b)
		_tab_buttons.append(b)

	# --- SCROLLBARER INHALT ---
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(_scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	_scroll.add_child(_content_box)

	# --- TOAST ---
	_toast_label = UITheme.make_label("", 14, Color("#FFFDF8"), HORIZONTAL_ALIGNMENT_CENTER, true)
	_toast_label.visible = false
	_toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_label.offset_left = 36
	_toast_label.offset_right = -36
	_toast_label.offset_top = -70
	_toast_label.offset_bottom = -26
	_toast_label.add_theme_stylebox_override("normal", UITheme.make_box(GameData.COL_PINE, 16, Color(0, 0, 0, 0), 0, 14, 8))
	add_child(_toast_label)

func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 2.2

func _sync_hero_banner() -> void:
	if not _hero_holder:
		return
	var use_3d: bool = (GameData.view_mode != "2d")
	if use_3d:
		if not _hero_3d:
			_hero_3d = Hero3DBanner.new()
			_hero_3d.set_anchors_preset(Control.PRESET_FULL_RECT)
			_hero_holder.add_child(_hero_3d)
		_hero_3d.visible = true
		_hero_3d.call("refresh_team")
		if _hero_2d:
			_hero_2d.visible = false
	else:
		if not _hero_2d:
			_hero_2d = Widgets.TeamHeroPreview.new()
			_hero_2d.set_anchors_preset(Control.PRESET_FULL_RECT)
			_hero_holder.add_child(_hero_2d)
		_hero_2d.visible = true
		if _hero_3d:
			_hero_3d.visible = false

func _refresh_header() -> void:
	_coin_label.text = str(GameData.coins)
	_mute_btn.text = "Optionen"
	UITheme.style_button(_mute_btn, GameData.COL_CARD, GameData.COL_PINE, 14, 13, GameData.COL_SAGE_LIGHT, 2)
	_sync_hero_banner()

func _open_options_modal() -> void:
	if _profile_overlay:
		_profile_overlay.queue_free()

	_profile_overlay = ColorRect.new()
	_profile_overlay.color = Color(0.15, 0.20, 0.18, 0.56)
	_profile_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.add_child(center)

	var panel := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_SAGE, 3, 24, 20)
	panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UITheme.make_label("Optionen", 22, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))

	var sound_b := Button.new()
	sound_b.text = "Sound: AN" if not GameData.muted else "Sound: AUS"
	sound_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(sound_b, GameData.COL_SAGE if not GameData.muted else GameData.COL_SNOW_SHADOW, Color("#FFFDF8") if not GameData.muted else GameData.COL_INK, 14, 15)
	sound_b.pressed.connect(func():
		GameData.muted = not GameData.muted
		GameData.save_game()
		Sfx.sync_mute()
		if not GameData.muted:
			Sfx.play("ui_click")
		_open_options_modal()
	)
	v.add_child(sound_b)

	var music_b := Button.new()
	music_b.text = "Musik: AN" if GameData.music_enabled else "Musik: AUS"
	music_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(music_b, GameData.COL_SAGE_LIGHT if GameData.music_enabled else GameData.COL_SNOW_SHADOW, GameData.COL_PINE if GameData.music_enabled else GameData.COL_INK, 14, 15)
	music_b.pressed.connect(func():
		GameData.music_enabled = not GameData.music_enabled
		GameData.save_game()
		Sfx.sync_mute()
		Sfx.play("ui_click")
		_open_options_modal()
	)
	v.add_child(music_b)

	var view_b := Button.new()
	view_b.text = "Ansicht: " + GameData.get_view_mode_label()
	view_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(view_b, GameData.COL_GOLD_LIGHT, GameData.COL_INK, 14, 15, GameData.COL_GOLD, 2)
	view_b.pressed.connect(func():
		GameData.cycle_view_mode()
		_sync_hero_banner()
		Sfx.play("ui_click")
		_open_options_modal()
	)
	v.add_child(view_b)

	var save_b := Button.new()
	save_b.text = "Speichern"
	save_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(save_b, GameData.COL_GOLD_LIGHT, GameData.COL_INK, 14, 15)
	save_b.pressed.connect(func():
		GameData.save_game()
		Sfx.play("coin")
		_show_toast("Spielstand gespeichert!")
	)
	v.add_child(save_b)

	var load_b := Button.new()
	load_b.text = "Laden"
	load_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(load_b, GameData.COL_CARD, GameData.COL_PINE, 14, 15, GameData.COL_SAGE_LIGHT, 2)
	load_b.pressed.connect(func():
		var ok: bool = GameData.load_game()
		if ok:
			Sfx.play("unlock")
			_show_toast("Spielstand geladen!")
			_profile_overlay.queue_free()
			_profile_overlay = null
			_rebuild_tab(false)
		else:
			Sfx.play("cheer_miss")
			_show_toast("Kein Speicherstand gefunden.")
	)
	v.add_child(load_b)

	var guide_b := Button.new()
	guide_b.text = "Anleitung"
	guide_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(guide_b, GameData.COL_BERRY_LIGHT, Color("#FFFDF8"), 14, 15)
	guide_b.pressed.connect(func():
		Sfx.play("ui_click")
		_open_guide_modal()
	)
	v.add_child(guide_b)

	var reset_b := Button.new()
	reset_b.text = "Neustart (Fortschritt löschen)"
	reset_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(reset_b, GameData.COL_BERRY_SOFT, GameData.COL_ERROR, 14, 13, GameData.COL_ERROR, 1)
	reset_b.pressed.connect(func():
		Sfx.play("cheer_miss")
		_open_reset_confirm_modal()
	)
	v.add_child(reset_b)

	var close_b := Button.new()
	close_b.text = "Schließen"
	close_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(close_b, GameData.COL_PINE, Color("#FFFDF8"), 14, 15)
	close_b.pressed.connect(func():
		Sfx.play("ui_click")
		_profile_overlay.queue_free()
		_profile_overlay = null
	)
	v.add_child(close_b)

func _open_reset_confirm_modal() -> void:
	if _profile_overlay:
		_profile_overlay.queue_free()

	_profile_overlay = ColorRect.new()
	_profile_overlay.color = Color(0.15, 0.20, 0.18, 0.62)
	_profile_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.add_child(center)

	var panel := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_ERROR, 3, 22, 20)
	panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(UITheme.make_label("Wirklich neu starten?", 20, GameData.COL_ERROR, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.make_label("Alle Münzen, Hunde, Skills und Bestzeiten werden zurückgesetzt.", 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, true))

	var yes_b := Button.new()
	yes_b.text = "Ja, alles neu starten"
	yes_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(yes_b, GameData.COL_ERROR, Color("#FFFDF8"), 14, 15)
	yes_b.pressed.connect(func():
		GameData.reset_game()
		Sfx.play("ui_click")
		_profile_overlay.queue_free()
		_profile_overlay = null
		_show_toast("Spiel neu gestartet!")
		_switch_tab(0, false)
	)
	v.add_child(yes_b)

	var no_b := Button.new()
	no_b.text = "Abbrechen"
	no_b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(no_b, GameData.COL_SNOW_SHADOW, GameData.COL_INK, 14, 14)
	no_b.pressed.connect(func():
		Sfx.play("ui_click")
		_open_options_modal()
	)
	v.add_child(no_b)

func _open_guide_modal() -> void:
	if _profile_overlay:
		_profile_overlay.queue_free()

	_profile_overlay = ColorRect.new()
	_profile_overlay.color = Color(0.15, 0.20, 0.18, 0.58)
	_profile_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.add_child(center)

	var panel := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_GOLD, 3, 20, 18)
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UITheme.make_label("Anleitung – Pfoten im Schnee", 20, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))

	var sections := [
		["4 Rudel-Kommandos", "Wische hoch (Anfeuern: Tempo), runter (Bremsen: sicher in Kurven), links (Loben: Laune & Fähigkeiten 2x schneller) oder rechts (Wärmen: Kälte- & Windschutz) – oder Pfeiltasten/WASD. Nach 2,2 s springt das Team automatisch zurück auf Neutral!"],
		["Takt-Sprint", "Vor jedem Takt-Sprint erklingt ein Doppel-Glöckchen. Tippe (oder Leertaste) im goldenen Bereich auf den Takt: tick - tick - DING!"],
		["Spätere Minispiele", "Eissee: Eisschollen-Slalom (links/rechts ausweichen). Pass: Böen-Balance (Zeiger in der Mitte halten). Nachtrennen: Laternen antippen, bevor sie erlöschen!"],
		["Pflege & Energie", "Füttern hebt Futter & Laune, Bürsten hebt Laune & Bindung. Ein Nickerchen (15 M) ist nur 1x pro Hund zwischen Rennen möglich (+20% Energie) – für volle Erholung müssen Hunde auf der Bank ruhen!"],
		["Bindung (Herzen 1-5)", "Jedes Bindungs-Herz stärkt die Hunde-Fähigkeit um +6% und gibt +2% Tempo im Rennen (bei Laune ab 75% noch +8% Fähigkeit extra)."],
		["Erfahrung & Training", "Im Rennen sammeln deine Hunde Erfahrung (XP). Im Popup 'Training & Info' siehst du alle 5 Stufen und steigerst Werte mit XP und Münzen."],
		["Skills & Etappen", "Schwere Etappen sind offen, aber mit Warnung. Team-Skills (Eis-Halt, Kälte-Schutz, Sturmfest, Nacht-Blick) machen sie sicher & schnell!"],
	]
	for sec in sections:
		var c := UITheme.make_card(Color("#F6F1E7"), 12, GameData.COL_SNOW_DEEP, 1, 10, 7)
		v.add_child(c)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 2)
		c.add_child(sv)
		sv.add_child(UITheme.make_label(str(sec[0]), 13, GameData.COL_BERRY))
		sv.add_child(UITheme.make_label(str(sec[1]), 11, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))

	var back_b := Button.new()
	back_b.text = "Zurück zu den Optionen"
	back_b.custom_minimum_size = Vector2(0, 40)
	UITheme.style_button(back_b, GameData.COL_PINE, Color("#FFFDF8"), 14, 14)
	back_b.pressed.connect(func():
		Sfx.play("ui_click")
		_open_options_modal()
	)
	v.add_child(back_b)

func _switch_tab(idx: int, with_sfx: bool) -> void:
	if with_sfx:
		Sfx.play("ui_click")
	_current_tab = idx
	for i in range(_tab_buttons.size()):
		var active := (i == idx)
		UITheme.style_button(
			_tab_buttons[i],
			GameData.COL_PINE if active else GameData.COL_SNOW_SHADOW,
			Color("#FFFDF8") if active else GameData.COL_INK,
			15,
			16
		)
	_rebuild_tab()

func _clear_content() -> void:
	for c in _content_box.get_children():
		c.queue_free()

func _rebuild_tab(keep_scroll: bool = false) -> void:
	var prev_scroll := _scroll.scroll_vertical
	_refresh_header()
	_clear_content()
	if not keep_scroll:
		_scroll.scroll_vertical = 0
	match _current_tab:
		0: _build_stages_tab()
		1: _build_team_tab()
		2: _build_skills_tab()
		3: _build_styling_tab()
	if keep_scroll:
		call_deferred("_restore_scroll", prev_scroll)

func _restore_scroll(val: int) -> void:
	_scroll.scroll_vertical = val

func _add_team_totals_strip(parent: VBoxContainer) -> void:
	var power: int = GameData.get_team_total_power()
	var bond_pct: int = int(round(GameData.get_team_avg_bond_speed_bonus() * 100.0))
	parent.add_child(UITheme.make_label(
		"Gesamtwerte des Gespanns: %d Pkt.  (Bindungs-Tempo +%d%%)" % [power, bond_pct],
		12,
		GameData.COL_PINE,
		HORIZONTAL_ALIGNMENT_LEFT,
		true
	))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	var defs := [
		["speed", "Tempo", GameData.COL_BERRY],
		["stamina", "Ausdauer", GameData.COL_SAGE],
		["corner", "Kurve", GameData.COL_GOLD],
		["cold", "Kälte", Color("#6FA3AE")],
	]
	for d in defs:
		var sk: String = str(d[0])
		var sum_v: int = GameData.get_team_sum_stat(sk)
		var avg_v: float = GameData.get_team_avg_stat(sk)
		var col: Color = d[2]
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#FAF7F0"), 10, col, 1, 6, 4))
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 0)
		box.add_child(bv)
		bv.add_child(UITheme.make_label(str(d[1]), 11, col, HORIZONTAL_ALIGNMENT_CENTER))
		bv.add_child(UITheme.make_label("%d  (Ø%.1f)" % [sum_v, avg_v], 12, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))
		row.add_child(box)

# ---------------- TAB 1: ETAPPEN ----------------
func _build_stages_tab() -> void:
	# Kurze Team-Status-Übersicht
	var lead := GameData.get_lead_dog()
	var avg_e := int(round(GameData.get_team_avg_care("energy")))
	var avg_h := int(round(GameData.get_team_avg_care("hunger")))
	var avg_m := int(round(GameData.get_team_avg_care("mood")))

	var status_card := UITheme.make_card(Color("#EFEBE1"), 16, GameData.COL_SAGE_LIGHT, 2, 12, 8)
	_content_box.add_child(status_card)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	status_card.add_child(sv)
	sv.add_child(UITheme.make_label("Leithund: %s  (%s)" % [lead["name"], lead["lead_bonus"]], 14, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_LEFT, true))
	sv.add_child(UITheme.make_label("Team: Energie %d%% · Futter %d%% · Laune %d%%" % [avg_e, avg_h, avg_m], 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
	_add_team_totals_strip(sv)

	if avg_e < 45 or avg_h < 40:
		sv.add_child(UITheme.make_label("Hinweis: Hunde müde/hungrig – schau in 'Rudel' vorbei!", 13, GameData.COL_BERRY, HORIZONTAL_ALIGNMENT_LEFT, true))

	for st in GameData.STAGES:
		var sid: String = st["id"]
		var medal: int = int(GameData.stage_medals.get(sid, 0))
		var best_t: float = float(GameData.stage_best_times.get(sid, -1.0))
		var best_p: int = int(GameData.stage_best_place.get(sid, 0))
		var missing := GameData.get_missing_requirements(sid)
		var is_ready := missing.is_empty()

		var card := UITheme.make_card(
			GameData.COL_CARD,
			18,
			st["accent"] if is_ready else GameData.COL_GOLD,
			2,
			12,
			10
		)
		_content_box.add_child(card)

		var mv := VBoxContainer.new()
		mv.add_theme_constant_override("separation", 6)
		card.add_child(mv)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		mv.add_child(row)

		row.add_child(Widgets.MedalBadge.new(medal, 48.0))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		info.add_child(UITheme.make_label("%d. %s [%s]" % [int(st["index"]), st["name"], st["difficulty"]], 18, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UITheme.make_label(st["subtitle"], 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))

		var stats_txt := "Gold: %s · Silber: %s" % [GameData.format_time(st["gold_time"]), GameData.format_time(st["silver_time"])]
		if best_t > 0.0:
			stats_txt = "Bestzeit %s (Platz %d)" % [GameData.format_time(best_t), best_p]
		info.add_child(UITheme.make_label(stats_txt, 13, GameData.COL_BERRY if best_t > 0.0 else GameData.COL_SAGE, HORIZONTAL_ALIGNMENT_LEFT, true))

		var btn := Button.new()
		btn.text = "Start!" if is_ready else "Trotzdem"
		btn.custom_minimum_size = Vector2(96, 52)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.style_button(btn, GameData.COL_BERRY if is_ready else GameData.COL_GOLD, Color("#FFFDF8") if is_ready else GameData.COL_INK, 15, 16)
		btn.pressed.connect(func():
			Sfx.play("ui_click")
			GameData.selected_stage_id = sid
			get_tree().change_scene_to_file("res://scenes/race.tscn")
		)
		row.add_child(btn)

		# Anforderungen / Warnung (offen mit Warnung!)
		var reqs: Dictionary = st.get("requirements", {})
		if not reqs.is_empty():
			var parts: Array[String] = []
			for rk in reqs:
				var need := int(reqs[rk])
				var have := GameData.get_skill_level(str(rk))
				var sname: String = GameData.get_team_skill(str(rk))["name"]
				parts.append("%s %d/%d" % [sname, have, need])
			var req_txt := ("Bereit: " if is_ready else "Warnung – empfohlen: ") + ", ".join(parts)
			var req_col := GameData.COL_SAGE if is_ready else GameData.COL_ERROR
			mv.add_child(UITheme.make_label(req_txt, 13, req_col, HORIZONTAL_ALIGNMENT_LEFT, true))

# ---------------- TAB 2: RUDEL, PFLEGE & TRAINING ----------------
func _build_team_tab() -> void:
	# Teamgröße & Slot-Freischaltung
	var slot_card := UITheme.make_card(Color("#EFEBE1"), 16, GameData.COL_SAGE_LIGHT, 2, 12, 8)
	_content_box.add_child(slot_card)

	var slot_outer := VBoxContainer.new()
	slot_outer.add_theme_constant_override("separation", 6)
	slot_card.add_child(slot_outer)

	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 8)
	slot_outer.add_child(slot_row)

	var slot_info := VBoxContainer.new()
	slot_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_row.add_child(slot_info)
	slot_info.add_child(UITheme.make_label("Gespann: %d / %d (Ruhende Hunde erholen sich!)" % [GameData.active_team.size(), GameData.max_team_size], 14, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_LEFT, true))

	var totals_v := VBoxContainer.new()
	totals_v.add_theme_constant_override("separation", 4)
	slot_outer.add_child(totals_v)
	_add_team_totals_strip(totals_v)

	if GameData.max_team_size < 4:
		var cost := GameData.get_next_slot_cost()
		var up_btn := Button.new()
		up_btn.text = "+%d. Platz (%d)" % [GameData.max_team_size + 1, cost]
		up_btn.custom_minimum_size = Vector2(138, 46)
		up_btn.disabled = GameData.coins < cost
		UITheme.style_button(up_btn, GameData.COL_GOLD, GameData.COL_INK, 14, 14)
		up_btn.pressed.connect(func():
			if GameData.unlock_next_slot():
				Sfx.play("unlock")
				_show_toast("Neuer Gespann-Platz freigeschaltet!")
				_rebuild_tab(true)
		)
		slot_row.add_child(up_btn)

	var scarf_col: Color = GameData.get_scarf_style()["color"]
	var sorted_dogs: Array = []
	for d in GameData.DOGS:
		sorted_dogs.append(d)
	sorted_dogs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aid: String = str(a["id"])
		var bid: String = str(b["id"])
		var ra: int = _get_dog_sort_rank(aid)
		var rb: int = _get_dog_sort_rank(bid)
		return ra < rb
	)
	for dog in sorted_dogs:
		var id: String = dog["id"]
		var unlocked := GameData.unlocked_dogs.has(id)
		var in_team := GameData.active_team.has(id)
		var is_lead := in_team and GameData.active_team[0] == id
		var care := GameData.get_dog_care(id)
		var hearts := GameData.get_bond_hearts(id)

		var border_col := GameData.COL_GOLD if is_lead else (GameData.COL_BERRY if in_team else (GameData.COL_SNOW_DEEP if not unlocked else GameData.COL_SAGE_LIGHT))
		var card := UITheme.make_card(GameData.COL_CARD if unlocked else Color("#EEE9E0"), 18, border_col, 3 if is_lead else 2, 12, 10)
		_content_box.add_child(card)

		var main_v := VBoxContainer.new()
		main_v.add_theme_constant_override("separation", 8)
		card.add_child(main_v)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 10)
		main_v.add_child(top_r)

		top_r.add_child(Widgets.DogPortrait.new(dog, scarf_col, not unlocked, 70.0))

		var meta := VBoxContainer.new()
		meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta.add_theme_constant_override("separation", 4)
		top_r.add_child(meta)

		var hdr_r := HBoxContainer.new()
		hdr_r.add_theme_constant_override("separation", 6)
		meta.add_child(hdr_r)
		var name_lbl := UITheme.make_label("%s (%s)" % [dog["name"], dog["breed"]], 17, GameData.COL_PINE if unlocked else GameData.COL_INK_SOFT)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_r.add_child(name_lbl)

		var badge_txt := "LEITHUND" if is_lead else ("IM TEAM" if in_team else ("RUHT" if unlocked else "GESPERRT"))
		var badge_bg := GameData.COL_GOLD if is_lead else (GameData.COL_BERRY if in_team else (GameData.COL_SAGE_LIGHT if unlocked else GameData.COL_SNOW_DEEP))
		var badge_tc := GameData.COL_INK if is_lead else (Color("#FFFDF8") if in_team else GameData.COL_PINE)
		var badge := UITheme.make_label(badge_txt, 11, badge_tc, HORIZONTAL_ALIGNMENT_CENTER)
		badge.add_theme_stylebox_override("normal", UITheme.make_box(badge_bg, 8, Color(0, 0, 0, 0), 0, 8, 3))
		hdr_r.add_child(badge)

		# Leithund-Bonus FÜR JEDEN HUND direkt sichtbar in der Übersicht!
		var lb_col: Color = GameData.COL_PINE if is_lead else GameData.COL_SAGE
		var lb_lbl := UITheme.make_label(str(dog["lead_bonus"]), 13, lb_col, HORIZONTAL_ALIGNMENT_LEFT, true)
		if is_lead:
			lb_lbl.add_theme_stylebox_override("normal", UITheme.make_box(Color("#F7EBD0"), 8, GameData.COL_GOLD, 1, 8, 3))
		meta.add_child(lb_lbl)

		if unlocked:
			var h_r := HBoxContainer.new()
			h_r.add_theme_constant_override("separation", 8)
			meta.add_child(h_r)
			var dog_xp_val: int = GameData.get_dog_xp(id)
			h_r.add_child(Widgets.HeartRow.new(hearts, 5, 16.0))
			h_r.add_child(UITheme.make_label("Lv.%d · %s · %d XP" % [GameData.get_dog_level(id), dog["skill_short"], dog_xp_val], 13, GameData.COL_GOLD if dog_xp_val >= 20 else GameData.COL_BERRY))

			# 3 gut lesbare Pflege-Balken über volle Kartenbreite
			var care_grid := GridContainer.new()
			care_grid.columns = 3
			care_grid.add_theme_constant_override("h_separation", 10)
			care_grid.add_theme_constant_override("v_separation", 2)
			main_v.add_child(care_grid)

			_add_care_cell(care_grid, "Energie", float(care["energy"]), GameData.COL_SAGE)
			_add_care_cell(care_grid, "Futter", float(care["hunger"]), GameData.COL_GOLD)
			_add_care_cell(care_grid, "Laune", float(care["mood"]), GameData.COL_BERRY_LIGHT)
		else:
			meta.add_child(UITheme.make_label("%s: %s" % [dog["skill_name"], dog["skill_desc"]], 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))

		# Aktions-Buttons
		var btn_r := HBoxContainer.new()
		btn_r.add_theme_constant_override("separation", 6)
		main_v.add_child(btn_r)

		if not unlocked:
			var cost: int = int(dog["unlock_cost"])
			var buy_btn := Button.new()
			buy_btn.text = "Freischalten (%d)" % cost
			buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			buy_btn.custom_minimum_size = Vector2(0, 46)
			buy_btn.disabled = GameData.coins < cost
			UITheme.style_button(buy_btn, GameData.COL_BERRY, Color("#FFFDF8"), 14, 15)
			buy_btn.pressed.connect(func():
				if GameData.unlock_dog(id):
					Sfx.play("unlock")
					_show_toast("%s ist jetzt Teil deines Rudels!" % dog["name"])
					_rebuild_tab(true)
			)
			btn_r.add_child(buy_btn)
		else:
			# Pflege-Aktionen
			var feed_b := Button.new()
			feed_b.text = "Füttern (10)"
			feed_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			feed_b.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(feed_b, GameData.COL_GOLD, GameData.COL_INK, 12, 13)
			feed_b.pressed.connect(func():
				var r := GameData.feed_dog(id)
				if r == "ok":
					Sfx.play("feed")
					_show_toast("%s frisst glücklich sein Leckerli!" % dog["name"])
					_rebuild_tab(true)
				elif r == "full":
					_show_toast("%s ist schon pappsatt!" % dog["name"])
				else:
					Sfx.play("cheer_miss")
					_show_toast("Nicht genug Münzen.")
			)
			btn_r.add_child(feed_b)

			var brush_b := Button.new()
			brush_b.text = "Bürsten"
			brush_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			brush_b.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(brush_b, GameData.COL_BERRY_LIGHT, Color("#FFFDF8"), 12, 13)
			brush_b.pressed.connect(func():
				var r := GameData.brush_dog(id)
				if r == "ok":
					Sfx.play("brush")
					_show_toast("%s genießt die Streicheleinheit!" % dog["name"])
					_rebuild_tab(true)
				else:
					_show_toast("%s strahlt schon vor Freude!" % dog["name"])
			)
			btn_r.add_child(brush_b)

			var rest_b := Button.new()
			var nap_done: bool = GameData.has_used_nap(id)
			rest_b.text = "Ruhe nötig" if nap_done else "Schlaf (15)"
			rest_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rest_b.custom_minimum_size = Vector2(0, 42)
			rest_b.disabled = nap_done or float(care["energy"]) >= 99.0 or GameData.coins < 15
			UITheme.style_button(rest_b, GameData.COL_SAGE, Color("#FFFDF8"), 12, 13)
			rest_b.pressed.connect(func():
				var r := GameData.rest_dog_now(id)
				if r == "ok":
					Sfx.play("rest")
					_show_toast("%s macht ein kurzes Nickerchen (+20%% Energie)!" % dog["name"])
					_rebuild_tab(true)
				elif r == "nap_used":
					Sfx.play("cheer_miss")
					_show_toast("Schon genickert – lass %s eine Etappe auf der Bank ruhen!" % dog["name"])
				elif r == "rested":
					_show_toast("%s ist schon voller Energie!" % dog["name"])
				else:
					Sfx.play("cheer_miss")
					_show_toast("Nicht genug Münzen.")
			)
			btn_r.add_child(rest_b)

			# Zweite kleine Button-Reihe: Team / Leithund / Training & Steckbrief
			var btn_r2 := HBoxContainer.new()
			btn_r2.add_theme_constant_override("separation", 6)
			main_v.add_child(btn_r2)

			var toggle_b := Button.new()
			toggle_b.text = "Ruhen" if in_team else "Ins Team"
			toggle_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			toggle_b.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(toggle_b, GameData.COL_SNOW_SHADOW if in_team else GameData.COL_PINE, GameData.COL_INK if in_team else Color("#FFFDF8"), 12, 14)
			toggle_b.pressed.connect(func():
				var res := GameData.toggle_dog_in_team(id)
				if res == "full":
					Sfx.play("ui_click")
					_open_replace_dog_modal(dog)
				elif res == "min_one":
					Sfx.play("cheer_miss")
					_show_toast("Mindestens ein Hund muss vorne laufen!")
				else:
					Sfx.play("ui_click")
					_rebuild_tab(true)
			)
			btn_r2.add_child(toggle_b)

			if in_team and not is_lead:
				var lead_b := Button.new()
				lead_b.text = "Leithund"
				lead_b.custom_minimum_size = Vector2(104, 42)
				UITheme.style_button(lead_b, GameData.COL_GOLD_LIGHT, GameData.COL_INK, 12, 13)
				lead_b.pressed.connect(func():
					Sfx.play("coin")
					GameData.make_lead_dog(id)
					_show_toast("%s führt jetzt das Gespann an!" % dog["name"])
					_rebuild_tab(true)
				)
				btn_r2.add_child(lead_b)

			var train_b := Button.new()
			train_b.text = "Training & Info"
			train_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			train_b.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(train_b, GameData.COL_BERRY, Color("#FFFDF8"), 12, 13)
			train_b.pressed.connect(func():
				Sfx.play("ui_click")
				_open_dog_profile(dog)
			)
			btn_r2.add_child(train_b)

func _get_dog_sort_rank(id: String) -> int:
	if not GameData.unlocked_dogs.has(id):
		return 3
	if GameData.active_team.has(id):
		if GameData.active_team[0] == id:
			return 0
		return 1
	return 2

func _add_care_cell(parent: GridContainer, label_txt: String, value: float, col: Color) -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	parent.add_child(v)
	v.add_child(UITheme.make_label("%s %d%%" % [label_txt, int(round(value))], 13, GameData.COL_INK_SOFT))
	v.add_child(Widgets.CareBar.new(value, col, 138.0, 11.0))

# ---------------- TAB 3: TEAM-FERTIGKEITEN (SKILL-TREE) ----------------
func _build_skills_tab() -> void:
	var intro := UITheme.make_card(Color("#EFEBE1"), 16, GameData.COL_GOLD, 2, 12, 10)
	_content_box.add_child(intro)
	intro.add_child(UITheme.make_label(
		"Schalte Team-Skills frei, damit dein Rudel auch Glatteis, Stürme, Nacht-Etappen & Abkürzungen meistert!",
		12,
		GameData.COL_PINE,
		HORIZONTAL_ALIGNMENT_CENTER,
		true
	))

	for sk in GameData.TEAM_SKILLS:
		var sid: String = sk["id"]
		var lvl := GameData.get_skill_level(sid)
		var max_lvl: int = int(sk["max_level"])
		var col: Color = sk["color"]

		var card := UITheme.make_card(GameData.COL_CARD, 18, col if lvl > 0 else GameData.COL_SNOW_DEEP, 2, 14, 12)
		_content_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		info.add_child(UITheme.make_label("%s  (Lv.%d / %d)" % [sk["name"], lvl, max_lvl], 19, GameData.COL_PINE))
		info.add_child(UITheme.make_label(sk["subtitle"], 14, col))
		info.add_child(UITheme.make_label(sk["desc"], 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
		var used_in: Array[String] = []
		for st in GameData.STAGES:
			var reqs: Dictionary = st.get("requirements", {})
			if reqs.has(sid):
				used_in.append(str(st["name"]))
		if not used_in.is_empty():
			info.add_child(UITheme.make_label("Hilft auf: " + ", ".join(used_in), 13, GameData.COL_BERRY, HORIZONTAL_ALIGNMENT_LEFT, true))
		var level_costs_arr: Array = sk["level_costs"]
		var lv_parts: Array[String] = []
		for li in range(max_lvl):
			var mark: String = "OK" if li < lvl else ("%d M" % int(level_costs_arr[li]))
			lv_parts.append("Lv.%d: %s" % [li + 1, mark])
		info.add_child(UITheme.make_label("Stufen: " + " · ".join(lv_parts), 13, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(Widgets.StatPips.new(lvl, max_lvl, col, 15.0))

		var b := Button.new()
		b.custom_minimum_size = Vector2(124, 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if lvl >= max_lvl:
			b.text = "Max!"
			b.disabled = true
		else:
			var cost := GameData.get_skill_upgrade_cost(sid)
			b.text = "Lernen\n%d M" % cost if lvl == 0 else "Ausbau\n%d M" % cost
			b.disabled = GameData.coins < cost
		UITheme.style_button(b, col, Color("#FFFDF8"), 14, 14)
		b.pressed.connect(func():
			if GameData.upgrade_team_skill(sid):
				Sfx.play("unlock")
				_show_toast("%s auf Stufe %d freigeschaltet!" % [sk["name"], GameData.get_skill_level(sid)])
				_rebuild_tab(true)
		)
		row.add_child(b)

# ---------------- TAB 4: STYLING ----------------
func _build_styling_tab() -> void:
	_add_style_section("Schlitten-Farbe", "sled", GameData.SLED_STYLES, GameData.unlocked_sleds, GameData.selected_sled)
	_add_style_section("Halstücher & Geschirr", "scarf", GameData.SCARF_STYLES, GameData.unlocked_scarves, GameData.selected_scarf)
	_add_style_section("Musherin-Outfit", "musher", GameData.MUSHER_STYLES, GameData.unlocked_mushers, GameData.selected_musher)

func _add_style_section(title: String, category: String, catalog: Array, owned: Array[String], selected_id: String) -> void:
	var card := UITheme.make_card(GameData.COL_CARD, 18, GameData.COL_SNOW_DEEP, 2, 14, 12)
	_content_box.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UITheme.make_label(title, 16, GameData.COL_PINE))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)

	for item in catalog:
		var id: String = item["id"]
		var is_owned := owned.has(id)
		var is_sel := (id == selected_id)
		var swatch_col: Color = item.get("main", item.get("color", item.get("coat", GameData.COL_SAGE)))

		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 50)
		var label_txt: String = item["name"]
		if is_sel:
			label_txt = "Aktiv: " + label_txt
		elif not is_owned:
			label_txt = "%s (%d)" % [label_txt, int(item["cost"])]
		b.text = label_txt
		b.disabled = (not is_owned) and (GameData.coins < int(item["cost"]))

		var bg_col := swatch_col if is_sel else (swatch_col.lerp(Color("#FFFDF8"), 0.62) if is_owned else Color("#ECE7DF"))
		var text_col := Color("#FFFDF8") if (is_sel and swatch_col.get_luminance() < 0.55) else GameData.COL_INK
		UITheme.style_button(b, bg_col, text_col, 14, 15, swatch_col.darkened(0.15) if is_sel else GameData.COL_SNOW_DEEP, 2 if is_sel else 1)
		b.pressed.connect(func():
			var was_owned := owned.has(id)
			if GameData.unlock_or_select_style(category, id):
				Sfx.play("unlock" if not was_owned else "ui_click")
				_rebuild_tab(true)
		)
		grid.add_child(b)

# ---------------- HUND-TAUSCH-DIALOG ----------------
func _open_replace_dog_modal(new_dog: Dictionary) -> void:
	if _profile_overlay:
		_profile_overlay.queue_free()

	_profile_overlay = ColorRect.new()
	_profile_overlay.color = Color(0.15, 0.20, 0.18, 0.58)
	_profile_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.add_child(center)

	var panel := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_GOLD, 3, 18, 16)
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var new_id: String = str(new_dog["id"])
	var scarf_col: Color = GameData.get_scarf_style()["color"]

	v.add_child(UITheme.make_label("Welchen Hund soll %s ersetzen?" % str(new_dog["name"]), 19, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER, true))

	# Vorschau des neuen Hundes
	var new_card := UITheme.make_card(Color("#EFEBE1"), 16, GameData.COL_SAGE, 2, 10, 8)
	v.add_child(new_card)
	new_card.add_child(_build_swap_dog_row(new_dog, scarf_col, "NEU", GameData.COL_SAGE, Color("#FFFDF8"), false, func(): pass))

	v.add_child(UITheme.make_label("Aktuelles Team (wähle einen Platz zum Tauschen):", 12, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	# Aktuelle Team-Hunde mit allen Werten zum Vergleich
	for i in range(GameData.active_team.size()):
		var old_id: String = GameData.active_team[i]
		var old_dog: Dictionary = GameData.get_dog(old_id)
		var is_lead_slot: bool = (i == 0)
		var b_txt: String = "LEITHUND" if is_lead_slot else "TEAM"
		var b_bg: Color = GameData.COL_GOLD if is_lead_slot else GameData.COL_BERRY
		var b_tc: Color = GameData.COL_INK if is_lead_slot else Color("#FFFDF8")
		var c := UITheme.make_card(GameData.COL_CARD, 16, b_bg, 2, 10, 8)
		v.add_child(c)
		c.add_child(_build_swap_dog_row(old_dog, scarf_col, b_txt, b_bg, b_tc, true, func():
			if GameData.replace_dog_in_team(old_id, new_id):
				Sfx.play("coin")
				_profile_overlay.queue_free()
				_profile_overlay = null
				_show_toast("%s läuft jetzt statt %s im Team!" % [str(new_dog["name"]), str(old_dog["name"])])
				_rebuild_tab(true)
		))

	var cancel_btn := Button.new()
	cancel_btn.text = "Abbrechen"
	cancel_btn.custom_minimum_size = Vector2(0, 40)
	UITheme.style_button(cancel_btn, GameData.COL_SNOW_SHADOW, GameData.COL_INK, 14, 14)
	cancel_btn.pressed.connect(func():
		Sfx.play("ui_click")
		_profile_overlay.queue_free()
		_profile_overlay = null
	)
	v.add_child(cancel_btn)

func _build_swap_dog_row(dog: Dictionary, scarf_col: Color, badge_txt: String, badge_bg: Color, badge_tc: Color, show_btn: bool, on_swap: Callable) -> HBoxContainer:
	var id: String = str(dog["id"])
	var care: Dictionary = GameData.get_dog_care(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Widgets.DogPortrait.new(dog, scarf_col, false, 48.0))

	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_theme_constant_override("separation", 2)
	row.add_child(mv)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	mv.add_child(hdr)
	hdr.add_child(UITheme.make_label("%s (Lv.%d · %s)" % [str(dog["name"]), GameData.get_dog_level(id), str(dog["skill_short"])], 13, GameData.COL_PINE))
	var badge := UITheme.make_label(badge_txt, 9, badge_tc, HORIZONTAL_ALIGNMENT_CENTER)
	badge.add_theme_stylebox_override("normal", UITheme.make_box(badge_bg, 7, Color(0, 0, 0, 0), 0, 6, 2))
	hdr.add_child(badge)

	mv.add_child(UITheme.make_label(
		"Energie %d%% · Futter %d%% · Laune %d%%" % [int(round(float(care["energy"]))), int(round(float(care["hunger"]))), int(round(float(care["mood"])))],
		10,
		GameData.COL_INK_SOFT
	))
	mv.add_child(UITheme.make_label(
		"Tempo %d · Ausdauer %d · Kurven %d · Kälte %d" % [
			GameData.get_dog_stat(id, "speed"),
			GameData.get_dog_stat(id, "stamina"),
			GameData.get_dog_stat(id, "corner"),
			GameData.get_dog_stat(id, "cold"),
		],
		10,
		GameData.COL_SAGE
	))

	if show_btn:
		var btn := Button.new()
		btn.text = "Tauschen"
		btn.custom_minimum_size = Vector2(78, 38)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.style_button(btn, GameData.COL_BERRY, Color("#FFFDF8"), 12, 12)
		btn.pressed.connect(on_swap)
		row.add_child(btn)

	return row

# ---------------- TRAINING & STECKBRIEF POPUP ----------------
func _open_dog_profile(dog: Dictionary) -> void:
	if _profile_overlay:
		_profile_overlay.queue_free()

	_profile_overlay = ColorRect.new()
	_profile_overlay.color = Color(0.15, 0.20, 0.18, 0.55)
	_profile_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.add_child(center)

	var panel := UITheme.make_card(GameData.COL_CARD, 24, GameData.COL_GOLD, 3, 18, 16)
	panel.custom_minimum_size = Vector2(490, 0)
	center.add_child(panel)

	var scroll_p := ScrollContainer.new()
	scroll_p.custom_minimum_size = Vector2(0, 760)
	scroll_p.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll_p)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll_p.add_child(v)

	var id: String = dog["id"]
	var hearts := GameData.get_bond_hearts(id)
	var xp := GameData.get_bond_xp(id)
	var next_xp := GameData.get_next_bond_threshold(hearts)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	v.add_child(top_h)
	top_h.add_child(Widgets.DogPortrait.new(dog, GameData.get_scarf_style()["color"], false, 78.0))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	top_h.add_child(tv)
	tv.add_child(UITheme.make_label("%s (%s)" % [dog["name"], dog["breed"]], 20, GameData.COL_PINE))
	tv.add_child(Widgets.HeartRow.new(hearts, 5, 18.0))
	var xp_txt := "Bindung %d / %d (+%d%% Fähigk. · +%d%% Tempo)" % [xp, next_xp, (hearts - 1) * 6, (hearts - 1) * 2] if hearts < 5 else "Beste Freunde! (+24% Fähigk. · +8% Tempo)"
	tv.add_child(UITheme.make_label(xp_txt, 12, GameData.COL_BERRY, HORIZONTAL_ALIGNMENT_LEFT, true))
	tv.add_child(UITheme.make_label(dog["lead_bonus"], 13, GameData.COL_SAGE, HORIZONTAL_ALIGNMENT_LEFT, true))

	# Trainings-Bereich (4 Werte!)
	var tr_card := UITheme.make_card(Color("#F6F1E7"), 14, GameData.COL_SAGE_LIGHT, 1, 12, 10)
	v.add_child(tr_card)
	var tr_v := VBoxContainer.new()
	tr_v.add_theme_constant_override("separation", 6)
	tr_card.add_child(tr_v)
	var dog_xp_now: int = GameData.get_dog_xp(id)
	tr_v.add_child(UITheme.make_label("Training · XP: %d · Münzen: %d (XP/M)" % [dog_xp_now, GameData.coins], 14, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_LEFT, true))

	var stat_defs := [
		["speed", "Tempo", GameData.COL_BERRY],
		["stamina", "Ausdauer", GameData.COL_SAGE],
		["corner", "Kurven-Halt", GameData.COL_GOLD],
		["cold", "Kälte-Schutz", Color("#6FA3AE")],
	]
	for sd in stat_defs:
		var skey: String = sd[0]
		var sname: String = sd[1]
		var scol: Color = sd[2]
		var sval: int = GameData.get_dog_stat(id, skey)
		var scost: int = GameData.get_dog_stat_cost(id, skey)
		var xp_cost: int = GameData.get_dog_stat_xp_cost(id, skey)

		var stat_v := VBoxContainer.new()
		stat_v.add_theme_constant_override("separation", 3)
		tr_v.add_child(stat_v)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		stat_v.add_child(row)
		var lbl := UITheme.make_label("%s (Lv.%d/5)" % [sname, sval], 15, GameData.COL_INK)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var tb := Button.new()
		tb.custom_minimum_size = Vector2(162, 38)
		if sval >= 5:
			tb.text = "Max (Lv.5)"
			tb.disabled = true
		else:
			tb.text = "Lv.%d: %d XP · %d M" % [sval + 1, xp_cost, scost]
			tb.disabled = (GameData.coins < scost) or (dog_xp_now < xp_cost)
		UITheme.style_button(tb, scol, Color("#FFFDF8"), 10, 12)
		tb.pressed.connect(func():
			if GameData.train_dog_stat(id, skey):
				Sfx.play("coin")
				_rebuild_tab(true)
				_open_dog_profile(dog)
		)
		row.add_child(tb)

		# Alle 5 Stufen sichtbar als große, klar lesbare Badges
		var lv_row := HBoxContainer.new()
		lv_row.add_theme_constant_override("separation", 4)
		stat_v.add_child(lv_row)
		for lv in range(1, 6):
			var reached: bool = lv <= sval
			var is_next: bool = lv == sval + 1
			var lbg: Color = scol if reached else (GameData.COL_GOLD_LIGHT if is_next else Color("#E4DDD2"))
			var ltc: Color = Color("#FFFDF8") if reached else (GameData.COL_INK if is_next else GameData.COL_INK_SOFT)
			var ltxt: String = "Lv.%d" % lv if lv == 1 or reached else "Lv.%d\n%d/%d" % [lv, (lv - 1) * 20, 25 + (lv - 1) * 28]
			var pill := UITheme.make_label(ltxt, 11, ltc, HORIZONTAL_ALIGNMENT_CENTER)
			pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pill.add_theme_stylebox_override("normal", UITheme.make_box(lbg, 8, scol if is_next else Color(0, 0, 0, 0), 2 if is_next else 0, 3, 3))
			lv_row.add_child(pill)

	# Steckbrief
	var info_card := UITheme.make_card(Color("#EFEBE1"), 14, Color(0, 0, 0, 0), 0, 12, 10)
	v.add_child(info_card)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info_card.add_child(iv)
	iv.add_child(UITheme.make_label("Fähigkeit: %s – %s" % [dog["skill_name"], dog["skill_desc"]], 14, GameData.COL_INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	iv.add_child(UITheme.make_label("Snack: %s · Macke: %s" % [dog["snack"], dog["quirk"]], 14, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
	iv.add_child(UITheme.make_label(dog["fact"], 14, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))

	var close_btn := Button.new()
	close_btn.text = "Schließen"
	close_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(close_btn, GameData.COL_PINE, Color("#FFFDF8"), 14, 16)
	close_btn.pressed.connect(func():
		Sfx.play("ui_click")
		_profile_overlay.queue_free()
		_profile_overlay = null
	)
	v.add_child(close_btn)
