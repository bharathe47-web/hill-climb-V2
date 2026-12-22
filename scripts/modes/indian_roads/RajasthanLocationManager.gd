class_name RajasthanLocationManager
extends RefCounted

## RajasthanLocationManager: 6-region progressive configuration and asynchronous lookahead preloader
## for the 1,200m Jaipur-to-Jaisalmer highway. Eliminates repetitive backdrops and VRAM spikes.

const PARALLAX_DIR := "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/"
const CLOUDS_PATH := PARALLAX_DIR + "sky/clouds_rj_painterly.png"
const PRELOAD_LOOKAHEAD_M := 80.0

const ZONES: Array[Dictionary] = [
	{
		"id": "jaipur",
		"min_m": 0.0,
		"max_m": 200.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_jaipur_morning.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png",
		"mid": PARALLAX_DIR + "desert_transition/mid_desert_transition.png",
		"badge": "1. Jaipur • Pink City Heritage",
		"title": "JAIPUR PINK CITY",
		"sub": "Hawa Mahal Skyline, Sandstone Arches & Morning Light",
	},
	{
		"id": "countryside",
		"min_m": 200.0,
		"max_m": 400.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_desert_day.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/saurashtra/dist_saurashtra.png",
		"mid": PARALLAX_DIR + "historic/mid_historic.png",
		"badge": "2. Rural Rajasthan • Villages & Wells",
		"title": "RAJASTHANI COUNTRYSIDE",
		"sub": "Village Huts, Khejri Groves & Aravalli Foothills",
	},
	{
		"id": "historic",
		"min_m": 400.0,
		"max_m": 600.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_desert_day.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png",
		"mid": PARALLAX_DIR + "historic/mid_historic.png",
		"badge": "3. Historic Rajasthan • Sandstone Forts",
		"title": "HISTORIC RAJASTHAN",
		"sub": "Hilltop Fort Watchtowers, Bastions & Aravalli Cliffs",
	},
	{
		"id": "desert_transition",
		"min_m": 600.0,
		"max_m": 800.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_golden_haze.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png",
		"mid": PARALLAX_DIR + "desert_transition/mid_desert_transition.png",
		"badge": "4. Desert Transition • Scrub & Mesas",
		"title": "DESERT TRANSITION",
		"sub": "Thar Expressway, Widening Horizon & Heat Haze",
	},
	{
		"id": "thar_desert",
		"min_m": 800.0,
		"max_m": 1000.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_golden_haze.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png",
		"mid": PARALLAX_DIR + "historic/mid_historic.png",
		"badge": "5. Thar Desert • Golden Sand Dunes",
		"title": "THAR DESERT",
		"sub": "Sweeping Golden Dunes, Caravan Trails & Warm Breeze",
	},
	{
		"id": "jaisalmer",
		"min_m": 1000.0,
		"max_m": 1400.0,
		"sky": PARALLAX_DIR + "sky/sky_rj_jaisalmer_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png",
		"mid": PARALLAX_DIR + "desert_transition/mid_desert_transition.png",
		"badge": "6. Jaisalmer • Golden Sunset Citadel",
		"title": "JAISALMER DESTINATION",
		"sub": "Sonar Qila Fort Skyline, Havelis & Desert Sunset",
	},
]

var _tex_cache: Dictionary = {}
var _pending_paths: Dictionary = {}
var _active_index: int = 0

func reset(start_m: float = 0.0) -> void:
	_tex_cache.clear()
	_pending_paths.clear()
	_active_index = get_zone_index(start_m)
	var cur := ZONES[_active_index]
	get_texture(cur["sky"])
	get_texture(cur["dist"])
	get_texture(cur["mid"])
	if _active_index + 1 < ZONES.size():
		_request_zone_async(_active_index + 1)

func get_zone_index(distance_m: float) -> int:
	for i in range(ZONES.size()):
		if distance_m < float(ZONES[i]["max_m"]):
			return i
	return ZONES.size() - 1

func get_zone_config(index: int) -> Dictionary:
	return ZONES[clampi(index, 0, ZONES.size() - 1)]

## PERF (#3): non-blocking readiness check for a zone's sky/dist/mid textures. Polls finished
## threaded loads and queues any missing ones; never blocks the main thread. The controller waits
## for this before swapping zone visuals instead of forcing a synchronous load mid-drive.
func is_zone_ready(index: int) -> bool:
	var z := get_zone_config(index)
	var ready := true
	for key in ["sky", "dist", "mid"]:
		var p: String = z[key]
		if p == "" or _tex_cache.has(p):
			continue
		if _pending_paths.has(p):
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var tex := ResourceLoader.load_threaded_get(p) as Texture2D
				_pending_paths.erase(p)
				if tex:
					_tex_cache[p] = tex
					continue
			elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				ready = false
				continue
			else:
				# Failed/invalid: drop it so get_texture() can fall back to a direct load
				_pending_paths.erase(p)
				continue
		elif ResourceLoader.exists(p):
			if ResourceLoader.load_threaded_request(p, "Texture2D") == OK:
				_pending_paths[p] = true
				ready = false
	return ready

func get_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D

	if _pending_paths.has(path):
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			# Last-resort path only (controller waits for is_zone_ready first). Reuse the in-flight
			# threaded load rather than starting a second full synchronous load of the same file.
			var loaded := ResourceLoader.load_threaded_get(path) as Texture2D
			_pending_paths.erase(path)
			if loaded:
				_tex_cache[path] = loaded
				return loaded

	if ResourceLoader.exists(path):
		var tex := ResourceLoader.load(path) as Texture2D
		_pending_paths.erase(path)
		if tex:
			_tex_cache[path] = tex
		return tex
	return null

func update_streaming(distance_m: float) -> void:
	if not _pending_paths.is_empty():
		var finished: Array[String] = []
		for path in _pending_paths.keys():
			var st := ResourceLoader.load_threaded_get_status(path)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var tex := ResourceLoader.load_threaded_get(path) as Texture2D
				if tex:
					_tex_cache[path] = tex
				finished.append(path)
			elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				finished.append(path)
		for f_path in finished:
			_pending_paths.erase(f_path)

	var idx := get_zone_index(distance_m)
	var cur := ZONES[idx]
	if idx + 1 < ZONES.size() and distance_m >= float(cur["max_m"]) - PRELOAD_LOOKAHEAD_M:
		_request_zone_async(idx + 1)
	if idx - 1 >= 0 and distance_m <= float(cur["min_m"]) + 45.0:
		_request_zone_async(idx - 1)

	if idx != _active_index:
		_active_index = idx
		_evict_distant_zones(idx)

func _request_zone_async(zone_idx: int) -> void:
	if zone_idx < 0 or zone_idx >= ZONES.size():
		return
	var z := ZONES[zone_idx]
	for key in ["sky", "dist", "mid"]:
		var p: String = z[key]
		if p != "" and not _tex_cache.has(p) and not _pending_paths.has(p) and ResourceLoader.exists(p):
			var err := ResourceLoader.load_threaded_request(p, "Texture2D")
			if err == OK:
				_pending_paths[p] = true

func _evict_distant_zones(center_idx: int) -> void:
	var keep_paths: Dictionary = {}
	for offset: int in [-1, 0, 1]:
		var zi: int = center_idx + offset
		if zi >= 0 and zi < ZONES.size():
			keep_paths[ZONES[zi]["sky"]] = true
			keep_paths[ZONES[zi]["dist"]] = true
			keep_paths[ZONES[zi]["mid"]] = true
	var to_erase: Array[String] = []
	for cached_path in _tex_cache.keys():
		if not keep_paths.has(cached_path):
			to_erase.append(cached_path)
	for ep in to_erase:
		_tex_cache.erase(ep)
