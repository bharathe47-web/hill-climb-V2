class_name GoaLocationManager
extends RefCounted

## GoaLocationManager: 4-region coastal-to-Ghats configuration and asynchronous
## threaded lookahead preloader for Goa (North Goa -> Central Goa -> East Goa -> South Goa, 1200m).

const BG_DIR := "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/"
const SKY_TROPICAL_PATH := BG_DIR + "sky/sky_goa_tropical.png"
const SKY_FOREST_PATH := BG_DIR + "sky/sky_goa_forest.png"
const SKY_SUNSET_PATH := BG_DIR + "sky/sky_goa_sunset.png"
const CLOUDS_DAY_PATH := BG_DIR + "sky/clouds_goa_day.png"
const CLOUDS_MONSOON_PATH := BG_DIR + "sky/clouds_goa_monsoon.png"
const PRELOAD_LOOKAHEAD_M := 85.0

const ZONES: Array[Dictionary] = [
	{
		"id": "north_goa",
		"min_m": 0.0,
		"max_m": 310.0,
		"sky": SKY_TROPICAL_PATH,
		"dist": BG_DIR + "north_goa/dist_north_goa.png",
		"mid": BG_DIR + "north_goa/mid_north_goa.png",
		"shoulder": Color(0.84, 0.72, 0.46, 1.0),
		"badge": "North Goa • Coastal Forts & Heritage",
		"title": "NORTH GOA COAST",
		"sub": "Portuguese Forts, Colourful Houses & Arabian Sea",
	},
	{
		"id": "central_goa",
		"min_m": 310.0,
		"max_m": 620.0,
		"sky": SKY_TROPICAL_PATH,
		"dist": BG_DIR + "central_goa/dist_central_goa.png",
		"mid": BG_DIR + "central_goa/mid_central_goa.png",
		"shoulder": Color(0.66, 0.35, 0.23, 1.0),
		"badge": "Central Goa • Panaji & Old Goa",
		"title": "PANAJI & OLD GOA",
		"sub": "Fontainhas Quarter, Historic Churches & Mandovi Banks",
	},
	{
		"id": "east_goa",
		"min_m": 620.0,
		"max_m": 900.0,
		"sky": SKY_FOREST_PATH,
		"dist": BG_DIR + "east_goa/dist_east_goa.png",
		"mid": BG_DIR + "east_goa/mid_east_goa.png",
		"shoulder": Color(0.50, 0.30, 0.19, 1.0),
		"badge": "East Goa • Mollem Forest",
		"title": "WESTERN GHATS & MOLLEM",
		"sub": "Dense Rainforest, Mountain Mist & Forest Ridges",
	},
	{
		"id": "south_goa",
		"min_m": 900.0,
		"max_m": 1200.0,
		"sky": SKY_SUNSET_PATH,
		"dist": BG_DIR + "south_goa/dist_south_goa.png",
		"mid": BG_DIR + "east_goa/mid_east_goa.png",
		"shoulder": Color(0.89, 0.77, 0.53, 1.0),
		"badge": "South Goa • Palolem Coast",
		"title": "SOUTH GOA: PALOLEM COAST",
		"sub": "Crescent Beach Bays, Turquoise Sea & Sunset Palms",
	},
]

var _tex_cache: Dictionary = {}
var _pending: Dictionary = {}
var _last_evicted_idx: int = -1

func reset() -> void:
	_tex_cache.clear()
	_pending.clear()
	_last_evicted_idx = -1
	_request_zone(0)
	_request_zone(1)
	_queue_path(CLOUDS_DAY_PATH)
	_queue_path(CLOUDS_MONSOON_PATH)

func get_zone_index(dist_m: float) -> int:
	for i in range(ZONES.size()):
		if dist_m < ZONES[i]["max_m"]:
			return i
	return ZONES.size() - 1

func get_zone_config(idx: int) -> Dictionary:
	return ZONES[clampi(idx, 0, ZONES.size() - 1)]

func is_zone_ready(idx: int) -> bool:
	_poll_pending()
	var cfg := get_zone_config(idx)
	for key in ["sky", "dist", "mid"]:
		var p: String = cfg[key]
		if not _tex_cache.has(p) and ResourceLoader.exists(p):
			if _pending.has(p):
				var status := ResourceLoader.load_threaded_get_status(p)
				if status != ResourceLoader.THREAD_LOAD_LOADED:
					return false
				var res := ResourceLoader.load_threaded_get(p)
				if res is Texture2D:
					_tex_cache[p] = res
				_pending.erase(p)
			else:
				_queue_path(p)
				return false
	return true

func get_texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex:
			_tex_cache[path] = tex
		return tex
	return null

func update_streaming(dist_m: float) -> void:
	_poll_pending()
	var cur := get_zone_index(dist_m)
	_request_zone(cur)
	if cur + 1 < ZONES.size():
		var next_start: float = ZONES[cur + 1]["min_m"]
		if dist_m >= next_start - PRELOAD_LOOKAHEAD_M:
			_request_zone(cur + 1)

	# Release dist/mid textures of zones well behind the player
	if cur >= 2 and cur - 2 != _last_evicted_idx:
		_last_evicted_idx = cur - 2
		var old_cfg := ZONES[cur - 2]
		for k in ["dist", "mid"]:
			var p: String = old_cfg[k]
			_tex_cache.erase(p)

func _request_zone(idx: int) -> void:
	if idx < 0 or idx >= ZONES.size():
		return
	var cfg := ZONES[idx]
	_queue_path(cfg["sky"])
	_queue_path(cfg["dist"])
	_queue_path(cfg["mid"])

func _queue_path(path: String) -> void:
	if path == "" or _tex_cache.has(path) or _pending.has(path):
		return
	if ResourceLoader.exists(path):
		if ResourceLoader.load_threaded_request(path) == OK:
			_pending[path] = true

func _poll_pending() -> void:
	if _pending.is_empty():
		return
	for p in _pending.keys():
		var status := ResourceLoader.load_threaded_get_status(p)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res := ResourceLoader.load_threaded_get(p)
			if res is Texture2D:
				_tex_cache[p] = res
			_pending.erase(p)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending.erase(p)
