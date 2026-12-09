shader_type spatial;
// 焚火の地面のあたたかい光: 床すれすれに置く丸い板。中心から外へ消えるオレンジ。加算合成・光源なし・奥行きは書かない。
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.5, 0.16, 1.0);
uniform float intensity = 0.65;
uniform float flicker = 1.0;      // ゆらぎ (GDScript が毎フレーム更新)

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float g = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = glow_color.rgb * intensity;
	ALPHA = clamp(g * flicker, 0.0, 1.0);
}
