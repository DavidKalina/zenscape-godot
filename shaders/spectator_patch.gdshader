shader_type canvas_item;

uniform float diameter;
uniform float breadth;
uniform float cheer;
uniform float flash = 0.0;
const float PITCH = 0.046;

// Leave headroom for the tilted cloth and its shadow, keeping the view
// and the mouth of the speech bubble in their original coordinates.
void vertex() {
	float extra = (UV.y - 0.5) * 0.18;
	VERTEX.y += extra * diameter;
	UV.y += extra;
}

void fragment() {
	vec3 scene = texture(TEXTURE, UV).rgb;
	vec2 p = (UV - 0.5) * vec2(2.0, 1.0);
	// Only the cloth tilts. Bow each cut a little differently.
	p += vec2(-p.y, p.x) * 0.032;
	p += 0.006 * sin(8.0 * p.yx + vec2(1.1, 2.3))
	   + 0.0035 * sin(19.0 * p.yx + vec2(5.0, 1.0))
	   + 0.0016 * sin(46.0 * p.yx);
	float corner = (p.y < 0.0)
	    ? (p.x < 0.0 ? 0.24 : 0.19)
	    : (p.x < 0.0 ? 0.20 : 0.26);
	vec2 side = vec2(0.495 + breadth, 0.49) - corner;
	vec2 q = abs(p) - side;
	vec2 arc = max(q, vec2(0.0));
	float edge = length(arc) + min(max(q.x, q.y), 0.0) - corner;
	float aa = max(fwidth(edge) * 0.65, 0.0018);
	float rim = edge + 0.053 + 0.003 * sin(11.0 * p.x - 6.0 * p.y);

	vec3 ink = vec3(0.16, 0.17, 0.19);
	vec3 oat = vec3(0.943, 0.877, 0.756);
	if (rim > -aa && edge < aa) {
		// A running stitch measured around each quarter of the hem.
		float sweep = atan(arc.x + 0.00001, arc.y + 0.00001);
		float run = min(abs(p.x), side.x) + sweep * corner + max(-q.y, 0.0);
		float quarter = side.x + side.y + PI * 0.5 * corner;
		float u = run * round(quarter / PITCH) / quarter;
		float along = max(0.0, abs(fract(u) - 0.5) - 0.21) * PITCH;
		float across = edge + 0.028 + 0.002 * sin(4.0 * u);
		float stitch = length(vec2(along, across));
		// Fade the weave before its threads become finer than two pixels.
		vec2 thread = sin(p * 418.0 + 0.6 * sin(p.yx * 34.0));
		oat += 0.009 * (thread.x + thread.y) * smoothstep(133.0, 190.0, diameter);
		oat = mix(oat, vec3(0.49, 0.40, 0.32), 1.0 - smoothstep(0.003 - aa, 0.003 + aa, stitch));
		oat += cheer * vec3(0.045, 0.048, 0.054);
	}

	// Expose just the picture, leaving the stitched cloth and shadow intact.
	float bulb = flash * (1.0 - 0.24 * smoothstep(0.22, 0.92, length(p)));
	scene = mix(scene, vec3(1.0, 0.985, 0.94), bulb);
	vec3 col = mix(scene, ink, smoothstep(-aa, aa, rim));
	col = mix(col, oat, smoothstep(0.005 - aa, 0.005 + aa, rim));
	col = mix(col, ink, smoothstep(-0.008 - aa, -0.008 + aa, edge));
	float shadow = 0.28 * (1.0 - smoothstep(0.0, 0.03, edge)) * smoothstep(-0.45, 0.35, p.y);
	float alpha = mix(1.0, shadow, smoothstep(-aa, aa, edge));
	COLOR = vec4(col, COLOR.a * alpha);
}
