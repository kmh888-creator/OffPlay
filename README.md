# OffPlay v1.0.0

OffPlay 是一款**纯离线**小游戏合集 App（Android + iOS 双端，Flutter 一套代码），内置 **102 款**自研小游戏，无网络依赖、无广告、无多人玩法。

- 包名：`com.kmh.offplay`，版本 1.0.0 (1)，minSdk 24 / iOS 15.0+
- 安装包见 [Releases v1.0.0](https://github.com/kmh888-creator/OffPlay/releases/tag/v1.0.0)
  - `OffPlay-1.0.0-android.apk`：Android release APK
  - `OffPlay-1.0.0-unsigned.ipa`：iOS 未签名 IPA（TrollStore / AltStore / Sideloadly 自签安装）

## 玩法分类（102 款）

| 分类 | 数量 | 代表游戏 |
|---|---|---|
| 合成 | 13 | 合成大西瓜、合成饮料、合成动物、合成甜品、合成星球、合成宝石… |
| 跑酷 | 7 | 小恐龙快跑（Chromium T-Rex）、小恐龙·极速版、像素忍者跑酷、像素小鸟、火箭穿洞、像素跳跳、翻滚小球 |
| 方块 | 7 | 俄罗斯方块、极速俄罗斯方块、俄罗斯方块·大师、俄罗斯方块·宽屏、方块爆破、2048… |
| 益智 | 26 | 扫雷、数独、推箱子、华容道、汉诺塔、算24点、迷宫、接水管、数织… |
| 街机 | 14 | 打砖块、太空侵略者、飞机大战、吃豆人、坦克大战、弹珠台、陨石躲避… |
| 消消乐 | 11 | 消消乐、翻牌记忆、连连看、泡泡龙… |
| 棋牌 | 9 | 五子棋、黑白棋、井字棋、四子棋、纸牌接龙、蜘蛛纸牌、跳棋 |
| 休闲 | 15 | 打地鼠、切水果、跳一跳、投篮、高尔夫、别踩白块、心算挑战… |

完整清单见 `OffPlay-1.0.0-游戏清单.md`（随 Release 附件提供）。

## 项目结构

```
lib/
  main.dart            # 首页：搜索 + 分类筛选 + 游戏宫格
  catalog.dart         # 102 款游戏注册表与分类
  engine/base.dart     # 统一游戏骨架（计分/最高分/暂停/重开/结算）+ Canvas 绘图工具
  games/*.dart         # 各玩法实现（suika/tetris/runner/puzzle/snake/match/board/cards/arcade/think/extra）
test/
  catalog_test.dart    # 目录完整性：102 条、id 唯一
  smoke_test.dart      # 逐款构建 + 推进若干 tick 的冒烟测试
```

最高分与游玩次数通过 `shared_preferences` 仅保存在本机。

## 构建

```bash
flutter pub get
flutter test                     # 目录测试 + 102 款冒烟测试
flutter build apk --release      # Android
flutter build ios --release --no-codesign   # iOS（需 macOS / Xcode）
```

CI（`.github/workflows/build.yml`）会在 push 时自动构建 APK 与未签名 IPA 并更新 v1.0.0 Release。
