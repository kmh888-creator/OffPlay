# OffPlay v1.1.0

OffPlay 是一款**纯离线**小游戏合集 App（Android + iOS 双端，Flutter 一套代码），内置 **102 款单人小游戏 + 14 款双人同屏小游戏**，无网络依赖、无广告。

- 包名：`com.kmh.offplay`，版本 1.1.0 (2)，minSdk 24 / iOS 15.0+
- 安装包见 [Releases](https://github.com/kmh888-creator/OffPlay/releases)
  - `OffPlay-1.1.0-android.apk`：Android release APK
  - `OffPlay-1.1.0-unsigned.ipa`：iOS 未签名 IPA（TrollStore / AltStore / Sideloadly 自签安装）

## v1.1.0 更新

1. **设置**（首页右上角 ⚙️）
   - **个性化**：Android 提供 默认 / Material 3 / MIUI X 三种风格自由切换，Material 3 下支持预设色 + 自定颜色（色相滑条）；iOS 提供 默认 / iOS 18 系统 App 风格 两种。
   - **反馈**：一键打开邮件，自动填写收件人 `kinglll1311@gmail.com`。
   - **关于**：应用信息、对应端的 GitHub 仓库与分发页链接。
   - **模式切换**：单人模式 / 双人模式，选完立即生效，可随时在设置中更换。
2. **双人模式**：只展示适合两人同一台设备上游玩的纯单机游戏（14 款，见下）。

## 游戏内容

### 单人模式（102 款）

| 分类 | 数量 | 代表游戏 |
|---|---|---|
| 合成 | 13 | 合成大西瓜、合成饮料、合成动物、合成甜品、合成星球、合成宝石… |
| 跑酷 | 7 | 小恐龙快跑（Chromium T-Rex）、小恐龙·极速版、像素忍者跑酷、像素小鸟、火箭穿洞、像素跳跳、翻滚小球 |
| 方块 | 7 | 俄罗斯方块×4、方块爆破、2048×3 |
| 益智 | 26 | 扫雷、数独、推箱子、华容道、汉诺塔、算24点、迷宫、接水管、数织… |
| 街机 | 14 | 打砖块、太空侵略者、飞机大战、吃豆人、坦克大战、弹珠台、陨石躲避… |
| 消消乐 | 11 | 消消乐、翻牌记忆、连连看、泡泡龙、倒水排序… |
| 棋牌 | 9 | 五子棋、黑白棋、井字棋、四子棋、纸牌接龙、蜘蛛纸牌、跳棋 |
| 休闲 | 15 | 打地鼠、切水果、跳一跳、投篮、高尔夫、别踩白块、心算挑战… |

### 双人模式 · 同屏对战（14 款）

- 对战（9）：双人乒乓球、双人冰球、双人贪吃蛇、双人坦克大战、双人俄罗斯方块、双人反应对决、双人拔河、双人躲避球、双人像素小鸟
- 棋牌（5）：双人五子棋、双人井字棋、双人黑白棋、双人四子棋、双人记忆翻牌

完整清单见随 Release 提供的 `OffPlay-1.1.0-游戏清单.md`。

## 项目结构

```
lib/
  main.dart                   # 入口 + 四种风格的首页
  theme.dart                  # 风格定义、ThemeData、M3 主题色（ValueNotifier 持久化）
  settings.dart               # 设置 / 个性化 / 模式切换 / 关于
  catalog.dart                # 102 款单人 + 14 款双人注册表与分类
  engine/base.dart            # 统一游戏骨架（计分/暂停/重开/结算/主题适配）+ Canvas 绘图工具
  games/*.dart                # 玩法实现（suika/tetris/runner/puzzle/snake/match/board/cards/arcade/think/extra）
  games/twoplayer_arcade.dart # 双人街机：乒乓球、冰球、贪吃蛇、坦克、俄罗斯方块、反应、拔河、躲避球、像素小鸟
  games/twoplayer_board.dart  # 双人棋牌：五子棋、井字棋、黑白棋、四子棋、记忆翻牌
test/
  catalog_test.dart           # 目录完整性：102 单人 / 14 双人、id 唯一
  smoke_test.dart             # 116 款游戏逐款冒烟 + 4 种风格首页/设置页渲染
```

依赖仅 `shared_preferences`（本地最高分）与 `url_launcher`（反馈邮件、GitHub 链接），无任何网络请求。

## 构建

```bash
flutter pub get
flutter test                                  # 目录测试 + 冒烟测试
flutter build apk --release                   # Android
flutter build ios --release --no-codesign     # iOS（需 macOS / Xcode）
```

CI（`.github/workflows/build.yml`）会在 push 时自动构建 APK 与未签名 IPA 并发布对应版本的 GitHub Release。
