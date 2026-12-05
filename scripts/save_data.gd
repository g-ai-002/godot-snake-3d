extends Node

## 存档：最高分与静音设置，写入 user://settings.cfg。

const PATH := "user://settings.cfg"

var best := 0
var muted := false


func _ready() -> void:
	load_data()


func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	best = int(cfg.get_value("game", "best", best))
	muted = bool(cfg.get_value("game", "muted", muted))


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.set_value("game", "muted", muted)
	cfg.save(PATH)
