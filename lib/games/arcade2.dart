import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 弹珠台 ============
class PinballGame extends ArcadeGame {
  @override
  ArcadeState<PinballGame> createState() => _PinballState();
}

class _PinballState extends ArcadeState<PinballGame> {
  static const double W = 360, H = 560, R = 9;
  final math.Random rnd = math.Random();
  double bx = W - 50, by = H - 40, vx = 0, vy = 0;
  bool launched = false;
  double leftAng = 0.5, rightAng = 0.5;
  bool leftPress = false, rightPress = false;
  int balls = 3;
  double t = 0;
  final List<double> bumperFlash = [0, 0, 0];
  Offset _pivotL = const Offset(70, 470), _pivotR = const Offset(W - 70, 470);

  @override
  String get id => 'pinball';
  @override
  String get title => '弹珠台';
  @override
  String get hint => '点击底部发射弹珠；按住屏幕左/右半边控制左右挡板，击中圆形弹珠得分';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    bx = W - 50;
    by = H - 40;
    vx = 0;
    vy = 0;
    launched = false;
    leftAng = 0.5;
    rightAng = 0.5;
    balls = 3;
    t = 0;
  }

  Offset _tip(Offset pivot, double ang, bool left) {
    final a = left ? ang : math.pi - ang;
    return pivot + Offset(math.cos(a) * 66, math.sin(a) * 66);
  }

  void _bounceSeg(Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    double tt = ((bx - a.dx) * ab.dx + (by - a.dy) * ab.dy) / len2;
    tt = clampD(tt, 0, 1);
    final c = a + ab * tt;
    final dx = bx - c.dx, dy = by - c.dy;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d < R + 4 && d > 0.001) {
      final nx = dx / d, ny = dy / d;
      bx = c.dx + nx * (R + 4);
      by = c.dy + ny * (R + 4);
      final dot = vx * nx + vy * ny;
      vx = (vx - 2 * dot * nx) * 0.85 + nx * 3;
      vy = (vy - 2 * dot * ny) * 0.85 + ny * 3;
    }
  }

  @override
  void step() {
    t += 0.016;
    leftAng += ((leftPress ? 0 : 0.5) - leftAng) * 0.35;
    rightAng += ((rightPress ? 0 : 0.5) - rightAng) * 0.35;
    for (int i = 0; i < 3; i++) {
      bumperFlash[i] = math.max(0, bumperFlash[i] - 0.05);
    }
    if (!launched) {
      setState(() {});
      return;
    }
    vy += 0.22;
    bx += vx;
    by += vy;
    vx *= 0.998;
    if (bx - R < 4) {
      bx = R + 4;
      vx = vx.abs() * 0.9;
    }
    if (bx + R > W - 4) {
      bx = W - R - 4;
      vx = -vx.abs() * 0.9;
    }
    if (by - R < 4) {
      by = R + 4;
      vy = vy.abs() * 0.9;
    }
    // 圆形弹珠
    final bumpers = [Offset(110, 130), Offset(180, 90), Offset(250, 130)];
    for (int i = 0; i < 3; i++) {
      final b = bumpers[i];
      final dx = bx - b.dx, dy = by - b.dy;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 24 + R && d > 0.01) {
        final nx = dx / d, ny = dy / d;
        bx = b.dx + nx * (24 + R);
        by = b.dy + ny * (24 + R);
        final dot = vx * nx + vy * ny;
        vx = (vx - 2 * dot * nx) * 1.05 + nx * 5;
        vy = (vy - 2 * dot * ny) * 1.05 + ny * 5;
        bumperFlash[i] = 1;
        score += 100;
      }
    }
    // 挡板
    _bounceSeg(_pivotL, _tip(_pivotL, leftAng, true));
    _bounceSeg(_pivotR, _tip(_pivotR, rightAng, false));
    // 发射轨道墙
    if (by > 460 && bx > W - 50) {
      if (bx < W - 40) {
        bx = W - 40;
        vx = vx.abs();
      }
    }
    if (by > H + 20) {
      balls--;
      if (balls <= 0) {
        end();
        return;
      }
      bx = W - 50;
      by = H - 40;
      vx = 0;
      vy = 0;
      launched = false;
    }
    setState(() {});
  }

  void _down(Offset p, double s) {
    final lp = p / s;
    if (!launched) {
      launched = true;
      vx = -1.5;
      vy = -19;
      return;
    }
    if (lp.dx < W / 2) {
      leftPress = true;
    } else {
      rightPress = true;
    }
  }

  void _up() {
    leftPress = false;
    rightPress = false;
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _down(d.localPosition, s),
          onPanEnd: (_) => _up(),
          onPanCancel: _up,
          onTapUp: (_) => _up(),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF0B1020));
    cv.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, 4, W - 8, H - 8), const Radius.circular(14)), pStroke(const Color(0x4460A5FA), 3));
    // 弹珠
    final bumpers = [const Offset(110, 130), const Offset(180, 90), const Offset(250, 130)];
    for (int i = 0; i < 3; i++) {
      dCircle(cv, bumpers[i], 24, Color.lerp(const Color(0xFF2563EB), const Color(0xFFFFD54F), bumperFlash[i])!);
      dCircle(cv, bumpers[i], 14, const Color(0x33FFFFFF));
      dText(cv, '100', bumpers[i], 11, Colors.white70, align: 1);
    }
    // 挡板
    final tl = _tip(_pivotL, leftAng, true), tr = _tip(_pivotR, rightAng, false);
    dLine(cv, _pivotL, tl, const Color(0xFF38BDF8), 9);
    dLine(cv, _pivotR, tr, const Color(0xFFF472B6), 9);
    dCircle(cv, _pivotL, 5, const Color(0xFF0EA5E9));
    dCircle(cv, _pivotR, 5, const Color(0xFFEC4899));
    // 发射轨道
    dLine(cv, const Offset(W - 40, 480), const Offset(W - 40, 16), const Color(0x3360A5FA), 2);
    // 球
    dCircle(cv, Offset(bx, by), R, const Color(0xFFE2E8F0));
    dCircle(cv, Offset(bx - 3, by - 3), 3, Colors.white);
    dText(cv, '弹珠 $balls', const Offset(14, 20), 14, Colors.white70);
    if (!launched) dText(cv, '点击屏幕发射 →', const Offset(W / 2, H - 90), 16, const Color(0xFF7DD3FC), align: 1);
  }
}

// ============ 坦克大战 ============
class TanksGame extends ArcadeGame {
  @override
  ArcadeState<TanksGame> createState() => _TanksState();
}

class _Tank {
  double x, y, vy, fireCd;
  _Tank(this.x, this.y, this.vy, this.fireCd);
}

class _Bullet {
  double x, y, vy;
  _Bullet(this.x, this.y, this.vy);
}

class _TanksState extends ArcadeState<TanksGame> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  double px = W / 2, py = H - 60;
  final List<_Tank> tanks = [];
  final List<_Bullet> pShots = [], eShots = [];
  double t = 0, spawnAcc = 0, cd = 0;
  int lives = 3;
  double flash = 0;

  @override
  String get id => 'tanks';
  @override
  String get title => '坦克大战';
  @override
  String get hint => '拖动屏幕移动己方坦克，点击屏幕开炮；消灭所有来犯敌军坦克';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    px = W / 2;
    py = H - 60;
    tanks.clear();
    pShots.clear();
    eShots.clear();
    t = 0;
    spawnAcc = 0.8;
    cd = 0;
    lives = 3;
    flash = 0;
  }

  void _fire() {
    if (cd > 0 || over) return;
    cd = 0.26;
    pShots.add(_Bullet(px, py - 30, -11));
    setState(() {});
  }

  @override
  void step() {
    t += 0.016;
    cd = math.max(0, cd - 0.016);
    flash = math.max(0, flash - 0.05);
    spawnAcc -= 0.016;
    if (spawnAcc <= 0) {
      spawnAcc = math.max(0.5, 1.4 - t * 0.02);
      tanks.add(_Tank(30 + rnd.nextDouble() * (W - 60), -30, 0.7 + t * 0.006, 0.6 + rnd.nextDouble() * 1.5));
    }
    for (final tk in tanks) {
      tk.y += tk.vy;
      tk.x = clampD(tk.x + math.sin(t * 1.8 + tk.y * 0.02) * 0.5, 30, W - 30);
      tk.fireCd -= 0.016;
      if (tk.fireCd <= 0 && tk.y > 20) {
        tk.fireCd = 1.2 + rnd.nextDouble() * 1.2;
        eShots.add(_Bullet(tk.x, tk.y + 28, 3.4));
      }
    }
    for (final b in pShots) {
      b.y += b.vy;
    }
    for (final b in eShots) {
      b.y += b.vy;
    }
    for (final b in pShots) {
      for (final tk in tanks) {
        if (tk.vy > 0 && (b.x - tk.x).abs() < 24 && (b.y - tk.y).abs() < 24) {
          tk.vy = 0;
          b.y = -100;
          score += 10;
          flash = 1;
        }
      }
    }
    tanks.removeWhere((tk) => tk.vy == 0 || tk.y > H + 30);
    pShots.removeWhere((b) => b.y < -20);
    eShots.removeWhere((b) => b.y > H + 20);
    for (final b in eShots) {
      if ((b.x - px).abs() < 18 && (b.y - py).abs() < 20) {
        b.y = H + 100;
        _hurt();
        if (over) return;
      }
    }
    for (final tk in tanks) {
      if ((tk.x - px).abs() < 28 && (tk.y - py).abs() < 28) {
        tk.vy = 0;
        _hurt();
        if (over) return;
      }
    }
    tanks.removeWhere((tk) => tk.vy == 0);
    setState(() {});
  }

  void _hurt() {
    lives--;
    flash = 1;
    if (lives <= 0) end();
  }

  void _drag(Offset p, double s) {
    setState(() {
      px = clampD(p.dx / s, 30, W - 30);
      py = clampD(p.dy / s, H * 0.42, H - 32);
    });
  }

  /// 矢量坦克（炮口朝上绘制；敌方翻转 180°）
  void _tank(Canvas cv, Offset c, Color body, Color dark, {bool up = true}) {
    cv.save();
    cv.translate(c.dx, c.dy);
    if (!up) cv.rotate(math.pi);
    dRect(cv, const Rect.fromLTWH(-23, -20, 9, 42), dark, 3);
    dRect(cv, const Rect.fromLTWH(14, -20, 9, 42), dark, 3);
    final stripe = pStroke(const Color(0x66000000), 1.4);
    for (double y = -16; y <= 18; y += 6) {
      cv.drawLine(Offset(-23, y), Offset(-14, y), stripe);
      cv.drawLine(Offset(14, y), Offset(23, y), stripe);
    }
    dRect(cv, const Rect.fromLTWH(-16, -22, 32, 44), body, 5);
    dRect(cv, const Rect.fromLTWH(-12, -19, 24, 6), const Color(0x33FFFFFF), 2);
    dRect(cv, const Rect.fromLTWH(-13, 8, 26, 9), dark.withValues(alpha: 0.35), 2);
    dRect(cv, const Rect.fromLTWH(-4, -38, 8, 28), dark, 2);
    dRect(cv, const Rect.fromLTWH(-5.5, -41, 11, 7), body, 2);
    dCircle(cv, Offset.zero, 11, body);
    cv.drawCircle(Offset.zero, 11, pStroke(dark, 2));
    dCircle(cv, Offset.zero, 4.5, dark);
    cv.restore();
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _drag(d.localPosition, s),
          onPanUpdate: (d) => _drag(d.localPosition, s),
          onTap: _fire,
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF111827));
    final gp = pStroke(const Color(0x0DFFFFFF), 1);
    for (double x = 0; x < W; x += 36) {
      cv.drawLine(Offset(x, 0), Offset(x, H), gp);
    }
    for (double y = 0; y < H; y += 36) {
      cv.drawLine(Offset(0, y), Offset(W, y), gp);
    }
    // 我方阵地线
    cv.drawLine(const Offset(0, H - 26), Offset(W, H - 26), pStroke(const Color(0x3360A5FA), 2));
    for (final tk in tanks) {
      if (tk.vy > 0) {
        _tank(cv, Offset(tk.x, tk.y), const Color(0xFFDC2626), const Color(0xFF7F1D1D), up: false);
      }
    }
    _tank(cv, Offset(px, py), const Color(0xFF22C55E), const Color(0xFF14532D));
    for (final b in pShots) {
      dRect(cv, Rect.fromLTWH(b.x - 2.5, b.y - 9, 5, 16), const Color(0xFFFDE047), 2.5);
    }
    for (final b in eShots) {
      dRect(cv, Rect.fromLTWH(b.x - 2.5, b.y - 9, 5, 16), const Color(0xFFF87171), 2.5);
    }
    if (flash > 0.6) {
      cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pStroke(const Color(0x66F87171), 6));
    }
    for (int i = 0; i < lives; i++) {
      dEmoji(cv, '❤️', Offset(18.0 + i * 22, 20), 18);
    }
  }
}

// ============ 吃豆人 ============
class PacmanGame extends ArcadeGame {
  @override
  ArcadeState<PacmanGame> createState() => _PacmanState();
}

class _Ghost {
  double x, y;
  int dir;
  _Ghost(this.x, this.y, this.dir);
}

class _PacmanState extends ArcadeState<PacmanGame> {
  static const int rows = 17, cols = 15;
  static const double W = 375, H = 560;
  final math.Random rnd = math.Random();
  late List<List<int>> grid; // 0 空 1 墙 2 豆 3 能量豆
  double px = 0, py = 0;
  int dir = 0, want = 0;
  final List<_Ghost> ghosts = [];
  double speed = 4.2;
  double fright = 0;
  int dots = 0;
  int lives = 3;

  double get cell => W / cols;

  @override
  String get id => 'pacman';
  @override
  String get title => '吃豆人';
  @override
  String get hint => '滑动屏幕控制方向，吃掉所有豆子；吃下能量豆后可反杀幽灵';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    grid = List.generate(rows, (r) => List.generate(cols, (c) {
      if (r == 0 || c == 0 || r == rows - 1 || c == cols - 1) return 1;
      if (r.isEven && c.isEven) return 1;
      return 2;
    }));
    // 中心幽灵屋
    for (int r = 7; r <= 8; r++) {
      for (int c = 6; c <= 8; c++) {
        grid[r][c] = 0;
      }
    }
    grid[3][1] = 3;
    grid[3][cols - 2] = 3;
    grid[rows - 4][1] = 3;
    grid[rows - 4][cols - 2] = 3;
    dots = 0;
    for (final r in grid) {
      for (final v in r) {
        if (v >= 2) dots++;
      }
    }
    px = 7 * cell + cell / 2;
    py = 13 * cell + cell / 2;
    dir = 0;
    want = 0;
    fright = 0;
    lives = 3;
    ghosts.clear();
    ghosts.add(_Ghost(6 * cell + cell / 2, 7 * cell + cell / 2, 1));
    ghosts.add(_Ghost(7 * cell + cell / 2, 8 * cell + cell / 2, 2));
    ghosts.add(_Ghost(8 * cell + cell / 2, 7 * cell + cell / 2, 3));
  }

  bool _isWall(double x, double y) {
    final c = (x / cell).floor(), r = (y / cell).floor();
    if (r < 0 || r >= rows || c < 0 || c >= cols) return true;
    return grid[r][c] == 1;
  }

  bool _canGo(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols && grid[r][c] != 1;

  void _stepPac() {
    final sp = speed * 0.35;
    final c = (px / cell).floor(), r = (py / cell).floor();
    final cx = c * cell + cell / 2, cy = r * cell + cell / 2;
    // 尝试转向
    if (want != dir) {
      final nr = r + (want == 2 ? 1 : (want == 0 ? -1 : 0));
      final nc = c + (want == 1 ? 1 : (want == 3 ? -1 : 0));
      if (_canGo(nr, nc)) {
        dir = want;
      }
    }
    double nx = px, ny = py;
    if (dir == 0) {
      ny = py - sp;
      if (nx < cx - 0.01 || nx > cx + 0.01) {
        // 对齐
        nx += (cx - nx).clamp(-sp, sp);
        ny = py;
        if ((cx - nx).abs() < 0.1) nx = cx;
      }
    } else if (dir == 2) {
      ny = py + sp;
      if (nx < cx - 0.01 || nx > cx + 0.01) {
        nx += (cx - nx).clamp(-sp, sp);
        ny = py;
        if ((cx - nx).abs() < 0.1) nx = cx;
      }
    } else if (dir == 1) {
      nx = px + sp;
      if (ny < cy - 0.01 || ny > cy + 0.01) {
        ny += (cy - ny).clamp(-sp, sp);
        nx = px;
        if ((cy - ny).abs() < 0.1) ny = cy;
      }
    } else if (dir == 3) {
      nx = px - sp;
      if (ny < cy - 0.01 || ny > cy + 0.01) {
        ny += (cy - ny).clamp(-sp, sp);
        nx = px;
        if ((cy - ny).abs() < 0.1) ny = cy;
      }
    }
    if (!_isWall(nx, ny)) {
      px = nx;
      py = ny;
    }
    final cc = (px / cell).floor(), rr = (py / cell).floor();
    if (cc >= 0 && cc < cols && rr >= 0 && rr < rows) {
      final v = grid[rr][cc];
      if (v == 2) {
        grid[rr][cc] = 0;
        dots--;
        score += 10;
      } else if (v == 3) {
        grid[rr][cc] = 0;
        dots--;
        score += 50;
        fright = 6;
      }
    }
  }

  void _stepGhost(_Ghost g) {
    final sp = speed * (fright > 0 ? 0.22 : 0.28);
    final c = (g.x / cell).floor(), r = (g.y / cell).floor();
    final cx = c * cell + cell / 2, cy = r * cell + cell / 2;
    // 到达中心选择方向
    if ((g.x - cx).abs() < sp && (g.y - cy).abs() < sp) {
      final opts = <int>[];
      for (int d = 0; d < 4; d++) {
        final nr = r + (d == 2 ? 1 : (d == 0 ? -1 : 0));
        final nc = c + (d == 1 ? 1 : (d == 3 ? -1 : 0));
        if (_canGo(nr, nc) && (d + 2) % 4 != g.dir) opts.add(d);
      }
      if (opts.isNotEmpty) g.dir = opts[rnd.nextInt(opts.length)];
    }
    // 沿当前方向朝中心点移动
    if (g.dir == 0) g.y += (cy - g.y).abs() < sp ? -sp : -sp;
    if (g.dir == 2) g.y += sp;
    if (g.dir == 1) g.x += sp;
    if (g.dir == 3) g.x -= sp;
    // 简单防穿墙回退
    if (_isWall(g.x, g.y)) {
      if (g.dir == 0) g.y += sp;
      if (g.dir == 2) g.y -= sp;
      if (g.dir == 1) g.x -= sp;
      if (g.dir == 3) g.x += sp;
      g.dir = (g.dir + 1 + rnd.nextInt(2)) % 4;
    }
  }

  @override
  void step() {
    fright = math.max(0, fright - 0.016);
    _stepPac();
    for (final g in ghosts) {
      _stepGhost(g);
    }
    for (final g in ghosts) {
      final d = math.sqrt(math.pow(g.x - px, 2) + math.pow(g.y - py, 2));
      if (d < cell * 0.7) {
        if (fright > 0) {
          g.x = 7 * cell + cell / 2;
          g.y = 7.5 * cell;
          score += 200;
        } else {
          lives--;
          if (lives <= 0) {
            end();
            return;
          }
          px = 7 * cell + cell / 2;
          py = 13 * cell + cell / 2;
          dir = 0;
          want = 0;
          for (final gg in ghosts) {
            gg.x = 7 * cell + cell / 2;
            gg.y = 7.5 * cell;
          }
        }
      }
    }
    if (dots <= 0) win(500);
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (d) {
            if (d.delta.distance < 6) return;
            if (d.delta.dx.abs() > d.delta.dy.abs()) {
              want = d.delta.dx > 0 ? 1 : 3;
            } else {
              want = d.delta.dy > 0 ? 2 : 0;
            }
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF050816));
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final v = grid[r][c];
        final rect = Rect.fromLTWH(c * cell + 1, r * cell + 1, cell - 2, cell - 2);
        if (v == 1) {
          dRect(cv, rect, const Color(0xFF1E40AF), 4);
        } else if (v == 2) {
          dCircle(cv, rect.center, 2.5, const Color(0xFFFFD54F));
        } else if (v == 3) {
          dCircle(cv, rect.center, 6 + math.sin(DateTime.now().millisecondsSinceEpoch / 150) * 1.5, const Color(0xFFFFD54F));
        }
      }
    }
    // 吃豆人
    const angs = [-1.5708, 0.0, 1.5708, 3.14159];
    final open = 0.35 + 0.3 * math.sin(DateTime.now().millisecondsSinceEpoch / 80);
    final p = Path()
      ..moveTo(px, py)
      ..arcTo(Rect.fromCircle(center: Offset(px, py), radius: cell * 0.44), angs[dir] + open, math.pi * 2 - open * 2, false)
      ..close();
    cv.drawPath(p, pFill(const Color(0xFFFFD54F)));
    // 幽灵
    for (final g in ghosts) {
      dCircle(cv, Offset(g.x, g.y), cell * 0.4, fright > 0 ? const Color(0xFF60A5FA) : const Color(0xFFEF4444));
      dCircle(cv, Offset(g.x - cell * 0.14, g.y - cell * 0.08), cell * 0.1, Colors.white);
      dCircle(cv, Offset(g.x + cell * 0.14, g.y - cell * 0.08), cell * 0.1, Colors.white);
      dCircle(cv, Offset(g.x - cell * 0.14, g.y - cell * 0.08), cell * 0.05, const Color(0xFF111827));
      dCircle(cv, Offset(g.x + cell * 0.14, g.y - cell * 0.08), cell * 0.05, const Color(0xFF111827));
    }
    dText(cv, '❤ $lives', const Offset(W - 12, 16), 14, Colors.white70, align: 2);
  }
}
