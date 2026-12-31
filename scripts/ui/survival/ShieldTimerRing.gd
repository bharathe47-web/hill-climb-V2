class_name ShieldTimerRing
extends Control

## ShieldTimerRing: draws the supplied 12-tick ring artwork plus a cyan arc that
## drains with the remaining shield time (10 -> 0 seconds).

static var RING_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/ui/survival_hud/shield_timer_ring.webp")

var ratio: float = 1.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var rect_size := size
	if rect_size.x <= 0.0 or rect_size.y <= 0.0:
		return
	draw_texture_rect(RING_TEX, Rect2(Vector2.ZERO, rect_size), false, Color(0.45, 0.92, 1.0, 0.45))
	if ratio <= 0.0:
		return
	var center := rect_size * 0.5
	var radius := minf(rect_size.x, rect_size.y) * 0.42
	draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * ratio, 72, Color(0.25, 0.95, 1.0, 1.0), 7.0, true)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [RING_TEX]
