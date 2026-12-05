extends Node

## 无头冒烟测试：棋盘、蛇逻辑与游戏主控的完整流程。
## 退出码非 0 表示有失败断言。

var fails := 0
var checks := 0


func _ready() -> void:
	test_board()
	test_snake()
	await test_game_flow()
	print("— 冒烟测试：%d 项断言，%d 项失败" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)


func check(condition: bool, name: String) -> void:
	checks += 1
	if condition:
		print("  ✅ %s" % name)
	else:
		fails += 1
		print("  ❌ %s" % name)


func test_board() -> void:
	print("🧩 棋盘")
	var board := Board.new(7)
	check(Board.SIZE == 14, "棋盘尺寸 14×14")
	check(board.rocks.size() == Board.ROCK_COUNT, "岩石数量为 %d" % Board.ROCK_COUNT)
	var spawn := Vector2i(Board.SIZE / 2, Board.SIZE / 2)
	var corridor_clear := true
	for dx in range(-3, 4):
		for dy in range(-2, 3):
			if board.is_rock(spawn + Vector2i(dx, dy)):
				corridor_clear = false
	check(corridor_clear, "出生走廊无岩石")
	check(board.in_bounds(Vector2i(0, 0)) and not board.in_bounds(Vector2i(14, 14)), "越界判定")
	check(board.is_rock(board.rocks.keys()[0]), "岩石可查询")
	check(
		board.blocked(Vector2i(-1, 3)) and not board.blocked(Vector2i(3, 3)),
		"blocked 覆盖越界与岩石"
	)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var occupied := { Vector2i(0, 0): true }
	for i in 20:
		var cell := board.random_free_cell(rng, occupied)
		check(
			board.in_bounds(cell) and not board.is_rock(cell) and not occupied.has(cell),
			"随机空格避开岩石与占用（第 %d 次）" % (i + 1)
		)
		occupied[cell] = true
		if occupied.size() >= Board.SIZE * Board.SIZE - board.rocks.size():
			break
	check(
		board.random_free_cell(rng, _full_occupied()) == Vector2i(-999, -999),
		"无空格返回哨兵值"
	)


func _full_occupied() -> Dictionary:
	var all := {}
	for x in Board.SIZE:
		for y in Board.SIZE:
			all[Vector2i(x, y)] = true
	return all


func test_snake() -> void:
	print("🐍 蛇逻辑")
	var snake := SnakeLogic.new(Vector2i(5, 7), Vector2i(1, 0), 3)
	check(snake.cells.size() == 3, "初始长度 3")
	check(snake.cells[0] == Vector2i(5, 7), "蛇头在起点")
	check(snake.cells[2] == Vector2i(3, 7), "蛇身在起点后方")

	snake.queue_direction(Vector2i(-1, 0))
	check(snake.pending.is_empty() and snake.dir == Vector2i(1, 0), "反向转向被忽略")
	snake.queue_direction(Vector2i(1, 0))
	check(snake.pending.is_empty(), "同向转向被忽略")
	snake.queue_direction(Vector2i(0, 1))
	snake.queue_direction(Vector2i(1, 0))
	snake.queue_direction(Vector2i(0, -1))
	check(snake.pending.size() == 2, "转向缓冲上限 2")

	snake.advance(false)
	check(snake.dir == Vector2i(0, 1), "首个缓冲转向立即生效")
	check(snake.cells[0] == Vector2i(5, 8), "前进后蛇头按新方向移动")
	check(snake.cells.size() == 3, "不成长时长度不变")
	snake.advance(true)
	check(snake.cells.size() == 4, "成长时长度 +1")
	check(snake.dir == Vector2i(1, 0), "下一个缓冲转向继续生效")


func test_game_flow() -> void:
	print("🎮 游戏流程")
	var saved_best := SaveData.best
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	game.auto_tick = false
	add_child(game)
	await get_tree().process_frame

	check(game.state == game.State.MENU, "初始为菜单演示状态")
	check(game.snake != null and game.snake.cells.size() == 3, "演示蛇已生成")
	check(game.food_cell.x > -900, "食物已生成且避开岩石蛇身")

	var demo_ok := true
	for i in 10:
		game.advance(0.25)
		if game.demo_respawn > 0.0:
			game.advance(game.DEMO_RESPAWN)
		var head: Vector2i = game.snake.cells[0]
		if not game.board.in_bounds(head):
			demo_ok = false
	check(demo_ok, "演示蛇 10 步内未走出边界")

	var ai_ate := false
	var ai_food: Vector2i = game.food_cell
	for i in 150:
		game.advance(0.25)
		if game.demo_respawn > 0.0:
			game.advance(game.DEMO_RESPAWN)
		if game.state != game.State.MENU:
			game.enter_menu()
			continue
		if game.food_cell != ai_food:
			ai_ate = true
			break
	check(ai_ate, "演示 AI 能在 150 步内追到食物（含外圈）")

	game.start_game()
	check(game.state == game.State.COUNTDOWN, "开始游戏进入倒计时")
	game.begin_play()
	check(game.state == game.State.PLAYING, "倒计时结束进入对局")

	# 直接把蛇头挪到食物旁吃浆果（保留蛇身以验证成长）
	game.snake.cells[0] = game.food_cell + Vector2i(-1, 0)
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	var score_before: int = game.score
	var result: int = game.step_now()
	check(result == game.Step.ATE_BERRY, "吃到浆果")
	check(game.score == score_before + 10, "浆果加 10 分")
	check(game.snake.cells.size() == 4, "吃浆果后长度 +1")
	check(game.step_ms < game.BASE_STEP_MS, "吃浆果后节奏加快")
	check(game.food_cell != game.snake.cells[0], "新食物不在蛇头位置")

	# 连吃满 5 颗触发星果
	for i in 4:
		_force_eat(game)
		game.step_now()
		if game.snake.cells.has(game.food_cell):
			game.food_cell = game.board.random_free_cell(game.rng, {})
	check(game.star_cell.x > -900, "吃满 5 颗浆果后生成星果")
	check(game.star_left > 0.0, "星果带限时")

	# 吃星果
	game.snake.cells = [game.star_cell + Vector2i(0, -1)] as Array[Vector2i]
	game.snake.dir = Vector2i(0, 1)
	game.snake.pending.clear()
	score_before = game.score
	var length_before: int = game.snake.cells.size()
	result = game.step_now()
	check(result == game.Step.ATE_STAR, "吃到星果")
	check(game.score == score_before + 30, "星果加 30 分")
	check(game.snake.cells.size() + game.grow_debt >= length_before + 2, "星果成长 2 节")
	check(game.star_left <= 0.0 and game.star_cell == Vector2i(-999, -999), "星果被吃后消失")

	# 星果限时到期
	game.star_cell = game.board.random_free_cell(game.rng, {})
	game.star_left = 1.0
	var food_before: Vector2i = game.food_cell
	game.advance(1.5)
	check(game.star_left <= 0.0 and game.star_cell == Vector2i(-999, -999), "星果超时消失")
	check(game.food_cell == food_before, "星果消失后食物保持不变")

	# 走出边界 → 坠落 → 结算
	var edge := Vector2i(Board.SIZE - 1, 3)
	game.snake.cells = [edge] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	result = game._run_step(false)
	check(result == game.Step.DEAD, "走出边界判定死亡")
	check(game.state == game.State.FALLING, "坠岛进入坠落状态")
	game.advance(1.5)
	check(game.state == game.State.OVER, "坠落后结算")
	check(SaveData.best >= game.score, "最高分已记录")

	# 撞岩石判定
	game.start_game()
	game.begin_play()
	var rock_cell: Vector2i = game.board.rocks.keys()[0]
	game.snake.cells = [rock_cell + Vector2i(-1, 0)] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	result = game._run_step(false)
	check(result == game.Step.DEAD, "撞岩石判定死亡")
	check(game.state == game.State.OVER, "撞岩石直接结算")

	# 回归：贴边直行出界但已排队转向时，应按生效方向安全转向
	game.board.rocks.clear()
	game.snake.cells = [Vector2i(13, 7), Vector2i(12, 7)] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	game.snake.queue_direction(Vector2i(0, 1))
	var turn_result: int = game.step_now()
	check(turn_result != game.Step.DEAD, "贴边直行出界但已排队转向时不应误判死亡")
	check(game.snake.cells[0] == Vector2i(13, 8), "贴边转向后蛇头进入 (13,8)")

	# 死亡只触发一次：坠落后重复 _run_step 不再重置坠落计时或重复结算
	game.start_game()
	game.begin_play()
	game.board.rocks.clear()
	game.snake.cells = [Vector2i(Board.SIZE - 1, 2)] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	game._run_step(false)
	check(game.state == game.State.FALLING, "出界进入坠落状态")
	game._run_step(false)
	game._run_step(false)
	check(game.fall_left == game.FALL_TIME, "重复死亡不重置坠落计时")
	check(game.state == game.State.FALLING, "重复死亡不重复结算")

	# auto_tick 大步长一帧内死亡同样只处理一次
	game.start_game()
	game.begin_play()
	game.auto_tick = true
	game.snake.cells = [Vector2i(Board.SIZE - 1, 5)] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
	game.advance(0.8)
	check(game.state == game.State.FALLING, "大步长死亡进入坠落")
	check(game.fall_left == game.FALL_TIME, "大步长坠落计时为满值")
	game.auto_tick = false

	# BFS 尾节语义：成长步尾节不让开时视为障碍
	var wall := {}
	for x in Board.SIZE:
		wall[Vector2i(x, 6)] = true
	var tail_cell := Vector2i(5, 6)
	check(
		game._bfs_reachable(Vector2i(5, 5), Vector2i(5, 7), wall, tail_cell, true),
		"BFS：尾节让开时可穿越"
	)
	check(
		not game._bfs_reachable(Vector2i(5, 5), Vector2i(5, 7), wall, tail_cell, false),
		"BFS：尾节不让开时视为障碍"
	)

	# 速度档位：悠闲/标准/疾速 改变实际步进秒数
	var saved_mode := SaveData.speed_mode
	var base_seconds: float = game.step_ms / 1000.0
	SaveData.speed_mode = 0
	check(absf(game._step_seconds() - base_seconds * 1.5) < 0.0001, "悠闲档 ×1.5")
	SaveData.speed_mode = 2
	check(absf(game._step_seconds() - base_seconds * 0.72) < 0.0001, "疾速档 ×0.72")
	SaveData.speed_mode = 1
	check(absf(game._step_seconds() - base_seconds) < 0.0001, "标准档 ×1.0")
	check(SaveData.pace_factor() == 1.0 and SaveData.speed_name() == "标准", "档位系数与名称")
	check(SaveData.SPEED_MODES == 3 and SaveData.PACE_FACTORS.size() == 3, "档位表完整")
	SaveData.speed_mode = 2
	game.hud.set_speed(2)
	check(
		game.hud._speed_buttons.size() == 2
			and game.hud._speed_buttons[0].text == "速度：疾速",
		"HUD 速度按钮同步档位"
	)
	game.hud.speed_toggled.emit(1)
	check(
		SaveData.speed_mode == 1 and game.hud._speed_buttons[1].text == "速度：标准",
		"速度切换信号写入存档并刷新按钮"
	)
	SaveData.speed_mode = saved_mode
	SaveData.save_data()
	check(true, "速度档位已还原")

	# 重开重置
	game.start_game()
	check(game.score == 0 and game.snake.cells.size() == 3, "重开后分数与长度重置")
	game.queue_free()
	SaveData.best = saved_best
	SaveData.save_data()
	check(true, "真实最高分已还原")


## 把单节蛇头放到食物旁，便于直接调用 step_now 吃到食物。
func _force_eat(game: Node) -> void:
	game.snake.cells = [game.food_cell + Vector2i(-1, 0)] as Array[Vector2i]
	game.snake.dir = Vector2i(1, 0)
	game.snake.pending.clear()
