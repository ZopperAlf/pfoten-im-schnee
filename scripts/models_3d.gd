extends RefCounted
## Prozedurale Low-Poly-3D-Modelle im Warm-Nordischen Stil (web- & handytauglich).

static func make_mat(col: Color, roughness: float = 0.86, emission_col: Color = Color(0, 0, 0), emission_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = roughness
	m.metallic = 0.0
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_energy > 0.01:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

static func _find_child_ci(root: Node, target: String) -> Node3D:
	if root == null:
		return null
	if root is Node3D and str(root.name).to_lower().begins_with(target.to_lower()):
		return root as Node3D
	for c in root.get_children():
		var found: Node3D = _find_child_ci(c, target)
		if found:
			return found
	return null

static func _recolor_mesh_node(root: Node, node_name: String, col: Color, roughness: float = 0.80) -> void:
	var n: Node3D = _find_child_ci(root, node_name)
	if n and n is MeshInstance3D:
		(n as MeshInstance3D).material_override = make_mat(col, roughness)

static func _try_load_glb_dog(dog: Dictionary, scarf_col: Color) -> Node3D:
	var path: String = "res://assets/models/%s.glb" % str(dog.get("id", ""))
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if not packed:
		return null
	var inst := packed.instantiate() as Node3D
	if not inst:
		return null
	_recolor_mesh_node(inst, "Scarf", scarf_col, 0.78)
	var legs: Array[Node3D] = []
	for lname in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		var ln: Node3D = _find_child_ci(inst, lname)
		if ln:
			legs.append(ln)
	inst.set_meta("legs", legs)
	var tail_n: Node3D = _find_child_ci(inst, "Tail")
	if tail_n:
		inst.set_meta("tail", tail_n)
	return inst

static func _try_load_glb_sled(sled_style: Dictionary, musher_style: Dictionary) -> Node3D:
	var path: String = "res://assets/models/sled.glb"
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if not packed:
		return null
	var inst := packed.instantiate() as Node3D
	if not inst:
		return null
	_recolor_mesh_node(inst, "SledMain", sled_style["main"], 0.72)
	_recolor_mesh_node(inst, "SledTrim", sled_style["trim"], 0.55)
	_recolor_mesh_node(inst, "SledRunner", sled_style["runner"], 0.65)
	_recolor_mesh_node(inst, "MusherCoat", musher_style["coat"], 0.82)
	_recolor_mesh_node(inst, "MusherHat", musher_style["hat"], 0.90)
	_recolor_mesh_node(inst, "MusherScarf", musher_style["scarf"], 0.84)
	return inst

static func build_dog_3d(dog: Dictionary, scarf_col: Color) -> Node3D:
	var glb_dog: Node3D = _try_load_glb_dog(dog, scarf_col)
	if glb_dog:
		return glb_dog
	var root := Node3D.new()
	var fur_main: Color = dog["fur_main"]
	var fur_sec: Color = dog["fur_secondary"]
	var ear_col: Color = dog["ear_color"]
	var bl: float = float(dog.get("body_length", 1.0))
	var bw: float = float(dog.get("body_width", 1.0))
	var ears_type: String = str(dog.get("ears", "pointy"))
	var tail_type: String = str(dog.get("tail", "curled"))
	var is_dachshund: bool = (bl > 1.25)

	var mat_main := make_mat(fur_main)
	var mat_sec := make_mat(fur_sec)
	var mat_ear := make_mat(ear_col)
	var mat_scarf := make_mat(scarf_col, 0.78)
	var mat_dark := make_mat(Color("#2D2A26"), 0.35)

	var leg_h: float = 0.24 if is_dachshund else 0.42
	var body_y: float = leg_h + 0.22 * bw
	var body_len: float = 0.92 * bl
	var body_r: float = 0.25 * bw

	# Körper (zeigt nach -Z)
	var body_m := CapsuleMesh.new()
	body_m.radius = body_r
	body_m.height = body_len
	_add_mesh(root, body_m, mat_main, Vector3(0.0, body_y, 0.0), Vector3(90.0, 0.0, 0.0))

	# Heller Brust-/Bauchbereich
	var chest_m := SphereMesh.new()
	chest_m.radius = body_r * 0.92
	chest_m.height = body_r * 1.65
	_add_mesh(root, chest_m, mat_sec, Vector3(0.0, body_y - 0.03, -body_len * 0.26))

	# 4 animierbare Beine
	var leg_m := CapsuleMesh.new()
	leg_m.radius = 0.075 * (0.9 if is_dachshund else 1.0)
	leg_m.height = leg_h + 0.14
	var legs: Array[Node3D] = []
	var leg_offsets: Array[Vector3] = [
		Vector3(-body_r * 0.62, body_y - 0.10, -body_len * 0.28),
		Vector3(body_r * 0.62, body_y - 0.10, -body_len * 0.28),
		Vector3(-body_r * 0.62, body_y - 0.10, body_len * 0.28),
		Vector3(body_r * 0.62, body_y - 0.10, body_len * 0.28),
	]
	for lo in leg_offsets:
		var pivot := Node3D.new()
		pivot.position = lo
		root.add_child(pivot)
		_add_mesh(pivot, leg_m, mat_sec, Vector3(0.0, -leg_h * 0.42, 0.0))
		legs.append(pivot)

	# Gestricktes Halstuch / Geschirr + flatterndes Ende
	var collar_m := TorusMesh.new()
	collar_m.inner_radius = body_r * 0.62
	collar_m.outer_radius = body_r * 1.08
	_add_mesh(root, collar_m, mat_scarf, Vector3(0.0, body_y + 0.12, -body_len * 0.34), Vector3(68.0, 0.0, 0.0))
	var scarf_end_m := BoxMesh.new()
	scarf_end_m.size = Vector3(0.14, 0.05, 0.36)
	var scarf_end := _add_mesh(root, scarf_end_m, mat_scarf, Vector3(0.16, body_y + 0.16, -body_len * 0.16), Vector3(-12.0, 22.0, 0.0))

	# Kopf
	var head := Node3D.new()
	head.position = Vector3(0.0, body_y + 0.24, -body_len * 0.46)
	root.add_child(head)
	var hr: float = 0.27 if not is_dachshund else 0.23
	var head_m := SphereMesh.new()
	head_m.radius = hr
	head_m.height = hr * 1.92
	_add_mesh(head, head_m, mat_main)

	# Schnauze & Nase
	var snout_m := CapsuleMesh.new()
	snout_m.radius = hr * 0.46
	snout_m.height = hr * (1.28 if is_dachshund else 0.92)
	_add_mesh(head, snout_m, mat_sec, Vector3(0.0, -hr * 0.18, -hr * 0.78), Vector3(90.0, 0.0, 0.0))
	var nose_m := SphereMesh.new()
	nose_m.radius = hr * 0.20
	nose_m.height = hr * 0.32
	_add_mesh(head, nose_m, mat_dark, Vector3(0.0, -hr * 0.05, -hr * (1.32 if is_dachshund else 1.15)))

	# Augen
	var eye_m := SphereMesh.new()
	eye_m.radius = hr * 0.14
	eye_m.height = hr * 0.28
	_add_mesh(head, eye_m, mat_dark, Vector3(-hr * 0.44, hr * 0.20, -hr * 0.76))
	_add_mesh(head, eye_m, mat_dark, Vector3(hr * 0.44, hr * 0.20, -hr * 0.76))

	# Ohren je nach Rasse
	match ears_type:
		"long_floppy":
			var em := CapsuleMesh.new()
			em.radius = hr * 0.30
			em.height = hr * 1.35
			_add_mesh(head, em, mat_ear, Vector3(-hr * 0.88, -hr * 0.12, 0.04), Vector3(12.0, 0.0, -24.0))
			_add_mesh(head, em, mat_ear, Vector3(hr * 0.88, -hr * 0.12, 0.04), Vector3(12.0, 0.0, 24.0))
		"floppy":
			var em := CapsuleMesh.new()
			em.radius = hr * 0.28
			em.height = hr * 0.92
			_add_mesh(head, em, mat_ear, Vector3(-hr * 0.88, 0.02, 0.04), Vector3(10.0, 0.0, -32.0))
			_add_mesh(head, em, mat_ear, Vector3(hr * 0.88, 0.02, 0.04), Vector3(10.0, 0.0, 32.0))
		"fluffy":
			var em := SphereMesh.new()
			em.radius = hr * 0.34
			em.height = hr * 0.80
			_add_mesh(head, em, mat_ear, Vector3(-hr * 0.64, hr * 0.72, 0.02))
			_add_mesh(head, em, mat_ear, Vector3(hr * 0.64, hr * 0.72, 0.02))
		_:
			var em := CylinderMesh.new()
			em.top_radius = 0.02
			em.bottom_radius = hr * 0.32
			em.height = hr * 0.84
			em.radial_segments = 6
			_add_mesh(head, em, mat_ear, Vector3(-hr * 0.56, hr * 0.82, 0.02), Vector3(-6.0, 0.0, 16.0))
			_add_mesh(head, em, mat_ear, Vector3(hr * 0.56, hr * 0.82, 0.02), Vector3(-6.0, 0.0, -16.0))

	# Wedelnder Schwanz
	var tail_pivot := Node3D.new()
	tail_pivot.position = Vector3(0.0, body_y + 0.14, body_len * 0.42)
	root.add_child(tail_pivot)
	match tail_type:
		"plume":
			var tm := SphereMesh.new()
			tm.radius = 0.20
			tm.height = 0.44
			_add_mesh(tail_pivot, tm, mat_main, Vector3(0.0, 0.18, 0.12))
		"ring":
			var tm := TorusMesh.new()
			tm.inner_radius = 0.07
			tm.outer_radius = 0.18
			_add_mesh(tail_pivot, tm, mat_main, Vector3(0.0, 0.18, 0.08), Vector3(0.0, 90.0, 0.0))
		"thin":
			var tm := CapsuleMesh.new()
			tm.radius = 0.05
			tm.height = 0.38
			_add_mesh(tail_pivot, tm, mat_ear, Vector3(0.0, 0.12, 0.16), Vector3(-55.0, 0.0, 0.0))
		_:
			var tm := CapsuleMesh.new()
			tm.radius = 0.095
			tm.height = 0.46
			_add_mesh(tail_pivot, tm, mat_main, Vector3(0.0, 0.16, 0.16), Vector3(-42.0, 0.0, 0.0))

	root.set_meta("legs", legs)
	root.set_meta("tail", tail_pivot)
	root.set_meta("scarf_end", scarf_end)
	root.set_meta("base_body_y", 0.0)
	return root

static func build_sled_3d(sled_style: Dictionary, musher_style: Dictionary, is_night: bool) -> Node3D:
	var glb_sled: Node3D = _try_load_glb_sled(sled_style, musher_style)
	if glb_sled:
		return glb_sled
	var root := Node3D.new()
	var mat_main := make_mat(sled_style["main"])
	var mat_trim := make_mat(sled_style["trim"], 0.6)
	var mat_run := make_mat(sled_style["runner"], 0.55)
	var mat_blanket := make_mat(Color("#F7F3EA"))
	var mat_coat := make_mat(musher_style["coat"])
	var mat_hat := make_mat(musher_style["hat"])
	var mat_scarf := make_mat(musher_style["scarf"])
	var mat_skin := make_mat(Color("#F0C8AE"))

	# Zwei Kufen links & rechts
	var runner_m := BoxMesh.new()
	runner_m.size = Vector3(0.11, 0.10, 2.35)
	_add_mesh(root, runner_m, mat_run, Vector3(-0.56, 0.06, 0.0))
	_add_mesh(root, runner_m, mat_run, Vector3(0.56, 0.06, 0.0))
	# Hochgebogene Kufenspitzen vorn
	var tip_m := BoxMesh.new()
	tip_m.size = Vector3(0.11, 0.10, 0.55)
	_add_mesh(root, tip_m, mat_run, Vector3(-0.56, 0.22, -1.28), Vector3(36.0, 0.0, 0.0))
	_add_mesh(root, tip_m, mat_run, Vector3(0.56, 0.22, -1.28), Vector3(36.0, 0.0, 0.0))

	# Stützen
	var strut_m := BoxMesh.new()
	strut_m.size = Vector3(0.08, 0.36, 0.08)
	for sx in [-0.52, 0.52]:
		for sz in [-0.72, 0.18, 0.78]:
			_add_mesh(root, strut_m, mat_run, Vector3(sx, 0.24, sz))

	# Schlitten-Deck & Trim
	var deck_m := BoxMesh.new()
	deck_m.size = Vector3(1.16, 0.14, 1.85)
	_add_mesh(root, deck_m, mat_main, Vector3(0.0, 0.40, -0.05))
	var trim_m := BoxMesh.new()
	trim_m.size = Vector3(1.22, 0.09, 0.28)
	_add_mesh(root, trim_m, mat_trim, Vector3(0.0, 0.48, -0.78))
	_add_mesh(root, trim_m, mat_trim, Vector3(0.0, 0.48, 0.70))

	# Kuscheldecke / Packtasche vorn
	var bag_m := BoxMesh.new()
	bag_m.size = Vector3(0.92, 0.32, 0.88)
	_add_mesh(root, bag_m, mat_blanket, Vector3(0.0, 0.60, -0.32))
	var strap_m := BoxMesh.new()
	strap_m.size = Vector3(0.96, 0.34, 0.10)
	_add_mesh(root, strap_m, mat_trim, Vector3(0.0, 0.60, -0.32))

	# Griffbügel hinten
	var bar_v := CylinderMesh.new()
	bar_v.top_radius = 0.045
	bar_v.bottom_radius = 0.045
	bar_v.height = 0.78
	_add_mesh(root, bar_v, mat_run, Vector3(-0.52, 0.78, 0.80))
	_add_mesh(root, bar_v, mat_run, Vector3(0.52, 0.78, 0.80))
	var bar_h := CylinderMesh.new()
	bar_h.top_radius = 0.05
	bar_h.bottom_radius = 0.05
	bar_h.height = 1.12
	_add_mesh(root, bar_h, mat_run, Vector3(0.0, 1.14, 0.80), Vector3(0.0, 0.0, 90.0))

	# Musherin stehend hinten auf den Kufen
	var musher := Node3D.new()
	musher.position = Vector3(0.0, 0.18, 1.02)
	root.add_child(musher)

	var leg_m := CapsuleMesh.new()
	leg_m.radius = 0.12
	leg_m.height = 0.56
	_add_mesh(musher, leg_m, mat_run, Vector3(-0.20, 0.24, 0.0))
	_add_mesh(musher, leg_m, mat_run, Vector3(0.20, 0.24, 0.0))

	var torso_m := CapsuleMesh.new()
	torso_m.radius = 0.32
	torso_m.height = 0.88
	_add_mesh(musher, torso_m, mat_coat, Vector3(0.0, 0.86, 0.0))

	# Schal + flatternder Zipfel
	var neck_m := TorusMesh.new()
	neck_m.inner_radius = 0.16
	neck_m.outer_radius = 0.32
	_add_mesh(musher, neck_m, mat_scarf, Vector3(0.0, 1.24, 0.0), Vector3(90.0, 0.0, 0.0))
	var sc_tail_m := BoxMesh.new()
	sc_tail_m.size = Vector3(0.22, 0.06, 0.72)
	var sc_tail := _add_mesh(musher, sc_tail_m, mat_scarf, Vector3(0.18, 1.12, 0.42), Vector3(-16.0, 12.0, 0.0))

	# Kopf & Bommelmütze
	var head_m := SphereMesh.new()
	head_m.radius = 0.26
	head_m.height = 0.52
	_add_mesh(musher, head_m, mat_skin, Vector3(0.0, 1.48, 0.0))
	var hat_m := SphereMesh.new()
	hat_m.radius = 0.285
	hat_m.height = 0.40
	_add_mesh(musher, hat_m, mat_hat, Vector3(0.0, 1.58, 0.02))
	var pom_m := SphereMesh.new()
	pom_m.radius = 0.10
	pom_m.height = 0.20
	_add_mesh(musher, pom_m, mat_blanket, Vector3(0.0, 1.84, 0.06))

	# Warme Front-Laterne für das Nachtrennen
	if is_night:
		var lm := SphereMesh.new()
		lm.radius = 0.16
		lm.height = 0.32
		_add_mesh(root, lm, make_mat(Color("#FFF3C4"), 0.2, Color("#F4CE7A"), 2.4), Vector3(0.0, 0.72, -1.04))

	root.set_meta("scarf_tail", sc_tail)
	root.set_meta("musher", musher)
	return root

static func build_pine_3d(main_col: Color, dark_col: Color) -> Node3D:
	var root := Node3D.new()
	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.16
	trunk_m.bottom_radius = 0.22
	trunk_m.height = 1.0
	trunk_m.radial_segments = 6
	_add_mesh(root, trunk_m, make_mat(Color("#6E4B32")), Vector3(0.0, 0.5, 0.0))

	var mat_main := make_mat(main_col)
	var mat_dark := make_mat(dark_col)
	var mat_snow := make_mat(Color("#F7F3EA"))

	var layers := [
		[1.45, 1.6, 1.5, mat_dark],
		[1.12, 1.4, 2.3, mat_main],
		[0.78, 1.2, 3.05, mat_main],
		[0.44, 0.6, 3.65, mat_snow],
	]
	for l in layers:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = float(l[0])
		cm.height = float(l[1])
		cm.radial_segments = 7
		_add_mesh(root, cm, l[3], Vector3(0.0, float(l[2]), 0.0))
	return root

static func build_bush_3d(col: Color) -> Node3D:
	var root := Node3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.62
	sm.height = 0.92
	sm.radial_segments = 10
	sm.rings = 6
	_add_mesh(root, sm, make_mat(col), Vector3(0.0, 0.34, 0.0))
	var cap_m := SphereMesh.new()
	cap_m.radius = 0.48
	cap_m.height = 0.34
	_add_mesh(root, cap_m, make_mat(Color("#F7F3EA")), Vector3(0.0, 0.68, 0.0))
	return root

static func build_ice_block_3d() -> Node3D:
	var root := Node3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(1.55, 1.05, 1.10)
	_add_mesh(root, m, make_mat(Color("#B8DCE2"), 0.22, Color("#6FA3AE"), 0.25, 0.92), Vector3(0.0, 0.52, 0.0), Vector3(0.0, 8.0, 0.0))
	var top_m := BoxMesh.new()
	top_m.size = Vector3(1.05, 0.35, 0.72)
	_add_mesh(root, top_m, make_mat(Color("#EBF8FA"), 0.15, Color("#EBF8FA"), 0.18, 0.88), Vector3(0.12, 1.12, -0.08), Vector3(0.0, -14.0, 6.0))
	return root

static func build_curve_post_3d(is_ice: bool) -> Node3D:
	var root := Node3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.10
	pm.height = 1.65
	_add_mesh(root, pm, make_mat(Color("#7C5335")), Vector3(0.0, 0.82, 0.0))
	var flag_col: Color = Color("#D9A441") if is_ice else Color("#9E425D")
	var fm := BoxMesh.new()
	fm.size = Vector3(0.75, 0.42, 0.06)
	_add_mesh(root, fm, make_mat(flag_col, 0.6), Vector3(0.40, 1.38, 0.0))
	return root

static func build_finish_arch_3d(road_w: float) -> Node3D:
	var root := Node3D.new()
	var hw: float = road_w * 0.5 + 0.6
	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.46, 4.6, 0.46)
	var mat_wood := make_mat(Color("#8B5E3C"))
	var mat_gold := make_mat(Color("#D9A441"), 0.45, Color("#D9A441"), 0.25)
	_add_mesh(root, post_m, mat_wood, Vector3(-hw, 2.3, 0.0))
	_add_mesh(root, post_m, mat_wood, Vector3(hw, 2.3, 0.0))
	var ball_m := SphereMesh.new()
	ball_m.radius = 0.38
	ball_m.height = 0.76
	_add_mesh(root, ball_m, mat_gold, Vector3(-hw, 4.75, 0.0))
	_add_mesh(root, ball_m, mat_gold, Vector3(hw, 4.75, 0.0))
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(road_w + 1.8, 0.65, 0.35)
	_add_mesh(root, bar_m, make_mat(Color("#9E425D")), Vector3(0.0, 4.25, 0.0))
	# Ziel-Streifen am Boden
	var line_m := BoxMesh.new()
	line_m.size = Vector3(road_w, 0.08, 0.72)
	_add_mesh(root, line_m, make_mat(Color("#FFFDF8")), Vector3(0.0, 0.05, 0.0))
	return root

static func build_mountain_3d(radius: float, height: float, col: Color) -> Node3D:
	var root := Node3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius * 0.06
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 6
	_add_mesh(root, m, make_mat(col), Vector3(0.0, height * 0.5, 0.0))
	var cap := CylinderMesh.new()
	cap.top_radius = radius * 0.06
	cap.bottom_radius = radius * 0.44
	cap.height = height * 0.38
	cap.radial_segments = 6
	_add_mesh(root, cap, make_mat(Color("#F7F3EA")), Vector3(0.0, height * 0.82, 0.0))
	return root
