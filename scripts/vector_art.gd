extends RefCounted
## Gemeinsame Flat-/Vektor-Zeichenhelfer im Stil "Warm-Nordisch".

const SHADOW_COL := Color(0.18, 0.24, 0.22, 0.14)
static var _portrait_cache: Dictionary = {}

static func _get_circular_portrait(dog_id: String, locked: bool) -> Texture2D:
	var key: String = dog_id + ("_L" if locked else "_U")
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var path: String = "res://assets/dogs/%s.jpg" % dog_id
	if not ResourceLoader.exists(path):
		_portrait_cache[key] = null
		return null
	var tex := load(path) as Texture2D
	if not tex:
		_portrait_cache[key] = null
		return null
	var img: Image = tex.get_image()
	if not img:
		_portrait_cache[key] = null
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var target_sz: int = 160
	img.resize(target_sz, target_sz, Image.INTERPOLATE_LANCZOS)
	var half: float = float(target_sz) * 0.5
	var rad: float = half - 1.5
	for y in range(target_sz):
		for x in range(target_sz):
			var dx: float = (float(x) + 0.5) - half
			var dy: float = (float(y) + 0.5) - half
			var dist: float = sqrt(dx * dx + dy * dy)
			var c: Color = img.get_pixel(x, y)
			if locked:
				var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
				c = Color(lum * 0.78 + 0.12, lum * 0.76 + 0.12, lum * 0.74 + 0.12, c.a)
			var alpha: float = clampf((rad + 1.0) - dist, 0.0, 1.0)
			c.a *= alpha
			img.set_pixel(x, y, c)
	var out_tex: Texture2D = ImageTexture.create_from_image(img)
	_portrait_cache[key] = out_tex
	return out_tex

static func draw_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, segments: int = 20) -> void:
	var pts := PackedVector2Array()
	pts.resize(segments)
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	ci.draw_colored_polygon(pts, color)

static func draw_capsule_v(ci: CanvasItem, center: Vector2, width: float, length: float, color: Color) -> void:
	var r := width * 0.5
	var straight := maxf(0.0, length - width)
	var half_s := straight * 0.5
	ci.draw_circle(center + Vector2(0.0, -half_s), r, color)
	ci.draw_circle(center + Vector2(0.0, half_s), r, color)
	if straight > 0.0:
		ci.draw_rect(Rect2(center.x - r, center.y - half_s, width, straight), color)

static func draw_round_box(ci: CanvasItem, rect: Rect2, radius: float, fill: Color, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	var ri := int(round(radius))
	sb.corner_radius_top_left = ri
	sb.corner_radius_top_right = ri
	sb.corner_radius_bottom_left = ri
	sb.corner_radius_bottom_right = ri
	if border_w > 0:
		sb.border_color = border
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
	ci.draw_style_box(sb, rect)

static func draw_heart(ci: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var r := size * 0.28
	ci.draw_circle(center + Vector2(-r * 0.85, -r * 0.35), r, color)
	ci.draw_circle(center + Vector2(r * 0.85, -r * 0.35), r, color)
	var pts := PackedVector2Array([
		center + Vector2(-r * 1.78, -r * 0.05),
		center + Vector2(r * 1.78, -r * 0.05),
		center + Vector2(0.0, size * 0.48),
	])
	ci.draw_colored_polygon(pts, color)

static func draw_paw(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	# Hauptballen
	draw_ellipse(ci, center + Vector2(0.0, radius * 0.22), radius * 0.56, radius * 0.44, color, 16)
	# 4 Zehen
	ci.draw_circle(center + Vector2(-radius * 0.54, -radius * 0.22), radius * 0.24, color)
	ci.draw_circle(center + Vector2(-radius * 0.19, -radius * 0.50), radius * 0.25, color)
	ci.draw_circle(center + Vector2(radius * 0.19, -radius * 0.50), radius * 0.25, color)
	ci.draw_circle(center + Vector2(radius * 0.54, -radius * 0.22), radius * 0.24, color)

static func draw_dog_topdown(ci: CanvasItem, pos: Vector2, dog: Dictionary, scarf_col: Color, phase: float, scale_f: float = 1.0, show_shadow: bool = true, is_tunnel: bool = false) -> void:
	var fur_main: Color = dog["fur_main"]
	var fur_sec: Color = dog["fur_secondary"]
	var ear_col: Color = dog["ear_color"]
	var bl: float = float(dog.get("body_length", 1.0)) * scale_f
	var bw: float = float(dog.get("body_width", 1.0)) * scale_f
	var ears_type: String = str(dog.get("ears", "pointy"))
	var tail_type: String = str(dog.get("tail", "curled"))

	var body_w := 20.0 * bw
	var body_l := 32.0 * bl
	var stride := sin(phase) * 5.0 * scale_f
	var wag := sin(phase * 1.15) * 6.0 * scale_f
	var alpha := 0.72 if is_tunnel else 1.0

	if is_tunnel:
		fur_main = Color(fur_main.r, fur_main.g, fur_main.b, alpha)
		fur_sec = Color(fur_sec.r, fur_sec.g, fur_sec.b, alpha)
		ear_col = Color(ear_col.r, ear_col.g, ear_col.b, alpha)
		scarf_col = Color(scarf_col.r, scarf_col.g, scarf_col.b, alpha)

	if show_shadow:
		var sh_col := Color(0.16, 0.22, 0.20, 0.10 if is_tunnel else 0.16)
		draw_ellipse(ci, pos + Vector2(2.0 * scale_f, 4.0 * scale_f), body_w * 0.62, body_l * 0.58, sh_col, 18)

	# Pfoten (hinten + vorne animiert)
	var paw_r := 3.8 * scale_f
	ci.draw_circle(pos + Vector2(-body_w * 0.48, body_l * 0.26 - stride), paw_r, fur_sec)
	ci.draw_circle(pos + Vector2(body_w * 0.48, body_l * 0.26 + stride), paw_r, fur_sec)
	ci.draw_circle(pos + Vector2(-body_w * 0.46, -body_l * 0.22 + stride), paw_r, fur_sec)
	ci.draw_circle(pos + Vector2(body_w * 0.46, -body_l * 0.22 - stride), paw_r, fur_sec)

	# Schwanz
	var tail_base := pos + Vector2(0.0, body_l * 0.44)
	match tail_type:
		"plume":
			draw_ellipse(ci, tail_base + Vector2(wag * 0.45, 5.0 * scale_f), 7.5 * scale_f, 8.5 * scale_f, fur_main, 14)
		"ring":
			ci.draw_circle(tail_base + Vector2(wag * 0.35, 3.0 * scale_f), 5.6 * scale_f, fur_main)
			ci.draw_circle(tail_base + Vector2(wag * 0.35, 2.0 * scale_f), 2.8 * scale_f, fur_sec)
		"feathered":
			ci.draw_line(tail_base, tail_base + Vector2(wag * 0.75, 11.0 * scale_f), fur_sec, 6.0 * scale_f, true)
			ci.draw_line(tail_base, tail_base + Vector2(wag * 0.75, 10.0 * scale_f), fur_main, 3.4 * scale_f, true)
		"thin":
			ci.draw_line(tail_base, tail_base + Vector2(wag * 0.85, 10.0 * scale_f), ear_col, 3.4 * scale_f, true)
		_:
			ci.draw_line(tail_base, tail_base + Vector2(wag * 0.55, 8.0 * scale_f), fur_main, 6.5 * scale_f, true)

	# Körper
	draw_capsule_v(ci, pos, body_w, body_l, fur_main)
	# Heller Rücken-/Schulter-Streifen
	draw_capsule_v(ci, pos + Vector2(0.0, -body_l * 0.08), body_w * 0.58, body_l * 0.56, fur_sec)

	# Geschirr & Halstuch
	var collar_y := pos.y - body_l * 0.24
	ci.draw_line(Vector2(pos.x - body_w * 0.52, collar_y), Vector2(pos.x + body_w * 0.52, collar_y), scarf_col, 4.6 * scale_f, true)
	# Flatterndes Tuch-Zipfelchen
	var flutter := sin(phase * 1.4) * 3.0 * scale_f
	var scarf_pts := PackedVector2Array([
		Vector2(pos.x + body_w * 0.22, collar_y),
		Vector2(pos.x + body_w * 0.52 + flutter, collar_y + 11.0 * scale_f),
		Vector2(pos.x + body_w * 0.10 + flutter * 0.6, collar_y + 9.0 * scale_f),
	])
	ci.draw_colored_polygon(scarf_pts, scarf_col)

	# Kopf
	var head_pos := pos + Vector2(0.0, -body_l * 0.44)
	var hr := 9.2 * scale_f * (0.94 if bl > 1.2 else 1.0)
	ci.draw_circle(head_pos, hr, fur_main)
	# Schnauze
	draw_ellipse(ci, head_pos + Vector2(0.0, -hr * 0.72), hr * 0.44, hr * 0.52, fur_sec, 12)
	ci.draw_circle(head_pos + Vector2(0.0, -hr * 1.05), 2.3 * scale_f, Color("#2D2A26", alpha))

	# Ohren
	match ears_type:
		"long_floppy":
			draw_ellipse(ci, head_pos + Vector2(-hr * 0.88, hr * 0.25), hr * 0.42, hr * 0.82, ear_col, 12)
			draw_ellipse(ci, head_pos + Vector2(hr * 0.88, hr * 0.25), hr * 0.42, hr * 0.82, ear_col, 12)
		"floppy":
			draw_ellipse(ci, head_pos + Vector2(-hr * 0.82, hr * 0.15), hr * 0.40, hr * 0.62, ear_col, 12)
			draw_ellipse(ci, head_pos + Vector2(hr * 0.82, hr * 0.15), hr * 0.40, hr * 0.62, ear_col, 12)
		"fluffy":
			ci.draw_circle(head_pos + Vector2(-hr * 0.72, -hr * 0.20), hr * 0.46, ear_col)
			ci.draw_circle(head_pos + Vector2(hr * 0.72, -hr * 0.20), hr * 0.46, ear_col)
		_:
			var le := PackedVector2Array([
				head_pos + Vector2(-hr * 0.85, -hr * 0.05),
				head_pos + Vector2(-hr * 0.58, -hr * 0.92),
				head_pos + Vector2(-hr * 0.18, -hr * 0.35),
			])
			var re := PackedVector2Array([
				head_pos + Vector2(hr * 0.85, -hr * 0.05),
				head_pos + Vector2(hr * 0.58, -hr * 0.92),
				head_pos + Vector2(hr * 0.18, -hr * 0.35),
			])
			ci.draw_colored_polygon(le, ear_col)
			ci.draw_colored_polygon(re, ear_col)

static func draw_dog_portrait(ci: CanvasItem, center: Vector2, radius: float, dog: Dictionary, scarf_col: Color, locked: bool = false) -> void:
	var dog_id: String = str(dog.get("id", ""))
	var tex: Texture2D = _get_circular_portrait(dog_id, locked)
	if tex:
		var d: float = radius * 2.0
		ci.draw_circle(center + Vector2(0.0, 2.0), radius + 1.0, Color(0.16, 0.20, 0.18, 0.14))
		ci.draw_texture_rect(tex, Rect2(center.x - radius, center.y - radius, d, d), false)
		var ring_col: Color = Color("#B8B0A6") if locked else scarf_col
		ci.draw_arc(center, radius - 1.0, 0.0, TAU, 40, ring_col, maxf(2.6, radius * 0.09), true)
		ci.draw_arc(center, radius - maxf(3.0, radius * 0.09), 0.0, TAU, 40, Color("#FFFDF8", 0.75), 1.4, true)
		return

	var bg_col: Color = Color("#DDD6CB") if locked else Color(dog["accent"]).lerp(Color("#FFFDF8"), 0.68)
	ci.draw_circle(center, radius, bg_col)
	var border_col: Color = Color("#C2BAB0") if locked else Color(dog["accent"]).lerp(Color("#2D2A26"), 0.12)
	ci.draw_arc(center, radius - 1.5, 0.0, TAU, 36, border_col, 2.5, true)

	var fur_main: Color = Color("#9B958C") if locked else dog["fur_main"]
	var fur_sec: Color = Color("#CFC9BF") if locked else dog["fur_secondary"]
	var ear_col: Color = Color("#7E7870") if locked else dog["ear_color"]
	var ears_type: String = str(dog.get("ears", "pointy"))

	var hr := radius * 0.50
	var head := center + Vector2(0.0, radius * 0.02)

	# Halstuch unten
	var sc_col: Color = Color("#A59E94") if locked else scarf_col
	draw_ellipse(ci, center + Vector2(0.0, radius * 0.58), radius * 0.52, radius * 0.24, sc_col, 16)
	var knot := PackedVector2Array([
		center + Vector2(-radius * 0.16, radius * 0.58),
		center + Vector2(radius * 0.16, radius * 0.58),
		center + Vector2(0.0, radius * 0.84),
	])
	ci.draw_colored_polygon(knot, sc_col.darkened(0.08))

	# Ohren (hinter/seitlich vom Kopf)
	match ears_type:
		"long_floppy":
			draw_ellipse(ci, head + Vector2(-hr * 0.92, hr * 0.28), hr * 0.38, hr * 0.88, ear_col, 14)
			draw_ellipse(ci, head + Vector2(hr * 0.92, hr * 0.28), hr * 0.38, hr * 0.88, ear_col, 14)
		"floppy":
			draw_ellipse(ci, head + Vector2(-hr * 0.88, hr * 0.12), hr * 0.36, hr * 0.64, ear_col, 14)
			draw_ellipse(ci, head + Vector2(hr * 0.88, hr * 0.12), hr * 0.36, hr * 0.64, ear_col, 14)
		"fluffy":
			ci.draw_circle(head + Vector2(-hr * 0.68, -hr * 0.68), hr * 0.42, ear_col)
			ci.draw_circle(head + Vector2(hr * 0.68, -hr * 0.68), hr * 0.42, ear_col)
		_:
			var le := PackedVector2Array([
				head + Vector2(-hr * 0.82, -hr * 0.25),
				head + Vector2(-hr * 0.72, -hr * 1.18),
				head + Vector2(-hr * 0.18, -hr * 0.68),
			])
			var re := PackedVector2Array([
				head + Vector2(hr * 0.82, -hr * 0.25),
				head + Vector2(hr * 0.72, -hr * 1.18),
				head + Vector2(hr * 0.18, -hr * 0.68),
			])
			ci.draw_colored_polygon(le, ear_col)
			ci.draw_colored_polygon(re, ear_col)
			var inner := Color("#E8C4C4") if not locked else Color("#BDB6AC")
			ci.draw_colored_polygon(PackedVector2Array([
				head + Vector2(-hr * 0.68, -hr * 0.36),
				head + Vector2(-hr * 0.62, -hr * 0.94),
				head + Vector2(-hr * 0.30, -hr * 0.62),
			]), inner)
			ci.draw_colored_polygon(PackedVector2Array([
				head + Vector2(hr * 0.68, -hr * 0.36),
				head + Vector2(hr * 0.62, -hr * 0.94),
				head + Vector2(hr * 0.30, -hr * 0.62),
			]), inner)

	# Kopf
	ci.draw_circle(head, hr, fur_main)
	# Helle Wangen & Schnauze
	draw_ellipse(ci, head + Vector2(0.0, hr * 0.26), hr * 0.76, hr * 0.56, fur_sec, 18)
	draw_ellipse(ci, head + Vector2(0.0, hr * 0.22), hr * 0.42, hr * 0.34, fur_sec.lightened(0.08), 14)
	# Niedliche Bäckchen (nur entsperrt)
	if not locked:
		var cheek := Color("#E096A4", 0.38)
		ci.draw_circle(head + Vector2(-hr * 0.52, hr * 0.18), hr * 0.18, cheek)
		ci.draw_circle(head + Vector2(hr * 0.52, hr * 0.18), hr * 0.18, cheek)

	# Augen
	var eye_col := Color("#2D2A26") if not locked else Color("#6E6962")
	var eye_r := maxf(2.0, hr * 0.15)
	ci.draw_circle(head + Vector2(-hr * 0.34, -hr * 0.10), eye_r, eye_col)
	ci.draw_circle(head + Vector2(hr * 0.34, -hr * 0.10), eye_r, eye_col)
	if not locked:
		ci.draw_circle(head + Vector2(-hr * 0.38, -hr * 0.14), eye_r * 0.38, Color.WHITE)
		ci.draw_circle(head + Vector2(hr * 0.30, -hr * 0.14), eye_r * 0.38, Color.WHITE)

	# Nase & kleines Lächeln
	draw_ellipse(ci, head + Vector2(0.0, hr * 0.12), hr * 0.17, hr * 0.13, eye_col, 10)
	ci.draw_arc(head + Vector2(-hr * 0.11, hr * 0.26), hr * 0.12, 0.2, PI - 0.1, 10, eye_col, maxf(1.4, radius * 0.045), true)
	ci.draw_arc(head + Vector2(hr * 0.11, hr * 0.26), hr * 0.12, 0.1, PI - 0.2, 10, eye_col, maxf(1.4, radius * 0.045), true)

static func draw_sled_topdown(ci: CanvasItem, pos: Vector2, sled_style: Dictionary, musher_style: Dictionary, tilt: float, phase: float, scale_f: float = 1.0, show_shadow: bool = true) -> void:
	var s_main: Color = sled_style["main"]
	var s_trim: Color = sled_style["trim"]
	var s_run: Color = sled_style["runner"]
	var m_coat: Color = musher_style["coat"]
	var m_hat: Color = musher_style["hat"]
	var m_scarf: Color = musher_style["scarf"]

	var w := 42.0 * scale_f
	var h := 62.0 * scale_f

	if show_shadow:
		draw_round_box(ci, Rect2(pos.x - w * 0.56 + 4.0 * scale_f, pos.y - h * 0.48 + 6.0 * scale_f, w * 1.12, h * 0.98), 10.0 * scale_f, Color(0.16, 0.22, 0.20, 0.15))

	# Kufen links & rechts
	var runner_w := 6.0 * scale_f
	draw_round_box(ci, Rect2(pos.x - w * 0.58, pos.y - h * 0.62, runner_w, h * 1.18), 3.0 * scale_f, s_run)
	draw_round_box(ci, Rect2(pos.x + w * 0.58 - runner_w, pos.y - h * 0.62, runner_w, h * 1.18), 3.0 * scale_f, s_run)

	# Schlitten-Deck
	var body_rect := Rect2(pos.x - w * 0.48, pos.y - h * 0.46, w * 0.96, h * 0.88)
	draw_round_box(ci, body_rect, 8.0 * scale_f, s_main, s_run, 2)
	# Querlatten / Trim
	draw_round_box(ci, Rect2(pos.x - w * 0.40, pos.y - h * 0.40, w * 0.80, h * 0.16), 4.0 * scale_f, s_trim)
	draw_round_box(ci, Rect2(pos.x - w * 0.36, pos.y - h * 0.18, w * 0.72, h * 0.32), 5.0 * scale_f, Color("#F7F3EA", 0.72))

	# Griffbügel hinten
	ci.draw_line(pos + Vector2(-w * 0.44, h * 0.34), pos + Vector2(w * 0.44, h * 0.34), s_run, 4.5 * scale_f, true)

	# Musherin (von oben/hinten)
	var m_pos := pos + Vector2(tilt * 4.0 * scale_f, h * 0.26)
	# Flatternder Schal
	var sw := sin(phase * 1.2) * 5.0 * scale_f
	var scarf_pts := PackedVector2Array([
		m_pos + Vector2(-3.0 * scale_f, 4.0 * scale_f),
		m_pos + Vector2(4.0 * scale_f, 4.0 * scale_f),
		m_pos + Vector2(10.0 * scale_f + sw, 26.0 * scale_f),
		m_pos + Vector2(-2.0 * scale_f + sw * 0.7, 24.0 * scale_f),
	])
	ci.draw_colored_polygon(scarf_pts, m_scarf)
	# Schultern / Parka
	draw_ellipse(ci, m_pos, 15.0 * scale_f, 10.5 * scale_f, m_coat, 16)
	# Mütze + Bommel
	ci.draw_circle(m_pos + Vector2(0.0, -2.0 * scale_f), 10.5 * scale_f, m_coat.darkened(0.1))
	ci.draw_circle(m_pos + Vector2(0.0, -1.0 * scale_f), 8.2 * scale_f, m_hat)
	ci.draw_circle(m_pos + Vector2(0.0, 2.5 * scale_f), 3.8 * scale_f, Color("#FFFDF8"))

static func draw_pine_tree(ci: CanvasItem, pos: Vector2, radius: float, main_col: Color, dark_col: Color) -> void:
	draw_ellipse(ci, pos + Vector2(radius * 0.22, radius * 0.26), radius * 0.86, radius * 0.72, Color(0.15, 0.20, 0.18, 0.14), 16)
	ci.draw_circle(pos, radius, dark_col)
	# 8-zackige weiche Tannen-Silhouette
	var pts := PackedVector2Array()
	var spikes := 14
	for i in range(spikes):
		var a := TAU * float(i) / float(spikes)
		var r := radius * (1.02 if i % 2 == 0 else 0.72)
		pts.append(pos + Vector2(cos(a) * r, sin(a) * r))
	ci.draw_colored_polygon(pts, main_col)
	# Schneehaube
	var inner := PackedVector2Array()
	for i in range(spikes):
		var a := TAU * float(i) / float(spikes) + 0.18
		var r := radius * (0.58 if i % 2 == 0 else 0.34)
		inner.append(pos + Vector2(cos(a) * r - radius * 0.06, sin(a) * r - radius * 0.08))
	ci.draw_colored_polygon(inner, Color("#F7F3EA", 0.90))
	ci.draw_circle(pos + Vector2(-radius * 0.05, -radius * 0.06), radius * 0.18, Color("#FFFDF8"))

static func draw_log_obstacle(ci: CanvasItem, pos: Vector2, w: float, h: float) -> void:
	# Schatten
	draw_round_box(ci, Rect2(pos.x - w * 0.5 + 3, pos.y - h * 0.5 + 6, w, h), h * 0.45, Color(0.16, 0.20, 0.18, 0.18))
	# Stamm
	draw_round_box(ci, Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h), h * 0.45, Color("#8B5E3C"), Color("#5E3D26"), 2)
	# Stirnflächen
	draw_ellipse(ci, Vector2(pos.x - w * 0.43, pos.y), h * 0.24, h * 0.42, Color("#D7B892"), 12)
	draw_ellipse(ci, Vector2(pos.x + w * 0.43, pos.y), h * 0.24, h * 0.42, Color("#C9A57B"), 12)
	# Schneehaube
	draw_round_box(ci, Rect2(pos.x - w * 0.34, pos.y - h * 0.5, w * 0.62, h * 0.40), 5.0, Color("#F7F3EA", 0.92))

static func draw_snow_patch(ci: CanvasItem, pos: Vector2, w: float, h: float) -> void:
	draw_ellipse(ci, pos, w * 0.5, h * 0.5, Color("#D3C9B8", 0.85), 22)
	draw_ellipse(ci, pos + Vector2(-w * 0.06, -h * 0.06), w * 0.38, h * 0.32, Color("#E3DBCE", 0.90), 18)
	draw_ellipse(ci, pos + Vector2(w * 0.14, h * 0.12), w * 0.24, h * 0.18, Color("#C8BFAF", 0.72), 14)

static func draw_ice_strip(ci: CanvasItem, pos: Vector2, w: float, h: float) -> void:
	var r := Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h)
	draw_round_box(ci, r, 16.0, Color("#BBDDE1", 0.82), Color("#8BBBC2", 0.8), 2)
	# Glanz-Streifen
	for i in range(2):
		var oy := -h * 0.22 + float(i) * h * 0.36
		ci.draw_line(
			Vector2(pos.x - w * 0.30, pos.y + oy + 14.0),
			Vector2(pos.x + w * 0.30, pos.y + oy - 14.0),
			Color("#F2FBFC", 0.82),
			7.0,
			true
		)

static func draw_boost_gate(ci: CanvasItem, pos: Vector2, w: float, accent_col: Color, time_sec: float) -> void:
	var pulse := 0.5 + 0.5 * sin(time_sec * 7.0)
	# Boden-Chevrons
	for i in range(2):
		var cy := pos.y + 12.0 - float(i) * 18.0
		var col := Color("#D9A441", 0.55 + 0.35 * (pulse if i == 1 else (1.0 - pulse)))
		ci.draw_line(Vector2(pos.x - w * 0.28, cy + 9.0), Vector2(pos.x, cy - 5.0), col, 5.5, true)
		ci.draw_line(Vector2(pos.x + w * 0.28, cy + 9.0), Vector2(pos.x, cy - 5.0), col, 5.5, true)
	# Holzpfosten links & rechts + Fähnchen
	var left_x := pos.x - w * 0.44
	var right_x := pos.x + w * 0.44
	ci.draw_circle(Vector2(left_x, pos.y), 7.5, Color("#8B5E3C"))
	ci.draw_circle(Vector2(left_x, pos.y), 4.0, Color("#D9A441"))
	ci.draw_circle(Vector2(right_x, pos.y), 7.5, Color("#8B5E3C"))
	ci.draw_circle(Vector2(right_x, pos.y), 4.0, Color("#D9A441"))
	ci.draw_line(Vector2(left_x, pos.y - 2.0), Vector2(right_x, pos.y - 2.0), accent_col, 3.0, true)

static func draw_treat(ci: CanvasItem, pos: Vector2, time_sec: float) -> void:
	var bob := sin(time_sec * 5.0 + pos.x * 0.05) * 3.0
	var p := pos + Vector2(0.0, bob)
	draw_ellipse(ci, pos + Vector2(0.0, 12.0), 12.0, 5.0, Color(0.16, 0.20, 0.18, 0.14), 12)
	# Leckerli-Knochen in warmem Honig-Beere-Look
	var col := Color("#C97A8F")
	var cream := Color("#FFF5E6")
	ci.draw_circle(p, 16.0, Color("#D9A441", 0.24))
	ci.draw_circle(p + Vector2(-9.5, -4.5), 5.0, col)
	ci.draw_circle(p + Vector2(-9.5, 4.5), 5.0, col)
	ci.draw_circle(p + Vector2(9.5, -4.5), 5.0, col)
	ci.draw_circle(p + Vector2(9.5, 4.5), 5.0, col)
	ci.draw_rect(Rect2(p.x - 9.5, p.y - 4.8, 19.0, 9.6), col)
	draw_heart(ci, p + Vector2(0.0, 0.5), 9.5, cream)

static func draw_coin(ci: CanvasItem, pos: Vector2, time_sec: float) -> void:
	var bob := sin(time_sec * 4.5 + pos.y * 0.02) * 2.5
	var p := pos + Vector2(0.0, bob)
	draw_ellipse(ci, pos + Vector2(0.0, 13.0), 10.0, 4.5, Color(0.16, 0.20, 0.18, 0.14), 12)
	ci.draw_circle(p, 13.5, Color("#B98428"))
	ci.draw_circle(p, 11.5, Color("#D9A441"))
	ci.draw_circle(p, 8.8, Color("#F0D18A"))
	draw_paw(ci, p, 5.2, Color("#B98428"))

static func draw_medal(ci: CanvasItem, center: Vector2, radius: float, tier: int) -> void:
	var ribbon_col := Color("#9E425D") if tier > 0 else Color("#B8B1A7")
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-radius * 0.45, -radius * 0.4),
		center + Vector2(-radius * 0.1, -radius * 1.4),
		center + Vector2(radius * 0.12, -radius * 1.4),
		center + Vector2(-radius * 0.12, -radius * 0.4),
	]), ribbon_col)
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(radius * 0.45, -radius * 0.4),
		center + Vector2(radius * 0.1, -radius * 1.4),
		center + Vector2(-radius * 0.12, -radius * 1.4),
		center + Vector2(radius * 0.12, -radius * 0.4),
	]), ribbon_col.lightened(0.1))

	var outer := Color("#CFC8BC")
	var inner := Color("#E5DFD5")
	match tier:
		1:
			outer = Color("#9B6544")
			inner = Color("#C98E68")
		2:
			outer = Color("#8E969C")
			inner = Color("#CDD4D9")
		3:
			outer = Color("#B98428")
			inner = Color("#F0D18A")
	ci.draw_circle(center, radius, outer)
	ci.draw_circle(center, radius * 0.78, inner)
	draw_paw(ci, center, radius * 0.44, outer)

static func draw_curve_sign(ci: CanvasItem, center: Vector2, dir: int, sharp: float, pulse: float, severity: String = "") -> void:
	var is_hairpin: bool = (severity == "hairpin") or (severity == "" and sharp >= 0.95)
	var is_mild: bool = (severity == "mild") or (severity == "" and sharp < 0.6)
	var bg: Color = Color("#B83B48") if is_hairpin else (Color("#6F8F7D") if is_mild else Color("#D9A441"))
	var bw: float = 118.0 if is_hairpin else 92.0
	var bh: float = 68.0 if is_hairpin else 58.0
	draw_round_box(
		ci,
		Rect2(center.x - bw * 0.5, center.y - bh * 0.5, bw, bh),
		14.0,
		Color(bg.r, bg.g, bg.b, 0.88 + 0.12 * pulse),
		Color("#FFFDF8"),
		4 if is_hairpin else 3
	)
	var d := float(dir)
	var ac := center + Vector2(0.0, -7.0)
	if is_hairpin:
		# Doppel-Pfeil / Haarnadel-Zeichen
		var u_pts := PackedVector2Array([
			ac + Vector2(-d * 18.0, 12.0),
			ac + Vector2(-d * 18.0, -6.0),
			ac + Vector2(d * 12.0, -10.0),
			ac + Vector2(d * 12.0, 8.0),
		])
		ci.draw_polyline(u_pts, Color("#FFFDF8"), 5.5, true)
		var tip_h := ac + Vector2(d * 12.0, 15.0)
		ci.draw_colored_polygon(PackedVector2Array([
			tip_h,
			ac + Vector2(d * 3.0, 3.0),
			ac + Vector2(d * 21.0, 3.0),
		]), Color("#FFFDF8"))
	else:
		# Sanfter Kurvenpfeil
		var pts := PackedVector2Array([
			ac + Vector2(-d * 12.0, 12.0),
			ac + Vector2(-d * 8.0, -2.0),
			ac + Vector2(d * 10.0, -10.0),
		])
		ci.draw_polyline(pts, Color("#FFFDF8"), 5.0, true)
		var tip := ac + Vector2(d * 16.0, -10.0)
		ci.draw_colored_polygon(PackedVector2Array([
			tip,
			ac + Vector2(d * 4.0, -18.0),
			ac + Vector2(d * 4.0, -2.0),
		]), Color("#FFFDF8"))
	var lbl_txt: String = "Scharf!" if is_hairpin else ("Leicht" if is_mild else "Kurve")
	ci.draw_string(ThemeDB.fallback_font, Vector2(center.x - bw * 0.5, center.y + bh * 0.5 - 7.0), lbl_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color("#FFFDF8"))

static func draw_wind_streaks(ci: CanvasItem, view_w: float, max_y: float, time_sec: float, strength: float) -> void:
	var count := int(round(9.0 * strength))
	for i in range(count):
		var wy := fmod(float(i) * 97.0 + time_sec * 180.0, max_y)
		var wx := fmod(float(i) * 143.0 + time_sec * 360.0, view_w + 160.0) - 80.0
		ci.draw_line(Vector2(wx, wy), Vector2(wx + 68.0, wy + 16.0), Color("#FFFFFF", 0.34), 2.5, true)

static func draw_sparkle(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.28, -r * 0.28),
		center + Vector2(r, 0.0),
		center + Vector2(r * 0.28, r * 0.28),
		center + Vector2(0.0, r),
		center + Vector2(-r * 0.28, r * 0.28),
		center + Vector2(-r, 0.0),
		center + Vector2(-r * 0.28, -r * 0.28),
	])
	ci.draw_colored_polygon(pts, color)

static func draw_pawprint(ci: CanvasItem, pos: Vector2, alpha: float) -> void:
	var col := Color(0.28, 0.33, 0.30, alpha)
	ci.draw_circle(pos + Vector2(0.0, 2.0), 2.6, col)
	ci.draw_circle(pos + Vector2(-2.8, -1.6), 1.3, col)
	ci.draw_circle(pos + Vector2(0.0, -2.5), 1.3, col)
	ci.draw_circle(pos + Vector2(2.8, -1.6), 1.3, col)

static func draw_snow_bush(ci: CanvasItem, pos: Vector2, r: float, col: Color) -> void:
	draw_ellipse(ci, pos + Vector2(2.0, 3.0), r * 1.05, r * 0.72, Color(0.16, 0.22, 0.20, 0.14), 12)
	ci.draw_circle(pos + Vector2(-r * 0.38, 0.0), r * 0.62, col)
	ci.draw_circle(pos + Vector2(r * 0.38, 1.0), r * 0.56, col)
	ci.draw_circle(pos + Vector2(0.0, -r * 0.25), r * 0.68, col.lightened(0.08))
	draw_ellipse(ci, pos + Vector2(0.0, -r * 0.45), r * 0.72, r * 0.30, Color("#F7F3EA", 0.90), 12)

static func draw_curve_post(ci: CanvasItem, pos: Vector2, is_ice: bool, time_sec: float) -> void:
	ci.draw_circle(pos + Vector2(2.0, 3.0), 5.0, Color(0.14, 0.18, 0.16, 0.18))
	ci.draw_circle(pos, 5.5, Color("#5E3D26"))
	ci.draw_circle(pos, 3.6, Color("#8B5E3C"))
	var flutter := sin(time_sec * 8.0 + pos.y * 0.05) * 3.0
	var flag_col := Color("#D9A441") if is_ice else Color("#9E425D")
	ci.draw_colored_polygon(PackedVector2Array([
		pos + Vector2(2.0, -1.0),
		pos + Vector2(18.0 + flutter, 3.0),
		pos + Vector2(2.0, 8.0),
	]), flag_col)

static func draw_finish_arch(ci: CanvasItem, cx: float, y: float, road_w: float, time_sec: float) -> void:
	var hw := road_w * 0.5
	# Schachbrett-Zielband auf dem Boden
	var sq := 20.0
	var cols := int(road_w / sq)
	for r in range(2):
		for c in range(cols):
			var col := Color("#2F453B") if (c + r) % 2 == 0 else Color("#FFFDF8")
			ci.draw_rect(Rect2(cx - hw + float(c) * sq, y + float(r) * sq, sq, sq), col)
	# Holz-Türmchen links & rechts + Wimpelgirlande
	var lx := cx - hw - 10.0
	var rx := cx + hw + 10.0
	draw_round_box(ci, Rect2(lx - 8.0, y - 34.0, 16.0, 74.0), 6.0, Color("#8B5E3C"), Color("#5E3D26"), 2)
	draw_round_box(ci, Rect2(rx - 8.0, y - 34.0, 16.0, 74.0), 6.0, Color("#8B5E3C"), Color("#5E3D26"), 2)
	ci.draw_circle(Vector2(lx, y - 34.0), 8.0, Color("#D9A441"))
	ci.draw_circle(Vector2(rx, y - 34.0), 8.0, Color("#D9A441"))
	ci.draw_line(Vector2(lx, y - 28.0), Vector2(rx, y - 28.0), Color("#9E425D"), 4.0, true)
	var flags := 8
	for i in range(flags):
		var fx := lerpf(lx + 16.0, rx - 16.0, float(i) / float(flags - 1))
		var fy := y - 26.0 + sin(time_sec * 6.0 + float(i)) * 2.0
		var fc := Color("#D9A441") if i % 2 == 0 else Color("#FFFDF8")
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 9.0, fy),
			Vector2(fx + 9.0, fy),
			Vector2(fx, fy + 16.0),
		]), fc)

static func draw_sun_rays(ci: CanvasItem, view_w: float, max_y: float, time_sec: float) -> void:
	for i in range(3):
		var ox := 40.0 + float(i) * 185.0 + sin(time_sec * 0.4 + float(i)) * 18.0
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(ox, 0.0),
			Vector2(ox + 68.0, 0.0),
			Vector2(ox + 210.0, max_y),
			Vector2(ox + 100.0, max_y),
		]), Color("#F5DDA0", 0.08))

static func draw_ice_crystals(ci: CanvasItem, view_w: float, max_y: float, time_sec: float) -> void:
	for i in range(10):
		var x := fmod(float(i) * 73.0 + 35.0, view_w - 60.0) + 30.0
		var y := fmod(float(i) * 119.0 + time_sec * 42.0, max_y - 120.0) + 110.0
		var tw := 0.35 + 0.65 * absf(sin(time_sec * 3.0 + float(i) * 1.3))
		draw_sparkle(ci, Vector2(x, y), 6.0 + tw * 5.0, Color("#FFFFFF", 0.48 * tw))

static func draw_aurora_ribbons(ci: CanvasItem, view_w: float, time_sec: float) -> void:
	var bands := [
		[78.0, Color("#78BBA3", 0.19), 0.7],
		[118.0, Color("#C97A8F", 0.15), 1.0],
		[152.0, Color("#D9A441", 0.10), 1.3],
	]
	for b in bands:
		var by: float = b[0]
		var col: Color = b[1]
		var sp: float = b[2]
		var pts := PackedVector2Array()
		for i in range(13):
			var x := view_w * float(i) / 12.0
			var y := by + sin(float(i) * 0.65 + time_sec * sp) * 20.0
			pts.append(Vector2(x, y - 22.0))
		for i in range(12, -1, -1):
			var x2 := view_w * float(i) / 12.0
			var y2 := by + sin(float(i) * 0.65 + time_sec * sp) * 20.0
			pts.append(Vector2(x2, y2 + 26.0))
		ci.draw_colored_polygon(pts, col)

static func draw_starfield(ci: CanvasItem, view_w: float, max_y: float, time_sec: float) -> void:
	for i in range(22):
		var x := fmod(float(i) * 91.0 + 18.0, view_w - 20.0) + 10.0
		var y := fmod(float(i) * 53.0 + 12.0, minf(260.0, max_y)) + 8.0
		var tw := 0.35 + 0.65 * absf(sin(time_sec * 2.2 + float(i) * 1.7))
		if i % 5 == 0:
			draw_sparkle(ci, Vector2(x, y), 4.5 + tw * 3.0, Color("#FFF7DF", 0.65 * tw))
		else:
			ci.draw_circle(Vector2(x, y), 1.6 + tw * 1.2, Color("#FFF7DF", 0.55 * tw))

static func draw_cabin(ci: CanvasItem, pos: Vector2, scale_f: float, time_sec: float) -> void:
	var w := 56.0 * scale_f
	var h := 34.0 * scale_f
	# Rauch aus dem Schornstein
	var ch_x := pos.x + w * 0.24
	var ch_y := pos.y - h * 0.92
	ci.draw_rect(Rect2(ch_x - 4.0 * scale_f, ch_y, 8.0 * scale_f, 16.0 * scale_f), Color("#5E3D26"))
	for s in range(3):
		var p := fmod(time_sec * 0.45 + float(s) * 0.33, 1.0)
		var sx := ch_x + sin(time_sec * 1.8 + float(s) * 2.0) * 6.0 * scale_f + p * 10.0 * scale_f
		var sy := ch_y - p * 26.0 * scale_f
		ci.draw_circle(Vector2(sx, sy), (3.5 + p * 5.0) * scale_f, Color("#FFFDF8", 0.55 * (1.0 - p)))
	# Holzwand
	draw_round_box(ci, Rect2(pos.x - w * 0.5, pos.y - h * 0.4, w, h * 0.85), 3.0 * scale_f, Color("#8B5E3C"), Color("#5E3D26"), 2)
	# Dach + dicke Schneehaube
	var roof := PackedVector2Array([
		Vector2(pos.x - w * 0.62, pos.y - h * 0.32),
		Vector2(pos.x, pos.y - h * 1.05),
		Vector2(pos.x + w * 0.62, pos.y - h * 0.32),
	])
	ci.draw_colored_polygon(roof, Color("#5E3D26"))
	var snow_roof := PackedVector2Array([
		Vector2(pos.x - w * 0.58, pos.y - h * 0.38),
		Vector2(pos.x, pos.y - h * 1.02),
		Vector2(pos.x + w * 0.58, pos.y - h * 0.38),
	])
	ci.draw_colored_polygon(snow_roof, Color("#F7F3EA"))
	# Warm leuchtende Fenster + Tür
	draw_round_box(ci, Rect2(pos.x - w * 0.32, pos.y - h * 0.14, 12.0 * scale_f, 11.0 * scale_f), 2.0, Color("#F4CE7A"), Color("#5E3D26"), 1)
	draw_round_box(ci, Rect2(pos.x + w * 0.12, pos.y - h * 0.14, 12.0 * scale_f, 11.0 * scale_f), 2.0, Color("#F4CE7A"), Color("#5E3D26"), 1)
	draw_round_box(ci, Rect2(pos.x - 6.0 * scale_f, pos.y + h * 0.04, 12.0 * scale_f, h * 0.40), 2.0, Color("#5E3D26"))

