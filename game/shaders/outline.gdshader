// 외곽선 (inverted hull): 법선 방향으로 부풀린 뒤 앞면을 컬링. 정점 색의 32% 밝기.
shader_type spatial;
render_mode cull_front, unshaded;

uniform float width = 0.018;
uniform vec4 tint : source_color = vec4(1.0);

varying vec3 v_col;

vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	v_col = srgb_to_linear(COLOR.rgb) * 0.25;
	// 외곽선 없는 파츠(눈, 볼터치 등)는 축퇴시켜 그리지 않는다
	VERTEX += NORMAL * width * COLOR.a;
	if (COLOR.a < 0.5) { VERTEX = vec3(0.0); }
}

void fragment() {
	ALBEDO = v_col * tint.rgb;
}
