shader_type spatial;
// 砂の見た目。色と風紋の強さは desert.tscn の Terrain > Material のシェーダーパラメータで直す。

uniform vec3 sand_light : source_color = vec3(0.95, 0.67, 0.40);
uniform vec3 sand_dark : source_color = vec3(0.86, 0.52, 0.27);
uniform vec3 crest_color : source_color = vec3(0.99, 0.80, 0.56);
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 ripple_scale = vec2(0.22, 0.9);
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.55;
uniform sampler2D tint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float tint_scale = 0.004;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = clamp((1.0 - world_normal.y) * 4.0, 0.0, 1.0);
	float tint = texture(tint_noise, world_pos.xz * tint_scale).r;
	vec3 col = mix(sand_light, sand_dark, slope * 0.6 + (tint - 0.5) * 0.5);
	col = mix(col, crest_color, smoothstep(0.985, 1.0, world_normal.y) * 0.25);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	NORMAL_MAP = texture(ripple_normal, world_pos.xz * ripple_scale).rgb;
	NORMAL_MAP_DEPTH = ripple_strength;
}
