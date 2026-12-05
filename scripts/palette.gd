class_name Palette
extends RefCounted

## 固定配色（与 flutter-defense 同一套设计语言）：
## 胡萝卜橙 #E4572E 为主、草绿 #6FB544 / #3E6B2C 为辅、奶油底 #FBF7EA。
## 所有渲染层只读这里，不再有可切换主题。

const COLORS := {
	"bg_top": Color("#FBF7EA"),
	"bg_bottom": Color("#FBF7EA"),
	"board": Color("#FDFBF0"),
	"board_alt": Color("#F2EBD8"),
	"grid": Color("#D9D2B4"),
	"frame": Color("#B98C52"),
	"wall": Color("#D9D2B4"),
	"wall_edge": Color("#9E9678"),
	"head": Color("#DDEFC8"),
	"body": Color("#6FB544"),
	"tail": Color("#3E6B2C"),
	"glow": Color("#F6E27A"),
	"food": Color("#E4572E"),
	"accent": Color("#E4572E"),
	"accent_alt": Color("#3E7FA6"),
	"panel": Color("#FFFDF6"),
	"panel_border": Color("#E4D9C1"),
	"text": Color("#2E2A21"),
	"text_dim": Color("#7B7260"),
	"danger": Color("#B3261E"),
	"warning": Color("#F2A03D"),
	"special": Color("#3E7FA6"),
}


static func colors() -> Dictionary:
	return COLORS
