class_name FoodView
extends Node3D

## 3D 食物/道具：forma-3d 模型内核（苹果 + 五种道具，缺资产时退回程序化几何）
## + 悬浮光环 + 地面光环 + 冲天光柱 + 点光源 + 环绕粒子。光柱让玩家在任意镜头
## 角度都能一眼定位食物。

const KIND_COLORS := {
	"speed_up": Color("#ffd166"),
	"slow_down": Color("#6ec6ff"),
	"shield": Color("#c09bff"),
	"magnet": Color("#ff8fd1"),
	"double": Color("#ffe066"),
}

const MODEL_PATHS := {
	"": "res://assets/models/apple.glb",
	"speed_up": "res://assets/models/speed_up.glb",
	"slow_down": "res://assets/models/slow_down.glb",
	"shield": "res://assets/models/shield.glb",
	"magnet": "res://assets/models/magnet.glb",
	"double": "res://assets/models/double.glb",
}
const MODEL_SIZE := 0.52

var colors: Dictionary = Palette.get_theme("neon")
var kind := ""

var _pivot: Node3D
var _mesh: MeshInstance3D
var _models: Dictionary = {}
var _material: ShaderMaterial
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _ground_ring: MeshInstance3D
var _ground_ring_material: StandardMaterial3D
var _beam: MeshInstance3D
var _beam_material: ShaderMaterial
var _light: OmniLight3D
var _particles: GPUParticles3D
var _particle_material: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)

	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/food.gdshader")
	_mesh = MeshInstance3D.new()
	_mesh.material_override = _material
	_pivot.add_child(_mesh)

	_load_models()

	_ring_material = StandardMaterial3D.new()
	_ring_material.emission_enabled = true
	_ring_material.emission_energy_multiplier = 3.0
	_ring_material.roughness = 0.2
	_ring_material.metallic = 0.7
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.585
	torus.rings = 40
	torus.ring_segments = 8
	_ring.mesh = torus
	_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ring.material_override = _ring_material
	_pivot.add_child(_ring)

	# 地面光环：把食物和棋盘连起来，避免“漂浮的图标”感
	_ground_ring_material = StandardMaterial3D.new()
	_ground_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ground_ring_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ground_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ground_torus := TorusMesh.new()
	ground_torus.inner_radius = 0.52
	ground_torus.outer_radius = 0.72
	ground_torus.rings = 40
	ground_torus.ring_segments = 6
	_ground_ring = MeshInstance3D.new()
	_ground_ring.mesh = ground_torus
	_ground_ring.material_override = _ground_ring_material
	_ground_ring.position = Vector3(0.0, -0.5, 0.0)
	add_child(_ground_ring)

	_beam_material = ShaderMaterial.new()
	_beam_material.shader = preload("res://shaders/beam.gdshader")
	_beam = MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.06
	beam_mesh.bottom_radius = 0.42
	beam_mesh.height = 6.5
	beam_mesh.radial_segments = 20
	beam_mesh.rings = 1
	_beam.mesh = beam_mesh
	_beam.material_override = _beam_material
	_beam.position = Vector3(0.0, 2.7, 0.0)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)

	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.light_energy = 1.4
	_light.shadow_enabled = false
	_light.light_volumetric_fog_energy = 2.0
	_pivot.add_child(_light)

	_particles = GPUParticles3D.new()
	_particles.amount = 26
	_particles.lifetime = 1.4
	_particles.preprocess = 1.0
	_particles.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.42
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 180.0
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 0.9
	process.gravity = Vector3(0.0, 0.5, 0.0)
	process.scale_min = 0.4
	process.scale_max = 1.3
	_particles.process_material = process
	var spark := SphereMesh.new()
	spark.radius = 0.028
	spark.height = 0.056
	_particle_material = StandardMaterial3D.new()
	_particle_material.emission_enabled = true
	_particle_material.emission_energy_multiplier = 6.0
	spark.material = _particle_material
	_particles.draw_pass_1 = spark
	_particles.visibility_aabb = AABB(Vector3(-2.0, -2.0, -2.0), Vector3(4.0, 4.0, 4.0))
	_pivot.add_child(_particles)


func configure(new_kind: String, new_colors: Dictionary) -> void:
	kind = new_kind
	colors = new_colors
	var color := current_color()
	_material.set_shader_parameter("base_color", color)
	_material.set_shader_parameter("core_color", color.lightened(0.55))

	var active: Node3D = _models.get(kind)
	for model_kind in _models:
		var model: Node3D = _models[model_kind]
		model.visible = model == active
	_mesh.visible = active == null
	if active == null:
		_mesh.mesh = _shape_mesh(kind)
		_mesh.scale = Vector3(1.55, 1.0, 1.0) if kind == "double" else Vector3.ONE

	_ring_material.albedo_color = Color(color, 0.35)
	_ring_material.emission = color
	_ground_ring_material.albedo_color = Color(color, 0.55)
	_beam_material.set_shader_parameter("beam_color", color)
	_beam_material.set_shader_parameter("strength", 0.55 if kind == "" else 0.75)
	_light.light_color = color
	_particle_material.albedo_color = color
	_particle_material.emission = color
	_particles.emitting = true


func current_color() -> Color:
	if kind == "":
		return colors["food"]
	return KIND_COLORS.get(kind, colors["accent"])


func _process(delta: float) -> void:
	_time += delta
	_pivot.position.y = 0.12 + sin(_time * 2.4) * 0.1
	_pivot.rotation.y += delta * 0.9
	var pulse := 1.0 + sin(_time * 2.0) * 0.06
	_ring.scale = Vector3(pulse, pulse, pulse)
	_ground_ring.scale = Vector3(pulse, 1.0, pulse)
	_beam.rotation.y += delta * 0.35
	_beam_material.set_shader_parameter("strength", (0.5 if kind == "" else 0.7) + sin(_time * 3.0) * 0.12)
	_light.light_energy = 1.3 + sin(_time * 3.5) * 0.35


static var _shape_cache: Dictionary = {}


func _shape_mesh(shape_kind: String) -> Mesh:
	if _shape_cache.has(shape_kind):
		return _shape_cache[shape_kind]
	var result: Mesh
	match shape_kind:
		"speed_up":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.46, 0.5, 0.46)
			result = prism
		"slow_down":
			var box := BoxMesh.new()
			box.size = Vector3(0.44, 0.44, 0.44)
			result = box
		"shield":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.18
			torus.outer_radius = 0.3
			torus.rings = 24
			torus.ring_segments = 8
			result = torus
		"magnet":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.2
			cylinder.bottom_radius = 0.28
			cylinder.height = 0.5
			result = cylinder
		"double":
			var sphere := SphereMesh.new()
			sphere.radius = 0.24
			sphere.height = 0.48
			result = sphere
		_:
			var apple := SphereMesh.new()
			apple.radius = 0.26
			apple.height = 0.52
			result = apple
	_shape_cache[shape_kind] = result
	return result


func _load_models() -> void:
	for kind_key in MODEL_PATHS:
		var path: String = MODEL_PATHS[kind_key]
		var model := _spawn_model(path, MODEL_SIZE, kind_key != "")
		if model != null:
			_models[kind_key] = model


func _spawn_model(path: String, target_size: float, theme_all: bool) -> Node3D:
	# 主题规则：苹果只给果身换主题色（果柄叶子保留自然色），
	# 道具整体套食物着色器，跟随道具颜色发光。
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path)
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	if model == null:
		return null
	var holder := Node3D.new()
	holder.visible = false
	_pivot.add_child(holder)
	holder.add_child(model)

	var center := Vector3.ZERO
	var extents := Vector3.ZERO
	var count := 0
	var meshes := _collect_meshes(model)
	for mesh in meshes:
		if mesh.mesh == null:
			continue
		var local := _relative_transform(mesh, holder)
		var aabb := local * mesh.mesh.get_aabb()
		center += aabb.get_center()
		extents = extents.max(aabb.size)
		count += 1
	if count == 0:
		holder.queue_free()
		return null

	var max_dim := maxf(extents.x, maxf(extents.y, extents.z))
	if max_dim > 0.0001:
		holder.scale = Vector3.ONE * (target_size / max_dim)
	model.position = -center / float(count)

	for mesh in meshes:
		if theme_all or String(mesh.name).to_lower().begins_with("apple"):
			mesh.material_override = _material
	return holder


func _relative_transform(node: Node3D, container: Node3D) -> Transform3D:
	var local := Transform3D.IDENTITY
	var current: Node3D = node
	while current != null and current != container:
		local = current.transform * local
		current = current.get_parent() as Node3D
	return local


func _collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		result.append(root)
	for child in root.get_children():
		result.append_array(_collect_meshes(child))
	return result
