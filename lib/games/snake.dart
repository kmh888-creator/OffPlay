import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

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
    if (acc < stepMs) {
      setState(() {});
      return;
    }
    acc = 0;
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
                  // 蛇
                  for (int i = 0; i < body.length; i++) {
                    final b = body[i];
                    final rect = Rect.fromLTWH((b % cols) * cell + 1, (b ~/ cols) * cell + 1, cell - 2, cell - 2);
                    final t = i / math.max(1, body.length);
                    final col = Color.lerp(const Color(0xFF4ADE80), const Color(0xFF0E7490), t)!;
                    dRect(cv, rect, i == 0 ? const Color(0xFF22C55E) : col, (cell - 2) * 0.35);
                    if (i == 0) {
                      dCircle(cv, rect.center + Offset(-cell * 0.16, -cell * 0.1), cell * 0.08, Colors.black87);
                      dCircle(cv, rect.center + Offset(cell * 0.16, -cell * 0.1), cell * 0.08, Colors.black87);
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
  SnakeCfg('snake_maze', '迷宫贪吃蛇', maze: true, startMs: 150, hint: '场上有石块障碍，别撞上去'),
];
