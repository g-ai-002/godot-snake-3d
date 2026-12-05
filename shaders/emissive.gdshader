shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// 通用自发光材质：主题色自发光。
// use_vertex_color 用于 MultiMesh 蛇身的逐实例渐变。

uniform vec4 albedo : source_color = vec4(1.0);
uniform float emission_energy = 1.2;
uniform bool use_vertex_color = false;
uniform float roughness_value = 0.18;
uniform float metallic_value = 0.5;
uniform float energy = 0.0;

void fragment() {
	vec3 base = albedo.rgb;
	if (use_vertex_color) {
		base *= COLOR.rgb;
	}

	// 自发光只做点缀，主体明暗交给灯光与顶点色，保证蛇身纹理可读
	ALBEDO = base * 0.8;
	EMISSION = base * emission_energy * (0.35 + energy * 0.9);
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
	SPECULAR = 0.3;
}
