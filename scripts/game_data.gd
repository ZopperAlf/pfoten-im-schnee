extends Node
## Autoload: Zentrale Management-Spieldaten, Pflege, Fertigkeiten, Etappen & Save/Load.

const SAVE_PATH := "user://pfoten_save_v2.json"

# Warm-Nordische Farbpalette
const COL_SNOW := Color("#F7F3EA")
const COL_SNOW_SHADOW := Color("#E6DED1")
const COL_SNOW_DEEP := Color("#D8CFC0")
const COL_SAGE := Color("#6F8F7D")
const COL_SAGE_LIGHT := Color("#9AB3A4")
const COL_PINE := Color("#2F453B")
const COL_PINE_DARK := Color("#22322B")
const COL_BERRY := Color("#9E425D")
const COL_BERRY_LIGHT := Color("#C97A8F")
const COL_BERRY_SOFT := Color("#ECD6DC")
const COL_GOLD := Color("#D9A441")
const COL_GOLD_LIGHT := Color("#F0D18A")
const COL_WOOD := Color("#8B5E3C")
const COL_WOOD_DARK := Color("#5E3D26")
const COL_INK := Color("#2D2A26")
const COL_INK_SOFT := Color("#5C564E")
const COL_ICE := Color("#B8DCE2")
const COL_ICE_SHINE := Color("#E7F6F8")
const COL_CARD := Color("#FFFDF8")
const COL_ERROR := Color("#B85050")
const COL_SKY_NIGHT := Color("#394358")

const SLOT_COSTS := {
	3: 130,
	4: 260,
}

# Freischaltbare Team-Fertigkeiten (ermöglichen schwerere Etappen & Abkürzungen!)
const TEAM_SKILLS := [
	{
		"id": "ice_grip",
		"name": "Eis-Halt",
		"subtitle": "Spikes & Eis-Geschirr",
		"desc": "Kein starkes Rutschen mehr auf Glatteis und sichere Eis-Abkürzungen.",
		"cost": 75,
		"color": Color("#6FA3AE"),
		"max_level": 2,
		"level_costs": [75, 130],
	},
	{
		"id": "cold_shield",
		"name": "Kälte-Schutz",
		"subtitle": "Thermo-Decken & Fellpflege",
		"desc": "Hunde frieren auf Pass-Strecken deutlich weniger & verlieren langsamer Wärme.",
		"cost": 110,
		"color": Color("#9E425D"),
		"max_level": 2,
		"level_costs": [110, 175],
	},
	{
		"id": "storm_focus",
		"name": "Sturmfest",
		"subtitle": "Wind-Kompass & Tieffokus",
		"desc": "Widersteht Schneeböen auf Bergpässen & verbessert das Rhythmus-Fenster.",
		"cost": 140,
		"color": Color("#6F8F7D"),
		"max_level": 2,
		"level_costs": [140, 210],
	},
	{
		"id": "night_sight",
		"name": "Nacht-Blick",
		"subtitle": "Polar-Laterne & Spürsinn",
		"desc": "Klare Sicht im Dunkeln & frühere Kurven-Warnungen auf Nacht-Etappen.",
		"cost": 170,
		"color": Color("#D9A441"),
		"max_level": 2,
		"level_costs": [170, 240],
	},
]

# Hunde-Definitionen mit eigenen Stärken & Leithund-Bonus
const DOGS := [
	{
		"id": "mina",
		"name": "Mina",
		"breed": "Siberian Husky",
		"unlock_cost": 0,
		"skill_id": "sprint",
		"skill_name": "Sprint-Ruf",
		"skill_short": "Sprint",
		"skill_desc": "Starker Tempo-Schub für 3,0 Sek.",
		"skill_cooldown": 11.0,
		"lead_bonus": "Leithund: +8% Tempo auf Geraden",
		"base_stats": {"speed": 2, "stamina": 2, "corner": 2, "cold": 2},
		"fur_main": Color("#6E7B82"),
		"fur_secondary": Color("#F4F0E8"),
		"ear_color": Color("#4B555B"),
		"accent": Color("#88B4C4"),
		"body_length": 1.0,
		"body_width": 1.0,
		"ears": "pointy",
		"tail": "curled",
		"snack": "Lachs-Häppchen",
		"quirk": "Heult leise bei jedem Nordlicht.",
		"fact": "Läuft am liebsten vorne im Wind und gibt den Takt an.",
	},
	{
		"id": "flocke",
		"name": "Flocke",
		"breed": "Samojede",
		"unlock_cost": 0,
		"skill_id": "cheer_heal",
		"skill_name": "Wohlfühl-Bellen",
		"skill_short": "Herz+",
		"skill_desc": "Füllt Ausdauer & Wärme sofort stark auf.",
		"skill_cooldown": 12.0,
		"lead_bonus": "Leithund: -15% Ausdauerverlust",
		"base_stats": {"speed": 1, "stamina": 3, "corner": 1, "cold": 3},
		"fur_main": Color("#FAF7F1"),
		"fur_secondary": Color("#EDE5D8"),
		"ear_color": Color("#E6DCCB"),
		"accent": Color("#C97A8F"),
		"body_length": 0.96,
		"body_width": 1.16,
		"ears": "fluffy",
		"tail": "plume",
		"snack": "Käsewürfel",
		"quirk": "Lächelt selbst im tiefsten Schneegestöber.",
		"fact": "Ihr dichtes Wolkenfell hält das ganze Team warm und fröhlich.",
	},
	{
		"id": "koda",
		"name": "Koda",
		"breed": "Alaskan Malamute",
		"unlock_cost": 95,
		"skill_id": "plow",
		"skill_name": "Schneepflug",
		"skill_short": "Pflug",
		"skill_desc": "Ignoriert 4 Sek. Wind & Kälte.",
		"skill_cooldown": 13.0,
		"lead_bonus": "Leithund: +18% Kälte- & Sturmschutz",
		"base_stats": {"speed": 2, "stamina": 3, "corner": 1, "cold": 3},
		"fur_main": Color("#5E5652"),
		"fur_secondary": Color("#EDE6DB"),
		"ear_color": Color("#413B38"),
		"accent": Color("#6F8F7D"),
		"body_length": 1.08,
		"body_width": 1.24,
		"ears": "pointy",
		"tail": "curled",
		"snack": "Getrocknetes Hühnchen",
		"quirk": "Rollt sich nach dem Ziel sofort in den Schnee.",
		"fact": "Der sanfte Riese zieht schwere Schlitten mühelos durch Stürme.",
	},
	{
		"id": "yuki",
		"name": "Yuki",
		"breed": "Shiba Inu",
		"unlock_cost": 140,
		"skill_id": "rhythm_boost",
		"skill_name": "Takt-Wunder",
		"skill_short": "Takt+",
		"skill_desc": "Vergrößert das Rhythmus-Fenster & +50% Münzen (5 Sek.).",
		"skill_cooldown": 12.0,
		"lead_bonus": "Leithund: +20% Rhythmus-Schub",
		"base_stats": {"speed": 2, "stamina": 2, "corner": 3, "cold": 1},
		"fur_main": Color("#D48A4D"),
		"fur_secondary": Color("#F7EFE1"),
		"ear_color": Color("#B86E34"),
		"accent": Color("#D9A441"),
		"body_length": 0.94,
		"body_width": 0.98,
		"ears": "pointy",
		"tail": "ring",
		"snack": "Erdnuss-Keks",
		"quirk": "Macht beim Abbiegen gerne ein kleines Hopserchen.",
		"fact": "Trifft jeden Takt auf die Hundertstelsekunde genau.",
	},
	{
		"id": "nala",
		"name": "Nala",
		"breed": "Golden Retriever",
		"unlock_cost": 175,
		"skill_id": "lucky",
		"skill_name": "Glückspfote",
		"skill_short": "Glück",
		"skill_desc": "Senkt Kurven-Tempo sanft ab & verdoppelt Münzen (5 Sek.).",
		"skill_cooldown": 13.5,
		"lead_bonus": "Leithund: +25% Bindungs-XP nach dem Rennen",
		"base_stats": {"speed": 2, "stamina": 2, "corner": 2, "cold": 2},
		"fur_main": Color("#DFB468"),
		"fur_secondary": Color("#F6E3B4"),
		"ear_color": Color("#C29245"),
		"accent": Color("#9E425D"),
		"body_length": 1.04,
		"body_width": 1.06,
		"ears": "floppy",
		"tail": "feathered",
		"snack": "Apfelspalten",
		"quirk": "Bringt Stöckchen sogar mitten im Rennen zurück.",
		"fact": "Hebt die Laune der ganzen Musherin-Crew im Nu.",
	},
	{
		"id": "brezel",
		"name": "Brezel",
		"breed": "Dackel",
		"unlock_cost": 210,
		"skill_id": "curve_zip",
		"skill_name": "Kurven-Flitzer",
		"skill_short": "Drift",
		"skill_desc": "Meistert 4 Sek. jede Kurve & Glatteis ohne Bremsen!",
		"skill_cooldown": 10.5,
		"lead_bonus": "Leithund: +25% Kurven-Geschwindigkeit",
		"base_stats": {"speed": 2, "stamina": 1, "corner": 4, "cold": 1},
		"fur_main": Color("#8D5236"),
		"fur_secondary": Color("#C48A5A"),
		"ear_color": Color("#5C311E"),
		"accent": Color("#B85050"),
		"body_length": 1.42,
		"body_width": 0.84,
		"ears": "long_floppy",
		"tail": "thin",
		"snack": "Leberwurst-Drops",
		"quirk": "Glaubt fest, er wäre der größte Schlittenhund der Welt.",
		"fact": "Dank tiefem Schwerpunkt unschlagbar in scharfen Kurven.",
	},
]

# 4 Etappen mit echten Abschnitten (Gerade, Kurven, Rhythmus-Minispiel, Weggabelung, Checkpunkt, Eis, Sturm)
const STAGES := [
	{
		"id": "tannenwald",
		"index": 1,
		"name": "Tannenwald-Pfad",
		"subtitle": "Einfache Strecke zum Kennenlernen & Trainieren",
		"difficulty": "Einfach",
		"requirements": {}, # Sofort perfekt schaffbar!
		"gold_time": 37.0,
		"silver_time": 41.5,
		"bronze_time": 47.5,
		"rival_names": ["Nordwind", "Beerenglanz", "Wollpfote"],
		"rival_times": [37.0, 41.5, 47.5],
		"reward_finish": 55,
		"reward_bronze": 25,
		"reward_silver": 45,
		"reward_gold": 75,
		"record_bonus": 35,
		"bg_snow": Color("#F7F3EA"),
		"bg_track": Color("#ECE5D7"),
		"bg_edge": Color("#DDD4C4"),
		"tree_color": Color("#4C6B5C"),
		"tree_dark": Color("#30473C"),
		"accent": Color("#6F8F7D"),
		"aurora": false,
		"night": false,
		"wind_strength": 0.0,
		"cold_rate": 0.0,
		"ice_slip": 0.2,
		"segments": [
			{"type": "straight", "len": 1600.0, "label": "Start-Gerade"},
			{"type": "curve", "dir": 1, "sharp": 0.45, "severity": "mild", "len": 1400.0, "label": "Leichte Kurve rechts"},
			{"type": "rhythm", "beats": 5, "len": 1600.0, "label": "Takt-Sprint!"},
			{"type": "checkpoint", "len": 600.0, "label": "Wald-Rast"},
			{"type": "curve", "dir": -1, "sharp": 1.08, "severity": "hairpin", "len": 1550.0, "label": "Sehr scharfe Kehre!"},
			{"type": "fork", "len": 1400.0, "label": "Weggabelung", "safe_label": "Fichtenweg (sicher)", "risk_label": "Bach-Eis (schnell)", "risk_skill": "ice_grip"},
			{"type": "rhythm", "beats": 6, "len": 1700.0, "label": "Zielspurt-Takt!"},
		],
	},
	{
		"id": "eissee",
		"index": 2,
		"name": "Glitzernder Eissee",
		"subtitle": "Rutschige Eis-Kurven – Eis-Halt dringend empfohlen!",
		"difficulty": "Mittel",
		"requirements": {"ice_grip": 1},
		"gold_time": 46.5,
		"silver_time": 52.0,
		"bronze_time": 59.5,
		"rival_names": ["Eiskristall", "Beerenglanz", "Fuchsspur"],
		"rival_times": [46.5, 52.0, 59.5],
		"reward_finish": 75,
		"reward_bronze": 35,
		"reward_silver": 60,
		"reward_gold": 95,
		"record_bonus": 45,
		"bg_snow": Color("#ECF3F3"),
		"bg_track": Color("#DCE8EA"),
		"bg_edge": Color("#BFD5D8"),
		"tree_color": Color("#5B7E7A"),
		"tree_dark": Color("#385451"),
		"accent": Color("#6FA3AE"),
		"aurora": false,
		"night": false,
		"wind_strength": 0.2,
		"cold_rate": 0.5,
		"ice_slip": 1.0,
		"segments": [
			{"type": "straight", "len": 1500.0, "label": "Ufer-Start"},
			{"type": "curve", "dir": -1, "sharp": 1.12, "severity": "hairpin", "ice": true, "len": 1650.0, "label": "Sehr scharfe Eis-Kehre!"},
			{"type": "ice_dodge", "len": 1750.0, "label": "Eisschollen-Slalom!"},
			{"type": "rhythm", "beats": 6, "len": 1700.0, "label": "Gleit-Rhythmus!"},
			{"type": "fork", "len": 1500.0, "label": "Weggabelung", "safe_label": "Schilf-Rand (sicher)", "risk_label": "Spiegeleis (Turbo)", "risk_skill": "ice_grip"},
			{"type": "checkpoint", "len": 600.0, "label": "See-Pavillon"},
			{"type": "curve", "dir": 1, "sharp": 1.18, "severity": "hairpin", "ice": true, "len": 1700.0, "label": "Eis-Haarnadel rechts!"},
			{"type": "curve", "dir": -1, "sharp": 0.46, "severity": "mild", "ice": true, "len": 1350.0, "label": "Leichter Bucht-Bogen"},
			{"type": "rhythm", "beats": 6, "len": 1750.0, "label": "Eis-Finale!"},
		],
	},
	{
		"id": "polarlicht",
		"index": 3,
		"name": "Polarlicht-Pass",
		"subtitle": "Eisiger Wind & Bergkurven – Kälte-Schutz & Sturmfest!",
		"difficulty": "Schwer",
		"requirements": {"cold_shield": 1, "storm_focus": 1},
		"gold_time": 52.5,
		"silver_time": 58.5,
		"bronze_time": 67.0,
		"rival_names": ["Sternenhimmel", "Aurora", "Nordwind"],
		"rival_times": [52.5, 58.5, 67.0],
		"reward_finish": 105,
		"reward_bronze": 45,
		"reward_silver": 75,
		"reward_gold": 120,
		"record_bonus": 60,
		"bg_snow": Color("#E9E5F0"),
		"bg_track": Color("#DCD6E6"),
		"bg_edge": Color("#C5BCD3"),
		"tree_color": Color("#4B5B66"),
		"tree_dark": Color("#303C47"),
		"accent": Color("#9E425D"),
		"aurora": true,
		"night": false,
		"wind_strength": 1.0,
		"cold_rate": 1.5,
		"ice_slip": 0.75,
		"segments": [
			{"type": "straight", "len": 1450.0, "label": "Pass-Anstieg"},
			{"type": "wind_hold", "len": 1750.0, "label": "Böen-Balance!"},
			{"type": "curve", "dir": 1, "sharp": 0.50, "severity": "mild", "ice": true, "len": 1450.0, "label": "Leichte Pass-Kurve"},
			{"type": "rhythm", "beats": 6, "len": 1700.0, "label": "Bergauf-Takt!"},
			{"type": "checkpoint", "len": 600.0, "label": "Pass-Hütte"},
			{"type": "fork", "len": 1500.0, "label": "Weggabelung", "safe_label": "Fels-Schutz (sicher)", "risk_label": "Sturm-Kamm (Turbo)", "risk_skill": "storm_focus"},
			{"type": "ice_dodge", "len": 1650.0, "label": "Eisschollen-Slalom!"},
			{"type": "curve", "dir": -1, "sharp": 1.22, "severity": "hairpin", "ice": true, "len": 1750.0, "label": "Sehr scharfe Serpentine!"},
			{"type": "rhythm", "beats": 7, "len": 1850.0, "label": "Aurora-Zielspurt!"},
		],
	},
	{
		"id": "gipfel",
		"index": 4,
		"name": "Gipfel-Nachtrennen",
		"subtitle": "Die Königs-Etappe unter Sternen – Nacht-Blick & starkes Team!",
		"difficulty": "Meister",
		"requirements": {"cold_shield": 2, "night_sight": 1, "ice_grip": 1},
		"gold_time": 60.0,
		"silver_time": 67.0,
		"bronze_time": 76.5,
		"rival_names": ["Polarstern", "Aurora", "Silberpfote"],
		"rival_times": [60.0, 67.0, 76.5],
		"reward_finish": 150,
		"reward_bronze": 65,
		"reward_silver": 100,
		"reward_gold": 165,
		"record_bonus": 85,
		"bg_snow": Color("#3C4558"),
		"bg_track": Color("#546077"),
		"bg_edge": Color("#75839D"),
		"tree_color": Color("#2E3A4A"),
		"tree_dark": Color("#1E2836"),
		"accent": Color("#D9A441"),
		"aurora": true,
		"night": true,
		"wind_strength": 1.15,
		"cold_rate": 2.0,
		"ice_slip": 0.95,
		"segments": [
			{"type": "straight", "len": 1400.0, "label": "Laternen-Start"},
			{"type": "curve", "dir": -1, "sharp": 0.48, "severity": "mild", "ice": true, "len": 1450.0, "label": "Leichte Nebel-Kurve"},
			{"type": "lantern_tap", "len": 1850.0, "label": "Laternen-Leuchten!"},
			{"type": "wind_hold", "len": 1750.0, "label": "Gipfel-Sturm-Balance!"},
			{"type": "rhythm", "beats": 7, "len": 1800.0, "label": "Sternen-Rhythmus!"},
			{"type": "checkpoint", "len": 600.0, "label": "Biwak-Feuer"},
			{"type": "fork", "len": 1500.0, "label": "Weggabelung", "safe_label": "Lichter-Pfad (sicher)", "risk_label": "Gletscher-Ritt (Turbo)", "risk_skill": "night_sight"},
			{"type": "ice_dodge", "len": 1650.0, "label": "Gletscher-Slalom!"},
			{"type": "curve", "dir": 1, "sharp": 1.28, "severity": "hairpin", "ice": true, "len": 1750.0, "label": "Sehr scharfe Haarnadel!"},
			{"type": "rhythm", "beats": 7, "len": 1900.0, "label": "Champion-Zielspurt!"},
		],
	},
]

const SLED_STYLES := [
	{"id": "holz", "name": "Zedernholz", "cost": 0, "main": Color("#8B5E3C"), "trim": Color("#D9A441"), "runner": Color("#5E3D26")},
	{"id": "beere", "name": "Beerenglanz", "cost": 55, "main": Color("#9E425D"), "trim": Color("#F0D18A"), "runner": Color("#5E2939")},
	{"id": "salbei", "name": "Salbei-Nord", "cost": 55, "main": Color("#6F8F7D"), "trim": Color("#F7F3EA"), "runner": Color("#2F453B")},
	{"id": "gold", "name": "Sonnen-Gold", "cost": 110, "main": Color("#D9A441"), "trim": Color("#FFFDF8"), "runner": Color("#8B5E3C")},
	{"id": "perle", "name": "Schneeperle", "cost": 85, "main": Color("#E7E0D5"), "trim": Color("#C97A8F"), "runner": Color("#8B5E3C")},
]

const SCARF_STYLES := [
	{"id": "beere", "name": "Beere", "cost": 0, "color": Color("#9E425D")},
	{"id": "gold", "name": "Honiggold", "cost": 35, "color": Color("#D9A441")},
	{"id": "salbei", "name": "Salbei", "cost": 35, "color": Color("#6F8F7D")},
	{"id": "lavendel", "name": "Lavendel", "cost": 45, "color": Color("#8A7CA8")},
	{"id": "rose", "name": "Rosé", "cost": 55, "color": Color("#C97A8F")},
	{"id": "himmel", "name": "Eisblau", "cost": 45, "color": Color("#6FA3AE")},
]

const MUSHER_STYLES := [
	{"id": "beere", "name": "Beere-Parka", "cost": 0, "coat": Color("#9E425D"), "hat": Color("#F7F3EA"), "scarf": Color("#D9A441")},
	{"id": "salbei", "name": "Wald-Parka", "cost": 50, "coat": Color("#6F8F7D"), "hat": Color("#D9A441"), "scarf": Color("#F7F3EA")},
	{"id": "senf", "name": "Honig-Parka", "cost": 65, "coat": Color("#D9A441"), "hat": Color("#2F453B"), "scarf": Color("#FFFDF8")},
	{"id": "pflaume", "name": "Winter-Pflaume", "cost": 80, "coat": Color("#6B4E6E"), "hat": Color("#E9C6D0"), "scarf": Color("#F0D18A")},
]

# Persistenter Spielstand
var coins: int = 90
var max_team_size: int = 2
var unlocked_dogs: Array[String] = ["mina", "flocke"]
var active_team: Array[String] = ["mina", "flocke"]
var dog_stats: Dictionary = {}       # id -> {speed, stamina, corner, cold} (je 1..5)
var dog_care: Dictionary = {}        # id -> {energy, hunger, mood} (je 0..100)
var dog_xp: Dictionary = {}          # id -> int (Trainings-Erfahrung zum Aufwerten)
var dog_bond_xp: Dictionary = {}     # id -> int (Bindung / Herzen)
var nap_used: Dictionary = {}        # id -> bool (1x Nickerchen pro Hund zwischen Rennen!)
var skill_levels: Dictionary = {}    # skill_id -> int (0..max_level)

var stage_best_times: Dictionary = {}
var stage_best_place: Dictionary = {}
var stage_medals: Dictionary = {}

var unlocked_sleds: Array[String] = ["holz"]
var unlocked_scarves: Array[String] = ["beere"]
var unlocked_mushers: Array[String] = ["beere"]
var selected_sled: String = "holz"
var selected_scarf: String = "beere"
var selected_musher: String = "beere"
var muted: bool = false
var music_enabled: bool = true
var view_mode: String = "3d_chase" # "3d_chase", "3d_diorama", "2d"

# Laufzeit-Auswahl
var selected_stage_id: String = "tannenwald"
var requested_hub_tab: int = 0
var last_results: Dictionary = {}

func _ready() -> void:
	_ensure_defaults()
	load_game()

func _ensure_defaults() -> void:
	for dog in DOGS:
		var id: String = dog["id"]
		if not dog_stats.has(id):
			var bs: Dictionary = dog["base_stats"]
			dog_stats[id] = {
				"speed": int(bs["speed"]),
				"stamina": int(bs["stamina"]),
				"corner": int(bs["corner"]),
				"cold": int(bs["cold"]),
			}
		if not dog_care.has(id):
			dog_care[id] = {"energy": 100.0, "hunger": 88.0, "mood": 90.0}
		if not dog_xp.has(id):
			dog_xp[id] = 0
		if not dog_bond_xp.has(id):
			dog_bond_xp[id] = 0
	for sk in TEAM_SKILLS:
		var sid: String = sk["id"]
		if not skill_levels.has(sid):
			skill_levels[sid] = 0

func get_dog(id: String) -> Dictionary:
	for dog in DOGS:
		if dog["id"] == id:
			return dog
	return DOGS[0]

func get_stage(id: String) -> Dictionary:
	for st in STAGES:
		if st["id"] == id:
			return st
	return STAGES[0]

func get_team_skill(id: String) -> Dictionary:
	for sk in TEAM_SKILLS:
		if sk["id"] == id:
			return sk
	return TEAM_SKILLS[0]

func get_skill_level(id: String) -> int:
	return int(skill_levels.get(id, 0))

func get_skill_upgrade_cost(id: String) -> int:
	var sk := get_team_skill(id)
	var lvl := get_skill_level(id)
	var costs: Array = sk["level_costs"]
	if lvl >= costs.size():
		return 0
	return int(costs[lvl])

func upgrade_team_skill(id: String) -> bool:
	var sk := get_team_skill(id)
	var lvl := get_skill_level(id)
	if lvl >= int(sk["max_level"]):
		return false
	var cost := get_skill_upgrade_cost(id)
	if coins < cost:
		return false
	coins -= cost
	skill_levels[id] = lvl + 1
	save_game()
	return true

func get_missing_requirements(stage_id: String) -> Array:
	var st := get_stage(stage_id)
	var reqs: Dictionary = st.get("requirements", {})
	var missing: Array = []
	for k in reqs:
		var need := int(reqs[k])
		var have := get_skill_level(str(k))
		if have < need:
			missing.append({"id": str(k), "name": get_team_skill(str(k))["name"], "need": need, "have": have})
	return missing

func get_dog_stat(id: String, stat_name: String) -> int:
	if not dog_stats.has(id):
		return 1
	return int(dog_stats[id].get(stat_name, 1))

func get_dog_xp(id: String) -> int:
	return int(dog_xp.get(id, 0))

func get_dog_stat_xp_cost(id: String, stat_name: String) -> int:
	var val: int = get_dog_stat(id, stat_name)
	return val * 20

func get_dog_stat_cost(id: String, stat_name: String) -> int:
	var val: int = get_dog_stat(id, stat_name)
	return 25 + val * 28

func train_dog_stat(id: String, stat_name: String) -> bool:
	if not unlocked_dogs.has(id):
		return false
	var val: int = get_dog_stat(id, stat_name)
	if val >= 5:
		return false
	var coin_cost: int = get_dog_stat_cost(id, stat_name)
	var xp_cost: int = get_dog_stat_xp_cost(id, stat_name)
	if coins < coin_cost or get_dog_xp(id) < xp_cost:
		return false
	coins -= coin_cost
	dog_xp[id] = get_dog_xp(id) - xp_cost
	dog_stats[id][stat_name] = val + 1
	dog_bond_xp[id] = get_bond_xp(id) + 8
	save_game()
	return true

func get_dog_level(id: String) -> int:
	var total := get_dog_stat(id, "speed") + get_dog_stat(id, "stamina") + get_dog_stat(id, "corner") + get_dog_stat(id, "cold")
	return int(floor(float(total) / 4.0))

func get_dog_care(id: String) -> Dictionary:
	if not dog_care.has(id):
		dog_care[id] = {"energy": 100.0, "hunger": 88.0, "mood": 90.0}
	return dog_care[id]

func feed_dog(id: String) -> String:
	if not unlocked_dogs.has(id):
		return "locked"
	var c := get_dog_care(id)
	if float(c["hunger"]) >= 99.0:
		return "full"
	if coins < 10:
		return "no_coins"
	coins -= 10
	c["hunger"] = minf(100.0, float(c["hunger"]) + 42.0)
	c["mood"] = minf(100.0, float(c["mood"]) + 10.0)
	dog_bond_xp[id] = get_bond_xp(id) + 6
	save_game()
	return "ok"

func brush_dog(id: String) -> String:
	if not unlocked_dogs.has(id):
		return "locked"
	var c := get_dog_care(id)
	if float(c["mood"]) >= 99.0:
		return "happy"
	c["mood"] = minf(100.0, float(c["mood"]) + 28.0)
	dog_bond_xp[id] = get_bond_xp(id) + 5
	save_game()
	return "ok"

func has_used_nap(id: String) -> bool:
	return bool(nap_used.get(id, false))

func rest_dog_now(id: String) -> String:
	if not unlocked_dogs.has(id):
		return "locked"
	var c := get_dog_care(id)
	if float(c["energy"]) >= 99.0:
		return "rested"
	if has_used_nap(id):
		return "nap_used"
	if coins < 15:
		return "no_coins"
	coins -= 15
	nap_used[id] = true
	c["energy"] = minf(100.0, float(c["energy"]) + 20.0)
	c["mood"] = minf(100.0, float(c["mood"]) + 5.0)
	save_game()
	return "ok"

func get_team_avg_stat(stat_name: String) -> float:
	if active_team.is_empty():
		return 1.0
	var s := 0.0
	for id in active_team:
		s += float(get_dog_stat(id, stat_name))
	return s / float(active_team.size())

func get_team_sum_stat(stat_name: String) -> int:
	var s: int = 0
	for id in active_team:
		s += get_dog_stat(id, stat_name)
	return s

func get_team_total_power() -> int:
	return (
		get_team_sum_stat("speed")
		+ get_team_sum_stat("stamina")
		+ get_team_sum_stat("corner")
		+ get_team_sum_stat("cold")
	)

func get_team_avg_care(care_name: String) -> float:
	if active_team.is_empty():
		return 80.0
	var s := 0.0
	for id in active_team:
		s += float(get_dog_care(id)[care_name])
	return s / float(active_team.size())

func get_lead_dog() -> Dictionary:
	if active_team.is_empty():
		return DOGS[0]
	return get_dog(active_team[0])

func make_lead_dog(id: String) -> void:
	if not active_team.has(id):
		return
	active_team.erase(id)
	active_team.push_front(id)
	save_game()

func get_bond_xp(id: String) -> int:
	return int(dog_bond_xp.get(id, 0))

func get_bond_hearts(id: String) -> int:
	var xp := get_bond_xp(id)
	if xp >= 180:
		return 5
	if xp >= 110:
		return 4
	if xp >= 60:
		return 3
	if xp >= 25:
		return 2
	return 1

func get_next_bond_threshold(hearts: int) -> int:
	match hearts:
		1: return 25
		2: return 60
		3: return 110
		4: return 180
		_: return 180

func get_view_mode_label(mode: String = "") -> String:
	var m: String = view_mode if mode == "" else mode
	match m:
		"3d_chase": return "3D Verfolger"
		"3d_diorama": return "3D Diorama"
		_: return "2D Klassisch"

func cycle_view_mode() -> String:
	match view_mode:
		"3d_chase": view_mode = "3d_diorama"
		"3d_diorama": view_mode = "2d"
		_: view_mode = "3d_chase"
	save_game()
	return view_mode

func get_dog_speed_bond_bonus(id: String) -> float:
	var hearts: int = get_bond_hearts(id)
	return float(hearts - 1) * 0.02

func get_team_avg_bond_speed_bonus() -> float:
	if active_team.is_empty():
		return 0.0
	var s: float = 0.0
	for id in active_team:
		s += get_dog_speed_bond_bonus(id)
	return s / float(active_team.size())

func get_dog_bonus_multiplier(id: String) -> float:
	var hearts := get_bond_hearts(id)
	var mood_bonus := 0.08 if float(get_dog_care(id)["mood"]) >= 75.0 else 0.0
	return 1.0 + (hearts - 1) * 0.06 + mood_bonus

func get_sled_style(id: String = "") -> Dictionary:
	var lookup := selected_sled if id == "" else id
	for item in SLED_STYLES:
		if item["id"] == lookup:
			return item
	return SLED_STYLES[0]

func get_scarf_style(id: String = "") -> Dictionary:
	var lookup := selected_scarf if id == "" else id
	for item in SCARF_STYLES:
		if item["id"] == lookup:
			return item
	return SCARF_STYLES[0]

func get_musher_style(id: String = "") -> Dictionary:
	var lookup := selected_musher if id == "" else id
	for item in MUSHER_STYLES:
		if item["id"] == lookup:
			return item
	return MUSHER_STYLES[0]

func get_next_slot_cost() -> int:
	return int(SLOT_COSTS.get(max_team_size + 1, 0))

func unlock_next_slot() -> bool:
	if max_team_size >= 4:
		return false
	var cost := get_next_slot_cost()
	if coins < cost:
		return false
	coins -= cost
	max_team_size += 1
	for dog in DOGS:
		var id: String = dog["id"]
		if unlocked_dogs.has(id) and not active_team.has(id):
			active_team.append(id)
			break
	save_game()
	return true

func unlock_dog(id: String) -> bool:
	if unlocked_dogs.has(id):
		return false
	var cost: int = int(get_dog(id)["unlock_cost"])
	if coins < cost:
		return false
	coins -= cost
	unlocked_dogs.append(id)
	if active_team.size() < max_team_size:
		active_team.append(id)
	save_game()
	return true

func replace_dog_in_team(old_id: String, new_id: String) -> bool:
	if not unlocked_dogs.has(new_id):
		return false
	if active_team.has(new_id):
		return false
	var idx: int = active_team.find(old_id)
	if idx == -1:
		return false
	active_team[idx] = new_id
	save_game()
	return true

func toggle_dog_in_team(id: String) -> String:
	if not unlocked_dogs.has(id):
		return "locked"
	if active_team.has(id):
		if active_team.size() <= 1:
			return "min_one"
		active_team.erase(id)
		save_game()
		return "removed"
	if active_team.size() >= max_team_size:
		return "full"
	active_team.append(id)
	save_game()
	return "added"

func unlock_or_select_style(category: String, id: String) -> bool:
	var catalog: Array = []
	var owned: Array[String]
	match category:
		"sled":
			catalog = SLED_STYLES
			owned = unlocked_sleds
		"scarf":
			catalog = SCARF_STYLES
			owned = unlocked_scarves
		"musher":
			catalog = MUSHER_STYLES
			owned = unlocked_mushers
		_:
			return false
	var item: Dictionary = {}
	for entry in catalog:
		if entry["id"] == id:
			item = entry
			break
	if item.is_empty():
		return false
	if not owned.has(id):
		var cost: int = int(item["cost"])
		if coins < cost:
			return false
		coins -= cost
		owned.append(id)
	match category:
		"sled": selected_sled = id
		"scarf": selected_scarf = id
		"musher": selected_musher = id
	save_game()
	return true

func get_stage_total_distance(st: Dictionary) -> float:
	var total := 0.0
	for seg in st["segments"]:
		total += float(seg["len"])
	return total

func record_race_result(stage_id: String, race_time: float, bonus_coins: int, perfect_curves: int, rhythm_hits: int) -> Dictionary:
	var st := get_stage(stage_id)
	var place: int = 1
	for rt in st["rival_times"]:
		if race_time > float(rt):
			place += 1

	# Medaille passt immer 1:1 zur Platzierung (1. = Gold, 2. = Silber, 3. = Bronze)
	var medal: int = maxi(0, 4 - place)

	var had_best := stage_best_times.has(stage_id)
	var prev_best: float = float(stage_best_times.get(stage_id, 9999.0))
	var is_new_record := race_time < prev_best
	if is_new_record:
		stage_best_times[stage_id] = race_time

	var prev_place: int = int(stage_best_place.get(stage_id, 9))
	if place < prev_place:
		stage_best_place[stage_id] = place

	var prev_medal: int = int(stage_medals.get(stage_id, 0))
	if medal > prev_medal:
		stage_medals[stage_id] = medal

	var reward_finish: int = int(st["reward_finish"])
	var reward_medal := 0
	match medal:
		1: reward_medal = int(st["reward_bronze"])
		2: reward_medal = int(st["reward_silver"])
		3: reward_medal = int(st["reward_gold"])
	var reward_record: int = int(st["record_bonus"]) if (is_new_record and had_best) else 0
	var total_coins := bonus_coins + reward_finish + reward_medal + reward_record
	coins += total_coins

	# Pflege-Verbrauch für laufende Hunde + automatische Erholung für ruhende Hunde!
	var nala_lead: bool = str(get_lead_dog()["id"]) == "nala"
	var bond_gain: int = int(round((12.0 + float(perfect_curves) * 2.0 + float(rhythm_hits) * 1.2) * (1.25 if nala_lead else 1.0)))
	var race_xp: int = 25 + int(st["index"]) * 5 + medal * 10 + perfect_curves * 4 + rhythm_hits * 2
	var care_updates: Array = []
	for dog_id in unlocked_dogs:
		var c := get_dog_care(dog_id)
		if active_team.has(dog_id):
			var e_drop := 32.0 + float(st["index"]) * 6.0
			var h_drop := 25.0 + float(st["index"]) * 3.0
			c["energy"] = maxf(8.0, float(c["energy"]) - e_drop)
			c["hunger"] = maxf(10.0, float(c["hunger"]) - h_drop)
			if medal >= 2:
				c["mood"] = minf(100.0, float(c["mood"]) + 8.0)
			else:
				c["mood"] = maxf(18.0, float(c["mood"]) - 6.0)
			var old_h := get_bond_hearts(dog_id)
			dog_bond_xp[dog_id] = get_bond_xp(dog_id) + bond_gain
			dog_xp[dog_id] = get_dog_xp(dog_id) + race_xp
			var new_h := get_bond_hearts(dog_id)
			care_updates.append({
				"id": dog_id,
				"name": get_dog(dog_id)["name"],
				"ran": true,
				"gain": bond_gain,
				"xp_gain": race_xp,
				"old_hearts": old_h,
				"new_hearts": new_h,
				"energy": int(round(float(c["energy"]))),
			})
		else:
			# Erholung auf der Ruhebank!
			c["energy"] = minf(100.0, float(c["energy"]) + 42.0)
			c["mood"] = minf(100.0, float(c["mood"]) + 10.0)
			care_updates.append({
				"id": dog_id,
				"name": get_dog(dog_id)["name"],
				"ran": false,
				"gain": 0,
				"xp_gain": 0,
				"old_hearts": get_bond_hearts(dog_id),
				"new_hearts": get_bond_hearts(dog_id),
				"energy": int(round(float(c["energy"]))),
			})

	# Nach jedem Rennen darf jeder Hund wieder 1x ein kurzes Nickerchen nehmen
	nap_used.clear()
	save_game()

	last_results = {
		"stage_id": stage_id,
		"stage_name": st["name"],
		"time": race_time,
		"prev_best": prev_best if had_best else -1.0,
		"is_new_record": is_new_record and had_best,
		"place": place,
		"medal": medal,
		"bonus_coins": bonus_coins,
		"reward_finish": reward_finish,
		"reward_medal": reward_medal,
		"reward_record": reward_record,
		"total_coins": total_coins,
		"perfect_curves": perfect_curves,
		"rhythm_hits": rhythm_hits,
		"care_updates": care_updates,
		"missing_reqs": get_missing_requirements(stage_id),
	}
	return last_results

func format_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--"
	var total_cs := int(round(sec * 100.0))
	var mins := total_cs / 6000
	var rem := total_cs % 6000
	var secs := rem / 100
	var cs := rem % 100
	return "%02d:%02d.%02d" % [mins, secs, cs]

func save_game() -> void:
	var data := {
		"coins": coins,
		"max_team_size": max_team_size,
		"unlocked_dogs": unlocked_dogs,
		"active_team": active_team,
		"dog_stats": dog_stats,
		"dog_care": dog_care,
		"dog_xp": dog_xp,
		"dog_bond_xp": dog_bond_xp,
		"nap_used": nap_used,
		"skill_levels": skill_levels,
		"stage_best_times": stage_best_times,
		"stage_best_place": stage_best_place,
		"stage_medals": stage_medals,
		"unlocked_sleds": unlocked_sleds,
		"unlocked_scarves": unlocked_scarves,
		"unlocked_mushers": unlocked_mushers,
		"selected_sled": selected_sled,
		"selected_scarf": selected_scarf,
		"selected_musher": selected_musher,
		"muted": muted,
		"music_enabled": music_enabled,
		"view_mode": view_mode,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func reset_game() -> void:
	coins = 90
	max_team_size = 2
	unlocked_dogs.assign(["mina", "flocke"])
	active_team.assign(["mina", "flocke"])
	dog_stats.clear()
	dog_care.clear()
	dog_xp.clear()
	dog_bond_xp.clear()
	nap_used.clear()
	skill_levels.clear()
	stage_best_times.clear()
	stage_best_place.clear()
	stage_medals.clear()
	unlocked_sleds.assign(["holz"])
	unlocked_scarves.assign(["beere"])
	unlocked_mushers.assign(["beere"])
	selected_sled = "holz"
	selected_scarf = "beere"
	selected_musher = "beere"
	selected_stage_id = "tannenwald"
	last_results = {}
	_ensure_defaults()
	save_game()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	coins = int(d.get("coins", coins))
	max_team_size = clampi(int(d.get("max_team_size", 2)), 2, 4)

	unlocked_dogs.clear()
	for v in d.get("unlocked_dogs", ["mina", "flocke"]):
		unlocked_dogs.append(str(v))
	if unlocked_dogs.is_empty():
		unlocked_dogs.assign(["mina", "flocke"])

	active_team.clear()
	for v in d.get("active_team", ["mina", "flocke"]):
		var sid := str(v)
		if unlocked_dogs.has(sid) and active_team.size() < max_team_size:
			active_team.append(sid)
	if active_team.is_empty():
		active_team.append(unlocked_dogs[0])

	if d.has("dog_stats") and typeof(d["dog_stats"]) == TYPE_DICTIONARY:
		for k in d["dog_stats"]:
			var entry = d["dog_stats"][k]
			if typeof(entry) == TYPE_DICTIONARY:
				dog_stats[str(k)] = {
					"speed": clampi(int(entry.get("speed", 1)), 1, 5),
					"stamina": clampi(int(entry.get("stamina", 1)), 1, 5),
					"corner": clampi(int(entry.get("corner", 1)), 1, 5),
					"cold": clampi(int(entry.get("cold", 1)), 1, 5),
				}
	if d.has("dog_care") and typeof(d["dog_care"]) == TYPE_DICTIONARY:
		for k in d["dog_care"]:
			var entry = d["dog_care"][k]
			if typeof(entry) == TYPE_DICTIONARY:
				dog_care[str(k)] = {
					"energy": clampf(float(entry.get("energy", 100.0)), 0.0, 100.0),
					"hunger": clampf(float(entry.get("hunger", 88.0)), 0.0, 100.0),
					"mood": clampf(float(entry.get("mood", 90.0)), 0.0, 100.0),
				}
	if d.has("dog_xp") and typeof(d["dog_xp"]) == TYPE_DICTIONARY:
		for k in d["dog_xp"]:
			dog_xp[str(k)] = maxi(0, int(d["dog_xp"][k]))
	if d.has("dog_bond_xp") and typeof(d["dog_bond_xp"]) == TYPE_DICTIONARY:
		for k in d["dog_bond_xp"]:
			dog_bond_xp[str(k)] = int(d["dog_bond_xp"][k])
	nap_used.clear()
	if d.has("nap_used") and typeof(d["nap_used"]) == TYPE_DICTIONARY:
		for k in d["nap_used"]:
			nap_used[str(k)] = bool(d["nap_used"][k])
	if d.has("skill_levels") and typeof(d["skill_levels"]) == TYPE_DICTIONARY:
		for k in d["skill_levels"]:
			skill_levels[str(k)] = clampi(int(d["skill_levels"][k]), 0, 2)
	if d.has("stage_best_times") and typeof(d["stage_best_times"]) == TYPE_DICTIONARY:
		stage_best_times.clear()
		for k in d["stage_best_times"]:
			stage_best_times[str(k)] = float(d["stage_best_times"][k])
	if d.has("stage_best_place") and typeof(d["stage_best_place"]) == TYPE_DICTIONARY:
		stage_best_place.clear()
		for k in d["stage_best_place"]:
			stage_best_place[str(k)] = int(d["stage_best_place"][k])
	if d.has("stage_medals") and typeof(d["stage_medals"]) == TYPE_DICTIONARY:
		stage_medals.clear()
		for k in d["stage_medals"]:
			stage_medals[str(k)] = int(d["stage_medals"][k])

	unlocked_sleds.clear()
	for v in d.get("unlocked_sleds", ["holz"]):
		unlocked_sleds.append(str(v))
	if not unlocked_sleds.has("holz"):
		unlocked_sleds.append("holz")
	unlocked_scarves.clear()
	for v in d.get("unlocked_scarves", ["beere"]):
		unlocked_scarves.append(str(v))
	if not unlocked_scarves.has("beere"):
		unlocked_scarves.append("beere")
	unlocked_mushers.clear()
	for v in d.get("unlocked_mushers", ["beere"]):
		unlocked_mushers.append(str(v))
	if not unlocked_mushers.has("beere"):
		unlocked_mushers.append("beere")

	selected_sled = str(d.get("selected_sled", "holz"))
	selected_scarf = str(d.get("selected_scarf", "beere"))
	selected_musher = str(d.get("selected_musher", "beere"))
	muted = bool(d.get("muted", false))
	music_enabled = bool(d.get("music_enabled", true))
	var vm: String = str(d.get("view_mode", "3d_chase"))
	view_mode = vm if (vm == "3d_chase" or vm == "3d_diorama" or vm == "2d") else "3d_chase"
	_ensure_defaults()
	return true
