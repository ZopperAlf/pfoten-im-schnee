extends Control
## Animiertes 3D-Hero-Banner für den Startbildschirm (Hundehof).
## Zeigt das aktuelle Gespann mit Blender-3D-Modellen von schräg vorne im Schneetreiben.

const Models3D := preload("res://scripts/models_3d.gd")

const STRIP_LEN := 4.5
const STRIP_COUNT := 10

var _vp_container: SubViewportContainer
var _vp: SubViewport
var _root_3d: Node3D
var _cam: Camera3D
var _team_root: Node3D
var _sled_node: Node3D
var _dog_nodes: Array[Node3D] = []
var _rope_nodes: Array[MeshInstance3D] = []
var _ruts: Array[Node3D] = []
var _trees: Array = []
var _bushes: Array = []
var _flakes: Array = []
var _team_sig: String = ""
var _t: float = 0.0
var _scroll: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_viewport()
	_build_world()
	refresh_team()

	# Zarter Rahmen um das Banner (ohne Ecken-Artefakte in WebGL2)
	var border := Panel.new()
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color("#BFCEC7")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	border.add_theme_stylebox_override("panel", sb)
	add_child(border)

	# Kleines dezentes Label unten links
	var badge := Label.new()
	badge.text = "Dein Gespann"
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color("#FFFDF8"))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.18, 0.27, 0.23, 0.72)
	bsb.set_corner_radius_all(10)
	bsb.content_margin_left = 10
	bsb.content_margin_right = 10
	bsb.content_margin_top = 3
	bsb.content_margin_bottom = 3
	badge.add_theme_stylebox_override("normal", bsb)
	badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	badge.offset_left = 10
	badge.offset_top = -30
	badge.offset_right = 112
	badge.offset_bottom = -8
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)

func _build_viewport() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(512, 186)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	_root_3d = Node3D.new()
	_vp.add_child(_root_3d)

func _build_world() -> void:
	# Warmer nordischer Winter-Himmel & sanfter Nebel
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#D8E6E4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#F8F2E7")
	env.ambient_light_energy = 0.80
	env.fog_enabled = true
	env.fog_light_color = Color("#DFEBE9")
	env.fog_density = 0.018
	env.fog_sky_affect = 0.45

	var we := WorldEnvironment.new()
	we.environment = env
	_root_3d.add_child(we)

	# Weiche Nachmittagssonne (schräg von vorne links für warme Gesichter!)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFF2D8")
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-36.0, -42.0, 0.0)
	_root_3d.add_child(sun)

	# Schnee-Boden
	var ground_m := BoxMesh.new()
	ground_m.size = Vector3(84.0, 0.4, 90.0)
	var ground := MeshInstance3D.new()
	ground.mesh = ground_m
	ground.material_override = Models3D.make_mat(Color("#F4EFE6"), 0.94)
	ground.position = Vector3(0.0, -0.22, -10.0)
	_root_3d.add_child(ground)

	# Gespurte Schneebahn (Oberkante genau bei y = 0.0 für Kufen & Pfoten)
	var track_m := BoxMesh.new()
	track_m.size = Vector3(3.6, 0.06, 90.0)
	var track := MeshInstance3D.new()
	track.mesh = track_m
	track.material_override = Models3D.make_mat(Color("#E6DDD0"), 0.92)
	track.position = Vector3(0.0, -0.03, -10.0)
	_root_3d.add_child(track)

	# Laufende Kufenspuren
	var rut_m := BoxMesh.new()
	rut_m.size = Vector3(0.11, 0.02, 2.2)
	var rut_mat := Models3D.make_mat(Color("#D4C9B8"), 0.90)
	for i in range(STRIP_COUNT):
		var pair := Node3D.new()
		var rl := MeshInstance3D.new()
		rl.mesh = rut_m
		rl.material_override = rut_mat
		rl.position = Vector3(-0.56, 0.006, 0.0)
		pair.add_child(rl)
		var rr := MeshInstance3D.new()
		rr.mesh = rut_m
		rr.material_override = rut_mat
		rr.position = Vector3(0.56, 0.006, 0.0)
		pair.add_child(rr)
		_root_3d.add_child(pair)
		_ruts.append(pair)

	# Ferne Schnee-Berge im Hintergrund (nebelsanft hinter dem Gespann)
	var m_defs := [
		[-18.0, 22.0, 13.0, 15.0, Color("#BCCDC7")],
		[-4.0, 25.0, 16.0, 18.0, Color("#B1C4BE")],
		[11.0, 23.0, 14.0, 16.0, Color("#C3D3CE")],
		[24.0, 18.0, 11.0, 12.0, Color("#B7C9C3")],
	]
	for md in m_defs:
		var mn := Models3D.build_mountain_3d(float(md[2]), float(md[3]), md[4])
		mn.position = Vector3(float(md[0]), -0.2, float(md[1]))
		_root_3d.add_child(mn)

	# Tannen, Büsche, Schneesteine & Weg-Laternen (sauber gestaffelt, null Überlappung!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tc := Color("#567465")
	var td := Color("#395045")
	# Feste Z-Slots entlang der Strecke verhindern Clipping komplett
	var slot_count: int = 10
	var slot_step: float = 3.6
	var z_start: float = -18.0
	for i in range(slot_count):
		var tz: float = z_start + float(i) * slot_step
		# Rechte Waldseite (hinter dem Gespann gut sichtbar)
		var r_x: float = 4.6 + float((i * 17) % 10) * 0.42
		var r_pine := Models3D.build_pine_3d(tc, td)
		r_pine.scale = Vector3.ONE * rng.randf_range(0.82, 1.24)
		r_pine.position = Vector3(r_x, 0.0, tz)
		_root_3d.add_child(r_pine)
		_trees.append({"node": r_pine, "x": r_x, "z": tz})

		# Linke Waldseite (weit außerhalb der Kamera-Sichtlinie)
		var l_x: float = -9.6 - float((i * 13) % 8) * 0.45
		var l_pine := Models3D.build_pine_3d(tc, td)
		l_pine.scale = Vector3.ONE * rng.randf_range(0.78, 1.18)
		l_pine.position = Vector3(l_x, 0.0, tz + 1.4)
		_root_3d.add_child(l_pine)
		_trees.append({"node": l_pine, "x": l_x, "z": tz + 1.4})

	# Wechselnde kleine Weg-Objekte am rechten Bahnrand (Laternen, Schneesteine, Büsche, Wimpel)
	for i in range(8):
		var bz: float = -16.5 + float(i) * 4.5
		var prop_node: Node3D
		var px: float = 2.75
		match i % 4:
			0:
				prop_node = _build_trail_lantern()
				px = 2.55
			1:
				prop_node = Models3D.build_bush_3d(Color("#6F8F7D"))
				prop_node.scale = Vector3.ONE * rng.randf_range(0.72, 1.02)
				px = 2.95
			2:
				prop_node = _build_snow_rock()
				prop_node.scale = Vector3.ONE * rng.randf_range(0.85, 1.15)
				px = 2.85
			_:
				prop_node = Models3D.build_curve_post_3d(false)
				prop_node.rotation_degrees.y = -20.0
				px = 2.50
		prop_node.position = Vector3(px, 0.0, bz)
		_root_3d.add_child(prop_node)
		_bushes.append({"node": prop_node, "x": px, "z": bz})

	# Leise Schneeflocken
	var fl_m := SphereMesh.new()
	fl_m.radius = 0.055
	fl_m.height = 0.11
	fl_m.radial_segments = 6
	fl_m.rings = 4
	var fl_mat := Models3D.make_mat(Color("#FFFFFF"), 0.4, Color("#FFFFFF"), 0.35, 0.88)
	for i in range(28):
		var fm := MeshInstance3D.new()
		fm.mesh = fl_m
		fm.material_override = fl_mat
		_root_3d.add_child(fm)
		_flakes.append({
			"node": fm,
			"x": rng.randf_range(-7.0, 6.0),
			"y": rng.randf_range(0.3, 5.2),
			"z": rng.randf_range(-10.0, 4.0),
			"spd": rng.randf_range(0.75, 1.55),
		})

	# Team-Wurzel
	_team_root = Node3D.new()
	_root_3d.add_child(_team_root)

	# Hero-Kamera schräg von vorne links -> zeigt Hunde-Gesichter, Schals & Schlitten!
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.2
	_cam.far = 90.0
	_cam.position = Vector3(-4.1, 2.15, -7.2)
	_root_3d.add_child(_cam)
	_cam.look_at(Vector3(0.05, 0.72, -1.65), Vector3.UP)

func _build_trail_lantern() -> Node3D:
	var n := Node3D.new()
	var mat_wood := Models3D.make_mat(Color("#6E4B32"), 0.86)
	var mat_metal := Models3D.make_mat(Color("#3F3A34"), 0.55)
	var mat_glow := Models3D.make_mat(Color("#FFE49E"), 0.25, Color("#FFC966"), 1.8)

	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.085
	post.height = 1.85
	post.radial_segments = 6
	Models3D._add_mesh(n, post, mat_wood, Vector3(0.0, 0.92, 0.0))

	var arm := BoxMesh.new()
	arm.size = Vector3(0.56, 0.09, 0.09)
	Models3D._add_mesh(n, arm, mat_wood, Vector3(-0.22, 1.72, 0.0))

	var cap := CylinderMesh.new()
	cap.top_radius = 0.03
	cap.bottom_radius = 0.16
	cap.height = 0.11
	cap.radial_segments = 6
	Models3D._add_mesh(n, cap, mat_metal, Vector3(-0.44, 1.56, 0.0))

	var glass := BoxMesh.new()
	glass.size = Vector3(0.18, 0.24, 0.18)
	Models3D._add_mesh(n, glass, mat_glow, Vector3(-0.44, 1.40, 0.0))

	var base := BoxMesh.new()
	base.size = Vector3(0.22, 0.06, 0.22)
	Models3D._add_mesh(n, base, mat_metal, Vector3(-0.44, 1.25, 0.0))
	return n

func _build_snow_rock() -> Node3D:
	var n := Node3D.new()
	var rock_m := SphereMesh.new()
	rock_m.radius = 0.46
	rock_m.height = 0.62
	rock_m.radial_segments = 7
	rock_m.rings = 4
	Models3D._add_mesh(n, rock_m, Models3D.make_mat(Color("#7E8684"), 0.92), Vector3(0.0, 0.22, 0.0), Vector3(0.0, 24.0, 0.0), Vector3(1.25, 0.85, 1.0))

	var cap_m := SphereMesh.new()
	cap_m.radius = 0.39
	cap_m.height = 0.26
	cap_m.radial_segments = 7
	cap_m.rings = 3
	Models3D._add_mesh(n, cap_m, Models3D.make_mat(Color("#F7F3EA"), 0.94), Vector3(0.02, 0.42, -0.02), Vector3.ZERO, Vector3(1.18, 0.82, 0.95))
	return n

func refresh_team() -> void:
	if not _team_root:
		return
	var sig: String = "%s|%s|%s|%s" % [
		",".join(GameData.active_team),
		GameData.selected_sled,
		GameData.selected_scarf,
		GameData.selected_musher,
	]
	if sig == _team_sig:
		return
	_team_sig = sig

	for ch in _team_root.get_children():
		ch.queue_free()
	_dog_nodes.clear()
	_rope_nodes.clear()

	_sled_node = Models3D.build_sled_3d(GameData.get_sled_style(), GameData.get_musher_style(), false)
	_team_root.add_child(_sled_node)

	var scarf_col: Color = GameData.get_scarf_style()["color"]
	var rope_m := BoxMesh.new()
	rope_m.size = Vector3(0.045, 0.035, 1.0)
	var rope_mat := Models3D.make_mat(Color("#7C5335"))
	for id in GameData.active_team:
		var dog: Dictionary = GameData.get_dog(str(id))
		var dn := Models3D.build_dog_3d(dog, scarf_col)
		_team_root.add_child(dn)
		_dog_nodes.append(dn)

		var rp := MeshInstance3D.new()
		rp.mesh = rope_m
		rp.material_override = rope_mat
		_team_root.add_child(rp)
		_rope_nodes.append(rp)

func _process(delta: float) -> void:
	if not _root_3d or not _cam:
		return
	_t += delta
	_scroll += delta * 2.4

	# Kufenspuren & Landschaft sanft vorbeirollen lassen
	var z_off: float = fmod(_scroll, STRIP_LEN)
	for i in range(STRIP_COUNT):
		var z: float = -18.0 + float(i) * STRIP_LEN + z_off
		_ruts[i].position = Vector3(0.0, 0.0, z)

	for tr in _trees:
		var z: float = float(tr["z"]) + delta * 2.4
		if z > 18.0:
			z -= 36.0
		tr["z"] = z
		(tr["node"] as Node3D).position = Vector3(float(tr["x"]), 0.0, z)

	for b in _bushes:
		var z: float = float(b["z"]) + delta * 2.4
		if z > 19.5:
			z -= 36.0
		b["z"] = z
		(b["node"] as Node3D).position = Vector3(float(b["x"]), 0.0, z)

	for fl in _flakes:
		var fy: float = float(fl["y"]) - float(fl["spd"]) * delta
		var fx: float = float(fl["x"]) + sin(_t * 0.9 + float(fl["z"])) * 0.25 * delta
		if fy < 0.05:
			fy = 5.0
		fl["y"] = fy
		fl["x"] = fx
		(fl["node"] as Node3D).position = Vector3(fx, fy, float(fl["z"]))

	# Gespann freundlich traben lassen
	var n: int = _dog_nodes.size()
	var run_ph: float = _t * 6.8
	var offsets: Array[Vector3] = []
	if n == 1:
		offsets.append(Vector3(0.0, 0.0, -2.5))
	elif n == 2:
		offsets.append(Vector3(-0.68, 0.0, -2.45))
		offsets.append(Vector3(0.68, 0.0, -2.45))
	elif n == 3:
		offsets.append(Vector3(0.0, 0.0, -3.95))
		offsets.append(Vector3(-0.74, 0.0, -2.25))
		offsets.append(Vector3(0.74, 0.0, -2.25))
	else:
		offsets.append(Vector3(-0.68, 0.0, -3.95))
		offsets.append(Vector3(0.68, 0.0, -3.95))
		offsets.append(Vector3(-0.74, 0.0, -2.25))
		offsets.append(Vector3(0.74, 0.0, -2.25))

	if _sled_node and _sled_node.has_meta("scarf_tail"):
		var st: MeshInstance3D = _sled_node.get_meta("scarf_tail") as MeshInstance3D
		st.rotation_degrees.y = 12.0 + sin(_t * 7.5) * 16.0

	for i in range(n):
		var dn: Node3D = _dog_nodes[i]
		var target_pos: Vector3 = offsets[i] + Vector3(0.0, absf(sin(run_ph + float(i) * 1.3)) * 0.11, 0.0)
		dn.position = target_pos
		var legs: Array = dn.get_meta("legs") if dn.has_meta("legs") else []
		for li in range(legs.size()):
			var sign_l: float = 1.0 if (li == 0 or li == 3) else -1.0
			(legs[li] as Node3D).rotation_degrees.x = sin(run_ph + float(i) * 1.2) * 28.0 * sign_l
		if dn.has_meta("tail"):
			var tail: Node3D = dn.get_meta("tail") as Node3D
			tail.rotation_degrees.y = sin(run_ph * 1.4 + float(i)) * 30.0
		if dn.has_meta("scarf_end"):
			var se: MeshInstance3D = dn.get_meta("scarf_end") as MeshInstance3D
			se.rotation_degrees.y = 22.0 + sin(_t * 8.5 + float(i)) * 16.0

		var anchor := Vector3(0.0, 0.42, -1.10)
		var dog_h := target_pos + Vector3(0.0, 0.46, 0.15)
		var mid := (anchor + dog_h) * 0.5
		var dist_r: float = anchor.distance_to(dog_h)
		var rp: MeshInstance3D = _rope_nodes[i]
		rp.position = mid
		rp.scale = Vector3(1.0, 1.0, maxf(0.2, dist_r))
		rp.look_at(_team_root.to_global(dog_h), Vector3.UP)

	# Sanft atmende Hero-Kamera
	_cam.position = Vector3(-4.1 + sin(_t * 0.40) * 0.72, 2.15 + sin(_t * 0.62) * 0.12, -7.2 + cos(_t * 0.35) * 0.35)
	_cam.look_at(Vector3(0.05, 0.72, -1.65), Vector3.UP)
