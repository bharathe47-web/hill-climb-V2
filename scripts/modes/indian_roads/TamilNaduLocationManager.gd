class_name TamilNaduLocationManager
extends RefCounted

## TamilNaduLocationManager: Zone directory, geography metadata, and background threaded texture
## preloader for the 1,200m Kanyakumari -> Chennai highway journey.

const BG_DIR := "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/"
const CLOUDS_DAY_PATH := "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_day.png"
const CLOUDS_EVENING_PATH := "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/clouds_hyd_sunset.png"
const PRELOAD_LOOKAHEAD_M := 140.0

const ZONES: Array[Dictionary] = [
	{
		"id": "kanyakumari_coast",
		"min_m": 0.0,
		"max_m": 160.0,
		"sky": BG_DIR + "sky/sky_tn_01_coastal_morning.png",
		"clouds": CLOUDS_DAY_PATH,
		"dist": BG_DIR + "z1_kanyakumari/dist_kanyakumari.png",
		"mid": BG_DIR + "z1_kanyakumari/mid_kanyakumari.png",
		"badge": "1. Kanyakumari Coast",
		"title": "KANYAKUMARI COASTAL CORRIDOR",
		"sub": "Triveni Sangam, Glass Bridge & Offshore Monuments"
	},
	{
		"id": "tirunelveli_countryside",
		"min_m": 160.0,
		"max_m": 420.0,
		"sky": BG_DIR + "sky/sky_tn_02_warm_day.png",
		"clouds": CLOUDS_DAY_PATH,
		"dist": BG_DIR + "z2_tirunelveli/dist_tirunelveli.png",
		"mid": BG_DIR + "z2_tirunelveli/mid_tirunelveli.png",
		"badge": "2. Southern TN Countryside",
		"title": "TIRUNELVELI & SOUTHERN COUNTRYSIDE",
		"sub": "Western Ghats, Muppandal Wind Farms & Palmyra Plains"
	},
	{
		"id": "madurai_heritage",
		"min_m": 420.0,
		"max_m": 625.0,
		"sky": BG_DIR + "sky/sky_tn_03_madurai_gold.png",
		"clouds": CLOUDS_DAY_PATH,
		"dist": BG_DIR + "z3_madurai/dist_madurai.png",
		"mid": BG_DIR + "z3_madurai/mid_madurai.png",
		"badge": "3. Madurai Heritage",
		"title": "MADURAI HERITAGE CITY",
		"sub": "Meenakshi Amman Gopurams, Temple Streets & Samanar Hills"
	},
	{
		"id": "trichy_heritage",
		"min_m": 625.0,
		"max_m": 790.0,
		"sky": BG_DIR + "sky/sky_tn_02_warm_day.png",
		"clouds": CLOUDS_DAY_PATH,
		"dist": BG_DIR + "z4_trichy/dist_trichy.png",
		"mid": BG_DIR + "z4_trichy/mid_trichy.png",
		"badge": "4. Trichy & Cauvery Delta",
		"title": "TRICHY & CAUVERY HERITAGE",
		"sub": "Rockfort Citadel, Srirangam Island & Cauvery Paddy Groves"
	},
	{
		"id": "central_northern_plains",
		"min_m": 790.0,
		"max_m": 1035.0,
		"sky": BG_DIR + "sky/sky_tn_02_warm_day.png",
		"clouds": CLOUDS_DAY_PATH,
		"dist": BG_DIR + "z5_plains/dist_plains.png",
		"mid": BG_DIR + "z2_tirunelveli/mid_tirunelveli.png",
		"badge": "5. Perambalur-Villupuram Plains",
		"title": "PERAMBALUR & VILLUPURAM PLAINS",
		"sub": "Gingee Granite Crags, Paddy Fields & GST Highway"
	},
	{
		"id": "chennai_city",
		"min_m": 1035.0,
		"max_m": 1300.0,
		"sky": BG_DIR + "sky/sky_tn_04_coromandel_sunset.png",
		"clouds": CLOUDS_EVENING_PATH,
		"dist": BG_DIR + "z6_chennai/dist_chennai.png",
		"mid": BG_DIR + "z6_chennai/mid_chennai.png",
		"badge": "6. Coromandel & Chennai",
		"title": "COROMANDEL COAST & CHENNAI",
		"sub": "Shore Temple, Mylapore, Fort St. George & Marina Beach"
	}
]

var _tex_cache: Dictionary = {}
var _queued_paths: Dictionary = {}
var _pending_paths: Array[String] = []
var _failed_paths: Dictionary = {}
var _active_zone: int = 0

func reset(start_m: float = 0.0) -> void:
	_tex_cache.clear()
	_queued_paths.clear()
	_pending_paths.clear()
	_failed_paths.clear()
	_active_zone = get_zone_index(start_m)
	_preload_zone_sync(_active_zone)
	if _active_zone + 1 < ZONES.size():
		_enqueue_zone(_active_zone + 1)

func get_zone_index(dist_m: float) -> int:
	for i in range(ZONES.size()):
		if dist_m < float(ZONES[i]["max_m"]):
			return i
	return ZONES.size() - 1

func get_zone_config(idx: int) -> Dictionary:
	return ZONES[clampi(idx, 0, ZONES.size() - 1)]

func is_zone_ready(idx: int) -> bool:
	var cfg: Dictionary = ZONES[clampi(idx, 0, ZONES.size() - 1)]
	for key in ["sky", "clouds", "dist", "mid"]:
		var p: String = cfg.get(key, "")
		if p != "" and not _tex_cache.has(p) and not _failed_paths.has(p):
			return false
	return true

func get_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res := ResourceLoader.load_threaded_get(path) as Texture2D
			if res:
				_tex_cache[path] = res
				return res
		var tex := load(path) as Texture2D
		if tex:
			_tex_cache[path] = tex
		return tex
	return null

func update_streaming(dist_m: float) -> void:
	var cur := get_zone_index(dist_m)
	if cur != _active_zone:
		_active_zone = cur
	_enqueue_zone(cur)
	if cur + 1 < ZONES.size():
		var next_min := float(ZONES[cur + 1]["min_m"])
		if dist_m >= next_min - PRELOAD_LOOKAHEAD_M:
			_enqueue_zone(cur + 1)
	if cur + 2 < ZONES.size():
		var two_min := float(ZONES[cur + 2]["min_m"])
		if dist_m >= two_min - PRELOAD_LOOKAHEAD_M:
			_enqueue_zone(cur + 2)
	_poll_threaded_loads()

func _preload_zone_sync(idx: int) -> void:
	if idx < 0 or idx >= ZONES.size():
		return
	var cfg: Dictionary = ZONES[idx]
	for key in ["sky", "clouds", "dist", "mid"]:
		var p: String = cfg.get(key, "")
		if p != "" and not _tex_cache.has(p) and ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex:
				_tex_cache[p] = tex

func _enqueue_zone(idx: int) -> void:
	if idx < 0 or idx >= ZONES.size():
		return
	var cfg: Dictionary = ZONES[idx]
	for key in ["sky", "clouds", "dist", "mid"]:
		var p: String = cfg.get(key, "")
		if p == "" or _tex_cache.has(p) or _queued_paths.has(p) or _failed_paths.has(p):
			continue
		if not ResourceLoader.exists(p):
			_failed_paths[p] = true
			continue
		var err := ResourceLoader.load_threaded_request(p, "Texture2D")
		if err == OK:
			_queued_paths[p] = true
			_pending_paths.append(p)
		else:
			_failed_paths[p] = true

func _poll_threaded_loads() -> void:
	if _pending_paths.is_empty():
		return
	var i := _pending_paths.size() - 1
	while i >= 0:
		var p: String = _pending_paths[i]
		var status := ResourceLoader.load_threaded_get_status(p)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var tex := ResourceLoader.load_threaded_get(p) as Texture2D
			if tex:
				_tex_cache[p] = tex
			else:
				_failed_paths[p] = true
			_queued_paths.erase(p)
			_pending_paths.remove_at(i)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_failed_paths[p] = true
			_queued_paths.erase(p)
			_pending_paths.remove_at(i)
		i -= 1
