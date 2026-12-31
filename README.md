# OffPlay — 双端离线小游戏合集

**包名**：`com.kmh.offplay` · 纯离线 · 无广告 · 无联网多人 · Android + iOS 同一套 Flutter 代码

| 版本 | 内容 |
| --- | --- |
| v1.0.0 | 102 款自研离线小游戏（含 Chromium 小恐龙、合成大西瓜及主题变种、俄罗斯方块及变体） |
| v1.1.0 | 设置：个性化（Android 默认 / M3 可换色 / MIUI X；iOS 默认 / iOS 18 风格）、反馈邮件、关于、单人/双人模式（14 款双人同屏游戏） |
| **v1.2.0** | **设置新增「第三方游戏」与「导出游戏」：自定义 `.offpack` 导入格式、OffScript 脚本解释器、网页版「OffPlay 游戏文件制作器」`tools/maker.html`** |
| **v1.3.0** | **质量修复版：重绘坦克（去掉汽车 emoji）、修复双人乒乓/冰球/坦克/拔河画面冻结并支持双人同时多指操作、合成大西瓜拖动瞄准、小恐龙二段跳与下蹲、贪吃蛇转向队列、泡泡龙拖拽发射、愤怒小鸟换鸟、心算负数、跳一跳蓄力等** |
| **v1.4.0** | **内容扩充版：新增 26 款单人游戏（棍子英雄、登山赛车、割绳子、炸弹人、青蛙过河、黄金矿工、导弹防御、登月舱、直升机穿洞、滑雪大冒险、三消堆叠、激光反射、瓶子翻转、颜色切换、螺旋跳跃、点球大战、台球、塔防、孔明棋、海战棋、猜单词、麻将消消乐、数字配对、颜色填充、冰面滑行、抓娃娃机）与 10 款双人同屏游戏（双人相扑、双人打砖块、双人抢金币、双人点点围地、双人投篮对决、双人打地鼠、双人炸弹人、双人飙车、双人泡泡对决、双人心算竞速）—— 共 152 款（单人 128 + 双人 24）** |
| **v1.5.0** | **图标更新：全新 App 图标（参照 iOS 18 自带应用简约风格）—— 天蓝→宝石蓝对角渐变 + 居中 2×2 白色圆角方块；Android 补齐自适应图标（前景/背景分层 + anydpi-v26），生成脚本 `tools/make_icon.py`** |
| **v1.6.0** | **开发者工具版：设置新增「开发者」页（可打开打包器）；Android 打包器独立成隐藏 APK（`com.kmh.offplay.packager`，无桌面入口，只能从 OffPlay 拉起，内嵌图文教程 + 3 模板 + 试玩 + 导出 `.offpack`）；Android 交付改为 **XAPK（OffPlay + 打包器两 APK）+ 自研 OffPlay Installer APK**（打开即自动安装、分块写入显示进度、装完自动卸载自己）；iOS 端打包器直接内置（`lib/packager_page.dart`，4 张教程插画 + 模板 + 试玩 + 导出）；`tools/maker.html` 同步加入新手图文教程、3 个模板与原生保存桥** |
| **v1.7.0** | **六轮 bug 排查修复版：修复 Doodle Jump 平台碰撞坐标混用（镜头移动后“在平台下方凭空弹起”）、螺旋跳跃缺口相位跳变、冰面滑行兜底关卡宝石不可达、麻将消消乐随机死局、连连看开局/洗牌死局、倒水排序不可解牌面、OffScript 递归上限失效、设置页游戏数量常量过期、窄屏(320dp)首页与俄罗斯方块按钮溢出等 14 项问题；新增 `audit_v17_test`（目录/ID 一致性）与 `narrow_v17_test`（320×568 窄屏布局回归）两套回归测试，测试总数 525 项** |
| **v1.9.0** | **退后台贴图修复 + 游戏音乐版：① 修复 App 切到后台再回前台后贴图（emoji 精灵/画布图层）无法显示的问题——回前台时清空 Flutter 图片缓存并对所有游戏页/首页/设置页/打包器整页换 Key 重建重绘（`ResumeRepaint` + `ResumeAware`，放进 `lib/engine/base.dart`），同时切后台暂停游戏计时器、回前台恢复；② 设置新增「音乐」页：最上面是开关，紧接着是导入（支持 mp3 / m4a / aac / wav / ogg / flac / opus / wma / aiff / aif / mid，可多选，复制进应用私有目录），下面是播放方式（随机播放 / 列表顺序从上往下），最下面是音乐列表（点曲目即播、播放/暂停、删除，可删除正在播的那首自动接续）；原生播放器 Android `MediaPlayer`、iOS `AVAudioPlayer`（后台继续播放），通过 `MethodChannel("offplay/audio")` 对接，开关/播放方式/列表持久化，开关开启时启动自动续播；③ iOS 18 风格修复导航栏 Hero 转场 TextStyle inherit 不一致（`cupertinoOverrideTheme` + `navActionTextStyle`）；新增 `test/v19_test.dart`** |
| **v1.8.0** | **真风格 + 精简变种版：① Android「Material 3」改为真正的 Material 3 组件（SliverAppBar.large / SearchBar / ChoiceChip / Card.filled / ListTile / Divider / SegmentedButton 等，Material You `ColorScheme.fromSeed` 可换主题色），iOS「iOS 18」改为真正的 Cupertino 组件（CupertinoPageScaffold / CupertinoSliverNavigationBar 大标题 / CupertinoSearchTextField / CupertinoListSection.insetGrouped / CupertinoListTile / CupertinoSlidingSegmentedControl / CupertinoPageRoute 右滑返回），不再手绘“高仿”；原自绘仿 MIUI 的 miuix 风格已移除（旧配置自动回落默认风格）；② 精简变种：一款游戏的变种不超过 2 个（每族最多 3 款）—— 合成大西瓜 13→3（标准 / 合成饮料 / 极速）、俄罗斯方块 4→3（去掉迷你）、贪吃蛇 4→3（去掉迷宫）；目录变为 单人 116 + 双人 24 = 140 款；新增 `audit_v18_test` 校验组件类型与变种上限** |

| **v2.0.0** | **收藏 + 游戏动画版：① 长按首页任意游戏卡片（默认 / Material 3 / iOS 18 三种风格均支持，双人模式与第三方游戏同样可用）弹出“是否收藏”弹窗（Material `AlertDialog` / iOS `CupertinoAlertDialog`），确认后写入本地收藏并在卡片上显示星标，首页分类栏出现「⭐ 收藏」可一键筛出收藏的游戏，再长按可取消收藏（收藏清空后分类自动消失）；iOS 18 首页新增 Cupertino 胶囊分类栏以支持「⭐ 收藏」筛选；② 为游戏增加动画：`ArcadeState` 新增 60fps 动画时钟 `AnimClock`（`lib/engine/anim.dart`，按需 `wake` 唤醒、动画结束自动停止逐帧重绘，暂停/切后台冻结），`Painter2` 支持 `repaint` 监听；**2048 三种规格**方块滑动补间 + 合并弹跳 + 新块回弹出现，**俄罗斯方块**下落逐格滑行 + 消行白闪/胀大/缩小淡出 + 得分飘字（四行 TETRIS!），**贪吃蛇**每节在格子间平滑滑行 + 新尾巴弹出，**合成大西瓜**投放挤压弹跳 + 合成扩散圆环 + 得分飘字，**消消乐**选中回弹 + 消除破碎淡出 + 得分飘字，**打砖块**砖块碎片粒子 + 小球拖尾；所有游戏统一加入分数变化弹跳、暂停/结算浮层淡入放大回弹、“新纪录！”弹性弹出；新增 `lib/favorites.dart`、`lib/engine/anim.dart`、`test/v20_test.dart`** |
| **v2.1.0** | **新图标版（「断网也能玩」主题）：顶层是白色 Wi-Fi 图标被一条横向圆角粗线「一横」划掉（横线两侧留出渐变底色缝隙，把 Wi-Fi 从中间切断），底层是白色游戏手柄（十字方向键 + 双按键镂空透出底色），**背景渐变与 v1.5 完全一致**；全部由 `tools/make_icon.py` 用 PIL 几何绘制 + 布尔遮罩手工合成（3× 超采样，不使用任何 AI 生成）；同步更新 iOS AppIcon 19 张、Android 传统图标 5 张、自适应图标前景/背景 10 张，以及安装器 / 打包器同款图标 10 张** |
| **v2.2.0** | **每游戏独立界面皮肤版：调研 2025–2026 主流同类游戏热度榜与界面（Block Blast、羊了个羊、开心消消乐、地铁跑酷、现代俄罗斯方块手游、贪吃蛇大作战、8 Ball Pool、合成大西瓜、Vita Mahjong 等），新增 `lib/engine/skin.dart`（`GameSkin` 皮肤模型 + 13 种 HUD 布局 `HudStyle` + 14 种背景底纹 `DecoKind`，56 款重点游戏逐款手工调校，其余 84 款按皮肤族程序化生成）与 `lib/engine/skin_view.dart`（`SkinBackdrop` 渐变+底纹背景、`SkinTopBar` 顶栏、`SkinHud` 13 种得分栏）；140 款游戏全部换上互不重复的独立界面（背景渐变 / 得分栏 / 顶栏按钮 / 底纹 / 浮层配色各不相同），`ArcadeState` 统一接入新骨架，第三方脚本游戏使用紫色星空兜底皮肤；新增 `test/v22_test.dart`** |
## v1.2.0：第三方游戏

### 1. 直接体验
设置 → 第三方游戏 → **安装示例**（3 款脚本示例：接苹果 / 打砖块 / 跳跃小鸟）；或 → **导入游戏包** 选择 `.offpack` 文件。
导入后首页单人模式会出现「第三方」分类，玩法、最高分、游玩次数与内置游戏一致。

### 2. 第三方游戏是什么语言？
与内置游戏相同的语言：**Dart 语法子集（OffScript）**，由 App 内置的解释器（`lib/thirdparty/script_lang.dart`）在运行时执行，所以导入后无需重新编译 App。

```dart
int score = 0;
void init() { score = 0; }
void update(double dt) { }
void draw(Canvas g) {
  g.clear(0xFF0B1220);
  g.circle(g.width / 2, g.height - 80, 24, 0xFF38BDF8);
  g.text("得分 " + str(score), 12, 24, 16, 0xFFFFFFFF);
}
void onTap(double x, double y) { }
```

钩子：`init()` `update(dt)` `draw(g)` `onTap(x,y)` `onDrag(x,y,dx,dy)` `onRelease()`；
绘图：`g.clear / rect / circle / line / text / emoji`（`g.width` `g.height`，或全局 `W` `H`）；
计分：给全局 `score` 赋值即显示并记录最高分；`finish("结算")` 结束本局；
内置函数：`rand randInt abs sin cos tan atan2 sqrt pow floor ceil round min max str int len print finish pi`。

完整速查见 App 内「第三方游戏 → 脚本说明 / 制作器」，或 `tools/maker.html` 页面底部。

### 3. `.offpack` 导入文件格式
一个 zip 压缩包，扩展名 `.offpack`：

```
manifest.json
games/<id>/main.dart
```

```json
{
  "format": "offplay-offpack",
  "version": 1,
  "packName": "我的游戏包",
  "exportedBy": "OffPlay Maker (web) v1.2.0",
  "createdAt": 1767225600000,
  "games": [
    {"id":"tp_catch_apple","name":"接苹果","icon":"🍎","desc":"拖动篮子接住苹果","author":"我","entry":"games/tp_catch_apple/main.dart"}
  ]
}
```

规则：`id` 自动规范化为 `tp_` 前缀 + 小写字母数字下划线（避免与内置游戏冲突）；同 `id` 重复导入视为更新；单款脚本 ≤ 256 KB，整包 ≤ 4 MB，最多 200 款。

### 4. 游戏文件制作器
`tools/maker.html`（也随 Release 以 `OffPlay-游戏制作器.html` 提供）：单文件、纯离线网页，浏览器打开即用：
选择/粘贴脚本文件 → 填名称、图标 emoji、简介、作者 → **生成 .offpack** → 回到 App「导入游戏包」。
支持把多款游戏加入「游戏包列表」一次打包。

### 5. 导出游戏
设置 → 导出游戏：勾选已导入的第三方游戏 → **导出为 .offpack**（系统保存对话框保存），
导出的文件与制作器产物格式完全一致，可再次被 OffPlay 导入，也可分享给其他人。

### 6. 源码位置（v1.2.0 新增）
```
lib/thirdparty/script_lang.dart    OffScript 词法/语法/解释器
lib/thirdparty/pack.dart           .offpack 编解码与校验
lib/thirdparty/tp_store.dart       第三方游戏本地存储（thirdparty/*.json）
lib/thirdparty/script_game.dart    ScriptGame：把脚本接到游戏引擎/画布
lib/thirdparty/tp_samples.dart     3 款示例脚本
lib/thirdparty_pages.dart          第三方游戏 / 导出游戏 / 脚本说明页面
tools/maker.html                   OffPlay 游戏文件制作器（单文件网页）
tools/gen_sample_pack.dart         生成示例 .offpack
test/thirdparty_test.dart          解释器/打包/示例脚本单测
test/thirdparty_ui_test.dart       ScriptGame 与三个页面的组件测试
```

## v2.2.0：每款游戏独立界面

### 1. 调研依据（同类游戏热度排行 + 界面参考）
- 2025 全球手游下载榜（AppMagic / Sensor Tower）：Block Blast!、Subway Surfers（地铁跑酷）、Ludo King、Vita Mahjong、8 Ball Pool、Candy Crush、Snake Clash 等；
- 微信小游戏 2025-11/12 畅玩榜：《羊了个羊：星球》、《抓大鹅》、《俄罗斯方块拼图》、《打个螺丝》等；
- 逐款查阅界面截图后归纳出 13 种 HUD、14 种底纹。

### 2. 皮肤系统
| 组件 | 说明 |
| --- | --- |
| `lib/engine/skin.dart` | `GameSkin`（bg 渐变 / panel 卡片 / accent 强调色 / accent2 / onBg / onPanel / onAccent / radius / dark / hud / deco / signature）；`HudStyle` 13 种：candyPills（Block Blast·合成大西瓜）、neonFrame（俄罗斯方块）、grassBoard（羊了个羊）、subwayHud（地铁跑酷·贪吃蛇大作战）、candyRibbon（开心消消乐）、flipBoard（台球·体育）、paperLine（数独·纸面）、goldFelt（纸牌·麻将）、spaceHud（太空射击）、cabinet（吃豆人·街机）、woodSign（休闲田园）、glassPill（简约现代）、splitVs（双人同屏）；`DecoKind` 14 种底纹 |
| `lib/engine/skin_view.dart` | `SkinBackdrop` 渐变 + 14 种 `CustomPainter` 底纹；`SkinTopBar` 返回（系统 `BackButton`）/ 暂停 / 重开 + 标题；`SkinHud` 13 种得分栏（数值变化弹跳） |
| 分配规则 | `GameSkin.of(id)`：56 款重点游戏查 `kCuratedSkins` 手工调校，其余按皮肤族（syn/pk/cube/pz/xx/jj/xc/qp/vs）自动生成，140 款 `signature` 互不重复；未知 / 第三方 id 走 `GameSkin.fallback` 紫色星空 |
| 接入 | `ArcadeState.build` 改为 `SkinBackdrop → SkinTopBar → SkinHud → 提示 → 游戏画布`，暂停 / 结算浮层使用皮肤配色、圆角、按钮色；得分变化弹跳、浮层入场动画全部保留 |
| 兼容 | 保留 `ArcadeState.skin` getter；第三方 `ScriptGame` 页面同样套用兜底皮肤并通过页面返回按钮（系统 BackButton）返回；合成大西瓜三款的容器底色 / 边线 / 警戒线 / 飘字跟随皮肤（奶油底 + 橙色描边，参考原版） |

### 3. 源码位置（v2.2.0 新增/修改）
```
lib/engine/skin.dart                  GameSkin / HudStyle / DecoKind / kCuratedSkins / 自动生成表
lib/engine/skin_view.dart             SkinBackdrop / SkinTopBar / SkinHud / 底纹绘制
lib/engine/base.dart                  ArcadeState 接入皮肤骨架与浮层配色
test/v22_test.dart                    140 款皮肤唯一性 / 13 种 HUD / 14 种底纹 / 全部游戏页面渲染（13 项）
```

## v2.1.0：全新「断网」图标

### 1. 图标设计（背景不变，自己 P 图，非 AI 生成）
- **背景**：沿用 v1.5 的天蓝 → 宝石蓝对角渐变（`STOPS` 与 `gradient_fast` 一行未改，像素级保持一致）。
- **顶层**：白色 Wi-Fi 图标（外 / 中 / 内三条圆弧 + 底部圆点），被一条横向圆角粗线 **「一横」** 划掉——横线两侧留出底色缝隙，把 Wi-Fi 从中间切断，寓意「没有网络也能玩」。
- **底层**：白色游戏手柄（圆角机身 + 左右握把，十字方向键与两个圆按键做镂空，透出渐变底色），代表离线小游戏。
- **画法**：`tools/make_icon.py` 全部用 `PIL.ImageDraw` 画几何形状（圆弧扇区多边形、圆角矩形、圆），再用 `ImageChops` 做布尔遮罩合成为一张字形掩膜，叠在渐变背景上；3× 超采样（3072）后 LANCZOS 缩小，边缘干净。

### 2. 同步生成的资源
| 资源 | 位置 | 说明 |
| --- | --- | --- |
| iOS AppIcon | `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | 按 `Contents.json` 生成 19 张，满版不透明 RGB |
| Android 传统图标 | `android/app/src/main/res/mipmap-{mdpi..xxxhdpi}/ic_launcher.png` | 5 档密度（48–192px），烘焙 squircle 圆角 |
| Android 自适应图标 | `mipmap-*/ic_launcher_foreground.png` + `ic_launcher_background.png` | 前景缩至 0.70× 居中，圆形/圆角方形启动器遮罩下都不被裁切 |
| 安装器 / 打包器图标 | `android_extras/{installer,packager}/res/mipmap-*/ic_launcher.png` | 与主图标同款，共 10 张 |
| 预览图 | `tools/icon_preview/` | `icon_1024_master.png`、`icon_512.png`（XAPK 的 `icon.png`）、`preview_light/dark/adaptive.png` |

重新生成：`python3 tools/make_icon.py --preview`

## v2.0.0：收藏 · 游戏动画

### 1. 长按游戏卡片收藏（新增）
- 首页任意游戏卡片（自带游戏、双人模式游戏、第三方游戏；默认 / Material 3 / iOS 18 三种风格）**长按**即弹出「是否收藏」弹窗：
  - 默认 & Material 3：`AlertDialog`（星形图标 + 游戏名 + “是否收藏「xxx」？收藏后可以在「⭐ 收藏」分类里快速找到它。”），按钮 `取消` / `收藏`；
  - iOS 18：`CupertinoAlertDialog`（`取消` / `收藏`）。
- 确认收藏后：卡片显示金色星标（经典网格右上角星标、M3 卡片右上角星标、iOS 列表标题后星标），底部提示“已收藏「xxx」”；首页分类栏在「全部」后面出现 **「⭐ 收藏」**，点进去只显示收藏的游戏（iOS 18 的收藏视图统一归到「⭐ 收藏（N）」分组）。
- 已收藏的游戏再次长按，弹窗变成「取消收藏」（内容“已经在收藏夹里，要取消收藏吗？”），确认后移除；收藏清空后「⭐ 收藏」分类自动消失并回到「全部」。
- 收藏保存在本地 `SharedPreferences`（key `fav_ids`，字符串列表，按收藏先后顺序），重开 App 仍在；与“最高分”一样纯本地、无网络。实现见 `lib/favorites.dart`（`FavStore.favorites` ValueNotifier + `toggle / setFav / clear / ensureInit`）。
- iOS 18 首页在搜索框下方新增 Cupertino 胶囊分类栏（`CupertinoButton` 胶囊，选中高亮 `activeBlue`），因此三种风格都可以切到「⭐ 收藏」。

### 2. 游戏动画（新增）
**通用动画时钟**（`lib/engine/anim.dart` + `lib/engine/base.dart`）
- `AnimClock`：`now / dt / busy`，`wake(秒)` 约定接下来这段时间逐帧重绘，`advance(dt)` 由 `ArcadeState` 内的 `Ticker` 驱动；动画结束那一帧仍会补通知一次，之后自动停止通知（不空转耗电）。
- `ArcadeState.animated`（默认 `false`）：带动画的游戏 override 为 `true` 后自动创建 Ticker；暂停 / 结算 / 切后台时停表，继续游戏 / 回前台时恢复，重开一局时 `anim.reset()`；`dispose` 时释放 Ticker（测试里不会残留活动 Ticker）。
- `Painter2(fn, repaint: anim)`：画布直接监听时钟逐帧重绘，**逻辑数据仍然立即更新**（不影响任何玩法判定与自动化测试）。
- 缓动工具：`animProgress / easeOutBack / easeOutCubic / easeInOutCubic / lerpD`。

**具体游戏动画**

| 游戏 | 动画 |
| --- | --- |
| 2048（4×4 / 5×5 / 6×6） | 每次滑动记录每个目标格的来源格：普通方块从原格**平滑滑到新格**（`easeOutCubic`，0.11s）；两块合并时两个源方块一起滑到目标格后**合并结果弹一下**（0.16s）；本回合新生成的方块**回弹放大出现**（`easeOutBack`）；方形数字随方块一起移动，玩家能清楚看到每个数字去了哪里 |
| 俄罗斯方块（3 款） | 方块每次下落都在上一行与当前行之间**平滑滑行**（80ms，软降同样生效）；消行时整行白闪 → 方块**胀大 → 缩小淡出**（0.30s）；同时弹出 **`+分数` 飘字**，一次消四行额外飘出 `TETRIS!` |
| 贪吃蛇（3 款） | 每一节蛇身从上一步的位置**平滑滑到当前格**（穿墙瞬移的一步不做补间，直接落位）；吃到果实时新长出的尾巴**由小弹出** |
| 合成大西瓜（3 款） | 果子投放/合成时**由小胀大**并带落稳前的**挤压回弹**；合成保留扩散圆环，并新增 **`+分数` 飘字**向上飘起淡出 |
| 消消乐（三消） | 选中方块**弹一下**（放大回落 + 金色描边）；消除时被消掉的图标在原格**炸开放大、变亮、淡出**（连击波次依次延迟），并在盘面中央飘出本次 **`+得分`** |
| 打砖块（3 款） | 砖块被击中时飞溅**彩色碎片粒子**（打碎时更多，带重力与阻尼），小球带**拖尾** |

**所有游戏统一生效的界面动画**
- 计分栏的“得分 / 最高”数值变化时**弹跳放大再回落**（`TweenAnimationBuilder` + `easeOutBack`）；
- 暂停 / 结算浮层：遮罩淡入、卡片由小到大回弹、标题弹出，“新纪录！”用 `elasticOut` 弹性放大。

### 3. 源码位置（v2.0.0 新增/修改）
```
lib/engine/anim.dart                 AnimClock 动画时钟、缓动函数
lib/favorites.dart                   FavStore 收藏持久化
lib/engine/base.dart                 ArcadeState Ticker/anim/animated、暂停联动、分数弹跳、浮层入场动画、Painter2 repaint
lib/main.dart                        长按收藏弹窗、星标、⭐ 收藏 分类、iOS 18 分类胶囊栏
lib/games/puzzle.dart                2048 滑动/合并/出现动画
lib/games/tetris.dart                俄罗斯方块滑行下落、消行动画、得分飘字
lib/games/snake.dart                 贪吃蛇平滑滑行、新尾巴弹出
lib/games/suika.dart                 合成大西瓜挤压回弹、得分飘字
lib/games/match.dart                 消消乐选中回弹、消除破碎、得分飘字
lib/games/arcade.dart                打砖块碎片粒子、小球拖尾
test/v20_test.dart                   收藏存储/三种风格长按弹窗/双人模式/窄屏/动画时钟/各游戏动画回归（21 项）
test/v22_test.dart                   140 款皮肤唯一性/13 种 HUD/14 种底纹/全部游戏页面渲染（13 项）
```

## v1.9.0：退后台贴图修复 · 游戏音乐

### 1. 退后台后贴图无法显示（已修复）
- **现象**：App 切到后台（锁屏 / 切到别的 App）再回来，游戏里的贴图（画布用 `TextPainter` 画的 emoji 精灵、`Image.asset` 插画）变成空白或一直不刷新。
- **原因**：回前台后引擎回收了 GPU 纹理 / 字形图集，但 Flutter 认为界面“没变化”不会重新光栅化未变的图层（`RepaintBoundary` 里的游戏画布、列表项）。
- **修复**（`lib/engine/base.dart`）：
  - 新增 `ResumeRepaint`（`WidgetsBindingObserver`）：收到 `resumed`（或系统内存告急 `didHaveMemoryPressure`）时清空 `imageCache` 并递增 `epoch`；
  - 新增 `ResumeAware`：用 `ValueListenableBuilder` + `KeyedSubtree(key: ValueKey(epoch))` 包住页面，`epoch` 一变就整页换新 Key 重建、全部重新光栅化。游戏页（`ArcadeState`）、首页、设置/个性化/模式/关于/开发者、音乐页、打包器、第三方游戏页全部已包；
  - `ArcadeState` 同时监听生命周期：切到后台（`paused`/`hidden`）暂停 `Timer`（游戏不在后台空转耗电），回前台重启计时并强制 `setState`；
  - 首页回前台时额外清空搜索框并让列表重新构建。

### 2. 设置 → 音乐（新增）
入口：设置 → 游戏 分组第一行「🎵 音乐」（显示“已开启/已关闭 · 列表 N 首”）。页面从上到下依次是：

| 位置 | 内容 |
| --- | --- |
| 最上面 | **开关**：打开后自动开始播放（有当前曲目则继续，否则按播放方式挑一首）；关闭即停止 |
| 紧接着 | **导入**：调系统文件选择器，可多选；支持 `mp3 / m4a / aac / wav / ogg / flac / opus / wma / aiff / aif / mid`，文件复制进应用私有目录 `music/`，不依赖原文件与网络 |
| 中间 | **播放方式**：`随机播放`（每首播完随机抽下一首，不会连着重复同一首）/ `列表顺序（从上往下）`（从最上面一首开始依次往下，播完回到第一首） |
| 最下面 | **音乐列表（N 首）**：每行显示曲名、格式/大小；点歌名即播放该曲，行尾按钮播放/暂停、删除（删正在播的那首会自动接着播下一首，全删完则停止）；空列表有提示文案 |

三种外观（默认 / 真 Material 3 / 真 iOS 18 Cupertino）都有对应的原生控件实现：iOS 18 用 `CupertinoSwitch`、`CupertinoSlidingSegmentedControl`、`CupertinoListTile`；M3 用 `SwitchListTile`、`SegmentedButton`、`ListTile`。开关、播放方式、列表都持久化到 `SharedPreferences`，重新打开 App 还在，开关开着时启动自动续播。

**原生播放器**（不引入任何第三方音频插件，纯本地离线）：
- Android `MainActivity.kt`：`MediaPlayer`（音乐流音频属性、支持后台与息屏继续播放）；
- iOS `AppDelegate.swift`：`AVAudioPlayer` + `AVAudioSession(.playback)`，`Info.plist` 增加 `UIBackgroundModes: audio`；
- Dart 侧 `lib/music.dart` 通过 `MethodChannel("offplay/audio")` 调用 `play / pause / resume / stop / setVolume`，原生在播完/出错时回调 `onComplete / onError`；播放失败的曲目给出提示，连续多首失败会自动跳过并在全部失败时停止（不会死循环）。

### 3. 顺带修复
- iOS 18 风格下从设置页进入子页面时，导航栏 Hero 转场会断言 `Failed to interpolate TextStyles with different inherit values`（大标题 34pt 与返回按钮 `navActionTextStyle` 的 `inherit` 不一致）→ `buildCupertinoTheme()` 显式给 `navActionTextStyle`，`_iosTheme()` 加 `cupertinoOverrideTheme`，根 `MaterialApp` 外再包一层 `CupertinoTheme`。

### 4. 源码位置（v1.9.0 新增/修改）
```
lib/music.dart                       音乐模型、播放顺序算法、MusicState（导入/列表/开关/模式/播放控制）
lib/settings.dart                    MusicPage（三风格）+ 设置页「音乐」入口
lib/engine/base.dart                 ResumeRepaint / ResumeAware / ArcadeState 生命周期
lib/main.dart                        根节点 CupertinoTheme、首页退后台回前台重建
lib/theme.dart                       buildCupertinoTheme 补 navActionTextStyle、_iosTheme 加 cupertinoOverrideTheme
lib/packager_page.dart               包 ResumeAware
android/app/src/main/kotlin/com/kmh/offplay/MainActivity.kt   offplay/audio 通道（MediaPlayer）
ios/Runner/AppDelegate.swift         offplay/audio 通道（AVAudioPlayer）
ios/Runner/Info.plist                UIBackgroundModes: audio
test/v19_test.dart                   贴图修复 / 生命周期 / 音乐顺序算法 / 列表持久化 / 三种风格音乐页 / 窄屏
```

## v1.8.0：真正的组件风格 · 精简变种

### 1. 把「高仿风格」改成真正的风格
- **Android · Material 3（真组件）**：首页 = `SliverAppBar.large` 大标题 + `SearchBar` + `ChoiceChip` 分类 + `SliverGrid` + `Card.filled`（M3 色调容器）+ `IconButton.filledTonal`；设置/个性化/模式/关于/开发者 = `Card.filled` + `ListTile` + `Divider` + `SnackBar`；主题色用官方 `ColorScheme.fromSeed`（Material You）生成，可在「个性化」里选 12 个预设色或用色相滑杆自定义。
- **iOS · iOS 18（真 Cupertino 组件）**：首页 = `CupertinoPageScaffold` + `CupertinoSliverNavigationBar`（大标题「游戏」）+ `CupertinoSearchTextField` + `CupertinoListSection.insetGrouped` / `CupertinoListTile` 分组列表；设置等页面全部是 Cupertino 分组列表，风格切换用 `CupertinoSlidingSegmentedControl`，模式/风格单选用系统蓝色 `check_mark` 勾选，页面转场用 `CupertinoPageRoute`（支持左缘右滑返回）。
- **移除 miuix**：MIUI X 没有官方 Flutter 组件库可用，之前的「MIUI X」是自绘高仿，本次直接下掉；旧版本如果保存过 miuix 配置，启动时自动回落到默认风格。Android 现在是「默认风格 / Material 3」，iOS 是「默认风格 / iOS 18」。

### 2. 变种精简（一款游戏变种 ≤ 2）
| 家族 | 之前 | 现在 |
| --- | --- | --- |
| 合成大西瓜 | 13 款（标准 + 合成饮料/动物/甜品/星球/表情/蔬菜/海洋/宝石/运动/怪兽/花园/极速） | **3 款**：合成大西瓜（标准）、合成饮料、合成大西瓜·极速 |
| 俄罗斯方块 | 4 款（标准/极速/迷你/垃圾行） | **3 款**：俄罗斯方块、极速俄罗斯、垃圾行俄罗斯（去掉迷你俄罗斯） |
| 贪吃蛇 | 4 款（标准/穿墙/极速/迷宫） | **3 款**：贪吃蛇、穿墙贪吃蛇、极速贪吃蛇（去掉迷宫贪吃蛇） |

其余家族原本就是 ≤3 款（原版 + 至多 2 个变种），保持不变。删除后目录：**单人 116 款 + 双人 24 款 = 140 款**。

## v1.7.0：六轮 bug 排查修复

本轮只做“找 bug → 修 → 再查一遍”，共做了 6 遍检查：

| 轮次 | 检查范围 | 修掉的问题 |
| --- | --- | --- |
| 第 1 遍 | 全局引擎、首页、设置、第三方脚本/打包 | 设置/关于页写死的“102 款单人 + 14 款双人”与实际目录（128 + 24）不一致 → 改为从目录实时计算；提示文字最多 2 行在窄屏被截断 → 放宽到 3 行；OffScript 递归超限时把深度计数清零导致 finally 里减成负数、递归上限形同虚设；`.offpack` 截断名称/图标时可能把 emoji 代理对劈开 |
| 第 2 遍 | 合成大西瓜、俄罗斯方块、小恐龙、贪吃蛇、泡泡龙、连连看、倒水排序 | 俄罗斯方块底部 5 个按钮在 320dp 窄屏横向溢出（加 FittedBox 兜底）；连连看随机发牌与洗牌后可能无任何可消的一对 → 发牌/洗牌改为重排到有解；倒水排序随机发牌可能不可解 → 加带剪枝的 DFS 求解器校验可解性后再发牌；清理未使用的 `_vAcc` |
| 第 3 遍 | 跑酷、弹球、涂鸦跳跃、跳一跳类、螺旋跳跃、冰面滑行、麻将、台球、割绳子等 30 余款玩法脚本 | 涂鸦跳跃平台碰撞把世界坐标 `p.y` 和屏幕坐标 `p.y - camY` 混用，镜头一上移落点整体偏低（在平台下方凭空弹起）；螺旋跳跃缺口相位绑定 `layers.indexOf` 导致删层后所有缺口瞬间跳变；冰面滑行兜底关卡的宝石放在内部格子永远吃不到；麻将消消乐随机牌面可能死局 → 改为按“当前可拿的两张配一对”生成必定可解牌面，并修正同层重叠牌的点击优先；投篮机篮筐速度随时间无上限增长 → 封顶 |
| 第 4 遍 | 320×568 窄屏全量扫描（全部 152 款游戏 + 4 种风格的首页/设置/个性化/模式/关于/开发者） | 经典首页 AppBar 副标题在窄屏横向溢出 59px（改 Flexible + 省略号）；经典 / M3 / MIUIX 首页网格卡片高度不够导致底部溢出 → 改为固定 mainAxisExtent；新增 `test/narrow_v17_test.dart` 回归 |
| 第 5 遍 | `dart analyze lib test` 静态检查 | 清掉 `unused_import`/`unused_element`/`unnecessary_non_null_assertion`、6 处已废弃的 `withOpacity` 等 warning/info |
| 第 6 遍 | 版本号、目录计数、构建与全量测试 | 版本号升至 1.7.0+8、`kSingleCount/kTwoPlayerCount` 动态化、`audit_v17_test` 新增（每个游戏 state.id 必须等于目录 id、标题/提示非空），全量测试 + 实际打包验证 |

## v1.6.0：开发者 · 打包器 · XAPK / Installer

### 1. 设置 → 开发者
设置页最下方新增「开发者」分组：显示 OffPlay 版本、运行平台、第三方游戏数量、脚本包格式，以及核心入口 **打包器**。

### 2. 打包器
- **Android**：独立 APK，包名 `com.kmh.offplay.packager`，**没有 LAUNCHER 入口**（装完桌面无图标、完全隐藏），只能由 OffPlay 通过 `com.kmh.offplay.action.OPEN_PACKAGER` 拉起。
  第一次在「设置 → 开发者 → 安装打包器」时由 OffPlay 用 `PackageInstaller` 会话从内嵌 `assets/packager.apk` 写入并回报进度（“安装未知应用”权限需在系统设置里允许一次；系统安装确认框无法被普通应用绕开）。
  打包器本体是一个 WebView 加载 `assets/maker.html`（与仓库 `tools/maker.html` 同源），并通过 `window.OffPlaySave.save(name, base64)` 桥接系统「保存到…」对话框写出 `.offpack`。
- **iOS**：不使用第二个包，打包器直接内置在 App 里（`lib/packager_page.dart`）：图文教程（4 步 + 4 张插画）、模板（接苹果 / 打砖块 / 跳跃小鸟）、代码编辑、**试玩**（内置 `ScriptGame` 引擎直接跑）、**导出 `.offpack`**（系统保存对话框）。
- **教程**：4 步图文教程「脚本与 .offpack 是什么 → 从设置打开打包器 → 选模板改一改 → 导入 OffPlay 开玩」+ 常见问题 + 脚本函数速查，`tools/maker.html` 与内置打包器里内容一致，新手照着点即可。

### 3. Android 交付形态：XAPK + OffPlay Installer
| 文件 | 说明 |
| --- | --- |
| `OffPlay-1.6.0.xapk` | zip：`manifest.json` + `com.kmh.offplay.apk` + `com.kmh.offplay.packager.apk` + `icon.png`（`manifest.json` 为标准 XAPK 字段，并附带 `apks` 数组列出两个包） |
| `OffPlay-1.6.0-installer.apk` | 自研安装器（`com.kmh.offplay.installer`）：内嵌上面两个 APK，打开自动依次安装、自写 `PackageInstaller` 会话分块写入并显示进度条/百分比/日志，两个包装完自动拉起 OffPlay 并卸载自己 |

说明：有 root（`su` 可用）时安装器用 `pm install -r -t` 静默安装、`pm uninstall` 静默卸载自己；无 root 时 `PackageInstaller` 在首次安装/覆盖安装时仍会弹出系统「是否安装」确认框（Android 安全机制，普通应用无法跳过），日志与进度会同步显示，装完用系统卸载确认框卸载安装器。

### 4. 源码位置（v1.6.0 新增）
```
lib/devtools.dart                    开发者页原生桥（offplay/dev MethodChannel）
lib/packager_page.dart               iOS 内置打包器（教程/模板/编辑/试玩/导出）
lib/settings.dart                    + 开发者分组与 DeveloperPage
android/app/src/main/kotlin/com/kmh/offplay/MainActivity.kt   查询/拉起/安装打包器 + PkgInstallReceiver
android_extras/offplay/              CI 用：flutter create 后覆盖的 MainActivity.kt 与 AndroidManifest.xml
android_extras/packager/             打包器 APK 源码（WebView + SaveBridge + 文件选择）
android_extras/installer/            安装器 APK 源码（自动安装 / 进度 / 自卸载）
assets/tutorial/step1..4.jpg         新手教程插画
tools/build_android_extras.sh        aapt2 + javac + d8 + zipalign + apksigner 直编（无需 Gradle）
```


## 构建

```bash
flutter pub get
flutter test
# ① 先编 Android 隐藏打包器 → 自动同步到 assets/packager.apk（OffPlay 会内嵌它）
bash tools/build_android_extras.sh packager
# ② 编 OffPlay APK
flutter build apk --release
# ③ 编安装器 APK（内嵌 OffPlay + 打包器）与 XAPK
bash tools/build_android_extras.sh installer
bash tools/build_android_extras.sh xapk
# iOS（macOS）：flutter build ios --release --no-codesign → 打包 Payload → .ipa（打包器已内置，无需额外产物）
```
见 `.github/workflows/build.yml`（iOS 未签名 IPA 与 Android APK 均由 GitHub Actions 构建并发布到 Releases）。
