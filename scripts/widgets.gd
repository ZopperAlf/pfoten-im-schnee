extends RefCounted
## Wiederverwendbare Warm-Nordische Vektor-UI-Widgets inkl. gemütlicher Hundehof-Vorschau.

const VectorArt := preload("res://scripts/vector_art.gd")

class DogPortrait extends Control:
	var dog_data: Dictionary = {}
	var scarf_col: Color = Color("#9E425D")
	var is_locked: bool = false

	func _init(p_dog: Dictionary = {}, p_scarf: Color = Color("#9E425D"), p_locked: bool = false, px_size: float = 64.0) -> void:
		dog_data = p_dog
		scarf_col = p_scarf
		is_locked = p_locked
		custom_minimum_size = Vector2(px_size, px_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if dog_data.is_empty():
			return
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		VectorArt.draw_dog_portrait(self, c, r, dog_data, scarf_col, is_locked)

class MedalBadge extends Control:
	var tier: int = 0

	func _init(p_tier: int = 0, px_size: float = 48.0) -> void:
		tier = p_tier
		custom_minimum_size = Vector2(px_size, px_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.63)
		var r := minf(size.x, size.y) * 0.30
		VectorArt.draw_medal(self, c, r, tier)

class CoinIcon extends Control:
	func _init(px_size: float = 24.0) -> void:
		custom_minimum_size = Vector2(px_size, px_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		draw_circle(c, r, Color("#B98428"))
		draw_circle(c, r * 0.85, Color("#D9A441"))
		draw_circle(c, r * 0.65, Color("#F0D18A"))
		VectorArt.draw_paw(self, c, r * 0.38, Color("#B98428"))

class HeartRow extends Control:
	var filled: int = 1
	var total: int = 5

	func _init(p_filled: int = 1, p_total: int = 5, h: float = 16.0) -> void:
		filled = p_filled
		total = p_total
		custom_minimum_size = Vector2(float(total) * (h + 2.0), h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var step := size.y + 2.0
		for i in range(total):
			var c := Vector2(size.y * 0.5 + float(i) * step, size.y * 0.5)
			var col := Color("#C97A8F") if i < filled else Color("#E2D9CE")
			VectorArt.draw_heart(self, c, size.y * 0.85, col)

class TeamHeroPreview extends Control:
	var _t: float = 0.0
	var _flakes: Array = []
	var _banner_tex: Texture2D = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists("res://assets/hero_banner.jpg"):
			_banner_tex = load("res://assets/hero_banner.jpg") as Texture2D
		var rng := RandomNumberGenerator.new()
		rng.seed = 123
		for i in range(34):
			_flakes.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"r": rng.randf_range(1.4, 3.6),
				"s": rng.randf_range(0.05, 0.14),
			})

	func _process(delta: float) -> void:
		_t += delta
		for f in _flakes:
			f["y"] = fmod(float(f["y"]) + float(f["s"]) * delta, 1.0)
			f["x"] = fmod(float(f["x"]) + sin(_t * 0.7 + float(f["r"]) * 4.0) * 0.01 * delta + 1.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 1.0 or h <= 1.0:
			return

		# Hintergrund (optional generierte Illustration, sonst prozedurale Winterlandschaft!)
		VectorArt.draw_round_box(self, Rect2(0, 0, w, h), 24.0, Color("#D5E1DC"), Color("#BFCEC7"), 2)
		if _banner_tex:
			draw_texture_rect(_banner_tex, Rect2(6, 6, w - 12, h - 12), false, Color(1, 1, 1, 0.90))
		else:
			VectorArt.draw_aurora_ribbons(self, w, _t)
			VectorArt.draw_ellipse(self, Vector2(w * 0.20, h * 0.96), w * 0.48, h * 0.54, Color("#EBE6DB"), 24)
			VectorArt.draw_ellipse(self, Vector2(w * 0.80, h * 1.00), w * 0.50, h * 0.56, Color("#E4DDD0"), 24)

		# Schneebahn in der Mitte (leicht transparent damit die Kulisse durchscheint)
		VectorArt.draw_round_box(self, Rect2(w * 0.30, 0, w * 0.40, h), 0.0, Color("#F7F3EA", 0.84))
		draw_line(Vector2(w * 0.30, 0), Vector2(w * 0.30, h), Color("#D8CFC0"), 2.0)
		draw_line(Vector2(w * 0.70, 0), Vector2(w * 0.70, h), Color("#D8CFC0"), 2.0)

		# Laufende Kufen- & Pfotenspuren
		var scroll := fmod(_t * 58.0, 44.0)
		for i in range(-1, 6):
			var ly := float(i) * 44.0 + scroll
			draw_line(Vector2(w * 0.5 - 18.0, ly), Vector2(w * 0.5 - 18.0, ly + 18.0), Color("#DFD6C7"), 3.0, true)
			draw_line(Vector2(w * 0.5 + 18.0, ly + 22.0), Vector2(w * 0.5 + 18.0, ly + 40.0), Color("#DFD6C7"), 3.0, true)
			VectorArt.draw_pawprint(self, Vector2(w * 0.5 - 10.0, ly + 8.0), 0.24)
			VectorArt.draw_pawprint(self, Vector2(w * 0.5 + 10.0, ly + 28.0), 0.24)

		# Gemütliche Hundehof-Kulisse (nur zeichnen falls kein Banner-Bild geladen ist)
		if not _banner_tex:
			VectorArt.draw_cabin(self, Vector2(w * 0.145, h * 0.44), 0.92, _t)
			VectorArt.draw_pine_tree(self, Vector2(w * 0.08, h * 0.78), 20.0, Color("#567465"), Color("#395045"))
			VectorArt.draw_pine_tree(self, Vector2(w * 0.22, h * 0.78), 16.0, Color("#6F8F7D"), Color("#4B6759"))
			VectorArt.draw_pine_tree(self, Vector2(w * 0.89, h * 0.34), 22.0, Color("#567465"), Color("#395045"))
			VectorArt.draw_pine_tree(self, Vector2(w * 0.82, h * 0.74), 24.0, Color("#4D695B"), Color("#30473C"))
			VectorArt.draw_snow_bush(self, Vector2(w * 0.75, h * 0.48), 11.0, Color("#6F8F7D"))

		# Funkelnde Lichterkette oben über der Szene
		draw_line(Vector2(18, 18), Vector2(w - 18, 18), Color("#5E3D26", 0.55), 1.8, true)
		for i in range(9):
			var lx := lerpf(32.0, w - 32.0, float(i) / 8.0)
			var ly := 18.0 + sin(float(i) * 0.78) * 6.0
			var glow := 0.55 + 0.45 * sin(_t * 4.0 + float(i) * 1.1)
			draw_circle(Vector2(lx, ly), 6.0, Color("#F4CE7A", 0.22 * glow))
			draw_circle(Vector2(lx, ly), 2.8, Color("#FFF3C9", 0.85))

		# Aktuelles Team von oben (lebendige Vorschau für Styling & Teamgröße!)
		var cx := w * 0.5
		var team := GameData.active_team
		var scarf_col: Color = GameData.get_scarf_style()["color"]
		var sled_style := GameData.get_sled_style()
		var musher_style := GameData.get_musher_style()

		var sled_y := h * 0.76
		var dog_count := team.size()
		var base_scale := 0.88 if dog_count <= 2 else (0.80 if dog_count == 3 else 0.72)

		var dog_positions: Array[Vector2] = []
		if dog_count == 1:
			dog_positions.append(Vector2(cx, sled_y - 64.0))
		elif dog_count == 2:
			dog_positions.append(Vector2(cx - 24.0, sled_y - 62.0))
			dog_positions.append(Vector2(cx + 24.0, sled_y - 62.0))
		elif dog_count == 3:
			dog_positions.append(Vector2(cx, sled_y - 96.0))
			dog_positions.append(Vector2(cx - 25.0, sled_y - 54.0))
			dog_positions.append(Vector2(cx + 25.0, sled_y - 54.0))
		else:
			dog_positions.append(Vector2(cx - 23.0, sled_y - 94.0))
			dog_positions.append(Vector2(cx + 23.0, sled_y - 94.0))
			dog_positions.append(Vector2(cx - 25.0, sled_y - 52.0))
			dog_positions.append(Vector2(cx + 25.0, sled_y - 52.0))

		for dp in dog_positions:
			draw_line(Vector2(cx, sled_y - 24.0), dp + Vector2(0.0, 6.0), Color("#8B5E3C", 0.78), 2.2, true)
		for i in range(dog_count):
			var d := GameData.get_dog(team[i])
			VectorArt.draw_dog_topdown(self, dog_positions[i], d, scarf_col, _t * 9.5 + float(i) * 1.4, base_scale)
		VectorArt.draw_sled_topdown(self, Vector2(cx, sled_y), sled_style, musher_style, 0.0, _t * 8.0, 0.85)

		# Schneeflöckchen & Glitzer
		for f in _flakes:
			draw_circle(Vector2(float(f["x"]) * w, float(f["y"]) * h), float(f["r"]), Color("#FFFFFF", 0.68))

		# Rahmen drüber
		var rim := StyleBoxFlat.new()
		rim.draw_center = false
		rim.border_color = Color("#CBD9D2")
		rim.border_width_left = 2
		rim.border_width_right = 2
		rim.border_width_top = 2
		rim.border_width_bottom = 2
		rim.corner_radius_top_left = 22
		rim.corner_radius_top_right = 22
		rim.corner_radius_bottom_left = 22
		rim.corner_radius_bottom_right = 22
		draw_style_box(rim, Rect2(0, 0, w, h))

class CareBar extends Control:
	var value: float = 100.0
	var fill_col: Color = Color("#6F8F7D")

	func _init(p_val: float = 100.0, p_col: Color = Color("#6F8F7D"), w: float = 90.0, h: float = 10.0) -> void:
		value = clampf(p_val, 0.0, 100.0)
		fill_col = p_col
		custom_minimum_size = Vector2(w, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := size.y * 0.5
		VectorArt.draw_round_box(self, Rect2(Vector2.ZERO, size), r, Color("#E8E1D5"))
		var fw := maxf(size.y, size.x * (value / 100.0))
		if value > 0.5:
			VectorArt.draw_round_box(self, Rect2(0, 0, minf(size.x, fw), size.y), r, fill_col)

class StatPips extends Control:
	var filled: int = 1
	var total: int = 5
	var pip_col: Color = Color("#6F8F7D")

	func _init(p_filled: int = 1, p_total: int = 5, p_col: Color = Color("#6F8F7D"), h: float = 12.0) -> void:
		filled = p_filled
		total = p_total
		pip_col = p_col
		custom_minimum_size = Vector2(float(total) * (h + 4.0), h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var step := size.y + 4.0
		for i in range(total):
			var col := pip_col if i < filled else Color("#E4DDD2")
			draw_circle(Vector2(size.y * 0.5 + float(i) * step, size.y * 0.5), size.y * 0.42, col)
