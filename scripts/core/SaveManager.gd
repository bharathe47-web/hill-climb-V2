class_name SaveManager
extends RefCounted

## SaveManager: Centralized save & load persistence for Hill Climb 2D.
## Manages high scores, collected coins, upgrade tiers, and settings in user://savegame.json.

const DEFAULT_SAVE_PATH: String = "user://savegame.json"
const TEMP_SUFFIX: String = ".tmp"
const BACKUP_SUFFIX: String = ".bak"

const DEFAULT_SAVE_DATA: Dictionary = {
	"version": 1,
	"best_distance": 0.0,
	"total_coins": 0,
	"runs_played": 0,
	"sound_volume": 1.0,
	"music_volume": 1.0,
	"haptics_enabled": true,
	"quality_mode": 0,
	"selected_vehicle_id": "blue_flame_truck",
	"survival_difficulty": 0,
	"unlocked_vehicles": ["blue_flame_truck"],
	"unlocked_routes": ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"],
	"completed_routes": [],
	"discovered_landmarks": [],
	"ad_state": {
		"sessions_since_interstitial": 0,
		"last_interstitial_unix": 0,
		"claimed_reward_ids": [],
		"hub_claims_date": "",
		"hub_claims_today": 0
	},
	"upgrades": {
		"engine": 1,
		"tires": 1,
		"suspension": 1,
		"fuel_tank": 1,
		"nitro": 1
	},
	"vehicle_upgrades": {
		"blue_flame_truck": {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1},
		"orc_racer": {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1},
		"trophy_truck": {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1},
		"dune_buggy": {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1}
	}
}

## Optional custom path for isolated testing
static var custom_save_path: String = ""
static var _cached_haptics_path: String = ""
static var _cached_haptics_set: bool = false
static var _cached_haptics_enabled: bool = true

static func get_save_path() -> String:
	if not custom_save_path.is_empty():
		return custom_save_path
	return DEFAULT_SAVE_PATH

static func load_save() -> Dictionary:
	var path := get_save_path()
	var backup_path := path + BACKUP_SUFFIX
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(backup_path):
		return DEFAULT_SAVE_DATA.duplicate(true)

	var json_data = _read_save_file(path)
	if not (json_data is Dictionary):
		json_data = _read_save_file(backup_path)
		if json_data is Dictionary:
			push_warning("SaveManager: Save at %s was damaged or missing, restored the backup." % path)
		else:
			push_warning("SaveManager: Save data corrupted or invalid at %s, using defaults." % path)
			return DEFAULT_SAVE_DATA.duplicate(true)
	
	# Merge loaded data with defaults to ensure all required keys exist
	var merged := DEFAULT_SAVE_DATA.duplicate(true)
	for key in json_data.keys():
		merged[key] = json_data[key]

	# Safe Migration: Ensure all 6 Version 1.0 routes are present in unlocked_routes without altering player progression
	var unlocked_list: Array = merged.get("unlocked_routes", [])
	var default_routes: Array = DEFAULT_SAVE_DATA["unlocked_routes"]
	var migrated: bool = false
	for r_id in default_routes:
		if not (r_id in unlocked_list):
			unlocked_list.append(r_id)
			migrated = true
	merged["unlocked_routes"] = unlocked_list

	# Safe Migration: If selected_vehicle_id points to a removed vehicle (e.g. spiked_buggy),
	# fall back to orc_racer (or default first vehicle) and persist without touching coin balance.
	var saved_vehicle_id: String = str(merged.get("selected_vehicle_id", "blue_flame_truck"))
	var resolved_vehicle_id: String = _resolve_valid_vehicle_id(saved_vehicle_id)
	if resolved_vehicle_id != saved_vehicle_id:
		merged["selected_vehicle_id"] = resolved_vehicle_id
		migrated = true

	if migrated:
		save_game(merged)
		
	return merged

## Returns the saved Dictionary, or null if the file is missing or damaged.
static func _read_save_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return null
	return json.data

## Never writes over the only good copy: the new save goes to a temporary file, the current one is
## kept as a backup, and only then does the new file take its place.
static func save_game(data: Dictionary) -> bool:
	var path := get_save_path()
	var temp_path := path + TEMP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if not file:
		push_error("SaveManager: Failed to open save file for write at %s" % temp_path)
		return false
	
	var json_string := JSON.stringify(data, "\t")
	var written := file.store_string(json_string)
	file.flush()
	written = written and file.get_error() == OK
	file.close()
	if not written:
		push_error("SaveManager: Could not write %s, keeping the previous save." % temp_path)
		return false
	if _read_save_file(path) is Dictionary: # A damaged save must not replace a good backup.
		DirAccess.copy_absolute(path, path + BACKUP_SUFFIX)
	if DirAccess.rename_absolute(temp_path, path) != OK:
		push_error("SaveManager: Failed to replace save file at %s" % path)
		return false
	_cached_haptics_path = path
	_cached_haptics_enabled = bool(data.get("haptics_enabled", true))
	_cached_haptics_set = true
	return true

static func get_best_distance() -> float:
	var data := load_save()
	return float(data.get("best_distance", 0.0))

static func get_total_coins() -> int:
	var data := load_save()
	return int(data.get("total_coins", 0))

static func get_runs_played() -> int:
	var data := load_save()
	return int(data.get("runs_played", 0))

static func _resolve_valid_vehicle_id(raw_id: String) -> String:
	var valid_ids := VehicleRegistry.get_vehicle_ids()
	if raw_id in valid_ids:
		return raw_id
	if "orc_racer" in valid_ids:
		return "orc_racer"
	return valid_ids[0] if not valid_ids.is_empty() else "blue_flame_truck"

static func get_selected_vehicle_id() -> String:
	var data := load_save()
	var val: String = str(data.get("selected_vehicle_id", "blue_flame_truck"))
	var valid_ids := VehicleRegistry.get_vehicle_ids()
	if val in valid_ids:
		return val
	var fallback_id := _resolve_valid_vehicle_id(val)
	data["selected_vehicle_id"] = fallback_id
	save_game(data)
	return fallback_id

static func set_selected_vehicle_id(vehicle_id: String) -> bool:
	var valid_ids := VehicleRegistry.get_vehicle_ids()
	var default_id := valid_ids[0] if not valid_ids.is_empty() else "blue_flame_truck"
	var target_id := vehicle_id if vehicle_id in valid_ids else default_id
	var data := load_save()
	data["selected_vehicle_id"] = target_id
	return save_game(data)

static func get_music_volume() -> float:
	var data := load_save()
	return float(data.get("music_volume", 1.0))

static func set_music_volume(vol: float) -> bool:
	var data := load_save()
	data["music_volume"] = clampf(vol, 0.0, 1.0)
	return save_game(data)

static func get_sound_volume() -> float:
	var data := load_save()
	return float(data.get("sound_volume", 1.0))

static func set_sound_volume(vol: float) -> bool:
	var data := load_save()
	data["sound_volume"] = clampf(vol, 0.0, 1.0)
	return save_game(data)

static func get_haptics_enabled() -> bool:
	var path := get_save_path()
	if _cached_haptics_set and _cached_haptics_path == path:
		return _cached_haptics_enabled
	var data := load_save()
	_cached_haptics_path = path
	_cached_haptics_enabled = bool(data.get("haptics_enabled", true))
	_cached_haptics_set = true
	return _cached_haptics_enabled

static func set_haptics_enabled(value: bool) -> bool:
	var data := load_save()
	data["haptics_enabled"] = bool(value)
	return save_game(data)

static func get_quality_mode() -> int:
	var data := load_save()
	return clampi(int(data.get("quality_mode", 0)), 0, 2)

static func set_quality_mode(mode: int) -> bool:
	var data := load_save()
	data["quality_mode"] = clampi(mode, 0, 2)
	return save_game(data)

static func get_survival_difficulty() -> int:
	var data := load_save()
	return clampi(int(data.get("survival_difficulty", 0)), 0, 2)

static func set_survival_difficulty(diff: int) -> bool:
	var data := load_save()
	data["survival_difficulty"] = clampi(diff, 0, 2)
	return save_game(data)

## `count_run` is false when part of the same run was already saved (app sent to the background).
## `is_endless` is false for Indian Roads: its fixed routes must not replace the Endless best distance.
static func record_run(distance: float, coins: int, count_run: bool = true, is_endless: bool = true) -> Dictionary:
	var data := load_save()
	if count_run:
		data["runs_played"] = int(data.get("runs_played", 0)) + 1
	data["total_coins"] = int(data.get("total_coins", 0)) + maxi(0, coins)
	
	var prev_best: float = float(data.get("best_distance", 0.0))
	var is_new_record: bool = false
	if is_endless and distance > prev_best:
		data["best_distance"] = distance
		is_new_record = true
	
	save_game(data)
	return {
		"is_new_record": is_new_record,
		"best_distance": float(data["best_distance"]),
		"total_coins": int(data["total_coins"]),
		"runs_played": int(data["runs_played"])
	}

static func reset_save() -> bool:
	_cached_haptics_set = false
	_cached_haptics_path = ""
	var path := get_save_path()
	for old: String in [path, path + BACKUP_SUFFIX, path + TEMP_SUFFIX]:
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
	return save_game(DEFAULT_SAVE_DATA.duplicate(true))

# --- PROGRESSION & UNLOCK EXTENSIONS ---

static func is_vehicle_unlocked(vehicle_id: String) -> bool:
	if vehicle_id == "blue_flame_truck":
		return true
	var data := load_save()
	var list: Array = data.get("unlocked_vehicles", [])
	return vehicle_id in list

static func unlock_vehicle(vehicle_id: String) -> bool:
	var data := load_save()
	var list: Array = data.get("unlocked_vehicles", [])
	if not (vehicle_id in list):
		list.append(vehicle_id)
		data["unlocked_vehicles"] = list
		return save_game(data)
	return true

static func add_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	var data := load_save()
	data["total_coins"] = int(data.get("total_coins", 0)) + amount
	return save_game(data)

static func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	var data := load_save()
	var current: int = int(data.get("total_coins", 0))
	if current >= amount:
		data["total_coins"] = current - amount
		return save_game(data)
	return false

static func get_upgrade_level(vehicle_id: String, stat_key: String) -> int:
	var data := load_save()
	var v_upgrades: Dictionary = data.get("vehicle_upgrades", {})
	if v_upgrades.has(vehicle_id):
		var stats: Dictionary = v_upgrades[vehicle_id]
		return int(stats.get(stat_key, 1))
	var common: Dictionary = data.get("upgrades", {})
	return int(common.get(stat_key, 1))

static func upgrade_vehicle_stat(vehicle_id: String, stat_key: String) -> bool:
	var current_lvl := get_upgrade_level(vehicle_id, stat_key)
	if current_lvl >= 5:
		return false
	var cost := VehicleRegistry.get_upgrade_cost(current_lvl)
	if not spend_coins(cost):
		return false
	var data := load_save()
	if not data.has("vehicle_upgrades"):
		data["vehicle_upgrades"] = {}
	if not data["vehicle_upgrades"].has(vehicle_id):
		data["vehicle_upgrades"][vehicle_id] = {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1}
	data["vehicle_upgrades"][vehicle_id][stat_key] = current_lvl + 1
	# Also update common fallback
	if not data.has("upgrades"):
		data["upgrades"] = {}
	data["upgrades"][stat_key] = current_lvl + 1
	return save_game(data)

static func is_route_unlocked(state_id: String) -> bool:
	var data := load_save()
	var list: Array = data.get("unlocked_routes", DEFAULT_SAVE_DATA["unlocked_routes"])
	return state_id in list

static func unlock_route(state_id: String) -> bool:
	var data := load_save()
	var list: Array = data.get("unlocked_routes", DEFAULT_SAVE_DATA["unlocked_routes"])
	if not (state_id in list):
		list.append(state_id)
		data["unlocked_routes"] = list
		return save_game(data)
	return true

static func mark_route_completed(state_id: String) -> bool:
	var data := load_save()
	var routes: Array = data.get("completed_routes", [])
	if not (state_id in routes):
		routes.append(state_id)
		data["completed_routes"] = routes
		return save_game(data)
	return true

static func is_route_completed(state_id: String) -> bool:
	var data := load_save()
	var routes: Array = data.get("completed_routes", [])
	return state_id in routes

static func mark_landmark_discovered(landmark_id: String) -> bool:
	var data := load_save()
	var landmarks: Array = data.get("discovered_landmarks", [])
	if not (landmark_id in landmarks):
		landmarks.append(landmark_id)
		data["discovered_landmarks"] = landmarks
		return save_game(data)
	return true

static func is_landmark_discovered(landmark_id: String) -> bool:
	var data := load_save()
	var landmarks: Array = data.get("discovered_landmarks", [])
	return landmark_id in landmarks

static func get_indian_road_record(state_id: String) -> Dictionary:
	var data := load_save()
	var recs: Dictionary = data.get("indian_roads_records", {})
	if recs.has(state_id) and recs[state_id] is Dictionary:
		return recs[state_id] as Dictionary
	return {}

static func record_indian_road_finish(
	state_id: String,
	time_s: float,
	integrity_pct: int,
	max_streak: int,
	target_time_s: float
) -> Dictionary:
	var stars := 1
	if time_s <= target_time_s:
		stars += 1
	if integrity_pct >= 60:
		stars += 1
	var data := load_save()
	var recs: Dictionary = data.get("indian_roads_records", {})
	var prev: Dictionary = recs.get(state_id, {}) if recs.get(state_id, {}) is Dictionary else {}
	var prev_time := float(prev.get("best_time_s", INF))
	var best_time := time_s if time_s < prev_time else prev_time
	var entry := {
		"stars": maxi(int(prev.get("stars", 0)), stars),
		"best_time_s": best_time,
		"best_integrity": maxi(int(prev.get("best_integrity", 0)), integrity_pct),
		"best_streak": maxi(int(prev.get("best_streak", 1)), max_streak),
	}
	recs[state_id] = entry
	data["indian_roads_records"] = recs
	save_game(data)
	return {
		"run_stars": stars,
		"best_stars": entry["stars"],
		"best_time_s": entry["best_time_s"],
		"is_new_best_time": time_s < prev_time,
	}

# --- AD STATE, FREQUENCY & REWARD CLAIM PERSISTENCE (HC-004) ---

const MAX_CLAIMED_REWARD_IDS: int = 200

static func get_ad_state() -> Dictionary:
	var data := load_save()
	var raw = data.get("ad_state", {})
	var defaults := (DEFAULT_SAVE_DATA["ad_state"] as Dictionary).duplicate(true)
	if not (raw is Dictionary):
		return defaults
	var out := defaults
	out["sessions_since_interstitial"] = maxi(0, int(raw.get("sessions_since_interstitial", 0)))
	out["last_interstitial_unix"] = maxi(0, int(raw.get("last_interstitial_unix", 0)))
	var raw_claims = raw.get("claimed_reward_ids", [])
	var claims: Array = []
	if raw_claims is Array:
		for item in raw_claims:
			var s := str(item)
			if not s.is_empty():
				claims.append(s)
	out["claimed_reward_ids"] = claims
	out["hub_claims_date"] = str(raw.get("hub_claims_date", ""))
	out["hub_claims_today"] = maxi(0, int(raw.get("hub_claims_today", 0)))
	return out

static func update_ad_state(ad_state: Dictionary) -> bool:
	var data := load_save()
	data["ad_state"] = ad_state
	return save_game(data)

static func is_reward_claimed(claim_id: String) -> bool:
	if claim_id.is_empty():
		return false
	var st := get_ad_state()
	var claims: Array = st.get("claimed_reward_ids", [])
	return claim_id in claims

static func mark_reward_claimed(claim_id: String) -> bool:
	if claim_id.is_empty():
		return false
	var st := get_ad_state()
	var claims: Array = st.get("claimed_reward_ids", [])
	if claim_id in claims:
		return false
	claims.append(claim_id)
	while claims.size() > MAX_CLAIMED_REWARD_IDS:
		claims.pop_front()
	st["claimed_reward_ids"] = claims
	return update_ad_state(st)

static func _today_utc_key() -> String:
	var d := Time.get_date_dict_from_system(true)
	return "%04d-%02d-%02d" % [int(d.get("year", 0)), int(d.get("month", 0)), int(d.get("day", 0))]

static func get_hub_claims_remaining(daily_limit: int) -> int:
	var st := get_ad_state()
	var today := _today_utc_key()
	var used := int(st.get("hub_claims_today", 0)) if str(st.get("hub_claims_date", "")) == today else 0
	return maxi(0, daily_limit - used)

static func record_hub_claim(daily_limit: int) -> bool:
	var st := get_ad_state()
	var today := _today_utc_key()
	var used := int(st.get("hub_claims_today", 0)) if str(st.get("hub_claims_date", "")) == today else 0
	if used >= daily_limit:
		return false
	st["hub_claims_date"] = today
	st["hub_claims_today"] = used + 1
	return update_ad_state(st)

