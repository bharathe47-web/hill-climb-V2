class_name ModeArt
extends RefCounted

## Holds the images, sprite frames and scenes that game modes load, so they can be freed when the
## player leaves the mode. Do not preload() them in scripts: Godot never frees what a script
## preloads, so every mode's images stayed in memory until the game was closed.
##
## In a mode script:
##     static var TEX_ROCK: Texture2D:
##         get: return ModeArt.tex("res://.../rock.png")
##     static func mode_art() -> Array: return [TEX_ROCK]

## Scripts whose mode_art() is loaded in the background before the mode opens, so nothing has to
## load while driving. Anything missing here still works; it loads on first use.
const _SURVIVAL: Array[String] = [
	"res://scripts/terrain/AbandonedCityTerrainVisuals.gd",
	"res://scripts/modes/survival/SurvivalController.gd",
	"res://scripts/modes/survival/shield/SurvivalShield.gd",
	"res://scripts/modes/survival/collectibles/SurvivalCollectibleSpawner.gd",
	"res://scripts/modes/survival/collectibles/SurvivalCollectible.gd",
	"res://scripts/modes/survival/collectibles/SurvivalGem.gd",
	"res://scripts/components/survival_obstacles/burning_asteroid.gd",
	"res://scripts/components/survival_obstacles/unburned_asteroid.gd",
	"res://scripts/components/survival_obstacles/food_obstacle.gd",
	"res://scripts/components/survival_obstacles/ground_shadow.gd",
	"res://scripts/components/survival_obstacles/pothole_hazard.gd",
	"res://scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd",
	"res://scripts/components/effects/landing_dust_effect.gd",
	"res://scripts/ui/survival/SurvivalLevelCompletePanel.gd",
	"res://scripts/ui/survival/ShieldTimerRing.gd",
	"res://scripts/ui/game_hud.gd",
]
const _ENDLESS: Array[String] = [
	"res://scripts/terrain/TerrainSegment.gd",
	"res://scripts/terrain/BranchingEncounter.gd",
	"res://scripts/environment/BiomeEnvironmentHost.gd",
	"res://scripts/environment/HeavenExitBreak.gd",
	"res://scripts/environment/HeavenFeatherController.gd",
	"res://scripts/environment/hazards/LavaRiverHazard.gd",
	"res://scripts/environment/hazards/HellExitLavaWave.gd",
	"res://scripts/components/effects/landing_dust_effect.gd",
	"res://scripts/ui/game_hud.gd",
]
const _INDIAN_ROADS: Array[String] = [
	"res://scripts/modes/indian_roads/IndianRoadTerrainV2.gd",
	"res://scripts/modes/indian_roads/IndianRoadsController.gd",
	"res://scripts/modes/indian_roads/IndianRoadsControllerV2.gd",
	"res://scripts/modes/indian_roads/CheckpointV2.gd",
	"res://scripts/modes/indian_roads/IndianRoadsAmbienceFX.gd",
	"res://scripts/components/effects/landing_dust_effect.gd",
]
const WARM_UP := {"survival": _SURVIVAL, "game": _ENDLESS, "indian_roads": _INDIAN_ROADS}

## Static variables in which mode scripts keep images they built; emptied together with the rest.
const SCRIPT_CACHES := {
	"res://scripts/modes/survival/shield/SurvivalShield.gd": [
		"_ground_aura_frames", "_activation_burst_frames", "_violet_shard_atlas", "_pink_shard_atlas",
		"_semicircle_glow_mat", "_semicircle_soft_glow_mat", "_semicircle_glass_mat"],
	"res://scripts/modes/survival/collectibles/SurvivalGem.gd": ["_burst_frames"],
	"res://scripts/modes/survival/collectibles/SurvivalCollectible.gd": ["_frames_cache"],
	"res://scripts/ui/WoodenGameOverSkin.gd": ["_scaled_cache"],
	"res://scripts/pickups/FuelPickup.gd": ["_fuel_frames_cache"],
	"res://scripts/pickups/Coin.gd": ["_coin_frames_cache"],
	"res://scripts/terrain/HellLavaSeepBuilder.gd": ["_shared_seep_material"],
}

static var _held: Dictionary = {}
static var _collecting: bool = false
static var _loading: Array[String] = []

static func tex(path: String) -> Texture2D:
	return res(path) as Texture2D

static func scene(path: String) -> PackedScene:
	return res(path) as PackedScene

static func frames(path: String) -> SpriteFrames:
	return res(path) as SpriteFrames

static func res(path: String) -> Resource:
	if _collecting:
		if not _held.has(path) and not _loading.has(path) and ResourceLoader.load_threaded_request(path) == OK:
			_loading.append(path)
		return null
	var found: Resource = _held.get(path)
	if found == null:
		found = load(path)
		_held[path] = found
	return found

## Starts loading a mode's art in the background. Call once the mode's scene file has loaded.
## Uses ResourceLoader's threads: scenes loaded inside a WorkerThreadPool task are never freed.
static func start_warm_up(kind: String) -> void:
	# While collecting, res() only notes which files mode_art() asks for.
	_collecting = true
	for path: String in WARM_UP.get(kind, []):
		(load(path) as GDScript).call("mode_art")
	_collecting = false

static func is_warm() -> bool:
	for i in range(_loading.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_loading[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_take_loaded(i)
	return _loading.is_empty()

static func _take_loaded(index: int) -> void:
	var path := _loading[index]
	_loading.remove_at(index)
	var loaded := ResourceLoader.load_threaded_get(path)
	if loaded != null:
		_held[path] = loaded

## Lets go of everything. Images still shown by a living node stay until that node is freed.
static func release() -> void:
	while not _loading.is_empty():
		_take_loaded(_loading.size() - 1)
	_held.clear()
	for path: String in SCRIPT_CACHES:
		if not ResourceLoader.has_cached(path):
			continue
		var script := load(path) as GDScript
		for variable: String in SCRIPT_CACHES[path]:
			var value: Variant = script.get(variable)
			if value is Dictionary:
				(value as Dictionary).clear()
			elif value != null:
				script.set(variable, null)
