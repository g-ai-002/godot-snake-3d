class_name FoodView
extends Node3D

## 食物视觉层：forma 浆果 / 星果模型（缺资产退回程序化球体），
## 悬浮旋转 + 底部柔光环。星果临近消失时闪烁提醒。

const MODELS := {
	"berry": "res://assets/models/berry.glb",
	"star": "res://assets/models/star.glb",
}
const SIZES := { "berry": 0.52, "star": 0.62 }

var kind := "berry"

var _holder: Node3D
var _fallback: MeshInstance3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _urgent := false
var _time := 0.0


func configure(new_kind: String) -> void:
	kind = new_kind
	_rebuild_model()
	var color := Palette.BERRY if kind == "berry" else Palette.STAR
	_ring_material.albedo_color = Color(color, 0.4)
	_ring_material.emission = color


func set_urgent(value: bool) -> void:
	_urgent = value


func _ready() -> void:
	_ring_material = StandardMaterial3D.new()
	_ring_material.emission_enabled = true
	_ring_material.emission_energy_multiplier = 1.6
	_ring_material.roughness = 0.3
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.4
	torus.rings = 32
	torus.ring_segments = 6
	ring.mesh = torus
	ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	ring.material_override = _ring_material
	ring.position = Vector3(0.0, -0.22, 0.0)
	add_child(ring)
	_ring = ring
	configure(kind)


func _process(delta: float) -> void:
	_time += delta
	var bob := 0.1 + sin(_time * 2.6) * 0.07
	if _holder != null:
		_holder.position.y = bob
		_holder.rotation.y += delta * (1.4 if kind == "star" else 0.8)
	if _fallback != null:
		_fallback.position.y = bob
	var blink := 1.0
	if _urgent:
		blink = 0.35 + 0.65 * absf(sin(_time * 9.0))
	var pulse := (1.0 + sin(_time * 3.0) * 0.08) * blink
	_ring.scale = Vector3(pulse, pulse, pulse)


func _rebuild_model() -> void:
	if _holder != null:
		_holder.queue_free()
		_holder = null
	if _fallback != null:
		_fallback.queue_free()
		_fallback = null
	var path: String = MODELS.get(kind, "")
	_holder = ModelLib.spawn(path, SIZES.get(kind, 0.5))
	if _holder != null:
		add_child(_holder)
		return
	var color := Palette.BERRY if kind == "berry" else Palette.STAR
	_fallback = ModelLib.fallback_sphere(0.24, color)
	add_child(_fallback)
