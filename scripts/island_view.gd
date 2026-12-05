class_name IslandView
extends Node3D

## 浮岛外观：双色草地砖（MultiMesh，逐块明度微差）、收腰岩锥底座与
## 底部悬挂碎石、随机岩石、岛下远处的暮色海面。每次开新局按 Board 重建。

const TILE_MARGIN := 0.03
const TILE_HEIGHT := 0.16
const ROCK_MODEL := "res://assets/models/rock.glb"

var _rock_rng := RandomNumberGenerator.new()


func rebuild(board: Board) -> void:
	for child in get_children():
		child.queue_free()
	_rock_rng.randomize()
	_build_tiles(board)
	_build_base()
	_build_rocks(board)
	_build_sea()


func _build_tiles(board: Board) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0 - TILE_MARGIN * 2.0, TILE_HEIGHT, 1.0 - TILE_MARGIN * 2.0)
	var half := float(Board.SIZE - 1) * 0.5
	for variant in 2:
		var cells: Array[Vector2i] = []
		for x in Board.SIZE:
			for y in Board.SIZE:
				if (x + y) % 2 == variant:
					cells.append(Vector2i(x, y))
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = mesh
		multimesh.instance_count = cells.size()
		var base := Palette.GRASS_A if variant == 0 else Palette.GRASS_B
		for i in cells.size():
			var cell := cells[i]
			var transform := Transform3D.IDENTITY
			transform.origin = Vector3(cell.x - half, -TILE_HEIGHT * 0.5, cell.y - half)
			multimesh.set_instance_transform(i, transform)
			var shade := _rock_rng.randf_range(0.9, 1.08)
			var tint := Color(base.r * shade, base.g * shade, base.b * shade)
			multimesh.set_instance_color(i, tint.srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.85
		node.material_override = material
		add_child(node)


## 悬浮岛底座：收腰岩锥（下小上大）+ 锥底随机悬挂的碎石，避免两个方盒的呆板感。
func _build_base() -> void:
	var island_radius := float(Board.SIZE) * 0.5 + 0.2
	var cone := MeshInstance3D.new()
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = island_radius
	cone_mesh.bottom_radius = island_radius * 0.22
	cone_mesh.height = 3.4
	cone_mesh.radial_segments = 12
	cone_mesh.rings = 1
	cone.mesh = cone_mesh
	cone.position = Vector3(0.0, -0.16 - 1.7, 0.0)
	cone.material_override = _mat(Palette.EARTH)
	add_child(cone)

	var tip := MeshInstance3D.new()
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = island_radius * 0.22
	tip_mesh.bottom_radius = 0.12
	tip_mesh.height = 1.6
	tip_mesh.radial_segments = 10
	tip.mesh = tip_mesh
	tip.position = Vector3(0.0, -0.16 - 3.4 - 0.8, 0.0)
	tip.material_override = _mat(Palette.EARTH_DEEP)
	add_child(tip)

	for i in 5:
		var chunk := MeshInstance3D.new()
		var chunk_mesh := BoxMesh.new()
		var size := _rock_rng.randf_range(0.5, 1.4)
		chunk_mesh.size = Vector3(size, size * _rock_rng.randf_range(0.7, 1.3), size)
		chunk.mesh = chunk_mesh
		var angle := TAU * float(i) / 5.0 + _rock_rng.randf_range(-0.4, 0.4)
		var ring := island_radius * _rock_rng.randf_range(0.15, 0.75)
		chunk.position = Vector3(
			cos(angle) * ring,
			-0.16 - 3.4 - _rock_rng.randf_range(0.6, 2.4),
			sin(angle) * ring
		)
		chunk.rotation = Vector3(
			_rock_rng.randf_range(-0.5, 0.5),
			_rock_rng.randf_range(0.0, TAU),
			_rock_rng.randf_range(-0.5, 0.5)
		)
		chunk.material_override = _mat(Palette.ROCK)
		add_child(chunk)


func _build_rocks(board: Board) -> void:
	for cell: Vector2i in board.rocks.keys():
		var holder := ModelLib.spawn(ROCK_MODEL, _rock_rng.randf_range(0.78, 1.0))
		if holder == null:
			holder = ModelLib.fallback_sphere(0.42, Palette.ROCK)
			holder.scale = Vector3(1.0, 0.72, 0.9)
		else:
			# 岩石全哑光，与高光泽的食物拉开材质档次。
			ModelLib.tune_surfaces(holder, 0.95, 0.0)
		holder.position = Game.cell_to_world(cell) + Vector3(0.0, 0.3, 0.0)
		holder.rotation.y = _rock_rng.randf_range(0.0, TAU)
		add_child(holder)


func _build_sea() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	sea.mesh = plane
	sea.position = Vector3(0.0, -14.0, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Palette.GROUND_BOTTOM
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sea.material_override = material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


static func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
