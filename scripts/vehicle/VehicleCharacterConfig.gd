class_name VehicleCharacterConfig
extends RefCounted

## VehicleCharacterConfig: per-vehicle placement of the player character (the Tamil driver/rider).
##
## Single source of truth for how the character sits in every vehicle. VehicleDriverRig reads it
## when VehicleRegistry instantiates a vehicle, so gameplay, the home showcase and the garage all
## show exactly the same composition.
##
## All coordinates are in the vehicle's BODY TEXTURE pixels (origin = top-left of the BodySprite
## texture), so a vehicle's numbers stay valid if its BodySprite is moved or rescaled in the scene.
##
## Keys per vehicle:
##   type          "car" (seated driver holding a steering wheel) or "bike" (motorcycle rider)
##   layer         LAYER_BEHIND: drawn behind the body art; shows through see-through glass or above an
##                               open top / door line (convertibles, buggies, monster trucks).
##                 LAYER_WINDOW: drawn over the body but clipped to `window`, then the window frame and
##                               a glass tint are re-drawn over it (vehicles with opaque painted glass).
##                 LAYER_FRONT:  drawn over the body (motorcycle riders sit on the outside of the bike).
##   center        where the centre of the character sprite goes
##   height        character sprite height (its width follows the texture's aspect ratio)
##   rotation_deg  optional forward lean (clockwise, degrees)
##   window        LAYER_WINDOW only: clip polygon of the window opening
##   glass_alpha   LAYER_WINDOW only: opacity of the glass tint over the character
##   frame_lum     LAYER_WINDOW only: body pixels darker than x are re-drawn fully opaque (frame and
##                 outlines); pixels brighter than y only get the glass tint
##
## To add a vehicle: add an entry with its registry id. Vehicles without an entry get no character.

const LAYER_BEHIND := "behind"
const LAYER_WINDOW := "window"
const LAYER_FRONT := "front"

const CAR_DRIVER_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_driver_cabin.png")
const CAR_DRIVER_TORSO_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_driver_cabin_torso.png")
const CAR_DRIVER_HEAD_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_driver_cabin_head.png")
const BIKE_RIDER_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_rider_motorcycle.png")
const BIKE_RIDER_TORSO_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_rider_motorcycle_torso.png")
const BIKE_RIDER_HEAD_TEXTURE: Texture2D = preload("res://assets/vehicles/drivers/indian_rider_motorcycle_head.png")

## Native driver-texture pivot offsets relative to texture center (W*0.5, H*0.5).
const CAR_NECK_PIVOT_OFFSET: Vector2 = Vector2(-114.0, -12.0)   # (96, 198) in 420x420
const CAR_TORSO_PIVOT_OFFSET: Vector2 = Vector2(-114.0, 96.0)   # (96, 306) near hip/seat base
const BIKE_NECK_PIVOT_OFFSET: Vector2 = Vector2(-23.0, -91.5)   # (98, 128) in 242x439
const BIKE_TORSO_PIVOT_OFFSET: Vector2 = Vector2(-49.0, 40.5)   # (72, 260) near hip/seat base

const CAR_MOTION_DEFAULTS: Dictionary = {
	"accel_deadzone": 80.0,
	"accel_head_sens": 0.0125,
	"accel_torso_sens": 0.0014,
	"air_ang_lag_sens": 1.85,
	"ang_accel_lag_sens": 0.22,
	"vert_bounce_sens": 0.0032,
	"bump_accel_threshold": 240.0,
	"bump_bounce_impulse": 62.0,
	"bump_head_impulse": 95.0,
	"landing_head_impulse": 215.0,
	"landing_torso_impulse": 20.0,
	"landing_bounce_impulse": 100.0,
	"head_stiffness": 165.0,
	"head_damping": 14.5,
	"torso_stiffness": 140.0,
	"torso_damping": 15.5,
	"bounce_stiffness": 190.0,
	"bounce_damping": 17.5,
	"max_head_deg": 16.0,
	"max_torso_deg": 1.4,
	"max_bounce_px": 5.5,
}

const BIKE_MOTION_DEFAULTS: Dictionary = {
	"accel_deadzone": 75.0,
	"accel_head_sens": 0.0145,
	"accel_torso_sens": 0.0020,
	"air_ang_lag_sens": 2.25,
	"ang_accel_lag_sens": 0.26,
	"vert_bounce_sens": 0.0038,
	"bump_accel_threshold": 220.0,
	"bump_bounce_impulse": 72.0,
	"bump_head_impulse": 115.0,
	"landing_head_impulse": 245.0,
	"landing_torso_impulse": 30.0,
	"landing_bounce_impulse": 120.0,
	"head_stiffness": 175.0,
	"head_damping": 14.0,
	"torso_stiffness": 135.0,
	"torso_damping": 14.5,
	"bounce_stiffness": 185.0,
	"bounce_damping": 16.5,
	"max_head_deg": 18.5,
	"max_torso_deg": 2.4,
	"max_bounce_px": 7.0,
}

const VEHICLES: Dictionary = {
	"red_hatchback": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(235, 105),
		"height": 150.0
	},
	"mini_compact": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(300, 170),
		"height": 160.0
	},
	"convertible_roadster": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(292, 80),
		"height": 150.0
	},
	"ambulance": {
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(583, 140),
		"height": 135.0,
		"window": [Vector2(521, 68), Vector2(589, 68), Vector2(633, 138), Vector2(632, 148), Vector2(521, 148)],
		"glass_alpha": 0.28,
		"frame_lum": Vector2(0.2, 0.45)
	},
	"ice_cream_van": {
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(485, 520),
		"height": 200.0,
		"window": [Vector2(408, 418), Vector2(505, 418), Vector2(505, 560), Vector2(408, 560)],
		"glass_alpha": 0.28,
		"frame_lum": Vector2(0.35, 0.55)
	},
	"swat_van": {
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(1070, 290),
		"height": 250.0,
		"window": [Vector2(912, 176), Vector2(1085, 176), Vector2(1150, 268), Vector2(1150, 330), Vector2(912, 330)],
		"glass_alpha": 0.3,
		"frame_lum": Vector2(0.1, 0.22)
	},
	"armored_humvee": {
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(440, 190),
		"height": 135.0,
		"window": [Vector2(372, 121), Vector2(478, 121), Vector2(478, 196), Vector2(372, 196)],
		"glass_alpha": 0.15,
		"frame_lum": Vector2(0.15, 0.4)
	},
	"bigfoot_monster": {
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(1290, 350),
		"height": 225.0,
		"window": [Vector2(1078, 246), Vector2(1300, 240), Vector2(1467, 345), Vector2(1467, 380), Vector2(1078, 380)],
		"glass_alpha": 0.3,
		"frame_lum": Vector2(0.02, 0.07)
	},
	"blue_flame_truck": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(330, 100),
		"height": 180.0
	},
	"hillclimb_monster": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(330, 100),
		"height": 180.0
	},
	"trophy_truck": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(405, 70),
		"height": 120.0
	},
	"orc_racer": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(300, 25),
		"height": 120.0
	},
	"dune_buggy": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(300, 40),
		"height": 160.0
	},
	"racing_superbike": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(413, 86),
		"height": 585.0,
		"rotation_deg": 15.0
	},
	"streetfighter_bike": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(410, 72),
		"height": 590.0,
		"rotation_deg": 10.0
	},
	"dirt_bike": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(365, 32),
		"height": 510.0,
		"rotation_deg": 4.0
	},
	"chopper_beast": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(495, 68),
		"height": 625.0,
		"rotation_deg": -11.0
	},
	"touring_cruiser": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(422, 214),
		"height": 580.0,
		"rotation_deg": 2.0
	},
	"commuter_moto": {
		"type": "bike",
		"layer": LAYER_FRONT,
		"center": Vector2(500, 14),
		"height": 570.0,
		"rotation_deg": 8.0
	}
}

static func has_config(vehicle_id: String) -> bool:
	return VEHICLES.has(vehicle_id)

static func get_config(vehicle_id: String) -> Dictionary:
	return VEHICLES.get(vehicle_id, {})

static func get_texture(config: Dictionary) -> Texture2D:
	return BIKE_RIDER_TEXTURE if String(config.get("type", "car")) == "bike" else CAR_DRIVER_TEXTURE

static func get_torso_texture(config: Dictionary) -> Texture2D:
	return BIKE_RIDER_TORSO_TEXTURE if String(config.get("type", "car")) == "bike" else CAR_DRIVER_TORSO_TEXTURE

static func get_head_texture(config: Dictionary) -> Texture2D:
	return BIKE_RIDER_HEAD_TEXTURE if String(config.get("type", "car")) == "bike" else CAR_DRIVER_HEAD_TEXTURE

static func get_neck_pivot_offset(config: Dictionary) -> Vector2:
	return BIKE_NECK_PIVOT_OFFSET if String(config.get("type", "car")) == "bike" else CAR_NECK_PIVOT_OFFSET

static func get_torso_pivot_offset(config: Dictionary) -> Vector2:
	return BIKE_TORSO_PIVOT_OFFSET if String(config.get("type", "car")) == "bike" else CAR_TORSO_PIVOT_OFFSET

static func get_motion_profile(_vehicle_id: String, config: Dictionary) -> Dictionary:
	var is_bike := String(config.get("type", "car")) == "bike"
	var prof: Dictionary = (BIKE_MOTION_DEFAULTS if is_bike else CAR_MOTION_DEFAULTS).duplicate()
	if String(config.get("layer", LAYER_BEHIND)) == LAYER_WINDOW:
		# Keep window-clipped drivers restrained so head motion remains well within the frame opening
		prof["max_head_deg"] = minf(float(prof["max_head_deg"]), 13.0)
		prof["max_bounce_px"] = minf(float(prof["max_bounce_px"]), 4.0)
		prof["accel_head_sens"] = float(prof["accel_head_sens"]) * 0.85
	var overrides: Variant = config.get("motion_overrides", {})
	if overrides is Dictionary:
		for k in overrides:
			prof[k] = overrides[k]
	return prof
