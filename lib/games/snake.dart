import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';
import '../engine/anim.dart';

class SnakeCfg {
  final String id, name, hint;
  final int cols, rows;
  final double startMs, minMs;
  final bool wrap, maze;
  const SnakeCfg(this.id, this.name, {this.hint = '', this.cols = 18, this.rows = 22, this.startMs = 170, this.minMs = 70, this.wrap = false, this.maze = false});
}

class SnakeGame extends ArcadeGame {
  final SnakeCfg cfg;
  const SnakeGame(this.cfg, {super.key});
  @override
  ArcadeState<SnakeGame> createState() => _SnakeState();
}

class _SnakeState extends ArcadeState<SnakeGame> {
  final math.Random rnd = math.Random();
  late List<int> body; // 索引 = r*cols+c，头部在前
  late List<int> walls;
  int dir = 0; // 0 上 1 右 2 下 3 左
  int nextDir = 0;
  int food = 0;
  double acc = 0;
  double stepMs = 170;
  double eatFlash = 0;

  // v2.0 动画：记录上一步的蛇身位置，让每一节在两个格子之间平滑滑行；吃到果实时新尾巴弹出
  List<int> _prevBody = [];
  double _glideT = 0; // 当前这一步已经过去的秒数
  double _glideDur = 0.12; // 滑行补间时长（不超过一个移动周期）
  double _eatT = 0; // 吃到果实后的“长出一节”动画计时

  int get cols => widget.cfg.cols;
  int get rows => widget.cfg.rows;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint.isEmpty ? '滑动屏幕或使用方向按钮控制小蛇，吃掉果实变长' : widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    final cy = rows ~/ 2, cx = cols ~/ 2;
    body = [cy * cols + cx, cy * cols + cx - 1, cy * cols + cx - 2];
    dir = 1;
    nextDir = 1;
    acc = 0;
    stepMs = widget.cfg.startMs;
    eatFlash = 0;
    _prevBody = List<int>.of(body);
    _glideT = 0;
    _glideDur = 0.12;
    _eatT = 0;
    walls = [];
    if (widget.cfg.maze) {
      for (int r = 4; r < rows - 4; r += 5) {
        for (int c = 4; c < cols - 4; c += 6) {
          walls.add(r * cols + c);
          if (c + 1 < cols) walls.add(r * cols + c + 1);
        }
      }
    }
    _placeFood();
  }

  void _placeFood() {
    final free = <int>[];
    for (int i = 0; i < cols * rows; i++) {
      if (!body.contains(i) && !walls.contains(i)) free.add(i);
    }
    if (free.isEmpty) {
      win();
      return;
    }
    food = free[rnd.nextInt(free.length)];
  }

  void _turn(int d) {
    if (d == nextDir) return;
    if ((d + 2) % 4 == nextDir) return;
    nextDir = d;
  }

  @override
  void step() {
    acc += 16;
    if (eatFlash > 0) eatFlash -= 0.05;
    _glideT += 0.016;
    if (_eatT > 0) _eatT = math.max(0, _eatT - 0.016);
    if (acc < stepMs) {
      setState(() {});
      return;
    }
    acc = 0;
    _prevBody = List<int>.of(body);
    _glideT = 0;
    _glideDur = math.max(0.04, math.min(0.12, stepMs / 1000 * 0.85));
    dir = nextDir;
    final head = body.first;
    int r = head ~/ cols, c = head % cols;
    if (dir == 0) r--;
    if (dir == 1) c++;
    if (dir == 2) r++;
    if (dir == 3) c--;
    if (widget.cfg.wrap) {
      r = (r + rows) % rows;
      c = (c + cols) % cols;
    } else if (r < 0 || r >= rows || c < 0 || c >= cols) {
      end();
      return;
    }
    final nh = r * cols + c;
    if (walls.contains(nh) || body.sublist(0, body.length - 1).contains(nh)) {
      end();
      return;
    }
    body.insert(0, nh);
    if (nh == food) {
      score += 10;
      eatFlash = 1;
      _eatT = 0.26;
      stepMs = math.max(widget.cfg.minMs, widget.cfg.startMs - score * 0.35);
      _placeFood();
    } else {
      body.removeLast();
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.max(4.0, math.min(box.maxWidth / cols, (box.maxHeight - 150) / rows));
      final w = cell * cols, h = cell * rows;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: w,
            height: h,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) {
                if (d.delta.distance < 8) return;
                if (d.delta.dx.abs() > d.delta.dy.abs()) {
                  _turn(d.delta.dx > 0 ? 1 : 3);
                } else {
                  _turn(d.delta.dy > 0 ? 2 : 0);
                }
              },
              child: CustomPaint(
                size: Size(w, h),
                painter: Painter2((cv, sz) {
                  dRect(cv, Rect.fromLTWH(0, 0, w, h), const Color(0xFF0D1117), 8);
                  for (int i = 0; i < cols; i++) {
                    for (int j = 0; j < rows; j++) {
                      if ((i + j) % 2 == 0) dRect(cv, Rect.fromLTWH(i * cell, j * cell, cell, cell), const Color(0x0800FF88));
                    }
                  }
                  for (final wl in walls) {
                    dRect(cv, Rect.fromLTWH((wl % cols) * cell + 1, (wl ~/ cols) * cell + 1, cell - 2, cell - 2), const Color(0xFF475569), 3);
                  }
                  // 食物
                  final fr = food ~/ cols, fc = food % cols;
                  final fs = cell * (1 + 0.15 * math.sin(eatFlash * 10));
                  dEmoji(cv, '🍎', Offset((fc + 0.5) * cell, (fr + 0.5) * cell), fs);
                  // 蛇（v2.0：这一节从上一格平滑滑到当前格）
                  final glide = _glideDur <= 0 ? 1.0 : (_glideT / _glideDur).clamp(0.0, 1.0);
                  final gk = easeOutCubic(glide);
                  Offset gridCenter(int idx) => Offset((idx % cols + 0.5) * cell, (idx ~/ cols + 0.5) * cell);
                  for (int i = 0; i < body.length; i++) {
                    final b = body[i];
                    var center = gridCenter(b);
                    double scale = 1;
                    if (_prevBody.isNotEmpty && gk < 1) {
                      final pi = i < _prevBody.length ? i : _prevBody.length - 1;
                      final p = _prevBody[pi];
                      final dx = (b % cols) - (p % cols), dy = (b ~/ cols) - (p ~/ cols);
                      // 普通一步（相邻格）才做补间；穿墙瞬移和倒退/回到原位（刚长出的尾巴）直接落位
                      if ((dx.abs() + dy.abs()) == 1) {
                        center = Offset.lerp(gridCenter(p), center, gk)!;
                      }
                    }
                    if (i == body.length - 1 && _eatT > 0) {
                      // 刚吃到果实时，新长出来的尾巴由小弹出
                      scale = 0.4 + 0.6 * easeOutBack(1 - _eatT / 0.26);
                    }
                    final sz = cell - 2;
                    final sc = sz * scale;
                    final rect = Rect.fromCenter(center: center, width: sc, height: sc);
                    final t = i / math.max(1, body.length);
                    final col = Color.lerp(const Color(0xFF4ADE80), const Color(0xFF0E7490), t)!;
                    if (scale > 0.05) {
                      dRect(cv, rect, i == 0 ? const Color(0xFF22C55E) : col, sc * 0.35);
                      if (i == 0) {
                        dCircle(cv, rect.center + Offset(-cell * 0.16 * scale, -cell * 0.1 * scale), cell * 0.08, Colors.black87);
                        dCircle(cv, rect.center + Offset(cell * 0.16 * scale, -cell * 0.1 * scale), cell * 0.08, Colors.black87);
                      }
                    }
                  }
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _dpad(),
        ],
      );
    });
  }

  Widget _dpad() {
    Widget btn(IconData icon, int d) => InkWell(
          onTap: () => setState(() => _turn(d)),
          borderRadius: BorderRadius.circular(12),
          child: Container(width: 48, height: 42, decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Colors.white)),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.keyboard_arrow_up, 0),
      Row(mainAxisSize: MainAxisSize.min, children: [btn(Icons.keyboard_arrow_left, 3), const SizedBox(width: 48), btn(Icons.keyboard_arrow_right, 1)]),
      btn(Icons.keyboard_arrow_down, 2),
    ]);
  }
}

const List<SnakeCfg> kSnakeConfigs = [
  SnakeCfg('snake', '贪吃蛇'),
  SnakeCfg('snake_wrap', '穿墙贪吃蛇', wrap: true, hint: '撞墙会从对面穿出来，方向键与滑动均可操作'),
  SnakeCfg('snake_fast', '极速贪吃蛇', startMs: 100, minMs: 45, hint: '速度飞快，考验反应！'),
];
