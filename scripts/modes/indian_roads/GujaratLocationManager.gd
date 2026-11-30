class_name GujaratLocationManager
extends RefCounted

## GujaratLocationManager: Async texture preloader and zone config provider for Gujarat route.
## Manages 5 environment zones: Ahmedabad → Saurashtra → Kutch Border → Flamingo Pass → White Desert.
## Mirrors the KeralaLocationManager / RajasthanLocationManager pattern for consistent architecture.

const BASE := "res://assets/indian_locations/gujarat/"
const BASE_V2 := "res://assets/indian_locations/asset_collection_v2/gujarat/"

## Zone configuration — drives parallax background transitions along the 1150m route.
## Distance thresholds are in metres (matching session_distance_m).
const ZONES: Array[Dictionary] = [
	{
		"id": "ahmedabad",
		"dist_m": 0.0,
		"title": "1. Ahmedabad",
		"sub": "Sabarmati Riverfront • Heritage City",
		"badge": "1. AHMEDABAD • SABARMATI",
		"sky":  "res://assets/indian_locations/gujarat/backgrounds/sky/gujarat_sky_pale_azure.png",
		"dist": "res://assets/indian_locations/gujarat/backgrounds/distant_landscape/gujarat_saurashtra_savanna_midground.png",
		"mid":  "",
	},
	{
		"id": "saurashtra",
		"dist_m": 280.0,
		"title": "2. Saurashtra Plains",
		"sub": "Dry savanna highway • Kathiyawadi heartland",
		"badge": "2. SAURASHTRA PLAINS",
		"sky":  "res://assets/indian_locations/gujarat/backgrounds/sky/gujarat_sky_pale_azure.png",
		"dist": "res://assets/indian_locations/gujarat/backgrounds/distant_landscape/gujarat_saurashtra_savanna_midground.png",
		"mid":  "res://assets/indian_locations/gujarat/saurashtra_rann_oasis.png",
	},
	{
		"id": "kutch_border",
		"dist_m": 560.0,
		"title": "3. Kutch Border",
		"sub": "Arid plains • White Desert approach",
		"badge": "3. KUTCH BORDER",
		"sky":  "res://assets/indian_locations/gujarat/backgrounds/sky/gujarat_sky_pale_azure.png",
		"dist": "res://assets/indian_locations/gujarat/backgrounds/distant_landscape/gujarat_great_rann_white_salt.png",
		"mid":  "",
	},
	{
		"id": "flamingo_pass",
		"dist_m": 820.0,
		"title": "4. Flamingo Pass",
		"sub": "Rann Sanctuary • Migratory flamingos",
		"badge": "4. FLAMINGO PASS • RANN SANCTUARY",
		"sky":  "res://assets/indian_locations/gujarat/backgrounds/sky/gujarat_sky_pale_azure.png",
		"dist": "res://assets/indian_locations/gujarat/backgrounds/distant_landscape/gujarat_great_rann_white_salt.png",
		"mid":  "res://assets/indian_locations/gujarat/flamingo_sanctuary_pass.png",
	},
	{
		"id": "white_desert",
		"dist_m": 1000.0,
		"title": "5. White Desert Rann of Kutch",
		"sub": "Great Rann • Salt flat destination",
		"badge": "5. WHITE DESERT • RANN OF KUTCH",
		"sky":  "res://assets/indian_locations/gujarat/backgrounds/sky/gujarat_sky_pale_azure.png",
		"dist": "res://assets/indian_locations/gujarat/backgrounds/distant_landscape/gujarat_great_rann_white_salt.png",
		"mid":  "res://assets/indian_locations/gujarat/white_desert_rann_kutch.png",
	},
]

## Internal texture cache — all Gujarat parallax textures loaded at route start.
var _tex_cache: Dictionary = {}
var _current_zone_idx: int = 0

func reset(start_distance_m: float) -> void:
	_current_zone_idx = get_zone_index(start_distance_m)
	_preload_all()

func _preload_all() -> void:
	_tex_cache.clear()
	for zone in ZONES:
		for key in ["sky", "dist", "mid"]:
			var p: String = zone[key]
			if p != "" and not _tex_cache.has(p) and ResourceLoader.exists(p):
				_tex_cache[p] = load(p) as Texture2D

func get_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	# Fallback: load on demand and cache
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		_tex_cache[path] = t
		return t
	return null

func get_zone_index(distance_m: float) -> int:
	var best := 0
	for i in range(ZONES.size()):
		if distance_m >= ZONES[i]["dist_m"]:
			best = i
	return best

func get_zone_config(idx: int) -> Dictionary:
	return ZONES[clampi(idx, 0, ZONES.size() - 1)]

## Called every frame while gujarat route is playing — updates streaming based on distance
func update_streaming(distance_m: float) -> void:
	# No-op for Gujarat (all textures preloaded at start); kept for API parity with other managers
	pass
