import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 打砖块 ============
class BreakoutCfg {
  final String id, name, hint;
  final int hp;
  final bool moving;
  const BreakoutCfg(this.id, this.name, {this.hint = '', this.hp = 1, this.moving = false});
}

class BreakoutGame extends ArcadeGame {
  final BreakoutCfg cfg;
  const BreakoutGame(this.cfg, {super.key});
  @override
  ArcadeState<BreakoutGame> createState() => _BreakoutState();
}

/// v2.0：打砖块击碎砖块时飞溅的碎片粒子。
class _Spark {
  double x, y, vx, vy, life;
  final Color color;
  _Spark(this.x, this.y, this.vx, this.vy, this.life, this.color);
}

class _BreakoutState extends ArcadeState<BreakoutGame> {
  static const double W = 360, H = 540, R = 7, PADDLE_Y = H - 34, PADDLE_W = 84, PADDLE_H = 12;
  final List<_Spark> sparks = [];
  final List<Offset> trail = []; // 小球拖尾
  static const List<Color> _brickColors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFFFDE047), Color(0xFF22C55E), Color(0xFF38BDF8), Color(0xFFA855F7)];
  static const int rows = 6, cols = 8;
  final math.Random rnd = math.Random();
  late List<List<int>> bricks;
  double px = W / 2 - PADDLE_W / 2, bx = W / 2, by = H - 80, vx = 2.6, vy = -3.6;
  int lives = 3;
  double t = 0;
  double get bw => (W - 30) / cols;
  double get brickLeft => 15;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint.isEmpty ? '左右拖动控制挡板，把砖块全部击碎即可通关' : widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    bricks = List.generate(rows, (r) => List.generate(cols, (c) => widget.cfg.hp + (widget.cfg.hp > 1 ? (rows - r) ~/ 3 : 0)));
    px = W / 2 - PADDLE_W / 2;
    bx = W / 2;
    by = H - 80;
    vx = 2.6 * (rnd.nextBool() ? 1 : -1);
    vy = -3.6;
    lives = 3;
    t = 0;
    sparks.clear();
    trail.clear();
  }

  void _loseLife() {
    lives--;
    if (lives <= 0) {
      end();
      return;
    }
    bx = px + PADDLE_W / 2;
    by = PADDLE_Y - 20;
    vx = 2.6 * (rnd.nextBool() ? 1 : -1);
    vy = -3.8;
  }

  @override
  void step() {
    t += 0.016;
    // v2.0：粒子与拖尾
    for (final sp in sparks) {
      sp.x += sp.vx;
      sp.y += sp.vy;
      sp.vy += 0.18;
      sp.vx *= 0.985;
      sp.life -= 0.045;
    }
    sparks.removeWhere((sp) => sp.life <= 0);
    trail.add(Offset(bx, by));
    if (trail.length > 8) trail.removeAt(0);
    for (int k = 0; k < 2; k++) {
      bx += vx;
      by += vy;
      if (bx - R < 0) {
        bx = R;
        vx = -vx;
      }
      if (bx + R > W) {
        bx = W - R;
        vx = -vx;
      }
      if (by - R < 0) {
        by = R;
        vy = -vy;
      }
      // 挡板
      if (vy > 0 && by + R > PADDLE_Y && by - R < PADDLE_Y + PADDLE_H && bx > px - 4 && bx < px + PADDLE_W + 4) {
        by = PADDLE_Y - R;
        final hit = (bx - (px + PADDLE_W / 2)) / (PADDLE_W / 2); // -1..1
        final speed = math.sqrt(vx * vx + vy * vy) * 1.01;
        final ang = hit * 1.05;
        vx = speed * math.sin(ang);
        vy = -speed * math.cos(ang);
        if (vy.abs() < 1.5) vy = -1.5;
      }
      // 砖块
      final top = 56.0;
      final bh = 24.0;
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (bricks[r][c] <= 0) continue;
          final off = widget.cfg.moving ? math.sin(t * 1.2) * 26 : 0.0;
          final rect = Rect.fromLTWH(brickLeft + off + c * bw, top + r * (bh + 3), bw - 3, bh);
          final near = Rect.fromCircle(center: Offset(bx, by), radius: R).overlaps(rect);
          if (near) {
            bricks[r][c]--;
            score += 10;
            // v2.0：砖块被击中时飞溅碎片（砖块打碎时更多）
            final col = _brickColors[r % _brickColors.length];
            final cnt = bricks[r][c] <= 0 ? 10 : 4;
            for (int i = 0; i < cnt; i++) {
              final a = rnd.nextDouble() * math.pi * 2;
              final v = 1.0 + rnd.nextDouble() * 3.0;
              sparks.add(_Spark(
                bx + (rnd.nextDouble() - 0.5) * 10,
                by + (rnd.nextDouble() - 0.5) * 10,
                math.cos(a) * v,
                math.sin(a) * v - 0.6,
                1.0,
                col,
              ));
            }
            if (sparks.length > 120) sparks.removeRange(0, sparks.length - 120);
            final fromSide = (bx < rect.left || bx > rect.right);
            if (fromSide) {
              vx = -vx;
            } else {
              vy = -vy;
            }
            k = 2;
            break;
          }
        }
      }
      if (by > H + 10) {
        _loseLife();
        if (over) return;
        break;
      }
    }
    bool any = false;
    for (final r in bricks) {
      for (final v in r) {
        if (v > 0) any = true;
      }
    }
    if (!any) {
      win(300);
      return;
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    px = clampD(p.dx / s - PADDLE_W / 2, 0, W - PADDLE_W);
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
          onPanDown: (d) => _drag(d.localPosition, s),
          onPanUpdate: (d) => _drag(d.localPosition, s),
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
    final g = LinearGradient(colors: const [Color(0xFF0B1026), Color(0xFF1E1B4B)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    const top = 56.0, bh = 24.0;
    const colors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFFFDE047), Color(0xFF22C55E), Color(0xFF38BDF8), Color(0xFFA855F7)];
    final off = widget.cfg.moving ? math.sin(t * 1.2) * 26 : 0.0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final hp = bricks[r][c];
        if (hp <= 0) continue;
        final rect = Rect.fromLTWH(brickLeft + off + c * bw, top + r * (bh + 3), bw - 3, bh);
        dRect(cv, rect, colors[r % colors.length].withValues(alpha: hp > 1 ? 1.0 : 0.82), 5);
        if (hp > 1) dText(cv, '$hp', rect.center, 12, Colors.black87, align: 1, w: FontWeight.bold);
      }
    }
    dRect(cv, Rect.fromLTWH(px, PADDLE_Y, PADDLE_W, PADDLE_H), const Color(0xFF38BDF8), 6);
    // v2.0：小球拖尾（越靠后越小越淡）
    for (int i = 0; i < trail.length; i++) {
      final f = (i + 1) / (trail.length + 1);
      dCircle(cv, trail[i], R * 0.85 * f, const Color(0xFFFFF176).withValues(alpha: 0.28 * f));
    }
    dCircle(cv, Offset(bx, by), R, const Color(0xFFFFF176));
    dCircle(cv, Offset(bx - 2, by - 2), 2, const Color(0xFFFFFFFF));
    // v2.0：砖块碎片粒子
    for (final sp in sparks) {
      final l = sp.life.clamp(0.0, 1.0);
      dRect(cv, Rect.fromCenter(center: Offset(sp.x, sp.y), width: 5 * l + 1.5, height: 5 * l + 1.5), sp.color.withValues(alpha: l), 1.5);
    }
    dText(cv, '❤ ${lives}', const Offset(14, 20), 14, Colors.white70);
  }
}

const List<BreakoutCfg> kBreakoutConfigs = [
  BreakoutCfg('breakout', '打砖块'),
  BreakoutCfg('breakout_metal', '硬核打砖块', hp: 3, hint: '砖块需要多次击打，越靠上越硬'),
  BreakoutCfg('breakout_move', '移动砖块', moving: true, hint: '整面砖墙会左右摆动，手眼配合要跟上'),
];

// ============ 陨石躲避 ============
class AsteroidsGame extends ArcadeGame {
  @override
  ArcadeState<AsteroidsGame> createState() => _AsteroidsState();
}

class _Rock {
  double x, y, vx, vy, r, rot, rv;
  _Rock(this.x, this.y, this.vx, this.vy, this.r, this.rot, this.rv);
}

class _AsteroidsState extends ArcadeState<AsteroidsGame> {
  static const double W = 360, H = 560, SHIP_R = 14;
  final math.Random rnd = math.Random();
  double px = W / 2, py = H - 60;
  final List<_Rock> rocks = [];
  double acc = 0, t = 0, spawn = 0;
  double speed = 2;

  @override
  String get id => 'asteroids';
  @override
  String get title => '陨石躲避';
  @override
  String get hint => '拖动飞船左右移动，躲开不断下落的陨石，坚持越久分数越高';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    px = W / 2;
    py = H - 60;
    rocks.clear();
    acc = 0;
    t = 0;
    spawn = 0;
    speed = 2;
  }

  @override
  void step() {
    t += 0.016;
    score = (t * 10).round();
    speed = 2 + t * 0.05;
    spawn -= 1;
    if (spawn <= 0) {
      spawn = math.max(12, 40 - t * 1.2).toDouble();
      final r = 12 + rnd.nextDouble() * 16;
      rocks.add(_Rock(rnd.nextDouble() * (W - 2 * r) + r, -r, (rnd.nextDouble() - 0.5) * 1.5, speed + rnd.nextDouble() * 1.5, r, rnd.nextDouble() * 6, (rnd.nextDouble() - 0.5) * 0.1));
    }
    for (final r in rocks) {
      r.x += r.vx;
      r.y += r.vy;
      r.rot += r.rv;
    }
    rocks.removeWhere((r) => r.y - r.r > H + 20);
    for (final r in rocks) {
      final d = math.sqrt(math.pow(r.x - px, 2) + math.pow(r.y - py, 2));
      if (d < r.r + SHIP_R * 0.8) {
        end();
        return;
      }
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    px = clampD(p.dx / s, 20, W - 20);
    py = clampD(p.dy / s, H * 0.55, H - 30);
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
          onPanDown: (d) => _drag(d.localPosition, s),
          onPanUpdate: (d) => _drag(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF060A18));
    for (int i = 0; i < 60; i++) {
      final x = (i * 97.0) % W, y = ((i * 61.0) + t * (8 + i % 5 * 4)) % H;
      cv.drawCircle(Offset(x, y), 1 + (i % 3) * 0.5, pFill(const Color(0x99FFFFFF)));
    }
    for (final r in rocks) {
      dEmoji(cv, '🪨', Offset(r.x, r.y), r.r * 2.1, rot: r.rot);
    }
    dEmoji(cv, '🚀', Offset(px, py), 46);
  }
}

// ============ 太空侵略者 ============
class InvadersGame extends ArcadeGame {
  @override
  ArcadeState<InvadersGame> createState() => _InvadersState();
}

class _InvadersState extends ArcadeState<InvadersGame> {
  static const double W = 360, H = 540;
  static const int rows = 5, cols = 7;
  final math.Random rnd = math.Random();
  late List<List<bool>> alive;
  double ox = 30, oy = 60, dir = 1, moveAcc = 0, moveInt = 500;
  double px = W / 2, bx = 0, by = 0;
  bool bullet = false, enemyBullet = false;
  double ebx = 0, eby = 0, ebVy = 2.2, fireAcc = 0;
  int lives = 3;

  @override
  String get id => 'invaders';
  @override
  String get title => '太空侵略者';
  @override
  String get hint => '左右拖动飞船，点击屏幕开火，消灭全部外星人；小心它们的子弹';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    alive = List.generate(rows, (_) => List.filled(cols, true));
    ox = 30;
    oy = 60;
    dir = 1;
    moveAcc = 0;
    moveInt = 500;
    px = W / 2;
    bullet = false;
    enemyBullet = false;
    lives = 3;
    fireAcc = 0;
  }

  void _fire() {
    if (bullet || over) return;
    bullet = true;
    bx = px;
    by = H - 60;
  }

  @override
  void step() {
    moveAcc += 16;
    if (moveAcc >= moveInt) {
      moveAcc = 0;
      ox += dir * 10;
      bool edge = false;
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (!alive[r][c]) continue;
          final x = ox + c * 42;
          if ((dir > 0 && x > W - 44) || (dir < 0 && x < 4)) edge = true;
        }
      }
      if (edge) {
        oy += 16;
        dir = -dir;
      }
      moveInt = math.max(120, moveInt - 6);
    }
    // 子弹
    if (bullet) {
      by -= 8;
      if (by < 40) bullet = false;
      for (int r = 0; r < rows && bullet; r++) {
        for (int c = 0; c < cols; c++) {
          if (!alive[r][c]) continue;
          final x = ox + c * 42 + 16, y = oy + r * 36;
          if ((bx - x).abs() < 18 && (by - y).abs() < 18) {
            alive[r][c] = false;
            bullet = false;
            score += 20;
            break;
          }
        }
      }
    }
    // 敌人开火
    fireAcc += 0.016;
    if (!enemyBullet && fireAcc > 1.1 - math.min(0.7, score / 1500)) {
      fireAcc = 0;
      final cand = <List<int>>[];
      for (int c = 0; c < cols; c++) {
        for (int r = rows - 1; r >= 0; r--) {
          if (alive[r][c]) {
            cand.add([r, c]);
            break;
          }
        }
      }
      if (cand.isNotEmpty) {
        final p = cand[rnd.nextInt(cand.length)];
        enemyBullet = true;
        ebx = ox + p[1] * 42 + 16;
        eby = oy + p[0] * 36 + 16;
        ebVy = 2.2 + score / 4000;
      }
    }
    if (enemyBullet) {
      eby += ebVy;
      if (eby > H) enemyBullet = false;
      if ((ebx - px).abs() < 20 && (eby - (H - 40)).abs() < 20) {
        enemyBullet = false;
        lives--;
        if (lives <= 0) {
          end();
          return;
        }
      }
    }
    // 判胜负
    bool any = false;
    for (final r in alive) {
      for (final v in r) {
        if (v) any = true;
      }
    }
    if (!any) {
      win(100);
      return;
    }
    if (oy > H - 130) {
      end();
      return;
    }
    setState(() {});
  }

  void _move(Offset p, double s) => setState(() => px = clampD(p.dx / s, 24, W - 24));

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) {
            _move(d.localPosition, s);
            _fire();
          },
          onPanUpdate: (d) => _move(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF050816));
    for (int i = 0; i < 50; i++) {
      cv.drawCircle(Offset((i * 83.0) % W, (i * 47.0) % H), 1, pFill(const Color(0x55FFFFFF)));
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (!alive[r][c]) continue;
        final x = ox + c * 42 + 16, y = oy + r * 36 + 16;
        final hue = 180 + r * 30;
        dCircle(cv, Offset(x, y), 14, HSLColor.fromAHSL(1, hue.toDouble() % 360, 0.7, 0.55).toColor());
        dCircle(cv, Offset(x - 5, y - 3), 3, const Color(0xFF0B1020));
        dCircle(cv, Offset(x + 5, y - 3), 3, const Color(0xFF0B1020));
      }
    }
    dEmoji(cv, '🛸', Offset(px, H - 40), 46);
    if (bullet) dRect(cv, Rect.fromLTWH(bx - 2, by - 10, 4, 14), const Color(0xFF7DD3FC), 2);
    if (enemyBullet) dRect(cv, Rect.fromLTWH(ebx - 2, eby - 8, 4, 12), const Color(0xFFF87171), 2);
    dText(cv, '❤ $lives', const Offset(14, 18), 14, Colors.white70);
  }
}

// ============ 飞机大战 ============
class PlaneGame extends ArcadeGame {
  @override
  ArcadeState<PlaneGame> createState() => _PlaneState();
}

class _Enemy {
  double x, y, vy, hp, phase;
  _Enemy(this.x, this.y, this.vy, this.hp, this.phase);
}

class _Shot {
  double x, y, vy;
  _Shot(this.x, this.y, this.vy);
}

class _PlaneState extends ArcadeState<PlaneGame> {
  static const double W = 360, H = 600;
  final math.Random rnd = math.Random();
  double px = W / 2, py = H - 80;
  final List<_Enemy> enemies = [];
  final List<_Shot> shots = [];
  final List<_Shot> ebullets = [];
  double t = 0, fireAcc = 0, spawnAcc = 0, eFireAcc = 0;
  int lives = 3;

  @override
  String get id => 'plane';
  @override
  String get title => '飞机大战';
  @override
  String get hint => '拖动战机躲开弹幕，自动开火消灭敌机';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    px = W / 2;
    py = H - 80;
    enemies.clear();
    shots.clear();
    ebullets.clear();
    t = 0;
    fireAcc = 0;
    spawnAcc = 0;
    eFireAcc = 0;
    lives = 3;
  }

  @override
  void step() {
    t += 0.016;
    fireAcc += 0.016;
    if (fireAcc > 0.16) {
      fireAcc = 0;
      shots.add(_Shot(px, py - 26, -9));
    }
    spawnAcc -= 0.016;
    if (spawnAcc <= 0) {
      spawnAcc = math.max(0.35, 0.95 - t * 0.02);
      final hp = (1 + t ~/ 15).toDouble();
      enemies.add(_Enemy(30 + rnd.nextDouble() * (W - 60), -30, 1.4 + rnd.nextDouble() * 0.8 + t * 0.02, hp, rnd.nextDouble() * 6));
    }
    for (final s in shots) {
      s.y += s.vy;
    }
    shots.removeWhere((s) => s.y < -10);
    for (final e in enemies) {
      e.y += e.vy;
      e.x += math.sin(t * 2 + e.phase) * 0.8;
      e.x = clampD(e.x, 24, W - 24);
    }
    // 子弹命中
    for (final s in shots) {
      for (final e in enemies) {
        if (e.hp <= 0) continue;
        if ((s.x - e.x).abs() < 22 && (s.y - e.y).abs() < 22) {
          e.hp--;
          s.y = -100;
          if (e.hp <= 0) score += 10;
        }
      }
    }
    shots.removeWhere((s) => s.y < -10);
    eFireAcc += 0.016;
    for (final e in enemies) {
      if (e.hp > 0 && e.y > 0 && rnd.nextDouble() < 0.006) ebullets.add(_Shot(e.x, e.y + 18, 4));
    }
    for (final b in ebullets) {
      b.y += b.vy;
    }
    ebullets.removeWhere((b) => b.y > H + 10);
    // 碰撞
    for (final e in enemies) {
      if (e.hp > 0 && (e.x - px).abs() < 26 && (e.y - py).abs() < 26) {
        e.hp = 0;
        _hit();
        if (over) return;
      }
    }
    for (final b in ebullets) {
      if ((b.x - px).abs() < 12 && (b.y - py).abs() < 16) {
        b.y = H + 100;
        _hit();
        if (over) return;
      }
    }
    enemies.removeWhere((e) => e.hp <= 0 || e.y > H + 40);
    setState(() {});
  }

  void _hit() {
    lives--;
    if (lives <= 0) end();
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

  void _drag(Offset p, double s) {
    px = clampD(p.dx / s, 24, W - 24);
    py = clampD(p.dy / s, 60, H - 40);
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(colors: const [Color(0xFF0B1B3A), Color(0xFF111827)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 40; i++) {
      final x = (i * 73.0) % W, y = (i * 113.0 + t * 120) % H;
      cv.drawCircle(Offset(x, y), 1, pFill(const Color(0x44FFFFFF)));
    }
    for (final s in shots) {
      dRect(cv, Rect.fromLTWH(s.x - 2, s.y - 10, 4, 16), const Color(0xFFFDE047), 2);
    }
    for (final b in ebullets) {
      dCircle(cv, Offset(b.x, b.y), 4, const Color(0xFFFF6B6B));
    }
    for (final e in enemies) {
      dEmoji(cv, e.hp > 1 ? '🛸' : '👾', Offset(e.x, e.y), e.hp > 1 ? 44 : 36);
    }
    dEmoji(cv, '✈️', Offset(px, py), 46);
    dText(cv, '❤ $lives', const Offset(14, 18), 14, Colors.white70);
  }
}

// ============ 单人乒乓球 ============
class PongGame extends ArcadeGame {
  @override
  ArcadeState<PongGame> createState() => _PongState();
}

class _PongState extends ArcadeState<PongGame> {
  static const double W = 360, H = 560, PW = 80, PH = 12;
  final math.Random rnd = math.Random();
  double px = W / 2 - PW / 2, ax = W / 2 - PW / 2;
  double bx = W / 2, by = H / 2, vx = 2.4, vy = -3.2;
  int lives = 3;

  @override
  String get id => 'pong';
  @override
  String get title => '单人乒乓球';
  @override
  String get hint => '左右拖动下方球拍，把球打回去；漏球扣一条命，得分看你能坚持多久';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    px = W / 2 - PW / 2;
    ax = W / 2 - PW / 2;
    bx = W / 2;
    by = H / 2;
    vx = 2.4 * (rnd.nextBool() ? 1 : -1);
    vy = -3.2;
    lives = 3;
  }

  @override
  void step() {
    bx += vx;
    by += vy;
    if (bx - 6 < 0) {
      bx = 6;
      vx = -vx;
    }
    if (bx + 6 > W) {
      bx = W - 6;
      vx = -vx;
    }
    // AI 球拍
    final target = bx - PW / 2;
    ax += clampD(target - ax, -4.2, 4.2);
    ax = clampD(ax, 0, W - PW);
    // 玩家球拍反弹
    if (vy > 0 && by + 6 > H - 40 && by - 6 < H - 40 + PH && bx > px - 6 && bx < px + PW + 6) {
      by = H - 40 - 6;
      final hit = (bx - (px + PW / 2)) / (PW / 2);
      final sp = math.sqrt(vx * vx + vy * vy) * 1.02;
      final ang = hit * 0.9;
      vx = sp * math.sin(ang);
      vy = -sp * math.cos(ang);
      score += 10;
    }
    // AI 球拍反弹
    if (vy < 0 && by - 6 < 40 + PH && by + 6 > 40 && bx > ax - 6 && bx < ax + PW + 6) {
      by = 40 + PH + 6;
      final hit = (bx - (ax + PW / 2)) / (PW / 2);
      final sp = math.sqrt(vx * vx + vy * vy) * 1.02;
      final ang = hit * 0.8;
      vx = sp * math.sin(ang);
      vy = sp * math.cos(ang);
      if (vy < 2) vy = 2;
    }
    if (by > H + 10) {
      lives--;
      if (lives <= 0) {
        end();
        return;
      }
      bx = W / 2;
      by = H / 2;
      vx = 2.4 * (rnd.nextBool() ? 1 : -1);
      vy = -3.2;
    }
    if (by < -10) {
      // AI 漏球：直接得分
      score += 50;
      bx = W / 2;
      by = H / 2;
      vx = 2.4 * (rnd.nextBool() ? 1 : -1);
      vy = 3.2;
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    px = clampD(p.dx / s - PW / 2, 0, W - PW);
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
          onPanDown: (d) => _drag(d.localPosition, s),
          onPanUpdate: (d) => _drag(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF0A0F1F));
    final dash = pStroke(const Color(0x22FFFFFF), 2);
    for (double y = 0; y < H; y += 24) {
      cv.drawLine(Offset(W / 2, y), Offset(W / 2, y + 12), dash);
    }
    dRect(cv, Rect.fromLTWH(ax, 40, PW, PH), const Color(0xFFF87171), 6);
    dRect(cv, Rect.fromLTWH(px, H - 40, PW, PH), const Color(0xFF38BDF8), 6);
    dCircle(cv, Offset(bx, by), 6, const Color(0xFFFFF176));
    dText(cv, '❤ $lives', const Offset(14, 18), 14, Colors.white70);
  }
}
