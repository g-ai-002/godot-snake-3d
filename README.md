# 贪吃蛇 3D 🐍

基于 **Godot 4.7.2 + GDScript** 的 3D 贪吃蛇。玩法与同目录的 `godot-snake-2d`、
`flutter-snake` 一致，重点展示 Godot 的 PBR、屏幕空间效果与多实例能力。

## 特性

- 六种关卡：空旷、边墙、立柱阵、十字回廊、回字迷宫、传送门
- 五种道具：加速、减速、护盾、磁铁、双倍分，HUD 显示剩余时间，道具为 forma-3d 建模
- 三套配色：霓虹、糖果、经典，天空、雾、棋盘、灯光与后处理会整体换色
- 圆柱拼接的平滑蛇身 + 球形关节，主题色自发光直给，画面干净不抢走位注意力
- forma-3d 资产全面进入游戏：蛇头、苹果、五种道具、棋盘装饰瓦片，
  缺资产时自动退回程序化几何体
- 湿滑金属棋盘：发光缝隙、扫光、微表面法线扰动，开启 SSR 时反射蛇身
- 棋盘外圈铺 forma 棋盘格装饰瓦片环，突出游戏区域
- 屏幕后处理：色差、暗角、电影调色、胶片颗粒，死亡时降饱和 + 闪红
- 固定 3D 视角：机位锁定面向玩家，只保留滚轮缩放、进食推镜与死亡抖动
- 主菜单顶部有 forma-3d 建模的 3D 蛇形展示窗，资产在 CI 构建时自动生成
- 开局倒计时、暂停、结算、新纪录、最高分持久化，键盘与触屏滑动操作

## 下载

### v0.2.0（当前版本）

- [Windows ZIP](https://github.com/g-ai-002/godot-snake-3d/releases/tag/v0.2.0)
- [Web 在线试玩](https://g-ai-002.github.io/godot-snake-3d/v0.2.0/)

### 历史版本

- [v0.1.0](https://github.com/g-ai-002/godot-snake-3d/releases/tag/v0.1.0)

## 3D 引擎能力点

| 能力                | 位置                        | 说明                                                         |
| ------------------- | --------------------------- | ------------------------------------------------------------ |
| MultiMeshInstance3D | `scripts/snake_view.gd`     | 圆柱蛇段与关节各一个 MultiMesh，预分配 1200 实例，按帧更新   |
| 实例颜色自发光      | `shaders/emissive.gdshader` | 顶点色渐变 + 主题色自发光，风格统一、直给不花哨              |
| 程序化天空          | `scripts/game.gd`           | ProceduralSkyMaterial 随主题整体换色                         |
| PBR 地面            | `shaders/board.gdshader`    | 发光缝隙、扫光、噪声法线扰动，SSR 反射蛇身与灯光             |
| 墙体着色器          | `shaders/wall.gdshader`     | 顶部棱边发光、菲涅耳轮廓、上行扫描线                         |
| WorldEnvironment    | `scripts/game.gd`           | SSAO、SSR、深度雾与颜色分级                                  |
| DirectionalLight3D  | `scripts/game.gd`           | 暖色主光（4 级级联阴影）+ 冷色轮廓光                         |
| SpotLight3D         | `scripts/snake_view.gd`     | 蛇头随行聚光灯，照亮前进方向                                 |
| 屏幕后处理          | `shaders/postfx.gdshader`   | 色差、暗角、电影调色、颗粒；Compatibility 下补偿暗角         |
| CameraAttributes    | `scripts/camera_rig.gd`     | 固定机位、景深、进食推镜、死亡抖动                           |
| GPUParticles3D      | `scripts/game.gd`           | 吃食物/死亡爆散、环境浮尘、食物环绕粒子与冲天光柱            |
| ImmediateMesh       | `scripts/snake_view.gd`     | 每帧重建的地面能量拖尾，顶点色渐隐、传送时自动断开           |
| Label3D             | `scripts/game.gd`           | 世界空间飘分文字，始终朝向相机且不受深度遮挡                 |
| glTF 资产           | `tools/*.forma`             | forma-3d 建模，CI 生成 GLB，蛇头/苹果/道具/瓦片全部接入      |

## 操作

| 操作       | 按键 / 手势                         |
| ---------- | ----------------------------------- |
| 转向       | 方向键 / WASD，或按住鼠标左键滑动   |
| 缩放视角   | 鼠标滚轮                            |
| 暂停、继续 | 空格 / Esc，或点击右上角「暂停」    |
| 重开       | R（游戏中）或回车（菜单、结算界面） |
| 静音       | M，或点击「音效」按钮               |
| 开始游戏   | 回车，或点击「开始游戏」            |

## 运行

需要 Godot **4.7.2**（标准版即可，无需 .NET），以及支持 Vulkan / D3D12 的桌面显卡。
用项目管理器导入 `project.godot`，按 F5 运行；也可以直接命令行启动：

```bash
godot --path .
```

桌面端使用 `forward_plus`，启用 SSAO、SSR、深度雾、景深与聚光灯阴影；
Web 端按 `project.godot` 的 `renderer/rendering_method.web="gl_compatibility"`
自动关闭这些特性，并由后处理着色器补偿暗角。

## 测试

无头冒烟测试覆盖关卡生成、吃食物、道具、护盾、传送门、暂停、重开与音频合成：

```bash
godot --headless --path . --import
godot --headless --path . res://tests/smoke_test.tscn
```

首次运行（或删除 `.godot` 后）需先执行 `--import` 生成全局类缓存，CI 已包含这一步。
测试场景为 `tests/smoke_test.tscn`，共 77 项断言（含 forma 资产加载 9 项），退出码非 0 表示失败。

## 导出

`export_presets.cfg` 提供 **Windows Desktop** 与 **Web** 两个预设：

- **Windows** → `build/windows/Snake3D.exe`（单文件，内嵌 PCK）
- **Web** → `build/web/index.html`（单线程，可静态托管）

```bash
godot --headless --path . --export-release "Windows Desktop" build/windows/Snake3D.exe
godot --headless --path . --export-release "Web" build/web/index.html
```

导出前需要安装对应版本的导出模板。Web 构建还需要中文字体子集
`assets/fonts/web_cjk.otf`：CI 会在构建时临时生成（不入库），本地可执行
`python tools/subset_web_font.py` 生成；否则 Web 页面中文会回退为方框。
本地预览需要走 HTTP，直接打开 `index.html` 会因浏览器安全策略失败：

```bash
python -m http.server 8000 --directory build/web
```

预设关闭了线程支持（`variant/thread_support=false`），可以直接部署到
GitHub Pages 这类无法设置 COOP/COEP 响应头的静态托管。

## 3D 资产（forma-3d）

游戏里的 forma 资产由 [forma-3d](https://www.npmjs.com/package/forma-3d) 建模：
几何源码 `tools/*.forma`（纯文本入库），构建时用 `forma-3d` 编译成
`assets/models/*.glb`（二进制不入库，已被 `.gitignore` 忽略，与字体子集同一
模式）。CI 的三个作业都会在 Godot 导入资源前执行：

```bash
npm install -g forma-3d@0.4.5
forma-3d eval --scene --out assets/models/snake.glb tools/snake.forma
forma-3d eval --scene --out assets/models/snake_head.glb tools/snake_head.forma
forma-3d eval --scene --out assets/models/apple.glb tools/apple.forma
forma-3d eval --scene --out assets/models/speed_up.glb tools/speed_up.forma
forma-3d eval --scene --out assets/models/slow_down.glb tools/slow_down.forma
forma-3d eval --scene --out assets/models/shield.glb tools/shield.forma
forma-3d eval --scene --out assets/models/magnet.glb tools/magnet.forma
forma-3d eval --scene --out assets/models/double.glb tools/double.forma
forma-3d eval --scene --out assets/models/tile_light.glb tools/tile_light.forma
forma-3d eval --scene --out assets/models/tile_dark.glb tools/tile_dark.forma
```

| 资产                               | 几何源码                 | 用处                                                   |
| ---------------------------------- | ------------------------ | ------------------------------------------------------ |
| `snake.glb`                        | `tools/snake.forma`      | 主菜单展示窗整条蛇（`scripts/showcase_view.gd`）       |
| `snake_head.glb`                   | `tools/snake_head.forma` | 游戏蛇头（`scripts/snake_view.gd`），随主题换色        |
| `apple.glb`                        | `tools/apple.forma`      | 普通食物内核（`scripts/food_view.gd`），跟随食物主题色 |
| `speed_up.glb` 等五种道具          | `tools/<道具名>.forma`   | 道具模型（`scripts/food_view.gd`），跟随道具颜色发光   |
| `tile_light.glb` / `tile_dark.glb` | `tools/tile_*.forma`     | 棋盘外圈装饰瓦片环（`scripts/board_view.gd`）          |

本地想预览/调试时执行同样命令即可；资产缺失时展示窗自动隐藏、蛇头/食物/道具
退回程序化几何体、装饰瓦片环跳过，不影响游戏运行。

推送 `v*` tag 或手动触发工作流后，CI 会把 Web 产物发布到 `gh-pages` 分支
（首次使用需在仓库 Settings → Pages 中选择该分支）：tag 构建进入
`vX.Y.Z/` 目录，但站点只保留最近 3 个 MINOR 版本（每个 MINOR 取最新一次发布），
手动触发进入 `debug/`，同时重新生成站点索引页与 `versions.json`；`gh-pages`
每次发布都压缩成一次提交，Web ZIP 也会作为 Release 附件上传。

## 目录结构

```text
.
├── scenes/main.tscn      # 主场景：棋盘、食物、蛇、固定相机、后处理、HUD
├── scripts/
│   ├── board_logic.gd    # 纯逻辑：关卡布局、出生点、随机空格
│   ├── board_view.gd     # 地面、底座、墙体、装饰瓦片环与传送门
│   ├── snake_view.gd     # MultiMesh 蛇身 + forma 蛇头 + 护盾 + 拖尾 + 随行灯光
│   ├── food_view.gd      # forma 食物/道具内核、光环、光柱、点光源与环绕粒子
│   ├── camera_rig.gd     # 固定机位相机、景深、推镜与抖动
│   ├── postfx.gd         # 屏幕后处理层（色差/暗角/调色/颗粒）
│   ├── hud.gd            # HUD、菜单、暂停、结算
│   ├── showcase_view.gd  # 主菜单 3D 展示窗（加载 forma-3d 生成的 snake.glb）
│   ├── game.gd           # 状态机、网格推进、输入、环境与特效
│   ├── palette.gd        # 三套配色
│   ├── synth.gd          # PCM 合成
│   ├── sfx.gd            # 音效播放器池（Autoload）
│   └── save_data.gd      # 配置与最高分（Autoload）
├── shaders/
│   ├── board.gdshader    # 湿滑金属地面
│   ├── ground.gdshader   # 棋盘外的大地面
│   ├── wall.gdshader     # 墙体棱边发光
│   ├── emissive.gdshader # 蛇身/蛇头主题色自发光
│   ├── food.gdshader     # 食物/道具内核
│   ├── beam.gdshader     # 食物光柱
│   ├── shield.gdshader   # 护盾能量球壳
│   ├── trail.gdshader    # 地面拖尾
│   └── postfx.gdshader   # 屏幕后处理
├── tools/
│   ├── subset_web_font.py     # 生成 Web 中文字体子集（CI 使用）
│   ├── snake.forma            # forma-3d 建模源码（菜单展示整条蛇）
│   ├── snake_head.forma       # forma-3d 建模源码（游戏蛇头）
│   ├── apple.forma            # forma-3d 建模源码（食物内核）
│   ├── speed_up.forma 等      # forma-3d 建模源码（五种道具模型）
│   └── tile_light/dark.forma  # forma-3d 建模源码（棋盘装饰瓦片）
├── .github/
│   ├── pages/index.template.html  # gh-pages 站点索引页模板
│   └── workflows/build.yml        # 冒烟测试 + Windows/Web 构建 + Release
└── tests/smoke_test.tscn
```

## 玩法参数

与 Flutter 版 `flutter-snake` 对齐：

| 项           | 值                                             |
| ------------ | ---------------------------------------------- |
| 棋盘尺寸     | 15×15 / 20×20 / 25×25，默认 20×20              |
| 步进间隔     | 300 / 200 / 100 ms，默认 200 ms                |
| 得分         | 普通食物 +10，双倍分期间 +20                   |
| 道具持续时间 | 加速 6s、减速 5s、护盾 10s、磁铁 6s、双倍 8s   |
| 道具出现概率 | 28%                                            |
| 加速 / 减速  | 步进间隔 ×0.65 / ×1.5（下限 60ms、上限 600ms） |

## 与 2D 版的实现差异

- 棋盘尺寸换成了世界单位：一格 1.0，蛇身中心高度 0.46
- 蛇身由圆柱段 + 球关节拼接，传送时跳过跨屏段，并在地面留下能量拖尾
- 食物、传送门、墙体都是真实几何体，自带光源与阴影
- 镜头是固定 3D 机位，带景深与进食推镜，死亡抖动通过 `h_offset/v_offset` 实现
- 桌面端开启 SSAO/SSR/景深，Web 端由后处理补偿暗角

## 字体

界面不自带字体文件，由 `scripts/ui_font.gd` 通过 `SystemFont` 读取系统字体：
Windows 微软雅黑、macOS 苹方、Linux 思源黑体/文泉驿，最后回退到 `sans-serif`。
仓库因此不含字体二进制，克隆体积更小。

Web 端拿不到系统字体，所以 `scripts/ui_font.gd` 会优先加载
`res://assets/fonts/web_cjk.otf`：CI 导出前下载 Noto Sans SC，按源码里实际
出现的字符裁剪成子集（通常几百 KB，不入库），桌面端没有该文件时仍用系统字体。

## 版本历史

### 未发布（画面升级）

- 蛇身改为圆柱 + 球关节，加入清漆高光、菲涅耳边光、流动能量环与地面拖尾
- 蛇头补齐吻部、下颌、发光眼睛、背鳍与吐信，并挂载随行聚光灯
- 棋盘换成湿滑金属着色器，新增棋盘外大地面、发光墙棱与四角光柱
- 环境升级：程序化星空、7 级 Glow、SSAO、SSR、体积雾、景深与 ACES 分级
- 新增屏幕后处理层（色差、暗角、电影调色、颗粒），Compatibility 下补偿泛光
- 进食推镜、死亡降饱和与更克制的雾/环境光，暗部对比明显增强
- 主菜单新增 forma-3d 建模的 3D 蛇形展示窗：`tools/snake.forma` 入库，CI 构建时
  编译出 `assets/models/snake.glb`（不入库），资产缺失时展示窗自动隐藏
- forma-3d 资产进入游戏：蛇头换成 `snake_head.glb`（头部随主题换色、保留吐信与
  随行灯光），食物内核换成 `apple.glb`（跟随食物主题色），缺资产时自动退回
  程序化几何体；冒烟测试补充资产加载断言
- 画面做减法：移除清漆高光、菲涅耳边光、流动能量环、程序化星空天幕、四角光柱、
  体积雾光锥、ACES 色调映射与七级泛光，视觉聚焦棋盘与走位
- 五种道具换成 forma-3d 建模（齿轮、光环、穹盾、马蹄磁铁、双球），跟随道具
  颜色发光；棋盘外圈新增 forma 棋盘格装饰瓦片环
- 3D 视角固定为面向玩家的机位，移除右键环绕与 Q/E 转动，保留滚轮缩放
- 亮度重校：蛇身自发光收敛为点缀（emission 0.45、粗糙度 0.4、金属度 0.1），
  顶点色渐变纹理在主光下清晰可读；环境光 0.35→0.85、天空能量 1.0，
  深度雾密度减半，浮尘粒子 140→60，整体不再发黑、不再糊成一团光

### v0.2.0

- 新增 Web 导出预设，网页端切换到 Compatibility 渲染器并关闭线程支持，可直接静态托管
- CI 新增 Web 构建与 GitHub Pages 版本化发布：tag 构建进入 `vX.Y.Z/`，手动触发进入 `debug/`
- 复用分数飘字与爆散粒子节点、缓存食物网格，降低连续吃食物时的创建开销
- 修正出生蛇身顺序，蛇头回到数组首位，避免开局首格自撞
- 补齐飘字与粒子池成员声明，并在复用前校验 Tween 元数据
- 冒烟测试补充出生顺序与自撞用例，断言增至 68 项

### v0.1.0

- 首个正式版本：六种关卡、五种道具、三套配色、MultiMesh 蛇身、动态光影与运行时音频合成

## 许可证

MIT
