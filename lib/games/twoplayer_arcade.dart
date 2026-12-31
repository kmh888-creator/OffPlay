import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// 双人同屏 · 街机类（14 款双人游戏之一部分）
// 所有游戏均为同一台设备上两人对战的纯单机玩法。
// ============================================================

const Color _cBg = Color(0xFF0B1220);
const Color _cP1 = Color(0xFF38BDF8);
const Color _cP2 = Color(0xFFFB923C);

// ------------------------------------------------------------
// 1. 双人乒乓球
// ------------------------------------------------------------
class Pong2Game extends ArcadeGame {
  const Pong2Game({super.key});
  @override
  ArcadeState<Pong2Game> createState() => _Pong2State();
}

class _Pong2State extends ArcadeState<Pong2Game> {
  static const double W = 360, H = 520, PW = 12, PH = 78;
  final math.Random rnd = math.Random();
  double py1 = H / 2, py2 = H / 2, t1 = H / 2, t2 = H / 2;
  double bx = W / 2, by = H / 2, vx = 0, vy = 0;
  int s1 = 0, s2 = 0;

  @override
  String get id => 'p2_pong';
  @override
  String get title => '双人乒乓球';
  @override
  String get hint => '左右各一人：在己方半屏上下滑动移动球拍，先得 5 分获胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    s1 = 0;
    s2 = 0;
    py1 = H / 2;
    py2 = H / 2;
    t1 = H / 2;
    t2 = H / 2;
    _serve(rnd.nextBool() ? 1 : -1);
  }

  void _serve(int dir) {
    bx = W / 2;
    by = H / 2;
    final ang = (rnd.nextDouble() - 0.5) * 0.8;
    vx = dir * 4.0 * math.cos(ang);
    vy = 4.0 * math.sin(ang);
  }

  @override
  void step() {
    py1 += clampD(t1 - py1, -10, 10);
    py2 += clampD(t2 - py2, -10, 10);
    py1 = clampD(py1, PH / 2, H - PH / 2);
    py2 = clampD(py2, PH / 2, H - PH / 2);
    bx += vx;
    by += vy;
    if (by < 8) {
      by = 8;
      vy = vy.abs();
    }
    if (by > H - 8) {
      by = H - 8;
      vy = -vy.abs();
    }
    final sp = math.sqrt(vx * vx + vy * vy);
    if (vx < 0 && bx - 7 <= 14 + PW && bx > 10 && (by - py1).abs() <= PH / 2 + 7) {
      bx = 14 + PW + 7;
      final ang = clampD((by - py1) / (PH / 2), -1.0, 1.0) * 0.85;
      final ns = math.min(11.0, sp * 1.06);
      vx = ns * math.cos(ang);
      vy = ns * math.sin(ang);
    }
    if (vx > 0 && bx + 7 >= W - 14 - PW && bx < W - 10 && (by - py2).abs() <= PH / 2 + 7) {
      bx = W - 14 - PW - 7;
      final ang = clampD((by - py2) / (PH / 2), -1.0, 1.0) * 0.85;
      final ns = math.min(11.0, sp * 1.06);
      vx = -ns * math.cos(ang);
      vy = ns * math.sin(ang);
    }
    if (bx < -8) {
      s2++;
      if (s2 >= 5) {
        end('玩家 2 获胜');
        return;
      }
      _serve(1);
    } else if (bx > W + 8) {
      s1++;
      if (s1 >= 5) {
        end('玩家 1 获胜');
        return;
      }
      _serve(-1);
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final who = <int, int>{};
      void drag(int id, Offset p) {
        final w = who[id];
        if (w == null) return;
        final ly = p.dy / s;
        if (w == 1) {
          t1 = ly;
        } else {
          t2 = ly;
        }
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: (id, p) {
            who[id] = p.dx / s < W / 2 ? 1 : 2;
            drag(id, p);
          },
          onMove: drag,
          onUp: (id, p) => who.remove(id),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _cBg, 12);
    final dash = pStroke(const Color(0x22FFFFFF), 2);
    for (double y = 0; y < H; y += 22) {
      cv.drawLine(Offset(W / 2, y), Offset(W / 2, y + 11), dash);
    }
    dRect(cv, Rect.fromLTWH(14, py1 - PH / 2, PW, PH), _cP1, 6);
    dRect(cv, Rect.fromLTWH(W - 14 - PW, py2 - PH / 2, PW, PH), _cP2, 6);
    dCircle(cv, Offset(bx, by), 7, const Color(0xFFFFF176));
    dText(cv, '$s1', const Offset(W / 2 - 34, 36), 34, _cP1, w: FontWeight.bold, align: 1);
    dText(cv, '$s2', const Offset(W / 2 + 34, 36), 34, _cP2, w: FontWeight.bold, align: 1);
    dText(cv, '玩家1', const Offset(14, H - 16), 12, _cP1.withValues(alpha: 0.8));
    dText(cv, '玩家2', const Offset(W - 14, H - 16), 12, _cP2.withValues(alpha: 0.8), align: 2);
  }
}

// ------------------------------------------------------------
// 2. 双人冰球
// ------------------------------------------------------------
class AirHockey2Game extends ArcadeGame {
  const AirHockey2Game({super.key});
  @override
  ArcadeState<AirHockey2Game> createState() => _Hockey2State();
}

class _Hockey2State extends ArcadeState<AirHockey2Game> {
  static const double W = 360, H = 520, R = 24, PR = 13, GH = 130;
  final math.Random rnd = math.Random();
  double m1x = W * 0.25, m1y = H / 2, m2x = W * 0.75, m2y = H / 2;
  double t1x = W * 0.25, t1y = H / 2, t2x = W * 0.75, t2y = H / 2;
  double px = W / 2, py = H / 2, vx = 0, vy = 0;
  int s1 = 0, s2 = 0;

  @override
  String get id => 'p2_hockey';
  @override
  String get title => '双人冰球';
  @override
  String get hint => '各守半边球门：在己方半屏拖动冰球拍击球，先进 5 球获胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    s1 = 0;
    s2 = 0;
    m1x = W * 0.25;
    m1y = H / 2;
    m2x = W * 0.75;
    m2y = H / 2;
    t1x = m1x;
    t1y = m1y;
    t2x = m2x;
    t2y = m2y;
    _serve(rnd.nextBool() ? 1 : -1);
  }

  void _serve(int dir) {
    px = W / 2;
    py = H / 2;
    vx = dir * 3.0;
    vy = (rnd.nextDouble() - 0.5) * 3.0;
  }

  void _resetPositions() {
    m1x = W * 0.25;
    m1y = H / 2;
    m2x = W * 0.75;
    m2y = H / 2;
    t1x = m1x;
    t1y = m1y;
    t2x = m2x;
    t2y = m2y;
  }

  @override
  void step() {
    m1x += clampD(t1x - m1x, -16, 16);
    m1y += clampD(t1y - m1y, -16, 16);
    m2x += clampD(t2x - m2x, -16, 16);
    m2y += clampD(t2y - m2y, -16, 16);
    m1x = clampD(m1x, R, W / 2 - R);
    m1y = clampD(m1y, R, H - R);
    m2x = clampD(m2x, W / 2 + R, W - R);
    m2y = clampD(m2y, R, H - R);

    px += vx;
    py += vy;
    vx *= 0.995;
    vy *= 0.995;
    if (py < PR) {
      py = PR;
      vy = vy.abs() * 0.94;
    }
    if (py > H - PR) {
      py = H - PR;
      vy = -vy.abs() * 0.94;
    }
    var goal = 0;
    if (px < PR) {
      if ((py - H / 2).abs() < GH / 2) {
        goal = 1; // 玩家2 进球
      } else {
        px = PR;
        vx = vx.abs() * 0.94;
      }
    } else if (px > W - PR) {
      if ((py - H / 2).abs() < GH / 2) {
        goal = 2; // 玩家1 进球
      } else {
        px = W - PR;
        vx = -vx.abs() * 0.94;
      }
    }
    if (goal == 1) {
      s2++;
      if (s2 >= 5) {
        end('玩家 2 获胜');
        return;
      }
      _resetPositions();
      _serve(1);
    } else if (goal == 2) {
      s1++;
      if (s1 >= 5) {
        end('玩家 1 获胜');
        return;
      }
      _resetPositions();
      _serve(-1);
    }

    // 球拍碰撞
    for (int i = 0; i < 2; i++) {
      final mx = i == 0 ? m1x : m2x;
      final my = i == 0 ? m1y : m2y;
      final dx = px - mx, dy = py - my;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < R + PR && d > 0.001) {
        final nx = dx / d, ny = dy / d;
        px = mx + nx * (R + PR);
        py = my + ny * (R + PR);
        final sp = math.max(4.2, math.sqrt(vx * vx + vy * vy) * 1.04 + 0.8);
        vx = nx * sp;
        vy = ny * sp;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final who = <int, int>{};
      void drag(int id, Offset p) {
        final w = who[id];
        if (w == null) return;
        final lx = p.dx / s, ly = p.dy / s;
        if (w == 1) {
          t1x = clampD(lx, R, W / 2 - R);
          t1y = clampD(ly, R, H - R);
        } else {
          t2x = clampD(lx, W / 2 + R, W - R);
          t2y = clampD(ly, R, H - R);
        }
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: (id, p) {
            who[id] = p.dx / s < W / 2 ? 1 : 2;
            drag(id, p);
          },
          onMove: drag,
          onUp: (id, p) => who.remove(id),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF0E1A2B), 12);
    final line = pStroke(const Color(0x33FFFFFF), 2);
    cv.drawLine(const Offset(W / 2, 4), const Offset(W / 2, H - 4), line);
    cv.drawCircle(const Offset(W / 2, H / 2), 46, line);
    // 球门
    dRect(cv, Rect.fromLTWH(0, H / 2 - GH / 2, 10, GH), _cP2.withValues(alpha: 0.85), 4);
    dRect(cv, Rect.fromLTWH(W - 10, H / 2 - GH / 2, 10, GH), _cP1.withValues(alpha: 0.85), 4);
    // 冰球
    dCircle(cv, Offset(px, py), PR, const Color(0xFFF8FAFC));
    dCircle(cv, Offset(px, py), PR - 4, const Color(0xFFCBD5E1));
    // 球拍
    dCircle(cv, Offset(m1x, m1y), R, _cP1);
    dCircle(cv, Offset(m1x, m1y), R * 0.45, const Color(0xFF0369A1));
    dCircle(cv, Offset(m2x, m2y), R, _cP2);
    dCircle(cv, Offset(m2x, m2y), R * 0.45, const Color(0xFF9A3412));
    dText(cv, '$s1', const Offset(W / 2 - 34, 36), 34, _cP1, w: FontWeight.bold, align: 1);
    dText(cv, '$s2', const Offset(W / 2 + 34, 36), 34, _cP2, w: FontWeight.bold, align: 1);
  }
}

// ------------------------------------------------------------
// 3. 双人贪吃蛇
// ------------------------------------------------------------
class Snake2Game extends ArcadeGame {
  const Snake2Game({super.key});
  @override
  ArcadeState<Snake2Game> createState() => _Snake2State();
}

class _Snake2State extends ArcadeState<Snake2Game> {
  static const int cols = 20, rows = 26;
  static const double cell = 18, W = cols * cell, H = rows * cell;
  final math.Random rnd = math.Random();
  List<int> a = [], b = [];
  int da = 1, db = 3, na = 1, nb = 3; // 0 上 1 右 2 下 3 左
  int food = 0;
  double acc = 0;
  int sa = 0, sb = 0;
  static const double stepMs = 135;

  @override
  String get id => 'p2_snake';
  @override
  String get title => '双人贪吃蛇';
  @override
  String get hint => '上半屏滑动控制玩家1（绿蛇），下半屏滑动控制玩家2（橙蛇），撞墙/撞蛇判负';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    a = [6 * cols + 3, 6 * cols + 2, 6 * cols + 1];
    b = [(rows - 7) * cols + (cols - 4), (rows - 7) * cols + (cols - 3), (rows - 7) * cols + (cols - 2)];
    da = na = 1;
    db = nb = 3;
    sa = sb = 0;
    acc = 0;
    _placeFood();
  }

  void _placeFood() {
    final free = <int>[];
    for (int i = 0; i < cols * rows; i++) {
      if (!a.contains(i) && !b.contains(i)) free.add(i);
    }
    if (free.isEmpty) return;
    food = free[rnd.nextInt(free.length)];
  }

  int _next(int head, int dir) {
    int r = head ~/ cols, c = head % cols;
    if (dir == 0) r--;
    if (dir == 1) c++;
    if (dir == 2) r++;
    if (dir == 3) c--;
    if (r < 0 || r >= rows || c < 0 || c >= cols) return -1;
    return r * cols + c;
  }

  bool _dead(int h, List<int> own, List<int> other) {
    if (h < 0) return true;
    if (own.sublist(0, own.length - 1).contains(h)) return true;
    if (other.sublist(0, other.length - 1).contains(h)) return true;
    return false;
  }

  void _steer(int player, int d) {
    if (player == 1) {
      if ((d + 2) % 4 == da) return;
      na = d;
    } else {
      if ((d + 2) % 4 == db) return;
      nb = d;
    }
  }

  @override
  void step() {
    acc += 16;
    if (acc < stepMs) return;
    acc = 0;
    da = na;
    db = nb;
    final ha = _next(a.first, da);
    final hb = _next(b.first, db);
    final ad = _dead(ha, a, b);
    final bd = _dead(hb, b, a);
    final both = ha == hb && ha >= 0;
    if ((ad && bd) || (both && (ad || bd))) {
      end('平局！');
      return;
    }
    if (both) {
      end('平局！');
      return;
    }
    if (ad) {
      end('玩家 2 获胜');
      return;
    }
    if (bd) {
      end('玩家 1 获胜');
      return;
    }
    final aEat = ha == food, bEat = hb == food;
    a.insert(0, ha);
    b.insert(0, hb);
    if (aEat) {
      sa++;
    } else {
      a.removeLast();
    }
    if (bEat) {
      sb++;
    } else {
      b.removeLast();
    }
    if (aEat || bEat) _placeFood();
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final start = <int, Offset>{};
      final who = <int, int>{};

      void down(int id, Offset p) {
        start[id] = p;
        who[id] = p.dy < H * s / 2 ? 1 : 2;
      }

      void move(int id, Offset p) {
        final st = start[id];
        final w = who[id];
        if (st == null || w == null) return;
        final d = p - st;
        if (d.distance < 16) return;
        if (d.dx.abs() > d.dy.abs()) {
          _steer(w, d.dx > 0 ? 1 : 3);
        } else {
          _steer(w, d.dy > 0 ? 2 : 0);
        }
        start[id] = p;
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: down,
          onMove: move,
          onUp: (id, p) {
            start.remove(id);
            who.remove(id);
          },
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _cBg, 10);
    for (int i = 0; i < cols; i++) {
      for (int j = 0; j < rows; j++) {
        if ((i + j) % 2 == 0) dRect(cv, Rect.fromLTWH(i * cell, j * cell, cell, cell), const Color(0x0800FF88));
      }
    }
    // 中线
    final mid = pStroke(const Color(0x22FFFFFF), 1.5);
    cv.drawLine(Offset(0, H / 2), Offset(W, H / 2), mid);
    final fr = food ~/ cols, fc = food % cols;
    dEmoji(cv, '🍎', Offset((fc + 0.5) * cell, (fr + 0.5) * cell), cell * 1.05);
    for (int i = 0; i < a.length; i++) {
      final r = Rect.fromLTWH((a[i] % cols) * cell + 1, (a[i] ~/ cols) * cell + 1, cell - 2, cell - 2);
      final t = i / math.max(1, a.length);
      dRect(cv, r, i == 0 ? const Color(0xFF22C55E) : Color.lerp(const Color(0xFF4ADE80), const Color(0xFF0E7490), t)!, (cell - 2) * 0.3);
    }
    for (int i = 0; i < b.length; i++) {
      final r = Rect.fromLTWH((b[i] % cols) * cell + 1, (b[i] ~/ cols) * cell + 1, cell - 2, cell - 2);
      final t = i / math.max(1, b.length);
      dRect(cv, r, i == 0 ? const Color(0xFFFB923C) : Color.lerp(const Color(0xFFFDBA74), const Color(0xFFB45309), t)!, (cell - 2) * 0.3);
    }
    dText(cv, '玩家1  🍎 $sa', const Offset(8, 12), 12, const Color(0xFF86EFAC), w: FontWeight.w600);
    dText(cv, '玩家2  🍎 $sb', const Offset(W - 8, H - 12), 12, const Color(0xFFFDBA74), w: FontWeight.w600, align: 2);
  }
}

// ------------------------------------------------------------
// 4. 双人坦克大战
// ------------------------------------------------------------
class Tank2Game extends ArcadeGame {
  const Tank2Game({super.key});
  @override
  ArcadeState<Tank2Game> createState() => _Tank2State();
}

class _Bullet2 {
  double x, y, vx, vy;
  final int owner;
  _Bullet2(this.x, this.y, this.vx, this.vy, this.owner);
}

class _Tank2State extends ArcadeState<Tank2Game> {
  static const double W = 360, H = 520;
  final math.Random rnd = math.Random();
  double x1 = 70, y1 = H / 2, a1 = 0, x2 = W - 70, y2 = H / 2, a2 = math.pi;
  double mvx1 = 0, mvy1 = 0, mvx2 = 0, mvy2 = 0;
  int cd1 = 20, cd2 = 20;
  int s1 = 0, s2 = 0;
  final List<_Bullet2> bullets = [];
  // 虚拟摇杆
  int joy = 0;
  Offset joyOrigin = Offset.zero;

  @override
  String get id => 'p2_tank';
  @override
  String get title => '双人坦克大战';
  @override
  String get hint => '左半屏拖动控制玩家1，右半屏拖动控制玩家2；坦克自动开火，先命中 5 次获胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    x1 = 70;
    y1 = H / 2;
    a1 = 0;
    x2 = W - 70;
    y2 = H / 2;
    a2 = math.pi;
    mvx1 = mvy1 = mvx2 = mvy2 = 0;
    cd1 = cd2 = 30;
    s1 = s2 = 0;
    bullets.clear();
    joy = 0;
  }

  void _fire(int who) {
    final x = who == 1 ? x1 : x2, y = who == 1 ? y1 : y2, a = who == 1 ? a1 : a2;
    bullets.add(_Bullet2(x + math.cos(a) * 22, y + math.sin(a) * 22, math.cos(a) * 6.2, math.sin(a) * 6.2, who));
  }

  void _hit(int victim) {
    if (victim == 2) {
      s1++;
      if (s1 >= 5) {
        end('玩家 1 获胜');
        return;
      }
    } else {
      s2++;
      if (s2 >= 5) {
        end('玩家 2 获胜');
        return;
      }
    }
    x1 = 70;
    y1 = H / 2 + (rnd.nextDouble() - 0.5) * 160;
    x2 = W - 70;
    y2 = H / 2 + (rnd.nextDouble() - 0.5) * 160;
    a1 = 0;
    a2 = math.pi;
    bullets.clear();
    cd1 = cd2 = 40;
  }

  @override
  void step() {
    x1 = clampD(x1 + mvx1 * 2.4, 22, W - 22);
    y1 = clampD(y1 + mvy1 * 2.4, 22, H - 22);
    x2 = clampD(x2 + mvx2 * 2.4, 22, W - 22);
    y2 = clampD(y2 + mvy2 * 2.4, 22, H - 22);
    if (--cd1 <= 0) {
      cd1 = 46;
      _fire(1);
    }
    if (--cd2 <= 0) {
      cd2 = 46;
      _fire(2);
    }
    for (final b in bullets) {
      b.x += b.vx;
      b.y += b.vy;
    }
    for (int i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      if (b.x < -10 || b.x > W + 10 || b.y < -10 || b.y > H + 10) {
        bullets.removeAt(i);
        continue;
      }
      if (b.owner == 1 && (b.x - x2).abs() < 17 && (b.y - y2).abs() < 17) {
        bullets.removeAt(i);
        _hit(2);
        if (over) return;
        break;
      }
      if (b.owner == 2 && (b.x - x1).abs() < 17 && (b.y - y1).abs() < 17) {
        bullets.removeAt(i);
        _hit(1);
        if (over) return;
        break;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final who = <int, int>{};
      final origin = <int, Offset>{};

      void start(int id, Offset p) {
        final w = p.dx / s < W / 2 ? 1 : 2;
        who[id] = w;
        origin[id] = p;
        if (w == 1) {
          mvx1 = mvy1 = 0;
        } else {
          mvx2 = mvy2 = 0;
        }
      }

      void move(int id, Offset p) {
        final w = who[id];
        final o = origin[id];
        if (w == null || o == null) return;
        final v = p - o;
        if (v.distance < 10) {
          if (w == 1) {
            mvx1 = mvy1 = 0;
          } else {
            mvx2 = mvy2 = 0;
          }
          return;
        }
        final a = math.atan2(v.dy, v.dx);
        final m = ((v.distance - 10) / 36).clamp(0.35, 1.0);
        if (w == 1) {
          a1 = a;
          mvx1 = math.cos(a) * m;
          mvy1 = math.sin(a) * m;
        } else {
          a2 = a;
          mvx2 = math.cos(a) * m;
          mvy2 = math.sin(a) * m;
        }
      }

      void endPan(int id, Offset p) {
        final w = who.remove(id);
        origin.remove(id);
        if (w == 1) {
          mvx1 = mvy1 = 0;
        } else if (w == 2) {
          mvx2 = mvy2 = 0;
        }
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: start,
          onMove: move,
          onUp: endPan,
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _tank(Canvas cv, double x, double y, double a, Color col) {
    final dark = Color.lerp(col, Colors.black, 0.45)!;
    cv.save();
    cv.translate(x, y);
    cv.rotate(a);
    dRect(cv, const Rect.fromLTWH(-17, -18, 36, 9), dark, 3);
    dRect(cv, const Rect.fromLTWH(-17, 9, 36, 9), dark, 3);
    final tread = pStroke(const Color(0x55000000), 1.2);
    for (double tx = -13; tx <= 15; tx += 5) {
      cv.drawLine(Offset(tx, -18), Offset(tx, -9), tread);
      cv.drawLine(Offset(tx, 9), Offset(tx, 18), tread);
    }
    dRect(cv, const Rect.fromLTWH(-15, -12, 30, 24), col, 5);
    dRect(cv, const Rect.fromLTWH(-11, -8, 22, 6), const Color(0x33FFFFFF), 3);
    dRect(cv, const Rect.fromLTWH(0, -3.5, 33, 7), dark, 3);
    dRect(cv, const Rect.fromLTWH(28, -5, 7, 10), col, 2);
    dCircle(cv, const Offset(0, 0), 9, col);
    cv.drawCircle(const Offset(0, 0), 9, pStroke(dark, 1.6));
    dCircle(cv, const Offset(0, 0), 3.6, const Color(0xCCFFFFFF));
    cv.restore();
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _cBg, 12);
    final grid = pStroke(const Color(0x0AFFFFFF), 1);
    for (double x = 0; x < W; x += 36) {
      cv.drawLine(Offset(x, 0), Offset(x, H), grid);
    }
    for (double y = 0; y < H; y += 36) {
      cv.drawLine(Offset(0, y), Offset(W, y), grid);
    }
    for (final b in bullets) {
      dCircle(cv, Offset(b.x, b.y), 3.2, b.owner == 1 ? _cP1 : _cP2);
    }
    _tank(cv, x1, y1, a1, _cP1);
    _tank(cv, x2, y2, a2, _cP2);
    dText(cv, '$s1', const Offset(W / 2 - 34, 30), 30, _cP1, w: FontWeight.bold, align: 1);
    dText(cv, '$s2', const Offset(W / 2 + 34, 30), 30, _cP2, w: FontWeight.bold, align: 1);
  }
}

// ------------------------------------------------------------
// 5. 双人俄罗斯方块
// ------------------------------------------------------------
const List<List<List<int>>> _kShapes2 = [
  [[0, 0, 0, 0], [1, 1, 1, 1], [0, 0, 0, 0], [0, 0, 0, 0]], // I
  [[1, 0, 0], [1, 1, 1], [0, 0, 0]], // J
  [[0, 0, 1], [1, 1, 1], [0, 0, 0]], // L
  [[1, 1], [1, 1]], // O
  [[0, 1, 1], [1, 1, 0], [0, 0, 0]], // S
  [[0, 1, 0], [1, 1, 1], [0, 0, 0]], // T
  [[1, 1, 0], [0, 1, 1], [0, 0, 0]], // Z
];

const List<Color> _kColors2 = [
  Color(0xFF22D3EE),
  Color(0xFF3B82F6),
  Color(0xFFF59E0B),
  Color(0xFFFDE047),
  Color(0xFF22C55E),
  Color(0xFFA855F7),
  Color(0xFFEF4444),
];

List<List<int>> _rotCW(List<List<int>> m) {
  final n = m.length;
  return [for (int i = 0; i < n; i++) [for (int j = 0; j < n; j++) m[n - 1 - j][i]]];
}

final List<List<List<List<int>>>> _kRots2 = () {
  final res = <List<List<List<int>>>>[];
  for (final s in _kShapes2) {
    final rots = <List<List<int>>>[s];
    for (int i = 0; i < 3; i++) {
      rots.add(_rotCW(rots.last));
    }
    res.add(rots);
  }
  return res;
}();

class _T2 {
  int type, rot, x, y;
  _T2(this.type, this.rot, this.x, this.y);
  List<List<int>> get cells => _kRots2[type][rot];
}

class _T2Board {
  static const int cols = 10, rows = 16;
  late List<List<int>> grid;
  _T2? cur;
  int nextType = 0;
  double acc = 0;
  int lines = 0;
  bool dead = false;
  final math.Random rnd;
  _T2Board(this.rnd) {
    grid = List.generate(rows, (_) => List.filled(cols, 0));
    nextType = rnd.nextInt(7);
    spawn();
  }

  void spawn() {
    final t = nextType;
    nextType = rnd.nextInt(7);
    final n = _kShapes2[t].length;
    cur = _T2(t, 0, (cols - n) ~/ 2, t == 0 ? -1 : 0);
    if (!can(cur!.type, cur!.rot, cur!.x, cur!.y)) dead = true;
  }

  bool can(int type, int rot, int x, int y) {
    final cells = _kRots2[type][rot];
    final n = cells.length;
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) {
        if (cells[i][j] == 0) continue;
        final gx = x + j, gy = y + i;
        if (gx < 0 || gx >= cols || gy >= rows) return false;
        if (gy >= 0 && grid[gy][gx] != 0) return false;
      }
    }
    return true;
  }

  void lock() {
    final c = cur!;
    final cells = c.cells;
    for (int i = 0; i < cells.length; i++) {
      for (int j = 0; j < cells.length; j++) {
        if (cells[i][j] == 0) continue;
        final gy = c.y + i, gx = c.x + j;
        if (gy >= 0 && gy < rows && gx >= 0 && gx < cols) grid[gy][gx] = c.type + 1;
      }
    }
    // 消行
    int cleared = 0;
    for (int r = rows - 1; r >= 0; r--) {
      if (grid[r].every((v) => v != 0)) {
        grid.removeAt(r);
        grid.insert(0, List.filled(cols, 0));
        cleared++;
        r++;
      }
    }
    lines += cleared;
    spawn();
  }

  void move(int dx) {
    final c = cur;
    if (c == null) return;
    if (can(c.type, c.rot, c.x + dx, c.y)) c.x += dx;
  }

  void rotate() {
    final c = cur;
    if (c == null) return;
    final nr = (c.rot + 1) % 4;
    for (final k in [0, -1, 1, -2, 2]) {
      if (can(c.type, nr, c.x + k, c.y)) {
        c.rot = nr;
        c.x += k;
        return;
      }
    }
  }

  void down() {
    final c = cur;
    if (c == null) return;
    if (can(c.type, c.rot, c.x, c.y + 1)) {
      c.y++;
    } else {
      lock();
    }
  }

  void hardDrop() {
    final c = cur;
    if (c == null) return;
    while (can(c.type, c.rot, c.x, c.y + 1)) {
      c.y++;
    }
    lock();
  }
}

class Tetris2Game extends ArcadeGame {
  const Tetris2Game({super.key});
  @override
  ArcadeState<Tetris2Game> createState() => _Tetris2State();
}

class _Tetris2State extends ArcadeState<Tetris2Game> {
  static const double cell = 17, bw = 10 * cell, bh = 16 * cell, gap = 8, top = 26;
  static const double W = bw * 2 + gap + 12, H = bh + top + 12;
  final math.Random rnd = math.Random();
  late _T2Board p1, p2;

  @override
  String get id => 'p2_tetris';
  @override
  String get title => '双人俄罗斯方块';
  @override
  String get hint => '各自点自己的场地：左右两侧移动、中间旋转、底部速降；谁先堆满谁输';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    p1 = _T2Board(rnd);
    p2 = _T2Board(rnd);
  }

  @override
  void step() {
    for (final b in [p1, p2]) {
      if (b.dead) continue;
      b.acc += 16;
      if (b.acc >= 420) {
        b.acc = 0;
        b.down();
      }
    }
    if (p1.dead || p2.dead) {
      if (p1.dead && p2.dead) {
        end('平局！');
      } else if (p1.dead) {
        end('玩家 2 获胜');
      } else {
        end('玩家 1 获胜');
      }
      return;
    }
    setState(() {});
  }

  void _tap(int who, double lx, double ly) {
    // lx, ly 为相对于该玩家场地的坐标
    final b = who == 1 ? p1 : p2;
    if (b.dead) return;
    if (ly > bh * 0.74) {
      b.hardDrop();
    } else if (lx < bw / 3) {
      b.move(-1);
    } else if (lx > bw * 2 / 3) {
      b.move(1);
    } else {
      b.rotate();
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      void tap(Offset p) {
        final x = p.dx / s - 6, y = p.dy / s - top;
        if (y < 0) return;
        if (x < bw) {
          _tap(1, x, y);
        } else if (x > bw + gap) {
          _tap(2, x - bw - gap, y);
        }
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: (id, p) => tap(p),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _board(Canvas cv, _T2Board b, double ox, Color tint, String label) {
    final rect = Rect.fromLTWH(ox, top, bw, bh);
    dRect(cv, rect.inflate(3), const Color(0xFF111A2C), 8);
    final gridLine = pStroke(const Color(0x10FFFFFF), 1);
    for (int i = 0; i <= 10; i++) {
      cv.drawLine(Offset(ox + i * cell, top), Offset(ox + i * cell, top + bh), gridLine);
    }
    for (int j = 0; j <= 16; j++) {
      cv.drawLine(Offset(ox, top + j * cell), Offset(ox + bw, top + j * cell), gridLine);
    }
    for (int r = 0; r < 16; r++) {
      for (int c = 0; c < 10; c++) {
        final v = b.grid[r][c];
        if (v == 0) continue;
        final rr = Rect.fromLTWH(ox + c * cell + 1, top + r * cell + 1, cell - 2, cell - 2);
        dRect(cv, rr, _kColors2[v - 1], 3);
      }
    }
    final cur = b.cur;
    if (cur != null && !b.dead) {
      final cells = cur.cells;
      for (int i = 0; i < cells.length; i++) {
        for (int j = 0; j < cells.length; j++) {
          if (cells[i][j] == 0) continue;
          final gy = cur.y + i, gx = cur.x + j;
          if (gy < 0) continue;
          final rr = Rect.fromLTWH(ox + gx * cell + 1, top + gy * cell + 1, cell - 2, cell - 2);
          dRect(cv, rr, _kColors2[cur.type], 3);
        }
      }
    }
    dText(cv, label, Offset(ox + 2, top - 13), 12, tint, w: FontWeight.w600);
    dText(cv, '${b.lines} 行', Offset(ox + bw - 2, top - 13), 12, tint.withValues(alpha: 0.75), align: 2);
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _cBg, 12);
    _board(cv, p1, 6, _cP1, '玩家1');
    _board(cv, p2, 6 + bw + gap, _cP2, '玩家2');
  }
}

// ------------------------------------------------------------
// 6. 双人反应对决
// ------------------------------------------------------------
class Reaction2Game extends ArcadeGame {
  const Reaction2Game({super.key});
  @override
  ArcadeState<Reaction2Game> createState() => _Reaction2State();
}

class _Reaction2State extends ArcadeState<Reaction2Game> {
  final math.Random rnd = math.Random();
  int phase = 0; // 0 等待 1 抢答 2 回合结果
  int waitTicks = 0;
  int resultTicks = 0;
  int s1 = 0, s2 = 0;
  String msg = '';

  @override
  String get id => 'p2_reaction';
  @override
  String get title => '双人反应对决';
  @override
  String get hint => '变绿后抢先点击自己的一半屏幕，抢跑判对方得分；先得 3 分获胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    phase = 0;
    s1 = s2 = 0;
    msg = '';
    _wait();
  }

  void _wait() {
    phase = 0;
    waitTicks = 90 + rnd.nextInt(170);
  }

  void _tap(int who) {
    if (over) return;
    if (phase == 0) {
      // 抢跑
      if (who == 1) {
        s2++;
      } else {
        s1++;
      }
      msg = '玩家 $who 抢跑，${who == 1 ? '玩家 2' : '玩家 1'} 得分';
      _roundEnd();
    } else if (phase == 1) {
      if (who == 1) {
        s1++;
      } else {
        s2++;
      }
      msg = '玩家 $who 抢答成功';
      _roundEnd();
    }
  }

  void _roundEnd() {
    if (s1 >= 3 || s2 >= 3) {
      end(s1 > s2 ? '玩家 1 获胜' : '玩家 2 获胜');
      return;
    }
    phase = 2;
    resultTicks = 75;
  }

  @override
  void step() {
    if (phase == 0) {
      waitTicks--;
      if (waitTicks <= 0) phase = 1;
      setState(() {});
    } else if (phase == 2) {
      resultTicks--;
      if (resultTicks <= 0) _wait();
      setState(() {});
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      return MultiTouch(
        onDown: (id, p) => _tap(p.dx < box.maxWidth / 2 ? 1 : 2),
        child: CustomPaint(
          size: Size(box.maxWidth, box.maxHeight),
          painter: Painter2((cv, sz) {
            final w = sz.width, h = sz.height;
            final bg = phase == 0 ? const Color(0xFFB3261E) : (phase == 1 ? const Color(0xFF1E8E3E) : const Color(0xFF1E293B));
            dRect(cv, Rect.fromLTWH(0, 0, w, h), bg, 0);
            cv.drawLine(Offset(w / 2, 0), Offset(w / 2, h), pStroke(const Color(0x55FFFFFF), 2));
            dText(cv, '玩家 1', Offset(w * 0.25, 48), 20, _cP1, w: FontWeight.bold, align: 1);
            dText(cv, '玩家 2', Offset(w * 0.75, 48), 20, _cP2, w: FontWeight.bold, align: 1);
            dText(cv, '$s1', Offset(w * 0.25, 100), 46, Colors.white, w: FontWeight.bold, align: 1);
            dText(cv, '$s2', Offset(w * 0.75, 100), 46, Colors.white, w: FontWeight.bold, align: 1);
            final title = phase == 0 ? '等待…' : (phase == 1 ? '抢！' : (msg.isEmpty ? '' : msg));
            final fs = phase == 1 ? 54.0 : (phase == 2 ? 17.0 : 34.0);
            dText(cv, title, Offset(w / 2, h * 0.46), fs, Colors.white, w: FontWeight.bold, align: 1);
            if (phase != 2) dText(cv, phase == 1 ? '点击自己这一半屏幕' : '变绿后立刻点击自己的一半', Offset(w / 2, h * 0.58), 13, const Color(0xCCFFFFFF), align: 1);
            dText(cv, '先得 3 分获胜', Offset(w / 2, h - 24), 12, const Color(0x99FFFFFF), align: 1);
          }),
        ),
      );
    });
  }
}

// ------------------------------------------------------------
// 7. 双人拔河
// ------------------------------------------------------------
class Tug2Game extends ArcadeGame {
  const Tug2Game({super.key});
  @override
  ArcadeState<Tug2Game> createState() => _Tug2State();
}

class _Tug2State extends ArcadeState<Tug2Game> {
  double pos = 0; // -1 = 玩家1 胜，+1 = 玩家2 胜
  int n1 = 0, n2 = 0;

  @override
  String get id => 'p2_tug';
  @override
  String get title => '双人拔河';
  @override
  String get hint => '疯狂点击自己那一半屏幕，把绳子拉到自己这边就赢';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    pos = 0;
    n1 = n2 = 0;
  }

  @override
  void step() {
    pos *= 0.994;
    setState(() {});
  }

  void _tap(int who) {
    if (over) return;
    if (who == 1) {
      pos -= 0.028;
      n1++;
    } else {
      pos += 0.028;
      n2++;
    }
    setState(() {});
    if (pos <= -1) {
      end('玩家 1 获胜');
    } else if (pos >= 1) {
      end('玩家 2 获胜');
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      return MultiTouch(
        onDown: (id, p) => _tap(p.dx < box.maxWidth / 2 ? 1 : 2),
        child: CustomPaint(
          size: Size(box.maxWidth, box.maxHeight),
          painter: Painter2((cv, sz) {
            final w = sz.width, h = sz.height;
            dRect(cv, Rect.fromLTWH(0, 0, w, h), const Color(0xFF0E1726), 0);
            cv.drawLine(Offset(w / 2, 0), Offset(w / 2, h), pStroke(const Color(0x33FFFFFF), 2));
            // 进度条
            final bar = Rect.fromLTWH(w * 0.1, 60, w * 0.8, 14);
            dRect(cv, bar, const Color(0xFF1F2937), 7);
            final mid = w / 2;
            final kx = mid + pos * (w * 0.36);
            dRect(cv, Rect.fromLTWH(math.min(mid, kx), 60, (kx - mid).abs(), 14), pos < 0 ? _cP1 : _cP2, 7);
            dCircle(cv, Offset(kx, 67), 11, Colors.white);
            // 绳子与角色
            final y = h * 0.56;
            dLine(cv, Offset(w * 0.12, y), Offset(w * 0.88, y), const Color(0xFFD6B98C), 5);
            final x1 = w * 0.12 + (pos + 1) / 2 * w * 0.1;
            final x2 = w * 0.88 + (pos + 1) / 2 * w * 0.1;
            dEmoji(cv, '🧑', Offset(x1, y - 34), 46);
            dEmoji(cv, '🧑', Offset(x2, y - 34), 46);
            dCircle(cv, Offset(kx, y), 9, const Color(0xFFEF4444));
            dText(cv, '玩家 1', Offset(w * 0.22, y + 54), 18, _cP1, w: FontWeight.bold, align: 1);
            dText(cv, '玩家 2', Offset(w * 0.78, y + 54), 18, _cP2, w: FontWeight.bold, align: 1);
            dText(cv, '$n1', Offset(w * 0.22, y + 84), 26, Colors.white, w: FontWeight.bold, align: 1);
            dText(cv, '$n2', Offset(w * 0.78, y + 84), 26, Colors.white, w: FontWeight.bold, align: 1);
            dText(cv, '点击左半屏', Offset(w * 0.22, y + 128), 12, const Color(0x99FFFFFF), align: 1);
            dText(cv, '点击右半屏', Offset(w * 0.78, y + 128), 12, const Color(0x99FFFFFF), align: 1);
          }),
        ),
      );
    });
  }
}

// ------------------------------------------------------------
// 8. 双人躲避球
// ------------------------------------------------------------
class _Ball2 {
  double x, y, vy, r;
  _Ball2(this.x, this.y, this.vy, this.r);
}

class Dodge2Game extends ArcadeGame {
  const Dodge2Game({super.key});
  @override
  ArcadeState<Dodge2Game> createState() => _Dodge2State();
}

class _Dodge2State extends ArcadeState<Dodge2Game> {
  static const double W = 360, H = 520;
  final math.Random rnd = math.Random();
  double p1x = W * 0.25, p2x = W * 0.75;
  final List<_Ball2> balls = [];
  int spawnAcc = 0;
  int round = 1;
  int w1 = 0, w2 = 0;
  int pauseTicks = 0;
  bool roundOver = false;

  @override
  String get id => 'p2_dodge';
  @override
  String get title => '双人躲避球';
  @override
  String get hint => '在各自半屏左右拖动躲开红球，被砸中输掉一局，三局两胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    p1x = W * 0.25;
    p2x = W * 0.75;
    balls.clear();
    spawnAcc = 0;
    round = 1;
    w1 = w2 = 0;
    pauseTicks = 0;
    roundOver = false;
  }

  void _nextRound(int winner) {
    if (winner == 1) {
      w1++;
    } else {
      w2++;
    }
    if (w1 >= 2 || w2 >= 2) {
      end(w1 > w2 ? '玩家 1 获胜' : '玩家 2 获胜');
      return;
    }
    round++;
    roundOver = true;
    pauseTicks = 90;
  }

  @override
  void step() {
    if (roundOver) {
      if (--pauseTicks <= 0) {
        roundOver = false;
        balls.clear();
        spawnAcc = 0;
        p1x = W * 0.25;
        p2x = W * 0.75;
      }
      setState(() {});
      return;
    }
    final speed = 2.4 + round * 0.5 + balls.length * 0.02;
    spawnAcc++;
    if (spawnAcc >= 20) {
      spawnAcc = 0;
      balls.add(_Ball2(16 + rnd.nextDouble() * (W - 32), -14, speed + rnd.nextDouble() * 1.2, 11 + rnd.nextDouble() * 5));
    }
    for (int i = balls.length - 1; i >= 0; i--) {
      final b = balls[i];
      b.y += b.vy;
      if (b.y - b.r > H) {
        balls.removeAt(i);
        continue;
      }
      if ((b.x - p1x).abs() < 15 + b.r && (b.y - (H - 52)).abs() < 15 + b.r) {
        _nextRound(2);
        return;
      }
      if ((b.x - p2x).abs() < 15 + b.r && (b.y - (H - 100)).abs() < 15 + b.r) {
        _nextRound(1);
        return;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final who = <int, int>{};
      void drag(int id, Offset p) {
        final w = who[id];
        if (w == null) return;
        final lx = p.dx / s;
        if (w == 1) {
          p1x = clampD(lx, 16, W / 2 - 16);
        } else {
          p2x = clampD(lx, W / 2 + 16, W - 16);
        }
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: (id, p) {
            who[id] = p.dx / s < W / 2 ? 1 : 2;
            drag(id, p);
          },
          onMove: drag,
          onUp: (id, p) => who.remove(id),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _cBg, 12);
    cv.drawLine(const Offset(W / 2, 0), const Offset(W / 2, H), pStroke(const Color(0x22FFFFFF), 1.5));
    for (final b in balls) {
      dCircle(cv, Offset(b.x, b.y), b.r, const Color(0xFFEF4444));
      dCircle(cv, Offset(b.x - b.r * 0.3, b.y - b.r * 0.3), b.r * 0.3, const Color(0x55FFFFFF));
    }
    // 玩家 1（上排通道）与玩家 2（下排通道）
    dRect(cv, Rect.fromLTWH(p1x - 14, H - 52 - 14, 28, 28), _cP1, 8);
    dRect(cv, Rect.fromLTWH(p2x - 14, H - 100 - 14, 28, 28), _cP2, 8);
    dText(cv, '玩家1', Offset(p1x, H - 52 - 30), 11, _cP1, align: 1);
    dText(cv, '玩家2', Offset(p2x, H - 100 - 30), 11, _cP2, align: 1);
    dText(cv, '第 $round 局  $w1 : $w2', const Offset(W / 2, 20), 15, Colors.white70, w: FontWeight.w600, align: 1);
    if (roundOver) dText(cv, '准备下一局…', const Offset(W / 2, H * 0.42), 22, Colors.white, w: FontWeight.bold, align: 1);
  }
}

// ------------------------------------------------------------
// 9. 双人像素小鸟
// ------------------------------------------------------------
class _Pipe2 {
  double x;
  final double top;
  bool passed = false;
  _Pipe2(this.x, this.top);
}

class _Bird2World {
  double y = 140, vy = 0;
  final List<_Pipe2> pipes = [];
  int score = 0;
  int spawnAcc = 0;
  bool dead = false;
}

class Flappy2Game extends ArcadeGame {
  const Flappy2Game({super.key});
  @override
  ArcadeState<Flappy2Game> createState() => _Flappy2State();
}

class _Flappy2State extends ArcadeState<Flappy2Game> {
  static const double W = 360, halfH = 280, floorY = 246, bx = 80, gap = 112;
  final math.Random rnd = math.Random();
  _Bird2World a = _Bird2World(), b = _Bird2World();
  int t = 0;

  @override
  String get id => 'p2_flappy';
  @override
  String get title => '双人像素小鸟';
  @override
  String get hint => '上半屏点击控制玩家1，下半屏点击控制玩家2；撞管道或落地就输';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    a = _Bird2World();
    b = _Bird2World();
    t = 0;
  }

  void _flap(_Bird2World wd) {
    if (wd.dead || over) return;
    wd.vy = -5.0;
  }

  void _update(_Bird2World wd, bool first) {
    if (wd.dead) return;
    wd.vy += 0.38;
    wd.y += wd.vy;
    if (wd.y < 14) {
      wd.y = 14;
      wd.vy = 0;
    }
    if (wd.y > floorY - 10) {
      wd.dead = true;
      return;
    }
    wd.spawnAcc++;
    if (wd.spawnAcc >= 92) {
      wd.spawnAcc = 0;
      final top = 30 + rnd.nextDouble() * (floorY - gap - 60);
      wd.pipes.add(_Pipe2(W + 20, top));
    }
    for (final p in wd.pipes) {
      p.x -= 2.4;
      if (!p.passed && p.x + 26 < bx) {
        p.passed = true;
        wd.score++;
      }
      if (bx + 11 > p.x && bx - 11 < p.x + 52) {
        if (wd.y - 10 < p.top || wd.y + 10 > p.top + gap) {
          wd.dead = true;
          return;
        }
      }
    }
    wd.pipes.removeWhere((p) => p.x < -60);
  }

  @override
  void step() {
    t++;
    _update(a, true);
    _update(b, false);
    if (a.dead || b.dead) {
      if (a.dead && b.dead) {
        end('平局！');
      } else if (a.dead) {
        end('玩家 2 获胜');
      } else {
        end('玩家 1 获胜');
      }
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / (halfH * 2));
      final w = W * s, h = halfH * 2 * s;
      return SizedBox(
        width: w,
        height: h,
        child: MultiTouch(
          onDown: (id, p) => _flap(p.dy < h / 2 ? a : b),
          child: CustomPaint(
            size: Size(w, h),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paintWorld(cv, a, 0, '玩家 1', _cP1);
              _paintWorld(cv, b, halfH, '玩家 2', _cP2);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paintWorld(Canvas cv, _Bird2World wd, double oy, String label, Color tint) {
    cv.save();
    cv.translate(0, oy);
    dRect(cv, const Rect.fromLTWH(0, 0, W, halfH), const Color(0xFF7DD3FC), 0);
    // 云
    dCircle(cv, const Offset(60, 50), 18, const Color(0xCCFFFFFF));
    dCircle(cv, const Offset(82, 46), 22, const Color(0xCCFFFFFF));
    dCircle(cv, const Offset(290, 96), 16, const Color(0xBBFFFFFF));
    // 管道
    for (final p in wd.pipes) {
      dRect(cv, Rect.fromLTWH(p.x, 0, 52, p.top), const Color(0xFF22C55E), 2);
      dRect(cv, Rect.fromLTWH(p.x - 4, p.top - 16, 60, 16), const Color(0xFF16A34A), 3);
      dRect(cv, Rect.fromLTWH(p.x, p.top + gap, 52, floorY - (p.top + gap)), const Color(0xFF22C55E), 2);
      dRect(cv, Rect.fromLTWH(p.x - 4, p.top + gap, 60, 16), const Color(0xFF16A34A), 3);
    }
    // 地面
    dRect(cv, const Rect.fromLTWH(0, floorY, W, halfH - floorY), const Color(0xFFDEB97A), 0);
    dRect(cv, const Rect.fromLTWH(0, floorY, W, 4), const Color(0xFFB98F4E), 0);
    // 小鸟
    cv.save();
    cv.translate(bx, wd.y);
    cv.rotate(clampD(wd.vy / 14, -0.5, 0.9));
    dCircle(cv, Offset.zero, 12, const Color(0xFFFDE047));
    dCircle(cv, const Offset(5, -4), 3.5, Colors.white);
    dCircle(cv, const Offset(6, -4), 1.8, Colors.black);
    final beak = Path()
      ..moveTo(11, -1)
      ..lineTo(20, 2)
      ..lineTo(11, 5)
      ..close();
    cv.drawPath(beak, pFill(const Color(0xFFF97316)));
    dRect(cv, const Rect.fromLTWH(-6, 1, 9, 6), const Color(0xFFFACC15), 3);
    cv.restore();
    // 分数与标签
    dText(cv, '$label  ${wd.score}', const Offset(10, 16), 13, Colors.white, w: FontWeight.bold);
    dText(cv, '$label', const Offset(W - 10, 16), 12, tint.withValues(alpha: 0.9), align: 2);
    dText(cv, '${wd.score}', const Offset(W / 2, 34), 34, Colors.white, w: FontWeight.bold, align: 1);
    cv.restore();
    // 分隔
    dRect(cv, Rect.fromLTWH(0, oy + halfH - 2, W, 4), const Color(0xFF0B1220), 0);
  }
}
