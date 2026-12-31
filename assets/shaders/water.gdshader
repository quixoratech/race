shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.025, 0.16, 0.22, 0.82);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.42, 0.46, 0.72);
uniform float wave_strength = 0.16;
uniform float wave_speed = 1.0;
uniform float wind_strength = 0.35;
uniform vec3 wind_direction = vec3(1.0, 0.0, 0.25);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	vec3 p = VERTEX;
	float wave_a = sin(p.x * 0.32 + TIME * wave_speed) * cos(p.z * 0.27 + TIME * wave_speed * 0.73);
	float wave_b = sin((p.x + p.z) * 0.61 - TIME * wave_speed * 1.4);
	p.y += (wave_a * 0.7 + wave_b * 0.3) * wave_strength * (0.65 + wind_strength * 0.5);
	VERTEX = p;
	world_position = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 view_direction = normalize(CAMERA_POSITION_WORLD - world_position);
	float fresnel = pow(1.0 - clamp(dot(normalize(world_normal), view_direction), 0.0, 1.0), 3.0);
	float ripple = sin(world_position.x * 1.7 + TIME * 1.8) * cos(world_position.z * 1.3 - TIME * 1.2);
	vec3 base = mix(deep_color.rgb, shallow_color.rgb, 0.35 + ripple * 0.08);
	ALBEDO = mix(base, vec3(0.48, 0.68, 0.76), fresnel * 0.42);
	ROUGHNESS = mix(0.16, 0.38, fresnel);
	METALLIC = 0.18;
	ALPHA = mix(deep_color.a, 0.94, fresnel);
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);
}
