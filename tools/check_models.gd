extends SceneTree

## 资产朝向检查：打印每个 GLB 合并 AABB 的中心与尺寸，
## 蛇头前向应偏 +X（中心 x > 0），浆果/星果应竖直（茎/星面沿 Y）。

func _init() -> void:
	for path in [
		"res://assets/models/snake_head.glb",
		"res://assets/models/snake_body.glb",
		"res://assets/models/berry.glb",
		"res://assets/models/star.glb",
		"res://assets/models/rock.glb",
	]:
		var packed: PackedScene = load(path)
		if packed == null:
			print(path, " -> 加载失败")
			continue
		var node := packed.instantiate()
		var aabb := _combined_aabb(node)
		print(path.get_file(), " center=", aabb.get_center(), " size=", aabb.size)
		node.free()
	quit()


func _combined_aabb(root: Node) -> AABB:
	var result := AABB()
	var found := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var top: Array = stack.pop_back()
		var node: Node = top[0]
		var local: Transform3D = top[1]
		if node is Node3D:
			local = local * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var box := local * (node as MeshInstance3D).mesh.get_aabb()
			result = box if not found else result.merge(box)
			found = true
		for child in node.get_children():
			stack.append([child, local])
	return result
