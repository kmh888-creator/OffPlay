import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// v1.4.0 新增单人游戏 · 第一组（8 款）
// 全部为纯离线、自实现的 Canvas 小游戏。
// ============================================================

/// 统一的画布舞台：按逻辑坐标 W×H 等比缩放，并把触摸坐标换算回逻辑坐标。
Widget _stage(
  double w,
  double h,
  void Function(Canvas) paint, {
  void Function(int id, Offset p)? onDown,
  void Function(int id, Offset p)? onMove,
  void Function(int id, Offset p)? onUp,
}) {
  return LayoutBuilder(builder: (c, box) {
    final s = math.min(box.maxWidth / w, box.maxHeight / h);
    final cp = CustomPaint(
      size: Size(w * s, h * s),
      painter: Painter2((cv, sz) {
        cv.save();
        cv.scale(s);
        paint(cv);
        cv.restore();
      }),
    );
    return SizedBox(
      width: w * s,
      height: h * s,
      child: onDown == null
          ? cp
          : MultiTouch(
              onDown: (id, p) => onDown(id, p / s),
              onMove: onMove == null ? null : (id, p) => onMove(id, p / s),
              onUp: onUp == null ? null : (id, p) => onUp(id, p / s),
              child: cp,
            ),
    );
  });
}

// ============================================================
// 1. 棍子英雄
// ============================================================
class StickHeroGame extends ArcadeGame {
  const StickHeroGame({super.key});
  @override
  ArcadeState<StickHeroGame> createState() => _StickHeroState();
}

class _StickHeroState extends ArcadeState<StickHeroGame> {
  static const double W = 360, H = 560, GY = 424, PH = 120;
  final math.Random rnd = math.Random();
  final List<List<double>> plats = [];
  double camX = 0, stickLen = 0, stickAng = 0, heroX = 80, walkStart = 80, fallY = 0;
  int phase = 0; // 0 待机 1 伸长 2 倒下 3 行走 4 掉落
  int t = 0;

  @override
  String get id => 'stick_hero';
  @override
  String get title => '棍子英雄';
  @override
  String get hint => '按住屏幕把棍子伸长，松开让它倒下；长度刚好够到下一块平台就能走过去';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    plats
      ..clear()
      ..add([0, 84])
      ..add([176, 74]);
    camX = 0;
    stickLen = 0;
    stickAng = 0;
    heroX = 84;
    walkStart = 84;
    fallY = 0;
    phase = 0;
    t = 0;
  }

  @override
  void step() {
    if (phase == 1) {
      stickLen = math.min(330, stickLen + 2.6);
    } else if (phase == 2) {
      stickAng += 0.14;
      if (stickAng >= math.pi / 2) {
        stickAng = math.pi / 2;
        phase = 3;
        walkStart = heroX;
      }
    } else if (phase == 3) {
      heroX += 2.6;
      if (heroX >= walkStart + stickLen) {
        final p0 = plats[0], p1 = plats[1];
        final gap = p1[0] - (p0[0] + p0[1]);
        final ok = stickLen >= gap + 2 && stickLen <= gap + p1[1] - 8;
        if (ok) {
          score += 1;
          plats.removeAt(0);
          final lastX = plats[0][0] + plats[0][1];
          final g = 56 + rnd.nextDouble() * 78;
          final w = 46 + rnd.nextDouble() * 56;
          plats.add([lastX + g, w]);
          heroX = lastX;
          stickLen = 0;
          stickAng = 0;
          phase = 0;
        } else {
          phase = 4;
          fallY = 0;
          t = 0;
        }
      }
    } else if (phase == 4) {
      fallY += 5 + fallY * 0.12;
      t++;
      if (t > 36) {
        end('掉进深渊了！');
        return;
      }
    }
    final target = plats[0][0] - 34;
    camX += (target - camX) * 0.16;
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) {
        if (phase == 0) {
          phase = 1;
          stickLen = 0;
          setState(() {});
        }
      },
      onUp: (id, p) {
        if (phase == 1) {
          phase = 2;
          setState(() {});
        }
      },
    );
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF1E293B), Color(0xFF7C3AED), Color(0xFFF59E0B)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, 0.55, 1],
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    dCircle(cv, const Offset(280, 110), 44, const Color(0x55FFE082));
    cv.save();
    cv.translate(-camX, 0);
    // 远处装饰柱
    for (final p in plats) {
      dRect(cv, Rect.fromLTWH(p[0], GY, p[1], PH), const Color(0xFF111827), 4);
      dRect(cv, Rect.fromLTWH(p[0], GY, p[1], 12), const Color(0xFF34D399), 4);
      for (double y = GY + 30; y < GY + PH; y += 30) {
        dLine(cv, Offset(p[0] + 8, y), Offset(p[0] + p[1] - 8, y), const Color(0x22FFFFFF), 1.5);
      }
    }
    // 棍子
    if (phase >= 1) {
      final pivot = phase >= 3 ? walkStart : heroX;
      cv.save();
      cv.translate(pivot, GY);
      cv.rotate(stickAng);
      dRect(cv, Rect.fromLTWH(-3, -stickLen, 6, stickLen), const Color(0xFFF97316), 3);
      dRect(cv, Rect.fromLTWH(-3, -stickLen, 2, stickLen), const Color(0x55FFFFFF));
      cv.restore();
    }
    // 小人
    final hx = heroX - 6;
    final hy = GY + (phase == 4 ? fallY : 0);
    cv.save();
    cv.translate(hx, hy);
    if (phase == 4) cv.rotate(fallY * 0.03);
    dRect(cv, const Rect.fromLTWH(-7, -26, 14, 20), const Color(0xFFEF4444), 5);
    dCircle(cv, const Offset(0, -34), 8, const Color(0xFFFFE0BD));
    dCircle(cv, const Offset(-3, -35), 1.5, Colors.black);
    dCircle(cv, const Offset(3, -35), 1.5, Colors.black);
    dRect(cv, const Rect.fromLTWH(-7, -8, 5, 8), const Color(0xFF1F2937), 2);
    dRect(cv, const Rect.fromLTWH(2, -8, 5, 8), const Color(0xFF1F2937), 2);
    cv.restore();
    cv.restore();
    // 蓄力条
    if (phase == 1) {
      dRect(cv, const Rect.fromLTWH(20, 16, 150, 10), const Color(0x55000000), 5);
      dRect(cv, Rect.fromLTWH(20, 16, 150 * (stickLen / 330).clamp(0.0, 1.0), 10), const Color(0xFFF97316), 5);
    }
    dText(cv, '距离 ${(plats[0][0]).round()}', const Offset(W - 14, 21), 12, const Color(0xAAFFFFFF), align: 2);
  }
}

// ============================================================
// 2. 登山赛车
// ============================================================
class HillClimbGame extends ArcadeGame {
  const HillClimbGame({super.key});
  @override
  ArcadeState<HillClimbGame> createState() => _HillClimbState();
}

class _HillClimbState extends ArcadeState<HillClimbGame> {
  static const double W = 360, H = 520;
  final math.Random rnd = math.Random();
  final Set<int> leftIds = {};
  final Set<int> rightIds = {};
  double x = 60, vx = 0, fuel = 100, seed = 0, gy = 0, ang = 0, camX = 0;
  int nextCan = 1;

  @override
  String get id => 'hill_climb';
  @override
  String get title => '登山赛车';
  @override
  String get hint => '按住屏幕右半边踩油门，左半边刹车；路上有油桶可以加油，没油就结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  double _terrain(double wx) =>
      332 + 46 * math.sin((wx + seed) / 150) + 24 * math.sin((wx + seed * 0.37) / 64) + 9 * math.sin(wx / 27);

  @override
  void reset() {
    leftIds.clear();
    rightIds.clear();
    x = 60;
    vx = 0;
    fuel = 100;
    seed = rnd.nextDouble() * 900;
    camX = 0;
    nextCan = 1;
    gy = _terrain(x);
    ang = 0;
  }

  @override
  void step() {
    final gas = rightIds.isNotEmpty, brake = leftIds.isNotEmpty;
    if (gas) {
      vx += 0.34;
    } else if (brake) {
      vx -= 0.2;
    } else {
      vx *= 0.992;
    }
    vx = clampD(vx * 0.994, -3.0, 8.2);
    x += vx * 0.55;
    if (x < 40) {
      x = 40;
      vx = 0;
    }
    gy = _terrain(x);
    ang = math.atan2(_terrain(x + 12) - _terrain(x - 12), 24);
    fuel -= 0.046;
    final nf = (x / 780).floor() + 1;
    if (nf > nextCan) {
      nextCan = nf;
      fuel = math.min(100, fuel + 32);
      score += 5;
    }
    score = math.max(score, (x / 10).floor());
    camX = x - 108;
    if (fuel <= 0) {
      fuel = 0;
      end('没油了！');
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    void own(int id, Offset p) {
      leftIds.remove(id);
      rightIds.remove(id);
      if (p.dx < W / 2) {
        leftIds.add(id);
      } else {
        rightIds.add(id);
      }
    }

    return _stage(
      W,
      H,
      _paint,
      onDown: own,
      onMove: own,
      onUp: (id, p) {
        leftIds.remove(id);
        rightIds.remove(id);
      },
    );
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF38BDF8), Color(0xFFBAE6FD)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    dCircle(cv, const Offset(300, 70), 30, const Color(0xFFFFF59D));
    // 远山
    final far = Path()..moveTo(0, H);
    for (double px = 0; px <= W; px += 20) {
      far.lineTo(px, 250 + 34 * math.sin((px + camX * 0.3) / 90) + 16 * math.sin((px + camX * 0.3) / 41));
    }
    far.lineTo(W, H);
    far.close();
    cv.drawPath(far, pFill(const Color(0xFF86EFAC)));
    // 地形
    final path = Path()..moveTo(-10, H);
    for (double px = -10; px <= W + 10; px += 8) {
      path.lineTo(px, _terrain(px + camX));
    }
    path.lineTo(W + 10, H);
    path.close();
    cv.drawPath(path, pFill(const Color(0xFF16A34A)));
    final top = Path();
    for (double px = -10; px <= W + 10; px += 8) {
      final yy = _terrain(px + camX);
      if (px == -10) {
        top.moveTo(px, yy);
      } else {
        top.lineTo(px, yy);
      }
    }
    cv.drawPath(top, pStroke(const Color(0xFF166534), 3));
    // 油桶
    final k0 = math.max(0, (x / 780).floor());
    for (int k = k0; k <= k0 + 2; k++) {
      final wx = k * 780.0 + 380;
      if (wx < x - 20) continue;
      final sx = wx - camX;
      if (sx < -20 || sx > W + 20) continue;
      dEmoji(cv, '⛽', Offset(sx, _terrain(wx) - 24), 28);
    }
    // 赛车
    cv.save();
    cv.translate(x - camX, gy - 16);
    cv.rotate(ang);
    dRect(cv, const Rect.fromLTWH(-24, -10, 46, 15), const Color(0xFFEF4444), 5);
    dRect(cv, const Rect.fromLTWH(-8, -22, 20, 13), const Color(0xFFFCA5A5), 4);
    dRect(cv, const Rect.fromLTWH(-4, -19, 12, 8), const Color(0xFF93C5FD), 2);
    dCircle(cv, const Offset(-13, 8), 8, const Color(0xFF111827));
    dCircle(cv, const Offset(-13, 8), 3.5, const Color(0xFF9CA3AF));
    dCircle(cv, const Offset(14, 8), 8, const Color(0xFF111827));
    dCircle(cv, const Offset(14, 8), 3.5, const Color(0xFF9CA3AF));
    cv.restore();
    // 油量
    dRect(cv, const Rect.fromLTWH(16, 14, 140, 12), const Color(0x44000000), 6);
    dRect(cv, Rect.fromLTWH(16, 14, 140 * (fuel / 100).clamp(0.0, 1.0), 12),
        fuel > 30 ? const Color(0xFF16A34A) : const Color(0xFFEF4444), 6);
    dText(cv, '⛽', const Offset(172, 20), 18, Colors.black);
    dText(cv, '${(x / 10).floor()} 米', const Offset(W - 14, 20), 14, const Color(0xFF0F172A), w: FontWeight.bold, align: 2);
    // 踏板提示
    dRect(cv, const Rect.fromLTWH(14, H - 62, 130, 48), const Color(0x332565EB), 12);
    dText(cv, '◀ 刹车', const Offset(79, H - 38), 16, const Color(0xDD1E3A8A), w: FontWeight.bold, align: 1);
    dRect(cv, Rect.fromLTWH(W - 144, H - 62, 130, 48), Color(leftIds.isEmpty && rightIds.isEmpty ? 0x33DC2626 : 0x99DC2626), 12);
    dText(cv, '油门 ▶', const Offset(W - 79, H - 38), 16, const Color(0xFF7F1D1D), w: FontWeight.bold, align: 1);
  }
}

// ============================================================
// 3. 割绳子
// ============================================================
class _CutRope {
  final Offset a;
  final double len;
  bool cut = false;
  _CutRope(this.a, this.len);
}

class _CutLevel {
  final List<Offset> anchors;
  final List<double> lens;
  final Offset start;
  final Offset monster;
  final List<Offset> stars;
  const _CutLevel(this.anchors, this.lens, this.start, this.monster, this.stars);
}

const List<_CutLevel> _kCutLevels = [
  _CutLevel([Offset(90, 110), Offset(270, 110)], [150, 150], Offset(180, 250), Offset(180, 500),
      [Offset(180, 220), Offset(120, 330), Offset(240, 330)]),
  _CutLevel([Offset(70, 100), Offset(180, 80), Offset(290, 100)], [180, 210, 170], Offset(180, 250), Offset(180, 510),
      [Offset(180, 250), Offset(100, 310), Offset(260, 310)]),
  _CutLevel([Offset(60, 120), Offset(300, 120)], [200, 200], Offset(180, 300), Offset(180, 510),
      [Offset(180, 300), Offset(100, 390), Offset(260, 390)]),
  _CutLevel([Offset(100, 100), Offset(260, 100)], [200, 160], Offset(180, 240), Offset(180, 510),
      [Offset(150, 330), Offset(230, 330), Offset(180, 420)]),
];

class CutRopeGame extends ArcadeGame {
  const CutRopeGame({super.key});
  @override
  ArcadeState<CutRopeGame> createState() => _CutRopeState();
}

class _CutRopeState extends ArcadeState<CutRopeGame> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  int level = 0;
  List<_CutRope> ropes = [];
  List<bool> starGot = [];
  double cx = 180, cy = 250, vx = 0, vy = 0;
  int flash = 0;

  @override
  String get id => 'cut_rope';
  @override
  String get title => '割绳子';
  @override
  String get hint => '点击绳子把它割断，让糖果落进小怪兽嘴里，顺路收集三颗星星';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    level = 0;
    _load();
  }

  void _load() {
    final lv = _kCutLevels[level % _kCutLevels.length];
    ropes = [for (int i = 0; i < lv.anchors.length; i++) _CutRope(lv.anchors[i], lv.lens[i])];
    starGot = List.filled(lv.stars.length, false);
    cx = lv.start.dx;
    cy = lv.start.dy;
    vx = 0;
    vy = 0;
    flash = 0;
  }

  @override
  void step() {
    final lv = _kCutLevels[level % _kCutLevels.length];
    vy += 0.26;
    vx *= 0.996;
    vy *= 0.996;
    cx += vx;
    cy += vy;
    for (final r in ropes) {
      if (r.cut) continue;
      final dx = cx - r.a.dx, dy = cy - r.a.dy;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > r.len && d > 0.01) {
        final nx = dx / d, ny = dy / d;
        cx = r.a.dx + nx * r.len;
        cy = r.a.dy + ny * r.len;
        final dot = vx * nx + vy * ny;
        if (dot > 0) {
          vx -= dot * nx;
          vy -= dot * ny;
        }
      }
    }
    for (int i = 0; i < lv.stars.length; i++) {
      if (!starGot[i] && (cx - lv.stars[i].dx).abs() < 18 && (cy - lv.stars[i].dy).abs() < 18) {
        starGot[i] = true;
        score += 5;
      }
    }
    if ((cx - lv.monster.dx).abs() < 26 && (cy - lv.monster.dy).abs() < 26) {
      score += 10;
      level++;
      _load();
    } else if (cy > H + 40 || cx < -50 || cx > W + 50) {
      _load();
    }
    if (flash > 0) flash--;
    setState(() {});
  }

  void _cut(Offset p) {
    int best = -1;
    double bd = 22;
    for (int i = 0; i < ropes.length; i++) {
      final r = ropes[i];
      if (r.cut) continue;
      final d = _segDist(p, r.a, Offset(cx, cy));
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    if (best >= 0) {
      ropes[best].cut = true;
      flash = 8;
    }
    setState(() {});
  }

  double _segDist(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final l2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (l2 < 0.01) return (p - a).distance;
    double t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) / l2;
    t = t.clamp(0.0, 1.0);
    final q = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - q).distance;
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _cut(p));
  }

  void _paint(Canvas cv) {
    final lv = _kCutLevels[level % _kCutLevels.length];
    final g = LinearGradient(
      colors: const [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF0E7490)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    dText(cv, '第 ${level + 1} 关', const Offset(14, 24), 14, const Color(0xCCFFFFFF), w: FontWeight.bold);
    // 绳索
    for (final r in ropes) {
      if (r.cut) continue;
      dLine(cv, r.a, Offset(cx, cy), const Color(0xFFD97706), 4);
      dRect(cv, Rect.fromCenter(center: r.a, width: 18, height: 14), const Color(0xFF78350F), 4);
      dCircle(cv, r.a, 3.5, const Color(0xFFFDE68A));
    }
    // 星星
    for (int i = 0; i < lv.stars.length; i++) {
      if (starGot[i]) continue;
      dEmoji(cv, '⭐', lv.stars[i], 26 + 3 * math.sin(DateTime.now().millisecond / 200.0));
    }
    // 小怪兽
    final m = lv.monster;
    dCircle(cv, m, 24, const Color(0xFF22C55E));
    dCircle(cv, m + const Offset(-8, -6), 6.5, Colors.white);
    dCircle(cv, m + const Offset(8, -6), 6.5, Colors.white);
    dCircle(cv, m + const Offset(-7, -5), 3, Colors.black);
    dCircle(cv, m + const Offset(9, -5), 3, Colors.black);
    cv.drawArc(Rect.fromCenter(center: m + const Offset(0, 8), width: 20, height: 14), 0, math.pi, true, pFill(const Color(0xFF7F1D1D)));
    // 糖果
    dCircle(cv, Offset(cx, cy), 14, const Color(0xFFEF4444));
    dCircle(cv, Offset(cx - 4, cy - 5), 4, const Color(0x88FFFFFF));
    dLine(cv, Offset(cx - 10, cy - 10), Offset(cx - 16, cy - 14), const Color(0xFFFDE68A), 3);
    dLine(cv, Offset(cx + 10, cy + 8), Offset(cx + 16, cy + 12), const Color(0xFFFDE68A), 3);
    if (flash > 0) dCircle(cv, Offset(cx, cy), 18 + (8 - flash) * 2.0, const Color(0x55FFFFFF));
  }
}

// ============================================================
// 4. 炸弹人
// ============================================================
class _BomberEnemy {
  double x, y;
  int dx = 0, dy = 0;
  final double sp;
  _BomberEnemy(this.x, this.y, this.sp);
}

class _BomberBomb {
  final int cx, cy;
  int t;
  _BomberBomb(this.cx, this.cy, this.t);
}

class _BomberFlame {
  final int cx, cy;
  int t;
  _BomberFlame(this.cx, this.cy, this.t);
}

class BomberGame extends ArcadeGame {
  const BomberGame({super.key});
  @override
  ArcadeState<BomberGame> createState() => _BomberState();
}

class _BomberState extends ArcadeState<BomberGame> {
  static const int cols = 11, rows = 11;
  static const double cell = 30, W = 360, H = 432, ox = (W - cols * cell) / 2, oy = 72;
  final math.Random rnd = math.Random();
  late List<List<int>> g;
  double px = 1.5, py = 1.5;
  int mx = 0, my = 0;
  final List<_BomberBomb> bombs = [];
  final List<_BomberFlame> flames = [];
  final List<_BomberEnemy> enemies = [];
  int lives = 3, invuln = 0, level = 1, jid = -1;
  Offset jorg = Offset.zero;

  @override
  String get id => 'bomber';
  @override
  String get title => '炸弹人';
  @override
  String get hint => '按住拖动移动，点击放炸弹；炸掉全部敌人过关，别被自己的炸弹炸到';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    lives = 3;
    level = 1;
    score = 0;
    bombs.clear();
    flames.clear();
    _build();
  }

  void _build() {
    g = List.generate(rows, (y) => List.generate(cols, (x) => 0));
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        if (x == 0 || y == 0 || x == cols - 1 || y == rows - 1) {
          g[y][x] = 1;
        } else if (x.isEven && y.isEven) {
          g[y][x] = 1;
        }
      }
    }
    for (int y = 1; y < rows - 1; y++) {
      for (int x = 1; x < cols - 1; x++) {
        if (g[y][x] != 0) continue;
        if (x <= 2 && y <= 2) continue;
        if (x >= cols - 4 && y >= rows - 4) continue;
        if (rnd.nextDouble() < 0.34) g[y][x] = 2;
      }
    }
    bombs.clear();
    flames.clear();
    enemies.clear();
    px = 1.5;
    py = 1.5;
    mx = 0;
    my = 0;
    invuln = 60;
    final n = math.min(6, 2 + level);
    int guard = 0;
    while (enemies.length < n && guard < 400) {
      guard++;
      final x = 1 + rnd.nextInt(cols - 2), y = 1 + rnd.nextInt(rows - 2);
      if (g[y][x] != 0) continue;
      if ((x - 1).abs() + (y - 1).abs() < 5) continue;
      if (enemies.any((e) => (e.x - x - 0.5).abs() < 1 && (e.y - y - 0.5).abs() < 1)) continue;
      enemies.add(_BomberEnemy(x + 0.5, y + 0.5, 0.04 + level * 0.004));
    }
  }

  bool _inb(int x, int y) => x >= 0 && y >= 0 && x < cols && y < rows;
  bool _walk(int x, int y) => _inb(x, y) && g[y][x] == 0;
  bool _bombAt(int x, int y) => bombs.any((b) => b.cx == x && b.cy == y);
  bool _cellFree(int x, int y) => _walk(x, y) && !_bombAt(x, y);

  bool _free(double x, double y) {
    const r = 0.3;
    for (final cx in [x - r.floor(), x + r.floor()]) {
      for (final cy in [y - r.floor(), y + r.floor()]) {
        if (!_walk(cx.toInt(), cy.toInt())) return false;
      }
    }
    return true;
  }

  @override
  void step() {
    if (invuln > 0) invuln--;
    if (mx != 0) {
      final nx = px + mx * 0.085;
      if (_free(nx, py)) px = nx;
    }
    if (my != 0) {
      final ny = py + my * 0.085;
      if (_free(px, ny)) py = ny;
    }
    // 炸弹倒计时
    final exploded = <_BomberBomb>[];
    for (final b in bombs) {
      b.t--;
      if (b.t <= 0) exploded.add(b);
    }
    for (final b in exploded) {
      if (!bombs.contains(b)) continue;
      bombs.remove(b);
      _explode(b.cx, b.cy);
    }
    for (final f in flames) {
      f.t--;
    }
    flames.removeWhere((f) => f.t <= 0);
    // 敌人移动
    for (final e in enemies) {
      final onC = (e.x - e.x.round()).abs() < 0.03 && (e.y - e.y.round()).abs() < 0.03;
      if (onC) {
        e.x = e.x.roundToDouble();
        e.y = e.y.roundToDouble();
      }
      if (onC || (e.dx == 0 && e.dy == 0)) {
        final cx = e.x.round(), cy = e.y.round();
        bool canGo(int dx, int dy) => _cellFree(cx + dx, cy + dy);
        if (e.dx == 0 && e.dy == 0 || onC && !canGo(e.dx, e.dy) || onC && rnd.nextDouble() < 0.1) {
          final dirs = [
            [1, 0],
            [-1, 0],
            [0, 1],
            [0, -1]
          ]..shuffle(rnd);
          e.dx = 0;
          e.dy = 0;
          for (final d in dirs) {
            if (canGo(d[0], d[1])) {
              e.dx = d[0];
              e.dy = d[1];
              break;
            }
          }
        }
      }
      e.x += e.dx * e.sp;
      e.y += e.dy * e.sp;
      if (onC && (e.x < 1.0 || e.y < 1.0 || e.x > cols - 1.0 || e.y > rows - 1.0)) {
        e.x = e.x.clamp(1.0, cols - 1.0);
        e.y = e.y.clamp(1.0, rows - 1.0);
      }
    }
    // 火焰伤害
    bool inFlame(int cx, int cy) => flames.any((f) => f.cx == cx && f.cy == cy);
    enemies.removeWhere((e) {
      final hit = inFlame(e.x.round(), e.y.round());
      if (hit) score += 15;
      return hit;
    });
    if (invuln <= 0 && inFlame(px.round(), py.round())) {
      lives--;
      invuln = 100;
      px = 1.5;
      py = 1.5;
      mx = 0;
      my = 0;
      if (lives <= 0) {
        end('被炸弹炸到了！');
        return;
      }
    }
    if (enemies.isEmpty) {
      score += 25;
      level++;
      _build();
    }
    setState(() {});
  }

  void _explode(int cx, int cy) {
    final cells = <List<int>>[
      [cx, cy]
    ];
    const dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1]
    ];
    for (final d in dirs) {
      for (int i = 1; i <= 2; i++) {
        final x = cx + d[0] * i, y = cy + d[1] * i;
        if (!_inb(x, y)) break;
        if (g[y][x] == 1) break;
        if (g[y][x] == 2) {
          g[y][x] = 0;
          score += 5;
          cells.add([x, y]);
          break;
        }
        cells.add([x, y]);
      }
    }
    for (final c in cells) {
      flames.add(_BomberFlame(c[0], c[1], 14));
    }
    for (final b in bombs) {
      if (cells.any((c) => c[0] == b.cx && c[1] == b.cy)) b.t = math.min(b.t, 1);
    }
  }

  void _placeBomb() {
    final cx = px.round(), cy = py.round();
    if (_bombAt(cx, cy)) return;
    if (bombs.where((b) => true).length >= math.min(3, 1 + level ~/ 2)) return;
    bombs.add(_BomberBomb(cx, cy, 95));
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) {
        _placeBomb();
        jid = id;
        jorg = p;
        setState(() {});
      },
      onMove: (id, p) {
        if (id != jid) return;
        final v = p - jorg;
        if (v.distance > 12) {
          if (v.dx.abs() > v.dy.abs()) {
            mx = v.dx > 0 ? 1 : -1;
            my = 0;
          } else {
            my = v.dy > 0 ? 1 : -1;
            mx = 0;
          }
        } else {
          mx = 0;
          my = 0;
        }
      },
      onUp: (id, p) {
        if (id == jid) {
          jid = -1;
          mx = 0;
          my = 0;
        }
      },
    );
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0F172A)));
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final r = Rect.fromLTWH(ox + x * cell, oy + y * cell, cell, cell);
        final v = g[y][x];
        if (v == 1) {
          dRect(cv, r.deflate(1), const Color(0xFF475569), 5);
          dRect(cv, Rect.fromLTWH(r.left + 2, r.top + 2, cell - 4, 5), const Color(0xFF64748B), 2);
        } else {
          dRect(cv, r, Color((x + y).isEven ? 0xFF1E293B : 0xFF172033));
          if (v == 2) {
            dRect(cv, r.deflate(1.5), const Color(0xFF92400E), 5);
            dLine(cv, Offset(r.left + 3, r.center.dy), Offset(r.right - 3, r.center.dy), const Color(0x66FDE68A), 1.5);
            dLine(cv, Offset(r.center.dx, r.top + 3), Offset(r.center.dx, r.bottom - 3), const Color(0x66FDE68A), 1.5);
          }
        }
      }
    }
    for (final f in flames) {
      final r = Rect.fromLTWH(ox + f.cx * cell, oy + f.cy * cell, cell, cell);
      final k = f.t / 14;
      dRect(cv, r.deflate(1), Color.fromRGBO(249, 115, 22, 0.5 + 0.4 * k), 6);
      dRect(cv, r.deflate(5 + (1 - k) * 4), Color.fromRGBO(253, 224, 71, 0.6 + 0.4 * k), 6);
    }
    for (final b in bombs) {
      final c = Offset(ox + (b.cx + 0.5) * cell, oy + (b.cy + 0.5) * cell);
      final pulse = 1 + 0.08 * math.sin(b.t * 0.5);
      dCircle(cv, c, 10 * pulse, const Color(0xFF111827));
      dCircle(cv, c + const Offset(-3, -3), 3, const Color(0x66FFFFFF));
      dLine(cv, c + const Offset(4, -9), c + const Offset(8, -15), const Color(0xFFD97706), 2);
      dCircle(cv, c + const Offset(8, -16), 2.5, const Color(0xFFFDE047));
    }
    for (final e in enemies) {
      final c = Offset(ox + e.x * cell, oy + e.y * cell);
      dCircle(cv, c, 11, const Color(0xFFA855F7));
      dCircle(cv, c + const Offset(-4, -3), 3.2, Colors.white);
      dCircle(cv, c + const Offset(4, -3), 3.2, Colors.white);
      dCircle(cv, c + const Offset(-3.5, -2.5), 1.6, Colors.black);
      dCircle(cv, c + const Offset(4.5, -2.5), 1.6, Colors.black);
      dLine(cv, c + const Offset(-4, 5), c + const Offset(4, 5), const Color(0xFF4C1D95), 2);
    }
    if (invuln > 0 && invuln % 10 < 5) {
      // 闪烁
    } else {
      final c = Offset(ox + px * cell, oy + py * cell);
      dCircle(cv, c, 11.5, const Color(0xFFF8FAFC));
      dCircle(cv, c + const Offset(-4, -3), 2.2, Colors.black);
      dCircle(cv, c + const Offset(4, -3), 2.2, Colors.black);
      dRect(cv, Rect.fromLTWH(c.dx - 8, c.dy - 14, 16, 5), const Color(0xFF3B82F6), 2);
      dCircle(cv, c + const Offset(0, -15), 2.5, const Color(0xFF3B82F6));
    }
    // HUD
    dText(cv, '❤' * math.max(0, lives), const Offset(ox, 24), 18, const Color(0xFFF87171), w: FontWeight.bold);
    dText(cv, '第 $level 关 · 敌人 ${enemies.length}', const Offset(W - ox, 26), 14, const Color(0xFFCBD5E1), align: 2);
    // 摇杆
    if (jid >= 0) {
      dCircle(cv, Offset(clampD(jorg.dx, 60, W - 60), clampD(jorg.dy, oy, H - 50)), 40, const Color(0x22FFFFFF));
      dCircle(cv, jorg, 18, const Color(0x55FFFFFF));
    }
    dText(cv, '按住拖动移动 · 点击放炸弹', const Offset(W / 2, H - 14), 12, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 5. 青蛙过河
// ============================================================
class _Log {
  double x;
  final double w, v;
  _Log(this.x, this.w, this.v);
}

class _Car {
  double x;
  final double w, v;
  final Color c;
  _Car(this.x, this.w, this.v, this.c);
}

class FroggerGame extends ArcadeGame {
  const FroggerGame({super.key});
  @override
  ArcadeState<FroggerGame> createState() => _FroggerState();
}

class _FroggerState extends ArcadeState<FroggerGame> {
  static const double W = 360, H = 480, cell = 30, ox = 15, oy = 64, cols = 11;
  final math.Random rnd = math.Random();
  final Map<int, List<_Log>> logs = {};
  final Map<int, List<_Car>> cars = {};
  final List<bool> filled = List.filled(5, false);
  double fx = 0;
  int fr = 12;
  double timeLeft = 100;
  int lives = 3;
  double spd = 1;
  int flash = 0;
  Offset downAt = Offset.zero;
  int? downId;

  @override
  String get id => 'frogger';
  @override
  String get title => '青蛙过河';
  @override
  String get hint => '滑动屏幕移动：躲开汽车、踩着木头过河，把 5 只青蛙送进顶部的窝';
  @override
  Duration get tick => const Duration(milliseconds: 40);

  double _rowY(int r) => oy + r * cell;

  @override
  void reset() {
    filled.fillRange(0, 5, false);
    fx = ox + 5 * cell + cell / 2;
    fr = 12;
    timeLeft = 100;
    lives = 3;
    spd = 1;
    flash = 0;
    downId = null;
    _lanes();
  }

  void _lanes() {
    logs.clear();
    cars.clear();
    for (int r = 1; r <= 5; r++) {
      final v = (r.isOdd ? 1 : -1) * (0.75 + rnd.nextDouble() * 0.4 + r * 0.08) * spd;
      final list = <_Log>[];
      double x = ox - rnd.nextDouble() * 60;
      while (x < ox + W + 30) {
        final w = 62 + rnd.nextDouble() * 46;
        list.add(_Log(x, w, v));
        x += w + 46 + rnd.nextDouble() * 48;
      }
      logs[r] = list;
    }
    const carColors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF3B82F6), Color(0xFF10B981), Color(0xFFA855F7)];
    for (int r = 7; r <= 11; r++) {
      final v = (r.isOdd ? -1 : 1) * (1.3 + rnd.nextDouble() * 0.7 + (r - 7) * 0.12) * spd;
      final list = <_Car>[];
      double x = ox - rnd.nextDouble() * 70;
      while (x < ox + W + 40) {
        list.add(_Car(x, 44, v, carColors[rnd.nextInt(carColors.length)]));
        x += 44 + 74 + rnd.nextDouble() * 70;
      }
      cars[r] = list;
    }
  }

  @override
  void step() {
    if (flash > 0) flash--;
    timeLeft -= 0.26;
    if (timeLeft <= 0) {
      _die();
      return;
    }
    for (final list in logs.values) {
      for (final l in list) {
        l.x += l.v;
        if (l.x > ox + W + 20) l.x = ox - l.w - 30;
        if (l.x + l.w < ox - 40) l.x = ox + W + 30;
      }
    }
    for (final list in cars.values) {
      for (final c in list) {
        c.x += c.v;
        if (c.x > ox + W + 20) c.x = ox - c.w - 30;
        if (c.x + c.w < ox - 40) c.x = ox + W + 30;
      }
    }
    if (fr >= 1 && fr <= 5) {
      _Log? ride;
      for (final l in logs[fr] ?? <_Log>[]) {
        if (fx >= l.x && fx <= l.x + l.w) ride = l;
      }
      if (ride == null) {
        _die();
        return;
      }
      fx += ride.v;
      if (fx < ox + 8 || fx > ox + W - 8) {
        _die();
        return;
      }
    } else if (fr >= 7 && fr <= 11) {
      for (final c in cars[fr] ?? <_Car>[]) {
        if (fx + 10 > c.x && fx - 10 < c.x + c.w) {
          _die();
          return;
        }
      }
    }
    setState(() {});
  }

  void _die() {
    lives--;
    flash = 8;
    if (lives <= 0) {
      end('青蛙掉进河里了！');
      return;
    }
    fx = ox + 5 * cell + cell / 2;
    fr = 12;
    timeLeft = 100;
    setState(() {});
  }

  void _move(int ddx, int ddy) {
    if (over) return;
    if (ddx != 0) {
      fx = clampD(fx + ddx * cell, ox + 12, ox + W - 12);
      return;
    }
    final nr = fr + ddy;
    if (nr < 0 || nr > 12) return;
    fr = nr;
    if (fr == 0) {
      int slot = -1;
      for (int i = 0; i < 5; i++) {
        final sc = ox + (1 + i * 2) * cell + cell / 2;
        if ((fx - sc).abs() < 16 && !filled[i]) slot = i;
      }
      if (slot >= 0) {
        filled[slot] = true;
        score += 10;
        if (filled.every((b) => b)) {
          score += 50;
          filled.fillRange(0, 5, false);
          spd = math.min(2.4, spd + 0.25);
          _lanes();
        }
        fx = ox + 5 * cell + cell / 2;
        fr = 12;
        timeLeft = 100;
      } else {
        _die();
      }
    } else if (fr >= 1 && fr <= 5) {
      // 检查是否落在木头上
      _Log? ride;
      for (final l in logs[fr] ?? <_Log>[]) {
        if (fx >= l.x && fx <= l.x + l.w) ride = l;
      }
      if (ride == null) _die();
    }
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) {
        downId = id;
        downAt = p;
      },
      onUp: (id, p) {
        if (id != downId) return;
        downId = null;
        final d = p - downAt;
        if (d.distance < 22) return;
        if (d.dx.abs() > d.dy.abs()) {
          _move(d.dx > 0 ? 1 : -1, 0);
        } else {
          _move(0, d.dy > 0 ? 1 : -1);
        }
        setState(() {});
      },
    );
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0B1220)));
    // 顶部目标行
    dRect(cv, Rect.fromLTWH(ox, _rowY(0), ox * 0 + cols * cell, cell), const Color(0xFF14532D));
    for (int i = 0; i < 5; i++) {
      final sc = ox + (1 + i * 2) * cell + cell / 2;
      final r = Rect.fromCenter(center: Offset(sc, _rowY(0) + cell / 2), width: 26, height: 24);
      dRect(cv, r, filled[i] ? const Color(0xFF22C55E) : const Color(0xFF052E16), 6);
      if (filled[i]) dEmoji(cv, '🐸', r.center, 18);
    }
    // 河
    for (int r = 1; r <= 5; r++) {
      dRect(cv, Rect.fromLTWH(ox, _rowY(r), cols * cell, cell), Color(r.isOdd ? 0xFF1D4ED8 : 0xFF1E40AF));
      for (final l in logs[r] ?? <_Log>[]) {
        dRect(cv, Rect.fromLTWH(l.x, _rowY(r) + 5, l.w, cell - 10), const Color(0xFF92400E), 8);
        dRect(cv, Rect.fromLTWH(l.x + 3, _rowY(r) + 8, l.w - 6, 4), const Color(0x66FDE68A), 2);
      }
    }
    // 中间草地
    dRect(cv, Rect.fromLTWH(ox, _rowY(6), cols * cell, cell), const Color(0xFF15803D));
    // 马路
    for (int r = 7; r <= 11; r++) {
      dRect(cv, Rect.fromLTWH(ox, _rowY(r), cols * cell, cell), const Color(0xFF334155));
      if (r < 11) {
        for (double x = ox + 4; x < ox + cols * cell; x += 24) {
          dRect(cv, Rect.fromLTWH(x, _rowY(r) + cell - 1.5, 12, 2), const Color(0x66CBD5E1));
        }
      }
      for (final c in cars[r] ?? <_Car>[]) {
        final y = _rowY(r) + 4;
        dRect(cv, Rect.fromLTWH(c.x, y, c.w, cell - 8), c.c, 6);
        dRect(cv, Rect.fromLTWH(c.x + 8, y + 3, c.w - 16, 7), const Color(0x99E0F2FE), 2);
        dCircle(cv, Offset(c.x + 8, y + cell - 10), 3, Colors.black);
        dCircle(cv, Offset(c.x + c.w - 8, y + cell - 10), 3, Colors.black);
      }
    }
    // 起点草地
    dRect(cv, Rect.fromLTWH(ox, _rowY(12), cols * cell, cell), const Color(0xFF15803D));
    // 青蛙
    if (flash % 2 == 0) {
      final c = Offset(fx, _rowY(fr) + cell / 2);
      dCircle(cv, c, 11, const Color(0xFF4ADE80));
      dCircle(cv, c + const Offset(-5, -8), 4.5, const Color(0xFFBBF7D0));
      dCircle(cv, c + const Offset(5, -8), 4.5, const Color(0xFFBBF7D0));
      dCircle(cv, c + const Offset(-5, -8), 2, Colors.black);
      dCircle(cv, c + const Offset(5, -8), 2, Colors.black);
      dLine(cv, c + const Offset(-4, 4), c + const Offset(4, 4), const Color(0xFF166534), 1.5);
    }
    // HUD
    dText(cv, '❤' * math.max(0, lives), const Offset(14, 22), 16, const Color(0xFFF87171), w: FontWeight.bold);
    dRect(cv, const Rect.fromLTWH(120, 15, 200, 12), const Color(0x44FFFFFF), 6);
    dRect(cv, Rect.fromLTWH(120, 15, 200 * (timeLeft / 100).clamp(0.0, 1.0), 12),
        timeLeft > 30 ? const Color(0xFF22C55E) : const Color(0xFFEF4444), 6);
    dText(cv, '距离终点 ${fr} 行', const Offset(W - 14, 36), 11, const Color(0x99CBD5E1), align: 2);
  }
}

// ============================================================
// 6. 黄金矿工
// ============================================================
class _Nug {
  double x, y;
  final double r, wt;
  final int val, kind;
  _Nug(this.x, this.y, this.r, this.val, this.wt, this.kind);
}

class GoldMinerGame extends ArcadeGame {
  const GoldMinerGame({super.key});
  @override
  ArcadeState<GoldMinerGame> createState() => _GoldMinerState();
}

class _GoldMinerState extends ArcadeState<GoldMinerGame> {
  static const double W = 360, H = 560, ox = 180, oy = 100;
  final math.Random rnd = math.Random();
  final List<_Nug> items = [];
  double ang = 0, len = 46;
  int mode = 0; // 0 摆动 1 伸出 2 收回
  _Nug? grabbed;
  int t = 0, timeLeft = 3600, level = 1;

  @override
  String get id => 'gold_miner';
  @override
  String get title => '黄金矿工';
  @override
  String get hint => '点击屏幕放下钩子抓金矿：金块越大越重收回越慢，钻石超值，时间耗尽结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    level = 1;
    t = 0;
    timeLeft = 3600;
    mode = 0;
    len = 46;
    grabbed = null;
    _spawn();
  }

  void _spawn() {
    items.clear();
    final n = 9 + level;
    int guard = 0;
    while (items.length < n && guard < 400) {
      guard++;
      final roll = rnd.nextDouble();
      double r, wt;
      int val, kind;
      if (roll < 0.5) {
        kind = 0;
        final tier = rnd.nextInt(3);
        r = [15.0, 24.0, 34.0][tier];
        val = [40, 100, 220][tier];
        wt = [1.4, 2.1, 3.2][tier];
      } else if (roll < 0.75) {
        kind = 1;
        r = 18 + rnd.nextDouble() * 12;
        val = 15;
        wt = 3.6;
      } else if (roll < 0.86) {
        kind = 2;
        r = 13;
        val = 350;
        wt = 1.6;
      } else {
        kind = 3;
        r = 15;
        val = 60 + rnd.nextInt(5) * 20;
        wt = 1.8;
      }
      final x = 30 + r + rnd.nextDouble() * (W - 60 - 2 * r);
      final y = 220 + r + rnd.nextDouble() * (H - 240 - 2 * r);
      if (items.any((o) => (o.x - x).abs() < o.r + r + 6 && (o.y - y).abs() < o.r + r + 6)) continue;
      items.add(_Nug(x, y, r, val, wt, kind));
    }
  }

  @override
  void step() {
    t++;
    if (timeLeft > 0) timeLeft--;
    if (mode == 0) {
      ang = math.sin(t * 0.032) * 1.05;
      if (timeLeft <= 0) {
        end('时间到！');
        return;
      }
    } else if (mode == 1) {
      len += 6.6;
      if (len >= 430) {
        mode = 2;
      } else {
        final tip = Offset(ox + math.sin(ang) * len, oy + math.cos(ang) * len);
        for (final it in items) {
          if ((it.x - tip.dx).abs() < it.r + 6 && (it.y - tip.dy).abs() < it.r + 6) {
            grabbed = it;
            items.remove(it);
            mode = 2;
            break;
          }
        }
      }
    } else if (mode == 2) {
      len -= grabbed == null ? 8.5 : 8.5 / grabbed!.wt;
      if (len <= 46) {
        len = 46;
        if (grabbed != null) {
          score += grabbed!.val;
          grabbed = null;
        }
        mode = 0;
        if (items.isEmpty) {
          score += 50;
          level++;
          timeLeft += 1200;
          _spawn();
        }
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (mode == 0) {
        mode = 1;
        setState(() {});
      }
    });
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF78350F), Color(0xFF451A03), Color(0xFF1C1917)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    dRect(cv, const Rect.fromLTWH(0, 0, W, 68), const Color(0xFF92400E));
    // 矿洞纹理
    for (int i = 0; i < 12; i++) {
      final y = 210.0 + i * 30;
      dCircle(cv, Offset((i * 97) % W.toInt() * 1.0, y), 2.5, const Color(0x33FDE68A));
    }
    // 物品
    for (final it in items) {
      _drawNug(cv, it);
    }
    // 绳子与钩子
    final tip = Offset(ox + math.sin(ang) * len, oy + math.cos(ang) * len);
    dLine(cv, const Offset(ox, oy), tip, const Color(0xFFE5E7EB), 2.5);
    final dir = Offset(math.sin(ang), math.cos(ang));
    final perp = Offset(-dir.dy, dir.dx);
    dLine(cv, tip, tip + perp * 12 + dir * 6, const Color(0xFF9CA3AF), 4);
    dLine(cv, tip, tip - perp * 12 + dir * 6, const Color(0xFF9CA3AF), 4);
    dLine(cv, tip, tip + dir * 8, const Color(0xFFD1D5DB), 4);
    if (grabbed != null) {
      final g2 = grabbed!;
      final old = _Nug(tip.dx, tip.dy, g2.r, g2.val, g2.wt, g2.kind);
      _drawNug(cv, old);
    }
    // 矿工
    dRect(cv, const Rect.fromLTWH(156, 36, 48, 34), const Color(0xFF1D4ED8), 8);
    dCircle(cv, const Offset(180, 30), 15, const Color(0xFFFFD7B0));
    dCircle(cv, const Offset(174, 28), 2.4, Colors.black);
    dCircle(cv, const Offset(186, 28), 2.4, Colors.black);
    cv.drawArc(Rect.fromCenter(center: const Offset(180, 24), width: 34, height: 24), math.pi, math.pi, true, pFill(const Color(0xFFFACC15)));
    dRect(cv, const Rect.fromLTWH(162, 12, 36, 6), const Color(0xFFFDE047), 3);
    dRect(cv, const Rect.fromLTWH(166, 62, 28, 22), const Color(0xFF334155), 4);
    dCircle(cv, const Offset(180, 72), 5, const Color(0xFF94A3B8));
    // HUD
    dText(cv, '第 $level 关', const Offset(14, 30), 15, const Color(0xFFFDE68A), w: FontWeight.bold);
    dText(cv, '⏱ ${math.max(0, (timeLeft / 60).ceil())}s', const Offset(W - 14, 30), 15, const Color(0xFFFFF7ED), w: FontWeight.bold, align: 2);
    dRect(cv, const Rect.fromLTWH(110, 24, 140, 8), const Color(0x33000000), 4);
    dRect(cv, Rect.fromLTWH(110, 24, 140 * (timeLeft / 3600).clamp(0.0, 1.0), 8), const Color(0xFFFBBF24), 4);
  }

  void _drawNug(Canvas cv, _Nug it) {
    final c = Offset(it.x, it.y);
    if (it.kind == 0) {
      dCircle(cv, c, it.r, const Color(0xFFB45309));
      dCircle(cv, c, it.r - 2.5, const Color(0xFFF59E0B));
      dCircle(cv, c + Offset(-it.r * 0.3, -it.r * 0.3), it.r * 0.3, const Color(0xFFFFF7D6));
    } else if (it.kind == 1) {
      dCircle(cv, c, it.r, const Color(0xFF6B7280));
      dCircle(cv, c + const Offset(-4, -3), it.r * 0.45, const Color(0xFF9CA3AF));
      dCircle(cv, c + Offset(it.r * 0.3, it.r * 0.2), it.r * 0.22, const Color(0xFF4B5563));
    } else if (it.kind == 2) {
      final p = Path()
        ..moveTo(c.dx, c.dy - it.r)
        ..lineTo(c.dx + it.r * 0.85, c.dy - it.r * 0.15)
        ..lineTo(c.dx, c.dy + it.r)
        ..lineTo(c.dx - it.r * 0.85, c.dy - it.r * 0.15)
        ..close();
      cv.drawPath(p, pFill(const Color(0xFF22D3EE)));
      dLine(cv, Offset(c.dx, c.dy - it.r), Offset(c.dx, c.dy + it.r), const Color(0x66FFFFFF), 1.5);
      dLine(cv, Offset(c.dx - it.r * 0.85, c.dy - it.r * 0.15), Offset(c.dx + it.r * 0.85, c.dy - it.r * 0.15), const Color(0x66FFFFFF), 1.5);
    } else {
      dRect(cv, Rect.fromCircle(center: c, radius: it.r), const Color(0xFFA16207), 5);
      dText(cv, '\$', c, 16, const Color(0xFFFEF3C7), w: FontWeight.bold, align: 1);
    }
  }
}

// ============================================================
// 7. 导弹防御
// ============================================================
class _Msl {
  final double sx, sy, tx, ty, vx, vy;
  double x, y;
  bool alive = true;
  _Msl(this.sx, this.sy, this.tx, this.ty, this.vx, this.vy)
      : x = sx,
        y = sy;
}

class _Boom {
  final double x, y;
  int t;
  _Boom(this.x, this.y, this.t);
}

class MissileCmdGame extends ArcadeGame {
  const MissileCmdGame({super.key});
  @override
  ArcadeState<MissileCmdGame> createState() => _MissileCmdState();
}

class _MissileCmdState extends ArcadeState<MissileCmdGame> {
  static const double W = 360, H = 560, CY = 512;
  final math.Random rnd = math.Random();
  final List<List<double>> cities = [];
  final List<_Msl> missiles = [];
  final List<_Boom> booms = [];
  int ammo = 30, wave = 0, spawnLeft = 0, spawnTimer = 0, tickCount = 0;

  @override
  String get id => 'missile_cmd';
  @override
  String get title => '导弹防御';
  @override
  String get hint => '点击天空提前引爆，拦截落向城市的导弹；弹药每波补满，城市全毁就结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    cities
      ..clear()
      ..addAll([
        [40, 1],
        [110, 1],
        [180, 1],
        [250, 1],
        [320, 1]
      ]);
    missiles.clear();
    booms.clear();
    wave = 0;
    tickCount = 0;
    _nextWave();
  }

  void _nextWave() {
    wave++;
    spawnLeft = 3 + wave * 2;
    spawnTimer = 30;
    ammo = 30;
    score += 10;
  }

  @override
  void step() {
    tickCount++;
    if (spawnLeft > 0) {
      spawnTimer--;
      if (spawnTimer <= 0) {
        spawnTimer = math.max(12, 42 - wave * 2);
        spawnLeft--;
        final alive = cities.where((c) => c[1] > 0).toList();
        double tx, ty;
        if (alive.isEmpty) {
          tx = 30 + rnd.nextDouble() * (W - 60);
          ty = 540;
        } else {
          final c = alive[rnd.nextInt(alive.length)];
          tx = c[0] + rnd.nextDouble() * 14 - 7;
          ty = CY;
        }
        final sx = 20 + rnd.nextDouble() * (W - 40);
        final dx = tx - sx, dy = ty;
        final d = math.sqrt(dx * dx + dy * dy);
        final sp = 0.95 + wave * 0.13;
        missiles.add(_Msl(sx, 0, tx, ty, dx / d * sp, dy / d * sp));
      }
    }
    for (final m in missiles) {
      if (!m.alive) continue;
      m.x += m.vx;
      m.y += m.vy;
      if ((m.x - m.tx).abs() < 5 && (m.y - m.ty).abs() < 5) {
        m.alive = false;
        if ((m.ty - CY).abs() < 2) {
          for (final c in cities) {
            if (c[1] > 0 && (c[0] - m.tx).abs() < 16) c[1] = 0;
          }
        }
        booms.add(_Boom(m.tx, m.ty, 0));
      }
    }
    missiles.removeWhere((m) => !m.alive);
    for (final b in booms) {
      b.t++;
    }
    booms.removeWhere((b) => b.t > 26);
    if (cities.every((c) => c[1] <= 0)) {
      end('所有城市都被摧毁了！');
      return;
    }
    if (spawnLeft == 0 && missiles.isEmpty) {
      _nextWave();
    }
    setState(() {});
  }

  void _tap(Offset p) {
    if (ammo <= 0) return;
    ammo--;
    booms.add(_Boom(p.dx, p.dy, 0));
    for (final m in missiles) {
      if (!m.alive) continue;
      final dx = m.x - p.dx, dy = m.y - p.dy;
      if (dx * dx + dy * dy < 34 * 34) {
        m.alive = false;
        score += 10;
        booms.add(_Boom(m.x, m.y, 4));
      }
    }
    missiles.removeWhere((m) => !m.alive);
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF020617), Color(0xFF1E1B4B), Color(0xFF312E81)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 40; i++) {
      final x = (i * 73.3 + 11) % W;
      final y = (i * 41.7 + 5) % 380;
      dCircle(cv, Offset(x, y), i % 5 == 0 ? 1.4 : 0.9, const Color(0x88FFFFFF));
    }
    // 地面
    dRect(cv, const Rect.fromLTWH(0, 532, W, 28), const Color(0xFF14532D));
    // 城市
    for (final c in cities) {
      final x = c[0];
      if (c[1] > 0) {
        dRect(cv, Rect.fromLTWH(x - 20, CY, 12, 26), const Color(0xFF94A3B8));
        dRect(cv, Rect.fromLTWH(x - 6, CY - 12, 14, 38), const Color(0xFFCBD5E1));
        dRect(cv, Rect.fromLTWH(x + 9, CY + 4, 11, 22), const Color(0xFF94A3B8));
        for (int k = 0; k < 3; k++) {
          dRect(cv, Rect.fromLTWH(x - 4, CY - 8 + k * 10, 4, 4), const Color(0xFFFDE047));
        }
        dRect(cv, Rect.fromLTWH(x - 15, CY + 8, 3, 4), const Color(0xFFFDE047));
      } else {
        dRect(cv, Rect.fromLTWH(x - 18, CY + 14, 36, 12), const Color(0xFF475569), 2);
        dCircle(cv, Offset(x - 6, CY + 10), 6, const Color(0xFF1F2937));
        dCircle(cv, Offset(x + 8, CY + 12), 5, const Color(0xFF1F2937));
      }
    }
    // 导弹
    for (final m in missiles) {
      dLine(cv, Offset(m.sx, m.sy), Offset(m.x, m.y), const Color(0x55F87171), 2);
      dCircle(cv, Offset(m.x, m.y), 4, const Color(0xFFF87171));
      dCircle(cv, Offset(m.x, m.y), 2, const Color(0xFFFFE4E6));
    }
    // 爆炸
    for (final b in booms) {
      final k = (b.t / 26).clamp(0.0, 1.0);
      final r = 8 + 30 * k;
      if (b.t < 14) {
        dCircle(cv, Offset(b.x, b.y), r, Color.fromRGBO(251, 146, 60, 0.75 * (1 - k)));
        dCircle(cv, Offset(b.x, b.y), r * 0.55, Color.fromRGBO(254, 240, 138, 0.9 * (1 - k)));
      }
      cv.drawCircle(Offset(b.x, b.y), r + 4, pStroke(Color.fromRGBO(253, 224, 71, (1 - k) * 0.8), 2));
    }
    // HUD
    dText(cv, '🚀 ×$ammo', const Offset(14, 26), 16, const Color(0xFFFDE68A), w: FontWeight.bold);
    dText(cv, '第 $wave 波', const Offset(W - 14, 26), 15, const Color(0xFFE0E7FF), w: FontWeight.bold, align: 2);
  }
}

// ============================================================
// 8. 登月舱
// ============================================================
class LanderGame extends ArcadeGame {
  const LanderGame({super.key});
  @override
  ArcadeState<LanderGame> createState() => _LanderState();
}

class _LanderState extends ArcadeState<LanderGame> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  final Set<int> lIds = {}, rIds = {}, tIds = {};
  List<double> ty = [];
  final List<List<double>> pads = [];
  double x = 60, y = 60, vx = -0.5, vy = 0.2, ang = 0, fuel = 100, grav = 0.05;
  int lives = 3, phase = 0, pt = 0, level = 1;
  bool flaming = false;
  String msg = '';

  @override
  String get id => 'lander';
  @override
  String get title => '登月舱';
  @override
  String get hint => '左下角按住左转、右下角按住右转、其余区域按住喷射；慢速平稳落在黄色停机坪上';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    lives = 3;
    level = 1;
    grav = 0.05;
    _terrain();
    _place();
  }

  void _terrain() {
    const n = 18;
    ty = List.generate(n, (i) => 430 + rnd.nextDouble() * 80);
    pads.clear();
    for (int k = 0; k < 2; k++) {
      final p = 3 + rnd.nextInt(n - 8) + k * 3;
      final i = p.clamp(2, n - 5);
      final h = 400 + rnd.nextDouble() * 50;
      ty[i] = h;
      ty[i + 1] = h;
      ty[i + 2] = h;
      pads.add([i * (W + 60) / (n - 1) - 30, (i + 2) * (W + 60) / (n - 1) - 30, k == 0 ? 2.0 : 3.0]);
    }
    pads.sort((a, b) => a[0].compareTo(b[0]));
  }

  double _gy(double wx) {
    final step = (W + 60) / (ty.length - 1);
    final f = ((wx + 30) / step).clamp(0.0, ty.length - 1.001);
    final i = f.floor();
    final t = f - i;
    return ty[i] * (1 - t) + ty[i + 1] * t;
  }

  void _place() {
    x = 50 + rnd.nextDouble() * 260;
    y = 56;
    vx = (rnd.nextDouble() - 0.5) * 1.2;
    vy = 0.2;
    ang = (rnd.nextDouble() - 0.5) * 0.5;
    fuel = 100;
    phase = 0;
    pt = 0;
    flaming = false;
  }

  void _nextLevel() {
    level++;
    grav = math.min(0.085, grav + 0.004);
    _terrain();
    _place();
  }

  @override
  void step() {
    if (phase == 1) {
      pt--;
      if (pt <= 0) _nextLevel();
      setState(() {});
      return;
    }
    if (phase == 2) {
      pt--;
      if (pt <= 0) _place();
      setState(() {});
      return;
    }
    final l = lIds.isNotEmpty, r = rIds.isNotEmpty, th = tIds.isNotEmpty && fuel > 0;
    if (l) ang -= 0.055;
    if (r) ang += 0.055;
    flaming = th;
    if (th) {
      vx += math.sin(ang) * 0.10;
      vy -= math.cos(ang) * 0.10;
      fuel = math.max(0, fuel - 0.2);
    }
    vy += grav;
    vx *= 0.999;
    vy *= 0.999;
    x += vx;
    y += vy;
    if (x < 0) x += W;
    if (x > W) x -= W;
    if (y < 24) {
      y = 24;
      if (vy < 0) vy = 0;
    }
    final fx = x - math.sin(ang) * 15;
    final fy = y + math.cos(ang) * 15;
    final g = _gy(fx);
    if (fy >= g && phase == 0) {
      final sp = math.sqrt(vx * vx + vy * vy);
      final na = ((ang + math.pi) % (2 * math.pi) - math.pi).abs();
      List<double>? pad;
      for (final p in pads) {
        if (fx >= p[0] && fx <= p[1]) pad = p;
      }
      if (pad != null && sp < 1.9 && na < 0.3) {
        score += (40 * pad[2]).round();
        msg = '完美着陆 ×${pad[2].toInt()}';
        phase = 1;
        pt = 55;
      } else {
        lives--;
        if (lives <= 0) {
          end(pad == null ? '偏离停机坪坠毁了！' : '坠毁了！');
          return;
        }
        msg = pad == null ? '没落在停机坪上！' : '下降太快或机身不稳！';
        phase = 2;
        pt = 55;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    void down(int id, Offset p) {
      if (p.dy > H - 112 && p.dx < 96) {
        lIds.add(id);
      } else if (p.dy > H - 112 && p.dx > W - 96) {
        rIds.add(id);
      } else {
        tIds.add(id);
      }
    }

    void up(int id, Offset p) {
      lIds.remove(id);
      rIds.remove(id);
      tIds.remove(id);
    }

    return _stage(W, H, _paint, onDown: down, onMove: (id, p) {
      lIds.remove(id);
      rIds.remove(id);
      tIds.remove(id);
      down(id, p);
    }, onUp: up);
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF020617), Color(0xFF0F172A), Color(0xFF1E293B)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 36; i++) {
      final sx = (i * 97.1 + 13) % W;
      final sy = (i * 53.3 + 7) % 400;
      dCircle(cv, Offset(sx, sy), i % 4 == 0 ? 1.5 : 0.9, const Color(0xBBFFFFFF));
    }
    // 地形
    final path = Path()..moveTo(-30, H);
    const step = (W + 60) / 17;
    for (int i = 0; i < ty.length; i++) {
      path.lineTo(i * step - 30, ty[i]);
    }
    path.lineTo(W + 30, H);
    path.close();
    cv.drawPath(path, pFill(const Color(0xFF64748B)));
    final line = Path();
    for (int i = 0; i < ty.length; i++) {
      if (i == 0) {
        line.moveTo(i * step - 30, ty[i]);
      } else {
        line.lineTo(i * step - 30, ty[i]);
      }
    }
    cv.drawPath(line, pStroke(const Color(0xFFCBD5E1), 2));
    // 停机坪
    for (final p in pads) {
      final y0 = _gy((p[0] + p[1]) / 2);
      dLine(cv, Offset(p[0] + 6, y0), Offset(p[1] - 6, y0), const Color(0xFFFACC15), 5);
      dText(cv, '×${p[2].toInt()}', Offset((p[0] + p[1]) / 2, y0 + 16), 13, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
    }
    // 登月舱
    cv.save();
    cv.translate(x, y);
    cv.rotate(ang);
    if (flaming) {
      final fl = Path()
        ..moveTo(-5, 10)
        ..lineTo(0, 24 + 4 * math.sin(DateTime.now().millisecond / 30.0))
        ..lineTo(5, 10)
        ..close();
      cv.drawPath(fl, pFill(const Color(0xFFF59E0B)));
      final fl2 = Path()
        ..moveTo(-2.5, 10)
        ..lineTo(0, 18)
        ..lineTo(2.5, 10)
        ..close();
      cv.drawPath(fl2, pFill(const Color(0xFFFDE047)));
    }
    final body = Path()
      ..moveTo(0, -12)
      ..lineTo(10, 9)
      ..lineTo(-10, 9)
      ..close();
    cv.drawPath(body, pFill(const Color(0xFFE2E8F0)));
    dCircle(cv, const Offset(0, -1), 4.5, const Color(0xFF0EA5E9));
    dLine(cv, const Offset(-7, 9), const Offset(-12, 15), const Color(0xFF94A3B8), 2.5);
    dLine(cv, const Offset(7, 9), const Offset(12, 15), const Color(0xFF94A3B8), 2.5);
    dRect(cv, const Rect.fromLTWH(-4, 9, 8, 4), const Color(0xFF475569), 1);
    cv.restore();
    // HUD
    dRect(cv, const Rect.fromLTWH(14, 16, 130, 12), const Color(0x44FFFFFF), 6);
    dRect(cv, Rect.fromLTWH(14, 16, 130 * (fuel / 100).clamp(0.0, 1.0), 12),
        fuel > 25 ? const Color(0xFF22D3EE) : const Color(0xFFEF4444), 6);
    dText(cv, '燃料', const Offset(150, 22), 12, const Color(0xFFCBD5E1));
    final sp = math.sqrt(vx * vx + vy * vy);
    dText(cv, '速度 ${sp.toStringAsFixed(1)}', const Offset(W - 14, 22), 14, sp < 1.9 ? const Color(0xFF4ADE80) : const Color(0xFFF87171), w: FontWeight.bold, align: 2);
    dText(cv, '❤' * math.max(0, lives), const Offset(14, 44), 16, const Color(0xFFF87171), w: FontWeight.bold);
    dText(cv, msg, const Offset(W / 2, 62), 14, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
    // 按钮
    final lb = lIds.isNotEmpty, rb = rIds.isNotEmpty, tb = tIds.isNotEmpty;
    dRect(cv, const Rect.fromLTWH(10, H - 100, 86, 86), lb ? const Color(0x883B82F6) : const Color(0x333B82F6), 43);
    dText(cv, '◀', const Offset(53, H - 57), 34, Colors.white, w: FontWeight.bold, align: 1);
    dRect(cv, const Rect.fromLTWH(W - 96, H - 100, 86, 86), rb ? const Color(0x883B82F6) : const Color(0x333B82F6), 43);
    dText(cv, '▶', const Offset(W - 53, H - 57), 34, Colors.white, w: FontWeight.bold, align: 1);
    dRect(cv, Rect.fromLTWH(W / 2 - 56, H - 92, 112, 70), tb ? const Color(0x88F97316) : const Color(0x33F97316), 20);
    dText(cv, '喷射', const Offset(W / 2, H - 57), 18, Colors.white, w: FontWeight.bold, align: 1);
  }
}
