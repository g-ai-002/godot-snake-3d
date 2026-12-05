class_name Game
extends Node3D

## 游戏主控：状态机（菜单演示 / 倒计时 / 对局 / 暂停 / 坠落 / 结算）、
## 节奏步进、食物与星果、相机相对转向输入、自动驾驶演示。
## 场景内其余节点全部由代码搭建，便于无头测试。

enum State { MENU, COUNTDOWN, PLAYING, PAUSED, FALLING, OVER }
enum Step { MOVED, ATE_BERRY, ATE_STAR, DEAD }

const CELL := 1.0
const BASE_STEP_MS := 240.0
const MIN_STEP_MS := 110.0
const STEP_RAMP_MS := 6.0
const BERRY_SCORE := 10
const STAR_SCORE := 30
const STAR_GROW := 2
const STAR_LIFETIME := 6.0
const STAR_URGENT := 2.0
const BERRIES_PER_STAR := 5
const COUNTDOWN_TOTAL := 2.4
const FALL_TIME := 1.4
const DEMO_RESPAWN := 1.2

var state: int = State.MENU
var auto_tick := true

var board: Board
var snake: SnakeLogic
var rng := RandomNumberGenerator.new()

var score := 0
var berries_eaten := 0
var step_ms := BASE_STEP_MS
var countdown_left := 0.0
var star_left := 0.0
var star_cell := Vector2i(-999, -999)
var food_cell := Vector2i(-999, -999)
var grow_debt := 0
var fall_left := 0.0
var demo_respawn := 0.0
var last_result: int = Step.MOVED

var island: IslandView
var snake_view: SnakeView
var food_view: FoodView
var camera_rig: CameraRig
var hud: Hud

var _accum := 0.0
var _prev_cells: Array[Vector2i] = []


func _ready() -> void:
	_build_environment()
	_build_sun()

	island = IslandView.new()
	add_child(island)
	snake_view = SnakeView.new()
	add_child(snake_view)
	food_view = FoodView.new()
	add_child(food_view)
	camera_rig = CameraRig.new()
	add_child(camera_rig)
	hud = Hud.new()
	add_child(hud)
	hud.build(SaveData.best, SaveData.muted)
	hud.start_pressed.connect(start_game)
	hud.resume_pressed.connect(toggle_pause)
	hud.restart_pressed.connect(start_game)
	hud.menu_pressed.connect(enter_menu)
	hud.mute_toggled.connect(func(value: bool) -> void:
		SaveData.muted = value
		SaveData.save_data()
		Sfx.set_muted(value)
	)
	hud.set_speed(SaveData.speed_mode)
	hud.speed_toggled.connect(func(mode: int) -> void:
		SaveData.speed_mode = mode
		SaveData.save_data()
		hud.set_speed(mode)
	)
	Sfx.set_muted(SaveData.muted)
	Sfx.start_music()

	enter_menu()


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Palette.SKY_TOP
	sky_material.sky_horizon_color = Palette.SKY_HORIZON
	sky_material.ground_bottom_color = Palette.GROUND_BOTTOM
	sky_material.ground_horizon_color = Palette.GROUND_HORIZON
	sky_material.sun_angle_max = deg_to_rad(20.0)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Palette.AMBIENT
	environment.ambient_light_energy = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Palette.FOG_COLOR
	environment.fog_density = 0.0035
	environment.fog_sky_affect = 0.05
	environment.fog_aerial_perspective = 0.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.05
	environment.ssao_enabled = true
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.15
	environment.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _build_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Palette.SUN_COLOR
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-34.0, -38.0, 0.0)
	# 轮廓光：低强度冷色补光从主光反方向打，背光面不再死灰；不开阴影避免双影。
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.68, 0.95)
	rim.light_energy = 0.3
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-20.0, 142.0, 0.0)
	add_child(rim)


static func cell_to_world(cell: Vector2i) -> Vector3:
	var half := float(Board.SIZE - 1) * 0.5
	return Vector3(float(cell.x) - half, 0.0, float(cell.y) - half)


func enter_menu() -> void:
	state = State.MENU
	_new_run()
	hud.show_menu(SaveData.best)


func start_game() -> void:
	state = State.COUNTDOWN
	_new_run()
	countdown_left = COUNTDOWN_TOTAL
	hud.show_countdown(3)
	hud.update_game(score, snake.cells.size(), _speed_level(), 0.0, false)


func begin_play() -> void:
	state = State.PLAYING
	_accum = 0.0
	hud.show_game()
	Sfx.play("go")


func toggle_pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		hud.show_pause()
	elif state == State.PAUSED:
		state = State.PLAYING
		hud.hide_pause()


## 供测试与逐帧推进共用的入口。
func advance(delta: float) -> void:
	match state:
		State.MENU:
			_advance_menu(delta)
		State.COUNTDOWN:
			_advance_countdown(delta)
		State.PLAYING:
			_advance_playing(delta)
		State.FALLING:
			fall_left -= delta
			if fall_left <= 0.0:
				_finish_game()
		_:
			pass


func _process(delta: float) -> void:
	if auto_tick:
		advance(delta)


func _advance_menu(delta: float) -> void:
	if demo_respawn > 0.0:
		demo_respawn -= delta
		if demo_respawn <= 0.0:
			_reset_snake()
			_sync_view()
			return
	_accum += delta
	while _accum >= _step_seconds() and demo_respawn <= 0.0:
		_accum -= _step_seconds()
		_demo_think()
		_run_step(true)


func _advance_countdown(delta: float) -> void:
	countdown_left -= delta
	if countdown_left <= 0.0:
		begin_play()
		return
	hud.show_countdown(int(ceil(countdown_left / 0.8)))


func _advance_playing(delta: float) -> void:
	if star_left > 0.0:
		star_left -= delta
		food_view.set_urgent(star_left < STAR_URGENT)
		if star_left <= 0.0:
			star_cell = Vector2i(-999, -999)
			food_view.configure("berry")
			food_view.set_urgent(false)
			_move_food_to_cell()
	if auto_tick:
		_accum += delta
		var step_seconds := _step_seconds()
		while _accum >= step_seconds and state == State.PLAYING:
			_accum -= step_seconds
			if _run_step(false) == Step.DEAD:
				break
	food_view.position = Game.cell_to_world(_active_food_cell())
	hud.update_game(
		score,
		snake.cells.size() + grow_debt,
		_speed_level(),
		maxf(star_left, 0.0) / STAR_LIFETIME,
		star_left > 0.0
	)


func _active_food_cell() -> Vector2i:
	return star_cell if star_left > 0.0 else food_cell


func _speed_level() -> int:
	return int((BASE_STEP_MS - step_ms) / STEP_RAMP_MS) + 1


## 实际步进秒数：逻辑节奏 × 玩家选择的速度档位系数。
func _step_seconds() -> float:
	return step_ms / 1000.0 * SaveData.pace_factor()


## 执行一步逻辑并返回结果；由节奏循环、演示与测试共同调用。
func step_now() -> int:
	_prev_cells = snake.cells.duplicate()
	var next := snake.next_head()
	var eats_berry := next == food_cell
	var eats_star := star_left > 0.0 and next == star_cell
	var grow := eats_berry or eats_star or grow_debt > 0
	var tail := snake.cells[snake.cells.size() - 1]
	if board.blocked(next):
		return Step.DEAD
	if snake.cells.has(next) and not (next == tail and not grow):
		return Step.DEAD
	snake.advance(grow)
	if grow_debt > 0 and not (eats_berry or eats_star):
		grow_debt -= 1

	var result: int = Step.MOVED
	if eats_berry:
		result = Step.ATE_BERRY
		score += BERRY_SCORE
		berries_eaten += 1
		step_ms = maxf(MIN_STEP_MS, BASE_STEP_MS - STEP_RAMP_MS * berries_eaten)
		Sfx.play("eat")
		_maybe_spawn_star()
		_spawn_food()
	elif eats_star:
		result = Step.ATE_STAR
		score += STAR_SCORE
		grow_debt += STAR_GROW - 1
		star_cell = Vector2i(-999, -999)
		star_left = 0.0
		step_ms = maxf(MIN_STEP_MS, step_ms - STEP_RAMP_MS * 3.0)
		Sfx.play("star")
		food_view.configure("berry")
		_spawn_food()
	last_result = result
	return result


## 一次节奏 tick：菜单演示死亡自动重生，对局死亡进入坠落或直接结算。
func _run_step(demo: bool) -> int:
	if not demo and state != State.PLAYING:
		return last_result
	var result := step_now()
	if result != Step.DEAD:
		_sync_view()
		return result
	if demo:
		demo_respawn = DEMO_RESPAWN
		_accum = 0.0
		_reset_snake()
		return Step.DEAD
	var next := snake.next_head()
	if not board.in_bounds(next):
		state = State.FALLING
		fall_left = FALL_TIME
		snake_view.begin_fall(snake.dir)
	else:
		camera_rig.shake(0.7)
		_finish_game()
	Sfx.play("death")
	return Step.DEAD


func _finish_game() -> void:
	state = State.OVER
	var record := score > SaveData.best
	if record:
		SaveData.best = score
		SaveData.save_data()
	hud.show_over(score, SaveData.best, record)


func _sync_view() -> void:
	var step_seconds := _step_seconds()
	var t := 0.0
	if step_seconds > 0.0:
		t = clampf(_accum / step_seconds, 0.0, 1.0)
	snake_view.sync(snake.cells, _prev_cells, t)


func _new_run() -> void:
	board = Board.new()
	island.rebuild(board)
	_reset_snake()
	score = 0
	berries_eaten = 0
	step_ms = BASE_STEP_MS
	grow_debt = 0
	star_cell = Vector2i(-999, -999)
	star_left = 0.0
	_accum = 0.0
	demo_respawn = 0.0
	snake_view.clear_all()
	_spawn_food()
	food_view.configure("berry")
	food_view.set_urgent(false)
	if snake != null:
		_sync_view()


func _reset_snake() -> void:
	var start := Vector2i(Board.SIZE / 2 - 2, Board.SIZE / 2)
	snake = SnakeLogic.new(start, Vector2i(1, 0), 3)
	_prev_cells = snake.cells.duplicate()


func _spawn_food() -> void:
	var occupied := {}
	for cell in snake.cells:
		occupied[cell] = true
	if star_left > 0.0:
		occupied[star_cell] = true
	food_cell = board.random_free_cell(rng, occupied)
	_move_food_to_cell()


func _maybe_spawn_star() -> void:
	if star_left > 0.0 or berries_eaten % BERRIES_PER_STAR != 0:
		return
	var occupied := {}
	for cell in snake.cells:
		occupied[cell] = true
	occupied[food_cell] = true
	star_cell = board.random_free_cell(rng, occupied)
	if star_cell.x > -900:
		star_left = STAR_LIFETIME
		food_view.configure("star")
		food_view.set_urgent(false)
		_move_food_to_cell()


func _move_food_to_cell() -> void:
	food_view.position = Game.cell_to_world(_active_food_cell())


## 自动驾驶：先看候选格能否 BFS 到达食物（蛇身视为障碍、尾节会让开），
## 可达性优先，距离次之，空旷度只作平手打破项——否则蛇会盘踞中腹、
## 永远不去最外圈追边缘食物。
func _demo_think() -> void:
	if snake == null:
		return
	var target := _active_food_cell()
	var best_dir := snake.dir
	var best_score := -1e9
	var tail := snake.cells[snake.cells.size() - 1]
	var tail_free := grow_debt == 0
	var body := {}
	for i in snake.cells.size() - 1:
		body[snake.cells[i]] = true
	for option: Vector2i in [snake.dir, _turn_left(snake.dir), _turn_right(snake.dir)]:
		var next := snake.cells[0] + option
		if board.blocked(next):
			continue
		if body.has(next) and not (next == tail and tail_free):
			continue
		var eats := next == food_cell or (star_left > 0.0 and next == star_cell)
		var reachable := _bfs_reachable(next, target, body, tail, tail_free)
		var freedom := 0
		for around: Vector2i in [option, _turn_left(option), _turn_right(option)]:
			var neighbor := next + around
			if not board.blocked(neighbor) and not (body.has(neighbor) and not (neighbor == tail and tail_free)):
				freedom += 1
		var distance := float(absi(next.x - target.x) + absi(next.y - target.y))
		var value := -distance + freedom * 0.35 + rng.randf_range(0.0, 0.4)
		if eats:
			value += 200.0
		elif reachable:
			value += 60.0
		else:
			value -= 60.0
		if value > best_score:
			best_score = value
			best_dir = option
	snake.queue_direction(best_dir)


## 从 from 出发、把蛇身（除尾节）与岩石当障碍，能否走到 target。
func _bfs_reachable(from: Vector2i, target: Vector2i, body: Dictionary, tail: Vector2i, tail_free := true) -> bool:
	if from == target:
		return true
	var seen := { from: true }
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt := cell + d
			if nxt == target:
				return true
			if seen.has(nxt) or board.blocked(nxt):
				continue
			if body.has(nxt) and not (nxt == tail and tail_free):
				continue
			seen[nxt] = true
			queue.append(nxt)
	return false


static func _turn_left(d: Vector2i) -> Vector2i:
	return Vector2i(d.y, -d.x)


static func _turn_right(d: Vector2i) -> Vector2i:
	return Vector2i(-d.y, d.x)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match state:
		State.MENU:
			if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
				start_game()
		State.PLAYING, State.COUNTDOWN:
			_handle_play_key(key)
		State.PAUSED:
			if key.physical_keycode in [KEY_ESCAPE, KEY_SPACE, KEY_P]:
				toggle_pause()
			elif key.physical_keycode == KEY_R:
				start_game()
		State.OVER:
			if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_R]:
				start_game()
	match key.physical_keycode:
		KEY_M:
			SaveData.muted = not SaveData.muted
			SaveData.save_data()
			Sfx.set_muted(SaveData.muted)
			hud.set_muted(SaveData.muted)


func _handle_play_key(key: InputEventKey) -> void:
	match key.physical_keycode:
		KEY_ESCAPE, KEY_SPACE, KEY_P:
			if state == State.PLAYING:
				toggle_pause()
			return
		KEY_R:
			start_game()
			return
		KEY_UP, KEY_W:
			_queue_camera_relative("up")
		KEY_DOWN, KEY_S:
			_queue_camera_relative("down")
		KEY_LEFT, KEY_A:
			_queue_camera_relative("left")
		KEY_RIGHT, KEY_D:
			_queue_camera_relative("right")


## 把屏幕方向的转向意图映射到网格方向（以相机朝向为基准）。
func _queue_camera_relative(orient: String) -> void:
	if camera_rig == null or snake == null:
		return
	var forward := _snap_axis(camera_rig.flat_forward())
	var left := Vector2i(forward.y, -forward.x)
	var d := forward
	match orient:
		"up":
			d = forward
		"down":
			d = -forward
		"left":
			d = left
		"right":
			d = -left
	snake.queue_direction(d)


static func _snap_axis(v: Vector2) -> Vector2i:
	if absf(v.x) >= absf(v.y):
		return Vector2i(1 if v.x > 0.0 else -1, 0)
	return Vector2i(0, 1 if v.y > 0.0 else -1)
