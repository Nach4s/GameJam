shader_type canvas_item;
// The location's atmosphere, laid over everything a level draws (the sims' props, platforms and textures) so that
// bright hand-made or bought art sits in the lit backdrop. Works in art px (the 640x360 field), in this order:
//   1. pull colour toward its own grey (desat), keeping strong accents (the vest yellow, the cyan, alarm red)
//   2. light it: the location's ambient colour, a key light from one side, up to 4 coloured light pools
//      at the backdrop's own lamps, a slow flicker
//   3. a rim on the edges of textured sprites that face the key light
//   4. haze by height (mist on the ground, smog up high)
//   5. optional: snap toward the location's palette
// `strength` mixes the result with the original (Leo uses 0.5: he takes the light but stays readable).
// The parameters live per location in scripts/locations.gd; nothing here is tuned by hand.

uniform float strength : hint_range(0.0, 1.0) = 1.0;

uniform vec3 ambient : source_color = vec3(1.0);     // multiplies the art: the colour of the air's light
uniform float ambient_k : hint_range(0.0, 2.0) = 1.0;
uniform float desat : hint_range(0.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.5, 1.5) = 1.0;
uniform float accent_keep : hint_range(0.0, 1.0) = 0.7;  // how much strong, bright accents resist the grade

uniform vec3 key_color : source_color = vec3(1.0);
uniform vec2 key_dir = vec2(-1.0, -0.4);                  // where the key light comes FROM (art px, y down)
uniform float key_k : hint_range(0.0, 1.0) = 0.0;          // a gradient across the field toward the key
uniform float rim_k : hint_range(0.0, 1.5) = 0.0;          // edges facing the key

uniform vec4 pools[4];                                    // x, y (art px), radius, strength
uniform vec4 pool_colors[4] : source_color;
uniform int pool_count = 0;

uniform vec3 haze : source_color = vec3(0.5);
uniform float haze_k : hint_range(0.0, 1.0) = 0.0;
uniform float haze_y0 = 360.0;                            // art px: no haze above (below, if y1 < y0) this line
uniform float haze_y1 = 308.0;                            //         full haze_k at this line

uniform float flicker_k : hint_range(0.0, 1.0) = 0.0;     // a slow, uneven breath of the light (lamps, welding)
uniform float flicker_hz = 0.7;

uniform vec3 palette[8] : source_color;
uniform int palette_n = 0;
uniform float palette_mix : hint_range(0.0, 1.0) = 0.0;

varying vec2 art;

void vertex() {
	art = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;      // the view sits at the SubViewport's origin: art px
}

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

float flick(float t) {
	return 0.55 * sin(t * 6.2831 * flicker_hz) + 0.3 * sin(t * 6.2831 * flicker_hz * 2.71 + 1.3)
		+ 0.15 * sin(t * 6.2831 * flicker_hz * 7.3 + 0.4);
}

void fragment() {
	vec4 src = COLOR;
	if (src.a > 0.0) {
		vec3 c = src.rgb;
		float l = luma(c);
		float hi = max(c.r, max(c.g, c.b));
		float chroma = hi - min(c.r, min(c.g, c.b));
		float accent = smoothstep(0.35, 0.6, chroma) * smoothstep(0.45, 0.8, hi) * accent_keep;

		// 1. toward grey, and contrast round the mid grey
		c = mix(c, vec3(l), desat * (1.0 - accent));
		c = (c - 0.5) * contrast + 0.5;

		// 2. light: ambient, key gradient, pools, flicker
		vec3 light = ambient * ambient_k;
		vec2 kd = normalize(key_dir);
		float across = clamp(dot((art - vec2(320.0, 180.0)) / 360.0, kd) * 0.5 + 0.5, 0.0, 1.0);
		light += key_color * key_k * across;
		for (int i = 0; i < 4; i++) {
			if (i >= pool_count) break;
			vec4 p = pools[i];
			float d = length((art - p.xy) * vec2(1.0, 1.25)) / max(p.z, 1.0);
			float f = clamp(1.0 - d, 0.0, 1.0);
			light += pool_colors[i].rgb * p.w * f * f;
		}
		light *= 1.0 + flicker_k * 0.25 * flick(TIME);
		vec3 lit = c * light;

		// 3. rim: this px is solid and the px toward the key is empty
		if (rim_k > 0.0) {
			vec2 o = -kd * TEXTURE_PIXEL_SIZE * 1.0;
			float out_a = texture(TEXTURE, UV - o).a;
			float edge = step(0.5, texture(TEXTURE, UV).a) * (1.0 - step(0.5, out_a));
			lit += key_color * rim_k * 0.35 * edge;
		}

		// 4. haze by height
		float h = clamp((art.y - haze_y0) / (haze_y1 - haze_y0), 0.0, 1.0);
		lit = mix(lit, haze, haze_k * h);

		// 5. toward the palette
		if (palette_n > 0 && palette_mix > 0.0) {
			vec3 best = palette[0];
			float bd = 1e9;
			for (int i = 0; i < 8; i++) {
				if (i >= palette_n) break;
				vec3 dv = (lit - palette[i]) * vec3(0.3, 0.59, 0.11);
				float dd = dot(dv, dv);
				if (dd < bd) { bd = dd; best = palette[i]; }
			}
			lit = mix(lit, best, palette_mix * (1.0 - accent));
		}

		// accents keep some of their own colour and brightness
		lit = mix(lit, max(lit, src.rgb * 0.9), accent);
		COLOR = vec4(mix(src.rgb, clamp(lit, 0.0, 1.0), strength), src.a);
	}
}
