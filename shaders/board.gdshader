shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// 白底棋盘：浅灰细格线，无发光、无扫光、无法线扰动。
// 只负责给出走位参照，材质效果交给棋盘上的资产。

uniform vec4 base_color : source_color = vec4(0.99, 0.98, 0.94, 1.0);
uniform vec4 line_color : source_color = vec4(0.81, 0.77, 0.65, 1.0);
uniform vec2 board_size = vec2(20.0, 20.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 grid = abs(fract(world_pos.xz + 0.5) - 0.5) / fwidth(world_pos.xz);
	float line = clamp(min(grid.x, grid.y), 0.0, 1.0);
	ALBEDO = mix(line_color.rgb, base_color.rgb, line);
	ROUGHNESS = 0.65;
	METALLIC = 0.0;
	SPECULAR = 0.2;
}
