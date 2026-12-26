shader_type canvas_item;
// PS2-era post-process overlay:
// - Optional low-res pixelation (640x360 retro CRT feel)
// - Ordered 4x4 Bayer dithering + 18-bit color quantization
// - Subtle desaturated Soviet cold-amber grading & CRT vignette

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform bool enabled = true;
uniform vec2 target_resolution = vec2(640.0, 360.0);
uniform float color_steps : hint_range(8.0, 64.0) = 24.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.55;
uniform float scanline_strength : hint_range(0.0, 0.25) = 0.06;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.22;

float bayer4x4(vec2 pixel) {
	int x = int(mod(pixel.x, 4.0));
	int y = int(mod(pixel.y, 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.0 / 16.0;
	if (idx == 1) return 8.0 / 16.0;
	if (idx == 2) return 2.0 / 16.0;
	if (idx == 3) return 10.0 / 16.0;
	if (idx == 4) return 12.0 / 16.0;
	if (idx == 5) return 4.0 / 16.0;
	if (idx == 6) return 14.0 / 16.0;
	if (idx == 7) return 6.0 / 16.0;
	if (idx == 8) return 3.0 / 16.0;
	if (idx == 9) return 11.0 / 16.0;
	if (idx == 10) return 1.0 / 16.0;
	if (idx == 11) return 9.0 / 16.0;
	if (idx == 12) return 15.0 / 16.0;
	if (idx == 13) return 7.0 / 16.0;
	if (idx == 14) return 13.0 / 16.0;
	return 5.0 / 16.0;
}

void fragment() {
	if (!enabled) {
		COLOR = texture(screen_texture, SCREEN_UV);
	} else {
		// Downsample UV to PS2 resolution
		vec2 snapped_uv = floor(SCREEN_UV * target_resolution) / target_resolution;
		vec3 col = texture(screen_texture, snapped_uv).rgb;

		// Subtle Soviet gritty color grading (slight desaturation + cool shadows)
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(luma), col, 0.88);
		col *= vec3(0.98, 0.99, 0.95);

		// Ordered Bayer dithering + PS2 color quantization
		vec2 pixel_pos = floor(SCREEN_UV * target_resolution);
		float dither = (bayer4x4(pixel_pos) - 0.5) * (dither_strength / color_steps);
		col = floor((col + dither) * color_steps + 0.5) / color_steps;

		// Subtle CRT scanlines
		float scan = sin(SCREEN_UV.y * target_resolution.y * 3.14159) * 0.5 + 0.5;
		col *= 1.0 - scanline_strength * (1.0 - scan);

		// Soft CRT edge vignette
		vec2 centered = SCREEN_UV * 2.0 - 1.0;
		float vig = 1.0 - dot(centered, centered) * vignette_strength;
		col *= clamp(vig, 0.55, 1.0);

		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
