//Heavily adapted from: Bayit Smart Studio's Pixel FX Lite - Outline: https://godotshaders.com/shader/pixel-perfect-outline-2d/

shader_type canvas_item;

//Outside colour
uniform vec4 outline_colour_a : source_color = vec4(0.0, 0.0, 0.0, 1.0);

//Inside colour
uniform vec4 outline_colour_b : source_color = vec4(0.0, 0.0, 0.0, 1.0);

uniform float width : hint_range(0.0, 2.0, 1)  = 2.0;
//Allow a varying variable... gsl makes no sense
varying vec4 v_mod;

void vertex() {
	
	//Set the varying variable to the current colour
	v_mod = COLOR;
	
	//Get the current corner of the uv map
	vec2 dir = sign(UV - 0.5);
	
	//Push the current position out by 2px
	VERTEX += dir * width;
	
	//Make the uv map now cover the extra 4px in that directionpixels
	UV += dir * width * TEXTURE_PIXEL_SIZE;
}

float alpha_at(sampler2D tex, vec2 uv) {
	
	//Is the current point inside the uv coords
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
	
	//if so, hand back the alpha
	return texture(tex, uv).a;
}

void fragment() {
	vec4 tex = vec4(0.0);
	if (alpha_at(TEXTURE, UV) > 0.0) {
		tex = texture(TEXTURE, UV);
	}

	if (tex.a >= 0.5) {
		COLOR = tex * v_mod;
	} else {
		float min_d = 99.0;
		for (int y = -2; y <= 2; y++) {
			for (int x = -2; x <= 2; x++) {
				if (x == 0 && y == 0) continue;
				vec2 off = vec2(float(x), float(y));
				float d = abs(off.x) + abs(off.y);
				if (d > width) continue;
				if (alpha_at(TEXTURE, UV + off * TEXTURE_PIXEL_SIZE) >= 0.5) {
					min_d = min(min_d, d);
				}
			}
		}

		vec4 result = tex;
		if (min_d <= 1.0) {
			result = outline_colour_a;
		} else if (min_d <= width) {
			result = outline_colour_b;
		}
		COLOR = result * v_mod;
	}
}
