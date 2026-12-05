class_name FoodView
extends Node3D

## 食物视觉层：forma 浆果 / 星果模型（底面贴地 + 悬浮旋转，缺资产退回
## 程序化球体）。星果临近消失时用本体缩放脉冲提醒。

const MODELS := {
	"berry": "res://assets/models/berry.glb",
	"star": "res://assets/models/star.glb",
}
const SIZES := { "berry": 0.52, "star": 0.62 }

var kind := "berry"

var _holder: Node3D
var _fallback: MeshInstance3D
var _urgent := false
var _time := 0.0


func configure(new_kind: String) -> void:
	kind = new_kind
	_rebuild_model()


func set_urgent(value: bool) -> void:
	_urgent = value


func _ready() -> void:
	configure(kind)


func _process(delta: float) -> void:
	_time += delta
	var bob := 0.12 + sin(_time * 2.6) * 0.07
	var scale_pulse := 1.0
	if _urgent:
		scale_pulse = 1.0 + 0.18 * absf(sin(_time * 9.0))
	if _holder != null:
		_holder.position.y = bob
		_holder.rotation.y += delta * (1.4 if kind == "star" else 0.8)
		_holder.scale = Vector3.ONE * scale_pulse
	if _fallback != null:
		_fallback.position.y = 0.24 + bob
		_fallback.scale = Vector3.ONE * scale_pulse


func _rebuild_model() -> void:
	if _holder != null:
		_holder.queue_free()
		_holder = null
	if _fallback != null:
		_fallback.queue_free()
		_fallback = null
	var path: String = MODELS.get(kind, "")
	_holder = ModelLib.spawn(path, SIZES.get(kind, 0.5), "bottom")
	if _holder != null:
		add_child(_holder)
		# 浆果高光泽鲜亮，星果带自发光在暮色里可读。
		if kind == "berry":
			ModelLib.tune_surfaces(_holder, 0.2, 0.05)
		else:
			ModelLib.tune_surfaces(_holder, 0.25, 0.1, 0.55)
		return
	var color := Palette.BERRY if kind == "berry" else Palette.STAR
	_fallback = ModelLib.fallback_sphere(0.24, color)
	_fallback.position = Vector3(0.0, 0.24, 0.0)
	add_child(_fallback)
