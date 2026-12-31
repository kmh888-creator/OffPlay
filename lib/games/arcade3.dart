import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 打地鼠 ============
class WhackGame extends ArcadeGame {
  final String id, name;
  final bool fast;
  const WhackGame(this.id, this.name, {this.fast = false, super.key});
  @override
  ArcadeState<WhackGame> createState() => _WhackState();
}

class _WhackState extends ArcadeState<WhackGame> {
  final math.Random rnd = math.Random();
  final List<double> up = List.filled(9, 0);
  double spawn = 0.4, left = 30;

  @override
  String get id => widget.id;
  @override
  String get title => widget.name;
  @override
  String get hint => '30 秒内敲击探头的地鼠，敲得越多分越高';
  @override
  Duration get tick => const Duration(milliseconds: 30);

  @override
  void reset() {
    for (int i = 0; i < 9; i++) {
      up[i] = 0;
    }
    spawn = 0.3;
    left = 30;
  }

  @override
  void step() {
    left -= 0.03;
    if (left <= 0) {
      end();
      return;
    }
    spawn -= 0.03;
    if (spawn <= 0) {
      spawn = widget.fast ? 0.32 : 0.6;
      final idxs = [for (int i = 0; i < 9; i++) if (up[i] <= 0) i];
      if (idxs.isNotEmpty) up[idxs[rnd.nextInt(idxs.length)]] = widget.fast ? 0.55 : 0.95;
    }
    for (int i = 0; i < 9; i++) {
      if (up[i] > 0) up[i] -= 0.03;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 40) / 3.2;
      final size = cell * 3;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text('⏱ ${left.toStringAsFixed(1)}s', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SizedBox(width: size, height: size, child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= 3 || rr < 0 || rr >= 3) return;
            final i = rr * 3 + cc;
            if (up[i] > 0) {
              setState(() {
                score += widget.fast ? 15 : 10;
                up[i] = 0;
              });
            }
          },
          child: CustomPaint(size: Size(size, size), painter: Painter2((cv, sz) {
            for (int i = 0; i < 9; i++) {
              final r = i ~/ 3, c = i % 3;
              final rect = Rect.fromLTWH(c * cell + 6, r * cell + 6, cell - 12, cell - 12);
              dRect(cv, rect, const Color(0xFF1F2937), 14);
              dRect(cv, Rect.fromLTWH(rect.left + 10, rect.bottom - cell * 0.3, rect.width - 20, cell * 0.2), const Color(0xFF111827), 30);
              if (up[i] > 0) dEmoji(cv, '🐹', rect.center + Offset(0, -cell * 0.06), cell * 0.58);
            }
          })),
        )),
      ]);
    });
  }
}

// ============ 切水果 ============
class SliceGame extends ArcadeGame {
  @override
  ArcadeState<SliceGame> createState() => _SliceState();
}

class _Fruit {
  double x, y, vx, vy, rot, rv;
  final bool bomb;
  final String icon;
  _Fruit(this.x, this.y, this.vx, this.vy, this.bomb, this.icon) : rot = 0, rv = 0.05;
}

class _SliceState extends ArcadeState<SliceGame> {
  @override
  String get id => 'fruit_slice';
  @override
  String get title => '切水果';
  @override
  String get hint => '手指划过水果即可切开，别碰到炸弹！漏掉 3 个水果游戏结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);
  @override
  bool get showScore => true;

  final math.Random rnd = math.Random();
  final List<_Fruit> fruits = [];
  final List<Offset> trail = [];
  double spawn = 0, t = 0;
  int missed = 0;

  @override
  void reset() {
    fruits.clear();
    trail.clear();
    spawn = 0.3;
    t = 0;
    missed = 0;
  }

  void _spawnWave() {
    final n = 1 + rnd.nextInt(3);
    for (int i = 0; i < n; i++) {
      final x = 50 + rnd.nextDouble() * 260;
      final vy = -(9 + rnd.nextDouble() * 4);
      final vx = (rnd.nextDouble() - 0.5) * 4;
      final bomb = rnd.nextDouble() < 0.16;
      final icons = ['🍉', '🍎', '🍊', '🍇', '🍓', '🍍', '🥝'];
      fruits.add(_Fruit(x, 580, vx, vy, bomb, bomb ? '💣' : icons[rnd.nextInt(icons.length)]));
    }
  }

  @override
  void step() {
    t += 0.016;
    spawn -= 0.016;
    if (spawn <= 0) {
      spawn = math.max(0.5, 1.2 - t * 0.012);
      _spawnWave();
    }
    for (final f in fruits) {
      f.vy += 0.24;
      f.x += f.vx;
      f.y += f.vy;
      f.rot += f.rv;
    }
    final before = fruits.length;
    fruits.removeWhere((f) => f.y > 620);
    if (fruits.length < before) {
      missed += before - fruits.length;
      if (missed >= 3) {
        end();
        return;
      }
    }
    while (trail.length > 14) {
      trail.removeAt(0);
    }
    setState(() {});
  }

  void _move(Offset p, double s) {
    final lp = p / s;
    trail.add(lp);
    for (final f in List.of(fruits)) {
      if ((f.x - lp.dx).abs() < 34 && (f.y - lp.dy).abs() < 34) {
        fruits.remove(f);
        if (f.bomb) {
          end('碰到炸弹了！');
          return;
        }
        score += 10;
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / 360, box.maxHeight / 600);
      return SizedBox(
        width: 360 * s,
        height: 600 * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) {
            trail.clear();
            _move(d.localPosition, s);
          },
          onPanUpdate: (d) => _move(d.localPosition, s),
          child: CustomPaint(
            size: Size(360 * s, 600 * s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, 360, 600), const Color(0xFF1A1024));
    for (final f in fruits) {
      dEmoji(cv, f.icon, Offset(f.x, f.y), 56, rot: f.rot);
    }
    if (trail.length > 1) {
      for (int i = 1; i < trail.length; i++) {
        cv.drawLine(trail[i - 1], trail[i], pStroke(Color.fromARGB(i * 18, 255, 255, 255), 4 + i * 0.6));
      }
    }
    dText(cv, '❤ ${3 - missed}', const Offset(16, 20), 16, Colors.white70);
  }
}

// ============ 方块堆叠 ============
class StackGame extends ArcadeGame {
  @override
  ArcadeState<StackGame> createState() => _StackState();
}

class _StackState extends ArcadeState<StackGame> {
  @override
  String get id => 'stack';
  @override
  String get title => '方块堆叠';
  @override
  String get hint => '方块左右摆动，点击屏幕让它落下叠高，重叠越完整越好';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  final math.Random rnd = math.Random();
  final List<List<double>> blocks = []; // [x, w]
  double curX = 0, curW = 120, dir = 1;
  double baseY = 0; // 底部方块的屏幕基准高度
  bool falling = false;
  double fallY = 0;

  @override
  void reset() {
    blocks
      ..clear()
      ..add([120.0, 120.0]);
    curW = 120;
    curX = 0;
    dir = 1;
    baseY = 480;
    falling = false;
    fallY = 0;
  }

  void _drop() {
    if (falling || over) return;
    final last = blocks.last[0];
    final left = math.max(last, curX), right = math.min(last + blocks.last[1], curX + curW);
    final overlap = right - left;
    if (overlap <= 0) {
      end();
      return;
    }
    blocks.add([left, overlap]);
    score++;
    curW = overlap;
    curX = rnd.nextBool() ? 0 : 360 - curW;
    dir = curX == 0 ? 1 : -1;
    baseY = math.max(140, baseY - 22);
    setState(() {});
  }

  @override
  void step() {
    curX += dir * (1.4 + score * 0.06);
    if (curX < 0) {
      curX = 0;
      dir = 1;
    }
    if (curX + curW > 360) {
      curX = 360 - curW;
      dir = -1;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / 360, box.maxHeight / 560);
      return SizedBox(
        width: 360 * s,
        height: 560 * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _drop,
          child: CustomPaint(
            size: Size(360 * s, 560 * s),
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
    final g = LinearGradient(colors: const [Color(0xFF0F172A), Color(0xFF1E293B)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, 360, 560), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, 360, 560)));
    for (int i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final y = baseY + 40 - i * 22;
      if (y < -30) continue;
      final hue = 190 + i * 12;
      dRect(cv, Rect.fromLTWH(b[0], y, b[1], 22), HSLColor.fromAHSL(1, hue % 360.0, 0.65, 0.55).toColor(), 4);
    }
    final topY = baseY + 40 - blocks.length * 22;
    dRect(cv, Rect.fromLTWH(curX, topY - 26, curW, 22), const Color(0xFFFFD54F), 4);
    dText(cv, '第 ${score + 1} 层', const Offset(180, 40), 20, Colors.white, align: 1, w: FontWeight.bold);
  }
}

// ============ 别踩白块 ============
class PianoTilesGame extends ArcadeGame {
  @override
  ArcadeState<PianoTilesGame> createState() => _PianoState();
}

class _Tile {
  int col;
  double y;
  _Tile(this.col, this.y);
}

class _PianoState extends ArcadeState<PianoTilesGame> {
  @override
  String get id => 'piano_tiles';
  @override
  String get title => '别踩白块';
  @override
  String get hint => '黑块从上方落下，按顺序点击最下面那一行黑块，点错或漏掉即失败';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  final math.Random rnd = math.Random();
  final List<_Tile> tiles = [];
  double speed = 2.2;
  double acc = 0;
  static const double W = 360, H = 560, tileH = 110;

  @override
  void reset() {
    tiles.clear();
    speed = 2.2;
    acc = 0;
    for (int i = 0; i < 5; i++) {
      tiles.add(_Tile(rnd.nextInt(4), -i * tileH));
    }
  }

  @override
  void step() {
    speed = 2.2 + score * 0.08;
    for (final t in tiles) {
      t.y += speed;
    }
    if (tiles.first.y > H) {
      end('漏掉了一个黑块！');
      return;
    }
    if (tiles.last.y > -tileH) {
      tiles.add(_Tile(rnd.nextInt(4), tiles.last.y - tileH));
    }
    setState(() {});
  }

  void _tap(Offset p, double s) {
    final lp = p / s;
    if (tiles.isEmpty) return;
    final target = tiles.first;
    final col = (lp.dx / (W / 4)).floor();
    final row = (lp.dy / H);
    final yTop = target.y, yBot = target.y + tileH;
    if (lp.dy >= yTop && lp.dy <= yBot && col == target.col) {
      setState(() {
        tiles.removeAt(0);
        score++;
      });
    } else if (row > 0.0 && col >= 0 && col < 4 && lp.dy > 0 && lp.dy < H) {
      // 点到白块或点错行
      if (lp.dy >= yTop - 20 && lp.dy <= yBot + 20) {
        end('点到白块了！');
      }
    }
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
          onTapDown: (d) => _tap(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFFF8FAFC));
    for (int i = 0; i < 4; i++) {
      cv.drawLine(Offset(i * W / 4, 0), Offset(i * W / 4, H), pStroke(const Color(0xFFE2E8F0), 2));
    }
    for (final t in tiles) {
      final r = Rect.fromLTWH(t.col * W / 4 + 2, t.y, W / 4 - 4, tileH - 4);
      dRect(cv, r, const Color(0xFF0F172A), 6);
    }
  }
}

// ============ 反应测试 ============
class ReactionGame extends ArcadeGame {
  @override
  ArcadeState<ReactionGame> createState() => _ReactionState();
}

class _ReactionState extends ArcadeState<ReactionGame> {
  @override
  String get id => 'reaction';
  @override
  String get title => '反应测试';
  @override
  String get hint => '屏幕变绿立刻点击，测测你的最快反应速度（毫秒）';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  final math.Random rnd = math.Random();
  int phase = 0; // 0 等待开始 1 准备 2 变绿可点 3 结果
  double delay = 0;
  double ms = 0;
  final List<int> results = [];
  int falseStart = 0;

  @override
  void reset() {
    phase = 0;
    delay = 0;
    ms = 0;
    results.clear();
    falseStart = 0;
  }

  @override
  void step() {
    if (phase == 1) {
      delay -= 0.016;
      if (delay <= 0) {
        phase = 2;
        ms = 0;
      }
    } else if (phase == 2) {
      ms += 16;
      if (ms > 4000) {
        phase = 3;
        ms = 4000;
        results.add(4000);
      }
    }
    setState(() {});
  }

  void _tap() {
    if (over) return;
    setState(() {
      if (phase == 0) {
        phase = 1;
        delay = 0.8 + rnd.nextDouble() * 1.6;
      } else if (phase == 1) {
        falseStart++;
        phase = 0;
        if (falseStart >= 3) end('老是抢跑，再稳一点！');
      } else if (phase == 2) {
        results.add(ms.round());
        score = (results.reduce(math.min) > 0 ? (1000 - results.reduce(math.min) ~/ 2) : 0).clamp(0, 1000);
        if (results.length >= 5) {
          end('5 次平均 ${(results.reduce((a, b) => a + b) / 5).round()} ms');
          return;
        }
        phase = 1;
        delay = 0.8 + rnd.nextDouble() * 1.6;
      } else if (phase == 3) {
        phase = 0;
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: phase == 2 ? const Color(0xFF16A34A) : (phase == 1 ? const Color(0xFFDC2626) : const Color(0xFF1F2937)),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            phase == 0
                ? '点击开始'
                : (phase == 1 ? '等待变绿…' : (phase == 2 ? '立刻点击！' : '慢了！再试一次')),
            style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (results.isNotEmpty) Text('历史反应：${results.join(' / ')} ms', style: const TextStyle(fontSize: 16, color: Colors.white70)),
          const SizedBox(height: 6),
          Text('最快：${results.isEmpty ? '--' : results.reduce(math.min)} ms', style: const TextStyle(fontSize: 18, color: Colors.white)),
        ]),
      ),
    );
  }
}

// ============ 打气球 ============
class BalloonGame extends ArcadeGame {
  @override
  ArcadeState<BalloonGame> createState() => _BalloonState();
}

class _Bal {
  double x, y, vy, w;
  final bool bomb;
  final Color c;
  _Bal(this.x, this.y, this.vy, this.bomb, this.c, this.w);
}

class _BalloonState extends ArcadeState<BalloonGame> {
  @override
  String get id => 'balloon';
  @override
  String get title => '打气球';
  @override
  String get hint => '点击刺破上升的气球，别点炸弹！气球飞到顶部会扣一颗心';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  final List<_Bal> balls = [];
  double spawn = 0;
  int hearts = 3;

  @override
  void reset() {
    balls.clear();
    spawn = 0.3;
    hearts = 3;
  }

  @override
  void step() {
    spawn -= 0.016;
    if (spawn <= 0) {
      spawn = math.max(0.28, 0.8 - score * 0.002);
      final bomb = rnd.nextDouble() < 0.2;
      balls.add(_Bal(30 + rnd.nextDouble() * (W - 60), H + 30, 1.2 + rnd.nextDouble() * 1.4 + score * 0.002, bomb, HSLColor.fromAHSL(1, rnd.nextDouble() * 360, 0.7, 0.6).toColor(), 0));
    }
    for (final b in balls) {
      b.y -= b.vy;
      b.x += math.sin(b.y * 0.02) * 0.6;
    }
    final before = balls.length;
    balls.removeWhere((b) => b.y < -30);
    if (balls.length < before) {
      hearts -= before - balls.length;
      if (hearts <= 0) {
        end();
        return;
      }
    }
    balls.removeWhere((b) => b.w > 0);
    setState(() {});
  }

  void _tap(Offset p, double s) {
    final lp = p / s;
    for (final b in List.of(balls)) {
      if ((b.x - lp.dx).abs() < 24 && (b.y - lp.dy).abs() < 30) {
        balls.remove(b);
        if (b.bomb) {
          end('点到炸弹了！');
          return;
        }
        score += 10;
      }
    }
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
          onTapDown: (d) => setState(() => _tap(d.localPosition, s)),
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
    final g = LinearGradient(colors: const [Color(0xFF0EA5E9), Color(0xFFE0F2FE)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    for (final b in balls) {
      if (b.bomb) {
        dEmoji(cv, '💣', Offset(b.x, b.y), 44);
      } else {
        dCircle(cv, Offset(b.x - 8, b.y - 6), 6, const Color(0x55FFFFFF));
        dEmoji(cv, '🎈', Offset(b.x, b.y), 48);
      }
    }
    dText(cv, '❤ $hearts', const Offset(16, 20), 16, const Color(0xFF0F172A));
  }
}

// ============ 投篮 ============
class BasketballGame extends ArcadeGame {
  @override
  ArcadeState<BasketballGame> createState() => _BasketState();
}

class _BasketState extends ArcadeState<BasketballGame> {
  @override
  String get id => 'basketball';
  @override
  String get title => '投篮';
  @override
  String get hint => '按住篮球往左上方拖动拉弓，松手投篮；篮筐会左右移动';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560;
  double bx = 100, by = H - 90, vx = 0, vy = 0;
  bool flying = false;
  double hoopX = 280, hoopDir = 1;
  bool dragging = false;
  Offset dragStart = Offset.zero, dragNow = Offset.zero;
  double t = 0;

  @override
  void reset() {
    bx = 100;
    by = H - 90;
    vx = 0;
    vy = 0;
    flying = false;
    hoopX = 280;
    hoopDir = 1;
    dragging = false;
    t = 0;
  }

  @override
  void step() {
    t += 0.016;
    // 得分越高篮筐移动越快，但封顶避免后期快到看不清
    hoopX += hoopDir * math.min(6.0, 1.2 + score * 0.1);
    if (hoopX > 300) {
      hoopX = 300;
      hoopDir = -1;
    }
    if (hoopX < 60) {
      hoopX = 60;
      hoopDir = 1;
    }
    if (flying) {
      vy += 0.42;
      final prevY = by;
      bx += vx;
      by += vy;
      // 进筐判定
      if (vy > 0 && prevY < 150 && by >= 150 && (bx - hoopX).abs() < 26) {
        score += 10;
        flying = false;
        _resetBall();
      }
      if (by > H + 40 || bx < -40 || bx > W + 40) {
        flying = false;
        _resetBall();
      }
    }
    setState(() {});
  }

  void _resetBall() {
    bx = 100;
    by = H - 90;
    vx = 0;
    vy = 0;
  }

  void _down(Offset p, double s) {
    dragging = true;
    dragStart = p;
    dragNow = p;
  }

  void _up(Offset p, double s) {
    if (!dragging) return;
    dragging = false;
    dragNow = p;
    final pull = (dragStart - dragNow) / s;
    if (pull.dy > 600) return;
    vx = pull.dx * 0.07;
    vy = pull.dy * 0.07;
    if (vy > -2) return;
    flying = true;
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
          onPanStart: (d) => _down(d.localPosition, s),
          onPanUpdate: (d) => setState(() => dragNow = d.localPosition),
          onPanEnd: (d) => _up(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF7C3AED));
    dRect(cv, const Rect.fromLTWH(0, H - 40, W, 40), const Color(0xFF92400E));
    // 篮板与篮筐
    dRect(cv, Rect.fromLTWH(hoopX - 30, 80, 60, 6), const Color(0xFFF8FAFC), 3);
    cv.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(hoopX - 28, 100, 56, 8), const Radius.circular(4)), pStroke(const Color(0xFFFF7A00), 4));
    cv.drawLine(Offset(hoopX - 28, 104), Offset(hoopX - 36, 140), pStroke(const Color(0xFFFF7A00), 3));
    cv.drawLine(Offset(hoopX + 28, 104), Offset(hoopX + 36, 140), pStroke(const Color(0xFFFF7A00), 3));
    // 球
    dEmoji(cv, '🏀', Offset(bx, by), 44);
    // 拉力指示
    if (dragging) {
      cv.drawLine(dragNow, dragStart, pStroke(const Color(0x88FFFFFF), 3));
      final pull = (dragStart - dragNow);
      cv.drawCircle(dragNow, 8, pFill(const Color(0x88FFFF00)));
      cv.drawLine(Offset(bx, by), Offset(bx + pull.dx * 0.4, by + pull.dy * 0.4), pStroke(const Color(0x88FFFF00), 2));
    }
  }
}

// ============ 高尔夫 ============
class GolfGame extends ArcadeGame {
  @override
  ArcadeState<GolfGame> createState() => _GolfState();
}

class _GolfState extends ArcadeState<GolfGame> {
  @override
  String get id => 'golf';
  @override
  String get title => '高尔夫';
  @override
  String get hint => '朝目标方向拖动拉弓，松手击球，把球打进洞里';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  double bx = 180, by = 460, vx = 0, vy = 0;
  double hx = 260, hy = 120;
  bool dragging = false;
  Offset dragStart = Offset.zero, dragNow = Offset.zero;

  @override
  void reset() {
    bx = 180;
    by = 460;
    vx = 0;
    vy = 0;
    hx = 260;
    hy = 120;
    dragging = false;
  }

  void _newHole() {
    hx = 60 + rnd.nextDouble() * (W - 120);
    hy = 80 + rnd.nextDouble() * 200;
    bx = 60 + rnd.nextDouble() * (W - 120);
    by = 380 + rnd.nextDouble() * 100;
    vx = 0;
    vy = 0;
  }

  @override
  void step() {
    if (vx != 0 || vy != 0) {
      bx += vx;
      by += vy;
      vx *= 0.975;
      vy *= 0.975;
      if (vx.abs() < 0.05 && vy.abs() < 0.05) {
        vx = 0;
        vy = 0;
      }
      // 边界反弹
      if (bx < 16) {
        bx = 16;
        vx = -vx * 0.7;
      }
      if (bx > W - 16) {
        bx = W - 16;
        vx = -vx * 0.7;
      }
      if (by < 16) {
        by = 16;
        vy = -vy * 0.7;
      }
      if (by > H - 16) {
        by = H - 16;
        vy = -vy * 0.7;
      }
      // 进洞
      final d = math.sqrt(math.pow(bx - hx, 2) + math.pow(by - hy, 2));
      if (d < 16) {
        score += 10;
        _newHole();
      }
    }
    setState(() {});
  }

  void _down(Offset p, double s) => setState(() {
        dragging = true;
        dragStart = p;
        dragNow = p;
      });

  void _up(Offset p, double s) {
    if (!dragging) return;
    dragging = false;
    final pull = (dragStart - dragNow) / s;
    vx = pull.dx * 0.1;
    vy = pull.dy * 0.1;
    if (vx.abs() + vy.abs() > 30) {
      vx *= 30 / (vx.abs() + vy.abs());
      vy *= 30 / (vx.abs() + vy.abs());
    }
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
          onPanStart: (d) => _down(d.localPosition, s),
          onPanUpdate: (d) => setState(() => dragNow = d.localPosition),
          onPanEnd: (d) => _up(d.localPosition, s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF4ADE80));
    // 球道纹理
    for (int i = 0; i < 14; i++) {
      cv.drawCircle(Offset((i * 71.0) % W, (i * 53.0) % H), 3, pFill(const Color(0x22000000)));
    }
    // 洞
    dCircle(cv, Offset(hx, hy), 14, const Color(0xFF14532D));
    cv.drawCircle(Offset(hx, hy), 18, pStroke(const Color(0x33FFFFFF), 2));
    dText(cv, '⛳', Offset(hx, hy - 16), 24, Colors.white);
    dCircle(cv, Offset(bx, by), 9, const Color(0xFFFFFFFF));
    dCircle(cv, Offset(bx - 3, by - 3), 3, const Color(0x88CCCCCC));
    if (dragging) {
      cv.drawLine(dragNow, dragStart, pStroke(const Color(0x88FFFFFF), 3));
      cv.drawCircle(dragNow, 6, pFill(const Color(0x88FFFF00)));
    }
  }
}

// ============ 飞刀 ============
class KnifeGame extends ArcadeGame {
  @override
  ArcadeState<KnifeGame> createState() => _KnifeState();
}

class _KnifeState extends ArcadeState<KnifeGame> {
  @override
  String get id => 'knife';
  @override
  String get title => '飞刀';
  @override
  String get hint => '点击屏幕扔出飞刀，扎在旋转的木桩上；不能扎中已有的飞刀';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  final math.Random rnd = math.Random();
  static const double W = 360, H = 560, CX = 180, CY = 180, TR = 66;
  double rot = 0, rotSpeed = 0.03;
  final List<double> knives = []; // 相对角度
  bool flying = false;
  double fy = H, flyTargetY = CY;
  double t = 0;

  @override
  void reset() {
    rot = 0;
    rotSpeed = 0.03;
    knives.clear();
    flying = false;
    fy = H;
    t = 0;
  }

  @override
  void step() {
    rot += rotSpeed;
    t += 0.016;
    if (flying) {
      fy -= 22;
      if (fy <= flyTargetY) {
        flying = false;
        // 判断是否与已有飞刀碰撞（相对角度差）
        final rel = (-math.pi / 2 - rot) % (math.pi * 2);
        bool hit = false;
        for (final a in knives) {
          final d = ((a - rel) % (math.pi * 2) + math.pi * 2) % (math.pi * 2);
          if (d < 0.35 || d > math.pi * 2 - 0.35) hit = true;
        }
        if (hit) {
          end('扎到自己的飞刀了！');
          return;
        }
        knives.add(rel);
        score++;
        rotSpeed *= -1.08;
        fy = H;
      }
    }
    setState(() {});
  }

  void _tap() {
    if (flying || over) return;
    flying = true;
    fy = H;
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
          onTap: _tap,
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
    final g = LinearGradient(colors: const [Color(0xFF0F172A), Color(0xFF1E293B)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    // 木桩
    cv.save();
    cv.translate(CX, CY);
    cv.rotate(rot);
    dCircle(cv, Offset.zero, TR, const Color(0xFFB45309));
    dCircle(cv, Offset.zero, TR - 10, const Color(0xFFD97706));
    for (int i = 0; i < 8; i++) {
      cv.drawLine(Offset(math.cos(i * math.pi / 4) * 10, math.sin(i * math.pi / 4) * 10), Offset(math.cos(i * math.pi / 4) * (TR - 4), math.sin(i * math.pi / 4) * (TR - 4)), pStroke(const Color(0x44FFFFFF), 2));
    }
    cv.restore();
    // 已扎上的飞刀
    for (final a in knives) {
      final ang = a - rot;
      final x = CX + math.cos(ang) * (TR - 6), y = CY + math.sin(ang) * (TR - 6);
      cv.save();
      cv.translate(x, y);
      cv.rotate(ang - math.pi / 2);
      dRect(cv, Rect.fromLTWH(-3, 0, 6, 30), const Color(0xFFE2E8F0), 2);
      dRect(cv, Rect.fromLTWH(-6, 28, 12, 20), const Color(0xFFEF4444), 3);
      cv.restore();
    }
    // 飞行中的飞刀
    if (flying) {
      dRect(cv, Rect.fromLTWH(CX - 3, fy, 6, 34), const Color(0xFFE2E8F0), 2);
      dRect(cv, Rect.fromLTWH(CX - 6, fy + 30, 12, 22), const Color(0xFFEF4444), 3);
    } else {
      dText(cv, '点击扔飞刀', const Offset(CX, H - 40), 18, Colors.white38, align: 1);
    }
  }
}

// ============ 躲避小球 ============
class DodgerGame extends ArcadeGame {
  @override
  ArcadeState<DodgerGame> createState() => _DodgerState();
}

class _DangerBall {
  double x, y, vx, vy, r;
  _DangerBall(this.x, this.y, this.vx, this.vy, this.r);
}

class _DodgerState extends ArcadeState<DodgerGame> {
  @override
  String get id => 'dodger';
  @override
  String get title => '躲避小球';
  @override
  String get hint => '拖动控制自己的小球，躲开满屏弹跳的红球，活得越久越强';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  double px = W / 2, py = H / 2, tx = W / 2, ty = H / 2;
  final List<_DangerBall> balls = [];
  double t = 0, spawn = 0;
  static const double PR = 10;

  @override
  void reset() {
    px = W / 2;
    py = H / 2;
    tx = px;
    ty = py;
    balls.clear();
    t = 0;
    spawn = 0;
  }

  @override
  void step() {
    t += 0.016;
    score = (t * 10).round();
    px += (tx - px) * 0.2;
    py += (ty - py) * 0.2;
    spawn -= 0.016;
    if (spawn <= 0) {
      spawn = math.max(0.35, 1.2 - t * 0.04);
      final ang = rnd.nextDouble() * math.pi * 2;
      final sp = 1.6 + rnd.nextDouble() * 1.4 + t * 0.02;
      balls.add(_DangerBall(rnd.nextDouble() * W, rnd.nextDouble() * H, math.cos(ang) * sp, math.sin(ang) * sp, 12 + rnd.nextDouble() * 10));
    }
    for (final b in balls) {
      b.x += b.vx;
      b.y += b.vy;
      if (b.x < b.r || b.x > W - b.r) {
        b.vx = -b.vx;
        b.x = b.x.clamp(b.r, W - b.r);
      }
      if (b.y < b.r || b.y > H - b.r) {
        b.vy = -b.vy;
        b.y = b.y.clamp(b.r, H - b.r);
      }
      final d = math.sqrt(math.pow(b.x - px, 2) + math.pow(b.y - py, 2));
      if (d < b.r + PR) {
        end();
        return;
      }
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    tx = clampD(p.dx / s, PR, W - PR);
    ty = clampD(p.dy / s, PR, H - PR);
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF070B14));
    for (final b in balls) {
      dCircle(cv, Offset(b.x, b.y), b.r, const Color(0xFFEF4444));
      dCircle(cv, Offset(b.x - b.r * 0.3, b.y - b.r * 0.3), b.r * 0.3, const Color(0x55FFFFFF));
    }
    dCircle(cv, Offset(px, py), PR + 3, const Color(0x3360A5FA));
    dCircle(cv, Offset(px, py), PR, const Color(0xFF38BDF8));
  }
}

// ============ 接金币 ============
class CollectorGame extends ArcadeGame {
  @override
  ArcadeState<CollectorGame> createState() => _CollectorState();
}

class _Item {
  double x, y, vy;
  final int kind; // 0 金币 1 钻石 2 炸弹
  _Item(this.x, this.y, this.vy, this.kind);
}

class _CollectorState extends ArcadeState<CollectorGame> {
  @override
  String get id => 'collector';
  @override
  String get title => '接金币';
  @override
  String get hint => '拖动篮子接住金币和钻石，别接到炸弹！';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  double bx = W / 2;
  final List<_Item> items = [];
  double spawn = 0, t = 0;
  int lives = 3;

  @override
  void reset() {
    bx = W / 2;
    items.clear();
    spawn = 0;
    t = 0;
    lives = 3;
  }

  @override
  void step() {
    t += 0.016;
    spawn -= 0.016;
    if (spawn <= 0) {
      spawn = math.max(0.25, 0.7 - t * 0.01);
      final k = rnd.nextDouble();
      items.add(_Item(24 + rnd.nextDouble() * (W - 48), -24, 2.2 + rnd.nextDouble() * 1.6 + t * 0.02, k < 0.65 ? 0 : (k < 0.85 ? 1 : 2)));
    }
    for (final it in items) {
      it.y += it.vy;
    }
    for (final it in List.of(items)) {
      if (it.y > H - 64 && it.y < H - 20 && (it.x - bx).abs() < 42) {
        items.remove(it);
        if (it.kind == 2) {
          lives--;
          if (lives <= 0) {
            end();
            return;
          }
        } else {
          score += it.kind == 0 ? 10 : 30;
        }
      }
    }
    items.removeWhere((it) => it.y > H + 30);
    setState(() {});
  }

  void _drag(Offset p, double s) => setState(() => bx = clampD(p.dx / s, 42, W - 42));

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
    final g = LinearGradient(colors: const [Color(0xFF1E1B4B), Color(0xFF312E81)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    for (final it in items) {
      if (it.kind == 0) dEmoji(cv, '🪙', Offset(it.x, it.y), 34);
      if (it.kind == 1) dEmoji(cv, '💎', Offset(it.x, it.y), 34);
      if (it.kind == 2) dEmoji(cv, '💣', Offset(it.x, it.y), 34);
    }
    dEmoji(cv, '🧺', Offset(bx, H - 42), 70);
    dText(cv, '❤ $lives', const Offset(16, 20), 16, Colors.white70);
  }
}

// ============ 射箭 ============
class ArcheryGame extends ArcadeGame {
  @override
  ArcadeState<ArcheryGame> createState() => _ArcheryState();
}

class _Arrow {
  double x, y;
  final double vx, vy;
  _Arrow(this.x, this.y, this.vx, this.vy);
}

class _ArcheryState extends ArcadeState<ArcheryGame> {
  @override
  String get id => 'archery';
  @override
  String get title => '射箭';
  @override
  String get hint => '按住屏幕向靶子方向拖动拉弓，松手射箭，越靠近靶心分数越高';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560, TX = 300, TY = 240;
  double ty = TY, tdir = 1;
  bool dragging = false;
  Offset start = Offset.zero, now = Offset.zero;
  final List<_Arrow> arrows = [];
  int shots = 0;

  @override
  void reset() {
    ty = TY;
    tdir = 1;
    dragging = false;
    arrows.clear();
    shots = 0;
  }

  @override
  void step() {
    ty += tdir * 1.6;
    if (ty > 380 || ty < 100) tdir = -tdir;
    for (final a in arrows) {
      a.x += a.vx;
      a.y += a.vy;
    }
    for (final a in List.of(arrows)) {
      if (a.x > W - 10) {
        arrows.remove(a);
        final d = (a.y - ty).abs();
        score += d < 16 ? 50 : (d < 40 ? 20 : (d < 70 ? 10 : 0));
      }
    }
    setState(() {});
  }

  void _up(Offset p, double s) {
    if (!dragging) return;
    dragging = false;
    final pull = (start - now) / s;
    if (pull.dx < 20) return;
    final len = math.sqrt(pull.dx * pull.dx + pull.dy * pull.dy);
    final sp = math.min(16.0, len * 0.1);
    arrows.add(_Arrow(60, 420, sp * pull.dx / len, sp * pull.dy / len));
    shots++;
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
          onPanStart: (d) => setState(() {
            dragging = true;
            start = d.localPosition;
            now = d.localPosition;
          }),
          onPanUpdate: (d) => setState(() => now = d.localPosition),
          onPanEnd: (d) => _up(d.localPosition, s),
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
    final g = LinearGradient(colors: const [Color(0xFF0EA5E9), Color(0xFFBAE6FD)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    dRect(cv, const Rect.fromLTWH(0, 480, W, 80), const Color(0xFF22C55E));
    // 靶子
    dCircle(cv, Offset(TX, ty), 50, Colors.white);
    dCircle(cv, Offset(TX, ty), 40, const Color(0xFFEF4444));
    dCircle(cv, Offset(TX, ty), 28, Colors.white);
    dCircle(cv, Offset(TX, ty), 18, const Color(0xFFEF4444));
    dCircle(cv, Offset(TX, ty), 8, const Color(0xFFFFD54F));
    // 弓
    dEmoji(cv, '🏹', const Offset(54, 420), 46);
    for (final a in arrows) {
      dRect(cv, Rect.fromLTWH(a.x - 10, a.y - 1.5, 25, 3), const Color(0xFF78350F), 2);
    }
    if (dragging) {
      cv.drawLine(start, now, pStroke(const Color(0xAAFFFFFF), 3));
      cv.drawCircle(now, 6, pFill(const Color(0xAAFFFF00)));
    }
  }
}

// ============ 弹弓小鸟 ============
class AngryGame extends ArcadeGame {
  @override
  ArcadeState<AngryGame> createState() => _AngryState();
}

class _Pig {
  double x, y;
  bool alive = true;
  _Pig(this.x, this.y);
}

class _AngryState extends ArcadeState<AngryGame> {
  @override
  String get id => 'angry';
  @override
  String get title => '弹弓小鸟';
  @override
  String get hint => '从弹弓处向后拖动拉满，松手发射小鸟，把绿猪全部砸掉';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560, SX = 70, SY = 420;
  final math.Random rnd = math.Random();
  final List<_Pig> pigs = [];
  double bx = SX, by = SY, vx = 0, vy = 0;
  bool flying = false, dragging = false;
  int birds = 5;
  Offset start = Offset.zero, now = Offset.zero;

  @override
  void reset() {
    pigs.clear();
    for (int i = 0; i < 4; i++) {
      pigs.add(_Pig(220 + (i % 2) * 60, 400 - (i ~/ 2) * 70));
    }
    bx = SX;
    by = SY;
    vx = 0;
    vy = 0;
    flying = false;
    dragging = false;
    birds = 5;
  }

  @override
  void step() {
    if (flying) {
      vy += 0.34;
      bx += vx;
      by += vy;
      for (final p in pigs) {
        if (p.alive && (p.x - bx).abs() < 30 && (p.y - by).abs() < 30) {
          p.alive = false;
          score += 100;
          flying = false;
          if (pigs.any((q) => q.alive)) _nextBird();
        }
      }
      if (flying && (bx > W + 40 || by > H + 40 || bx < -40)) {
        flying = false;
        _nextBird();
      }
      if (!pigs.any((p) => p.alive) && !over) {
        win(200);
      }
    }
    setState(() {});
  }

  void _nextBird() {
    birds--;
    if (birds <= 0) {
      end();
      return;
    }
    bx = SX;
    by = SY;
    vx = 0;
    vy = 0;
  }

  void _up(Offset p, double s) {
    if (!dragging || flying) return;
    dragging = false;
    final pull = (start - now) / s;
    if (pull.dx < -20) return;
    final len = math.sqrt(pull.dx * pull.dx + pull.dy * pull.dy);
    if (len < 10) return;
    final sp = math.min(17.0, len * 0.12);
    vx = sp * pull.dx / len;
    vy = sp * pull.dy / len;
    flying = true;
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
          onPanStart: (d) => setState(() {
            if (flying) return;
            dragging = true;
            start = d.localPosition;
            now = d.localPosition;
          }),
          onPanUpdate: (d) => setState(() => now = d.localPosition),
          onPanEnd: (d) => _up(d.localPosition, s),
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
    final g = LinearGradient(colors: const [Color(0xFF38BDF8), Color(0xFFE0F2FE)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, W, H)));
    dRect(cv, const Rect.fromLTWH(0, 470, W, 90), const Color(0xFF16A34A));
    // 弹弓
    dLine(cv, const Offset(SX - 12, SY + 40), const Offset(SX, SY), const Color(0xFF78350F), 6);
    dLine(cv, const Offset(SX + 12, SY + 40), const Offset(SX, SY), const Color(0xFF78350F), 6);
    for (final p in pigs) {
      if (p.alive) dEmoji(cv, '🐷', Offset(p.x, p.y), 44);
    }
    dEmoji(cv, '🐦', Offset(bx, by), 36);
    if (dragging) {
      cv.drawLine(start, now, pStroke(const Color(0x88FFFFFF), 3));
      cv.drawLine(Offset(SX, SY), now, pStroke(const Color(0x88FFFF00), 2));
    }
    dText(cv, '🐦 × $birds', const Offset(16, 24), 16, const Color(0xFF0F172A));
  }
}

// ============ 平衡球 ============
class BalanceGame extends ArcadeGame {
  @override
  ArcadeState<BalanceGame> createState() => _BalanceState();
}

class _BalanceState extends ArcadeState<BalanceGame> {
  @override
  String get id => 'balance';
  @override
  String get title => '平衡球';
  @override
  String get hint => '按住屏幕左右拖动来倾斜木板，让小球保持在木板上不掉下去';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  static const double W = 360, H = 560, CX = 180, CY = 330, LEN = 120;
  double angle = 0, target = 0, t = 0;
  double px = 180, vx = 0;
  double scaleY = 1;

  @override
  void reset() {
    angle = 0;
    target = 0;
    t = 0;
    px = 180;
    vx = 0;
  }

  @override
  void step() {
    t += 0.016;
    score = (t * 10).round();
    angle += (target - angle) * 0.1;
    // 小球沿木板滚动
    final ax = 0.12 * math.sin(angle) * 10 + math.sin(t * 0.5) * 0.02;
    vx += ax;
    vx *= 0.995;
    px += vx;
    // 木板范围
    final halfX = LEN * math.cos(angle);
    if (px.abs() > halfX) {
      end('小球掉下去了！');
      return;
    }
    setState(() {});
  }

  void _drag(Offset p, double s) {
    final lp = p / s;
    target = clampD((lp.dx - W / 2) / (W / 2) * 0.5, -0.45, 0.45);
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF0B1220));
    cv.save();
    cv.translate(CX, CY);
    cv.rotate(angle);
    dRect(cv, const Rect.fromLTWH(-LEN, -8, LEN * 2, 16), const Color(0xFFF59E0B), 8);
    cv.restore();
    // 球在木板上的位置
    final bx = CX + px * math.cos(angle);
    final by = CY + px * math.sin(angle) - 16;
    dCircle(cv, Offset(bx, by), 16, const Color(0xFF38BDF8));
    dCircle(cv, Offset(bx - 5, by - 5), 5, const Color(0x88FFFFFF));
    dText(cv, '⏱ ${t.toStringAsFixed(1)}s', const Offset(W / 2, 60), 22, Colors.white, align: 1, w: FontWeight.bold);
  }
}

// ============ 跳一跳 ============
class JumpJumpGame extends ArcadeGame {
  @override
  ArcadeState<JumpJumpGame> createState() => _JumpState();
}

class _JumpState extends ArcadeState<JumpJumpGame> {
  @override
  String get id => 'jump_jump';
  @override
  String get title => '跳一跳';
  @override
  String get hint => '按住屏幕蓄力，松手起跳，跳到下一个方块上；蓄力越久跳得越远';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  final math.Random rnd = math.Random();
  double boxX = 120, boxW = 70;
  double nextX = 250, nextW = 70;
  double px = 120, py = 460;
  double charge = 0;
  bool charging = false, jumping = false;
  double t = 0, dur = 0.4;
  double fromX = 0, toX = 0;
  double camX = 0;

  @override
  void reset() {
    boxX = 100;
    boxW = 70;
    nextX = 250;
    nextW = 70;
    px = 100;
    py = 460;
    charge = 0;
    charging = false;
    jumping = false;
    camX = 0;
  }

  @override
  void step() {
    if (charging) {
      charge = math.min(1.4, charge + 0.03);
    }
    if (jumping) {
      t += 0.016;
      final p = clampD(t / dur, 0, 1);
      px = fromX + (toX - fromX) * p;
      py = 460 - math.sin(p * math.pi) * 90;
      if (p >= 1) {
        jumping = false;
        // 判定落点
        if (px > nextX - nextW / 2 && px < nextX + nextW / 2) {
          score++;
          boxX = nextX;
          boxW = nextW;
          px = boxX;
          py = 460;
          nextX = boxX + 110 + rnd.nextDouble() * 90;
          nextW = 50 + rnd.nextDouble() * 40;
          camX = math.max(0, boxX - 100);
        } else {
          end();
        }
      }
    }
    setState(() {});
  }

  void _release() {
    if (!charging || jumping) return;
    charging = false;
    jumping = true;
    t = 0;
    dur = 0.35 + charge * 0.12;
    fromX = px;
    toX = px + 40 + charge * 120;
    charge = 0;
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / 360, box.maxHeight / 560);
      return SizedBox(
        width: 360 * s,
        height: 560 * s,
        child: MultiTouch(
          onDown: (id, p) {
            if (jumping || over) return;
            setState(() {
              charging = true;
              charge = 0;
            });
          },
          onUp: (id, p) => _release(),
          child: CustomPaint(
            size: Size(360 * s, 560 * s),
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
    final g = LinearGradient(colors: const [Color(0xFF1E3A8A), Color(0xFF60A5FA)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
    cv.drawRect(const Rect.fromLTWH(0, 0, 360, 560), Paint()..shader = g.createShader(const Rect.fromLTWH(0, 0, 360, 560)));
    cv.save();
    cv.translate(-camX, 0);
    dRect(cv, Rect.fromLTWH(boxX - boxW / 2, 460, boxW, 60), const Color(0xFF1F2937), 8);
    dRect(cv, Rect.fromLTWH(nextX - nextW / 2, 460, nextW, 60), const Color(0xFF1F2937), 8);
    // 小人
    dEmoji(cv, '🧍', Offset(px, py - 12 - (charging ? charge * 10 : 0)), 40);
    cv.restore();
    if (charging) {
      dRect(cv, Rect.fromLTWH(60, 520, 240, 12), const Color(0x33FFFFFF), 6);
      dRect(cv, Rect.fromLTWH(60, 520, 240 * (charge / 1.4), 12), const Color(0xFFFFD54F), 6);
    }
  }
}

// ============ 颜色匹配 ============
class ColorMatchGame extends ArcadeGame {
  @override
  ArcadeState<ColorMatchGame> createState() => _ColorMatchState();
}

class _ColorMatchState extends ArcadeState<ColorMatchGame> {
  @override
  String get id => 'color_match';
  @override
  String get title => '颜色匹配';
  @override
  String get hint => '选择“字体颜色”对应的颜色，而不是文字写的内容！限时 30 秒';
  @override
  Duration get tick => const Duration(milliseconds: 50);

  static const List<String> names = ['红', '黄', '蓝', '绿'];
  static const List<Color> cols = [Color(0xFFEF4444), Color(0xFFFACC15), Color(0xFF3B82F6), Color(0xFF22C55E)];
  final math.Random rnd = math.Random();
  int wordIdx = 0, inkIdx = 0;
  double left = 30;

  @override
  void reset() {
    _next();
    left = 30;
  }

  void _next() {
    wordIdx = rnd.nextInt(4);
    inkIdx = rnd.nextInt(4);
    if (inkIdx == wordIdx) inkIdx = (inkIdx + 1) % 4;
  }

  @override
  void step() {
    left -= 0.05;
    if (left <= 0) {
      end();
      return;
    }
    setState(() {});
  }

  void _answer(int i) {
    if (over) return;
    setState(() {
      if (i == inkIdx) {
        score += 10;
        left = math.min(30, left + 1.5);
      } else {
        left = math.max(0, left - 3);
      }
      _next();
    });
  }

  @override
  Widget play(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('⏱ ${left.toStringAsFixed(0)}s', style: const TextStyle(color: Colors.white70, fontSize: 18)),
      const SizedBox(height: 20),
      Text(names[wordIdx], style: TextStyle(fontSize: 90, fontWeight: FontWeight.bold, color: cols[inkIdx])),
      const SizedBox(height: 36),
      Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
        for (int i = 0; i < 4; i++)
          GestureDetector(
            onTap: () => _answer(i),
            child: Container(width: 96, height: 60, decoration: BoxDecoration(color: cols[i], borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(names[i], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white))),
          ),
      ]),
    ]);
  }
}

// ============ 数字排序 ============
class NumberOrderGame extends ArcadeGame {
  @override
  ArcadeState<NumberOrderGame> createState() => _OrderState();
}

class _OrderState extends ArcadeState<NumberOrderGame> {
  @override
  String get id => 'number_order';
  @override
  String get title => '数字排序';
  @override
  String get hint => '按 1、2、3… 从小到大的顺序依次点击数字，限时 30 秒';
  @override
  Duration get tick => const Duration(milliseconds: 50);

  static const int n = 5;
  final math.Random rnd = math.Random();
  late List<int> nums;
  int next = 1;
  double left = 30;

  @override
  void reset() {
    nums = List.generate(n * n, (i) => i + 1)..shuffle(rnd);
    next = 1;
    left = 30;
  }

  @override
  void step() {
    left -= 0.05;
    if (left <= 0) {
      end();
      return;
    }
    setState(() {});
  }

  void _tap(int idx) {
    if (over) return;
    setState(() {
      if (nums[idx] == next) {
        score += 5;
        next++;
        if (next > n * n) {
          end('全部点完！', 100);
          return;
        }
      } else {
        left = math.max(0, left - 1.5);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 60) / n;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text('⏱ ${left.toStringAsFixed(0)}s   下一个：$next', style: const TextStyle(color: Colors.white, fontSize: 18)),
        const SizedBox(height: 10),
        SizedBox(
          width: cell * n,
          height: cell * n,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
              if (cc < 0 || cc >= n || rr < 0 || rr >= n) return;
              _tap(rr * n + cc);
            },
            child: CustomPaint(size: Size(cell * n, cell * n), painter: Painter2((cv, sz) {
              for (int i = 0; i < n * n; i++) {
                final r = i ~/ n, c2 = i % n;
                final rect = Rect.fromLTWH(c2 * cell + 4, r * cell + 4, cell - 8, cell - 8);
                final done = nums[i] < next;
                dRect(cv, rect, done ? const Color(0xFF14532D) : const Color(0xFF1E293B), 12);
                dText(cv, '${nums[i]}', rect.center, cell * 0.4, done ? const Color(0xFF4ADE80) : Colors.white, align: 1, w: FontWeight.bold);
              }
            })),
          ),
        ),
      ]);
    });
  }
}

// ============ 心算挑战 ============
class MathQuizGame extends ArcadeGame {
  @override
  ArcadeState<MathQuizGame> createState() => _MathState();
}

class _MathState extends ArcadeState<MathQuizGame> {
  @override
  String get id => 'math_quiz';
  @override
  String get title => '心算挑战';
  @override
  String get hint => '60 秒内快速口算，从四个选项中选出正确答案';
  @override
  Duration get tick => const Duration(milliseconds: 50);

  final math.Random rnd = math.Random();
  String q = '';
  late List<int> opts;
  int ans = 0;
  double left = 60;
  int streak = 0;

  @override
  void reset() {
    left = 60;
    streak = 0;
    _next();
  }

  void _next() {
    final a = 2 + rnd.nextInt(30), b = 2 + rnd.nextInt(20);
    final op = rnd.nextInt(3);
    if (op == 0) {
      ans = a + b;
      q = '$a + $b = ?';
    } else if (op == 1) {
      final hi = math.max(a, b), lo = math.min(a, b);
      ans = hi - lo;
      q = '$hi - $lo = ?';
    } else {
      ans = a * b;
      q = '$a × $b = ?';
    }
    final set = <int>{ans};
    while (set.length < 4) {
      final d = ans + rnd.nextInt(11) - 5;
      if (d != ans) set.add(d);
    }
    opts = set.toList()..shuffle(rnd);
  }

  @override
  void step() {
    left -= 0.05;
    if (left <= 0) {
      end();
      return;
    }
    setState(() {});
  }

  void _answer(int v) {
    if (over) return;
    setState(() {
      if (v == ans) {
        streak++;
        score += 10 + streak * 2;
      } else {
        streak = 0;
        left = math.max(0, left - 3);
      }
      _next();
    });
  }

  @override
  Widget play(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('⏱ ${left.toStringAsFixed(0)}s', style: const TextStyle(color: Colors.white70, fontSize: 18)),
      const SizedBox(height: 16),
      Text(q, style: const TextStyle(fontSize: 52, color: Colors.white, fontWeight: FontWeight.bold)),
      const SizedBox(height: 30),
      Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
        for (final v in opts)
          GestureDetector(
            onTap: () => _answer(v),
            child: Container(
              width: 130,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x3360A5FA))),
              child: Text('$v', style: const TextStyle(fontSize: 26, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
      ]),
    ]);
  }
}
