import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 像素小鸟 / 火箭穿洞 ============
class FlappyCfg {
  final String id, name, hint, bird;
  final double gap, speed, gravity;
  final Color sky;
  const FlappyCfg(this.id, this.name,
      {this.hint = '点击屏幕拍打翅膀，穿过管道间隙', this.bird = '🐤', this.gap = 112, this.speed = 2.3, this.gravity = 0.42, this.sky = const Color(0xFF4EC0CA)});
}

class FlappyGame extends ArcadeGame {
  final FlappyCfg cfg;
  const FlappyGame(this.cfg, {super.key});
  @override
  ArcadeState<FlappyGame> createState() => _FlappyState();
}

class _Pipe {
  double x;
  final double top; // 上管道底部
  bool passed = false;
  _Pipe(this.x, this.top);
}

class _FlappyState extends ArcadeState<FlappyGame> {
  static const double W = 320, H = 500, FLOOR = 440, BX = 84;
  final math.Random rnd = math.Random();
  double by = 200, vy = 0;
  final List<_Pipe> pipes = [];
  bool started = false;
  double wing = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    by = 200;
    vy = 0;
    pipes.clear();
    started = false;
    wing = 0;
  }

  void _spawn() {
    final minTop = 60.0, maxTop = FLOOR - widget.cfg.gap - 90;
    pipes.add(_Pipe(W + 20, minTop + rnd.nextDouble() * (maxTop - minTop)));
  }

  void flap() {
    if (over) return;
    started = true;
    vy = -widget.cfg.gravity * 15;
    setState(() {});
  }

  @override
  void step() {
    wing += 0.3;
    if (!started) {
      by = 200 + math.sin(wing) * 6;
      setState(() {});
      return;
    }
    vy += widget.cfg.gravity;
    by += vy;
    if (by < 16) {
      by = 16;
      vy = 0;
    }
    if (by > FLOOR - 18) {
      end();
      return;
    }
    for (final p in pipes) {
      p.x -= widget.cfg.speed;
      if (!p.passed && p.x + 52 < BX) {
        p.passed = true;
        score++;
      }
    }
    pipes.removeWhere((p) => p.x < -70);
    if (pipes.isEmpty || pipes.last.x < W - 150) _spawn();
    // 碰撞
    final br = Rect.fromLTWH(BX - 16, by - 14, 32, 28);
    for (final p in pipes) {
      final topR = Rect.fromLTWH(p.x, 0, 52, p.top);
      final botR = Rect.fromLTWH(p.x, p.top + widget.cfg.gap, 52, H);
      if (br.overlaps(topR) || br.overlaps(botR)) {
        end();
        return;
      }
    }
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
          onTap: flap,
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
    final cfg = widget.cfg;
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), cfg.sky);
    // 云
    for (int i = 0; i < 3; i++) {
      final cx = (i * 130 + 40 + (score * 3.0)) % (W + 80) - 40;
      dRect(cv, Rect.fromLTWH(cx, 60 + i * 70.0, 70, 20), const Color(0x33FFFFFF), 10);
      dRect(cv, Rect.fromLTWH(cx + 16, 48 + i * 70.0, 34, 20), const Color(0x33FFFFFF), 10);
    }
    // 地面
    dRect(cv, const Rect.fromLTWH(0, FLOOR, W, H - FLOOR), const Color(0xFFDED895));
    dRect(cv, const Rect.fromLTWH(0, FLOOR, W, 8), const Color(0xFF7DC36B));
    for (double x = -((score * 2) % 24).toDouble(); x < W; x += 24) {
      cv.drawLine(Offset(x, FLOOR + 8), Offset(x + 10, H), pStroke(const Color(0x22000000), 6));
    }
    // 管道
    for (final p in pipes) {
      final gTop = p.top, gBot = p.top + cfg.gap;
      dRect(cv, Rect.fromLTWH(p.x, 0, 52, gTop), const Color(0xFF5CBF3A));
      dRect(cv, Rect.fromLTWH(p.x - 4, gTop - 22, 60, 22), const Color(0xFF7ED957), 3);
      dRect(cv, Rect.fromLTWH(p.x + 6, 0, 8, gTop), const Color(0x33FFFFFF));
      dRect(cv, Rect.fromLTWH(p.x, gBot, 52, H - gBot), const Color(0xFF5CBF3A));
      dRect(cv, Rect.fromLTWH(p.x - 4, gBot, 60, 22), const Color(0xFF7ED957), 3);
      dRect(cv, Rect.fromLTWH(p.x + 6, gBot, 8, H - gBot), const Color(0x33FFFFFF));
    }
    // 小鸟 / 火箭
    final rot = clampD(vy * 0.05, -0.5, 1.2);
    dEmoji(cv, cfg.bird, Offset(BX, by), 34, rot: rot * 0.5 + (vy > 0 ? 0.3 : -0.3));
    if (cfg.bird == '🚀') {
      dEmoji(cv, '🔥', Offset(BX - 12, by + 22), 18 + math.sin(wing) * 3);
    }
    // 分数
    dText(cv, '$score', const Offset(W / 2, 56), 40, Colors.white, align: 1, w: FontWeight.bold);
  }
}

const List<FlappyCfg> kFlappyConfigs = [
  FlappyCfg('flappy', '像素小鸟'),
  FlappyCfg('flappy_rocket', '火箭穿洞', hint: '驾驶火箭穿过陨石缝隙，节奏更快', bird: '🚀', gap: 104, speed: 3.0, gravity: 0.4, sky: const Color(0xFF1B2340)),
];

// ============ 像素跳跳（Doodle Jump） ============
class DoodleGame extends ArcadeGame {
  @override
  ArcadeState<DoodleGame> createState() => _DoodleState();
}

class _Plat {
  double x, y, w;
  int type; // 0 普通 1 移动 2 易碎(踩后消失)
  bool broken = false;
  double dir = 1;
  _Plat(this.x, this.y, this.w, this.type);
}

class _DoodleState extends ArcadeState<DoodleGame> {
  static const double W = 320, H = 540;
  final math.Random rnd = math.Random();
  double px = 160, py = 400, vx = 0, vy = 0;
  final List<_Plat> plats = [];
  double camY = 0;
  double topY = 400;
  bool started = false;

  @override
  String get id => 'doodle';
  @override
  String get title => '像素跳跳';
  @override
  String get hint => '左右拖动控制角色，自动弹跳，别掉下去！';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    px = 160;
    py = 400;
    vx = 0;
    vy = -9;
    plats.clear();
    camY = 0;
    topY = 400;
    started = false;
    plats.add(_Plat(110, 420, 100, 0));
    for (int i = 0; i < 12; i++) {
      _addPlat(topY - 70);
    }
  }

  void _addPlat(double y) {
    final type = rnd.nextDouble() < 0.08 ? 2 : (rnd.nextDouble() < 0.2 ? 1 : 0);
    final w = type == 2 ? 56.0 : 76.0;
    plats.add(_Plat(rnd.nextDouble() * (W - w), y, w, type));
    topY = y;
  }

  @override
  void step() {
    if (!started) return;
    // 左右
    px = clampD(px + vx, 10, W - 10);
    vx *= 0.9;
    vy += 0.42;
    py += vy;
    // 屏幕滚动：角色过高时上移世界
    final screenY = py - camY;
    if (screenY < 200) {
      final d = 200 - screenY;
      camY -= d;
    }
    // 平台处理
    for (final p in plats) {
      if (p.type == 1) {
        p.x += p.dir * 1.4;
        if (p.x < 0 || p.x + p.w > W) p.dir *= -1;
      }
      // 注意：py 与 p.y 都是世界坐标，不能拿 p.y - camY（屏幕坐标）来判定，
      // 否则镜头一旦上移，落点就会整体偏下，出现“在平台下方凭空弹起”的 bug。
      if (vy > 0 && !p.broken && px > p.x - 12 && px < p.x + p.w + 12 && py + 12 <= p.y + 6 && py + 12 + vy >= p.y) {
        vy = -10.2;
        if (p.type == 2) p.broken = true;
      }
    }
    plats.removeWhere((p) => p.y - camY > H + 60 || p.broken);
    // 补充新平台
    while (topY > camY + 40) {
      _addPlat(topY - (55 + rnd.nextDouble() * 40));
    }
    score = math.max(score, (-camY / 8).round());
    if (py - camY > H + 30) {
      end();
      return;
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    started = true;
    px = clampD(p.dx / s, 10, W - 10);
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
          onPanStart: (d) => _drag(d.localPosition, s),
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
    final g = LinearGradient(colors: const [Color(0xFF0E1A3C), Color(0xFF27408B)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 25; i++) {
      final x = (i * 53.0) % W, y = ((i * 97.0) + -camY * 0.2) % H;
      cv.drawCircle(Offset(x, y < 0 ? y + H : y), 1.2, pFill(const Color(0x88FFFFFF)));
    }
    for (final p in plats) {
      final y = p.y - camY;
      if (y < -30 || y > H + 30) continue;
      final col = p.type == 0 ? const Color(0xFF4ADE80) : (p.type == 1 ? const Color(0xFF38BDF8) : const Color(0xFFF59E0B));
      dRect(cv, Rect.fromLTWH(p.x, y, p.w, 12), col, 6);
      dRect(cv, Rect.fromLTWH(p.x + 6, y + 2, p.w - 12, 3), const Color(0x44FFFFFF), 2);
    }
    final sy = py - camY;
    dCircle(cv, Offset(px, sy), 15, const Color(0xFFFFE066));
    dCircle(cv, Offset(px - 5, sy - 3), 3, const Color(0xFF333333));
    dCircle(cv, Offset(px + 5, sy - 3), 3, const Color(0xFF333333));
    cv.drawArc(Rect.fromCircle(center: Offset(px, sy + 1), radius: 7), 0.2, 2.7, false, pStroke(const Color(0xFF333333), 2));
  }
}

// ============ 翻滚小球（三轨道跑酷） ============
class LaneRunnerGame extends ArcadeGame {
  @override
  ArcadeState<LaneRunnerGame> createState() => _LaneState();
}

class _LaneOb {
  double z;
  final int lane, kind; // kind 0: 需跳跃的低栏  1: 需躲开的方块
  _LaneOb(this.z, this.lane, this.kind);
}

class _LaneState extends ArcadeState<LaneRunnerGame> {
  static const double W = 360, H = 560, HORIZON = 200;
  final math.Random rnd = math.Random();
  int lane = 1;
  double lanePos = 1;
  double jump = 0, vy = 0;
  bool grounded = true;
  final List<_LaneOb> obs = [];
  double speed = 0.006;
  double spawnZ = 1.1;
  double dist = 0;

  @override
  String get id => 'lane_roller';
  @override
  String get title => '翻滚小球';
  @override
  String get hint => '左右滑动切换轨道，上滑或点击跳跃越过横栏';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    lane = 1;
    lanePos = 1;
    jump = 0;
    vy = 0;
    obs.clear();
    speed = 0.007;
    spawnZ = 0.9;
    dist = 0;
  }

  void _spawn() {
    final free = rnd.nextInt(3);
    for (int l = 0; l < 3; l++) {
      if (l == free) continue;
      if (rnd.nextDouble() < 0.65) obs.add(_LaneOb(1.15, l, rnd.nextBool() ? 0 : 1));
    }
    spawnZ = 0.55 + rnd.nextDouble() * 0.25;
  }

  void _jump() {
    if (!over && grounded) {
      vy = 0.10;
      grounded = false;
      setState(() {});
    }
  }

  @override
  void step() {
    speed = math.min(0.022, speed + 0.000008);
    dist += speed;
    score = (dist * 120).round();
    lanePos += (lane - lanePos) * 0.25;
    if (!grounded) {
      jump += vy;
      vy -= 0.006;
      if (jump <= 0) {
        jump = 0;
        grounded = true;
        vy = 0;
      }
    }
    for (final o in obs) {
      o.z -= speed;
    }
    // 判定（到达玩家位置）
    for (final o in List.of(obs)) {
      if (o.z <= 0.06) {
        if (o.lane == lane) {
          if (o.kind == 1 || (o.kind == 0 && jump < 0.045)) {
            end();
            return;
          }
        }
        obs.remove(o);
      }
    }
    spawnZ -= speed;
    if (spawnZ <= 0) _spawn();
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
          onTap: _jump,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -100 && lane > 0) setState(() => lane--);
            if (v > 100 && lane < 2) setState(() => lane++);
          },
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) < -100) _jump();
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

  Offset _proj(double z, double laneX) {
    final t = clampD(1 - z / 1.15, 0, 1);
    final y = HORIZON + (H - HORIZON) * t;
    final scale = 0.18 + 0.82 * t;
    final x = W / 2 + (laneX - 1) * 95 * scale;
    return Offset(x, y);
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(colors: const [Color(0xFF2B1055), Color(0xFF7597DE)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    // 轨道
    final left = _proj(1.15, -0.2), right = _proj(1.15, 2.2);
    final bl = _proj(0, -0.2), br = _proj(0, 2.2);
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close();
    cv.drawPath(path, pFill(const Color(0xFF1E2A4A)));
    for (int l = 0; l < 3; l++) {
      for (double z = 0; z < 1.15; z += 0.12) {
        final a = _proj(z, l - 0.5), b = _proj((z + 0.06) % 1.15, l - 0.5);
        cv.drawLine(a, b, pStroke(const Color(0x5560A5FA), 2));
        final a2 = _proj(z, l + 0.5), b2 = _proj((z + 0.06) % 1.15, l + 0.5);
        cv.drawLine(a2, b2, pStroke(const Color(0x5560A5FA), 2));
      }
    }
    // 障碍
    final sorted = List.of(obs)..sort((a, b) => b.z.compareTo(a.z));
    for (final o in sorted) {
      final p = _proj(o.z, o.lane.toDouble());
      final t = clampD(1 - o.z / 1.15, 0, 1);
      final scale = 0.18 + 0.82 * t;
      if (o.kind == 0) {
        dRect(cv, Rect.fromLTWH(p.dx - 34 * scale, p.dy - 26 * scale, 68 * scale, 26 * scale), const Color(0xFFFF6B6B), 4);
        dRect(cv, Rect.fromLTWH(p.dx - 34 * scale, p.dy - 9 * scale, 68 * scale, 9 * scale), const Color(0xFFFFE66D), 3);
      } else {
        dRect(cv, Rect.fromLTWH(p.dx - 36 * scale, p.dy - 70 * scale, 72 * scale, 70 * scale), const Color(0xFF6B4EFF), 6);
      }
    }
    // 玩家球
    final bp = _proj(0.02, lanePos);
    final by = bp.dy - 20 - jump * 380;
    dEmoji(cv, '⚽', Offset(bp.dx, by), 46, rot: dist * 3);
  }
}
