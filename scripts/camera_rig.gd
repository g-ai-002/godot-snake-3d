class_name CameraRig
extends Node3D

## 固定 3D 镜头：机位锁定面向玩家，只有滚轮缩放与进食推镜、死亡抖动。

var base_distance := 30.0
var distance := 30.0
var target_distance := 30.0
var pitch := deg_to_rad(55.0)
var shake := 0.0

var _base_fov := 44.0
var _punch := 0.0
var _time := 0.0
var _attributes := CameraAttributesPractical.new()

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	camera.fov = _base_fov
	camera.near = 0.1
	camera.far = 320.0
	_configure_attributes()
	_place()


func _configure_attributes() -> void:
	_attributes.dof_blur_far_enabled = true
	_attributes.dof_blur_far_distance = base_distance + 10.0
	_attributes.dof_blur_far_transition = base_distance * 0.9
	_attributes.dof_blur_amount = 0.05
	_attributes.dof_blur_near_enabled = false
	camera.attributes = _attributes


func configure(new_cols: int, new_rows: int) -> void:
	base_distance = maxf(float(new_cols), float(new_rows)) * 1.6 + 10.0
	distance = base_distance
	target_distance = base_distance
	_attributes.dof_blur_far_distance = base_distance + 10.0
	_attributes.dof_blur_far_transition = base_distance * 0.9
	_place()


func zoom(steps: int) -> void:
	target_distance = clampf(
		target_distance * pow(1.1, steps),
		base_distance * 0.55,
		base_distance * 1.75
	)


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


## 进食时的轻微推镜，与 shake 分开，避免影响“吃食物不抖动”的行为约定。
func add_punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func _process(delta: float) -> void:
	_time += delta
	distance = lerpf(distance, target_distance, 1.0 - pow(0.0006, delta))

	_punch = move_toward(_punch, 0.0, delta * 2.2)
	camera.fov = _base_fov - _punch * 1.1

	if shake > 0.01:
		shake = move_toward(shake, 0.0, delta * 1.5)
		camera.h_offset = randf_range(-shake, shake) * 0.35
		camera.v_offset = randf_range(-shake, shake) * 0.35
	else:
		shake = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	_place()


func _place() -> void:
	# 机位固定：方位角锁定为 0，俯仰固定，棋盘正对玩家
	rotation = Vector3.ZERO
	var breath_x := sin(_time * 0.43) * 0.06
	var breath_y := sin(_time * 0.71) * 0.12
	camera.position = Vector3(
		breath_x,
		sin(pitch) * distance + breath_y,
		cos(pitch) * distance
	)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
