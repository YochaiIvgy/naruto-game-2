shader_type sky;
global uniform float night_amount;
uniform float sunset = 0.0;
#include "common.gdshaderinc"
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 6; i++) { s += a * vnoise(p); p = p * 2.07 + 7.1; a *= 0.5; } return s; }
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 day = mix(vec3(0.70, 0.79, 0.80), vec3(0.12, 0.33, 0.66), pow(y, 0.50));
	vec3 dusk = mix(vec3(1.0, 0.50, 0.24), vec3(0.22, 0.20, 0.44), pow(y, 0.42));
	vec3 night = mix(vec3(0.045, 0.075, 0.16), vec3(0.008, 0.014, 0.05), pow(y, 0.5));
	vec3 col = mix(mix(day, dusk, sunset), night, night_amount);
	vec3 sd = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float s = max(dot(EYEDIR, sd), 0.0);
	vec3 disc = mix(mix(vec3(1.0, 0.92, 0.72), vec3(1.0, 0.58, 0.28), sunset), vec3(0.75, 0.84, 1.0), night_amount);
	col += disc * smoothstep(0.9990, 0.9995, s) * 4.0 * (1.0 - night_amount * 0.6) + disc * (pow(s, 90.0) * 0.30 + pow(s, 7.0) * 0.14 * (1.0 - night_amount));
	if (AT_CUBEMAP_PASS) { col = mix(col, mix(vec3(0.80, 0.84, 0.88), vec3(0.95, 0.60, 0.42), sunset) * (1.0 - night_amount * 0.94), 0.30 * smoothstep(0.0, 0.2, y)); col = mix(col, vec3(0.50, 0.40, 0.27) * mix(vec3(1.0), vec3(1.0, 0.72, 0.55), sunset) * (1.0 - night_amount * 0.93), smoothstep(0.05, -0.30, EYEDIR.y)); } // sunlit ground throwing warm light back up
	
	else if (EYEDIR.y > 0.015) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.16);
		vec3 sc = EYEDIR * 130.0; vec2 sg = sc.xz + sc.y * vec2(0.71, 0.37); float sr = hash(floor(sg));
		col += step(0.985, sr) * smoothstep(0.16 + 0.12 * fract(sr * 931.0), 0.0, length(fract(sg) - 0.5)) * night_amount * 1.1 * smoothstep(0.05, 0.3, y);
		vec2 q = p * 0.85 + TIME * 0.004; q += (vec2(vnoise(q * 1.7), vnoise(q * 1.7 + 9.0)) - 0.5) * 0.45;
		float c = fbm(q), body = smoothstep(0.50, 0.66, c);
		float shade = clamp((c - fbm(q + normalize(sd.xz + 0.001) * 0.10)) * 5.0 + 0.55, 0.0, 1.0);
		vec3 cc = mix(vec3(0.56, 0.66, 0.76), vec3(1.06, 1.03, 0.97), shade);
		cc = mix(cc, mix(vec3(0.46, 0.27, 0.36), vec3(1.15, 0.68, 0.42), shade), sunset);
		cc = mix(cc, vec3(0.045, 0.065, 0.13) * (0.6 + shade), night_amount);
		cc += disc * pow(s, 12.0) * 0.35 * (1.0 - body) * (1.0 - night_amount);
		col = mix(col, cc, body * smoothstep(0.015, 0.20, y) * 0.92);
	}
	COLOR = col;
}
