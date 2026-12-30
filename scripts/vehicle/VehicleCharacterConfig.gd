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
		# Glass only: the mirror and the black corner panel stay in front of the driver.
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(543, 122),
		"height": 95.0,
		"window": [Vector2(498, 73), Vector2(550, 73), Vector2(558, 79), Vector2(586, 118), Vector2(586, 127), Vector2(571.5, 127), Vector2(571.5, 139), Vector2(498, 139), Vector2(494.5, 135), Vector2(494.5, 77)],
		"glass_alpha": 0.28,
		"frame_lum": Vector2(-1.0, -0.5)
	},
	"ice_cream_van": {
		# Second and third panes; the bar between them stays in front of the driver.
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(498, 581),
		"height": 172.0,
		"window": [Vector2(411, 494), Vector2(501, 494), Vector2(501, 574), Vector2(412, 574), Vector2(412, 586), Vector2(501, 586), Vector2(501, 663), Vector2(411, 663)],
		"glass_alpha": 0.28,
		"frame_lum": Vector2(-1.0, -0.5)
	},
	"swat_van": {
		# Glass only, inside the bolted frame.
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(1032, 278),
		"height": 145.0,
		"window": [Vector2(954, 204), Vector2(1072, 204), Vector2(1149, 308), Vector2(1149, 332), Vector2(1110, 332), Vector2(1063, 301), Vector2(954, 301)],
		"glass_alpha": 0.3,
		"frame_lum": Vector2(-1.0, -0.5)
	},
	"armored_humvee": {
		# Glass only, inside the bolted frame.
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(427, 178),
		"height": 100.0,
		"window": [Vector2(379, 126), Vector2(469, 126), Vector2(471, 128), Vector2(471, 191), Vector2(469, 193), Vector2(379, 193), Vector2(377, 191), Vector2(377, 128)],
		"glass_alpha": 0.15,
		"frame_lum": Vector2(-1.0, -0.5)
	},
	"bigfoot_monster": {
		# Glass only: stops at the roof line above and at the door mirror in front.
		"type": "car",
		"layer": LAYER_WINDOW,
		"center": Vector2(1200, 400),
		"height": 190.0,
		"window": [Vector2(1080, 305), Vector2(1090, 302), Vector2(1200, 302), Vector2(1240, 308), Vector2(1280, 321), Vector2(1320, 340), Vector2(1386, 376), Vector2(1386, 434), Vector2(1092, 434), Vector2(1086, 428)],
		"glass_alpha": 0.3,
		"frame_lum": Vector2(-1.0, -0.5)
	},
	"blue_flame_truck": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(283, 58),
		"height": 150.0
	},
	"hillclimb_monster": {
		"type": "car",
		"layer": LAYER_BEHIND,
		"center": Vector2(283, 58),
		"height": 150.0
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
		# Open cockpit: the window follows the top edge of the FRONT rim, so the driver sits between the
		# back rim (behind him) and the front rim (over his lap). No glass, so no tint and no redraw.
		"layer": LAYER_WINDOW,
		"center": Vector2(268, 18),
		"height": 180.0,
		"window": [Vector2(60, -260), Vector2(60, 30), Vector2(167, 40), Vector2(178, 46), Vector2(196, 49.6), Vector2(220, 53), Vector2(240, 54.4), Vector2(264, 55.4), Vector2(290, 54.4), Vector2(307, 53), Vector2(330, 49.6), Vector2(348, 46), Vector2(360, 41), Vector2(470, 30), Vector2(470, -260)],
		"glass_alpha": 0.0,
		"frame_lum": Vector2(-1.0, -0.5),
		# Open top: keep the normal car head motion instead of the restrained closed-window one.
		"motion_overrides": {"max_head_deg": 16.0, "max_bounce_px": 5.5, "accel_head_sens": 0.0125}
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
