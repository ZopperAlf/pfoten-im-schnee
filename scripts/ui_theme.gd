extends RefCounted
## Einheitliche UI-Styleboxen & Helfer im Warm-Nordischen Flat-Design.

static func make_box(bg: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if border_w > 0:
		sb.border_color = border
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func style_button(btn: Button, bg: Color, text_col: Color, radius: int = 16, font_size: int = 18, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> void:
	btn.add_theme_stylebox_override("normal", make_box(bg, radius, border, border_w))
	btn.add_theme_stylebox_override("hover", make_box(bg.lightened(0.06), radius, border, border_w))
	btn.add_theme_stylebox_override("pressed", make_box(bg.darkened(0.08), radius, border, border_w))
	btn.add_theme_stylebox_override("disabled", make_box(Color("#D8D2C8"), radius, Color("#C4BEB3"), 1))
	btn.add_theme_stylebox_override("focus", make_box(bg, radius, border, border_w))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#8F8980"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE

static func make_label(text: String, size: int = 16, color: Color = Color("#2D2A26"), align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.horizontal_alignment = align
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl

static func make_card(bg: Color = Color("#FFFDF8"), radius: int = 20, border: Color = Color("#E6DED1"), border_w: int = 2, pad_h: int = 14, pad_v: int = 12) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_box(bg, radius, border, border_w, pad_h, pad_v))
	return pc
