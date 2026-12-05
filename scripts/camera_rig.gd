class_name CameraRig
extends Node3D

## 环绕轨道相机：鼠标左键拖拽 / Q E 旋转，滚轮缩放；
## 焦点平滑跟随蛇头，菜单里自动慢速环绕，死亡时短暂震屏。

const PITCH_MIN := deg_to_rad(18.0)
const PITCH_MAX := deg_to_rad(72.0)
const DIST_MIN := 7.0
const DIST_MAX := 20.0
const YAW_SPEED := 1.8

var yaw := -PI * 0.25
var pitch := deg_to_rad(40.0)
var distance := 15.0
var auto_spin := false
var focus := Vector3.ZERO

var _camera: Camera3D
var _dragging := false
var _drag_button := MOUSE_BUTTON_NONE
var _shake := 0.0
var _noise := FastNoiseLite.new()
var _shake_time := 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_noise.frequency = 24.0
	_camera.current = true


func shake(strength := 0.5) -> void:
	_shake = strength
	_shake_time = 0.0


## 相机前向投影到地面网格（用于把 WASD 映射成相机相对转向）。
func flat_forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func _process(delta: float) -> void:
	if auto_spin:
		yaw += delta * 0.22
	if Input.is_physical_key_pressed(KEY_Q):
		yaw -= delta * YAW_SPEED
	if Input.is_physical_key_pressed(KEY_E):
		yaw += delta * YAW_SPEED
	_update_camera(delta)


## 每帧由游戏层喂入焦点（通常为蛇头），平滑趋近。
func follow(point: Vector3, delta: float) -> void:
	focus = focus.lerp(point, 1.0 - exp(-7.0 * delta))


func _update_camera(delta: float) -> void:
	position = focus
	var offset := Vector3(
		sin(yaw) * cos(pitch),
		sin(pitch),
		cos(yaw) * cos(pitch)
	) * distance
	_camera.position = offset
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	if _shake > 0.001:
		_shake_time += delta
		_shake = maxf(0.0, _shake - delta * 1.6)
		var n := _noise.get_noise_2d(_shake_time * 40.0, 0.0)
		_camera.position += Vector3(
			n,
			_noise.get_noise_2d(0.0, _shake_time * 40.0),
			0.0
		) * _shake * 0.35


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
			_drag_button = button.button_index
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 1.1, DIST_MIN, DIST_MAX)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 1.1, DIST_MIN, DIST_MAX)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		yaw -= motion.relative.x * 0.006
		pitch = clampf(pitch + motion.relative.y * 0.005, PITCH_MIN, PITCH_MAX)
