// Cloth deformation shared by the cape surface and its ink outline.
// Cape space: top edge at y = 0, hangs down -y, the outside faces +z (behind the wearer).
// UV.y = hang (0 at the shoulders, 1 at the hem).
uniform vec2 bend = vec2(0.2, 0.0);   // x: streaming back (rad at the hem), y: sideways sway
uniform float flutter = 0.0;           // ripple amount (speed, wind)
uniform float phase = 0.0;
uniform float length_m = 1.0;

void cape_deform(inout vec3 v, inout vec3 n, float h, float t) {
	float d = -v.y;                                   // hang distance
	// progressive bend: the cloth curves, it does not swing like a plank
	float th = bend.x * pow(h, 1.25);
	float c = cos(th); float s = sin(th);
	float z0 = v.z;
	v.y = -(d * c) + z0 * s;
	v.z = z0 * c + d * s;
	n = vec3(n.x, n.y * c + n.z * s, -n.y * s + n.z * c);
	// sideways sway grows toward the hem
	v.x += bend.y * d * h;
	// travelling ripples down the cloth + gentle idle breeze
	float amp = (0.018 + flutter * 0.07) * h;
	float w = sin(t * (3.0 + flutter * 6.0) - h * 7.0 + v.x * 5.0 + phase);
	float w2 = sin(t * (2.1 + flutter * 4.0) - h * 4.0 - v.x * 3.0 + phase * 1.7);
	v.z += (w * 0.7 + w2 * 0.3) * amp;
	v.x += w2 * amp * 0.25;
	n.z -= (w * 0.7) * amp * 3.0;
	n = normalize(n);
}
