import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

/// 像素位图绘制
void drawBitmap(Canvas c, List<String> rows, Offset topLeft, double px, Color col) {
  final p = pFill(col);
  for (int r = 0; r < rows.length; r++) {
    final row = rows[r];
    for (int i = 0; i < row.length; i++) {
      if (row.codeUnitAt(i) != 88) continue; // 'X'
      c.drawRect(Rect.fromLTWH(topLeft.dx + i * px, topLeft.dy + r * px, px + 0.6, px + 0.6), p);
    }
  }
}

class TrexCfg {
  final String id, name, hint;
  final String skin; // dino / ninja
  final double startSpeed, maxSpeed;
  final bool doubleJump;
  const TrexCfg(this.id, this.name, {this.hint = '', this.skin = 'dino', this.startSpeed = 5.5, this.maxSpeed = 13, this.doubleJump = false});
}

class TrexGame extends ArcadeGame {
  final TrexCfg cfg;
  const TrexGame(this.cfg, {super.key});
  @override
  ArcadeState<TrexGame> createState() => _TrexState();
}

const List<String> _dinoStand = [
  "............XXXXXXX.",
  "...........XXXXXXXXX",
  "...........XXX.XXXXX",
  "...........XXXXXXXXX",
  "...........XXXXXXXX.",
  "...........XXXXXX...",
  "X..........XXXXXXX..",
  "XX........XXXXXXXX..",
  "XXX......XXXXXXXXX..",
  "XXXX....XXXXXXXXXX..",
  "XXXXX..XXXXXXXXXXX..",
  ".XXXXXXXXXXXXXXXX...",
  "..XXXXXXXXXXXXXX....",
  "...XXXXXXXXXXXX.....",
  "....XXXXXXXXXX......",
  ".....XXXXXXXX.......",
  ".....XXXXXXX........",
  ".....XX..XXX........",
  "....XXX..XXX........",
  "....XXX...XX........",
  "....XX....XXX.......",
  "...XXX....XXX.......",
];

const List<String> _dinoRun1 = [
  "............XXXXXXX.",
  "...........XXXXXXXXX",
  "...........XXX.XXXXX",
  "...........XXXXXXXXX",
  "...........XXXXXXXX.",
  "...........XXXXXX...",
  "X..........XXXXXXX..",
  "XX........XXXXXXXX..",
  "XXX......XXXXXXXXX..",
  "XXXX....XXXXXXXXXX..",
  "XXXXX..XXXXXXXXXXX..",
  ".XXXXXXXXXXXXXXXX...",
  "..XXXXXXXXXXXXXX....",
  "...XXXXXXXXXXXX.....",
  "....XXXXXXXXXX......",
  ".....XXXXXXXX.......",
  ".....XXXXXXXX.......",
  ".....XXX..XXX.......",
  "....XXX....XX.......",
  "....XX.....XXX......",
  "...XXX......XX......",
  "..XXX............XXX",
];

const List<String> _ninjaStand = [
  "......XXXXXX......",
  ".....XXXXXXXX.....",
  ".....XXXXXXXXXX...",
  ".....XXXXXXXXXXX..",
  ".....XX.XXXXXXX...",
  ".....XXXXXXX......",
  "......XXXXX.......",
  "....XXXXXXXX......",
  "...XXXXXXXXXX.....",
  "..XXXXXXXXXXXXX...",
  "..XXXXXXXXXXXXXX..",
  "..XXXX.XXXX.XXXX..",
  "......XXXX.XXXX...",
  "......XXXX.XXX....",
  "......XXX..XXX....",
  "......XXX..XXX....",
  ".....XXXX..XXXX...",
  ".....XXX....XXX...",
  ".....XXX....XXX...",
  "....XXXX....XXXX..",
];

const List<String> _ninjaRun = [
  "......XXXXXX......",
  ".....XXXXXXXX.....",
  ".....XXXXXXXXXX...",
  ".....XXXXXXXXXXX..",
  ".....XX.XXXXXXX...",
  ".....XXXXXXX......",
  "......XXXXX.......",
  "....XXXXXXXX......",
  "...XXXXXXXXXX.....",
  "..XXXXXXXXXXXXX...",
  "..XXXXXXXXXXXXXX..",
  "..XXXX.XXXX.XXXX..",
  "......XXXX.XXXX...",
  ".....XXXX..XXX....",
  "....XXXX....XXX...",
  "...XXXX......XXX..",
  "..XXXX........XXX.",
  ".XXX...........XX.",
  "XXXX............X.",
  "XX................",
];

class _Ob {
  double x, w, h, y; // y: 顶部距离地面的高度（负值=贴地）
  final int kind; // 0 小仙人掌 1 大仙人掌 2 飞鸟
  _Ob(this.x, this.w, this.h, this.y, this.kind);
}

class _TrexState extends ArcadeState<TrexGame> {
  static const double W = 600, H = 240, GROUND = 196;
  final math.Random rnd = math.Random();
  double speed = 6;
  double jumpH = 0, vy = 0;
  int jumps = 0;
  bool ducking = false;
  double dist = 0;
  double groundOff = 0;
  int frames = 0;
  final List<_Ob> obs = [];
  double nextSpawn = 300;
  bool night = false;
  double nightFade = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint.isEmpty ? '点击屏幕上方跳跃，按住下方蹲下躲避飞鸟' : widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    speed = widget.cfg.startSpeed;
    jumpH = 0;
    vy = 0;
    jumps = 0;
    ducking = false;
    dist = 0;
    groundOff = 0;
    frames = 0;
    obs.clear();
    nextSpawn = 320;
    night = false;
    nightFade = 0;
  }

  bool get _isNinja => widget.cfg.skin == 'ninja';
  double get _bodyH => _isNinja ? 40 : 44;
  double get _bodyW => _isNinja ? 32 : 40;
  double get _duckH => _isNinja ? 24 : 26;

  void jump() {
    if (over) return;
    final maxJumps = (widget.cfg.doubleJump || _isNinja) ? 2 : 1;
    if (jumps < maxJumps) {
      vy = 12.2;
      jumps++;
      ducking = false;
    }
  }

  void _spawn() {
    final k = rnd.nextDouble();
    if (k < 0.55) {
      final n = 1 + rnd.nextInt(3);
      obs.add(_Ob(W + 20, 14.0 * n, 32, 0, 0));
    } else if (k < 0.85) {
      obs.add(_Ob(W + 20, 22, 50, 0, 1));
    } else {
      obs.add(_Ob(W + 20, 42, 24, rnd.nextBool() ? 22 : 58, 2));
    }
    nextSpawn = 90 + rnd.nextDouble() * (150 - speed * 4) + speed * 14;
  }

  @override
  void step() {
    frames++;
    speed = math.min(widget.cfg.maxSpeed, widget.cfg.startSpeed + dist * 0.00016);
    dist += speed;
    score = (dist / 12).round();
    groundOff = (groundOff + speed) % 24;
    // 物理
    if (jumpH > 0 || vy > 0) {
      vy -= 0.62;
      jumpH += vy;
      if (jumpH <= 0) {
        jumpH = 0;
        vy = 0;
        jumps = 0;
      }
    }
    // 夜间切换
    final cycle = (score ~/ 500) % 2 == 1;
    if (cycle != night) {
      night = cycle;
    }
    nightFade += ((night ? 1 : 0) - nightFade) * 0.05;

    // 障碍
    for (final o in obs) {
      o.x -= speed * (o.kind == 2 ? 1.25 : 1);
    }
    obs.removeWhere((o) => o.x + o.w < -30);
    nextSpawn -= speed;
    if (nextSpawn <= 0) _spawn();

    // 碰撞
    final dx = 62.0, dw = _bodyW * 0.72;
    final dh = ducking && jumpH == 0 ? _duckH : _bodyH;
    final dTop = GROUND - jumpH - dh;
    for (final o in obs) {
      final or = Rect.fromLTWH(o.x + 3, GROUND - o.h - o.y - (o.kind == 2 ? 30 : 0) + (o.kind == 2 ? 10 : 0), o.w - 6, o.h - 4);
      final dr = Rect.fromLTWH(dx, dTop, dw, dh);
      if (dr.overlaps(or)) {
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
      final ducks = <int>{};
      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          onDown: (id, p) {
            final lp = p / s;
            if (lp.dy > GROUND - 20) {
              // 下半个区域按住 = 蹲下（空中则快速下落），松手恢复
              ducks.add(id);
              setState(() {
                ducking = true;
                if (jumpH > 0) vy = math.min(vy, -6);
              });
            } else {
              setState(jump);
            }
          },
          onUp: (id, p) {
            if (ducks.remove(id)) {
              setState(() {
                if (ducks.isEmpty) ducking = false;
              });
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
    final bg = Color.lerp(const Color(0xFFF7F7F2), const Color(0xFF1B1F2A), nightFade)!;
    final fg = Color.lerp(const Color(0xFF535353), const Color(0xFFE8E8E8), nightFade)!;
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), bg);

    // 地面
    dLine(cv, Offset(0, GROUND), Offset(W, GROUND), fg, 2);
    for (double x = -groundOff; x < W; x += 24) {
      dLine(cv, Offset(x, GROUND + 8), Offset(x + 10, GROUND + 8), fg.withValues(alpha: 0.5), 2);
    }
    for (double x = -groundOff * 0.6; x < W; x += 60) {
      cv.drawCircle(Offset(x + 20, GROUND + 18), 1.5, pFill(fg.withValues(alpha: 0.4)));
    }

    // 云
    final cx = (W - (dist * 0.12) % (W + 160)) + 80;
    dRect(cv, Rect.fromLTWH(cx, 40, 46, 12), fg.withValues(alpha: 0.25), 6);
    dRect(cv, Rect.fromLTWH(cx + 14, 32, 24, 12), fg.withValues(alpha: 0.25), 6);
    dRect(cv, Rect.fromLTWH(cx + 26, 26, 14, 12), fg.withValues(alpha: 0.25), 6);

    // 障碍
    for (final o in obs) {
      if (o.kind == 0 || o.kind == 1) {
        final col = o.kind == 0 ? fg : fg;
        if (o.kind == 0) {
          final n = (o.w / 14).round();
          for (int i = 0; i < n; i++) {
            final x = o.x + i * 14;
            dRect(cv, Rect.fromLTWH(x + 4, GROUND - 32, 6, 32), col, 2);
            dRect(cv, Rect.fromLTWH(x, GROUND - 24, 5, 5), col, 2);
            dRect(cv, Rect.fromLTWH(x, GROUND - 24, 4, 10), col, 2);
            dRect(cv, Rect.fromLTWH(x + 9, GROUND - 26, 5, 5), col, 2);
            dRect(cv, Rect.fromLTWH(x + 10, GROUND - 26, 4, 10), col, 2);
          }
        } else {
          dRect(cv, Rect.fromLTWH(o.x + 6, GROUND - 50, 10, 50), col, 3);
          dRect(cv, Rect.fromLTWH(o.x, GROUND - 38, 6, 6), col, 2);
          dRect(cv, Rect.fromLTWH(o.x, GROUND - 38, 6, 16), col, 2);
          dRect(cv, Rect.fromLTWH(o.x + 16, GROUND - 40, 6, 6), col, 2);
          dRect(cv, Rect.fromLTWH(o.x + 16, GROUND - 40, 6, 16), col, 2);
        }
      } else {
        // 翼龙
        final flap = (frames ~/ 10) % 2 == 0;
        final y = GROUND - o.y - 34;
        dRect(cv, Rect.fromLTWH(o.x + 8, y, 22, 8), fg, 3);
        dRect(cv, Rect.fromLTWH(o.x + 26, y + 1, 12, 5), fg, 2);
        dRect(cv, Rect.fromLTWH(o.x + 34, y + 4, 8, 4), fg, 1);
        if (flap) {
          dRect(cv, Rect.fromLTWH(o.x, y - 8, 22, 8), fg, 3);
        } else {
          dRect(cv, Rect.fromLTWH(o.x + 2, y + 8, 20, 6), fg, 3);
        }
      }
    }

    // 恐龙
    final sprite = _isNinja
        ? ((jumpH > 0 || frames ~/ 6 % 2 == 0) ? _ninjaRun : _ninjaStand)
        : ((jumpH > 0) ? _dinoRun1 : (frames ~/ 6 % 2 == 0 ? _dinoStand : _dinoRun1));
    final px = _isNinja ? 2.1 : 2.0;
    final spH = sprite.length * px;
    if (ducking && jumpH == 0) {
      // 蹲下：压扁绘制
      cv.save();
      cv.translate(62, GROUND);
      cv.scale(1.0, 0.55);
      drawBitmap(cv, sprite, Offset(0, -spH), px, fg);
      cv.restore();
    } else {
      drawBitmap(cv, sprite, Offset(62, GROUND - jumpH - spH), px, fg);
    }
    // 分数
    dText(cv, 'HI ${best.toString().padLeft(5, '0')}  ${score.toString().padLeft(5, '0')}', const Offset(W - 16, 22), 16, fg.withValues(alpha: 0.8), align: 2, w: FontWeight.bold);
  }
}

const List<TrexCfg> kTrexConfigs = [
  TrexCfg('trex', '小恐龙快跑', skin: 'dino'),
  TrexCfg('trex_fast', '小恐龙·极速版', skin: 'dino', startSpeed: 8.5, maxSpeed: 18, doubleJump: true, hint: '速度更快，支持二段跳！点击屏幕上方跳跃，按住下方下蹲'),
  TrexCfg('runner_ninja', '像素忍者跑酷', skin: 'ninja', startSpeed: 6.5, maxSpeed: 15, doubleJump: true, hint: '忍者支持二段跳，按住下方滑铲躲避飞镖'),
];
