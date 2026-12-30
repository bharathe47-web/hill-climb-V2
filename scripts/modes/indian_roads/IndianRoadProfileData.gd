class_name IndianRoadProfileData
extends RefCounted

## Data-driven rhythm terrain generator, per-state/per-zone geometry tables,
## pothole curves, calm pads, and visual palettes for Indian Roads V2.
## Units: 100.0 px = 1.0 m. Positive Y is downward in Godot world coordinates.

const PX_PER_M: float = 100.0
const WHEEL_RADIUS_REF_PX: float = 22.0 # BlueFlameTruck.tscn CircleShape2D radius

enum PhaseKind {
	CALM,
	BUILD,
	FEATURE,
	REST,
}

enum FeatureType {
	ROLLER_TRAIN,
	CREST_AND_DROP,
	WHOOPS,
	POTHOLE_HOP,
	POTHOLE_CLUSTER,
	WASHOUT_DIP,
}

const FEATURE_NAMES: Dictionary = {
	FeatureType.ROLLER_TRAIN: "ROLLER_TRAIN",
	FeatureType.CREST_AND_DROP: "CREST_AND_DROP",
	FeatureType.WHOOPS: "WHOOPS",
	FeatureType.POTHOLE_HOP: "POTHOLE_HOP",
	FeatureType.POTHOLE_CLUSTER: "POTHOLE_CLUSTER",
	FeatureType.WASHOUT_DIP: "WASHOUT_DIP",
}

const HARD_FEATURES: Array[int] = [
	FeatureType.CREST_AND_DROP,
	FeatureType.POTHOLE_CLUSTER,
	FeatureType.WASHOUT_DIP,
]

const NO_POTHOLE_STATES: Array[String] = ["tamil_nadu", "kerala", "telangana"]

const TAMIL_NADU_PROFILE: Dictionary = {
	"state_id": "tamil_nadu",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(65.0, 96.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 25.0,
	"bridge_end_m": 85.0,
	"bridge_ease_m": 9.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "kanyakumari_coast",
			"min_m": 0.0,
			"max_m": 160.0,
			"roller_wavelength_m": Vector2(10.5, 13.5),
			"roller_p2t_px": Vector2(125.0, 175.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 0.0},
			"pothole_depth_px": Vector2(46.0, 52.0),
			"pothole_lip_px": Vector2(26.0, 36.0),
			"pothole_down_m": Vector2(2.3, 2.8),
			"pothole_bottom_m": Vector2(1.4, 1.8),
			"pothole_lip_m": 1.6,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 35,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.WHOOPS: 20,
				FeatureType.CREST_AND_DROP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.86, 0.74, 0.52, 1.0),
				"soil_mid": Color(0.68, 0.45, 0.29, 1.0),
				"soil_deep": Color(0.46, 0.28, 0.18, 1.0),
				"verge": Color(0.82, 0.71, 0.47, 1.0),
				"verge_line": Color(0.92, 0.84, 0.64, 1.0),
				"curb": Color(0.76, 0.67, 0.52, 1.0),
				"asphalt": Color(0.21, 0.23, 0.26, 1.0),
				"sheen": Color(0.31, 0.33, 0.36, 1.0),
				"stripe": Color(0.98, 0.88, 0.25, 1.0),
				"curb_width": 26.0,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "tirunelveli_countryside",
			"min_m": 160.0,
			"max_m": 420.0,
			"roller_wavelength_m": Vector2(8.5, 12.0),
			"roller_p2t_px": Vector2(150.0, 215.0),
			"secondary_wave": {"wavelength_m": 4.4, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(48.0, 56.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 30,
				FeatureType.CREST_AND_DROP: 22,
				FeatureType.WHOOPS: 18,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "wet_sand",
			"palette": {
				"soil_top": Color(0.73, 0.39, 0.24, 1.0),
				"soil_mid": Color(0.55, 0.29, 0.18, 1.0),
				"soil_deep": Color(0.36, 0.19, 0.12, 1.0),
				"verge": Color(0.60, 0.48, 0.27, 1.0),
				"verge_line": Color(0.76, 0.64, 0.38, 1.0),
				"curb": Color(0.66, 0.54, 0.42, 1.0),
				"asphalt": Color(0.19, 0.21, 0.24, 1.0),
				"sheen": Color(0.28, 0.30, 0.33, 1.0),
				"stripe": Color(0.98, 0.86, 0.20, 1.0),
				"curb_width": 26.0,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "madurai_heritage",
			"min_m": 420.0,
			"max_m": 625.0,
			"roller_wavelength_m": Vector2(9.0, 12.5),
			"roller_p2t_px": Vector2(140.0, 200.0),
			"secondary_wave": {"wavelength_m": 4.8, "p2t_px": 0.0},
			"pothole_depth_px": Vector2(48.0, 56.0),
			"pothole_lip_px": Vector2(30.0, 44.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.55,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 30,
				FeatureType.CREST_AND_DROP: 20,
				FeatureType.WHOOPS: 14,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.65, 0.37, 0.25, 1.0),
				"soil_mid": Color(0.49, 0.27, 0.18, 1.0),
				"soil_deep": Color(0.32, 0.18, 0.13, 1.0),
				"verge": Color(0.56, 0.41, 0.27, 1.0),
				"verge_line": Color(0.74, 0.58, 0.39, 1.0),
				"curb": Color(0.64, 0.56, 0.46, 1.0),
				"asphalt": Color(0.20, 0.21, 0.24, 1.0),
				"sheen": Color(0.29, 0.31, 0.34, 1.0),
				"stripe": Color(0.98, 0.85, 0.18, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "trichy_heritage",
			"min_m": 625.0,
			"max_m": 790.0,
			"roller_wavelength_m": Vector2(10.5, 13.8),
			"roller_p2t_px": Vector2(145.0, 215.0),
			"secondary_wave": {"wavelength_m": 4.8, "p2t_px": 0.0},
			"pothole_depth_px": Vector2(50.0, 58.0),
			"pothole_lip_px": Vector2(32.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 32,
				FeatureType.CREST_AND_DROP: 18,
				FeatureType.WHOOPS: 14,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.53, 0.42, 0.30, 1.0),
				"soil_mid": Color(0.40, 0.31, 0.22, 1.0),
				"soil_deep": Color(0.26, 0.20, 0.15, 1.0),
				"verge": Color(0.44, 0.50, 0.27, 1.0),
				"verge_line": Color(0.60, 0.66, 0.38, 1.0),
				"curb": Color(0.58, 0.54, 0.44, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.27, 0.29, 0.32, 1.0),
				"stripe": Color(0.98, 0.85, 0.16, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "central_northern_plains",
			"min_m": 790.0,
			"max_m": 1035.0,
			"roller_wavelength_m": Vector2(8.5, 11.8),
			"roller_p2t_px": Vector2(150.0, 215.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 22,
				FeatureType.CREST_AND_DROP: 18,
				FeatureType.WHOOPS: 16,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "patched_tar",
			"palette": {
				"soil_top": Color(0.52, 0.48, 0.32, 1.0),
				"soil_mid": Color(0.39, 0.36, 0.24, 1.0),
				"soil_deep": Color(0.25, 0.23, 0.16, 1.0),
				"verge": Color(0.45, 0.53, 0.28, 1.0),
				"verge_line": Color(0.64, 0.68, 0.40, 1.0),
				"curb": Color(0.65, 0.61, 0.54, 1.0),
				"asphalt": Color(0.17, 0.19, 0.22, 1.0),
				"sheen": Color(0.29, 0.31, 0.35, 1.0),
				"stripe": Color(0.98, 0.90, 0.25, 1.0),
				"curb_width": 30.0,
				"asphalt_width": 23.0,
			},
		},
		{
			"id": "chennai_city",
			"min_m": 1035.0,
			"max_m": 1300.0,
			"roller_wavelength_m": Vector2(6.8, 9.5),
			"roller_p2t_px": Vector2(125.0, 175.0),
			"secondary_wave": {"wavelength_m": 3.5, "p2t_px": 34.0},
			"pothole_depth_px": Vector2(54.0, 62.0),
			"pothole_lip_px": Vector2(36.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {
				FeatureType.ROLLER_TRAIN: 18,
				FeatureType.CREST_AND_DROP: 14,
				FeatureType.WHOOPS: 24,
				FeatureType.POTHOLE_HOP: 0,
				FeatureType.POTHOLE_CLUSTER: 0,
				FeatureType.WASHOUT_DIP: 0,
			},
			"patch_style": "city_patch",
			"palette": {
				"soil_top": Color(0.38, 0.37, 0.39, 1.0),
				"soil_mid": Color(0.28, 0.27, 0.29, 1.0),
				"soil_deep": Color(0.18, 0.18, 0.20, 1.0),
				"verge": Color(0.46, 0.44, 0.41, 1.0),
				"verge_line": Color(0.66, 0.64, 0.58, 1.0),
				"curb": Color(0.60, 0.58, 0.56, 1.0),
				"asphalt": Color(0.15, 0.17, 0.20, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.95, 0.88, 1.0),
				"curb_width": 31.0,
				"asphalt_width": 24.0,
			},
		},
	],
}

const GOA_PROFILE: Dictionary = {
	"state_id": "goa",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(64.0, 94.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 748.0,
	"bridge_end_m": 782.0,
	"bridge_ease_m": 9.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "north_goa",
			"min_m": 0.0,
			"max_m": 310.0,
			"roller_wavelength_m": Vector2(10.0, 13.0),
			"roller_p2t_px": Vector2(128.0, 182.0),
			"secondary_wave": {"wavelength_m": 4.4, "p2t_px": 18.0},
			"pothole_depth_px": Vector2(46.0, 54.0),
			"pothole_lip_px": Vector2(28.0, 38.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 32, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 26, FeatureType.POTHOLE_CLUSTER: 6, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.84, 0.72, 0.46, 1.0),
				"soil_mid": Color(0.49, 0.26, 0.16, 1.0),
				"soil_deep": Color(0.30, 0.16, 0.10, 1.0),
				"verge": Color(0.28, 0.58, 0.27, 1.0),
				"verge_line": Color(0.43, 0.75, 0.35, 1.0),
				"curb": Color(0.76, 0.70, 0.60, 1.0),
				"asphalt": Color(0.20, 0.22, 0.25, 1.0),
				"sheen": Color(0.29, 0.31, 0.35, 1.0),
				"stripe": Color(0.98, 0.98, 0.96, 1.0),
				"curb_width": 26.0,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "central_goa",
			"min_m": 310.0,
			"max_m": 620.0,
			"roller_wavelength_m": Vector2(8.8, 11.8),
			"roller_p2t_px": Vector2(145.0, 208.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(48.0, 58.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.3, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 16, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 12, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.66, 0.35, 0.23, 1.0),
				"soil_mid": Color(0.49, 0.26, 0.16, 1.0),
				"soil_deep": Color(0.30, 0.16, 0.10, 1.0),
				"verge": Color(0.30, 0.56, 0.25, 1.0),
				"verge_line": Color(0.46, 0.72, 0.36, 1.0),
				"curb": Color(0.72, 0.64, 0.54, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.96, 0.90, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "east_goa",
			"min_m": 620.0,
			"max_m": 900.0,
			"roller_wavelength_m": Vector2(7.6, 10.6),
			"roller_p2t_px": Vector2(165.0, 238.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 20, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 16, FeatureType.POTHOLE_HOP: 18, FeatureType.POTHOLE_CLUSTER: 12, FeatureType.WASHOUT_DIP: 12},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.50, 0.30, 0.19, 1.0),
				"soil_mid": Color(0.38, 0.22, 0.14, 1.0),
				"soil_deep": Color(0.25, 0.14, 0.09, 1.0),
				"verge": Color(0.23, 0.50, 0.24, 1.0),
				"verge_line": Color(0.36, 0.68, 0.34, 1.0),
				"curb": Color(0.60, 0.50, 0.40, 1.0),
				"asphalt": Color(0.16, 0.18, 0.21, 1.0),
				"sheen": Color(0.28, 0.32, 0.36, 1.0),
				"stripe": Color(0.98, 0.88, 0.24, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "south_goa",
			"min_m": 900.0,
			"max_m": 1300.0,
			"roller_wavelength_m": Vector2(9.2, 12.2),
			"roller_p2t_px": Vector2(135.0, 192.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 20.0},
			"pothole_depth_px": Vector2(48.0, 58.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 20, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 12, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.89, 0.77, 0.53, 1.0),
				"soil_mid": Color(0.58, 0.36, 0.22, 1.0),
				"soil_deep": Color(0.36, 0.20, 0.13, 1.0),
				"verge": Color(0.34, 0.62, 0.29, 1.0),
				"verge_line": Color(0.50, 0.78, 0.39, 1.0),
				"curb": Color(0.78, 0.70, 0.56, 1.0),
				"asphalt": Color(0.19, 0.20, 0.23, 1.0),
				"sheen": Color(0.30, 0.31, 0.35, 1.0),
				"stripe": Color(0.98, 0.98, 0.95, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
	],
}

const KERALA_PROFILE: Dictionary = {
	"state_id": "kerala",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(66.0, 96.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 665.0,
	"bridge_end_m": 745.0,
	"bridge_ease_m": 9.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "kochi",
			"min_m": 0.0,
			"max_m": 200.0,
			"roller_wavelength_m": Vector2(10.5, 13.5),
			"roller_p2t_px": Vector2(125.0, 178.0),
			"secondary_wave": {"wavelength_m": 4.5, "p2t_px": 0.0},
			"pothole_depth_px": Vector2(46.0, 54.0),
			"pothole_lip_px": Vector2(26.0, 38.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 35, FeatureType.CREST_AND_DROP: 12, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.84, 0.72, 0.48, 1.0),
				"soil_mid": Color(0.46, 0.27, 0.16, 1.0),
				"soil_deep": Color(0.26, 0.15, 0.09, 1.0),
				"verge": Color(0.22, 0.54, 0.25, 1.0),
				"verge_line": Color(0.36, 0.71, 0.33, 1.0),
				"curb": Color(0.72, 0.66, 0.56, 1.0),
				"asphalt": Color(0.19, 0.21, 0.24, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 26.0,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "muvattupuzha",
			"min_m": 200.0,
			"max_m": 400.0,
			"roller_wavelength_m": Vector2(8.8, 11.8),
			"roller_p2t_px": Vector2(145.0, 208.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(48.0, 56.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.3, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 30, FeatureType.CREST_AND_DROP: 20, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "wet_sand",
			"palette": {
				"soil_top": Color(0.54, 0.34, 0.19, 1.0),
				"soil_mid": Color(0.41, 0.23, 0.14, 1.0),
				"soil_deep": Color(0.24, 0.14, 0.09, 1.0),
				"verge": Color(0.22, 0.54, 0.25, 1.0),
				"verge_line": Color(0.36, 0.71, 0.33, 1.0),
				"curb": Color(0.68, 0.62, 0.52, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 26.5,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "kothamangalam",
			"min_m": 400.0,
			"max_m": 600.0,
			"roller_wavelength_m": Vector2(8.2, 11.2),
			"roller_p2t_px": Vector2(155.0, 220.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(50.0, 58.0),
			"pothole_lip_px": Vector2(32.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 16, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.45, 0.29, 0.16, 1.0),
				"soil_mid": Color(0.35, 0.21, 0.13, 1.0),
				"soil_deep": Color(0.22, 0.13, 0.08, 1.0),
				"verge": Color(0.20, 0.50, 0.24, 1.0),
				"verge_line": Color(0.34, 0.67, 0.32, 1.0),
				"curb": Color(0.64, 0.58, 0.48, 1.0),
				"asphalt": Color(0.18, 0.20, 0.22, 1.0),
				"sheen": Color(0.27, 0.29, 0.33, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "neriamangalam",
			"min_m": 600.0,
			"max_m": 800.0,
			"roller_wavelength_m": Vector2(8.6, 11.4),
			"roller_p2t_px": Vector2(150.0, 212.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(50.0, 58.0),
			"pothole_lip_px": Vector2(32.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.41, 0.27, 0.15, 1.0),
				"soil_mid": Color(0.32, 0.20, 0.12, 1.0),
				"soil_deep": Color(0.20, 0.12, 0.08, 1.0),
				"verge": Color(0.18, 0.48, 0.22, 1.0),
				"verge_line": Color(0.33, 0.65, 0.30, 1.0),
				"curb": Color(0.62, 0.56, 0.48, 1.0),
				"asphalt": Color(0.17, 0.19, 0.22, 1.0),
				"sheen": Color(0.29, 0.32, 0.36, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "valara",
			"min_m": 800.0,
			"max_m": 1000.0,
			"roller_wavelength_m": Vector2(7.5, 10.5),
			"roller_p2t_px": Vector2(165.0, 236.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 16, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.36, 0.25, 0.16, 1.0),
				"soil_mid": Color(0.28, 0.19, 0.12, 1.0),
				"soil_deep": Color(0.18, 0.12, 0.08, 1.0),
				"verge": Color(0.17, 0.46, 0.22, 1.0),
				"verge_line": Color(0.32, 0.64, 0.30, 1.0),
				"curb": Color(0.58, 0.54, 0.48, 1.0),
				"asphalt": Color(0.15, 0.17, 0.20, 1.0),
				"sheen": Color(0.29, 0.33, 0.38, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "cheeyappara",
			"min_m": 1000.0,
			"max_m": 1200.0,
			"roller_wavelength_m": Vector2(7.4, 10.2),
			"roller_p2t_px": Vector2(168.0, 240.0),
			"secondary_wave": {"wavelength_m": 3.7, "p2t_px": 30.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 20, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.35, 0.24, 0.16, 1.0),
				"soil_mid": Color(0.28, 0.18, 0.12, 1.0),
				"soil_deep": Color(0.18, 0.12, 0.08, 1.0),
				"verge": Color(0.18, 0.46, 0.22, 1.0),
				"verge_line": Color(0.32, 0.64, 0.30, 1.0),
				"curb": Color(0.58, 0.54, 0.48, 1.0),
				"asphalt": Color(0.15, 0.17, 0.20, 1.0),
				"sheen": Color(0.29, 0.33, 0.38, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "adimali",
			"min_m": 1200.0,
			"max_m": 1400.0,
			"roller_wavelength_m": Vector2(8.2, 11.0),
			"roller_p2t_px": Vector2(155.0, 222.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(52.0, 60.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "patched_tar",
			"palette": {
				"soil_top": Color(0.48, 0.30, 0.16, 1.0),
				"soil_mid": Color(0.36, 0.22, 0.13, 1.0),
				"soil_deep": Color(0.22, 0.14, 0.08, 1.0),
				"verge": Color(0.22, 0.52, 0.24, 1.0),
				"verge_line": Color(0.36, 0.69, 0.33, 1.0),
				"curb": Color(0.64, 0.58, 0.48, 1.0),
				"asphalt": Color(0.17, 0.19, 0.22, 1.0),
				"sheen": Color(0.28, 0.31, 0.35, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "pallivasal",
			"min_m": 1400.0,
			"max_m": 1600.0,
			"roller_wavelength_m": Vector2(7.8, 10.8),
			"roller_p2t_px": Vector2(155.0, 224.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 26.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 20, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "patched_tar",
			"palette": {
				"soil_top": Color(0.43, 0.29, 0.17, 1.0),
				"soil_mid": Color(0.33, 0.21, 0.13, 1.0),
				"soil_deep": Color(0.21, 0.13, 0.08, 1.0),
				"verge": Color(0.20, 0.55, 0.25, 1.0),
				"verge_line": Color(0.34, 0.72, 0.34, 1.0),
				"curb": Color(0.60, 0.56, 0.48, 1.0),
				"asphalt": Color(0.16, 0.18, 0.21, 1.0),
				"sheen": Color(0.30, 0.34, 0.38, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "munnar",
			"min_m": 1600.0,
			"max_m": 2000.0,
			"roller_wavelength_m": Vector2(7.2, 10.0),
			"roller_p2t_px": Vector2(138.0, 195.0),
			"secondary_wave": {"wavelength_m": 3.5, "p2t_px": 30.0},
			"pothole_depth_px": Vector2(54.0, 62.0),
			"pothole_lip_px": Vector2(36.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 22, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "city_patch",
			"palette": {
				"soil_top": Color(0.38, 0.27, 0.17, 1.0),
				"soil_mid": Color(0.30, 0.20, 0.13, 1.0),
				"soil_deep": Color(0.20, 0.13, 0.08, 1.0),
				"verge": Color(0.22, 0.58, 0.26, 1.0),
				"verge_line": Color(0.38, 0.75, 0.36, 1.0),
				"curb": Color(0.60, 0.58, 0.52, 1.0),
				"asphalt": Color(0.16, 0.18, 0.21, 1.0),
				"sheen": Color(0.30, 0.33, 0.37, 1.0),
				"stripe": Color(0.98, 0.94, 0.86, 1.0),
				"curb_width": 29.0,
				"asphalt_width": 22.0,
			},
		},
	],
}

const RAJASTHAN_PROFILE: Dictionary = {
	"state_id": "rajasthan",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(64.0, 95.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 0.0,
	"bridge_end_m": 0.0,
	"bridge_ease_m": 0.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "jaipur",
			"min_m": 0.0,
			"max_m": 200.0,
			"roller_wavelength_m": Vector2(10.0, 13.0),
			"roller_p2t_px": Vector2(130.0, 182.0),
			"secondary_wave": {"wavelength_m": 4.4, "p2t_px": 16.0},
			"pothole_depth_px": Vector2(46.0, 54.0),
			"pothole_lip_px": Vector2(28.0, 38.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 32, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 26, FeatureType.POTHOLE_CLUSTER: 6, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.80, 0.58, 0.38, 1.0),
				"soil_mid": Color(0.56, 0.36, 0.22, 1.0),
				"soil_deep": Color(0.34, 0.21, 0.13, 1.0),
				"verge": Color(0.62, 0.52, 0.32, 1.0),
				"verge_line": Color(0.80, 0.68, 0.44, 1.0),
				"curb": Color(0.76, 0.64, 0.48, 1.0),
				"asphalt": Color(0.20, 0.21, 0.24, 1.0),
				"sheen": Color(0.30, 0.31, 0.34, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "countryside",
			"min_m": 200.0,
			"max_m": 400.0,
			"roller_wavelength_m": Vector2(9.0, 12.0),
			"roller_p2t_px": Vector2(145.0, 206.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(48.0, 56.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.3, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 10, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.73, 0.55, 0.34, 1.0),
				"soil_mid": Color(0.52, 0.36, 0.22, 1.0),
				"soil_deep": Color(0.33, 0.21, 0.13, 1.0),
				"verge": Color(0.60, 0.50, 0.30, 1.0),
				"verge_line": Color(0.78, 0.66, 0.40, 1.0),
				"curb": Color(0.74, 0.62, 0.44, 1.0),
				"asphalt": Color(0.19, 0.20, 0.23, 1.0),
				"sheen": Color(0.29, 0.30, 0.33, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 26.5,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "historic",
			"min_m": 400.0,
			"max_m": 600.0,
			"roller_wavelength_m": Vector2(8.5, 11.5),
			"roller_p2t_px": Vector2(155.0, 220.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(50.0, 58.0),
			"pothole_lip_px": Vector2(32.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 24, FeatureType.WHOOPS: 16, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 12, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.77, 0.58, 0.36, 1.0),
				"soil_mid": Color(0.55, 0.38, 0.22, 1.0),
				"soil_deep": Color(0.35, 0.22, 0.13, 1.0),
				"verge": Color(0.68, 0.54, 0.32, 1.0),
				"verge_line": Color(0.84, 0.68, 0.42, 1.0),
				"curb": Color(0.76, 0.64, 0.46, 1.0),
				"asphalt": Color(0.19, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.29, 0.33, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "desert_transition",
			"min_m": 600.0,
			"max_m": 800.0,
			"roller_wavelength_m": Vector2(8.2, 11.2),
			"roller_p2t_px": Vector2(160.0, 228.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(52.0, 60.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 24, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 18, FeatureType.POTHOLE_CLUSTER: 14, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.86, 0.70, 0.41, 1.0),
				"soil_mid": Color(0.63, 0.45, 0.25, 1.0),
				"soil_deep": Color(0.40, 0.27, 0.15, 1.0),
				"verge": Color(0.84, 0.69, 0.39, 1.0),
				"verge_line": Color(0.94, 0.80, 0.49, 1.0),
				"curb": Color(0.80, 0.68, 0.46, 1.0),
				"asphalt": Color(0.18, 0.19, 0.22, 1.0),
				"sheen": Color(0.28, 0.29, 0.33, 1.0),
				"stripe": Color(0.98, 0.90, 0.30, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "thar_desert",
			"min_m": 800.0,
			"max_m": 1000.0,
			"roller_wavelength_m": Vector2(8.0, 11.2),
			"roller_p2t_px": Vector2(168.0, 240.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 26.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 26, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 16, FeatureType.POTHOLE_CLUSTER: 12, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.84, 0.67, 0.39, 1.0),
				"soil_mid": Color(0.62, 0.44, 0.24, 1.0),
				"soil_deep": Color(0.40, 0.26, 0.14, 1.0),
				"verge": Color(0.86, 0.71, 0.40, 1.0),
				"verge_line": Color(0.96, 0.82, 0.50, 1.0),
				"curb": Color(0.82, 0.70, 0.46, 1.0),
				"asphalt": Color(0.18, 0.19, 0.21, 1.0),
				"sheen": Color(0.28, 0.29, 0.32, 1.0),
				"stripe": Color(0.98, 0.90, 0.30, 1.0),
				"curb_width": 26.0,
				"asphalt_width": 20.0,
			},
		},
		{
			"id": "jaisalmer",
			"min_m": 1000.0,
			"max_m": 1400.0,
			"roller_wavelength_m": Vector2(7.5, 10.5),
			"roller_p2t_px": Vector2(135.0, 190.0),
			"secondary_wave": {"wavelength_m": 3.6, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(36.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 22, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 16, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.89, 0.72, 0.39, 1.0),
				"soil_mid": Color(0.66, 0.47, 0.25, 1.0),
				"soil_deep": Color(0.42, 0.28, 0.15, 1.0),
				"verge": Color(0.90, 0.74, 0.42, 1.0),
				"verge_line": Color(0.98, 0.85, 0.54, 1.0),
				"curb": Color(0.84, 0.72, 0.48, 1.0),
				"asphalt": Color(0.17, 0.18, 0.21, 1.0),
				"sheen": Color(0.28, 0.29, 0.32, 1.0),
				"stripe": Color(0.98, 0.94, 0.82, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 21.0,
			},
		},
	],
}

const GUJARAT_PROFILE: Dictionary = {
	"state_id": "gujarat",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(64.0, 94.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 0.0,
	"bridge_end_m": 0.0,
	"bridge_ease_m": 0.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "ahmedabad",
			"min_m": 0.0,
			"max_m": 220.0,
			"roller_wavelength_m": Vector2(9.5, 12.5),
			"roller_p2t_px": Vector2(130.0, 180.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 18.0},
			"pothole_depth_px": Vector2(46.0, 54.0),
			"pothole_lip_px": Vector2(28.0, 38.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 32, FeatureType.CREST_AND_DROP: 16, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 26, FeatureType.POTHOLE_CLUSTER: 8, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.64, 0.50, 0.36, 1.0),
				"soil_mid": Color(0.49, 0.37, 0.27, 1.0),
				"soil_deep": Color(0.32, 0.24, 0.18, 1.0),
				"verge": Color(0.56, 0.54, 0.32, 1.0),
				"verge_line": Color(0.72, 0.66, 0.44, 1.0),
				"curb": Color(0.68, 0.62, 0.52, 1.0),
				"asphalt": Color(0.19, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.96, 0.90, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "heritage",
			"min_m": 220.0,
			"max_m": 480.0,
			"roller_wavelength_m": Vector2(8.8, 11.8),
			"roller_p2t_px": Vector2(148.0, 210.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(48.0, 56.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.3, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 28, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 22, FeatureType.POTHOLE_CLUSTER: 10, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.56, 0.54, 0.30, 1.0),
				"soil_mid": Color(0.45, 0.38, 0.24, 1.0),
				"soil_deep": Color(0.29, 0.23, 0.16, 1.0),
				"verge": Color(0.46, 0.58, 0.26, 1.0),
				"verge_line": Color(0.66, 0.72, 0.38, 1.0),
				"curb": Color(0.66, 0.60, 0.48, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 26.5,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "saurashtra",
			"min_m": 480.0,
			"max_m": 760.0,
			"roller_wavelength_m": Vector2(8.4, 11.4),
			"roller_p2t_px": Vector2(155.0, 222.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(50.0, 58.0),
			"pothole_lip_px": Vector2(32.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 22, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 20, FeatureType.POTHOLE_CLUSTER: 14, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.72, 0.54, 0.34, 1.0),
				"soil_mid": Color(0.55, 0.39, 0.25, 1.0),
				"soil_deep": Color(0.36, 0.24, 0.16, 1.0),
				"verge": Color(0.68, 0.52, 0.32, 1.0),
				"verge_line": Color(0.84, 0.66, 0.42, 1.0),
				"curb": Color(0.74, 0.64, 0.48, 1.0),
				"asphalt": Color(0.18, 0.20, 0.22, 1.0),
				"sheen": Color(0.28, 0.30, 0.33, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 20.5,
			},
		},
		{
			"id": "kutch_approach",
			"min_m": 760.0,
			"max_m": 940.0,
			"roller_wavelength_m": Vector2(7.8, 10.6),
			"roller_p2t_px": Vector2(150.0, 218.0),
			"secondary_wave": {"wavelength_m": 3.7, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 20, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 18, FeatureType.POTHOLE_CLUSTER: 14, FeatureType.WASHOUT_DIP: 12},
			"patch_style": "patched_tar",
			"palette": {
				"soil_top": Color(0.82, 0.80, 0.74, 1.0),
				"soil_mid": Color(0.62, 0.58, 0.52, 1.0),
				"soil_deep": Color(0.42, 0.38, 0.34, 1.0),
				"verge": Color(0.86, 0.86, 0.82, 1.0),
				"verge_line": Color(0.95, 0.96, 0.94, 1.0),
				"curb": Color(0.74, 0.72, 0.68, 1.0),
				"asphalt": Color(0.16, 0.18, 0.21, 1.0),
				"sheen": Color(0.32, 0.36, 0.42, 1.0),
				"stripe": Color(0.98, 0.98, 0.94, 1.0),
				"curb_width": 27.0,
				"asphalt_width": 21.0,
			},
		},
		{
			"id": "rann_of_kutch",
			"min_m": 940.0,
			"max_m": 1300.0,
			"roller_wavelength_m": Vector2(8.2, 11.0),
			"roller_p2t_px": Vector2(135.0, 192.0),
			"secondary_wave": {"wavelength_m": 3.6, "p2t_px": 26.0},
			"pothole_depth_px": Vector2(52.0, 60.0),
			"pothole_lip_px": Vector2(34.0, 46.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 22, FeatureType.POTHOLE_HOP: 20, FeatureType.POTHOLE_CLUSTER: 14, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "sand_edge",
			"palette": {
				"soil_top": Color(0.91, 0.92, 0.94, 1.0),
				"soil_mid": Color(0.74, 0.74, 0.76, 1.0),
				"soil_deep": Color(0.52, 0.52, 0.55, 1.0),
				"verge": Color(0.96, 0.97, 0.99, 1.0),
				"verge_line": Color(1.0, 0.98, 0.94, 1.0),
				"curb": Color(0.84, 0.85, 0.88, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.32, 0.34, 0.38, 1.0),
				"stripe": Color(0.98, 0.98, 0.96, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.5,
			},
		},
	],
}

const TELANGANA_PROFILE: Dictionary = {
	"state_id": "telangana",
	"max_slope_deg": 32.0,
	"max_launch_slope_deg": 40.0,
	"zone_blend_m": 10.0,
	"section_len_m": Vector2(62.0, 92.0),
	"final_rest_m": 80.0,
	"start_flat_m": 20.0,
	"bridge_start_m": 0.0,
	"bridge_end_m": 0.0,
	"bridge_ease_m": 0.0,
	"finish_flat_m": 24.0,
	"calm_pad_landmark_m": 12.0,
	"calm_pad_checkpoint_m": 14.0,
	"calm_pad_prop_m": 4.2,
	"calm_pad_sign_m": 3.2,
	"feature_obstacle_buffer_m": 5.5,
	"pothole_warning_lead_m": Vector2(25.0, 40.0),
	"zones": [
		{
			"id": "old_hyderabad",
			"min_m": 0.0,
			"max_m": 225.0,
			"roller_wavelength_m": Vector2(9.2, 12.2),
			"roller_p2t_px": Vector2(125.0, 178.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 20.0},
			"pothole_depth_px": Vector2(46.0, 54.0),
			"pothole_lip_px": Vector2(28.0, 40.0),
			"pothole_down_m": Vector2(2.2, 2.7),
			"pothole_bottom_m": Vector2(1.3, 1.7),
			"pothole_lip_m": 1.6,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 32, FeatureType.CREST_AND_DROP: 16, FeatureType.WHOOPS: 20, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "cracked_rim",
			"palette": {
				"soil_top": Color(0.58, 0.50, 0.43, 1.0),
				"soil_mid": Color(0.39, 0.34, 0.30, 1.0),
				"soil_deep": Color(0.24, 0.21, 0.19, 1.0),
				"verge": Color(0.56, 0.50, 0.43, 1.0),
				"verge_line": Color(0.74, 0.68, 0.58, 1.0),
				"curb": Color(0.68, 0.64, 0.58, 1.0),
				"asphalt": Color(0.18, 0.20, 0.23, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 22.0,
			},
		},
		{
			"id": "city_heritage",
			"min_m": 225.0,
			"max_m": 430.0,
			"roller_wavelength_m": Vector2(8.5, 11.5),
			"roller_p2t_px": Vector2(140.0, 198.0),
			"secondary_wave": {"wavelength_m": 4.0, "p2t_px": 24.0},
			"pothole_depth_px": Vector2(48.0, 58.0),
			"pothole_lip_px": Vector2(30.0, 42.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 26, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 22, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "patched_tar",
			"palette": {
				"soil_top": Color(0.54, 0.48, 0.44, 1.0),
				"soil_mid": Color(0.38, 0.33, 0.30, 1.0),
				"soil_deep": Color(0.23, 0.20, 0.19, 1.0),
				"verge": Color(0.52, 0.48, 0.43, 1.0),
				"verge_line": Color(0.70, 0.66, 0.58, 1.0),
				"curb": Color(0.68, 0.65, 0.60, 1.0),
				"asphalt": Color(0.17, 0.19, 0.22, 1.0),
				"sheen": Color(0.28, 0.30, 0.34, 1.0),
				"stripe": Color(0.98, 0.96, 0.90, 1.0),
				"curb_width": 29.0,
				"asphalt_width": 22.5,
			},
		},
		{
			"id": "hussain_sagar",
			"min_m": 430.0,
			"max_m": 685.0,
			"roller_wavelength_m": Vector2(8.8, 11.8),
			"roller_p2t_px": Vector2(140.0, 202.0),
			"secondary_wave": {"wavelength_m": 4.2, "p2t_px": 22.0},
			"pothole_depth_px": Vector2(48.0, 58.0),
			"pothole_lip_px": Vector2(30.0, 44.0),
			"pothole_down_m": Vector2(2.1, 2.6),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.55,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 30, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 20, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "city_patch",
			"palette": {
				"soil_top": Color(0.50, 0.52, 0.54, 1.0),
				"soil_mid": Color(0.36, 0.37, 0.39, 1.0),
				"soil_deep": Color(0.22, 0.23, 0.25, 1.0),
				"verge": Color(0.46, 0.54, 0.44, 1.0),
				"verge_line": Color(0.68, 0.72, 0.62, 1.0),
				"curb": Color(0.70, 0.70, 0.68, 1.0),
				"asphalt": Color(0.16, 0.18, 0.21, 1.0),
				"sheen": Color(0.28, 0.31, 0.35, 1.0),
				"stripe": Color(0.98, 0.98, 0.96, 1.0),
				"curb_width": 30.0,
				"asphalt_width": 23.0,
			},
		},
		{
			"id": "golconda_heritage",
			"min_m": 685.0,
			"max_m": 900.0,
			"roller_wavelength_m": Vector2(7.8, 10.6),
			"roller_p2t_px": Vector2(155.0, 222.0),
			"secondary_wave": {"wavelength_m": 3.8, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(34.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 24, FeatureType.WHOOPS: 18, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "clay_rim",
			"palette": {
				"soil_top": Color(0.56, 0.46, 0.39, 1.0),
				"soil_mid": Color(0.39, 0.32, 0.27, 1.0),
				"soil_deep": Color(0.24, 0.20, 0.17, 1.0),
				"verge": Color(0.52, 0.45, 0.37, 1.0),
				"verge_line": Color(0.72, 0.64, 0.54, 1.0),
				"curb": Color(0.66, 0.60, 0.54, 1.0),
				"asphalt": Color(0.17, 0.18, 0.21, 1.0),
				"sheen": Color(0.27, 0.29, 0.33, 1.0),
				"stripe": Color(0.98, 0.87, 0.22, 1.0),
				"curb_width": 28.0,
				"asphalt_width": 21.5,
			},
		},
		{
			"id": "golconda_destination",
			"min_m": 900.0,
			"max_m": 1200.0,
			"roller_wavelength_m": Vector2(7.2, 10.0),
			"roller_p2t_px": Vector2(130.0, 185.0),
			"secondary_wave": {"wavelength_m": 3.5, "p2t_px": 28.0},
			"pothole_depth_px": Vector2(52.0, 62.0),
			"pothole_lip_px": Vector2(36.0, 48.0),
			"pothole_down_m": Vector2(2.0, 2.5),
			"pothole_bottom_m": Vector2(1.2, 1.6),
			"pothole_lip_m": 1.5,
			"feature_weights": {FeatureType.ROLLER_TRAIN: 22, FeatureType.CREST_AND_DROP: 18, FeatureType.WHOOPS: 22, FeatureType.POTHOLE_HOP: 0, FeatureType.POTHOLE_CLUSTER: 0, FeatureType.WASHOUT_DIP: 0},
			"patch_style": "city_patch",
			"palette": {
				"soil_top": Color(0.52, 0.43, 0.36, 1.0),
				"soil_mid": Color(0.37, 0.30, 0.26, 1.0),
				"soil_deep": Color(0.23, 0.19, 0.17, 1.0),
				"verge": Color(0.49, 0.43, 0.36, 1.0),
				"verge_line": Color(0.68, 0.62, 0.52, 1.0),
				"curb": Color(0.64, 0.59, 0.53, 1.0),
				"asphalt": Color(0.16, 0.17, 0.20, 1.0),
				"sheen": Color(0.27, 0.29, 0.33, 1.0),
				"stripe": Color(0.98, 0.94, 0.86, 1.0),
				"curb_width": 29.0,
				"asphalt_width": 22.0,
			},
		},
	],
}

static func has_profile(state_id: String) -> bool:
	return state_id in ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]

## Per-state fuel burn and pickup economy table (units: burn in fuel/sec while accelerating;
## distances in meters along route). Tamil Nadu uses designed cluster placement for Fuel & Nitro.
const STATE_RESOURCE_PROFILES: Dictionary = {
	"tamil_nadu": {
		"fuel_burn_per_sec": 1.68, # Continuous + throttle + late-route progression (~255 fuel over 1200m)
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(118.0, 148.0),
			Vector2(228.0, 260.0),
			Vector2(388.0, 428.0),
			Vector2(560.0, 610.0),
			Vector2(752.0, 804.0),
			Vector2(960.0, 1020.0),
		],
		"nitro_target_bands_m": [
			Vector2(92.0, 118.0),
			Vector2(202.0, 232.0),
			Vector2(435.0, 468.0),
			Vector2(645.0, 682.0),
			Vector2(862.0, 910.0),
		],
	},
	"goa": {
		"fuel_burn_per_sec": 1.72,
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(112.0, 148.0),
			Vector2(258.0, 304.0),
			Vector2(448.0, 495.0),
			Vector2(624.0, 672.0),
			Vector2(808.0, 858.0),
			Vector2(982.0, 1038.0),
		],
		"nitro_target_bands_m": [
			Vector2(155.0, 190.0),
			Vector2(360.0, 405.0),
			Vector2(558.0, 605.0),
			Vector2(884.0, 935.0),
		],
	},
	"kerala": {
		"fuel_burn_per_sec": 1.56,
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(115.0, 150.0),
			Vector2(275.0, 322.0),
			Vector2(462.0, 512.0),
			Vector2(665.0, 718.0),
			Vector2(855.0, 908.0),
			Vector2(1045.0, 1102.0),
			Vector2(1240.0, 1296.0),
			Vector2(1425.0, 1482.0),
			Vector2(1595.0, 1652.0),
		],
		"nitro_target_bands_m": [
			Vector2(160.0, 198.0),
			Vector2(522.0, 568.0),
			Vector2(775.0, 822.0),
			Vector2(1135.0, 1188.0),
			Vector2(1495.0, 1545.0),
		],
	},
	"rajasthan": {
		"fuel_burn_per_sec": 1.65,
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(115.0, 150.0),
			Vector2(262.0, 308.0),
			Vector2(455.0, 502.0),
			Vector2(632.0, 680.0),
			Vector2(818.0, 868.0),
			Vector2(988.0, 1044.0),
		],
		"nitro_target_bands_m": [
			Vector2(155.0, 192.0),
			Vector2(365.0, 410.0),
			Vector2(568.0, 615.0),
			Vector2(888.0, 938.0),
		],
	},
	"gujarat": {
		"fuel_burn_per_sec": 1.68,
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(112.0, 146.0),
			Vector2(248.0, 294.0),
			Vector2(428.0, 474.0),
			Vector2(598.0, 646.0),
			Vector2(768.0, 816.0),
			Vector2(932.0, 984.0),
		],
		"nitro_target_bands_m": [
			Vector2(150.0, 186.0),
			Vector2(345.0, 390.0),
			Vector2(538.0, 585.0),
			Vector2(838.0, 888.0),
		],
	},
	"telangana": {
		"fuel_burn_per_sec": 1.72,
		"fuel_can_amount": 32.0,
		"nitro_max": 50.0,
		"nitro_refill_amount": 25.0,
		"fuel_target_bands_m": [
			Vector2(110.0, 144.0),
			Vector2(248.0, 294.0),
			Vector2(432.0, 480.0),
			Vector2(622.0, 670.0),
			Vector2(802.0, 855.0),
		],
		"nitro_target_bands_m": [
			Vector2(150.0, 186.0),
			Vector2(345.0, 390.0),
			Vector2(544.0, 590.0),
			Vector2(738.0, 785.0),
		],
	},
}

static func get_resource_profile(state_id: String) -> Dictionary:
	return STATE_RESOURCE_PROFILES.get(state_id, {"fuel_burn_per_sec": 1.30, "fuel_can_amount": 35.0, "nitro_max": 50.0, "nitro_refill_amount": 25.0})

static func get_fuel_burn_rate(state_id: String) -> float:
	return float(get_resource_profile(state_id).get("fuel_burn_per_sec", 0.0))

static func get_state_profile(state_id: String) -> Dictionary:
	match state_id:
		"tamil_nadu":
			return TAMIL_NADU_PROFILE
		"goa":
			return GOA_PROFILE
		"kerala":
			return KERALA_PROFILE
		"rajasthan":
			return RAJASTHAN_PROFILE
		"gujarat":
			return GUJARAT_PROFILE
		"telangana":
			return TELANGANA_PROFILE
		_:
			return {}

static func get_zone_index(profile: Dictionary, dist_m: float) -> int:
	var zones: Array = profile.get("zones", [])
	for i in range(zones.size()):
		if dist_m < float(zones[i]["max_m"]):
			return i
	return maxi(0, zones.size() - 1)

static func get_zone_blend(profile: Dictionary, dist_m: float) -> Dictionary:
	var zones: Array = profile.get("zones", [])
	if zones.is_empty():
		return {"a": 0, "b": 0, "t": 0.0}
	var half_b: float = float(profile.get("zone_blend_m", 10.0)) * 0.5
	var n := zones.size()
	for i in range(n - 1):
		var boundary: float = float(zones[i]["max_m"])
		if dist_m <= boundary + half_b:
			if dist_m < boundary - half_b:
				return {"a": i, "b": i, "t": 0.0}
			var t := smoothstep(boundary - half_b, boundary + half_b, dist_m)
			return {"a": i, "b": i + 1, "t": t}
	return {"a": n - 1, "b": n - 1, "t": 0.0}

static func eval_palette_at(profile: Dictionary, dist_m: float) -> Dictionary:
	var zones: Array = profile.get("zones", [])
	if zones.is_empty():
		return {}
	var b := get_zone_blend(profile, dist_m)
	var pa: Dictionary = zones[int(b["a"])]["palette"]
	var t: float = float(b["t"])
	if t <= 0.0001 or int(b["b"]) == int(b["a"]):
		return pa.duplicate()
	var pb: Dictionary = zones[int(b["b"])]["palette"]
	return {
		"soil_top": (pa["soil_top"] as Color).lerp(pb["soil_top"], t),
		"soil_mid": (pa["soil_mid"] as Color).lerp(pb["soil_mid"], t),
		"soil_deep": (pa["soil_deep"] as Color).lerp(pb["soil_deep"], t),
		"verge": (pa["verge"] as Color).lerp(pb["verge"], t),
		"verge_line": (pa["verge_line"] as Color).lerp(pb["verge_line"], t),
		"curb": (pa["curb"] as Color).lerp(pb["curb"], t),
		"asphalt": (pa["asphalt"] as Color).lerp(pb["asphalt"], t),
		"sheen": (pa["sheen"] as Color).lerp(pb["sheen"], t),
		"stripe": (pa["stripe"] as Color).lerp(pb["stripe"], t),
		"curb_width": lerpf(float(pa["curb_width"]), float(pb["curb_width"]), t),
		"asphalt_width": lerpf(float(pa["asphalt_width"]), float(pb["asphalt_width"]), t),
	}

## Plans deterministic 60-100m sections (CALM -> BUILD -> FEATURE -> REST) across the route.
## Every FEATURE is placed strictly inside an open gap outside protected spans (bridges/landmarks/checkpoints).
## Returns {"sections": Array[Dictionary], "potholes": Array[Dictionary], "feature_spans": Array[Vector2]}
static func generate_rhythm_plan(
	profile: Dictionary,
	total_m: float,
	protected_spans_px: Array[Vector2],
	run_seed: int
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run_seed) + hash(String(profile.get("state_id", ""))) + 901

	var start_m := float(profile.get("start_flat_m", 20.0))
	var b_start_m := float(profile.get("bridge_start_m", 0.0))
	var bridge_end_m := float(profile.get("bridge_end_m", 0.0)) + float(profile.get("bridge_ease_m", 9.0))
	# Only skip opening bridge when it starts near the 0m apron (Tamil Nadu 25-85m);
	# mid-route bridges (Goa 748-782m, Kerala 665-745m) are excluded via protected_spans_px.
	var active_start_m := maxf(start_m + 6.0, bridge_end_m + 2.0) if (b_start_m > 0.0 and b_start_m <= 120.0) else start_m + 6.0
	var active_end_m := maxf(active_start_m + 40.0, total_m - float(profile.get("final_rest_m", 80.0)))
	var sec_rng: Vector2 = profile.get("section_len_m", Vector2(65.0, 96.0))

	# Collect contiguous non-protected spans (in metres) where features can cleanly execute
	var open_gaps_m: Array[Vector2] = _collect_open_m(active_start_m, active_end_m, protected_spans_px)

	var sections: Array[Dictionary] = []
	var potholes: Array[Dictionary] = []
	var feature_spans: Array[Vector2] = []

	# Leading opening + bridge rest section
	sections.append({
		"index": 0,
		"min_m": 0.0,
		"max_m": active_start_m,
		"phase_mode": "PROTECTED_BRIDGE",
		"zone_id": String(profile["zones"][0]["id"]),
		"calm_m": [0.0, start_m],
		"build_m": [0.0, 0.0],
		"feature_m": [0.0, 0.0],
		"rest_m": [start_m, active_start_m],
		"feature_type": -1,
		"feature_name": "BRIDGE_START" if (b_start_m > 0.0 and b_start_m <= 120.0) else "START_APRON",
		"roller_lambda_m": 12.0,
		"roller_amp_px": 0.0,
		"sec_amp_px": 0.0,
		"feature_cfg": {},
	})

	var cursor_m := active_start_m
	var last_hard := false
	var last_feat := -1
	var pothole_sec_cnt := 0
	var sec_idx := 1

	while cursor_m < active_end_m - 18.0:
		var remaining := active_end_m - cursor_m
		var sec_len := remaining if remaining <= sec_rng.y * 1.15 else rng.randf_range(sec_rng.x, minf(sec_rng.y, remaining - 45.0))
		sec_len = maxf(45.0, minf(sec_len, remaining))
		var sec_start := cursor_m
		var sec_end := cursor_m + sec_len
		var mid_m := (sec_start + sec_end) * 0.5
		var z_idx := get_zone_index(profile, mid_m)
		var zone: Dictionary = profile["zones"][z_idx]
		var progress := clampf(mid_m / maxf(1.0, active_end_m), 0.0, 1.0)

		var calm_len := rng.randf_range(8.5, 11.5)
		var rest_len := rng.randf_range(9.0, 12.5)
		if sec_start + calm_len >= sec_end - rest_len - 18.0:
			calm_len = 8.0
			rest_len = 9.0

		# Choose feature type honoring "never two hard features in a row" and >= 3 pothole sections per route (except NO_POTHOLE_STATES)
		var allow_potholes := not (String(profile.get("state_id", "")) in NO_POTHOLE_STATES)
		var need_pothole := allow_potholes and ((pothole_sec_cnt == 0 and progress > 0.25) or (pothole_sec_cnt < 3 and remaining < 320.0))
		var feat_type := FeatureType.POTHOLE_HOP if need_pothole else _pick_feature(rng, zone.get("feature_weights", {}), last_hard, last_feat)

		# Find best open gap >= 16m inside [sec_start + calm_len, sec_end - rest_len] (or whole section)
		var feat_start := -1.0
		var feat_end := -1.0
		var search_lo := sec_start + calm_len
		var search_hi := sec_end - rest_len
		var chosen_gap := Vector2.ZERO
		for g in open_gaps_m:
			var lo := maxf(g.x, search_lo)
			var hi := minf(g.y, search_hi)
			if hi - lo >= 18.0 and (hi - lo) > (chosen_gap.y - chosen_gap.x):
				chosen_gap = Vector2(lo, hi)
		# Fallback widen search to anywhere inside section outside landmarks/checkpoints
		if chosen_gap.y - chosen_gap.x < 16.0:
			for g in open_gaps_m:
				var lo2 := maxf(g.x, sec_start + 6.0)
				var hi2 := minf(g.y, sec_end - 6.0)
				if hi2 - lo2 >= 15.0 and (hi2 - lo2) > (chosen_gap.y - chosen_gap.x):
					chosen_gap = Vector2(lo2, hi2)

		var gap_len := chosen_gap.y - chosen_gap.x
		var feat_cfg: Dictionary = {}
		if gap_len >= 15.0:
			# Adapt feature if gap is tight for a huge roller train or cluster
			if feat_type == FeatureType.POTHOLE_CLUSTER and gap_len < 24.0:
				feat_type = FeatureType.POTHOLE_HOP if allow_potholes else FeatureType.WHOOPS
			elif feat_type == FeatureType.ROLLER_TRAIN and gap_len < 22.0:
				if allow_potholes:
					feat_type = FeatureType.WHOOPS if progress > 0.35 else FeatureType.POTHOLE_HOP
				else:
					feat_type = FeatureType.WHOOPS
			var desired_len := _desired_feature_len_m(rng, feat_type, gap_len)
			var slack := maxf(0.0, gap_len - desired_len)
			feat_start = chosen_gap.x + slack * rng.randf_range(0.20, 0.55)
			feat_end = feat_start + desired_len
			feat_cfg = _build_feature_cfg(rng, zone, feat_type, feat_start, feat_end, progress)
			last_hard = feat_type in HARD_FEATURES
			last_feat = feat_type
		else:
			# Never overlap protected landmark/checkpoint spans with a feature when gap < 15m;
			# keep section smoothly rolling in BUILD while landmarks retain full calm pads.
			feat_type = -1
			feat_start = sec_end - rest_len
			feat_end = feat_start
			feat_cfg = {}
			last_hard = false

		var wl_rng: Vector2 = zone.get("roller_wavelength_m", Vector2(8.0, 12.0))
		var p2t_rng: Vector2 = zone.get("roller_p2t_px", Vector2(140.0, 220.0))
		var sec_wave: Dictionary = zone.get("secondary_wave", {"wavelength_m": 4.2, "p2t_px": 0.0})
		# Gentle difficulty ramp across route while keeping hills unmistakably tall
		var diff_scale := lerpf(0.86, 1.06, progress)
		var roller_amp_px := clampf(rng.randf_range(p2t_rng.x, p2t_rng.y) * 0.5 * diff_scale, 60.0, 175.0)
		var roller_lambda_m := rng.randf_range(wl_rng.x, wl_rng.y)
		# Keep natural roller slope <= 31.5 deg before pad clamping
		var max_safe_amp := (tan(deg_to_rad(31.2)) * (roller_lambda_m * PX_PER_M)) / TAU
		roller_amp_px = minf(roller_amp_px, max_safe_amp)

		var calm_end := minf(sec_start + calm_len, feat_start - 1.5) if feat_type != -1 else minf(sec_start + calm_len, feat_start)
		calm_end = maxf(sec_start, calm_end)
		var build_start := calm_end
		var build_end := feat_start
		var rest_start := minf(sec_end, feat_end + 1.5) if feat_type != -1 else feat_end
		var rest_end := sec_end

		var sec_dict := {
			"index": sec_idx,
			"min_m": snappedf(sec_start, 0.1),
			"max_m": snappedf(sec_end, 0.1),
			"phase_mode": "RHYTHM",
			"zone_id": String(zone["id"]),
			"calm_m": [snappedf(sec_start, 0.1), snappedf(calm_end, 0.1)],
			"build_m": [snappedf(build_start, 0.1), snappedf(build_end, 0.1)],
			"feature_m": [snappedf(feat_start, 0.1), snappedf(feat_end, 0.1)],
			"rest_m": [snappedf(rest_start, 0.1), snappedf(rest_end, 0.1)],
			"feature_type": feat_type,
			"feature_name": "ROLLERS_ONLY" if feat_type == -1 else FEATURE_NAMES.get(feat_type, "ROLLER_TRAIN"),
			"roller_lambda_m": snappedf(roller_lambda_m, 0.05),
			"roller_amp_px": snappedf(roller_amp_px, 0.1),
			"roller_phase": rng.randf_range(0.0, TAU),
			"sec_lambda_m": float(sec_wave.get("wavelength_m", 4.2)),
			"sec_amp_px": float(sec_wave.get("p2t_px", 0.0)) * 0.5,
			"patch_style": String(zone.get("patch_style", "cracked_rim")),
			"feature_cfg": feat_cfg,
		}
		sections.append(sec_dict)

		if feat_end > feat_start + 1.0:
			feature_spans.append(Vector2(feat_start * PX_PER_M, feat_end * PX_PER_M))

		# Register potholes belonging to POTHOLE_HOP, POTHOLE_CLUSTER, or WASHOUT_DIP
		var hole_list: Array = feat_cfg.get("holes", [])
		if not hole_list.is_empty():
			pothole_sec_cnt += 1
		for hole in hole_list:
			var hd: Dictionary = (hole as Dictionary).duplicate()
			hd["section_index"] = sec_idx
			hd["zone_id"] = String(zone["id"])
			hd["patch_style"] = String(zone.get("patch_style", "cracked_rim"))
			potholes.append(hd)

		cursor_m = sec_end
		sec_idx += 1

	# Final 80 m REST section leading cleanly to finish arch
	sections.append({
		"index": sec_idx,
		"min_m": snappedf(cursor_m, 0.1),
		"max_m": snappedf(total_m, 0.1),
		"phase_mode": "FINAL_REST",
		"zone_id": String(profile["zones"][profile["zones"].size() - 1]["id"]),
		"calm_m": [snappedf(total_m - float(profile.get("finish_flat_m", 24.0)), 0.1), snappedf(total_m, 0.1)],
		"build_m": [0.0, 0.0],
		"feature_m": [0.0, 0.0],
		"rest_m": [snappedf(cursor_m, 0.1), snappedf(total_m, 0.1)],
		"feature_type": -1,
		"feature_name": "FINAL_REST",
		"roller_lambda_m": 9.0,
		"roller_amp_px": 60.0,
		"roller_phase": 0.4,
		"sec_lambda_m": 4.0,
		"sec_amp_px": 0.0,
		"patch_style": String(profile["zones"][profile["zones"].size() - 1].get("patch_style", "city_patch")),
		"feature_cfg": {},
	})

	return {
		"sections": sections,
		"potholes": potholes,
		"feature_spans": feature_spans,
	}

static func _collect_open_m(min_m: float, max_m: float, protected_px: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var cur := min_m
	for sp in protected_px:
		var sx := sp.x * 0.01
		var sy := sp.y * 0.01
		if sy <= min_m:
			continue
		if sx >= max_m:
			break
		if sx > cur:
			out.append(Vector2(cur, minf(sx, max_m)))
		cur = maxf(cur, sy)
	if cur < max_m:
		out.append(Vector2(cur, max_m))
	return out

static func _pick_feature(rng: RandomNumberGenerator, weights: Dictionary, last_hard: bool, last_feat: int) -> int:
	var entries: Array[Array] = []
	var total_w := 0
	for ft_key in weights.keys():
		var ft := int(ft_key)
		var w := int(weights[ft_key])
		if w <= 0:
			continue
		if last_hard and ft in HARD_FEATURES:
			continue
		if ft == last_feat and weights.size() > 2:
			w = maxi(1, w / 3)
		entries.append([ft, w])
		total_w += w
	if total_w <= 0:
		return FeatureType.ROLLER_TRAIN
	var roll := rng.randi_range(0, total_w - 1)
	var acc := 0
	for e in entries:
		acc += int(e[1])
		if roll < acc:
			return int(e[0])
	return int(entries[0][0])

static func _desired_feature_len_m(rng: RandomNumberGenerator, ft: int, max_gap_m: float) -> float:
	match ft:
		FeatureType.ROLLER_TRAIN:
			return minf(max_gap_m, rng.randf_range(26.0, 42.0))
		FeatureType.CREST_AND_DROP:
			return minf(max_gap_m, rng.randf_range(19.0, 24.0))
		FeatureType.WHOOPS:
			return minf(max_gap_m, rng.randf_range(16.5, 22.0))
		FeatureType.POTHOLE_HOP:
			return minf(max_gap_m, rng.randf_range(13.0, 15.5))
		FeatureType.POTHOLE_CLUSTER:
			return minf(max_gap_m, rng.randf_range(24.0, 32.0))
		FeatureType.WASHOUT_DIP:
			return minf(max_gap_m, rng.randf_range(15.0, 18.0))
		_:
			return minf(max_gap_m, 22.0)

static func _build_feature_cfg(
	rng: RandomNumberGenerator,
	zone: Dictionary,
	ft: int,
	start_m: float,
	end_m: float,
	progress: float
) -> Dictionary:
	var span_m := maxf(8.0, end_m - start_m)
	var start_x := start_m * PX_PER_M
	var end_x := end_m * PX_PER_M
	var scale_amp := lerpf(0.90, 1.08, progress)

	match ft:
		FeatureType.ROLLER_TRAIN:
			var hills := clampi(int(roundf(span_m / rng.randf_range(8.2, 9.8))), 3, 6)
			var lam_px := (span_m * PX_PER_M) / float(hills)
			var desired_amp := rng.randf_range(85.0, 138.0) * scale_amp # 170-276px peak to trough
			var safe_amp := (tan(deg_to_rad(31.5)) * lam_px) / TAU
			return {
				"hills": hills,
				"lambda_px": lam_px,
				"amp_px": minf(desired_amp, safe_amp),
				"holes": [],
			}

		FeatureType.CREST_AND_DROP:
			var flat_end_m := 5.5
			var climb_frac := 0.56
			var usable := maxf(9.0, span_m - flat_end_m)
			var climb_len := usable * climb_frac * PX_PER_M
			var drop_len := usable * (1.0 - climb_frac) * PX_PER_M
			var height_px := minf(rng.randf_range(160.0, 235.0) * scale_amp, drop_len * 0.42)
			return {
				"climb_x0": start_x,
				"crest_x": start_x + climb_len,
				"drop_x1": start_x + climb_len + drop_len,
				"land_x1": end_x,
				"crest_height_px": height_px,
				"holes": [],
			}

		FeatureType.WHOOPS:
			var bumps := clampi(int(roundf(span_m / 4.8)), 3, 4)
			var lam_px := (span_m * PX_PER_M) / float(bumps)
			var desired_amp := rng.randf_range(34.0, 56.0) * scale_amp # 68-112px peak to trough
			var safe_amp := (tan(deg_to_rad(31.0)) * lam_px) / TAU
			return {
				"bumps": bumps,
				"lambda_px": lam_px,
				"amp_px": minf(desired_amp, safe_amp),
				"holes": [],
			}

		FeatureType.POTHOLE_HOP:
			var h_cfg := _make_single_pothole(rng, zone, start_x + 300.0, end_x - 300.0)
			return {"holes": [h_cfg]}

		FeatureType.POTHOLE_CLUSTER:
			var holes: Array[Dictionary] = []
			var inner_start := start_x + 260.0
			var inner_end := end_x - 260.0
			var inner_w := inner_end - inner_start
			var count := 3 if inner_w >= 2100.0 else 2
			var slot_w := inner_w / float(count)
			for i in range(count):
				var sx0 := inner_start + float(i) * slot_w + 40.0
				var sx1 := inner_start + float(i + 1) * slot_w - 40.0
				holes.append(_make_single_pothole(rng, zone, sx0, sx1))
			return {"holes": holes, "mini_amp_px": 24.0}

		FeatureType.WASHOUT_DIP:
			var core_w := clampf(span_m * PX_PER_M - 560.0, 600.0, 900.0)
			var center_x := (start_x + end_x) * 0.5
			var x0 := center_x - core_w * 0.5
			var down_w := core_w * 0.36
			var bot_w := core_w * 0.24
			var up_w := core_w * 0.24
			var tail_w := core_w * 0.16
			var depth_px := rng.randf_range(105.0, 145.0)
			var lip_h := rng.randf_range(24.0, 38.0)
			var hole := {
				"kind": "washout",
				"x_start": x0,
				"x_bot_start": x0 + down_w,
				"x_bot_end": x0 + down_w + bot_w,
				"x": x0 + down_w + bot_w * 0.5,
				"x_lip": x0 + down_w + bot_w + up_w,
				"x_end": x0 + core_w,
				"depth": snappedf(depth_px, 0.1),
				"lip_h": snappedf(lip_h, 0.1),
				"w_in": down_w + bot_w * 0.5,
				"w_out": bot_w * 0.5 + up_w,
				"lip_w": tail_w,
			}
			return {"holes": [hole]}

		_:
			return {"holes": []}

static func _make_single_pothole(rng: RandomNumberGenerator, zone: Dictionary, slot_x0: float, slot_x1: float) -> Dictionary:
	var depth_rng: Vector2 = zone.get("pothole_depth_px", Vector2(46.0, 58.0))
	var lip_rng: Vector2 = zone.get("pothole_lip_px", Vector2(26.0, 44.0))
	var down_rng: Vector2 = zone.get("pothole_down_m", Vector2(2.1, 2.7))
	var bot_rng: Vector2 = zone.get("pothole_bottom_m", Vector2(1.2, 1.7))

	var down_w := rng.randf_range(down_rng.x, down_rng.y) * PX_PER_M
	var bot_w := rng.randf_range(bot_rng.x, bot_rng.y) * PX_PER_M
	var up_w := float(zone.get("pothole_lip_m", 1.55)) * PX_PER_M
	var tail_w := 145.0
	var total_needed := down_w + bot_w + up_w + tail_w
	var avail := maxf(540.0, slot_x1 - slot_x0)
	if total_needed > avail:
		var s := avail / total_needed
		down_w *= s
		bot_w *= s
		up_w *= s
		tail_w *= s

	var cx := (slot_x0 + slot_x1) * 0.5
	var x0 := cx - (down_w + bot_w + up_w + tail_w) * 0.5
	var depth_px := maxf(45.0, rng.randf_range(depth_rng.x, depth_rng.y))
	var lip_h := clampf(rng.randf_range(lip_rng.x, lip_rng.y), 26.0, 50.0)
	# Guarantee climb slope from +depth to -lip_h fits inside 40 deg launch limit
	var max_climb := tan(deg_to_rad(38.8)) * (up_w / (PI * 0.5))
	if depth_px + lip_h > max_climb:
		lip_h = clampf(max_climb - depth_px, 26.0, 50.0)
		depth_px = clampf(max_climb - lip_h, 45.0, depth_rng.y)

	return {
		"kind": "pothole",
		"x_start": snappedf(x0, 1.0),
		"x_bot_start": snappedf(x0 + down_w, 1.0),
		"x_bot_end": snappedf(x0 + down_w + bot_w, 1.0),
		"x": snappedf(x0 + down_w + bot_w * 0.5, 1.0),
		"x_lip": snappedf(x0 + down_w + bot_w + up_w, 1.0),
		"x_end": snappedf(x0 + down_w + bot_w + up_w + tail_w, 1.0),
		"depth": snappedf(depth_px, 0.1),
		"lip_h": snappedf(lip_h, 0.1),
		"w_in": snappedf(down_w + bot_w * 0.5, 1.0),
		"w_out": snappedf(bot_w * 0.5 + up_w, 1.0),
		"lip_w": snappedf(tail_w, 1.0),
	}

## Evaluates curved pothole/washout elevation offset (+Y down, -Y launch lip up) and flags launch lip regions.
static func eval_hole_offset(hole: Dictionary, x_px: float) -> Dictionary:
	var x0: float = float(hole["x_start"])
	var xb0: float = float(hole["x_bot_start"])
	var xb1: float = float(hole["x_bot_end"])
	var xlip: float = float(hole["x_lip"])
	var x1: float = float(hole["x_end"])
	if x_px < x0 or x_px > x1:
		return {"dy": 0.0, "is_lip": false}

	var depth: float = float(hole["depth"])
	var lip_h: float = float(hole["lip_h"])
	if x_px < xb0:
		var u := (x_px - x0) / maxf(1.0, xb0 - x0)
		return {"dy": depth * 0.5 * (1.0 - cos(PI * u)), "is_lip": false}
	elif x_px <= xb1:
		var u_bot := (x_px - xb0) / maxf(1.0, xb1 - xb0)
		# Gentle rounded saucer bottom (+4% deepest at center)
		return {"dy": depth + sin(PI * u_bot) * 3.5, "is_lip": false}
	elif x_px <= xlip:
		var v := (x_px - xb1) / maxf(1.0, xlip - xb1)
		var y_from := depth
		var y_to := -lip_h
		return {"dy": lerpf(y_from, y_to, 0.5 * (1.0 - cos(PI * v))), "is_lip": true}
	else:
		var w := (x_px - xlip) / maxf(1.0, x1 - xlip)
		return {"dy": -lip_h * 0.5 * (1.0 + cos(PI * w)), "is_lip": true}

## Evaluates section grammar delta (+Y down in px) and whether this x is inside a launch-lip region.
static func eval_sections_at(sections: Array[Dictionary], x_px: float) -> Dictionary:
	var dist_m := x_px * 0.01
	var sec: Dictionary = {}
	for s_raw in sections:
		var s: Dictionary = s_raw
		if dist_m >= float(s["min_m"]) and dist_m <= float(s["max_m"]):
			sec = s
			break
	if sec.is_empty():
		return {"dy": 0.0, "is_lip": false, "in_feature": false}

	var phase_mode := String(sec.get("phase_mode", "RHYTHM"))
	if phase_mode == "PROTECTED_BRIDGE":
		return {"dy": 0.0, "is_lip": false, "in_feature": false}

	var lam_px := float(sec.get("roller_lambda_m", 10.0)) * PX_PER_M
	var r_amp := float(sec.get("roller_amp_px", 120.0))
	var r_phase := float(sec.get("roller_phase", 0.0))
	var s_lam_px := float(sec.get("sec_lambda_m", 4.0)) * PX_PER_M
	var s_amp := float(sec.get("sec_amp_px", 0.0))

	if phase_mode == "FINAL_REST":
		var r_range: Array = sec["rest_m"]
		var u_fin := clampf((dist_m - float(r_range[0])) / maxf(1.0, float(r_range[1]) - float(r_range[0])), 0.0, 1.0)
		var env := (1.0 - smoothstep(0.15, 0.65, u_fin)) * 0.45
		var base_roll := sin(TAU * (x_px - float(r_range[0]) * PX_PER_M) / maxf(100.0, lam_px) + r_phase) * r_amp * env
		return {"dy": base_roll, "is_lip": false, "in_feature": false}

	var calm_r: Array = sec["calm_m"]
	var build_r: Array = sec["build_m"]
	var feat_r: Array = sec["feature_m"]
	var rest_r: Array = sec["rest_m"]
	var f0_m := float(feat_r[0])
	var f1_m := float(feat_r[1])

	var x_rel_build := (dist_m - float(build_r[0])) * PX_PER_M
	var sec_wave := sin(TAU * x_rel_build / maxf(100.0, s_lam_px)) * s_amp

	# Inside CALM phase: gentle light ripple fades to zero cleanly
	if dist_m <= float(calm_r[1]):
		var t_calm := clampf((dist_m - float(calm_r[0])) / maxf(1.0, float(calm_r[1]) - float(calm_r[0])), 0.0, 1.0)
		var gentle := sin(PI * t_calm) * 14.0
		return {"dy": gentle, "is_lip": false, "in_feature": false}

	# Inside BUILD phase: rollers ramp cleanly into feature start
	if dist_m < f0_m:
		var t_b := clampf((dist_m - float(build_r[0])) / maxf(1.0, float(build_r[1]) - float(build_r[0])), 0.0, 1.0)
		# Sinusoid aligned with 0 crossing at build start and end so joining FEATURE has zero step!
		var build_env := smoothstep(0.0, 0.20, t_b) * (1.0 - smoothstep(0.86, 1.0, t_b))
		var dy_b := (sin(TAU * x_rel_build / maxf(100.0, lam_px)) * r_amp + sec_wave) * build_env
		return {"dy": dy_b, "is_lip": false, "in_feature": false}

	# Inside FEATURE phase
	if dist_m <= f1_m:
		var ft := int(sec.get("feature_type", FeatureType.ROLLER_TRAIN))
		var cfg: Dictionary = sec.get("feature_cfg", {})
		var x_rel_f := (dist_m - f0_m) * PX_PER_M
		var f_span_px := maxf(100.0, (f1_m - f0_m) * PX_PER_M)
		var u_f := clampf(x_rel_f / f_span_px, 0.0, 1.0)
		var edge_env := smoothstep(0.0, 0.12, u_f) * (1.0 - smoothstep(0.88, 1.0, u_f))

		match ft:
			FeatureType.ROLLER_TRAIN:
				var f_lam := float(cfg.get("lambda_px", 900.0))
				var f_amp := float(cfg.get("amp_px", 110.0))
				var dy_rt := sin(TAU * x_rel_f / maxf(100.0, f_lam)) * f_amp * edge_env + sec_wave * 0.5 * edge_env
				return {"dy": dy_rt, "is_lip": false, "in_feature": true}

			FeatureType.CREST_AND_DROP:
				var cx0 := float(cfg.get("climb_x0", x_px))
				var c_crest := float(cfg.get("crest_x", x_px + 900.0))
				var d_end := float(cfg.get("drop_x1", x_px + 1400.0))
				var h_px := float(cfg.get("crest_height_px", 180.0))
				var dy_cd := 0.0
				var is_lip := false
				if x_px < c_crest:
					var uc := clampf((x_px - cx0) / maxf(1.0, c_crest - cx0), 0.0, 1.0)
					dy_cd = -h_px * 0.5 * (1.0 - cos(PI * uc))
				elif x_px < d_end:
					var ud := clampf((x_px - c_crest) / maxf(1.0, d_end - c_crest), 0.0, 1.0)
					dy_cd = -h_px * 0.5 * (1.0 + cos(PI * ud))
					is_lip = ud <= 0.25
				return {"dy": dy_cd, "is_lip": is_lip, "in_feature": true}

			FeatureType.WHOOPS:
				var w_lam := float(cfg.get("lambda_px", 500.0))
				var w_amp := float(cfg.get("amp_px", 45.0))
				var dy_wh := sin(TAU * x_rel_f / maxf(100.0, w_lam)) * w_amp * edge_env
				return {"dy": dy_wh, "is_lip": false, "in_feature": true}

			FeatureType.POTHOLE_HOP, FeatureType.POTHOLE_CLUSTER, FeatureType.WASHOUT_DIP:
				var holes: Array = cfg.get("holes", [])
				var dy_hole := 0.0
				var lip_flag := false
				for h_raw in holes:
					var res := eval_hole_offset(h_raw as Dictionary, x_px)
					dy_hole += float(res["dy"])
					if bool(res["is_lip"]):
						lip_flag = true
				# Mini rollers between potholes in a cluster (outside hole bowls)
				if ft == FeatureType.POTHOLE_CLUSTER and absf(dy_hole) < 0.5:
					var mini_amp := float(cfg.get("mini_amp_px", 22.0))
					dy_hole += sin(TAU * x_rel_f / 650.0) * mini_amp * edge_env
				return {"dy": dy_hole, "is_lip": lip_flag, "in_feature": true}

	# Inside REST phase: gentle winding-down roller + flat coin bed
	var t_r := clampf((dist_m - float(rest_r[0])) / maxf(1.0, float(rest_r[1]) - float(rest_r[0])), 0.0, 1.0)
	var rest_env := smoothstep(0.0, 0.20, t_r) * (1.0 - smoothstep(0.60, 1.0, t_r))
	var x_rel_r := (dist_m - float(rest_r[0])) * PX_PER_M
	var dy_rest := sin(TAU * x_rel_r / maxf(100.0, lam_px)) * (r_amp * 0.35) * rest_env
	return {"dy": dy_rest, "is_lip": false, "in_feature": false}
