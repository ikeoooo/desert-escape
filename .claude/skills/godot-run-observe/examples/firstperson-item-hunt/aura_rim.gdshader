shader_type spatial;
// 縁取りのオーラ: アイテムの見た目に重ねる (material_overlay)。輪郭ほど強く光る (フレネル)。形を少し膨らませて、輪郭の外へはみ出させる。
// 加算合成・光源の影響なし・奥行きは書かない (アイテム本体の見え方を壊さない)。
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;

uniform vec4 aura_color : source_color = vec4(0.61, 0.36, 1.0, 1.0);
uniform float intensity = 1.8;     // 光の強さ
uniform float rim_power = 2.0;     // 大きいほど、輪郭だけが細く光る
uniform float grow = 0.012;        // 輪郭の外へ膨らませる量 (m)
uniform float pulse = 1.0;         // 脈打ち (GDScript が毎フレーム 0.75〜1.0 くらいで更新する)

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	// 縁をゆっくり流れる明るさのムラ
	float flow = 0.85 + 0.15 * sin(VERTEX.y * 18.0 - TIME * 2.2);
	float a = clamp(fres * pulse * flow, 0.0, 1.0);
	ALBEDO = aura_color.rgb * intensity;
	ALPHA = a;
}
