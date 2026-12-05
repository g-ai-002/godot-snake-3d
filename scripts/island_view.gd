class_name IslandView
extends Node3D

## 浮岛外观：双色草地砖（MultiMesh）、岩土裙边底座、随机岩石与
## 岛下远处的暮色海面。每次开新局按 Board 重建。

const TILE_MARGIN := 0.03
const TILE_HEIGHT := 0.16
const ROCK_MODEL := "res://assets/models/rock.glb"

var _rock_rng := RandomNumberGenerator.new()


func rebuild(board: Board) -> void:
	for child in get_children():
		child.queue_free()
	_rock_rng.randomize()
	_build_tiles(board)
	_build_skirt()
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
		multimesh.mesh = mesh
		multimesh.instance_count = cells.size()
		for i in cells.size():
			var cell := cells[i]
			var transform := Transform3D.IDENTITY
			transform.origin = Vector3(cell.x - half, -TILE_HEIGHT * 0.5, cell.y - half)
			multimesh.set_instance_transform(i, transform)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Palette.GRASS_A if variant == 0 else Palette.GRASS_B
		material.roughness = 0.85
		node.material_override = material
		add_child(node)


func _build_skirt() -> void:
	var skirt := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(Board.SIZE - 0.36, 1.1, Board.SIZE - 0.36)
	skirt.mesh = box
	skirt.position = Vector3(0.0, -0.55 - TILE_HEIGHT * 0.5, 0.0)
	skirt.material_override = _mat(Palette.EARTH)
	add_child(skirt)

	var deep := MeshInstance3D.new()
	var deep_box := BoxMesh.new()
	deep_box.size = Vector3(Board.SIZE - 1.4, 1.3, Board.SIZE - 1.4)
	deep.mesh = deep_box
	deep.position = Vector3(0.0, -1.7, 0.0)
	deep.material_override = _mat(Palette.EARTH_DEEP)
	add_child(deep)


func _build_rocks(board: Board) -> void:
	for cell: Vector2i in board.rocks.keys():
		var holder := ModelLib.spawn(ROCK_MODEL, _rock_rng.randf_range(0.78, 1.0))
		if holder == null:
			holder = ModelLib.fallback_sphere(0.42, Palette.ROCK)
			holder.scale = Vector3(1.0, 0.72, 0.9)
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
