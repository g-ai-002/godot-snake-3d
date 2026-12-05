class_name Hud
extends CanvasLayer

## 全部界面：主菜单（自动驾驶演示当背景）、倒计时、游戏 HUD、
## 暂停与结算。所有控件由代码搭建，统一使用 UiFont 系统字体。

signal start_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal mute_toggled(muted: bool)
signal speed_toggled(mode: int)

var muted := false

var _root: Control
var _menu_panel: Control
var _hud_box: Control
var _score_label: Label
var _length_label: Label
var _speed_label: Label
var _star_box: Control
var _star_bar: ProgressBar
var _countdown_label: Label
var _pause_panel: Control
var _over_panel: Control
var _over_score: Label
var _over_best: Label
var _over_record: Label
var _menu_best: Label
var _mute_button: Button
var _speed_buttons: Array[Button] = []
var speed_mode := 0


func build(best: int, is_muted: bool) -> void:
	muted = is_muted
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_menu()
	_build_game_hud()
	_build_countdown()
	_build_pause()
	_build_over()
	show_menu(best)


func _label(text: String, size: int, color: Color = Palette.UI_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiFont.get_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _button(text: String, size := 22) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(190, 46)
	button.add_theme_font_override("font", UiFont.get_font())
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Palette.UI_TEXT)
	button.add_theme_color_override("font_hover_color", Palette.UI_ACCENT)
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.UI_PANEL
	style.set_corner_radius_all(10)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Palette.UI_PANEL.lightened(0.12)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	return button


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.UI_PANEL
	style.set_corner_radius_all(16)
	style.content_margin_left = 34.0
	style.content_margin_right = 34.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 26.0
	panel.add_theme_stylebox_override("panel", style)
	return panel


static func _center(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH


func _build_menu() -> void:
	_menu_panel = _panel()
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 64)
	column.add_child(spacer)
	column.add_child(_menu_panel)
	_menu_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_root.add_child(column)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_menu_panel.add_child(box)

	var title := _label("贪吃蛇 3D", 52)
	title.add_theme_color_override("font_color", Palette.UI_ACCENT)
	box.add_child(title)
	box.add_child(_label("黄昏浮岛 · 虚空边缘", 20, Palette.UI_DIM))
	_menu_best = _label("", 18, Palette.UI_DIM)
	box.add_child(_menu_best)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	var start := _button("开始游戏")
	start.pressed.connect(func() -> void: start_pressed.emit())
	buttons.add_child(start)
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	buttons.add_child(toggles)
	_add_speed_button(toggles)
	_mute_button = _button("音效：开", 18)
	_mute_button.custom_minimum_size = Vector2(110, 46)
	_mute_button.pressed.connect(func() -> void:
		set_muted(not muted)
		mute_toggled.emit(muted)
	)
	toggles.add_child(_mute_button)
	box.add_child(_label("WASD / 方向键 转向 · 滚轮缩放视角", 14, Palette.UI_DIM))


## 速度档位按钮：悠闲 / 标准 / 疾速 循环，菜单与暂停面板共用一套。
func _add_speed_button(parent: Control) -> void:
	var button := _button("", 18)
	button.custom_minimum_size = Vector2(110, 46)
	button.pressed.connect(func() -> void:
		speed_mode = (speed_mode + 1) % SaveData.SPEED_MODES
		speed_toggled.emit(speed_mode)
	)
	parent.add_child(button)
	_speed_buttons.append(button)
	_refresh_speed_buttons()


func set_speed(mode: int) -> void:
	speed_mode = clampi(mode, 0, SaveData.SPEED_MODES - 1)
	_refresh_speed_buttons()


func _refresh_speed_buttons() -> void:
	for button in _speed_buttons:
		button.text = "速度：%s" % SaveData.speed_name()


func _build_game_hud() -> void:
	_hud_box = Control.new()
	_hud_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_box)

	var info := VBoxContainer.new()
	info.position = Vector2(18, 14)
	_hud_box.add_child(info)
	_score_label = _label("分数 0", 26)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_length_label = _label("长度 3", 17, Palette.UI_DIM)
	_length_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_speed_label = _label("速度 1", 17, Palette.UI_DIM)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(_score_label)
	info.add_child(_length_label)
	info.add_child(_speed_label)

	_star_box = VBoxContainer.new()
	_star_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_star_box.position = Vector2(-80, 14)
	_star_box.custom_minimum_size = Vector2(160, 0)
	_star_box.visible = false
	_hud_box.add_child(_star_box)
	_star_box.add_child(_label("星果", 15, Palette.STAR))
	_star_bar = ProgressBar.new()
	_star_bar.custom_minimum_size = Vector2(160, 8)
	_star_bar.min_value = 0.0
	_star_bar.max_value = 1.0
	_star_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.35)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.STAR
	fill.set_corner_radius_all(4)
	_star_bar.add_theme_stylebox_override("background", bg)
	_star_bar.add_theme_stylebox_override("fill", fill)
	_star_box.add_child(_star_bar)


func _build_countdown() -> void:
	_countdown_label = _label("", 84)
	_countdown_label.add_theme_color_override("font_color", Palette.UI_ACCENT)
	_countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	_countdown_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_countdown_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_countdown_label.visible = false
	_root.add_child(_countdown_label)


func _build_pause() -> void:
	_pause_panel = _panel()
	_center(_pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(box)
	box.add_child(_label("已暂停", 34))
	var resume := _button("继续")
	resume.pressed.connect(func() -> void: resume_pressed.emit())
	box.add_child(resume)
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(toggles)
	_add_speed_button(toggles)
	var to_menu := _button("回到菜单")
	to_menu.pressed.connect(func() -> void: menu_pressed.emit())
	box.add_child(to_menu)
	_pause_panel.visible = false
	_root.add_child(_pause_panel)


func _build_over() -> void:
	_over_panel = _panel()
	_center(_over_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_over_panel.add_child(box)
	box.add_child(_label("本局结束", 34))
	_over_score = _label("", 22)
	box.add_child(_over_score)
	_over_best = _label("", 18, Palette.UI_DIM)
	box.add_child(_over_best)
	_over_record = _label("🏆 新纪录！", 20, Palette.STAR)
	_over_record.visible = false
	box.add_child(_over_record)
	var again := _button("再来一局")
	again.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(again)
	var to_menu := _button("回到菜单")
	to_menu.pressed.connect(func() -> void: menu_pressed.emit())
	box.add_child(to_menu)
	_over_panel.visible = false
	_root.add_child(_over_panel)


func show_menu(best: int) -> void:
	_menu_panel.visible = true
	_hud_box.visible = false
	_countdown_label.visible = false
	_pause_panel.visible = false
	_over_panel.visible = false
	_star_box.visible = false
	_menu_best.text = "最高分 %d" % best if best > 0 else "还没有纪录，来创造一个吧"
	_apply_mute_label()


func show_countdown(number: int) -> void:
	_menu_panel.visible = false
	_hud_box.visible = true
	_countdown_label.visible = true
	_pause_panel.visible = false
	_over_panel.visible = false
	_countdown_label.text = str(number) if number > 0 else "出发！"


func show_game() -> void:
	_countdown_label.visible = false
	_pause_panel.visible = false
	_over_panel.visible = false
	_hud_box.visible = true


func show_pause() -> void:
	_pause_panel.visible = true


func hide_pause() -> void:
	_pause_panel.visible = false


func show_over(score: int, best: int, record: bool) -> void:
	_over_panel.visible = true
	_over_score.text = "本局分数 %d · 长度 %d" % [score, _last_length]
	_over_best.text = "最高分 %d" % best
	_over_record.visible = record


var _last_length := 0


func update_game(score: int, length: int, speed_level: int, star_ratio: float, star_active: bool) -> void:
	_last_length = length
	_score_label.text = "分数 %d" % score
	_length_label.text = "长度 %d" % length
	_speed_label.text = "速度 %d" % speed_level
	_star_box.visible = star_active
	if star_active:
		_star_bar.value = star_ratio


func set_muted(value: bool) -> void:
	muted = value
	_apply_mute_label()


func _apply_mute_label() -> void:
	if _mute_button != null:
		_mute_button.text = "音效：关" if muted else "音效：开"
