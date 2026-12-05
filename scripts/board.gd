class_name Board
extends RefCounted

## 纯逻辑浮岛：SIZE×SIZE 网格，随机散布互不贴邻的岩石障碍，
## 出生走廊（中心附近）保证畅通。与渲染完全解耦，可无头单测。

const SIZE := 14
const ROCK_COUNT := 9

var rocks: Dictionary = {}


func _init(seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_scatter_rocks(rng)


func _scatter_rocks(rng: RandomNumberGenerator) -> void:
	var spawn := Vector2i(SIZE / 2, SIZE / 2)
	var placed := 0
	var attempts := 0
	while placed < ROCK_COUNT and attempts < 400:
		attempts += 1
		var cell := Vector2i(rng.randi_range(0, SIZE - 1), rng.randi_range(0, SIZE - 1))
		if absi(cell.x - spawn.x) <= 3 and absi(cell.y - spawn.y) <= 2:
			continue
		if rocks.has(cell) or _crowded(cell):
			continue
		rocks[cell] = true
		placed += 1


func _crowded(cell: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if rocks.has(cell + Vector2i(dx, dy)):
				return true
	return false


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < SIZE and cell.y >= 0 and cell.y < SIZE


func is_rock(cell: Vector2i) -> bool:
	return rocks.has(cell)


func blocked(cell: Vector2i) -> bool:
	return not in_bounds(cell) or is_rock(cell)


func random_free_cell(rng: RandomNumberGenerator, occupied: Dictionary) -> Vector2i:
	var free: Array[Vector2i] = []
	for x in SIZE:
		for y in SIZE:
			var cell := Vector2i(x, y)
			if not rocks.has(cell) and not occupied.has(cell):
				free.append(cell)
	if free.is_empty():
		return Vector2i(-999, -999)
	return free[rng.randi_range(0, free.size() - 1)]
