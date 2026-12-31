import 'package:material_ui/material_ui.dart';

/// v2.2：每款游戏独立的界面皮肤（HUD 布局 + 背景渐变 + 底纹 + 按钮/浮层配色）。
///
/// 参考 2025–2026 市面主流同类游戏界面（Block Blast、羊了个羊、开心消消乐、地铁跑酷、
/// 现代俄罗斯方块手游、贪吃蛇大作战、8 Ball Pool、合成大西瓜、Vita Mahjong、扫雷/数独工具类等）
/// 归纳出 13 种 HUD 布局（[HudStyle]）与 14 种背景底纹（[DecoKind]），
/// 为内置 140 款游戏逐一分配互不重复的配色 + 布局组合；重点游戏在 [kCuratedSkins] 里逐款手工调校。
/// 第三方脚本游戏使用统一的紫色兜底皮肤 [fallback]。

/// HUD（顶部得分栏）布局样式。
enum HudStyle {
  /// 左右两个圆角胶囊 + 中间大数字（Block Blast / 合成大西瓜）。
  candyPills,

  /// 深色发光描边面板（现代俄罗斯方块）。
  neonFrame,

  /// 奶油色木边记分牌（羊了个羊 / 消除类）。
  grassBoard,

  /// 右上角带图标的得分胶囊（地铁跑酷 / 贪吃蛇大作战）。
  subwayHud,

  /// 彩色丝带 + 奖牌（开心消消乐）。
  candyRibbon,

  /// 翻牌式 LED 记分牌（台球 / 体育 / 街机）。
  flipBoard,

  /// 纸面细线墨字（数独 / 填格 / 纸张益智）。
  paperLine,

  /// 深色绒面 + 金边牌匾（纸牌 / 麻将）。
  goldFelt,

  /// 四角括号科幻 HUD（太空射击）。
  spaceHud,

  /// 街机厅像素黑条（吃豆人 / 像素街机）。
  cabinet,

  /// 木牌挂牌（休闲 / 田园）。
  woodSign,

  /// 半透明磨砂胶囊（简约现代）。
  glassPill,

  /// 红蓝对阵双面板（双人同屏）。
  splitVs,
}

/// 页面背景底纹（在渐变色上叠一层低透明度装饰图案）。
enum DecoKind {
  none,
  dots,
  grid,
  hills,
  stars,
  bubbles,
  waves,
  confetti,
  wood,
  scanlines,
  paper,
  checkers,
  diagonal,
  clouds,
}

@immutable
class GameSkin {
  final String id;

  /// 皮肤族：syn 合成 / pk 跑酷 / cube 方块 / pz 益智 / xx 休闲 / jj 街机 / xc 消消乐 / qp 棋牌 / vs 对战。
  final String family;

  /// 页面背景渐变（左上 → 右下）。
  final List<Color> bg;

  /// 卡片 / 胶囊 / 浮层的底色与文字色。
  final Color panel;
  final Color onPanel;

  /// 渐变背景上的文字色。
  final Color onBg;

  /// 主强调色（按钮、边框、高亮）与其上的文字色。
  final Color accent;
  final Color onAccent;

  /// 次强调色（双人 / 对比元素）。
  final Color accent2;

  final HudStyle hud;
  final DecoKind deco;

  /// 默认圆角（浮层、胶囊会在此基础上放大 / 取半）。
  final double radius;

  /// 是否为深色背景。
  final bool dark;

  GameSkin({
    required this.id,
    required this.family,
    required this.bg,
    required this.panel,
    required this.accent,
    required this.accent2,
    required this.hud,
    required this.deco,
    this.radius = 16,
    this.dark = false,
    Color? onPanel,
    Color? onBg,
    Color? onAccent,
  })  : onPanel = onPanel ?? inkOn(panel),
        onBg = onBg ?? inkOn(bg.last),
        onAccent = onAccent ?? inkOn(accent);

  /// 皮肤指纹（做“每款游戏界面互不重复”校验用）。
  String get signature =>
      '${bg.map((c) => c.toARGB32()).join(",")}|${panel.toARGB32()}|${accent.toARGB32()}|'
      '${accent2.toARGB32()}|${hud.name}|${deco.name}';

  static final Map<String, int> _index = () {
    final m = <String, int>{};
    for (var i = 0; i < kSkinIds.length; i++) {
      m[kSkinIds[i]] = i;
    }
    return m;
  }();

  static final Map<String, GameSkin> _cache = {};

  /// 按游戏 id 取皮肤：优先手工调校表 [kCuratedSkins]，其次按 [kSkinIds] 顺序自动生成。
  static GameSkin of(String id) {
    final hit = kCuratedSkins[id];
    if (hit != null) return hit;
    return _cache.putIfAbsent(id, () {
      final i = _index[id];
      if (i == null) return fallback(id);
      return _auto(id, kSkinCodes[i], kSkinOrds[i]);
    });
  }

  /// 第三方脚本游戏 / 未知 id 的兜底皮肤。
  static GameSkin fallback(String id) => GameSkin(
        id: id,
        family: 'tp',
        bg: const [Color(0xFF312E81), Color(0xFF1E1B4B)],
        panel: const Color(0xFF27245C),
        accent: const Color(0xFF8B5CF6),
        accent2: const Color(0xFF22D3EE),
        hud: HudStyle.glassPill,
        deco: DecoKind.stars,
        radius: 20,
        dark: true,
        onBg: const Color(0xFFF5F3FF),
      );
}

/// 根据底色亮度自动选深色 / 白色文字。
Color inkOn(Color c) => c.computeLuminance() > 0.42 ? const Color(0xFF1B2030) : const Color(0xFFFFFFFF);

Color _hsl(double h, double s, double l, [double a = 1]) {
  final hh = ((h % 360) + 360) % 360;
  return HSLColor.fromAHSL(a, hh, s.clamp(0.0, 1.0), l.clamp(0.0, 1.0)).toColor();
}

/// 内置游戏里非重点（未手工调校）的皮肤：按皮肤族 + 序号生成，保证同族内颜色互不相同。
GameSkin _auto(String id, String code, int k) {
  switch (code) {
    case 'pk': // 跑酷：晴空 / 日落 / 夜色等户外渐变 + 右上角得分胶囊（地铁跑酷式）
      {
        const hs = [205.0, 26.0, 265.0, 192.0, 224.0, 286.0, 140.0, 212.0, 12.0];
        final h = hs[k % hs.length];
        final bg0 = _hsl(h, 0.72, 0.88);
        final bg1 = _hsl(h + 18, 0.62, 0.73);
        final accent = _hsl(h + 190, 0.74, 0.46);
        return GameSkin(
          id: id,
          family: code,
          bg: [bg0, bg1],
          panel: const Color(0xFFFFFFFF),
          accent: accent,
          accent2: _hsl(h + 40, 0.85, 0.56),
          hud: const [HudStyle.subwayHud, HudStyle.glassPill, HudStyle.candyPills][k % 3],
          deco: const [DecoKind.clouds, DecoKind.hills, DecoKind.dots, DecoKind.confetti, DecoKind.stars][k % 5],
          radius: 22,
          onBg: _hsl(h, 0.55, 0.20),
          onPanel: const Color(0xFF1E293B),
        );
      }
    case 'pz': // 益智：柔和纸感浅色（数独 / 填格 / 纸张工具类）
      {
        final h = (k * 47.0 + 205) % 360;
        final accent = _hsl(h + 165, 0.66, 0.44);
        return GameSkin(
          id: id,
          family: code,
          bg: [_hsl(h, 0.60, 0.955), _hsl(h + 22, 0.50, 0.885)],
          panel: const Color(0xFFFFFFFF),
          accent: accent,
          accent2: _hsl(h + 120, 0.62, 0.52),
          hud: const [HudStyle.paperLine, HudStyle.glassPill, HudStyle.candyPills, HudStyle.woodSign][k % 4],
          deco: const [DecoKind.paper, DecoKind.grid, DecoKind.dots, DecoKind.confetti, DecoKind.checkers][k % 5],
          radius: 14,
          onBg: _hsl(h, 0.48, 0.20),
          onPanel: _hsl(h, 0.45, 0.22),
        );
      }
    case 'xx': // 休闲：糖果粉彩 + 圆润丝带
      {
        final h = (k * 53.0 + 15) % 360;
        final accent = _hsl(h + 172, 0.74, 0.48);
        return GameSkin(
          id: id,
          family: code,
          bg: [_hsl(h, 0.88, 0.91), _hsl(h + 28, 0.72, 0.77)],
          panel: const Color(0xFFFFFFFF),
          accent: accent,
          accent2: _hsl(h + 205, 0.80, 0.55),
          hud: const [HudStyle.candyRibbon, HudStyle.candyPills, HudStyle.glassPill, HudStyle.woodSign][k % 4],
          deco: const [DecoKind.confetti, DecoKind.dots, DecoKind.bubbles, DecoKind.stars, DecoKind.hills][k % 5],
          radius: 24,
          onBg: _hsl(h, 0.55, 0.22),
          onPanel: _hsl(h, 0.55, 0.24),
        );
      }
    case 'jj': // 街机：深色霓虹（现代街机 / 太空射击）
      {
        final h = (k * 61.0 + 185) % 360;
        final accent = _hsl(h + 22, 0.92, 0.60);
        return GameSkin(
          id: id,
          family: code,
          bg: [_hsl(h, 0.48, 0.11), _hsl(h + 42, 0.55, 0.17)],
          panel: _hsl(h, 0.42, 0.17),
          accent: accent,
          accent2: _hsl(h + 182, 0.90, 0.62),
          hud: const [HudStyle.neonFrame, HudStyle.spaceHud, HudStyle.cabinet, HudStyle.flipBoard][k % 4],
          deco: const [DecoKind.grid, DecoKind.scanlines, DecoKind.stars, DecoKind.diagonal][k % 4],
          radius: 12,
          dark: true,
          onBg: const Color(0xFFFFFFFF),
          onPanel: const Color(0xFFF8FAFC),
        );
      }
    case 'xc': // 消消乐：明亮糖果色 + 丝带 HUD
      {
        final h = (k * 67.0 + 110) % 360;
        final accent = _hsl(h + 180, 0.80, 0.52);
        return GameSkin(
          id: id,
          family: code,
          bg: [_hsl(h, 0.88, 0.91), _hsl(h + 30, 0.72, 0.78)],
          panel: _hsl(h, 0.85, 0.97),
          accent: accent,
          accent2: _hsl(h + 45, 0.85, 0.55),
          hud: const [HudStyle.candyRibbon, HudStyle.candyPills, HudStyle.grassBoard, HudStyle.glassPill][k % 4],
          deco: const [DecoKind.confetti, DecoKind.bubbles, DecoKind.dots, DecoKind.stars][k % 4],
          radius: 22,
          onBg: _hsl(h, 0.60, 0.22),
          onPanel: _hsl(h, 0.60, 0.24),
        );
      }
    case 'qp': // 棋牌（单人）：绒面绿台 + 木色棋盘交替
      {
        if (k.isEven) {
          final h = 140.0 + (k ~/ 2) * 9.0;
          final gold = const Color(0xFFE6C15C);
          return GameSkin(
            id: id,
            family: code,
            bg: [_hsl(h, 0.52, 0.17), _hsl(h + 6, 0.50, 0.10)],
            panel: _hsl(h, 0.45, 0.21),
            accent: gold,
            accent2: _hsl(h + 40, 0.50, 0.45),
            hud: (k ~/ 2).isEven ? HudStyle.goldFelt : HudStyle.flipBoard,
            deco: (k ~/ 2).isEven ? DecoKind.checkers : DecoKind.waves,
            radius: 14,
            dark: true,
            onBg: const Color(0xFFF7EBCB),
            onPanel: const Color(0xFFF7EBCB),
            onAccent: const Color(0xFF3A2A05),
          );
        } else {
          final h = 27.0 + (k ~/ 2) * 6.0;
          final gold = const Color(0xFFFFD27A);
          return GameSkin(
            id: id,
            family: code,
            bg: [_hsl(h, 0.52, 0.36), _hsl(h - 4, 0.58, 0.23)],
            panel: _hsl(h, 0.50, 0.44),
            accent: gold,
            accent2: const Color(0xFF7BC67E),
            hud: (k ~/ 2).isEven ? HudStyle.woodSign : HudStyle.goldFelt,
            deco: (k ~/ 2).isEven ? DecoKind.wood : DecoKind.checkers,
            radius: 14,
            dark: true,
            onBg: const Color(0xFFFFF4DE),
            onPanel: const Color(0xFFFFF4DE),
            onAccent: const Color(0xFF3E2606),
          );
        }
      }
    case 'vs': // 双人同屏：左红右蓝对阵渐变
      {
        final t = (k % 6) * 0.02;
        final hl = 345.0 + (k * 17) % 40;
        final hr = 215.0 + (k * 11) % 40;
        return GameSkin(
          id: id,
          family: code,
          bg: [_hsl(hl, 0.62, 0.34 + t), _hsl(hr, 0.66, 0.36 + t)],
          panel: const Color(0xFF151C33),
          accent: const Color(0xFFFF6B6B),
          accent2: const Color(0xFF5B9CFF),
          hud: const [HudStyle.splitVs, HudStyle.flipBoard][k % 2],
          deco: const [DecoKind.diagonal, DecoKind.stars, DecoKind.grid][k % 3],
          radius: 14,
          dark: true,
          onBg: const Color(0xFFFFFFFF),
          onPanel: const Color(0xFFFFFFFF),
        );
      }
    default:
      return GameSkin.fallback(id);
  }
}

// ---------------------------------------------------------------------------
// 手工调校的重点游戏皮肤（界面参考见各条注释）
// ---------------------------------------------------------------------------

final Map<String, GameSkin> kCuratedSkins = {
  // ===== 合成大西瓜：奶油黄底 + 水果圆点（原版合成大西瓜）=====
  'suika_fruit': GameSkin(
    id: 'suika_fruit',
    family: 'syn',
    bg: [Color(0xFFFFF7DD), Color(0xFFFBE3AC)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFFF59E0B),
    accent2: Color(0xFFEA580C),
    hud: HudStyle.candyPills,
    deco: DecoKind.dots,
    radius: 24,
    onBg: Color(0xFF6B4A12),
    onPanel: Color(0xFF6B4A12),
  ),
  // 合成饮料：青柠气泡
  'suika_drink': GameSkin(
    id: 'suika_drink',
    family: 'syn',
    bg: [Color(0xFFE9FBEA), Color(0xFFB9ECC6)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF2FA85A),
    accent2: Color(0xFFF472B6),
    hud: HudStyle.candyPills,
    deco: DecoKind.bubbles,
    radius: 24,
    onBg: Color(0xFF174A2A),
    onPanel: Color(0xFF174A2A),
  ),
  // 合成大西瓜·极速：蜜桃橙
  'suika_fast': GameSkin(
    id: 'suika_fast',
    family: 'syn',
    bg: [Color(0xFFFFEBD9), Color(0xFFFFC59A)],
    panel: Color(0xFFFFFDF8),
    accent: Color(0xFFF2602B),
    accent2: Color(0xFFFBBF24),
    hud: HudStyle.candyPills,
    deco: DecoKind.dots,
    radius: 24,
    onBg: Color(0xFF7A2E0B),
    onPanel: Color(0xFF7A2E0B),
  ),

  // ===== 跑酷：地铁跑酷式彩色 HUD（左上暂停 / 右上得分胶囊）=====
  'trex': GameSkin(
    id: 'trex',
    family: 'pk',
    bg: [Color(0xFFE8F1F8), Color(0xFFCBD9E5)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF4B5563),
    accent2: Color(0xFF9CA3AF),
    hud: HudStyle.subwayHud,
    deco: DecoKind.grid,
    radius: 12,
    onBg: Color(0xFF263238),
    onPanel: Color(0xFF263238),
  ),
  'trex_fast': GameSkin(
    id: 'trex_fast',
    family: 'pk',
    bg: [Color(0xFFFFC26B), Color(0xFFFF7A59)],
    panel: Color(0xFFFFF7E8),
    accent: Color(0xFF9A3412),
    accent2: Color(0xFFFDE047),
    hud: HudStyle.subwayHud,
    deco: DecoKind.stars,
    radius: 12,
    onBg: Color(0xFF4A1D06),
    onPanel: Color(0xFF4A1D06),
  ),
  'runner_ninja': GameSkin(
    id: 'runner_ninja',
    family: 'pk',
    bg: [Color(0xFF0F172A), Color(0xFF1E293B)],
    panel: Color(0xFF172033),
    accent: Color(0xFFF43F5E),
    accent2: Color(0xFF38BDF8),
    hud: HudStyle.neonFrame,
    deco: DecoKind.stars,
    radius: 12,
    dark: true,
    onBg: Color(0xFFF8FAFC),
    onPanel: Color(0xFFF8FAFC),
  ),
  'flappy': GameSkin(
    id: 'flappy',
    family: 'pk',
    bg: [Color(0xFF8ED1FC), Color(0xFFE3F5FF)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFFF2A900),
    accent2: Color(0xFF4CAF50),
    hud: HudStyle.subwayHud,
    deco: DecoKind.clouds,
    radius: 14,
    onBg: Color(0xFF123B57),
    onPanel: Color(0xFF123B57),
  ),
  'flappy_rocket': GameSkin(
    id: 'flappy_rocket',
    family: 'pk',
    bg: [Color(0xFF0B1026), Color(0xFF1D2450)],
    panel: Color(0xFF141B3C),
    accent: Color(0xFFFF8A3D),
    accent2: Color(0xFF38BDF8),
    hud: HudStyle.spaceHud,
    deco: DecoKind.stars,
    radius: 12,
    dark: true,
    onBg: Color(0xFFF1F5F9),
    onPanel: Color(0xFFF1F5F9),
  ),
  'doodle': GameSkin(
    id: 'doodle',
    family: 'pk',
    bg: [Color(0xFFF0EAFF), Color(0xFFD9C9FF)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF7C4DFF),
    accent2: Color(0xFF2DD4BF),
    hud: HudStyle.glassPill,
    deco: DecoKind.dots,
    radius: 24,
    onBg: Color(0xFF2D1B69),
    onPanel: Color(0xFF2D1B69),
  ),
  'lane_roller': GameSkin(
    id: 'lane_roller',
    family: 'pk',
    bg: [Color(0xFFC9F2CF), Color(0xFF8FDCA8)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF16934A),
    accent2: Color(0xFFF59E0B),
    hud: HudStyle.subwayHud,
    deco: DecoKind.hills,
    radius: 16,
    onBg: Color(0xFF10401F),
    onPanel: Color(0xFF10401F),
  ),

  // ===== 俄罗斯方块：深蓝霓虹描边（现代俄罗斯方块手游）=====
  'tetris': GameSkin(
    id: 'tetris',
    family: 'cube',
    bg: [Color(0xFF0B1220), Color(0xFF141C2E)],
    panel: Color(0xFF101A2C),
    accent: Color(0xFF22D3EE),
    accent2: Color(0xFFA855F7),
    hud: HudStyle.neonFrame,
    deco: DecoKind.grid,
    radius: 12,
    dark: true,
    onBg: Color(0xFFF8FAFC),
    onPanel: Color(0xFFE2E8F0),
  ),
  'tetris_fast': GameSkin(
    id: 'tetris_fast',
    family: 'cube',
    bg: [Color(0xFF1A0B2E), Color(0xFF34114F)],
    panel: Color(0xFF261040),
    accent: Color(0xFFE879F9),
    accent2: Color(0xFF22D3EE),
    hud: HudStyle.neonFrame,
    deco: DecoKind.diagonal,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFDF4FF),
    onPanel: Color(0xFFFDF4FF),
  ),
  'tetris_bomb': GameSkin(
    id: 'tetris_bomb',
    family: 'cube',
    bg: [Color(0xFF1C1917), Color(0xFF2B211B)],
    panel: Color(0xFF17120F),
    accent: Color(0xFFF97316),
    accent2: Color(0xFFEF4444),
    hud: HudStyle.cabinet,
    deco: DecoKind.scanlines,
    radius: 10,
    dark: true,
    onBg: Color(0xFFFDE68A),
    onPanel: Color(0xFFFDE68A),
  ),
  // ===== 2048：经典米白棋盘（原版 2048）=====
  'g2048': GameSkin(
    id: 'g2048',
    family: 'cube',
    bg: [Color(0xFFFAF8EF), Color(0xFFEDDFC4)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF8F7A66),
    accent2: Color(0xFFEDC22E),
    hud: HudStyle.glassPill,
    deco: DecoKind.none,
    radius: 12,
    onBg: Color(0xFF776E65),
    onPanel: Color(0xFF776E65),
  ),
  'g2048_big': GameSkin(
    id: 'g2048_big',
    family: 'cube',
    bg: [Color(0xFFEAF6F5), Color(0xFFCBE8E6)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF0F766E),
    accent2: Color(0xFFF59E0B),
    hud: HudStyle.paperLine,
    deco: DecoKind.grid,
    radius: 10,
    onBg: Color(0xFF134E4A),
    onPanel: Color(0xFF134E4A),
  ),
  'g2048_huge': GameSkin(
    id: 'g2048_huge',
    family: 'cube',
    bg: [Color(0xFF1F2430), Color(0xFF2D3548)],
    panel: Color(0xFF1A1F2B),
    accent: Color(0xFFFBBF24),
    accent2: Color(0xFF38BDF8),
    hud: HudStyle.cabinet,
    deco: DecoKind.grid,
    radius: 10,
    dark: true,
    onBg: Color(0xFFFDE68A),
    onPanel: Color(0xFFFDE68A),
  ),

  // ===== 消消乐：开心消消乐式绿色田园 + 彩色丝带 HUD =====
  'match3_fruit': GameSkin(
    id: 'match3_fruit',
    family: 'xc',
    bg: [Color(0xFFC6EC7A), Color(0xFF86CC5C)],
    panel: Color(0xFFFFF6D8),
    accent: Color(0xFFF59E0B),
    accent2: Color(0xFFEF4444),
    hud: HudStyle.candyRibbon,
    deco: DecoKind.hills,
    radius: 22,
    onBg: Color(0xFF2F4A16),
    onPanel: Color(0xFF4A3210),
  ),
  'match3_gem': GameSkin(
    id: 'match3_gem',
    family: 'xc',
    bg: [Color(0xFFEDE0FF), Color(0xFFC4B2FF)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF7C3AED),
    accent2: Color(0xFF22D3EE),
    hud: HudStyle.candyRibbon,
    deco: DecoKind.stars,
    radius: 22,
    onBg: Color(0xFF35176B),
    onPanel: Color(0xFF35176B),
  ),
  'match3_animal': GameSkin(
    id: 'match3_animal',
    family: 'xc',
    bg: [Color(0xFFFFE7BC), Color(0xFFFFC178)],
    panel: Color(0xFFFFFBF0),
    accent: Color(0xFFEA580C),
    accent2: Color(0xFF16A34A),
    hud: HudStyle.candyRibbon,
    deco: DecoKind.confetti,
    radius: 22,
    onBg: Color(0xFF6B330C),
    onPanel: Color(0xFF6B330C),
  ),
  // ===== 三消堆叠：羊了个羊式草地 + 木牌 + 奶油牌块 + 蓝色圆角按钮 =====
  'triple_tile': GameSkin(
    id: 'triple_tile',
    family: 'xc',
    bg: [Color(0xFFB9E574), Color(0xFF8DCE55)],
    panel: Color(0xFFFFF9E3),
    accent: Color(0xFF4A90D9),
    accent2: Color(0xFFC98A3C),
    hud: HudStyle.grassBoard,
    deco: DecoKind.hills,
    radius: 10,
    onBg: Color(0xFF33511A),
    onPanel: Color(0xFF4A3A1A),
  ),
  // ===== 方块爆破：Block Blast 皇家蓝 + 深蓝网格 + 皇冠最高分 =====
  'block_blast': GameSkin(
    id: 'block_blast',
    family: 'xc',
    bg: [Color(0xFF4C70E3), Color(0xFF3350C8)],
    panel: Color(0xFF22357F),
    accent: Color(0xFFFFC83D),
    accent2: Color(0xFF7CD4FD),
    hud: HudStyle.candyPills,
    deco: DecoKind.grid,
    radius: 10,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
  // 泡泡龙：泡泡浅蓝
  'bubble': GameSkin(
    id: 'bubble',
    family: 'xc',
    bg: [Color(0xFFE3F4FF), Color(0xFFB7DFFB)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF0EA5E9),
    accent2: Color(0xFFF472B6),
    hud: HudStyle.candyPills,
    deco: DecoKind.bubbles,
    radius: 22,
    onBg: Color(0xFF0C3B5A),
    onPanel: Color(0xFF0C3B5A),
  ),

  // ===== 贪吃蛇：贪吃蛇大作战式白底网格 + 右上角得分胶囊 =====
  'snake': GameSkin(
    id: 'snake',
    family: 'jj',
    bg: [Color(0xFFF3F6FA), Color(0xFFE1E9F2)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF22C55E),
    accent2: Color(0xFF3B82F6),
    hud: HudStyle.subwayHud,
    deco: DecoKind.grid,
    radius: 16,
    onBg: Color(0xFF1E293B),
    onPanel: Color(0xFF1E293B),
  ),
  'snake_wrap': GameSkin(
    id: 'snake_wrap',
    family: 'jj',
    bg: [Color(0xFFD3FAF4), Color(0xFF93EFE4)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF0D9488),
    accent2: Color(0xFFF59E0B),
    hud: HudStyle.subwayHud,
    deco: DecoKind.grid,
    radius: 16,
    onBg: Color(0xFF0B3B37),
    onPanel: Color(0xFF0B3B37),
  ),
  'snake_fast': GameSkin(
    id: 'snake_fast',
    family: 'jj',
    bg: [Color(0xFF052E16), Color(0xFF065F46)],
    panel: Color(0xFF06301C),
    accent: Color(0xFF4ADE80),
    accent2: Color(0xFFFACC15),
    hud: HudStyle.neonFrame,
    deco: DecoKind.grid,
    radius: 12,
    dark: true,
    onBg: Color(0xFFECFDF5),
    onPanel: Color(0xFFECFDF5),
  ),

  // ===== 街机 =====
  'pacman': GameSkin(
    id: 'pacman',
    family: 'jj',
    bg: [Color(0xFF000000), Color(0xFF141B2D)],
    panel: Color(0xFF0B1020),
    accent: Color(0xFFFFD700),
    accent2: Color(0xFF22D3EE),
    hud: HudStyle.cabinet,
    deco: DecoKind.dots,
    radius: 8,
    dark: true,
    onBg: Color(0xFFFFE066),
    onPanel: Color(0xFFFFE066),
  ),

  // ===== 休闲 =====
  'whack': GameSkin(
    id: 'whack',
    family: 'xx',
    bg: [Color(0xFFD3F28E), Color(0xFF8FD860)],
    panel: Color(0xFFFFF8E1),
    accent: Color(0xFFA16207),
    accent2: Color(0xFF4D7C0F),
    hud: HudStyle.grassBoard,
    deco: DecoKind.hills,
    radius: 16,
    onBg: Color(0xFF2F4A16),
    onPanel: Color(0xFF4A3210),
  ),
  'fruit_slice': GameSkin(
    id: 'fruit_slice',
    family: 'xx',
    bg: [Color(0xFF4A1010), Color(0xFF1E0707)],
    panel: Color(0xFF2A0F0F),
    accent: Color(0xFFFF7043),
    accent2: Color(0xFF84CC16),
    hud: HudStyle.flipBoard,
    deco: DecoKind.bubbles,
    radius: 14,
    dark: true,
    onBg: Color(0xFFFFF1E6),
    onPanel: Color(0xFFFFF1E6),
  ),
  'jump_jump': GameSkin(
    id: 'jump_jump',
    family: 'xx',
    bg: [Color(0xFFFFFFFF), Color(0xFFEDEFF3)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF374151),
    accent2: Color(0xFF9CA3AF),
    hud: HudStyle.glassPill,
    deco: DecoKind.none,
    radius: 24,
    onBg: Color(0xFF1F2937),
    onPanel: Color(0xFF1F2937),
  ),
  'pool': GameSkin(
    id: 'pool',
    family: 'xx',
    bg: [Color(0xFF122544), Color(0xFF0A1830)],
    panel: Color(0xFF17335A),
    accent: Color(0xFF19B36B),
    accent2: Color(0xFFEAB308),
    hud: HudStyle.flipBoard,
    deco: DecoKind.waves,
    radius: 14,
    dark: true,
    onBg: Color(0xFFE6F1FF),
    onPanel: Color(0xFFE6F1FF),
  ),

  // ===== 棋牌：Vita Mahjong / 纸牌 =====
  'mahjong': GameSkin(
    id: 'mahjong',
    family: 'xc',
    bg: [Color(0xFF15402D), Color(0xFF0A2418)],
    panel: Color(0xFF1A4A34),
    accent: Color(0xFFE9C46A),
    accent2: Color(0xFF7BC67E),
    hud: HudStyle.goldFelt,
    deco: DecoKind.checkers,
    radius: 14,
    dark: true,
    onBg: Color(0xFFF7EBCB),
    onPanel: Color(0xFFF7EBCB),
    onAccent: Color(0xFF3A2A05),
  ),
  'klondike': GameSkin(
    id: 'klondike',
    family: 'qp',
    bg: [Color(0xFF1D6042), Color(0xFF113B28)],
    panel: Color(0xFF1A4A34),
    accent: Color(0xFFF5D06B),
    accent2: Color(0xFFEF4444),
    hud: HudStyle.goldFelt,
    deco: DecoKind.checkers,
    radius: 14,
    dark: true,
    onBg: Color(0xFFF7EBCB),
    onPanel: Color(0xFFF7EBCB),
    onAccent: Color(0xFF3A2A05),
  ),
  'spider': GameSkin(
    id: 'spider',
    family: 'qp',
    bg: [Color(0xFF12433E), Color(0xFF0A2826)],
    panel: Color(0xFF154C46),
    accent: Color(0xFFD8B45A),
    accent2: Color(0xFF94A3B8),
    hud: HudStyle.goldFelt,
    deco: DecoKind.checkers,
    radius: 14,
    dark: true,
    onBg: Color(0xFFF2E8C9),
    onPanel: Color(0xFFF2E8C9),
    onAccent: Color(0xFF382B07),
  ),
  'gomoku': GameSkin(
    id: 'gomoku',
    family: 'qp',
    bg: [Color(0xFFF0D194), Color(0xFFD9A65A)],
    panel: Color(0xFFFFF3D6),
    accent: Color(0xFF7C4A1E),
    accent2: Color(0xFFB45309),
    hud: HudStyle.woodSign,
    deco: DecoKind.wood,
    radius: 12,
    onBg: Color(0xFF4A2E12),
    onPanel: Color(0xFF4A2E12),
  ),
  'gomoku_pro': GameSkin(
    id: 'gomoku_pro',
    family: 'qp',
    bg: [Color(0xFFD9B37A), Color(0xFFB07C42)],
    panel: Color(0xFFFBE9C8),
    accent: Color(0xFF5B3410),
    accent2: Color(0xFFDC2626),
    hud: HudStyle.woodSign,
    deco: DecoKind.wood,
    radius: 12,
    onBg: Color(0xFF3B2209),
    onPanel: Color(0xFF3B2209),
  ),

  // ===== 益智：数独 / 扫雷 =====
  'sudoku_easy': GameSkin(
    id: 'sudoku_easy',
    family: 'pz',
    bg: [Color(0xFFFDFDF7), Color(0xFFF1EFE3)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF2563EB),
    accent2: Color(0xFF60A5FA),
    hud: HudStyle.paperLine,
    deco: DecoKind.paper,
    radius: 8,
    onBg: Color(0xFF1E293B),
    onPanel: Color(0xFF1E293B),
  ),
  'sudoku_mid': GameSkin(
    id: 'sudoku_mid',
    family: 'pz',
    bg: [Color(0xFFFBF8FF), Color(0xFFECE4F8)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFF7C3AED),
    accent2: Color(0xFFA78BFA),
    hud: HudStyle.paperLine,
    deco: DecoKind.grid,
    radius: 8,
    onBg: Color(0xFF2E1065),
    onPanel: Color(0xFF2E1065),
  ),
  'sudoku_hard': GameSkin(
    id: 'sudoku_hard',
    family: 'pz',
    bg: [Color(0xFFFFF8F6), Color(0xFFF7E4E0)],
    panel: Color(0xFFFFFFFF),
    accent: Color(0xFFB91C1C),
    accent2: Color(0xFFF59E0B),
    hud: HudStyle.paperLine,
    deco: DecoKind.grid,
    radius: 8,
    onBg: Color(0xFF450A0A),
    onPanel: Color(0xFF450A0A),
  ),
  'mine_beginner': GameSkin(
    id: 'mine_beginner',
    family: 'pz',
    bg: [Color(0xFFEAF0F8), Color(0xFFD2DDEB)],
    panel: Color(0xFFF8FAFC),
    accent: Color(0xFF2563EB),
    accent2: Color(0xFFEF4444),
    hud: HudStyle.glassPill,
    deco: DecoKind.grid,
    radius: 10,
    onBg: Color(0xFF1E293B),
    onPanel: Color(0xFF1E293B),
  ),
  'mine_inter': GameSkin(
    id: 'mine_inter',
    family: 'pz',
    bg: [Color(0xFFE7F4EC), Color(0xFFCBE6D3)],
    panel: Color(0xFFF8FCF9),
    accent: Color(0xFF15803D),
    accent2: Color(0xFFEA580C),
    hud: HudStyle.glassPill,
    deco: DecoKind.grid,
    radius: 10,
    onBg: Color(0xFF14332A),
    onPanel: Color(0xFF14332A),
  ),
  'mine_expert': GameSkin(
    id: 'mine_expert',
    family: 'pz',
    bg: [Color(0xFFF3E7E7), Color(0xFFE2CBCB)],
    panel: Color(0xFFFDF6F6),
    accent: Color(0xFFB91C1C),
    accent2: Color(0xFF334155),
    hud: HudStyle.glassPill,
    deco: DecoKind.grid,
    radius: 10,
    onBg: Color(0xFF3B0A0A),
    onPanel: Color(0xFF3B0A0A),
  ),

  // ===== 双人同屏 =====
  'p2_pong': GameSkin(
    id: 'p2_pong',
    family: 'vs',
    bg: [Color(0xFF5B1723), Color(0xFF152B66)],
    panel: Color(0xFF101A33),
    accent: Color(0xFFFF6B6B),
    accent2: Color(0xFF5B9CFF),
    hud: HudStyle.splitVs,
    deco: DecoKind.diagonal,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
  'p2_hockey': GameSkin(
    id: 'p2_hockey',
    family: 'vs',
    bg: [Color(0xFF6B1520), Color(0xFF0F2F5C)],
    panel: Color(0xFF0F1E38),
    accent: Color(0xFFFF7A7A),
    accent2: Color(0xFF60A5FA),
    hud: HudStyle.splitVs,
    deco: DecoKind.grid,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
  'p2_sumo': GameSkin(
    id: 'p2_sumo',
    family: 'vs',
    bg: [Color(0xFF7A1F2B), Color(0xFF1E2F6B)],
    panel: Color(0xFF161E3A),
    accent: Color(0xFFFF8A5B),
    accent2: Color(0xFF7FB2FF),
    hud: HudStyle.flipBoard,
    deco: DecoKind.confetti,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
  'p2_racer': GameSkin(
    id: 'p2_racer',
    family: 'vs',
    bg: [Color(0xFF5E1622), Color(0xFF122E66)],
    panel: Color(0xFF111A33),
    accent: Color(0xFFFF5A5F),
    accent2: Color(0xFF4C8DFF),
    hud: HudStyle.splitVs,
    deco: DecoKind.diagonal,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
  'p2_basketball': GameSkin(
    id: 'p2_basketball',
    family: 'vs',
    bg: [Color(0xFF6E1B1B), Color(0xFF14306B)],
    panel: Color(0xFF121C36),
    accent: Color(0xFFFF8C42),
    accent2: Color(0xFF60A5FA),
    hud: HudStyle.flipBoard,
    deco: DecoKind.stars,
    radius: 12,
    dark: true,
    onBg: Color(0xFFFFFFFF),
    onPanel: Color(0xFFFFFFFF),
  ),
};

const List<String> kSkinIds = [
  'suika_fruit',
  'suika_drink',
  'suika_fast',
  'trex',
  'trex_fast',
  'runner_ninja',
  'flappy',
  'flappy_rocket',
  'doodle',
  'lane_roller',
  'tetris',
  'tetris_fast',
  'tetris_bomb',
  'g2048',
  'g2048_big',
  'g2048_huge',
  'mine_beginner',
  'mine_inter',
  'mine_expert',
  'slide3',
  'slide4',
  'slide5',
  'lightsout',
  'lightsout_big',
  'snake',
  'snake_wrap',
  'snake_fast',
  'match3_fruit',
  'match3_gem',
  'match3_animal',
  'memory_animal',
  'memory_fruit',
  'memory_emoji',
  'block_blast',
  'bubble',
  'bubble_fast',
  'lianliankan',
  'water_sort',
  'tictactoe',
  'tictactoe_master',
  'gomoku',
  'gomoku_pro',
  'othello',
  'connect4',
  'checkers',
  'klondike',
  'spider',
  'breakout',
  'breakout_metal',
  'breakout_move',
  'asteroids',
  'invaders',
  'plane',
  'pong',
  'pinball',
  'tanks',
  'pacman',
  'whack',
  'whack_fast',
  'fruit_slice',
  'stack',
  'piano_tiles',
  'balloon',
  'basketball',
  'golf',
  'knife',
  'dodger',
  'collector',
  'archery',
  'angry',
  'balance',
  'jump_jump',
  'sudoku_easy',
  'sudoku_mid',
  'sudoku_hard',
  'sokoban',
  'sokoban_master',
  'klotski',
  'hanoi',
  'make24',
  'guess_number',
  'simon',
  'maze',
  'pipe',
  'nonogram',
  'nim',
  'color_match',
  'number_order',
  'math_quiz',
  'reaction',
  'stick_hero',
  'hill_climb',
  'cut_rope',
  'bomber',
  'frogger',
  'gold_miner',
  'missile_cmd',
  'lander',
  'copter',
  'ski',
  'triple_tile',
  'laser',
  'bottle_flip',
  'color_switch',
  'helix_jump',
  'penalty',
  'pool',
  'tower_defense',
  'peg_solitaire',
  'battleship',
  'hangman',
  'mahjong',
  'number_match',
  'flood_fill',
  'ice_slide',
  'claw_machine',
  'p2_pong',
  'p2_hockey',
  'p2_snake',
  'p2_tank',
  'p2_tetris',
  'p2_reaction',
  'p2_tug',
  'p2_dodge',
  'p2_flappy',
  'p2_gomoku',
  'p2_tictactoe',
  'p2_othello',
  'p2_connect4',
  'p2_memory',
  'p2_sumo',
  'p2_breakout',
  'p2_collect',
  'p2_dots',
  'p2_basketball',
  'p2_whack',
  'p2_bomber',
  'p2_racer',
  'p2_bubbles',
  'p2_math_race',
];

const List<String> kSkinCodes = [
  'syn',
  'syn',
  'syn',
  'pk',
  'pk',
  'pk',
  'pk',
  'pk',
  'pk',
  'pk',
  'cube',
  'cube',
  'cube',
  'cube',
  'cube',
  'cube',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'jj',
  'jj',
  'jj',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'xc',
  'qp',
  'qp',
  'qp',
  'qp',
  'qp',
  'qp',
  'qp',
  'qp',
  'qp',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'jj',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'xx',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'pz',
  'xx',
  'jj',
  'pz',
  'jj',
  'jj',
  'xx',
  'jj',
  'jj',
  'pk',
  'pk',
  'xc',
  'pz',
  'xx',
  'jj',
  'jj',
  'xx',
  'xx',
  'jj',
  'pz',
  'qp',
  'pz',
  'xc',
  'xc',
  'pz',
  'pz',
  'xx',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
  'vs',
];

const List<int> kSkinOrds = [0, 1, 2, 0, 1, 2, 3, 4, 5, 6, 0, 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 6, 7, 0, 1, 2, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 0, 1, 2, 3, 4, 5, 6, 7, 8, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 15, 13, 26, 14, 15, 16, 16, 17, 7, 8, 11, 27, 17, 18, 19, 18, 19, 20, 28, 9, 29, 12, 13, 30, 31, 20, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23];
