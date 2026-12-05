# 贪吃蛇 3D 🐍

黄昏浮岛上的 3D 贪吃蛇：**Godot 4.7.2** 负责游戏逻辑与渲染，
[forma-3d](https://www.npmjs.com/package/forma-3d) 负责全部游戏资产建模。

一条蛇在悬空的浮岛上滑行收集浆果——边缘就是虚空，走出即坠落。
蛇身格点推进、视觉平滑插值，固定机位垂直面向玩家，输入按机位方向映射。

## 特性

- **浮岛虚空**：14×14 悬空草地浮岛 + 收腰岩锥底座与悬挂碎石，边界即虚空，坠岛有专属坠落动画
- **平滑滑行**：格点逻辑 + 帧间插值，蛇头与体节连续滑动而非逐格瞬移
- **固定机位**：正后方垂直面向玩家、对局全程静止，屏幕上方即前进方向，所见即所走，只保留滚轮缩放
- **两种食物**：浆果 +10 分 +1 长度；星果限时 6 秒出现，+30 分、成长 2 节并短暂提速
- **节奏可调**：逻辑起步 240ms/步，每颗浆果提速 6ms、下限 110ms；另有悠闲 ×1.5 / 标准 ×1.0 / 疾速 ×0.72 三档全局速度（菜单与暂停面板切换，默认悠闲），HUD 显示速度等级
- **随机岩石**：每局随机散布 9 块互不贴邻的岩石障碍，出生走廊保证畅通
- **菜单即演示**：主菜单背景是自动驾驶的演示蛇（BFS 寻路绕障追浆果，包括最外圈）
- **黄昏 diorama**：程序化晚霞天空、带软阴影的斜阳主光、虚空雾气与岛下暮色海面
- **forma-3d 资产**：蛇头、体节、浆果、星果、岩石全部建模，缺资产时自动退回程序化几何体
- 开局倒计时、暂停、结算、新纪录与最高分持久化，PCM 合成音效与循环 BGM

## 操作

| 操作     | 按键 / 手势                        |
| -------- | ---------------------------------- |
| 转向     | WASD / 方向键（相机相对方向）      |
| 缩放视角 | 鼠标滚轮                           |
| 暂停     | Esc / 空格 / P                     |
| 重开     | R（对局中）或回车（菜单、结算）    |
| 静音     | M                                  |
| 速度调节 | 主菜单 / 暂停面板的「速度」按钮     |
| 开始游戏 | 回车（菜单）                       |

## 下载

### v0.3.0（当前版本）

- [Windows ZIP](https://github.com/g-ai-002/godot-snake-3d/releases/tag/v0.3.0)
- [Web 在线试玩](https://g-ai-002.github.io/godot-snake-3d/v0.3.0/)

### 历史版本

- [v0.2.0](https://github.com/g-ai-002/godot-snake-3d/releases/tag/v0.2.0)
- [v0.1.0](https://github.com/g-ai-002/godot-snake-3d/releases/tag/v0.1.0)

## 运行

需要 Godot **4.7.2**（标准版即可，无需 .NET）。用项目管理器导入 `project.godot`
按 F5 运行，或命令行启动：

```bash
godot --path .
```

## 测试

无头冒烟测试覆盖棋盘生成、蛇推进与转向缓冲、吃浆果、星果生成与限时、
坠岛、撞岩石、结算与重开、速度档位与死亡单次触发，共 83 项断言：

```bash
godot --headless --path . --import
godot --headless --path . res://tests/smoke_test.tscn
```

首次运行（或删除 `.godot` 后）需先执行 `--import` 生成全局类缓存与 GLB 导入，
CI 已包含这一步。退出码非 0 表示失败。

另外 `tools/check_models.gd` 可无头打印 forma 资产导入后的合并 AABB，
用于检查资产朝向与尺寸：

```bash
godot --headless --path . -s res://tools/check_models.gd
```

## 导出

`export_presets.cfg` 提供 **Windows Desktop** 与 **Web** 两个预设：

```bash
godot --headless --path . --export-release "Windows Desktop" build/windows/Snake3D.exe
godot --headless --path . --export-release "Web" build/web/index.html
```

导出前需要安装对应版本的导出模板。Web 构建还需要中文字体子集
`assets/fonts/web_cjk.otf`：CI 会在构建时临时生成（不入库），本地可执行
`python tools/subset_web_font.py` 生成；否则 Web 页面中文会回退为方框。
本地预览需要走 HTTP：

```bash
python -m http.server 8000 --directory build/web
```

预设关闭了线程支持（`variant/thread_support=false`），可直接部署到 GitHub
Pages 这类无法设置 COOP/COEP 响应头的静态托管。

## 3D 资产（forma-3d）

游戏资产由 forma-3d 建模：几何源码 `tools/*.forma`（纯文本入库），
构建时编译成 `assets/models/*.glb`（二进制不入库，已被 `.gitignore` 忽略，
与字体子集同一模式）。CI 的三个作业都会在 Godot 导入资源前执行：

```bash
npm install -g forma-3d@0.4.5
forma-3d eval --scene --out assets/models/snake_head.glb tools/snake_head.forma
forma-3d eval --scene --out assets/models/snake_body.glb tools/snake_body.forma
forma-3d eval --scene --out assets/models/berry.glb tools/berry.forma
forma-3d eval --scene --out assets/models/star.glb tools/star.forma
forma-3d eval --scene --out assets/models/rock.glb tools/rock.forma
```

| 资产             | 几何源码                 | 用处                                       |
| ---------------- | ------------------------ | ------------------------------------------ |
| `snake_head.glb` | `tools/snake_head.forma` | 蛇头（`scripts/snake_view.gd`，随方向转向） |
| `snake_body.glb` | `tools/snake_body.forma` | 体节（`scripts/snake_view.gd` 实例池）     |
| `berry.glb`      | `tools/berry.forma`      | 普通食物（`scripts/food_view.gd`）         |
| `star.glb`       | `tools/star.forma`       | 限时星果（`scripts/food_view.gd`）         |
| `rock.glb`       | `tools/rock.forma`       | 岩石障碍（`scripts/island_view.gd`）       |

建模约定：forma 引擎为 Z-up，导出 GLB 后映射为 Godot 的 Y-up；
蛇头前向轴为 +X，游戏内按 `atan2(-z, x)` 计算偏航角。本地可用
`tools/check_models.gd` 验证导入后的朝向。资产缺失时蛇头/体节/食物/岩石
自动退回程序化几何体，不影响游戏运行。

## 目录结构

```text
.
├── scenes/main.tscn      # 主场景（根节点 + game.gd，其余全部代码搭建）
├── scripts/
│   ├── game.gd           # 状态机、节奏步进、食物与星果、输入、自动驾驶
│   ├── board.gd          # 纯逻辑：浮岛网格、随机岩石、随机空格
│   ├── snake.gd          # 纯逻辑：格点队列、转向缓冲、推进
│   ├── island_view.gd    # 草地砖 MultiMesh、岩土裙边、岩石、暮色海面
│   ├── snake_view.gd     # 体节实例池 + forma 蛇头，帧间插值与坠落动画
│   ├── food_view.gd      # forma 浆果/星果、悬浮旋转、急促闪烁
│   ├── camera_rig.gd     # 固定机位相机、滚轮缩放、震屏
│   ├── hud.gd            # 菜单、倒计时、游戏 HUD、暂停、结算
│   ├── palette.gd        # 黄昏配色（暮蓝天空 + 草绿浮岛 + 琥珀点缀）
│   ├── model_lib.gd      # GLB 加载工具：归一化尺寸、居中、程序化回退
│   ├── synth.gd          # PCM 合成音效与 BGM
│   ├── sfx.gd            # 音效播放器池（Autoload）
│   ├── save_data.gd      # 最高分与静音设置（Autoload）
│   └── ui_font.gd        # 系统字体 / Web 字体子集加载
├── tools/
│   ├── subset_web_font.py     # 生成 Web 中文字体子集（CI 使用）
│   ├── check_models.gd        # 无头检查 GLB 资产朝向与尺寸
│   ├── snake_head.forma       # forma-3d 建模源码（蛇头）
│   ├── snake_body.forma       # forma-3d 建模源码（体节）
│   ├── berry.forma            # forma-3d 建模源码（浆果）
│   ├── star.forma             # forma-3d 建模源码（星果）
│   └── rock.forma             # forma-3d 建模源码（岩石）
├── .github/
│   ├── pages/index.template.html  # gh-pages 站点索引页模板
│   └── workflows/build.yml        # 冒烟测试 + Windows/Web 构建 + Release
└── tests/smoke_test.tscn
```

## 玩法参数

| 项           | 值                                              |
| ------------ | ----------------------------------------------- |
| 浮岛         | 14×14，边界虚空，9 块随机岩石（互不贴邻）       |
| 步进间隔     | 逻辑起步 240ms，每颗浆果 -6ms，下限 110ms；实际按速度档位 ×1.5 / ×1.0 / ×0.72 |
| 得分         | 浆果 +10，星果 +30                              |
| 成长         | 浆果 +1 节，星果 +2 节                          |
| 星果         | 每 5 颗浆果后出现，限时 6 秒，最后 2 秒闪烁     |
| 转向缓冲     | 最多 2 个，反向与同向忽略                       |
| 速度档位     | 悠闲 ×1.5 / 标准 ×1.0 / 疾速 ×0.72，默认悠闲    |
| 菜单演示     | 自动驾驶 BFS 寻路 AI（成长步尾节视为障碍），死亡后 1.2 秒自动重生 |

## 版本历史

### v0.3.0 —— 浮岛重构（全面重做）

- 玩法推翻重来：平地棋盘 + 六种关卡 + 五种道具，换成悬空浮岛 + 随机岩石 +
  两种食物（浆果 / 限时星果）+ 坠岛死亡
- 蛇从逐格瞬移改为格点逻辑 + 视觉层平滑插值，转向加入 2 格缓冲
- 视角定稿为固定机位（垂直面向玩家、对局全程静止，仅滚轮缩放），输入按机位方向映射
- 画面从白底无影实验室风换成黄昏 diorama：晚霞渐变天空、带软阴影斜阳、
  草地砖浮岛与虚空雾气；删除全部 7 个自定义着色器与屏幕后处理
- 主菜单背景改为自动驾驶演示蛇的实时演算，移除独立 3D 展示窗
- forma 资产重做：蛇头（+X 前向）、体节、浆果、星果、岩石，共 5 个
- 冒烟测试重写并增至 68 项断言，新增 `tools/check_models.gd` 资产朝向检查
- 视角定稿：机位垂直面向玩家、对局全程静止（仅滚轮缩放与死亡震屏），
  俯角抬高到 55°，屏幕上方即前进方向
- 修复判定与移动方向不一致：已排队转向的那一步，撞墙/吃食物判定改用生效方向，
  此前贴边最后关头转向会被误判坠岛、拐弯路过食物不吃
- 演示 AI 从贪心打分改为 BFS 寻路（可达性优先、距离次之、空旷度只作平手打破），
  修复演示蛇盘踞中腹、不追外圈食物的问题
- 食物完整露出：forma 模型支持底面对齐锚点，移除竖立的光环圆环，
  星果临近消失改为本体缩放脉冲

### v0.2.0

- Web 导出与 GitHub Pages 版本化发布，兼容性渲染器与无线程支持

### v0.1.0

- 首个正式版本：六种关卡、五种道具、MultiMesh 蛇身、动态光影与运行时音频合成

## 字体

界面不自带字体文件，由 `scripts/ui_font.gd` 通过 `SystemFont` 读取系统字体：
Windows 微软雅黑、macOS 苹方、Linux 思源黑体/文泉驿，最后回退到 `sans-serif`。

Web 端拿不到系统字体，所以 `scripts/ui_font.gd` 会优先加载
`res://assets/fonts/web_cjk.otf`：CI 导出前下载 Noto Sans SC，按源码里实际
出现的字符裁剪成子集（通常几百 KB，不入库），桌面端没有该文件时仍用系统字体。

## 许可证

MIT
