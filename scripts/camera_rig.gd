class_name CameraRig
extends Node3D

## 固定机位相机：锁定在蛇头出发方向（+X）的正后方，屏幕上方即前进方向，
## 只保留约 18° 的侧倾维持立体感，以及滚轮缩放与死亡震屏；
## 焦点由游戏层喂入（对局跟随蛇头，菜单看岛心）。

const YAW := -PI * 0.5 - deg_to_rad(18.0)
const PITCH := deg_to_rad(40.0)
const DIST_MIN := 7.0
const DIST_MAX := 20.0

var distance := 15.0
var focus := Vector3.ZERO

var _camera: Camera3D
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


## 机位前向投影到地面网格（WASD 映射成世界网格方向）。
func flat_forward() -> Vector2:
	return Vector2(-sin(YAW), -cos(YAW))


func _process(delta: float) -> void:
	position = focus
	var offset := Vector3(
		sin(YAW) * cos(PITCH),
		sin(PITCH),
		cos(YAW) * cos(PITCH)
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


## 每帧由游戏层喂入焦点（通常为蛇头），平滑趋近。
func follow(point: Vector3, delta: float) -> void:
	focus = focus.lerp(point, 1.0 - exp(-7.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 1.1, DIST_MIN, DIST_MAX)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 1.1, DIST_MIN, DIST_MAX)
