extends SceneTree

## Visual check for the "backgrounds buried in the land" bug, all 6 Indian Roads states.
##   godot --path . --script tests/capture_background_visibility.gd -- <tag>
## Saves screenshots to res://01bugs/shots/<state>_<distance>m_<tag>.png and prints, per shot,
## how many pixels of the distant + midground art show above the road (where the land starts).

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const OUT_DIR := "res://01bugs/shots/"

const SPOTS := {
	"tamil_nadu": [40.0, 300.0, 700.0, 1100.0],
	"goa": [60.0, 400.0, 760.0, 1050.0],
	"kerala": [60.0, 500.0, 900.0, 1400.0],
	"rajasthan": [60.0, 350.0, 750.0, 1050.0],
	"gujarat": [60.0, 500.0, 1000.0, 1500.0],
	"telangana": [60.0, 300.0, 600.0, 900.0],
}

func _init() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var tag := "shot"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		tag = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	RouteRegistry.dev_unlock_all_routes = true
	for st in RouteRegistry.get_state_order():
		var mode = ModeScene.instantiate()
		mode.start_with_selection = false
		mode.default_state_id = st
		root.add_child(mode)
		await _frames(30)
		var veh = mode.active_vehicle
		var terr = mode.active_terrain
		veh.set_active(false)
		veh.freeze = true
		var line := "%-11s" % st
		for dm in SPOTS.get(st, [60.0]):
			var x: float = dm * 100.0
			veh.global_position = Vector2(x, terr.get_height_at(x) - 45.0)
			veh.rotation = 0.0
			mode.session_distance_m = dm
			mode.follow_camera.global_position = veh.global_position + mode.follow_camera.follow_offset
			veh.reset_physics_interpolation()
			mode.follow_camera.reset_physics_interpolation()
			# let zone swaps + crossfade tweens finish
			await _frames(150)
			var img: Image = root.get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT_DIR + "%s_%04dm_%s.png" % [st, int(dm), tag]))
			line += " | %dm: %s" % [int(dm), _visible_report(mode)]
		print(line)
		mode.queue_free()
		await _frames(3)
	quit()

## Pixels of solid art above the road line, for the distant and midground layers.
func _visible_report(mode) -> String:
	var cam: Camera2D = mode.follow_camera
	var terr = mode.active_terrain
	var cx: float = cam.get_screen_center_position().x
	var road_y: float = (cam.get_canvas_transform() * Vector2(cx, terr.get_height_at(cx))).y
	var out := ""
	var mid_layer = mode.parallax_bg.get_node_or_null("MidgroundLayer")
	var mid: Sprite2D = mid_layer.get_node_or_null("MidgroundSprite") if mid_layer else null
	for pair in [["dist", mode.parallax_plains_sprite], ["mid", mid]]:
		var spr: Sprite2D = pair[1]
		if spr == null or spr.texture == null or not spr.is_visible_in_tree():
			out += "%s=none " % pair[0]
			continue
		var xf := spr.get_global_transform_with_canvas()
		var top_local := spr.get_rect().position.y + float(_solid_top(spr.texture))
		var art_top_screen: float = (xf * Vector2(0.0, top_local)).y
		out += "%s=%+.0fpx " % [pair[0], road_y - art_top_screen]
	return out.strip_edges()

static var _solid_cache := {}

func _solid_top(tex: Texture2D) -> int:
	if _solid_cache.has(tex):
		return _solid_cache[tex]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var res := 0
	for y in img.get_height():
		var n := 0
		for x in range(0, img.get_width(), 8):
			if img.get_pixel(x, y).a > 0.1:
				n += 1
		if n > img.get_width() / 8 * 0.3:
			res = y
			break
	_solid_cache[tex] = res
	return res
