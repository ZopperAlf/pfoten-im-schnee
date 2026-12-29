extends Control
## Ergebnis-Bildschirm mit Platzierung, Medaille, Kurven-/Rhythmus-Bilanz & Pflege-/Ruhe-Bericht.

const UITheme := preload("res://scripts/ui_theme.gd")
const Widgets := preload("res://scripts/widgets.gd")

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var res: Dictionary = GameData.last_results
	if res.is_empty():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return

	var bg := ColorRect.new()
	bg.color = GameData.COL_SNOW
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)

	v.add_child(UITheme.make_label(str(res["stage_name"]), 18, GameData.COL_SAGE, HORIZONTAL_ALIGNMENT_CENTER))

	var medal_c := CenterContainer.new()
	v.add_child(medal_c)
	var medal: int = int(res["medal"])
	medal_c.add_child(Widgets.MedalBadge.new(medal, 88.0))

	var place: int = int(res["place"])
	var medal_word := "Gold-Medaille!" if medal == 3 else ("Silber-Medaille!" if medal == 2 else ("Bronze-Medaille!" if medal == 1 else "Etappe geschafft!"))
	v.add_child(UITheme.make_label("%d. Platz  ·  %s" % [place, medal_word], 24, GameData.COL_PINE, HORIZONTAL_ALIGNMENT_CENTER))

	var time_card := UITheme.make_card(GameData.COL_CARD, 18, GameData.COL_GOLD if bool(res["is_new_record"]) else GameData.COL_SNOW_DEEP, 2, 14, 10)
	v.add_child(time_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	time_card.add_child(tv)
	tv.add_child(UITheme.make_label(GameData.format_time(float(res["time"])), 32, GameData.COL_BERRY, HORIZONTAL_ALIGNMENT_CENTER))
	if bool(res["is_new_record"]):
		tv.add_child(UITheme.make_label("Neue Bestzeit! (+%d Rekord-Bonus)" % int(res["reward_record"]), 13, GameData.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	elif float(res["prev_best"]) > 0.0:
		tv.add_child(UITheme.make_label("Bisherige Bestzeit: %s" % GameData.format_time(float(res["prev_best"])), 12, GameData.COL_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	tv.add_child(UITheme.make_label("Perfekte Kurven: %d · Rhythmus-Treffer: %d" % [int(res["perfect_curves"]), int(res["rhythm_hits"])], 14, GameData.COL_SAGE, HORIZONTAL_ALIGNMENT_CENTER, true))

	# Hinweis auf fehlende Skills für bessere Zeiten!
	var missing: Array = res.get("missing_reqs", [])
	if not missing.is_empty():
		var m_names: Array[String] = []
		for m in missing:
			m_names.append(str(m["name"]))
		var warn_card := UITheme.make_card(GameData.COL_BERRY_SOFT, 16, GameData.COL_BERRY, 2, 12, 8)
		v.add_child(warn_card)
		warn_card.add_child(UITheme.make_label(
			"Tipp: Mit %s wird diese Strecke deutlich leichter & schneller!" % ", ".join(m_names),
			12,
			GameData.COL_BERRY,
			HORIZONTAL_ALIGNMENT_CENTER,
			true
		))

	# Münz-Abrechnung
	var reward_card := UITheme.make_card(GameData.COL_CARD, 18, GameData.COL_SNOW_DEEP, 2, 14, 10)
	v.add_child(reward_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	reward_card.add_child(rv)
	rv.add_child(UITheme.make_label("Belohnung", 15, GameData.COL_PINE))
	_add_line(rv, "Kurven-, Takt- & Weg-Bonus", int(res["bonus_coins"]))
	_add_line(rv, "Etappen-Abschluss", int(res["reward_finish"]))
	if int(res["reward_medal"]) > 0:
		_add_line(rv, "Medaillen-Bonus", int(res["reward_medal"]))
	if int(res["reward_record"]) > 0:
		_add_line(rv, "Rekord-Bonus", int(res["reward_record"]))
	rv.add_child(HSeparator.new())
	var total_r := HBoxContainer.new()
	total_r.add_theme_constant_override("separation", 6)
	rv.add_child(total_r)
	var tl := UITheme.make_label("Gesamt verdient", 15, GameData.COL_PINE)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_r.add_child(tl)
	total_r.add_child(Widgets.CoinIcon.new(19.0))
	total_r.add_child(UITheme.make_label("+%d" % int(res["total_coins"]), 17, GameData.COL_GOLD))

	# Rudel-Zustand nach dem Rennen (Läufer + erholte Bankhunde!)
	var care_card := UITheme.make_card(GameData.COL_CARD, 18, GameData.COL_SAGE_LIGHT, 2, 14, 10)
	v.add_child(care_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 7)
	care_card.add_child(cv)
	cv.add_child(UITheme.make_label("Zustand nach der Etappe", 15, GameData.COL_PINE))
	var scarf_col: Color = GameData.get_scarf_style()["color"]
	for cu in res["care_updates"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		cv.add_child(row)
		row.add_child(Widgets.DogPortrait.new(GameData.get_dog(str(cu["id"])), scarf_col, false, 40.0))
		var mv := VBoxContainer.new()
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(mv)
		var role_txt := "%s (Läufer)" % str(cu["name"]) if bool(cu["ran"]) else "%s (erholt auf Bank)" % str(cu["name"])
		mv.add_child(UITheme.make_label(role_txt, 15, GameData.COL_PINE))
		mv.add_child(UITheme.make_label("Energie: %d%%" % int(cu["energy"]), 13, GameData.COL_INK_SOFT))
		if bool(cu["ran"]):
			var xp_g: int = int(cu.get("xp_gain", 0))
			var tag: String = "+%d XP · Neues Herz!" % xp_g if int(cu["new_hearts"]) > int(cu["old_hearts"]) else "+%d XP" % xp_g
			row.add_child(UITheme.make_label(tag, 14, GameData.COL_BERRY))
		else:
			row.add_child(UITheme.make_label("+Energie", 14, GameData.COL_SAGE))

	# Buttons
	var btn_h1 := HBoxContainer.new()
	btn_h1.add_theme_constant_override("separation", 8)
	v.add_child(btn_h1)

	var care_btn := Button.new()
	care_btn.text = "Hunde pflegen"
	care_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	care_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(care_btn, GameData.COL_BERRY, Color("#FFFDF8"), 15, 16)
	care_btn.pressed.connect(func():
		Sfx.play("ui_click")
		GameData.requested_hub_tab = 1
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_h1.add_child(care_btn)

	var sk_btn := Button.new()
	sk_btn.text = "Skills"
	sk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sk_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(sk_btn, GameData.COL_GOLD, GameData.COL_INK, 15, 16)
	sk_btn.pressed.connect(func():
		Sfx.play("ui_click")
		GameData.requested_hub_tab = 2
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_h1.add_child(sk_btn)

	var btn_h2 := HBoxContainer.new()
	btn_h2.add_theme_constant_override("separation", 8)
	v.add_child(btn_h2)

	var retry_btn := Button.new()
	retry_btn.text = "Nochmal fahren"
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(retry_btn, GameData.COL_SAGE, Color("#FFFDF8"), 14, 15)
	retry_btn.pressed.connect(func():
		Sfx.play("ui_click")
		get_tree().change_scene_to_file("res://scenes/race.tscn")
	)
	btn_h2.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Etappen"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(menu_btn, GameData.COL_SNOW_SHADOW, GameData.COL_INK, 14, 15)
	menu_btn.pressed.connect(func():
		Sfx.play("ui_click")
		GameData.requested_hub_tab = 0
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_h2.add_child(menu_btn)

func _add_line(parent: VBoxContainer, label_txt: String, amount: int) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := UITheme.make_label(label_txt, 13, GameData.COL_INK_SOFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(UITheme.make_label("+%d" % amount, 13, GameData.COL_INK))
