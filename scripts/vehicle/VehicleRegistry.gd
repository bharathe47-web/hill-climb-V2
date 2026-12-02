class_name VehicleRegistry
extends RefCounted

## VehicleRegistry: Central catalog of vehicles, stat profiles, and upgrade configs.
## Serves as a completely decoupled contract for Garage, UI, and Level integration.

const ORDERED_IDS: Array[String] = [
	"blue_flame_truck",
	"orc_racer",
	"trophy_truck",
	"dune_buggy",
	"red_hatchback",
	"mini_compact",
	"convertible_roadster",
	"ambulance",
	"ice_cream_van",
	"swat_van",
	"armored_humvee",
	"spiked_buggy",
	"bigfoot_monster",
	"hillclimb_monster",
	"racing_superbike",
	"streetfighter_bike",
	"dirt_bike",
	"chopper_beast",
	"touring_cruiser",
	"commuter_moto"
]

const VEHICLES: Dictionary = {
	"blue_flame_truck": {
		"id": "blue_flame_truck",
		"display_name": "Blue Flame Truck",
		"description": "Heavy off-road powerhouse with custom flame side panels, chrome rims, and roaring engine torque.",
		"scene_path": "res://scenes/vehicle/BlueFlameTruck.tscn",
		"preview_path": "res://assets/vehicles/blue_flame_truck/vehicle_assembled_preview.png",
		"unlock_cost": 0,
		"mass": 10.0,
		"stat_ratings": {
			"power": 5,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"orc_racer": {
		"id": "orc_racer",
		"display_name": "Orc Racer",
		"description": "Aggressive, high-revving wasteland buggy built for rapid sprints and wild air stunt flips.",
		"scene_path": "res://scenes/vehicle/OrcRacer.tscn",
		"preview_path": "res://assets/vehicles/orc_racer/preview.png",
		"unlock_cost": 350,
		"mass": 7.5,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 3
		}
	},
	"trophy_truck": {
		"id": "trophy_truck",
		"display_name": "Trophy Truck",
		"description": "Desert baja racing machine with extended suspension travel and superior rugged endurance.",
		"scene_path": "res://scenes/vehicle/TrophyTruck.tscn",
		"preview_path": "res://assets/vehicles/trophy_truck/assembled.png",
		"unlock_cost": 500,
		"mass": 9.0,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 5,
			"fuel": 4
		}
	},
	"dune_buggy": {
		"id": "dune_buggy",
		"display_name": "Electric Dune Buggy",
		"description": "Ultralight tubular roll-cage racer built for agile airtime, rapid tilts, and stunt flips.",
		"scene_path": "res://scenes/vehicle/DuneBuggy.tscn",
		"preview_path": "res://assets/vehicles/girl_buggy/dune_buggy_preview.png",
		"unlock_cost": 450,
		"mass": 6.0,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"red_hatchback": {
		"id": "red_hatchback",
		"display_name": "Red Hatchback",
		"description": "Zippy cartoon city hatchback with nimble handling and reliable everyday fuel economy.",
		"scene_path": "res://scenes/vehicle/RedHatchback.tscn",
		"preview_path": "res://assets/vehicles/garage/car_01/car_01.png",
		"unlock_cost": 150,
		"mass": 7.0,
		"stat_ratings": {
			"power": 3,
			"grip": 4,
			"suspension": 3,
			"fuel": 4
		}
	},
	"mini_compact": {
		"id": "mini_compact",
		"display_name": "Mini Compact",
		"description": "Ultralight compact coupe tuned for tight hill crests, agile flips, and long-range efficiency.",
		"scene_path": "res://scenes/vehicle/MiniCompact.tscn",
		"preview_path": "res://assets/vehicles/garage/car_02/car_02.png",
		"unlock_cost": 200,
		"mass": 6.5,
		"stat_ratings": {
			"power": 3,
			"grip": 4,
			"suspension": 4,
			"fuel": 5
		}
	},
	"convertible_roadster": {
		"id": "convertible_roadster",
		"display_name": "Convertible Roadster",
		"description": "Open-top yellow roadster built for sunny highway sprints, slick drifts, and clean landings.",
		"scene_path": "res://scenes/vehicle/ConvertibleRoadster.tscn",
		"preview_path": "res://assets/vehicles/garage/car_18/car_18.png",
		"unlock_cost": 380,
		"mass": 6.2,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"ambulance": {
		"id": "ambulance",
		"display_name": "Emergency Ambulance",
		"description": "High-response rescue rig with reinforced suspension and oversized emergency fuel reserves.",
		"scene_path": "res://scenes/vehicle/Ambulance.tscn",
		"preview_path": "res://assets/vehicles/garage/car_07/car_07.png",
		"unlock_cost": 500,
		"mass": 10.0,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 5
		}
	},
	"ice_cream_van": {
		"id": "ice_cream_van",
		"display_name": "Ice Cream Van",
		"description": "High-roof novelty treat truck carrying sweet momentum over rolling hills and long jumps.",
		"scene_path": "res://scenes/vehicle/IceCreamVan.tscn",
		"preview_path": "res://assets/vehicles/garage/car_06/car_06.png",
		"unlock_cost": 400,
		"mass": 10.5,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 3,
			"fuel": 4
		}
	},
	"swat_van": {
		"id": "swat_van",
		"display_name": "SWAT Armored Van",
		"description": "Heavy tactical armored carrier built to plow straight through rough terrain without flinching.",
		"scene_path": "res://scenes/vehicle/SwatVan.tscn",
		"preview_path": "res://assets/vehicles/garage/car_04/car_04.png",
		"unlock_cost": 650,
		"mass": 13.0,
		"stat_ratings": {
			"power": 5,
			"grip": 5,
			"suspension": 4,
			"fuel": 4
		}
	},
	"armored_humvee": {
		"id": "armored_humvee",
		"display_name": "Armored Humvee",
		"description": "Combat-ready all-terrain 4x4 utility truck engineered for relentless traction and stability.",
		"scene_path": "res://scenes/vehicle/ArmoredHumvee.tscn",
		"preview_path": "res://assets/vehicles/garage/car_10/car_10.png",
		"unlock_cost": 700,
		"mass": 11.5,
		"stat_ratings": {
			"power": 5,
			"grip": 5,
			"suspension": 4,
			"fuel": 4
		}
	},
	"spiked_buggy": {
		"id": "spiked_buggy",
		"display_name": "Spiked Beast Buggy",
		"description": "Iron-rimmed wasteland war buggy with spiked wheels that bite into steep dirt and rock.",
		"scene_path": "res://scenes/vehicle/SpikedBuggy.tscn",
		"preview_path": "res://assets/vehicles/garage/car_19/car_19.png",
		"unlock_cost": 600,
		"mass": 8.0,
		"stat_ratings": {
			"power": 4,
			"grip": 5,
			"suspension": 4,
			"fuel": 4
		}
	},
	"bigfoot_monster": {
		"id": "bigfoot_monster",
		"display_name": "Bigfoot 4x4 Monster",
		"description": "Towering 4x4 monster truck with massive knobby tires that crush steep climbs and deep craters.",
		"scene_path": "res://scenes/vehicle/BigfootMonster.tscn",
		"preview_path": "res://assets/vehicles/garage/car_08/car_08.png",
		"unlock_cost": 800,
		"mass": 12.5,
		"stat_ratings": {
			"power": 5,
			"grip": 5,
			"suspension": 5,
			"fuel": 3
		}
	},
	"hillclimb_monster": {
		"id": "hillclimb_monster",
		"display_name": "HillClimb Monster",
		"description": "Flame-decal monster hauler with oversized off-road rubber and sky-high stunt torque.",
		"scene_path": "res://scenes/vehicle/HillClimbMonster.tscn",
		"preview_path": "res://assets/vehicles/garage/car_11/car_11.png",
		"unlock_cost": 750,
		"mass": 11.5,
		"stat_ratings": {
			"power": 5,
			"grip": 5,
			"suspension": 5,
			"fuel": 3
		}
	},
	"racing_superbike": {
		"id": "racing_superbike",
		"display_name": "Racing Superbike",
		"description": "Razor-sharp track superbike delivering blistering acceleration and effortless mid-air flips.",
		"scene_path": "res://scenes/vehicle/RacingSuperbike.tscn",
		"preview_path": "res://assets/vehicles/garage/car_14/car_14.png",
		"unlock_cost": 550,
		"mass": 5.5,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"streetfighter_bike": {
		"id": "streetfighter_bike",
		"display_name": "Streetfighter Bike",
		"description": "Stripped-down naked streetfighter tuned for snappy throttle response and agile hill climbs.",
		"scene_path": "res://scenes/vehicle/StreetfighterBike.tscn",
		"preview_path": "res://assets/vehicles/garage/car_17/car_17.png",
		"unlock_cost": 520,
		"mass": 5.8,
		"stat_ratings": {
			"power": 5,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"dirt_bike": {
		"id": "dirt_bike",
		"display_name": "Motocross Dirt Bike",
		"description": "Featherweight motocross trail bike with knobby dirt tires and springy jump-landing suspension.",
		"scene_path": "res://scenes/vehicle/DirtBike.tscn",
		"preview_path": "res://assets/vehicles/garage/car_16/car_16.png",
		"unlock_cost": 420,
		"mass": 5.2,
		"stat_ratings": {
			"power": 4,
			"grip": 5,
			"suspension": 5,
			"fuel": 3
		}
	},
	"chopper_beast": {
		"id": "chopper_beast",
		"display_name": "Chopper Beast",
		"description": "Long-fork custom V-twin cruiser with stretched stability and roaring chrome pipes.",
		"scene_path": "res://scenes/vehicle/ChopperBeast.tscn",
		"preview_path": "res://assets/vehicles/garage/car_15/car_15.png",
		"unlock_cost": 480,
		"mass": 6.8,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 4
		}
	},
	"touring_cruiser": {
		"id": "touring_cruiser",
		"display_name": "Touring Cruiser",
		"description": "Long-haul highway touring bike with deep saddlebag balance and generous fuel endurance.",
		"scene_path": "res://scenes/vehicle/TouringCruiser.tscn",
		"preview_path": "res://assets/vehicles/garage/car_24/car_24.png",
		"unlock_cost": 460,
		"mass": 7.2,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 5
		}
	},
	"commuter_moto": {
		"id": "commuter_moto",
		"display_name": "Urban Commuter Moto",
		"description": "Balanced street motorcycle offering crisp corner-to-corner throttle and dependable grip.",
		"scene_path": "res://scenes/vehicle/CommuterMoto.tscn",
		"preview_path": "res://assets/vehicles/garage/car_25/car_25.png",
		"unlock_cost": 300,
		"mass": 5.6,
		"stat_ratings": {
			"power": 4,
			"grip": 4,
			"suspension": 4,
			"fuel": 5
		}
	}
}

## Returns an array of all vehicle metadata dictionaries
static func get_all_vehicles() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in ORDERED_IDS:
		if VEHICLES.has(key):
			result.append(VEHICLES[key])
	return result

## Returns vehicle metadata for a given ID, or empty dictionary if invalid
static func get_vehicle(id: String) -> Dictionary:
	return VEHICLES.get(id, {})

## Returns all registered vehicle IDs
static func get_vehicle_ids() -> Array[String]:
	return ORDERED_IDS.duplicate()

## Returns true if the vehicle ID is recognized
static func has_vehicle(id: String) -> bool:
	return VEHICLES.has(id)

## Instantiates and returns a VehicleController instance for the specified vehicle ID
static func instantiate_vehicle(id: String) -> VehicleController:
	var entry: Dictionary = get_vehicle(id)
	if entry.is_empty():
		push_error("VehicleRegistry: Unknown vehicle ID '%s'" % id)
		return null
	
	var packed: PackedScene = load(entry["scene_path"]) as PackedScene
	if not packed:
		push_error("VehicleRegistry: Failed to load scene '%s'" % entry["scene_path"])
		return null
		
	var vehicle := packed.instantiate() as VehicleController
	# Seat the player character (same rig for gameplay, home showcase and garage).
	VehicleDriverRig.apply(vehicle, id)
	return vehicle

## Calculates coin cost required to upgrade a stat to the next level
static func get_upgrade_cost(current_level: int) -> int:
	match current_level:
		1: return 50
		2: return 120
		3: return 250
		4: return 500
		_: return 0 # Max level reached
