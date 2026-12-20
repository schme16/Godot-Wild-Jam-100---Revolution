shader_type canvas_item;

//These get set by transition_to_scene
uniform float progress = 0.0;
uniform bool opening = false;
uniform vec2 size = vec2(1195.0, 720.0);

//The two floor tile colours
uniform vec4 dark_tile : source_color = vec4(0.369, 0.357, 0.549, 1.0);
uniform vec4 light_tile : source_color = vec4(0.871, 0.808, 0.929, 1.0);

//How big the game is, how wide the floor picture is, the size of its tiles, and the middle of one of the dark ones
const vec2 GAME_SIZE = vec2(1195.0, 720.0);
const float ART_WIDTH = 448.0;
const vec2 TILE = vec2(32.0, 16.0);
const vec2 DARK_TILE_AT = vec2(176.0, 184.5);

//How many of the tiles are moving at once (1 is all of them), and how ragged the edge is
uniform float spread = 0.25;
uniform float raggedness = 0.0;

varying vec2 pos;

void vertex() {
	pos = VERTEX;
}

float random(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float pixel_size = GAME_SIZE.x / ART_WIDTH;

	//The game sits at the bottom middle of the window
	vec2 corner = floor(vec2((size.x - GAME_SIZE.x) * 0.5, size.y - GAME_SIZE.y));

	//Snap to the same chunky pixels as the floor
	vec2 pixel = floor((pos - corner) / pixel_size) + 0.5;

	//Which tile is this pixel in?
	vec2 at = (pixel - DARK_TILE_AT) / TILE;
	vec2 cell = floor(vec2(at.x + at.y, at.y - at.x) + 0.5);
	vec2 middle = DARK_TILE_AT + vec2(cell.x - cell.y, cell.x + cell.y) * 0.5 * TILE;

	bool is_dark = mod(cell.x + cell.y, 2.0) < 0.5;

	//0 in the middle of the tile, 1 on its edges
	vec2 away = abs(pixel - middle) / (TILE * 0.5);

	//The dark tiles are drawn a pixel bigger, so the edges of the light ones belong to them
	if (!is_dark && away.x + away.y > 0.95) {
		middle += vec2(pixel.x < middle.x ? -0.5 : 0.5, pixel.y < middle.y ? -0.5 : 0.5) * TILE;
		away = abs(pixel - middle) / (TILE * 0.5);
		is_dark = true;
	}
	float edge = away.x + away.y;

	//Go from the top left to the bottom right, with some tiles a bit early or late
	vec2 along = clamp((middle * pixel_size + corner) / size, 0.0, 1.0);
	float turn = mix((along.x + along.y) * 0.5, random(floor(middle)), raggedness);

	//On the way out the tiles shrink in the same order they showed up in
	float time = opening ? 1.0 - progress : progress;
	float grown = clamp((time - turn * (1.0 - spread)) / spread, 0.0, 1.0);
	if (opening) {
		grown = 1.0 - grown;
	}

	COLOR = is_dark ? dark_tile : light_tile;
	COLOR.a = (grown > 0.0 && edge <= grown * 1.1) ? 1.0 : 0.0;
}
