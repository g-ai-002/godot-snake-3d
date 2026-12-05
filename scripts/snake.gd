class_name SnakeLogic
extends RefCounted

## 纯逻辑蛇：head-first 格点队列 + 最多两格的转向缓冲。
## 撞击与越界判定由游戏层结合棋盘完成，这里只负责推进与转向。


var cells: Array[Vector2i] = []
var dir := Vector2i(1, 0)
var pending: Array[Vector2i] = []


func _init(start_cell: Vector2i, start_dir: Vector2i, length := 3) -> void:
	dir = start_dir
	for i in length:
		cells.append(start_cell - start_dir * i)


## 缓冲一个转向意图：与当前（或队尾）方向相同、相反，或缓冲已满时忽略。
func queue_direction(d: Vector2i) -> void:
	var last := dir
	if not pending.is_empty():
		last = pending[pending.size() - 1]
	if d == last or d == -last:
		return
	if pending.size() >= 2:
		return
	pending.append(d)


## 本步实际生效的方向：有缓冲转向则用缓冲队首，否则用当前方向。
## 判定（撞墙/吃食物）必须与 advance 的实际移动一致。
func effective_dir() -> Vector2i:
	return pending[0] if not pending.is_empty() else dir


func next_head() -> Vector2i:
	return cells[0] + effective_dir()


## 推进一步：先消费一个缓冲转向，再前进；grow 时保留尾节。
func advance(grow: bool) -> void:
	if not pending.is_empty():
		dir = pending.pop_front()
	cells.push_front(cells[0] + dir)
	if not grow:
		cells.pop_back()
