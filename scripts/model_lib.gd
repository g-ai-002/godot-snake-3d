class_name ModelLib
extends RefCounted

## forma-3d 生成的 GLB 加载工具：实例化场景、按 AABB 归一化尺寸并挪到
## 原点（anchor="center" 几何居中，"bottom" 底面贴 y=0 且水平居中，适合
## 立在地面上的食物/道具）。资产缺失时返回 null，调用方自行退回程序化几何体。


static func spawn(path: String, target_size: float, anchor := "center") -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	if model == null:
		return null
	var holder := Node3D.new()
	holder.add_child(model)

	var meshes := collect_meshes(model)
	var center := Vector3.ZERO
	var extents := Vector3.ZERO
	var min_y := INF
	var count := 0
	for mesh in meshes:
		if mesh.mesh == null:
			continue
		var aabb := relative_transform(mesh, holder) * mesh.mesh.get_aabb()
		center += aabb.get_center()
		min_y = minf(min_y, aabb.position.y)
		extents = extents.max(aabb.size)
		count += 1
	if count == 0:
		holder.queue_free()
		return null

	var max_dim := maxf(extents.x, maxf(extents.y, extents.z))
	if max_dim > 0.0001:
		holder.scale = Vector3.ONE * (target_size / max_dim)
	if anchor == "bottom":
		model.position = Vector3(-center.x / count, -min_y, -center.z / count)
	else:
		model.position = -center / float(count)
	return holder


static func fallback_sphere(radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	instance.material_override = material
	return instance


static func collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		result.append(root)
	for child in root.get_children():
		result.append_array(collect_meshes(child))
	return result


static func relative_transform(node: Node3D, container: Node3D) -> Transform3D:
	var local := Transform3D.IDENTITY
	var current: Node3D = node
	while current != null and current != container:
		local = current.transform * local
		current = current.get_parent() as Node3D
	return local
