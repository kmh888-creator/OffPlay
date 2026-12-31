import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// v1.4.0 新增双人同屏游戏（10 款）
// 同一台设备上两人对战，全部支持双人多指同时操作。
// ============================================================

const Color _cBg = Color(0xFF0B1220);
const Color _cP1 = Color(0xFF38BDF8);
const Color _cP2 = Color(0xFFFB923C);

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

/// 双摇杆输入：按下的半屏决定归属玩家，拖动向量即方向。
class _Sticks {
  final Map<int, int> owner = {};
  final Map<int, Offset> org = {};
  final Map<int, Offset> cur = {};
  static const int modeSide = 0; // 左半屏 P1 / 右半屏 P2
  static const int modeQuad = 1; // 四角区域：左下 P1 / 右下 P2（仅底部区域有效）
  int mode;
  double splitY;
  _Sticks({this.mode = 0, this.splitY = 0});

  int _who(Offset p) {
    if (mode == modeSide) return p.dx < 180 ? 1 : 2;
    if (p.dy < splitY) return 0;
    return p.dx < 180 ? 1 : 2;
  }

  void down(int id, Offset p) {
    final w = _who(p);
    if (w == 0) return;
    owner[id] = w;
    org[id] = p;
    cur[id] = p;
  }

  void move(int id, Offset p) {
    if (!owner.containsKey(id)) return;
    cur[id] = p;
  }

  void up(int id) {
    owner.remove(id);
    org.remove(id);
    cur.remove(id);
  }

  Offset dir(int who) {
    Offset d = Offset.zero;
    for (final e in owner.entries) {
      if (e.value != who) continue;
      final v = (cur[e.key]! - org[e.key]!) / 32;
      final l = v.distance;
      d += l > 1 ? v / l : v;
    }
    final l = d.distance;
    return l > 1 ? d / l : d;
  }

  Offset knob(int who, Offset fallback) {
    for (final e in owner.entries) {
      if (e.value == who) return cur[e.key]!;
    }
    return fallback;
  }

  bool active(int who) => owner.values.contains(who);
}

// ============================================================
// 1. 双人相扑
// ============================================================
class Sumo2Game extends ArcadeGame {
  const Sumo2Game({super.key});
  @override
  ArcadeState<Sumo2Game> createState() => _Sumo2State();
}

class _Sumo2State extends ArcadeState<Sumo2Game> {
  static const double W = 360, H = 600, CX = 180, CY = 262, R = 136, PR = 22;
  final _Sticks sticks = _Sticks(mode: _Sticks.modeQuad, splitY: 450);
  Offset p1 = const Offset(CX - 46, CY), p2 = const Offset(CX + 46, CY);
  Offset v1 = Offset.zero, v2 = Offset.zero;
  int w1 = 0, w2 = 0, pause = 0, flash = 0;

  @override
  String get id => 'p2_sumo';
  @override
  String get title => '双人相扑';
  @override
  String get hint => '左下方摇杆控制玩家1、右下方摇杆控制玩家2：把对手顶出圆形土台，三局两胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $w1 : $w2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    sticks.owner.clear();
    sticks.org.clear();
    sticks.cur.clear();
    p1 = const Offset(CX - 46, CY);
    p2 = const Offset(CX + 46, CY);
    v1 = Offset.zero;
    v2 = Offset.zero;
    w1 = 0;
    w2 = 0;
    pause = 0;
    flash = 0;
  }

  void _roundEnd(int winner) {
    if (winner == 1) {
      w1++;
    } else {
      w2++;
    }
    flash = 8;
    if (w1 >= 2) {
      end('玩家 1 获胜');
      return;
    }
    if (w2 >= 2) {
      end('玩家 2 获胜');
      return;
    }
    pause = 45;
  }

  @override
  void step() {
    if (flash > 0) flash--;
    if (pause > 0) {
      pause--;
      if (pause == 0) {
        p1 = const Offset(CX - 46, CY);
        p2 = const Offset(CX + 46, CY);
        v1 = Offset.zero;
        v2 = Offset.zero;
      }
      setState(() {});
      return;
    }
    v1 = (v1 + sticks.dir(1) * 0.3) * 0.945;
    v2 = (v2 + sticks.dir(2) * 0.3) * 0.945;
    p1 += v1;
    p2 += v2;
    // 碰撞
    final d = p2 - p1;
    final dist = d.distance;
    if (dist > 0.01 && dist < PR * 2) {
      final n = d / dist;
      final push = (PR * 2 - dist) / 2;
      p1 -= n * push;
      p2 += n * push;
      final rv = (v2 - v1).dx * n.dx + (v2 - v1).dy * n.dy;
      if (rv < 0) {
        v1 += n * (rv * 0.95);
        v2 -= n * (rv * 0.95);
      }
    }
    if ((p1 - const Offset(CX, CY)).distance > R) {
      _roundEnd(2);
      setState(() {});
      return;
    }
    if ((p2 - const Offset(CX, CY)).distance > R) {
      _roundEnd(1);
      setState(() {});
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: sticks.down, onMove: sticks.move, onUp: (id, p) => sticks.up(id));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    // 土台
    dCircle(cv, const Offset(CX, CY + 4), R + 8, const Color(0x66000000));
    dCircle(cv, const Offset(CX, CY), R + 5, const Color(0xFFB45309));
    dCircle(cv, const Offset(CX, CY), R, const Color(0xFFFDE68A));
    cv.drawCircle(const Offset(CX, CY), R, pStroke(const Color(0xFF92400E), 5));
    dLine(cv, const Offset(CX - 26, CY), const Offset(CX + 26, CY), const Color(0xFF92400E), 4);
    dCircle(cv, const Offset(CX, CY), 7, const Color(0xFF92400E));
    _sumo(cv, p1, _cP1, 1);
    _sumo(cv, p2, _cP2, -1);
    // 摇杆
    _stick(cv, const Offset(74, 524), sticks.active(1) ? sticks.knob(1, const Offset(74, 524)) : const Offset(74, 524), _cP1);
    _stick(cv, const Offset(286, 524), sticks.active(2) ? sticks.knob(2, const Offset(286, 524)) : const Offset(286, 524), _cP2);
    dText(cv, '玩家1', const Offset(74, 586), 13, _cP1, w: FontWeight.bold, align: 1);
    dText(cv, '玩家2', const Offset(286, 586), 13, _cP2, w: FontWeight.bold, align: 1);
    // 比分
    dText(cv, '玩家1  $w1', const Offset(18, 34), 17, _cP1, w: FontWeight.bold);
    dText(cv, '$w2  玩家2', const Offset(W - 18, 34), 17, _cP2, w: FontWeight.bold, align: 2);
    dText(cv, pause > 0 ? '准备下一局…' : '三局两胜', const Offset(W / 2, 34), 14, const Color(0xFFCBD5E1), align: 1);
  }

  void _sumo(Canvas cv, Offset p, Color col, int dir) {
    dCircle(cv, p + const Offset(0, 14), 20, const Color(0x55000000));
    dCircle(cv, p, PR, col);
    dRect(cv, Rect.fromCenter(center: p + const Offset(0, 6), width: 36, height: 9), const Color(0xFF1E293B), 4);
    dCircle(cv, p + Offset(-7 * dir - 1, -6), 3.4, Colors.white);
    dCircle(cv, p + Offset(7 * dir + 1, -6), 3.4, Colors.white);
    dCircle(cv, p + Offset(-7 * dir - 1, -6), 1.8, Colors.black);
    dCircle(cv, p + Offset(7 * dir + 1, -6), 1.8, Colors.black);
    dLine(cv, p + const Offset(-5, 2), p + const Offset(5, 2), const Color(0xFF1E293B), 2);
  }

  void _stick(Canvas cv, Offset base, Offset knob, Color col) {
    dCircle(cv, base, 52, const Color(0x22FFFFFF));
    cv.drawCircle(base, 52, pStroke(col.withValues(alpha: 0.6), 3));
    final v = knob - base;
    final d = v.distance;
    final k = d > 38 ? base + v / d * 38 : knob;
    dCircle(cv, k, 22, col.withValues(alpha: 0.85));
  }
}

// ============================================================
// 2. 双人打砖块
// ============================================================
class _BField {
  static const double FW = 360, FH = 300;
  final math.Random rnd;
  final List<List<bool>> bricks = List.generate(4, (_) => List<bool>.filled(7, true));
  double px = 180, tx = 180, bx = 180, by = 150, vx = 1.6, vy = 2.9;
  int bricksHits = 0, missed = 0;
  _BField(this.rnd);

  bool get cleared => bricks.every((r) => r.every((b) => !b));

  void serve(int dir) {
    bx = 180;
    by = 150;
    vx = (rnd.nextDouble() - 0.5) * 3.2;
    vy = dir * 2.9;
  }

  void step() {
    px += clampD(tx - px, -10, 10);
    px = clampD(px, 30, FW - 30);
    bx += vx;
    by += vy;
    if (bx < 6) {
      bx = 6;
      vx = vx.abs();
    }
    if (bx > FW - 6) {
      bx = FW - 6;
      vx = -vx.abs();
    }
    if (by < 6) {
      by = 6;
      vy = vy.abs();
    }
    if (vy > 0 && by + 6 >= 270 && by < 288 && (bx - px).abs() < 36) {
      by = 270 - 6;
      vy = -vy.abs();
      vx = (bx - px) / 36 * 3.4;
    }
    if (by > FH + 14) {
      missed++;
      serve(-1);
    }
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 7; c++) {
        if (!bricks[r][c]) continue;
        final l = 19 + c * 46.0, t = 36 + r * 19.0;
        if (bx + 6 > l && bx - 6 < l + 44 && by + 6 > t && by - 6 < t + 15) {
          bricks[r][c] = false;
          bricksHits++;
          if ((by - (t + 7.5)).abs() > (bx - (l + 22)).abs()) {
            vy = -vy;
          } else {
            vx = -vx;
          }
          return;
        }
      }
    }
  }

  void paint(Canvas cv, double y0, Color tint) {
    cv.save();
    cv.translate(0, y0);
    dRect(cv, const Rect.fromLTWH(0, 0, FW, FH), tint);
    const colors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF22C55E), Color(0xFF3B82F6)];
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 7; c++) {
        if (!bricks[r][c]) continue;
        dRect(cv, Rect.fromLTWH(19 + c * 46.0, 36 + r * 19.0, 44, 15), colors[r], 4);
        dRect(cv, Rect.fromLTWH(21 + c * 46.0, 38 + r * 19.0, 40, 4), const Color(0x44FFFFFF), 2);
      }
    }
    dRect(cv, Rect.fromLTWH(px - 30, 270, 60, 10), tint == const Color(0xFF0F2A44) ? _cP1 : _cP2, 5);
    dCircle(cv, Offset(bx, by), 6, Colors.white);
    cv.restore();
  }
}

class Breakout2Game extends ArcadeGame {
  const Breakout2Game({super.key});
  @override
  ArcadeState<Breakout2Game> createState() => _B2State();
}

class _B2State extends ArcadeState<Breakout2Game> {
  static const double W = 360, H = 600;
  final math.Random rnd = math.Random();
  late _BField f1, f2;
  int s1 = 0, s2 = 0;

  @override
  String get id => 'p2_breakout';
  @override
  String get title => '双人打砖块';
  @override
  String get hint => '上下分屏各自为战：在自己的半屏左右拖动球拍，先清空自己砖块的一方获胜（漏球对手 +1 分，先到 3 分也胜）';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $s1 : $s2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    f1 = _BField(rnd);
    f2 = _BField(rnd);
    f1.serve(1);
    f2.serve(1);
    s1 = 0;
    s2 = 0;
  }

  @override
  void step() {
    final m1 = f1.missed;
    final m2 = f2.missed;
    f1.step();
    f2.step();
    if (f1.missed > m1) {
      s2++;
      score = s1 * 10;
    }
    if (f2.missed > m2) {
      s1++;
      score = s1 * 10;
    }
    if (f1.cleared) {
      end('玩家 1 清空砖块获胜！');
      return;
    }
    if (f2.cleared) {
      end('玩家 2 清空砖块获胜！');
      return;
    }
    if (s1 >= 3) {
      end('玩家 1 获胜');
      return;
    }
    if (s2 >= 3) {
      end('玩家 2 获胜');
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (p.dy < 300) {
        f1.tx = p.dx;
      } else {
        f2.tx = p.dx;
      }
    }, onMove: (id, p) {
      if (p.dy < 300) {
        f1.tx = p.dx;
      } else {
        f2.tx = p.dx;
      }
    });
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    f1.paint(cv, 0, const Color(0xFF0F2A44));
    f2.paint(cv, 300, const Color(0xFF3A2210));
    dRect(cv, const Rect.fromLTWH(0, 298, W, 4), const Color(0xFF0B1220));
    dText(cv, '玩家1  $s1', const Offset(12, 16), 15, _cP1, w: FontWeight.bold);
    dText(cv, '玩家2  $s2', const Offset(12, 318), 15, _cP2, w: FontWeight.bold);
  }
}

// ============================================================
// 3. 双人抢金币
// ============================================================
class Collect2Game extends ArcadeGame {
  const Collect2Game({super.key});
  @override
  ArcadeState<Collect2Game> createState() => _Collect2State();
}

class _Collect2State extends ArcadeState<Collect2Game> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  final _Sticks sticks = _Sticks(mode: _Sticks.modeQuad, splitY: 400);
  Offset p1 = const Offset(90, 260), p2 = const Offset(270, 260);
  Offset v1 = Offset.zero, v2 = Offset.zero;
  final List<Offset> coins = [];
  int s1 = 0, s2 = 0, left = 1875, spawn = 0, flash = 0;

  @override
  String get id => 'p2_collect';
  @override
  String get title => '双人抢金币';
  @override
  String get hint => '左下摇杆控制玩家1、右下摇杆控制玩家2，30 秒内抢到更多金币的人获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $s1 : $s2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    sticks.owner.clear();
    orgClear();
    p1 = const Offset(90, 260);
    p2 = const Offset(270, 260);
    v1 = Offset.zero;
    v2 = Offset.zero;
    coins.clear();
    s1 = 0;
    s2 = 0;
    left = 1875;
    spawn = 0;
    flash = 0;
    for (int i = 0; i < 3; i++) {
      _spawnCoin();
    }
  }

  void orgClear() {
    sticks.org.clear();
    sticks.cur.clear();
  }

  void _spawnCoin() {
    for (int i = 0; i < 20; i++) {
      final c = Offset(36 + rnd.nextDouble() * (W - 72), 90 + rnd.nextDouble() * 290);
      if (coins.every((o) => (o - c).distance > 40) && (c - p1).distance > 30 && (c - p2).distance > 30) {
        coins.add(c);
        return;
      }
    }
  }

  @override
  void step() {
    left--;
    if (flash > 0) flash--;
    v1 = (v1 + sticks.dir(1) * 0.55) * 0.9;
    v2 = (v2 + sticks.dir(2) * 0.55) * 0.9;
    p1 += v1;
    p2 += v2;
    p1 = Offset(clampD(p1.dx, 24, W - 24), clampD(p1.dy, 70, H - 150));
    p2 = Offset(clampD(p2.dx, 24, W - 24), clampD(p2.dy, 70, H - 150));
    spawn--;
    if (spawn <= 0) {
      spawn = 36;
      if (coins.length < 5) _spawnCoin();
    }
    for (final c in List.of(coins)) {
      if ((c - p1).distance < 24) {
        s1++;
        coins.remove(c);
        flash = 3;
      } else if ((c - p2).distance < 24) {
        s2++;
        coins.remove(c);
        flash = 3;
      }
    }
    if (coins.length < 2 && spawn > 12) spawn = 12;
    score = s1;
    if (left <= 0) {
      end(s1 == s2 ? '平局！' : (s1 > s2 ? '玩家 1 获胜' : '玩家 2 获胜'));
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: sticks.down, onMove: sticks.move, onUp: (id, p) => sticks.up(id));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    for (int i = 0; i < 40; i++) {
      dCircle(cv, Offset((i * 71.3) % W, (i * 97.7) % 460), 1.4, const Color(0x22FFFFFF));
    }
    dRect(cv, const Rect.fromLTWH(0, 460, W, 100), const Color(0xFF111C33));
    for (final c in coins) {
      dCircle(cv, c, 15, const Color(0x33FFD54F));
      dEmoji(cv, '🪙', c, 28);
    }
    _player(cv, p1, _cP1, '1');
    _player(cv, p2, _cP2, '2');
    _stick(cv, const Offset(74, 504), sticks.active(1) ? sticks.knob(1, const Offset(74, 504)) : const Offset(74, 504), _cP1);
    _stick(cv, const Offset(286, 504), sticks.active(2) ? sticks.knob(2, const Offset(286, 504)) : const Offset(286, 504), _cP2);
    dText(cv, '$s1', const Offset(20, 34), 30, _cP1, w: FontWeight.bold);
    dText(cv, '$s2', const Offset(W - 20, 34), 30, _cP2, w: FontWeight.bold, align: 2);
    dText(cv, '⏱ ${(left / 62.5).ceil()}s', const Offset(W / 2, 32), 18, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
  }

  void _player(Canvas cv, Offset p, Color col, String n) {
    dCircle(cv, p + const Offset(0, 16), 20, const Color(0x55000000));
    dCircle(cv, p, 22, col);
    dCircle(cv, p + const Offset(-7, -5), 4.5, Colors.white);
    dCircle(cv, p + const Offset(7, -5), 4.5, Colors.white);
    dCircle(cv, p + const Offset(-6, -4), 2.2, Colors.black);
    dCircle(cv, p + const Offset(8, -4), 2.2, Colors.black);
    dText(cv, n, p + const Offset(0, 9), 12, Colors.white, w: FontWeight.bold, align: 1);
  }

  void _stick(Canvas cv, Offset base, Offset knob, Color col) {
    dCircle(cv, base, 46, const Color(0x22FFFFFF));
    cv.drawCircle(base, 46, pStroke(col.withValues(alpha: 0.6), 3));
    final v = knob - base;
    final d = v.distance;
    final k = d > 34 ? base + v / d * 34 : knob;
    dCircle(cv, k, 20, col.withValues(alpha: 0.85));
  }
}

// ============================================================
// 4. 双人点点围地（Dots and Boxes）
// ============================================================
class Dots2Game extends ArcadeGame {
  const Dots2Game({super.key});
  @override
  ArcadeState<Dots2Game> createState() => _Dots2State();
}

class _Dots2State extends ArcadeState<Dots2Game> {
  static const double W = 360, H = 560, DX = 60, DY = 50, OX = 60, OY = 104;
  static const int NC = 5, NR = 7; // 点阵 5 列 × 7 行，盒子 4 × 6
  late List<List<int>> he; // [NR][NC-1]
  late List<List<int>> ve; // [NR-1][NC]
  late List<List<int>> box; // [NR-1][NC-1]
  int turn = 1, s1 = 0, s2 = 0;

  @override
  String get id => 'p2_dots';
  @override
  String get title => '双人点点围地';
  @override
  String get hint => '轮流点击两点之间的线：谁画完一个格子的第四条边，格子就归谁并继续再画一次，格子多者获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $s1 格 : 玩家2 $s2 格';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    he = List.generate(NR, (_) => List.filled(NC - 1, 0));
    ve = List.generate(NR - 1, (_) => List.filled(NC, 0));
    box = List.generate(NR - 1, (_) => List.filled(NC - 1, 0));
    turn = 1;
    s1 = 0;
    s2 = 0;
  }

  double _d2seg(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final l2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (l2 < 0.01) return (p - a).distance;
    double t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) / l2;
    t = t.clamp(0.0, 1.0);
    return (p - Offset(a.dx + ab.dx * t, a.dy + ab.dy * t)).distance;
  }

  Offset _pt(int c, int r) => Offset(OX + c * DX, OY + r * DY);

  void _tap(Offset p) {
    if (over) return;
    double best = 17;
    int kind = 0, br = -1, bc = -1;
    for (int r = 0; r < NR; r++) {
      for (int c = 0; c < NC - 1; c++) {
        if (he[r][c] != 0) continue;
        final d = _d2seg(p, _pt(c, r), _pt(c + 1, r));
        if (d < best) {
          best = d;
          kind = 1;
          br = r;
          bc = c;
        }
      }
    }
    for (int r = 0; r < NR - 1; r++) {
      for (int c = 0; c < NC; c++) {
        if (ve[r][c] != 0) continue;
        final d = _d2seg(p, _pt(c, r), _pt(c, r + 1));
        if (d < best) {
          best = d;
          kind = 2;
          br = r;
          bc = c;
        }
      }
    }
    if (kind == 0) return;
    if (kind == 1) {
      he[br][bc] = turn;
    } else {
      ve[br][bc] = turn;
    }
    int gained = 0;
    for (int r = 0; r < NR - 1; r++) {
      for (int c = 0; c < NC - 1; c++) {
        if (box[r][c] != 0) continue;
        if (he[r][c] != 0 && he[r + 1][c] != 0 && ve[r][c] != 0 && ve[r][c + 1] != 0) {
          box[r][c] = turn;
          gained++;
          if (turn == 1) {
            s1++;
          } else {
            s2++;
          }
        }
      }
    }
    score = turn == 1 ? s1 : s2;
    if (gained == 0) turn = 3 - turn;
    final done = he.every((r) => r.every((v) => v != 0)) && ve.every((r) => r.every((v) => v != 0));
    if (done) {
      setState(() {});
      end(s1 == s2 ? '平局！' : (s1 > s2 ? '玩家 1 获胜' : '玩家 2 获胜'));
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFFF8FAFC)));
    // 盒子
    for (int r = 0; r < NR - 1; r++) {
      for (int c = 0; c < NC - 1; c++) {
        if (box[r][c] == 0) continue;
        final col = box[r][c] == 1 ? _cP1 : _cP2;
        dRect(cv, Rect.fromLTWH(OX + c * DX + 3, OY + r * DY + 3, DX - 6, DY - 6), col.withValues(alpha: 0.32), 6);
        dText(cv, box[r][c] == 1 ? '1' : '2', Offset(OX + c * DX + DX / 2, OY + r * DY + DY / 2), 16, col, w: FontWeight.bold, align: 1);
      }
    }
    // 线
    for (int r = 0; r < NR; r++) {
      for (int c = 0; c < NC - 1; c++) {
        final o = he[r][c];
        if (o == 0) {
          dLine(cv, _pt(c, r) + const Offset(6, 0), _pt(c + 1, r) - const Offset(6, 0), const Color(0x22000000), 1.5);
        } else {
          dLine(cv, _pt(c, r), _pt(c + 1, r), o == 1 ? _cP1 : _cP2, 5);
        }
      }
    }
    for (int r = 0; r < NR - 1; r++) {
      for (int c = 0; c < NC; c++) {
        final o = ve[r][c];
        if (o == 0) {
          dLine(cv, _pt(c, r) + const Offset(0, 6), _pt(c, r + 1) - const Offset(0, 6), const Color(0x22000000), 1.5);
        } else {
          dLine(cv, _pt(c, r), _pt(c, r + 1), o == 1 ? _cP1 : _cP2, 5);
        }
      }
    }
    for (int r = 0; r < NR; r++) {
      for (int c = 0; c < NC; c++) {
        dCircle(cv, _pt(c, r), 4.5, const Color(0xFF111827));
      }
    }
    // HUD
    final tc = turn == 1 ? _cP1 : _cP2;
    dRect(cv, const Rect.fromLTWH(16, 20, 160, 44), tc.withValues(alpha: 0.16), 12);
    dText(cv, '玩家1  $s1', const Offset(26, 42), 17, _cP1, w: FontWeight.bold);
    dRect(cv, const Rect.fromLTWH(W - 176, 20, 160, 44), tc.withValues(alpha: 0.16), 12);
    dText(cv, '玩家2  $s2', const Offset(W - 26, 42), 17, _cP2, w: FontWeight.bold, align: 2);
    dText(cv, '轮到 ${turn == 1 ? '玩家1（蓝）' : '玩家2（橙）'} 画线', const Offset(W / 2, 76), 13, tc, w: FontWeight.bold, align: 1);
    dText(cv, '画完一个格子的第四条边可以继续画', const Offset(W / 2, 530), 12, const Color(0xFF64748B), align: 1);
  }
}

// ============================================================
// 5. 双人投篮对决
// ============================================================
class _BaskP {
  double meter = 0;
  int dir = 1, anim = 0, pts = 0, flash = 0;
  bool made = false;
  int score = 0;
}

class Basket2Game extends ArcadeGame {
  const Basket2Game({super.key});
  @override
  ArcadeState<Basket2Game> createState() => _Bask2State();
}

class _Bask2State extends ArcadeState<Basket2Game> {
  static const double W = 360, H = 600;
  final _BaskP p1 = _BaskP(), p2 = _BaskP();

  @override
  String get id => 'p2_basketball';
  @override
  String get title => '双人投篮对决';
  @override
  String get hint => '上下半屏各一人：点自己半屏让力量条停在绿色区域出手，区域越窄得分越高，先到 15 分获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 ${p1.score} : ${p2.score} 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    for (final p in [p1, p2]) {
      p.meter = 0;
      p.dir = 1;
      p.anim = 0;
      p.pts = 0;
      p.flash = 0;
      p.made = false;
      p.score = 0;
    }
  }

  void _shoot(_BaskP p) {
    if (p.anim > 0) return;
    final v = p.meter;
    if (v >= 0.70 && v <= 0.88) {
      p.made = true;
      p.pts = (v >= 0.76 && v <= 0.82) ? 3 : 2;
      p.score += p.pts;
      p.anim = 28;
    } else {
      p.made = false;
      p.anim = 20;
    }
    p.flash = 8;
  }

  @override
  void step() {
    bool changed = false;
    for (final p in [p1, p2]) {
      if (p.anim > 0) {
        p.anim--;
        changed = true;
      } else {
        p.meter += 0.016 * p.dir;
        if (p.meter >= 1) {
          p.meter = 1;
          p.dir = -1;
        }
        if (p.meter <= 0) {
          p.meter = 0;
          p.dir = 1;
        }
        changed = true;
      }
      if (p.flash > 0) {
        p.flash--;
        changed = true;
      }
    }
    if (p1.score >= 15) {
      end('玩家 1 获胜');
      return;
    }
    if (p2.score >= 15) {
      end('玩家 2 获胜');
      return;
    }
    if (changed) setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (p.dy < 300) {
        _shoot(p1);
      } else {
        _shoot(p2);
      }
      setState(() {});
    });
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    _half(cv, 0, p1, _cP1, const Color(0xFF0F2A44), '玩家1');
    _half(cv, 300, p2, _cP2, const Color(0xFF3A2210), '玩家2');
    dRect(cv, const Rect.fromLTWH(0, 298, W, 4), const Color(0xFF0B1220));
  }

  void _half(Canvas cv, double y0, _BaskP p, Color col, Color bg, String name) {
    cv.save();
    cv.translate(0, y0);
    dRect(cv, const Rect.fromLTWH(0, 0, W, 298), bg);
    // 篮筐
    dRect(cv, const Rect.fromLTWH(152, 28, 56, 40), const Color(0xFFF8FAFC), 4);
    dRect(cv, const Rect.fromLTWH(164, 38, 32, 22), const Color(0xFFEF4444), 2);
    dLine(cv, const Offset(144, 74), const Offset(216, 74), const Color(0xFFF97316), 5);
    for (int i = 0; i < 5; i++) {
      dLine(cv, Offset(150 + i * 15.0, 76), Offset(158 + i * 11.0, 102), const Color(0x88FFFFFF), 1.5);
    }
    dLine(cv, const Offset(146, 102), const Offset(214, 102), const Color(0x88FFFFFF), 1.5);
    // 球
    Offset bp;
    if (p.anim > 0 && p.made) {
      final f = 1 - p.anim / 28;
      bp = Offset(180, 232 - 152 * f);
      bp = Offset(180, bp.dy - math.sin(f * math.pi) * 24);
    } else if (p.anim > 0) {
      final f = 1 - p.anim / 20;
      bp = Offset(180, 232 - 110 * math.sin(f * math.pi));
    } else {
      bp = const Offset(180, 232);
    }
    dCircle(cv, bp, 15, const Color(0xFFF97316));
    cv.drawCircle(bp, 15, pStroke(const Color(0xFF7C2D12), 2));
    dLine(cv, Offset(bp.dx - 15, bp.dy), Offset(bp.dx + 15, bp.dy), const Color(0xFF7C2D12), 1.5);
    dLine(cv, Offset(bp.dx, bp.dy - 15), Offset(bp.dx, bp.dy + 15), const Color(0xFF7C2D12), 1.5);
    // 力量条
    dRect(cv, const Rect.fromLTWH(318, 74, 22, 190), const Color(0x66000000), 8);
    dRect(cv, Rect.fromLTWH(318, 74 + 190 * (1 - 0.88), 22, 190 * 0.18), const Color(0xAA22C55E), 4);
    dRect(cv, Rect.fromLTWH(318, 74 + 190 * (1 - 0.82), 22, 190 * 0.06), const Color(0xCCFDE047), 2);
    dRect(cv, Rect.fromLTWH(314, 74 + 190 * (1 - p.meter) - 3, 30, 6), Colors.white, 3);
    // 文字
    dText(cv, '$name', const Offset(14, 18), 15, col, w: FontWeight.bold);
    dText(cv, '${p.score} 分', const Offset(14, 42), 22, Colors.white, w: FontWeight.bold);
    if (p.anim > 0 && p.made) dText(cv, '+${p.pts}', const Offset(180, 60), 22, const Color(0xFFFDE047), w: FontWeight.bold, align: 1);
    if (p.anim > 0 && !p.made) dText(cv, '没进…', const Offset(180, 130), 18, const Color(0xFFFCA5A5), w: FontWeight.bold, align: 1);
    cv.restore();
  }
}

// ============================================================
// 6. 双人打地鼠
// ============================================================
class _Hole {
  int up = 0, wait = 0;
}

class Whack2Game extends ArcadeGame {
  const Whack2Game({super.key});
  @override
  ArcadeState<Whack2Game> createState() => _Whack2State();
}

class _Whack2State extends ArcadeState<Whack2Game> {
  static const double W = 360, H = 600;
  final math.Random rnd = math.Random();
  final List<_Hole> h1 = List.generate(9, (_) => _Hole());
  final List<_Hole> h2 = List.generate(9, (_) => _Hole());
  int s1 = 0, s2 = 0, left = 1875, tickN = 0;

  @override
  String get id => 'p2_whack';
  @override
  String get title => '双人打地鼠';
  @override
  String get hint => '上下半屏各有一块草地，30 秒内敲中更多地鼠的人获胜，两人可以同时敲';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $s1 : $s2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    for (final h in h1) {
      h.up = 0;
      h.wait = 0;
    }
    for (final h in h2) {
      h.up = 0;
      h.wait = 0;
    }
    s1 = 0;
    s2 = 0;
    left = 1875;
    tickN = 0;
  }

  void _holes(List<_Hole> hs) {
    if (tickN % 9 == 0) {
      final free = <int>[];
      for (int i = 0; i < 9; i++) {
        if (hs[i].up == 0) free.add(i);
      }
      if (free.isNotEmpty) {
        final i = free[rnd.nextInt(free.length)];
        hs[i].up = 26 + rnd.nextInt(22);
      }
    }
    for (final h in hs) {
      if (h.up > 0) h.up--;
    }
  }

  @override
  void step() {
    tickN++;
    left--;
    _holes(h1);
    _holes(h2);
    if (left <= 0) {
      end(s1 == s2 ? '平局！' : (s1 > s2 ? '玩家 1 获胜' : '玩家 2 获胜'));
      return;
    }
    setState(() {});
  }

  Offset _holeCenter(int half, int i) {
    final col = i % 3, row = i ~/ 3;
    return Offset(60 + col * 84.0 + 36, half * 300 + 52 + row * 78.0 + 38);
  }

  void _tap(Offset p) {
    if (over) return;
    final half = p.dy < 300 ? 0 : 1;
    final hs = half == 0 ? h1 : h2;
    for (int i = 0; i < 9; i++) {
      final c = _holeCenter(half, i);
      if ((p.dx - c.dx).abs() < 38 && (p.dy - c.dy).abs() < 36) {
        if (hs[i].up > 0) {
          hs[i].up = 0;
          if (half == 0) {
            s1++;
          } else {
            s2++;
          }
          setState(() {});
        }
        return;
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    _field(cv, 0, h1, const Color(0xFF14532D), _cP1, '玩家1  $s1');
    _field(cv, 300, h2, const Color(0xFF3B2A0E), _cP2, '玩家2  $s2');
    dRect(cv, const Rect.fromLTWH(0, 298, W, 4), const Color(0xFF0B1220));
    dText(cv, '⏱ ${(left / 62.5).ceil()}', const Offset(W / 2, 554), 16, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
  }

  void _field(Canvas cv, double y0, List<_Hole> hs, Color bg, Color col, String label) {
    cv.save();
    cv.translate(0, y0);
    dRect(cv, const Rect.fromLTWH(0, 0, W, 298), bg);
    for (int i = 0; i < 9; i++) {
      final c = _holeCenter(y0 == 0 ? 0 : 1, i);
      final local = Offset(c.dx, c.dy - y0);
      dRect(cv, Rect.fromLTWH(local.dx - 36, local.dy - 22, 72, 44), const Color(0xFF3B1F0F), 22);
      dRect(cv, Rect.fromLTWH(local.dx - 30, local.dy - 14, 60, 28), const Color(0xFF1C0F07), 14);
      if (hs[i].up > 0) {
        dEmoji(cv, '🐹', Offset(local.dx, local.dy - 14), 46);
      }
    }
    dText(cv, label, const Offset(14, 20), 16, col, w: FontWeight.bold);
    cv.restore();
  }
}

// ============================================================
// 7. 双人炸弹人
// ============================================================
class _B2Bomb {
  final int cx, cy, owner;
  int t;
  _B2Bomb(this.cx, this.cy, this.owner, this.t);
}

class _B2Flame {
  final int cx, cy;
  int t;
  _B2Flame(this.cx, this.cy, this.t);
}

class _B2P {
  double x, y;
  int mx = 0, my = 0;
  _B2P(this.x, this.y);
}

class Bomber2Game extends ArcadeGame {
  const Bomber2Game({super.key});
  @override
  ArcadeState<Bomber2Game> createState() => _Bomber2State();
}

class _Bomber2State extends ArcadeState<Bomber2Game> {
  static const int cols = 11, rows = 11;
  static const double cell = 30, W = 360, H = 560, ox = 15, oy = 72;
  final math.Random rnd = math.Random();
  late List<List<int>> g;
  late _B2P p1, p2;
  final List<_B2Bomb> bombs = [];
  final List<_B2Flame> flames = [];
  final Map<int, int> owner = {};
  final Map<int, Offset> org = {};
  final Map<int, Offset> cur = {};
  final Map<int, bool> moved = {};
  int w1 = 0, w2 = 0, pause = 0, round = 1;

  @override
  String get id => 'p2_bomber';
  @override
  String get title => '双人炸弹人';
  @override
  String get hint => '左下方摇杆控玩家1、右下方摇杆控玩家2，摇杆里轻点一下放炸弹；炸到对手得 1 分，先到 3 分获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $w1 : $w2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    w1 = 0;
    w2 = 0;
    round = 1;
    pause = 0;
    _clear();
    _build();
  }

  void _clear() {
    bombs.clear();
    flames.clear();
    owner.clear();
    org.clear();
    cur.clear();
    moved.clear();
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
        if (x >= cols - 3 && y >= rows - 3) continue;
        if (rnd.nextDouble() < 0.36) g[y][x] = 2;
      }
    }
    p1 = _B2P(1.5, 1.5);
    p2 = _B2P(cols - 2.5, rows - 2.5);
    bombs.clear();
    flames.clear();
  }

  bool _inb(int x, int y) => x >= 0 && y >= 0 && x < cols && y < rows;
  bool _walk(int x, int y) => _inb(x, y) && g[y][x] == 0;

  bool _free(double x, double y) {
    const r = 0.3;
    for (final cx in [x - r.floor(), x + r.floor()]) {
      for (final cy in [y - r.floor(), y + r.floor()]) {
        if (!_walk(cx.toInt(), cy.toInt())) return false;
      }
    }
    return true;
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
          cells.add([x, y]);
          break;
        }
        cells.add([x, y]);
      }
    }
    for (final c in cells) {
      flames.add(_B2Flame(c[0], c[1], 14));
    }
    for (final b in bombs) {
      if (cells.any((c) => c[0] == b.cx && c[1] == b.cy)) b.t = math.min(b.t, 1);
    }
  }

  void _award(int a, int b) {
    w1 += a;
    w2 += b;
    if (w1 >= 3 || w2 >= 3) {
      end(w1 > w2 ? '玩家 1 获胜' : (w2 > w1 ? '玩家 2 获胜' : '平局！'));
      return;
    }
    pause = 50;
  }

  @override
  void step() {
    if (pause > 0) {
      pause--;
      if (pause == 0) {
        round++;
        _clear();
        _build();
      }
      setState(() {});
      return;
    }
    for (final pl in [p1, p2]) {
      if (pl.mx != 0) {
        final nx = pl.x + pl.mx * 0.075;
        if (_free(nx, pl.y)) pl.x = nx;
      }
      if (pl.my != 0) {
        final ny = pl.y + pl.my * 0.075;
        if (_free(pl.x, ny)) pl.y = ny;
      }
    }
    final exploded = <_B2Bomb>[];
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
    bool inFlame(int cx, int cy) => flames.any((f) => f.cx == cx && f.cy == cy);
    final dead1 = inFlame(p1.x.round(), p1.y.round());
    final dead2 = inFlame(p2.x.round(), p2.y.round());
    if (dead1 || dead2) {
      if (dead1 && dead2) {
        _award(1, 1);
      } else if (dead1) {
        _award(0, 1);
      } else {
        _award(1, 0);
      }
      if (!over) _clear();
      setState(() {});
      return;
    }
    setState(() {});
  }

  void _down(int id, Offset p) {
    if (p.dy < 412) return;
    final w = p.dx < 180 ? 1 : 2;
    owner[id] = w;
    org[id] = p;
    cur[id] = p;
    moved[id] = false;
  }

  void _move(int id, Offset p) {
    if (!owner.containsKey(id)) return;
    cur[id] = p;
    final v = p - org[id]!;
    if (v.distance > 14) moved[id] = true;
    final pl = owner[id] == 1 ? p1 : p2;
    if (v.distance > 12) {
      if (v.dx.abs() > v.dy.abs()) {
        pl.mx = v.dx > 0 ? 1 : -1;
        pl.my = 0;
      } else {
        pl.my = v.dy > 0 ? 1 : -1;
        pl.mx = 0;
      }
    } else {
      pl.mx = 0;
      pl.my = 0;
    }
  }

  void _up(int id, Offset p) {
    if (!owner.containsKey(id)) return;
    final w = owner[id]!;
    final pl = owner[id] == 1 ? p1 : p2;
    pl.mx = 0;
    pl.my = 0;
    if (moved[id] == false && pause == 0 && !over) {
      final cx = pl.x.round(), cy = pl.y.round();
      if (!bombs.any((b) => b.cx == cx && b.cy == cy) && bombs.where((b) => b.owner == w).isEmpty) {
        bombs.add(_B2Bomb(cx, cy, w, 90));
      }
    }
    owner.remove(id);
    org.remove(id);
    cur.remove(id);
    moved.remove(id);
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: _down, onMove: _move, onUp: _up);
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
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
          }
        }
      }
    }
    for (final f in flames) {
      final r = Rect.fromLTWH(ox + f.cx * cell, oy + f.cy * cell, cell, cell);
      final k = f.t / 14;
      dRect(cv, r.deflate(1), Color.fromRGBO(249, 115, 22, 0.45 + 0.45 * k), 6);
      dRect(cv, r.deflate(5 + (1 - k) * 4), Color.fromRGBO(253, 224, 71, 0.6 + 0.4 * k), 6);
    }
    for (final b in bombs) {
      final c = Offset(ox + (b.cx + 0.5) * cell, oy + (b.cy + 0.5) * cell);
      dCircle(cv, c, 10 + 1.5 * math.sin(b.t * 0.5), const Color(0xFF111827));
      dCircle(cv, c + const Offset(-3, -3), 3, const Color(0x66FFFFFF));
      dCircle(cv, c + const Offset(7, -13), 2.5, b.owner == 1 ? _cP1 : _cP2);
    }
    _player(cv, p1, _cP1);
    _player(cv, p2, _cP2);
    // 摇杆区
    _stick(cv, const Offset(80, 498), _cP1, 1);
    _stick(cv, const Offset(280, 498), _cP2, 2);
    // HUD
    dText(cv, '玩家1 $w1', const Offset(14, 24), 16, _cP1, w: FontWeight.bold);
    dText(cv, '$w2 玩家2', const Offset(W - 14, 24), 16, _cP2, w: FontWeight.bold, align: 2);
    dText(cv, pause > 0 ? '下一回合准备…' : '第 $round 回合 · 三局两胜', const Offset(W / 2, 24), 13, const Color(0xFFCBD5E1), align: 1);
  }

  void _player(Canvas cv, _B2P pl, Color col) {
    final c = Offset(ox + pl.x * cell, oy + pl.y * cell);
    dCircle(cv, c, 11.5, col);
    dCircle(cv, c + const Offset(-4, -3), 3, Colors.white);
    dCircle(cv, c + const Offset(4, -3), 3, Colors.white);
    dCircle(cv, c + const Offset(3.5, -3), 1.5, Colors.black);
    dCircle(cv, c + const Offset(-3.5, -3), 1.5, Colors.black);
  }

  void _stick(Canvas cv, Offset base, Color col, int who) {
    dCircle(cv, base, 48, const Color(0x22FFFFFF));
    cv.drawCircle(base, 48, pStroke(col.withValues(alpha: 0.6), 3));
    Offset k = base;
    bool act = false;
    for (final e in owner.entries) {
      if (e.value == who) {
        k = cur[e.key] ?? base;
        act = true;
      }
    }
    if (act) {
      final v = k - base;
      final d = v.distance;
      dCircle(cv, d > 34 ? base + v / d * 34 : k, 20, col.withValues(alpha: 0.8));
    }
    dText(cv, '摇杆移动 · 轻点放弹', Offset(base.dx, base.dy + 60), 11, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 8. 双人赛车
// ============================================================
class _RObs {
  double y;
  final int lane;
  final Color c;
  _RObs(this.y, this.lane, this.c);
}

class _Racer {
  double x = 90, tx = 90;
  final List<_RObs> obs = [];
  double acc = 0;
  int crashFlash = 0;
  _Racer();
}

class Racer2Game extends ArcadeGame {
  const Racer2Game({super.key});
  @override
  ArcadeState<Racer2Game> createState() => _Racer2State();
}

class _Racer2State extends ArcadeState<Racer2Game> {
  static const double W = 360, H = 560, CAR_Y = 468;
  final math.Random rnd = math.Random();
  final _Racer r1 = _Racer(), r2 = _Racer();
  int w1 = 0, w2 = 0, pause = 0, round = 1, elapsed = 0;
  double scroll = 0;

  @override
  String get id => 'p2_racer';
  @override
  String get title => '双人飙车';
  @override
  String get hint => '左右分屏：在各自半屏左右拖动来变道躲开车流，谁先撞车对手得 1 分，先到 3 分获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $w1 : $w2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    r1.x = 90;
    r1.tx = 90;
    r2.x = 90;
    r2.tx = 90;
    r1.obs.clear();
    r2.obs.clear();
    w1 = 0;
    w2 = 0;
    pause = 0;
    round = 1;
    elapsed = 0;
    scroll = 0;
  }

  double _lane(int half, int lane) => half * 180 + 30 + lane * 60.0;

  void _spawn(_Racer r, int half, double difficulty) {
    final lane = rnd.nextInt(3);
    if (r.obs.isNotEmpty && r.obs.last.y < 60 && r.obs.last.lane == lane) return;
    const cs = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFFA855F7), Color(0xFFE2E8F0)];
    r.obs.add(_RObs(-70, lane, cs[rnd.nextInt(cs.length)]));
  }

  @override
  void step() {
    if (pause > 0) {
      pause--;
      if (pause == 0) {
        r1.obs.clear();
        r2.obs.clear();
        r1.x = 90;
        r1.tx = 90;
        r2.x = 90;
        r2.tx = 90;
        elapsed = 0;
      }
      setState(() {});
      return;
    }
    elapsed++;
    final sp = 4.4 + round * 0.5 + math.min(3.2, elapsed * 0.0007);
    scroll += sp;
    bool c1 = false, c2 = false;
    for (int half = 0; half < 2; half++) {
      final r = half == 0 ? r1 : r2;
      final globalTx = half * 180 + r.tx;
      r.x += clampD(r.tx - r.x, -7, 7);
      r.x = clampD(r.x, 26, 154);
      r.acc += sp;
      if (r.acc >= 82) {
        r.acc = 0;
        _spawn(r, half, sp);
      }
      for (final o in r.obs) {
        o.y += sp;
        final oxx = _lane(half, o.lane);
        final px = half * 180 + r.x;
        if ((o.y - CAR_Y).abs() < 54 && (oxx - px).abs() < 32) {
          if (half == 0) {
            c1 = true;
          } else {
            c2 = true;
          }
        }
      }
      r.obs.removeWhere((o) => o.y > H + 80);
      if (globalTx < 0) r.tx = 0;
    }
    if (c1 || c2) {
      if (c1 && c2) {
        w1++;
        w2++;
      } else if (c1) {
        w2++;
      } else {
        w1++;
      }
      if (w1 >= 3 || w2 >= 3) {
        end(w1 > w2 ? '玩家 1 获胜' : (w2 > w1 ? '玩家 2 获胜' : '平局！'));
        return;
      }
      round++;
      pause = 45;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (p.dx < 180) {
        r1.tx = p.dx;
      } else {
        r2.tx = p.dx - 180;
      }
    }, onMove: (id, p) {
      if (p.dx < 180) {
        r1.tx = p.dx;
      } else {
        r2.tx = p.dx - 180;
      }
    });
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF1F2937)));
    for (int half = 0; half < 2; half++) {
      final x0 = half * 180.0;
      dRect(cv, Rect.fromLTWH(x0, 0, 180, H), const Color(0xFF374151));
      // 路肩
      dRect(cv, Rect.fromLTWH(x0, 0, 8, H), const Color(0xFF6B7280));
      dRect(cv, Rect.fromLTWH(x0 + 172, 0, 8, H), const Color(0xFF6B7280));
      // 车道虚线
      for (final lx in [x0 + 60, x0 + 120]) {
        for (double y = scroll % 48 - 48; y < H; y += 48) {
          dRect(cv, Rect.fromLTWH(lx - 2, y, 4, 24), const Color(0x55FFFFFF));
        }
      }
      final r = half == 0 ? r1 : r2;
      // 障碍车
      for (final o in r.obs) {
        _car(cv, Offset(x0 + 30 + o.lane * 60.0, o.y), o.c, false);
      }
      // 玩家车
      _car(cv, Offset(x0 + r.x, CAR_Y), half == 0 ? _cP1 : _cP2, true);
      // 护栏线
      dRect(cv, Rect.fromLTWH(x0, 46, 180, 3), const Color(0x33FFFFFF));
      dText(cv, '玩家${half + 1}  ${half == 0 ? w1 : w2}', Offset(x0 + 14, 24), 14, half == 0 ? _cP1 : _cP2, w: FontWeight.bold);
    }
    dRect(cv, const Rect.fromLTWH(177, 0, 6, H), const Color(0xFF0F172A));
    dText(cv, '拖动变道', const Offset(90, H - 14), 11, const Color(0x99CBD5E1), align: 1);
    dText(cv, '拖动变道', const Offset(270, H - 14), 11, const Color(0x99CBD5E1), align: 1);
  }

  void _car(Canvas cv, Offset c, Color col, bool hero) {
    dRect(cv, Rect.fromLTWH(c.dx - 19, c.dy - 27, 38, 54), const Color(0x66000000), 10);
    dRect(cv, Rect.fromLTWH(c.dx - 18, c.dy - 30, 36, 58), col, 10);
    dRect(cv, Rect.fromLTWH(c.dx - 13, c.dy - 24, 26, 14), const Color(0xFF93C5FD), 4);
    dRect(cv, Rect.fromLTWH(c.dx - 13, c.dy + 6, 26, 12), const Color(0x66000000), 4);
    if (hero) dRect(cv, Rect.fromLTWH(c.dx - 4, c.dy - 26, 8, 50), const Color(0x55FFFFFF), 4);
    dRect(cv, Rect.fromLTWH(c.dx - 22, c.dy - 20, 5, 14), const Color(0xFF111827), 2);
    dRect(cv, Rect.fromLTWH(c.dx + 17, c.dy - 20, 5, 14), const Color(0xFF111827), 2);
    dRect(cv, Rect.fromLTWH(c.dx - 22, c.dy + 8, 5, 14), const Color(0xFF111827), 2);
    dRect(cv, Rect.fromLTWH(c.dx + 17, c.dy + 8, 5, 14), const Color(0xFF111827), 2);
  }
}

// ============================================================
// 9. 双人泡泡对决
// ============================================================
class _BBoard {
  static const int cols = 6, rows = 12;
  final math.Random rnd;
  final List<List<int>> grid = List.generate(cols, (_) => List.filled(rows, -1));
  final List<int> heights = List.filled(cols, 0);
  int cur = 0, shootCol = 0, cool = 0, score = 0;
  double shootY = 0;
  bool shooting = false;
  _BBoard(this.rnd) {
    cur = rnd.nextInt(5);
    for (int c = 0; c < cols; c++) {
      for (int r = 0; r < 2; r++) {
        grid[c][r] = rnd.nextInt(5);
        heights[c]++;
      }
    }
  }

  int pop(int c, int r, bool compact) {
    final col = grid[c][r];
    if (col < 0) return 0;
    final seen = <int>{};
    final q = <List<int>>[
      [c, r]
    ];
    seen.add(c * 32 + r);
    while (q.isNotEmpty) {
      final p = q.removeLast();
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1]
      ]) {
        final nc = p[0] + d[0], nr = p[1] + d[1];
        if (nc < 0 || nc >= cols || nr < 0 || nr >= rows) continue;
        if (seen.contains(nc * 32 + nr)) continue;
        if (grid[nc][nr] != col) continue;
        seen.add(nc * 32 + nr);
        q.add([nc, nr]);
      }
    }
    if (seen.length < 3) return 0;
    if (compact) {
      for (final code in seen) {
        grid[code ~/ 32][code % 32] = -1;
      }
      for (int cc = 0; cc < cols; cc++) {
        final remain = <int>[];
        for (int rr = rows - 1; rr >= 0; rr--) {
          if (grid[cc][rr] != -1) remain.add(grid[cc][rr]);
        }
        for (int rr = 0; rr < rows; rr++) {
          grid[cc][rr] = -1;
        }
        for (int i = 0; i < remain.length; i++) {
          grid[cc][rows - 1 - i] = remain[i];
        }
        heights[cc] = remain.length;
      }
    }
    return seen.length;
  }
}

const List<Color> _kBBColors = [Color(0xFFEF4444), Color(0xFFFACC15), Color(0xFF22C55E), Color(0xFF3B82F6), Color(0xFFA855F7)];

class Bubbles2Game extends ArcadeGame {
  const Bubbles2Game({super.key});
  @override
  ArcadeState<Bubbles2Game> createState() => _Bubbles2State();
}

class _Bubbles2State extends ArcadeState<Bubbles2Game> {
  static const double W = 360, H = 560, R = 14, CELL = 28, TOP = 84, ROWH = 26, GUN_Y = 474;
  final math.Random rnd = math.Random();
  late _BBoard b1, b2;
  int w1 = 0, w2 = 0, pause = 0;

  @override
  String get id => 'p2_bubbles';
  @override
  String get title => '双人泡泡对决';
  @override
  String get hint => '左右分屏各打各的：点自己半屏的列发射泡泡，三个以上同色相连就消除；谁先堆到底线对手得分，两局胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $w1 : $w2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    b1 = _BBoard(rnd);
    b2 = _BBoard(rnd);
    w1 = 0;
    w2 = 0;
    pause = 0;
  }

  void _shoot(_BBoard b, int col) {
    if (b.shooting || b.cool > 0) return;
    b.shooting = true;
    b.shootCol = col;
    b.shootY = GUN_Y;
    b.cool = 6;
  }

  @override
  void step() {
    if (pause > 0) {
      pause--;
      if (pause == 0) {
        b1 = _BBoard(rnd);
        b2 = _BBoard(rnd);
      }
      setState(() {});
      return;
    }
    bool over1 = false, over2 = false;
    for (int who = 0; who < 2; who++) {
      final b = who == 0 ? b1 : b2;
      if (b.cool > 0) b.cool--;
      if (!b.shooting) continue;
      b.shootY -= 9.5;
      final row = b.heights[b.shootCol];
      final targetY = TOP + row * ROWH + R;
      if (b.shootY <= targetY) {
        if (row >= _BBoard.rows) {
          if (who == 0) {
            over1 = true;
          } else {
            over2 = true;
          }
          b.shooting = false;
        } else {
          b.grid[b.shootCol][row] = b.cur;
          b.heights[b.shootCol]++;
          b.shootY = targetY;
          final n = b.pop(b.shootCol, row, true);
          if (n > 0) {
            b.score += n * 10;
            if (who == 0) score = b.score;
          }
          if (b.heights[b.shootCol] >= _BBoard.rows) {
            if (who == 0) {
              over1 = true;
            } else {
              over2 = true;
            }
          }
          b.shooting = false;
          b.cur = rnd.nextInt(5);
        }
      }
    }
    if (over1 || over2) {
      if (over1 && over2) {
        w1++;
        w2++;
      } else if (over1) {
        w2++;
      } else {
        w1++;
      }
      if (w1 >= 2 || w2 >= 2) {
        end(w1 > w2 ? '玩家 1 获胜' : (w2 > w1 ? '玩家 2 获胜' : '平局！'));
        return;
      }
      pause = 55;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      final who = p.dx < 180 ? 0 : 1;
      final lx = who == 0 ? p.dx : p.dx - 180;
      final col = ((lx - 6) / CELL).floor().clamp(0, _BBoard.cols - 1);
      _shoot(who == 0 ? b1 : b2, col);
      setState(() {});
    });
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    for (int who = 0; who < 2; who++) {
      final x0 = who * 180.0;
      final b = who == 0 ? b1 : b2;
      cv.save();
      cv.translate(x0, 0);
      dRect(cv, const Rect.fromLTWH(0, 0, 180, H), who == 0 ? const Color(0xFF0F2A44) : const Color(0xFF3A2210));
      dRect(cv, const Rect.fromLTWH(6, TOP, 168, _BBoard.rows * ROWH + 4), const Color(0x33000000), 8);
      // 底线
      dRect(cv, const Rect.fromLTWH(6, TOP + (_BBoard.rows - 1) * ROWH + 2, 168, 3), const Color(0x55EF4444));
      for (int c = 0; c < _BBoard.cols; c++) {
        for (int r = 0; r < _BBoard.rows; r++) {
          final v = b.grid[c][r];
          if (v < 0) continue;
          final p = Offset(6 + c * CELL + R, TOP + r * ROWH + R);
          dCircle(cv, p, R - 0.5, _kBBColors[v]);
          dCircle(cv, p + const Offset(-4, -4), 3.5, const Color(0x66FFFFFF));
        }
      }
      // 待发射泡泡
      final gx = 6 + b.shootCol * CELL + R;
      if (b.shooting) {
        dCircle(cv, Offset(gx, b.shootY), R - 0.5, _kBBColors[b.cur]);
        dCircle(cv, Offset(gx - 4, b.shootY - 4), 3.5, const Color(0x66FFFFFF));
      } else {
        dCircle(cv, Offset(gx, GUN_Y + 4 * math.sin(DateTime.now().millisecond / 200.0)), R - 0.5, _kBBColors[b.cur]);
      }
      dCircle(cv, const Offset(90, GUN_Y + 30), 22, const Color(0x33FFFFFF));
      dText(cv, '玩家${who + 1}  ${b.score}', const Offset(12, 20), 14, who == 0 ? _cP1 : _cP2, w: FontWeight.bold);
      dText(cv, '得分 $w1 : $w2', const Offset(168, 20), 12, const Color(0xFFCBD5E1), align: 2);
      cv.restore();
    }
    dRect(cv, const Rect.fromLTWH(177, 0, 6, H), const Color(0xFF0B1220));
    dText(cv, '点击自己的半屏发射', const Offset(W / 2, H - 14), 11, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 10. 双人心算竞速
// ============================================================
class MathRace2Game extends ArcadeGame {
  const MathRace2Game({super.key});
  @override
  ArcadeState<MathRace2Game> createState() => _MathRace2State();
}

class _MathRace2State extends ArcadeState<MathRace2Game> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  String q = '';
  int ans = 0;
  final List<int> opts = [0, 0, 0, 0];
  int s1 = 0, s2 = 0;
  bool lock1 = false, lock2 = false;
  int flash1 = 0, flash2 = 0;

  @override
  String get id => 'p2_math_race';
  @override
  String get title => '双人心算竞速';
  @override
  String get hint => '上下半屏同一道题：各自点自己半屏的答案，先答对得 1 分，答错本题被锁定；先得 7 分获胜';
  @override
  bool get showScore => false;
  @override
  String? get endDetail => '玩家1 $s1 : $s2 玩家2';
  @override
  Duration get tick => const Duration(milliseconds: 100);

  @override
  void reset() {
    s1 = 0;
    s2 = 0;
    lock1 = false;
    lock2 = false;
    flash1 = 0;
    flash2 = 0;
    _newQ();
  }

  void _newQ() {
    final a = 2 + rnd.nextInt(11), b = 2 + rnd.nextInt(11);
    final op = rnd.nextInt(3);
    if (op == 0) {
      ans = a + b;
      q = '$a + $b = ?';
    } else if (op == 1) {
      final hi = math.max(a, b), lo = math.min(a, b);
      ans = hi - lo;
      q = '$hi − $lo = ?';
    } else {
      final x = 2 + rnd.nextInt(9), y = 2 + rnd.nextInt(9);
      ans = x * y;
      q = '$x × $y = ?';
    }
    final set = <int>{ans};
    int guard = 0;
    while (set.length < 4 && guard++ < 60) {
      final d = 1 + rnd.nextInt(9);
      final cand = rnd.nextBool() ? ans + d : ans - d;
      if (cand >= 0) set.add(cand);
    }
    int k = 1;
    while (set.length < 4) {
      set.add(ans + k * 10);
      k++;
    }
    final l = set.toList()..shuffle(rnd);
    for (int i = 0; i < 4; i++) {
      opts[i] = l[i];
    }
    lock1 = false;
    lock2 = false;
  }

  @override
  void step() {
    if (flash1 > 0) flash1--;
    if (flash2 > 0) flash2--;
    setState(() {});
  }

  void _tap(Offset p) {
    if (over) return;
    final who = p.dy < 280 ? 1 : 2;
    final ly = p.dy - (who == 1 ? 0 : 280);
    final row = ly >= 186 ? 1 : 0;
    final col = p.dx >= 180 ? 1 : 0;
    if (row == 0 && ly < 96) return;
    final idx = row * 2 + col;
    if (who == 1 ? lock1 : lock2) return;
    if (opts[idx] == ans) {
      if (who == 1) {
        s1++;
        flash1 = 3;
      } else {
        s2++;
        flash2 = 3;
      }
      score = math.max(s1, s2);
      if (s1 >= 7) {
        setState(() {});
        end('玩家 1 获胜');
        return;
      }
      if (s2 >= 7) {
        setState(() {});
        end('玩家 2 获胜');
        return;
      }
      _newQ();
    } else {
      if (who == 1) {
        lock1 = true;
      } else {
        lock2 = true;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(_cBg));
    _half(cv, 0, 1, s1, lock1, flash1 > 0, _cP1, const Color(0xFF0F2A44));
    _half(cv, 280, 2, s2, lock2, flash2 > 0, _cP2, const Color(0xFF3A2210));
    dRect(cv, const Rect.fromLTWH(0, 278, W, 4), const Color(0xFF0B1220));
  }

  void _half(Canvas cv, double y0, int who, int sc, bool locked, bool flash, Color col, Color bg) {
    cv.save();
    cv.translate(0, y0);
    dRect(cv, const Rect.fromLTWH(0, 0, W, 278), bg);
    dText(cv, '玩家$who', const Offset(14, 20), 15, col, w: FontWeight.bold);
    dText(cv, '$sc', const Offset(W - 16, 22), 26, col, w: FontWeight.bold, align: 2);
    dText(cv, q, const Offset(W / 2, 62), 30, Colors.white, w: FontWeight.bold, align: 1);
    for (int i = 0; i < 4; i++) {
      final x = 14.0 + (i % 2) * 172, y = 100.0 + (i ~/ 2) * 84;
      final r = Rect.fromLTWH(x, y, 160, 72);
      dRect(cv, r, locked ? const Color(0xFF334155) : (flash ? const Color(0xFF22C55E) : const Color(0xFFE0E7FF)), 14);
      dText(cv, '${opts[i]}', r.center, 24, locked ? const Color(0xFF64748B) : const Color(0xFF1E1B4B), w: FontWeight.bold, align: 1);
    }
    if (locked) dText(cv, '已锁定', const Offset(W / 2, 62), 14, const Color(0xFFF87171), align: 1);
    cv.restore();
  }
}
