shader_type spatial;
render_mode depth_draw_opaque;

uniform vec3 base_color : source_color = vec3(0.15, 0.15, 0.15);
uniform vec3 grid_color : source_color = vec3(0.4, 0.4, 0.4);
uniform float grid_size : hint_range(0.1, 50.0) = 10.0;
uniform int subdivisions : hint_range(1, 20) = 10;
uniform float major_line_thickness : hint_range(0.5, 5.0) = 1.5;
uniform float minor_line_thickness : hint_range(0.5, 5.0) = 1.0;
uniform float minor_line_alpha : hint_range(0.0, 1.0) = 0.3;
uniform float fade_distance : hint_range(10.0, 500.0) = 100.0;

varying vec3 world_position;

// Perspective-independent grid line using fwidth()
float grid_line(vec2 pos, float unit, float thickness) {
	vec2 threshold = fwidth(pos) * thickness * 0.5;
	vec2 pos_wrapped = pos / unit;
	vec2 line = step(fract(-pos_wrapped), threshold / unit) + step(fract(pos_wrapped), threshold / unit);
	return clamp(max(line.x, line.y), 0.0, 1.0);
}

void vertex() {
	// Small offset along normal to prevent z-fighting
	VERTEX += NORMAL * 0.001;
	// Pass world position to fragment shader
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pos = world_position.xz;
	
	// Major grid lines (e.g., every 10m)
	float major = grid_line(pos, grid_size, major_line_thickness);
	
	// Minor grid lines (e.g., every 1m with subdivisions=10)
	float minor_size = grid_size / float(subdivisions);
	float minor = grid_line(pos, minor_size, minor_line_thickness) * minor_line_alpha;
	
	// Combine: major lines override minor
	float line = max(major, minor * (1.0 - major));
	
	// Distance-based fade
	float dist_to_cam = length(VERTEX);
	float fade = 1.0 - smoothstep(fade_distance * 0.3, fade_distance, dist_to_cam);
	line *= fade;
	
	// Mix base and grid colors
	ALBEDO = mix(base_color, grid_color, line);
}
