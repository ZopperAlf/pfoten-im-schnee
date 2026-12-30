extends Node3D
## Low-Poly-3D-Ansicht für "Pfoten im Schnee" (unterstützt "3d_chase" & "3d_diorama").

const Models3D := preload("res://scripts/models_3d.gd")

const ROAD_W := 6.8
const STRIP_COUNT := 28
const STRIP_LEN := 3.4

var _stage: Dictionary = {}
var _cam: Camera3D
var _env: WorldEnvironment
var _team_root: Node3D
var _sled_node: Node3D
var _dog_nodes: Array[Node3D] = []
var _rope_nodes: Array[MeshInstance3D] = []
var _aura_node: MeshInstance3D
var _lantern_light: OmniLight3D

var _road_strips: Array[Node3D] = []
var _road_mats: Array[StandardMaterial3D] = []
var _road_mat_snow: StandardMaterial3D
var _road_mat_ice: StandardMaterial3D

var _trees: Array = []    # {node, side, dist_off, z}
var _bushes: Array = []   # {node, side, dist_off, z}
var _posts: Array = []    # {node, side, z}
var _ice_pool: Array[Node3D] = []
var _flakes: Array = []   # {node, x, y, z, spd}
var _finish_arch: Node3D
var _aurora_meshes: Array[MeshInstance3D] = []

var _last_scroll: float = 0.0
var _initialized: bool = false

func setup(stage_data: Dictionary, team_dogs: Array) -> void:
	_stage = stage_data
	if _initialized:
		for c in get_children():
			c.queue_free()
	_initialized = true
	_dog_nodes.clear()
	_rope_nodes.clear()
	_road_strips.clear()
	_road_mats.clear()
	_trees.clear()
	_bushes.clear()
	_posts.clear()
	_ice_pool.clear()
	_flakes.clear()
	_aurora_meshes.clear()

	_setup_environment()
	_setup_ground_and_road()
	_setup_scenery()
	_setup_team(team_dogs)
	_setup_camera()

func _setup_environment() -> void:
	var is_night: bool = bool(_stage.get("night", false))
	var has_aurora: bool = bool(_stage.get("aurora", false))
	var bg_col: Color = _stage["bg_snow"]
	var sky_col: Color = Color("#1F283B") if is_night else (Color("#8B8FA8") if has_aurora else (Color("#BFD8DC") if str(_stage["id"]) == "eissee" else Color("#C8DCD7")))

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DCE4F0") if is_night else Color("#FFFDF8")
	env.ambient_light_energy = 0.58 if is_night else 0.92
	env.fog_enabled = true
	env.fog_light_color = sky_col
	env.fog_density = 0.014 if is_night else 0.011

	_env = WorldEnvironment.new()
	_env.environment = env
	add_child(_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sun.light_color = Color("#C9D4F0") if is_night else Color("#FFF6E3")
	sun.light_energy = 0.55 if is_night else 1.05
	sun.shadow_enabled = false
	add_child(sun)

	# Flacher weiter Schneeboden unter der Bahn
	var ground_m := PlaneMesh.new()
	ground_m.size = Vector2(180.0, 180.0)
	var ground := MeshInstance3D.new()
	ground.mesh = ground_m
	ground.material_override = Models3D.make_mat(bg_col.darkened(0.04))
	ground.position = Vector3(0.0, -0.08, -42.0)
	add_child(ground)

	# Ferne Low-Poly-Berge am Horizont
	var mtn_col: Color = Color("#313B4F") if is_night else Color("#7A938A").lerp(bg_col, 0.35)
	var mtn_data := [
		[-38.0, -82.0, 18.0, 24.0],
		[-18.0, -88.0, 22.0, 30.0],
		[4.0, -90.0, 20.0, 27.0],
		[24.0, -86.0, 24.0, 32.0],
		[42.0, -80.0, 17.0, 22.0],
	]
	for md in mtn_data:
		var m := Models3D.build_mountain_3d(float(md[2]), float(md[3]), mtn_col)
		m.position = Vector3(float(md[0]), -0.2, float(md[1]))
		add_child(m)

	# Leuchtende Nordlicht-Bänder am Himmel (Etappe 3 & 4)
	if has_aurora:
		var a_cols := [Color("#74BCA2", 0.38), Color("#C97A8F", 0.30)]
		for i in range(2):
			var am := BoxMesh.new()
			am.size = Vector3(72.0, 4.2, 0.2)
			var ami := MeshInstance3D.new()
			ami.mesh = am
			ami.material_override = Models3D.make_mat(a_cols[i], 0.9, a_cols[i], 1.4, a_cols[i].a)
			ami.position = Vector3(0.0, 15.0 + float(i) * 4.5, -62.0 - float(i) * 4.0)
			add_child(ami)
			_aurora_meshes.append(ami)

func _setup_ground_and_road() -> void:
	_road_mat_snow = Models3D.make_mat(_stage["bg_track"])
	_road_mat_ice = Models3D.make_mat(Color("#B8DCE2"), 0.22, Color("#6FA3AE"), 0.14)
	var edge_mat := Models3D.make_mat(_stage["bg_edge"])
	var rut_mat := Models3D.make_mat(_stage["bg_edge"].darkened(0.06))

	var plane_m := BoxMesh.new()
	plane_m.size = Vector3(ROAD_W, 0.08, STRIP_LEN + 0.35)
	var bank_m := BoxMesh.new()
	bank_m.size = Vector3(0.85, 0.22, STRIP_LEN + 0.35)
	var rut_m := BoxMesh.new()
	rut_m.size = Vector3(0.16, 0.10, STRIP_LEN * 0.55)

	for i in range(STRIP_COUNT):
		var st_root := Node3D.new()
		var road_mi := MeshInstance3D.new()
		road_mi.mesh = plane_m
		road_mi.material_override = _road_mat_snow
		st_root.add_child(road_mi)
		_road_mats.append(_road_mat_snow)

		for side in [-1.0, 1.0]:
			var b := MeshInstance3D.new()
			b.mesh = bank_m
			b.material_override = edge_mat
			b.position = Vector3(side * (ROAD_W * 0.5 + 0.38), 0.04, 0.0)
			st_root.add_child(b)

		var rut_l := MeshInstance3D.new()
		rut_l.mesh = rut_m
		rut_l.material_override = rut_mat
		rut_l.position = Vector3(-0.65, 0.02, 0.0)
		st_root.add_child(rut_l)
		var rut_r := MeshInstance3D.new()
		rut_r.mesh = rut_m
		rut_r.material_override = rut_mat
		rut_r.position = Vector3(0.65, 0.02, 0.0)
		st_root.add_child(rut_r)

		st_root.set_meta("road_mi", road_mi)
		add_child(st_root)
		_road_strips.append(st_root)

	_finish_arch = Models3D.build_finish_arch_3d(ROAD_W)
	_finish_arch.visible = false
	add_child(_finish_arch)

func _setup_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var tc: Color = _stage["tree_color"]
	var td: Color = _stage["tree_dark"]

	for i in range(26):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var tn := Models3D.build_pine_3d(tc, td)
		var sc: float = rng.randf_range(0.82, 1.38)
		tn.scale = Vector3(sc, sc, sc)
		var off: float = rng.randf_range(ROAD_W * 0.5 + 2.2, ROAD_W * 0.5 + 10.5)
		var z: float = -76.0 + float(i) * 3.4
		add_child(tn)
		_trees.append({"node": tn, "side": side, "off": off, "z": z})

	for i in range(14):
		var side_b: float = -1.0 if i % 2 == 0 else 1.0
		var bn := Models3D.build_bush_3d(tc)
		var off_b: float = rng.randf_range(ROAD_W * 0.5 + 1.0, ROAD_W * 0.5 + 2.0)
		var zb: float = -70.0 + float(i) * 6.0
		add_child(bn)
		_bushes.append({"node": bn, "side": side_b, "off": off_b, "z": zb})

	for i in range(12):
		var side_p: float = -1.0 if i % 2 == 0 else 1.0
		var pn := Models3D.build_curve_post_3d(str(_stage["id"]) == "eissee")
		pn.visible = false
		add_child(pn)
		_posts.append({"node": pn, "side": side_p, "z": -66.0 + float(i) * 6.4})

	for i in range(10):
		var ib := Models3D.build_ice_block_3d()
		ib.visible = false
		add_child(ib)
		_ice_pool.append(ib)

	# Schneeflocken
	var fl_m := SphereMesh.new()
	fl_m.radius = 0.08
	fl_m.height = 0.16
	var fl_mat := Models3D.make_mat(Color("#FFFFFF"), 0.5, Color("#FFFFFF"), 0.4, 0.85)
	var fcount: int = 36 if float(_stage.get("wind_strength", 0.0)) > 0.4 else 22
	for i in range(fcount):
		var fm := MeshInstance3D.new()
		fm.mesh = fl_m
		fm.material_override = fl_mat
		add_child(fm)
		_flakes.append({
			"node": fm,
			"x": rng.randf_range(-10.0, 10.0),
			"y": rng.randf_range(0.5, 9.0),
			"z": rng.randf_range(-34.0, 6.0),
			"spd": rng.randf_range(1.6, 3.8),
		})

func _setup_team(team_dogs: Array) -> void:
	_team_root = Node3D.new()
	add_child(_team_root)

	var is_night: bool = bool(_stage.get("night", false))
	_sled_node = Models3D.build_sled_3d(GameData.get_sled_style(), GameData.get_musher_style(), is_night)
	_team_root.add_child(_sled_node)

	if is_night:
		_lantern_light = OmniLight3D.new()
		_lantern_light.light_color = Color("#FFE2A4")
		_lantern_light.light_energy = 2.6
		_lantern_light.omni_range = 14.0
		_lantern_light.position = Vector3(0.0, 1.8, -2.2)
		_team_root.add_child(_lantern_light)

	var scarf_col: Color = GameData.get_scarf_style()["color"]
	var rope_m := BoxMesh.new()
	rope_m.size = Vector3(0.05, 0.04, 1.0)
	var rope_mat := Models3D.make_mat(Color("#7C5335"))
	for i in range(team_dogs.size()):
		var dn := Models3D.build_dog_3d(team_dogs[i], scarf_col)
		_team_root.add_child(dn)
		_dog_nodes.append(dn)

		var rp := MeshInstance3D.new()
		rp.mesh = rope_m
		rp.material_override = rope_mat
		_team_root.add_child(rp)
		_rope_nodes.append(rp)

	# Aura-Ring für aktive Fähigkeiten (Schneepflug / Brezel-Drift)
	var aura_m := TorusMesh.new()
	aura_m.inner_radius = 1.65
	aura_m.outer_radius = 1.85
	_aura_node = MeshInstance3D.new()
	_aura_node.mesh = aura_m
	_aura_node.position = Vector3(0.0, 0.25, -1.6)
	_aura_node.visible = false
	_team_root.add_child(_aura_node)

func _setup_camera() -> void:
	_cam = Camera3D.new()
	_cam.near = 0.2
	_cam.far = 140.0
	_cam.fov = 60.0
	add_child(_cam)

func _road_x_at(z: float, curve_amt: float) -> float:
	if z >= 0.0:
		return 0.0
	var d: float = -z
	return curve_amt * 0.0115 * pow(d, 1.72)

func sync_state(state: Dictionary, delta: float) -> void:
	if not _initialized:
		return
	var view_mode: String = str(state["view_mode"])
	var curve_amt: float = float(state["curve_amount"])
	var drift_off: float = float(state["drift_offset"]) # in 2D px (-95..+95)
	var scroll_y: float = float(state["scroll_y"])
	var anim_t: float = float(state["anim_time"])
	var is_ice: bool = bool(state["is_ice"])
	var is_curve: bool = bool(state["is_curve"])
	var rem_dist: float = float(state["rem_dist"])
	var dodge_blocks: Array = state["dodge_blocks"]
	var wind_str: float = float(state["wind_strength"])
	var night_lvl: int = int(state["night_sight_lvl"])
	var plow_active: bool = bool(state["plow_active"])
	var drift_active: bool = bool(state["drift_active"])
	var praise_active: bool = bool(state.get("praise_active", false))
	var warm_active: bool = bool(state.get("warm_active", false))

	var d_scroll: float = (scroll_y - _last_scroll) * 0.068
	_last_scroll = scroll_y
	if absf(d_scroll) > 15.0:
		d_scroll = 0.0

	# Kurvige 3D-Straßensegmente aktualisieren
	var z_off: float = fmod(scroll_y * 0.068, STRIP_LEN)
	for i in range(STRIP_COUNT):
		var z: float = 10.0 - float(i) * STRIP_LEN + z_off
		var cx: float = _road_x_at(z, curve_amt)
		var cx_next: float = _road_x_at(z - STRIP_LEN, curve_amt)
		var st_node: Node3D = _road_strips[i]
		st_node.position = Vector3(cx, 0.0, z)
		st_node.rotation.y = atan2(cx - cx_next, STRIP_LEN)
		var rmi: MeshInstance3D = st_node.get_meta("road_mi") as MeshInstance3D
		rmi.material_override = _road_mat_ice if is_ice else _road_mat_snow

	# Bäume, Büsche & Kurvenpfosten scrollen
	for tr in _trees:
		var z: float = float(tr["z"]) + d_scroll
		if z > 14.0:
			z -= 88.4
		tr["z"] = z
		var tn: Node3D = tr["node"] as Node3D
		tn.position = Vector3(_road_x_at(z, curve_amt) + float(tr["side"]) * float(tr["off"]), 0.0, z)

	for b in _bushes:
		var zb: float = float(b["z"]) + d_scroll
		if zb > 14.0:
			zb -= 84.0
		b["z"] = zb
		var bn: Node3D = b["node"] as Node3D
		bn.position = Vector3(_road_x_at(zb, curve_amt) + float(b["side"]) * float(b["off"]), 0.0, zb)

	for p in _posts:
		var zp: float = float(p["z"]) + d_scroll
		if zp > 14.0:
			zp -= 76.8
		p["z"] = zp
		var pn: Node3D = p["node"] as Node3D
		pn.visible = is_curve
		if is_curve:
			pn.position = Vector3(_road_x_at(zp, curve_amt) + float(p["side"]) * (ROAD_W * 0.5 + 0.5), 0.0, zp)

	# Eisschollen-Slalom Blöcke
	for i in range(_ice_pool.size()):
		var ib: Node3D = _ice_pool[i]
		if i < dodge_blocks.size():
			var blk: Dictionary = dodge_blocks[i]
			var by: float = float(blk["y"])
			var bz: float = (by - 598.0) * 0.052 # 598px = SLED_Y -> z=0
			var bx: float = _road_x_at(bz, curve_amt) + (float(int(blk["lane"])) - 1.0) * 2.15
			ib.visible = true
			ib.position = Vector3(bx, 0.0, bz)
		else:
			ib.visible = false

	# Ziel-Bogen
	if rem_dist < 1100.0 and rem_dist > -140.0:
		var fz: float = -rem_dist * 0.055
		_finish_arch.visible = true
		_finish_arch.position = Vector3(_road_x_at(fz, curve_amt), 0.0, fz)
	else:
		_finish_arch.visible = false

	# Nordlicht-Wellen leicht bewegen
	for i in range(_aurora_meshes.size()):
		_aurora_meshes[i].position.x = sin(anim_t * 0.45 + float(i) * 1.4) * 6.0

	# Schneeflocken
	for fl in _flakes:
		var fx: float = float(fl["x"]) + (0.6 + wind_str * 4.5) * delta
		var fy: float = float(fl["y"]) - float(fl["spd"]) * delta
		var fz: float = float(fl["z"]) + d_scroll * 0.6
		if fy < 0.2:
			fy = 9.0
		if fx > 12.0:
			fx = -12.0
		if fz > 10.0:
			fz = -34.0
		fl["x"] = fx
		fl["y"] = fy
		fl["z"] = fz
		(fl["node"] as Node3D).position = Vector3(fx, fy, fz)

	# Team & Hunde animieren
	var sled_x: float = drift_off * 0.029
	_team_root.position = Vector3(sled_x, 0.0, 0.0)
	_team_root.rotation.z = clampf(-curve_amt * 0.10 + drift_off * 0.0012, -0.18, 0.18)
	_team_root.rotation.y = clampf(-curve_amt * 0.18, -0.26, 0.26)

	if _sled_node.has_meta("scarf_tail"):
		var sc_tail: MeshInstance3D = _sled_node.get_meta("scarf_tail") as MeshInstance3D
		sc_tail.rotation_degrees.y = 12.0 + sin(anim_t * 10.0) * 18.0

	var n: int = _dog_nodes.size()
	var run_ph: float = scroll_y * 0.095
	var spread_x: float = 0.68 if warm_active else 1.0
	var huddle_z: float = 0.28 if warm_active else 0.0
	var offsets: Array[Vector3] = []
	if n == 1:
		offsets.append(Vector3(0.0, 0.0, -2.5 + huddle_z))
	elif n == 2:
		offsets.append(Vector3(-0.72 * spread_x, 0.0, -2.45 + huddle_z))
		offsets.append(Vector3(0.72 * spread_x, 0.0, -2.45 + huddle_z))
	elif n == 3:
		offsets.append(Vector3(0.0, 0.0, -3.95 + huddle_z))
		offsets.append(Vector3(-0.78 * spread_x, 0.0, -2.25 + huddle_z))
		offsets.append(Vector3(0.78 * spread_x, 0.0, -2.25 + huddle_z))
	else:
		offsets.append(Vector3(-0.72 * spread_x, 0.0, -3.95 + huddle_z))
		offsets.append(Vector3(0.72 * spread_x, 0.0, -3.95 + huddle_z))
		offsets.append(Vector3(-0.78 * spread_x, 0.0, -2.25 + huddle_z))
		offsets.append(Vector3(0.78 * spread_x, 0.0, -2.25 + huddle_z))

	for i in range(n):
		var dn: Node3D = _dog_nodes[i]
		var bounce_h: float = 0.22 if praise_active else 0.12
		var target_pos: Vector3 = offsets[i] + Vector3(_road_x_at(offsets[i].z, curve_amt) * 0.35, absf(sin(run_ph + float(i) * 1.3)) * bounce_h, 0.0)
		dn.position = target_pos
		var legs: Array = dn.get_meta("legs") if dn.has_meta("legs") else []
		for li in range(legs.size()):
			var sign_l: float = 1.0 if (li == 0 or li == 3) else -1.0
			(legs[li] as Node3D).rotation_degrees.x = sin(run_ph + float(i) * 1.2) * 34.0 * sign_l
		if dn.has_meta("tail"):
			var tail: Node3D = dn.get_meta("tail") as Node3D
			var wag_spd: float = 2.0 if praise_active else 1.3
			var wag_amp: float = 38.0 if praise_active else 28.0
			tail.rotation_degrees.y = sin(run_ph * wag_spd + float(i)) * wag_amp
		if dn.has_meta("scarf_end"):
			var se: MeshInstance3D = dn.get_meta("scarf_end") as MeshInstance3D
			se.rotation_degrees.y = 22.0 + sin(anim_t * 11.0 + float(i)) * 18.0

		# Leine verbinden
		var anchor := Vector3(0.0, 0.42, -1.10)
		var dog_h := target_pos + Vector3(0.0, 0.46, 0.15)
		var mid := (anchor + dog_h) * 0.5
		var dist_r := anchor.distance_to(dog_h)
		var rp: MeshInstance3D = _rope_nodes[i]
		rp.position = mid
		rp.scale = Vector3(1.0, 1.0, maxf(0.2, dist_r))
		rp.look_at(_team_root.to_global(dog_h), Vector3.UP)

	# Nacht-Laternen-Reichweite wächst mit Nacht-Blick!
	if _lantern_light:
		_lantern_light.omni_range = 24.0 if night_lvl >= 2 else (19.0 if night_lvl >= 1 else 12.5)
		_lantern_light.light_energy = 3.4 if night_lvl >= 2 else (2.9 if night_lvl >= 1 else 2.2)

	# Aura für aktive Hunde-Fähigkeit oder Wärmen / Loben
	if plow_active or drift_active or warm_active or praise_active:
		_aura_node.visible = true
		var aura_col: Color = Color("#D9A441") if (drift_active or warm_active) else (Color("#D98695") if praise_active else Color("#6F8F7D"))
		var aura_energy: float = 1.2 if (plow_active or drift_active) else 0.75
		_aura_node.material_override = Models3D.make_mat(aura_col, 0.4, aura_col, aura_energy, 0.68)
		_aura_node.scale = Vector3.ONE * ((0.88 if warm_active else 1.0) + sin(anim_t * 8.0) * 0.05)
	else:
		_aura_node.visible = false

	# Kamera weich zwischen Chase-Cam & Diorama-3D wechseln
	var target_cam_pos: Vector3
	var target_look: Vector3
	var target_fov: float
	if view_mode == "3d_diorama":
		target_cam_pos = Vector3(sled_x * 0.35, 13.8, 8.6)
		target_look = Vector3(sled_x * 0.25 + curve_amt * 1.4, 0.2, -5.0)
		target_fov = 48.0
	else:
		target_cam_pos = Vector3(sled_x * 0.68 - curve_amt * 0.85, 3.85, 6.2)
		target_look = Vector3(sled_x * 0.50 + curve_amt * 3.8, 1.15, -13.5)
		target_fov = 62.0

	_cam.position = _cam.position.lerp(target_cam_pos, clampf(delta * 6.0, 0.0, 1.0))
	_cam.fov = lerpf(_cam.fov, target_fov, clampf(delta * 6.0, 0.0, 1.0))
	_cam.look_at(target_look, Vector3.UP)
