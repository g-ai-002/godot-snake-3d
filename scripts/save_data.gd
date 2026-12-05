extends Node

## 存档：最高分、静音与速度档位，写入 user://settings.cfg。

const PATH := "user://settings.cfg"
## 速度档位：0=悠闲（步进 ×1.5）、1=标准（×1.0）、2=疾速（×0.72）。
const SPEED_MODES := 3
const PACE_FACTORS := [1.5, 1.0, 0.72]
const SPEED_NAMES := ["悠闲", "标准", "疾速"]

var best := 0
var muted := false
var speed_mode := 0


func _ready() -> void:
	load_data()


func pace_factor() -> float:
	return PACE_FACTORS[speed_mode]


func speed_name() -> String:
	return SPEED_NAMES[speed_mode]


func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	best = int(cfg.get_value("game", "best", best))
	muted = bool(cfg.get_value("game", "muted", muted))
	speed_mode = clampi(int(cfg.get_value("game", "speed_mode", speed_mode)), 0, SPEED_MODES - 1)


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.set_value("game", "muted", muted)
	cfg.set_value("game", "speed_mode", speed_mode)
	cfg.save(PATH)
