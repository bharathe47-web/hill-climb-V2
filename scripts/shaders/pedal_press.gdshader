shader_type canvas_item;

// Pedal "press" deformation used by PedalPressAnimator.
// press = 0 -> pedal upright (as authored). press = 1 -> pedal folded back on its bottom
// hinge: foreshortened vertically, top leaning toward the screen centre, sunk slightly and
// shaded darker. Purely visual: the node's touch/click rect is NOT changed, so a held finger
// never ends up outside the button because the art moved.

uniform float press : hint_range(0.0, 1.0) = 0.0;
// Bottom-centre of the drawn art in the node's local pixels (the hinge).
uniform vec2 hinge = vec2(0.0);
// Height of the drawn art in local pixels.
uniform float art_height = 1.0;
// +1 leans the top to the right (left-side pedal), -1 to the left (right-side pedal).
uniform float lean_dir = 1.0;
uniform float fold = 0.32;   // fraction of height lost at full press
uniform float lean = 0.18;   // top shift at full press, as a fraction of height
uniform float sink = 0.04;   // downward shift at full press, as a fraction of height
uniform float widen = 0.03;  // horizontal growth at full press (plate laid flatter)
uniform float shade = 0.14;  // extra darkening of the top edge at full press

varying float v_up;

void vertex() {
	vec2 rel = VERTEX - hinge;
	// 0 at the hinge (bottom), 1 at the top edge.
	float up = clamp(-rel.y / max(art_height, 1.0), 0.0, 1.0);
	v_up = up;
	rel.y *= 1.0 - fold * press;
	rel.x *= 1.0 + widen * press;
	rel.x += lean_dir * lean * art_height * press * up;
	rel.y += sink * art_height * press;
	VERTEX = hinge + rel;
}

void fragment() {
	// The top tilts away from the viewer, so it darkens more than the hinge.
	COLOR.rgb *= 1.0 - press * (0.03 + shade * v_up);
}
