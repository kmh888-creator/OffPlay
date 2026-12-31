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

## 构建

```bash
flutter pub get
flutter test
flutter build apk --release
# iOS（macOS）：flutter build ios --release --no-codesign → 打包 Payload → .ipa
```
见 `.github/workflows/build.yml`（iOS 未签名 IPA 与 Android APK 均由 GitHub Actions 构建并发布到 Releases）。
