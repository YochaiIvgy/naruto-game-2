// Shared two-band anime lighting.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.02, 0.10, ndl) * 0.72 + smoothstep(0.45, 0.62, ndl) * 0.28;
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
