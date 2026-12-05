class_name SnakeView
extends Node3D

## 蛇的视觉层：格点逻辑 + 帧间插值。体节是 forma 体节模型实例池，
## 蛇头用 forma 蛇头模型随移动方向转向。资产缺失时退回程序化球体。

const HEAD_MODEL := "res://assets/models/snake_head.glb"
const BODY_MODEL := "res://assets/models/snake_body.glb"
const HEAD_SIZE := 0.84
const BODY_SIZE := 0.76
const SEGMENT_Y := 0.32
## GLB 蛇头模型的前向轴修正（forma +X 前向 → Godot yaw）。
const HEAD_YAW_OFFSET := 0.0

var _segments: Array[Node3D] = []
var _fall_tween: Tween
var _pulse_tween: Tween


func clear_all() -> void:
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	for segment in _segments:
		segment.queue_free()
	_segments.clear()
	position = Vector3.ZERO
	rotation = Vector3.ZERO


## 用插值同步体节位置：t ∈ [0,1]，prev_cells 是上一步的格点快照。
func sync(cells: Array[Vector2i], prev_cells: Array[Vector2i], t: float) -> void:
	_ensure_pool(cells.size())
	for i in _segments.size():
		var segment := _segments[i]
		var active := i < cells.size()
		segment.visible = active
		if not active:
			continue
		var to := Game.cell_to_world(cells[i])
		var from := to
		if i < prev_cells.size():
			from = Game.cell_to_world(prev_cells[i])
		elif i > 0:
			from = Game.cell_to_world(cells[i - 1])
		segment.position = from.lerp(to, t) + Vector3(0.0, SEGMENT_Y, 0.0)
		if i == 0:
			var move := to - from
			if move.length_squared() > 0.0001:
				segment.rotation.y = atan2(-move.z, move.x) + HEAD_YAW_OFFSET


## 吃到食物时蛇头的脉冲。
func pulse() -> void:
	if _segments.is_empty():
		return
	var head := _segments[0]
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	head.scale = Vector3.ONE
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(head, "scale", Vector3.ONE * 1.22, 0.09)
	_pulse_tween.tween_property(head, "scale", Vector3.ONE, 0.16)


## 坠入虚空：整条蛇滑出边界后下坠。
func begin_fall(dir: Vector2i) -> void:
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	var slide := Vector3(dir.x, 0.0, dir.y) * 0.9
	_fall_tween = create_tween()
	_fall_tween.set_parallel(true)
	_fall_tween.tween_property(self, "position", position + slide + Vector3(0.0, -9.0, 0.0), 1.1)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fall_tween.tween_property(self, "rotation:z", -0.7, 1.1).set_trans(Tween.TRANS_QUAD)


func _ensure_pool(count: int) -> void:
	while _segments.size() < count:
		var index := _segments.size()
		var segment: Node3D
		if index == 0:
			segment = ModelLib.spawn(HEAD_MODEL, HEAD_SIZE)
			if segment == null:
				segment = ModelLib.fallback_sphere(0.34, Palette.SNAKE_HEAD)
		else:
			segment = ModelLib.spawn(BODY_MODEL, BODY_SIZE)
			if segment == null:
				segment = ModelLib.fallback_sphere(0.3, Palette.SNAKE_BODY)
		add_child(segment)
		_segments.append(segment)
