shader_type spatial;
// やわらかい光の輪: アイテムの中心に置く、常にカメラを向く板 (ビルボード)。中心から外へ消える紫の光。
// 加算合成・光源の影響なし・奥行きは書かない。アイテム本体に隠れる部分は、奥行きテストで自然に隠れる。
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 aura_color : source_color = vec4(0.61, 0.36, 1.0, 1.0);
uniform float intensity = 0.9;
uniform float pulse = 1.0;         // 脈打ち (GDScript が毎フレーム更新)

void vertex() {
	// ビルボード: 位置だけモデルの行列を使い、向きはカメラの向きにそろえる (大きさは保つ)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float glow = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = aura_color.rgb * intensity;
	ALPHA = clamp(glow * pulse, 0.0, 1.0);
}
