// 툰 셰이딩: 3단계 램프 + 정점 색 (캐릭터 파츠를 한 메시로 합쳐 드로우콜 최소화)
// COLOR.rgb = 파츠 색, COLOR.a = 외곽선 여부(1/0), UV2.x = 발광 세기
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;      // 피격 하이라이트
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float ghost = 0.0;      // 드래그 중 반투명 느낌(밝게)
uniform float saturation = 0.86; // 형광빛 방지: 전체 채도를 살짝 낮춤

varying vec3 v_col;
varying float v_emit;

vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	v_col = srgb_to_linear(COLOR.rgb);
	v_emit = UV2.x;
}

void fragment() {
	vec3 base = v_col * tint.rgb;
	base = mix(vec3(dot(base, vec3(0.2126, 0.7152, 0.0722))), base, saturation);
	ALBEDO = mix(base, flash_color.rgb, clamp(flash, 0.0, 1.0));
	EMISSION = base * v_emit * 0.9 + flash_color.rgb * flash * 0.6 + base * ghost * 0.4;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = ndl * ATTENUATION;
	float ramp = lit > 0.45 ? 1.0 : (lit > 0.05 ? 0.72 : 0.42);
	DIFFUSE_LIGHT += ramp * LIGHT_COLOR / PI;
}
