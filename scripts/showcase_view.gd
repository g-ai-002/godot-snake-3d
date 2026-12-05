class_name ShowcaseView
extends SubViewportContainer

## 主菜单 3D 展示窗：加载 CI 用 forma-3d 生成的 snake.glb（tools/snake.forma），
## 在独立 SubViewport 里缓慢自转。资产缺失（本地未生成）时自动隐藏，不影响游戏。

const MODEL_PATH := "res://assets/models/snake.glb"
const SPIN_SPEED := 0.55

var _holder: Node3D
var _spin := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 190)

	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.shadow_quality = RenderingServer.SHADOW_QUALITY_SOFT_ULTRA
	add_child(viewport)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.9, 0.95)
	environment.ambient_light_energy = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.environment = environment
	viewport.add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	key.light_energy = 1.35
	key.light_color = Color(1.0, 0.96, 0.9)
	viewport.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-22.0, 138.0, 0.0)
	rim.light_energy = 0.7
	rim.light_color = Color(0.65, 0.8, 1.0)
	viewport.add_child(rim)

	_holder = Node3D.new()
	viewport.add_child(_holder)

	var camera := Camera3D.new()
	camera.fov = 38.0
	camera.position = Vector3(0.0, 8.5, 14.5)
	viewport.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0.0, 0.7, 0.0), Vector3.UP)

	_load_model()


func _process(delta: float) -> void:
	if _holder == null or not is_visible_in_tree():
		return
	_spin += delta * SPIN_SPEED
	_holder.rotation.y = _spin


func _load_model() -> void:
	if not ResourceLoader.exists(MODEL_PATH):
		# 资产未生成（本地没跑 forma-3d）：隐藏展示窗，菜单布局保持原样
		visible = false
		set_process(false)
		return
	var scene: PackedScene = load(MODEL_PATH)
	if scene == null:
		visible = false
		set_process(false)
		return
	var model := scene.instantiate() as Node3D
	if model == null:
		visible = false
		set_process(false)
		return
	_holder.add_child(model)
