extends SceneTree

## Verification suite for:
## - Upgraded 2.5D landmark & prop assets (clean RGBA alpha)
## - Complete waterfall removal (TN, Goa, Kerala nodes/particles/backgrounds/labels)
## - BridgeChallengeSystem (stable wooden, stable concrete, partial damaged, broken section, collapsing physics + debris)
## - Pothole coverage across all 6 states

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const BridgeChallengeSystem = preload("res://scripts/modes/indian_roads/BridgeChallengeSystem.gd")
const TamilNaduLandmarkEnv = preload("res://scripts/modes/indian_roads/TamilNaduLandmarkEnv.gd")
const GoaLandmarkEnv = preload("res://scripts/modes/indian_roads/GoaLandmarkEnv.gd")
const KeralaLandmarkEnv = preload("res://scripts/modes/indian_roads/KeralaLandmarkEnv.gd")
const KeralaLocationManager = preload("res://scripts/modes/indian_roads/KeralaLocationManager.gd")

var _checks: int = 0
var _fails: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  ✓ " + msg)
	else:
		_fails += 1
		printerr("  ✗ FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _step(n: int) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame

func _check_png(res_path: String, label: String) -> void:
	_check(ResourceLoader.exists(res_path), "%s exists (%s)" % [label, res_path])
	if not ResourceLoader.exists(res_path):
		return
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	_check(img != null and not img.is_empty(), "%s loads valid image" % label)
	if img != null and not img.is_empty():
		var tl := img.get_pixel(2, 2)
		var br := img.get_pixel(img.get_width() - 3, img.get_height() - 3)
		_check(tl.a < 0.05 and br.a < 0.05, "%s has transparent corners (tl.a=%.2f, br.a=%.2f)" % [label, tl.a, br.a])

func _run() -> void:
	print("=================================================================")
	print("MASTER UPGRADE VERIFICATION: ASSETS, NO WATERFALLS, BRIDGES")
	print("=================================================================")

	# 1. Check all 12 upgraded 2.5D PNG assets
	print("\n[1] Checking 12 upgraded 2.5D landmark & prop assets...")
	for spec in [
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/thiruvalluvar_statue.png", "TN Thiruvalluvar Statue"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/props/shop_tea_kadai.png", "TN Kovilpatti Sweet Corner"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/thirumalai_nayakkar_mahal.png", "TN Thirumalai Nayakkar Mahal"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/samanar_hills.png", "TN Samanar Hills"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/srirangam_temple.png", "TN Srirangam Temple"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/perambalur_gopuram.png", "TN Perambalur Gopuram"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/villupuram_gopuram.png", "TN Villupuram Gopuram"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/san_thome_basilica.png", "TN San Thome Church"],
		["res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/fort_st_george.png", "TN Fort St George"],
		["res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/fontainhas_colourful_houses.png", "Goa Fontainhas Heritage House"],
		["res://assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/house_tea_estate_cottage.png", "Kerala Tea Estate Cottage"],
		["res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_tropical_jungle.png", "Kerala Tropical Banyan Tree"],
	]:
		_check_png(spec[0], spec[1])

	# 2. Verify zero waterfall emitters/backdrops in TN, Goa, Kerala env nodes
	print("\n[2] Verifying ZERO waterfalls / mist emitters across TN, Goa, Kerala...")
	var holder := Node2D.new()
	root.add_child(holder)

	for kind in [TamilNaduLandmarkEnv.EnvKind.TIRPARAPPU, TamilNaduLandmarkEnv.EnvKind.COURTALLAM]:
		var t_env := TamilNaduLandmarkEnv.new()
		holder.add_child(t_env)
		t_env.configure(kind)
		_check(t_env.find_child("WaterfallMist", true, false) == null, "TN env kind %d has zero WaterfallMist" % kind)

	var g_env := GoaLandmarkEnv.new()
	holder.add_child(g_env)
	g_env.configure(GoaLandmarkEnv.EnvKind.DUDHSAGAR_FALLS)
	_check(g_env.find_child("DudhsagarMist", true, false) == null, "Goa Mollem env has zero DudhsagarMist")
	_check(g_env.find_child("DudhsagarCliffBackdrop", true, false) == null, "Goa Mollem env has zero DudhsagarCliffBackdrop")

	for k_kind in [KeralaLandmarkEnv.EnvKind.VALARA_WATERFALLS, KeralaLandmarkEnv.EnvKind.CHEEYAPPARA_WATERFALLS]:
		var k_env := KeralaLandmarkEnv.new()
		holder.add_child(k_env)
		k_env.configure(k_kind)
		_check(k_env.find_child("KeralaWaterfallMist", true, false) == null, "Kerala env kind %d has zero KeralaWaterfallMist" % k_kind)
		_check(k_env.find_child("CliffBackdropSprite", true, false) == null, "Kerala env kind %d has zero waterfall cliff backdrop" % k_kind)

	var klm := KeralaLocationManager.new()
	for z_idx in [4, 5]:
		var zc: Dictionary = klm.get_zone_config(z_idx)
		_check(not ("waterfall" in str(zc.get("title", "")).to_lower()), "Kerala zone %d title has no 'waterfall' (%s)" % [z_idx, str(zc.get("title", ""))])
		_check(not ("dist_cheeyappara" in str(zc.get("dist", ""))), "Kerala zone %d dist avoids painted waterfall panorama" % z_idx)
		_check(not ("mid_gorge" in str(zc.get("mid", ""))), "Kerala zone %d mid avoids painted waterfall panorama" % z_idx)

	holder.queue_free()
	await process_frame

	# 3. Verify live bridges & potholes across all 6 states + collapsing physics test
	print("\n[3] Verifying BridgeChallengeSystem + Potholes across all 6 states...")
	RouteRegistry.dev_unlock_all_routes = true
	for st in ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]:
		var ctrl := ModeScene.instantiate() as IndianRoadsControllerV2
		ctrl.start_with_selection = false
		ctrl.default_state_id = st
		root.add_child(ctrl)
		await _step(6)

		var bs: BridgeChallengeSystem = ctrl.get("_bridge_system") as BridgeChallengeSystem
		_check(bs != null, "%s: BridgeChallengeSystem instantiated" % st)
		if bs != null:
			var expected_min := 5 if st == "kerala" else 4
			_check(bs.get_bridge_count() >= expected_min, "%s: spawned >= %d bridges (got %d)" % [st, expected_min, bs.get_bridge_count()])

			# Test collapsing or broken bridge behavior live on first state that has one
			if st == "kerala":
				var tested_collapse := false
				var tested_broken := false
				for bi in bs.get_bridges_debug():
					if bi.kind == BridgeChallengeSystem.BridgeKind.BROKEN_SECTION:
						_check(bi.bays[3].is_missing and bi.bays[3].shape == null, "kerala: BROKEN_SECTION bay 3 has real missing collision gap")
						tested_broken = true
					elif bi.kind == BridgeChallengeSystem.BridgeKind.COLLAPSING:
						var target_bay = bi.bays[1]
						var veh: RigidBody2D = ctrl.active_vehicle
						veh.freeze = true
						veh.global_position = Vector2(target_bay.x0 + 20.0, target_bay.y0 - 30.0)
						for _f in range(35):
							bs.update_bridges(0.02, veh, ctrl.follow_camera)
						_check(target_bay.collapsed, "kerala: COLLAPSING bay 1 collapses after warning timer")
						_check(target_bay.shape.disabled or target_bay.drop_offset_y > 0.0, "kerala: COLLAPSING bay 1 disables deck collider & drops visibly")
						_check(bi.debris.size() > 0 or target_bay.drop_offset_y > 20.0, "kerala: COLLAPSING bay 1 spawns falling debris / drops")
						tested_collapse = true
				_check(tested_broken and tested_collapse, "kerala: verified both BROKEN_SECTION and COLLAPSING bridge types")

		var potholes: Array = ctrl.active_terrain.get_meta("terrain_potholes", [])
		_check(potholes.size() >= 1, "%s: seeded road potholes active (count=%d)" % [st, potholes.size()])

		ctrl.queue_free()
		await _step(3)

	print("\n=================================================================")
	print("MASTER UPGRADE VERIFICATION SUMMARY: %d / %d CHECKS PASSED" % [_checks - _fails, _checks])
	print("=================================================================")
	quit(0 if _fails == 0 else 1)
