import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

class TetrisCfg {
  final String id, name, hint;
  final int cols, rows;
  final double speedFactor; // >1 更快
  final bool garbage;
  final int startLines;
  const TetrisCfg(this.id, this.name, {this.hint = '', this.cols = 10, this.rows = 20, this.speedFactor = 1, this.garbage = false, this.startLines = 0});
}

class TetrisGame extends ArcadeGame {
  final TetrisCfg cfg;
  const TetrisGame(this.cfg, {super.key});
  @override
  ArcadeState<TetrisGame> createState() => _TetrisState();
}

const List<List<List<int>>> _baseShapes = [
  [[0, 0, 0, 0], [1, 1, 1, 1], [0, 0, 0, 0], [0, 0, 0, 0]], // I
  [[1, 0, 0], [1, 1, 1], [0, 0, 0]], // J
  [[0, 0, 1], [1, 1, 1], [0, 0, 0]], // L
  [[1, 1], [1, 1]], // O
  [[0, 1, 1], [1, 1, 0], [0, 0, 0]], // S
  [[0, 1, 0], [1, 1, 1], [0, 0, 0]], // T
  [[1, 1, 0], [0, 1, 1], [0, 0, 0]], // Z
];

const List<Color> _pieceColors = [
  Color(0xFF22D3EE),
  Color(0xFF3B82F6),
  Color(0xFFF59E0B),
  Color(0xFFFDE047),
  Color(0xFF22C55E),
  Color(0xFFA855F7),
  Color(0xFFEF4444),
];

List<List<int>> _rotateCW(List<List<int>> m) {
  final n = m.length;
  return [for (int i = 0; i < n; i++) [for (int j = 0; j < n; j++) m[n - 1 - j][i]]];
}

List<List<List<List<int>>>> _buildRotations() {
  final res = <List<List<List<int>>>>[];
  for (final s in _baseShapes) {
    final rots = <List<List<int>>>[s];
    for (int i = 0; i < 3; i++) {
      rots.add(_rotateCW(rots.last));
    }
    res.add(rots);
  }
  return res;
}

final List<List<List<List<int>>>> _rotations = _buildRotations();

class _Piece {
  int type, rot, x, y;
  _Piece(this.type, this.rot, this.x, this.y);
  List<List<int>> get cells => _rotations[type][rot];
}

class _FloatText {
  final double col, row;
  final String text;
  final Color color;
  double t = 0;
  _FloatText(this.col, this.row, this.text, this.color);
}

class _TetrisState extends ArcadeState<TetrisGame> {
  late List<List<int>> grid;
  final math.Random rnd = math.Random();
  _Piece? cur;
  int nextType = 0;
  double dropAcc = 0;
  int lines = 0;
  double garbageTimer = 0;
  final List<int> flashRows = [];
  double flashT = 0;

  // ---- v2.0 动画 ----
  static const double kFlashDur = 0.30;
  /// 被消除整行的原始内容（与 [flashRows] 一一对应），用于“闪光 → 胀大 → 缩小消失”的消行动画
  List<List<int>> _flashData = [];
  final List<_FloatText> _floats = []; // 得分飘字
  double _glide = 1; // 当前方块从上一行滑到当前行的进度 0..1
  int _glideFromY = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint.isEmpty ? '左右滑动移动，点按旋转，下滑速降；下方按钮同样可操作' : widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    grid = List.generate(widget.cfg.rows, (_) => List.filled(widget.cfg.cols, 0));
    nextType = rnd.nextInt(7);
    cur = null;
    spawn();
    dropAcc = 0;
    lines = widget.cfg.startLines;
    garbageTimer = 0;
    flashRows.clear();
    _flashData = [];
    _floats.clear();
    flashT = 0;
    _glide = 1;
  }

  void spawn() {
    _glide = 1;
    final t = nextType;
    nextType = rnd.nextInt(7);
    final shape = _rotations[t][0];
    int top = 0;
    for (int r = 0; r < shape.length; r++) {
      if (shape[r].any((v) => v == 1)) {
        top = r;
        break;
      }
    }
    final p = _Piece(t, 0, widget.cfg.cols ~/ 2 - shape.length ~/ 2, -top);
    cur = p;
    dropAcc = 0;
    if (_collides(shape, p.x, p.y)) {
      end();
    }
  }

  bool _collides(List<List<int>> shape, int px, int py) {
    for (int r = 0; r < shape.length; r++) {
      for (int c = 0; c < shape[r].length; c++) {
        if (shape[r][c] == 0) continue;
        final gx = px + c, gy = py + r;
        if (gx < 0 || gx >= widget.cfg.cols || gy >= widget.cfg.rows) return true;
        if (gy >= 0 && grid[gy][gx] != 0) return true;
      }
    }
    return false;
  }

  void move(int dx) {
    final p = cur;
    if (p == null || over) return;
    if (!_collides(p.cells, p.x + dx, p.y)) {
      p.x += dx;
      setState(() {});
    }
  }

  void rotate() {
    final p = cur;
    if (p == null || over) return;
    final nr = (p.rot + 1) % 4;
    final shape = _rotations[p.type][nr];
    for (final k in [0, -1, 1, -2, 2]) {
      if (!_collides(shape, p.x + k, p.y)) {
        p.rot = nr;
        p.x += k;
        setState(() {});
        return;
      }
    }
  }

  void softDrop() {
    final p = cur;
    if (p == null || over) return;
    if (!_collides(p.cells, p.x, p.y + 1)) {
      p.y++;
      score += 1;
      _glideFromY = p.y - 1;
      _glide = 0;
    } else {
      lock();
    }
    dropAcc = 0;
    setState(() {});
  }

  void hardDrop() {
    final p = cur;
    if (p == null || over) return;
    while (!_collides(p.cells, p.x, p.y + 1)) {
      p.y++;
      score += 2;
    }
    _glide = 1;
    lock();
    setState(() {});
  }

  void lock() {
    final p = cur;
    if (p == null) return;
    final shape = p.cells;
    for (int r = 0; r < shape.length; r++) {
      for (int c = 0; c < shape[r].length; c++) {
        if (shape[r][c] == 0) continue;
        final gy = p.y + r, gx = p.x + c;
        if (gy >= 0 && gy < widget.cfg.rows && gx >= 0 && gx < widget.cfg.cols) {
          grid[gy][gx] = p.type + 1;
        }
      }
    }
    // 消行
    final full = <int>[];
    for (int r = 0; r < widget.cfg.rows; r++) {
      if (grid[r].every((v) => v != 0)) full.add(r);
    }
    if (full.isNotEmpty) {
      // v2.0：先把被消除的行内容存下来，用于消行动画
      _flashData = [for (final r in full) List<int>.from(grid[r])];
      final rest = <List<int>>[];
      for (int r = 0; r < widget.cfg.rows; r++) {
        if (!full.contains(r)) rest.add(grid[r]);
      }
      while (rest.length < widget.cfg.rows) {
        rest.insert(0, List.filled(widget.cfg.cols, 0));
      }
      grid = rest;
      lines += full.length;
      final scoreTable = [0, 100, 300, 500, 800];
      final gained = (scoreTable[math.min(full.length, 4)]) * level;
      score += gained;
      flashRows..clear()..addAll(full);
      flashT = kFlashDur;
      // 得分飘字：从消掉的最下面一行升起
      _floats.add(_FloatText(widget.cfg.cols / 2, full.reduce(math.max).toDouble(), '+$gained', const Color(0xFFFFD54F)));
      if (full.length >= 4) _floats.add(_FloatText(widget.cfg.cols / 2, full.reduce(math.max) - 1.0, 'TETRIS!', const Color(0xFF7DD3FC)));
    }
    cur = null;
    spawn();
  }

  int get level => math.min(20, 1 + lines ~/ 10);

  double get gravityInterval {
    final base = math.max(70.0, 800.0 - (level - 1) * 60.0);
    return base / widget.cfg.speedFactor;
  }

  @override
  void step() {
    final dt = 0.016;
    if (flashT > 0) flashT = math.max(0, flashT - dt);
    if (_glide < 1) _glide = math.min(1, _glide + dt / 0.085);
    if (_floats.isNotEmpty) {
      for (final f in _floats) {
        f.t += dt / 0.75;
      }
      _floats.removeWhere((f) => f.t >= 1);
    }
    final p = cur;
    if (p != null) {
      dropAcc += dt * 1000;
      if (dropAcc >= gravityInterval) {
        dropAcc = 0;
        if (!_collides(p.cells, p.x, p.y + 1)) {
          p.y++;
          _glideFromY = p.y - 1;
          _glide = 0;
        } else {
          lock();
        }
      }
    }
    if (widget.cfg.garbage) {
      garbageTimer += dt;
      if (garbageTimer > 12) {
        garbageTimer = 0;
        grid.removeAt(0);
        final row = List<int>.filled(widget.cfg.cols, 8);
        row[rnd.nextInt(widget.cfg.cols)] = 0;
        row[rnd.nextInt(widget.cfg.cols)] = 0;
        grid.add(row);
        if (cur != null && _collides(cur!.cells, cur!.x, cur!.y)) {
          end();
          return;
        }
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(builder: (c, box) {
            final cols = widget.cfg.cols, rows = widget.cfg.rows;
            final cell = math.min(box.maxWidth / (cols + 4), box.maxHeight / (rows + 0.5));
            final bw = cell * cols, bh = cell * rows;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: rotate,
              onHorizontalDragEnd: (_) {},
              onHorizontalDragUpdate: (d) {
                _hAcc += d.delta.dx;
                if (_hAcc > cell * 0.8) {
                  _hAcc = 0;
                  move(1);
                } else if (_hAcc < -cell * 0.8) {
                  _hAcc = 0;
                  move(-1);
                }
              },
              onVerticalDragUpdate: (d) {
                if (d.delta.dy > cell * 0.9) {
                  softDrop();
                }
              },
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 800) hardDrop();
              },
              child: CustomPaint(
                size: Size(bw + cell * 4, bh),
                painter: Painter2((cv, sz) {
                  cv.save();
                  cv.translate(cell * 2, 0);
                  // 棋盘背景
                  dRect(cv, Rect.fromLTWH(0, 0, bw, bh), const Color(0xFF0B0F16));
                  final gridPaint = pStroke(const Color(0x14FFFFFF), 1);
                  for (int r = 0; r <= rows; r++) {
                    cv.drawLine(Offset(0, r * cell), Offset(bw, r * cell), gridPaint);
                  }
                  for (int c2 = 0; c2 <= cols; c2++) {
                    cv.drawLine(Offset(c2 * cell, 0), Offset(c2 * cell, bh), gridPaint);
                  }
                  // 已固定方块（正在做消行动画的行不画原方块，交给下面的消行动画）
                  final flashing = flashT > 0;
                  for (int r = 0; r < rows; r++) {
                    if (flashing && flashRows.contains(r)) continue;
                    for (int c2 = 0; c2 < cols; c2++) {
                      final v = grid[r][c2];
                      if (v == 0) continue;
                      final col = v == 8 ? const Color(0xFF64748B) : _pieceColors[v - 1];
                      final rr = Rect.fromLTWH(c2 * cell + 1, r * cell + 1, cell - 2, cell - 2);
                      dRect(cv, rr, col, cell * 0.18);
                      dRect(cv, Rect.fromLTWH(rr.left + cell * 0.15, rr.top + cell * 0.15, cell * 0.25, cell * 0.12), const Color(0x55FFFFFF), 2);
                    }
                  }
                  // v2.0 消行动画：整行白闪 → 方块胀大 → 缩小淡出
                  if (flashing && _flashData.isNotEmpty) {
                    final fp = (1 - flashT / kFlashDur).clamp(0.0, 1.0);
                    final shrink = (1 - Curves.easeInCubic.transform(((fp - 0.30) / 0.70).clamp(0.0, 1.0)));
                    final grow = 1 + 0.18 * math.sin(math.pi * fp);
                    final fade = 1 - ((fp - 0.55) / 0.45).clamp(0.0, 1.0);
                    cv.drawRect(Rect.fromLTWH(0, 0, bw, bh), pFill(Color.fromARGB((70 * fade).round(), 255, 255, 255)));
                    for (int k = 0; k < flashRows.length && k < _flashData.length; k++) {
                      final r = flashRows[k];
                      cv.drawRect(Rect.fromLTWH(0, r * cell, bw, cell), pFill(Color.fromARGB((110 * fade).round(), 255, 255, 255)));
                      final row = _flashData[k];
                      for (int c2 = 0; c2 < cols; c2++) {
                        final v = row[c2];
                        if (v == 0) continue;
                        final base = v == 8 ? const Color(0xFF64748B) : _pieceColors[v - 1];
                        final col = Color.lerp(base, Colors.white, (1 - fp * 2.0).clamp(0.0, 1.0))!.withValues(alpha: fade.clamp(0.0, 1.0));
                        final sz = (cell - 2) * grow * shrink;
                        if (sz <= 0.5) continue;
                        final center = Offset((c2 + 0.5) * cell, (r + 0.5) * cell);
                        dRect(cv, Rect.fromCenter(center: center, width: sz, height: sz), col, cell * 0.18 * shrink);
                      }
                    }
                  }
                  final p = cur;
                  if (p != null && !over) {
                    final shape = p.cells;
                    // v2.0：方块逐格下落时在上一行与当前行之间平滑滑行
                    final gOff = _glide >= 1 ? 0.0 : (_glideFromY - p.y) * cell * (1 - Curves.easeOutCubic.transform(_glide));
                    // 幽灵
                    int gy = p.y;
                    while (!_collides(shape, p.x, gy + 1)) {
                      gy++;
                    }
                    for (int r = 0; r < shape.length; r++) {
                      for (int c2 = 0; c2 < shape[r].length; c2++) {
                        if (shape[r][c2] == 0) continue;
                        final x = (p.x + c2) * cell, y = (gy + r) * cell;
                        if (gy + r < 0) continue;
                        dRect(cv, Rect.fromLTWH(x + 2, y + 2, cell - 4, cell - 4), const Color(0x22FFFFFF), cell * 0.18);
                      }
                    }
                    for (int r = 0; r < shape.length; r++) {
                      for (int c2 = 0; c2 < shape[r].length; c2++) {
                        if (shape[r][c2] == 0) continue;
                        final x = (p.x + c2) * cell, y = (p.y + r) * cell + gOff;
                        if (y + cell <= 0) continue;
                        dRect(cv, Rect.fromLTWH(x + 1, y + 1, cell - 2, cell - 2), _pieceColors[p.type], cell * 0.18);
                        dRect(cv, Rect.fromLTWH(x + 1 + cell * 0.15, y + 1 + cell * 0.15, cell * 0.25, cell * 0.12), const Color(0x55FFFFFF), 2);
                      }
                    }
                  }
                  // v2.0 得分飘字
                  for (final f in _floats) {
                    final fp = Curves.easeOutCubic.transform(f.t.clamp(0.0, 1.0));
                    final alpha = (1 - f.t * f.t).clamp(0.0, 1.0);
                    dText(cv, f.text, Offset(f.col * cell, (f.row + 0.6 - 1.8 * fp) * cell), f.text.length > 3 ? 15 : 17,
                        f.color.withValues(alpha: alpha), align: 1, w: FontWeight.bold);
                  }
                  // 右侧信息
                  final ox = bw + cell * 0.5;
                  dText(cv, '下一个', Offset(ox, 10), 11, Colors.white54);
                  final nt = _rotations[nextType][0];
                  for (int r = 0; r < nt.length; r++) {
                    for (int c2 = 0; c2 < nt[r].length; c2++) {
                      if (nt[r][c2] == 0) continue;
                      dRect(cv, Rect.fromLTWH(ox + c2 * cell * 0.8, 24 + r * cell * 0.8, cell * 0.8 - 2, cell * 0.8 - 2), _pieceColors[nextType], 2);
                    }
                  }
                  dText(cv, '等级', Offset(ox, 24 + cell * 3.6), 11, Colors.white54);
                  dText(cv, '$level', Offset(ox, 24 + cell * 3.6 + 18), 20, Colors.white, w: FontWeight.bold);
                  dText(cv, '行数', Offset(ox, 24 + cell * 3.6 + 52), 11, Colors.white54);
                  dText(cv, '$lines', Offset(ox, 24 + cell * 3.6 + 70), 20, Colors.white, w: FontWeight.bold);
                  cv.restore();
                }),
              ),
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          // 窄屏（320dp）上 5 个按钮会横向溢出，用 FittedBox 等比缩小兜底
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _btn(Icons.chevron_left_rounded, '左移', () => move(-1)),
                _btn(Icons.rotate_right_rounded, '旋转', rotate),
                _btn(Icons.chevron_right_rounded, '右移', () => move(1)),
                _btn(Icons.arrow_downward_rounded, '速降', softDrop),
                _btn(Icons.vertical_align_bottom_rounded, '直落', hardDrop),
              ],
            ),
          ),
        ),
      ],
    );
  }

  double _hAcc = 0;

  Widget _btn(IconData icon, String tip, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Tooltip(
          message: tip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white, size: 30),
            ),
          ),
        ),
      );
}

const List<TetrisCfg> kTetrisConfigs = [
  TetrisCfg('tetris', '俄罗斯方块', hint: '左右滑动移动，点按旋转，下滑加速，快速下滑直落'),
  TetrisCfg('tetris_fast', '极速俄罗斯', hint: '下落速度大幅加快，考验瞬间判断', speedFactor: 2.4, startLines: 20),
  TetrisCfg('tetris_bomb', '垃圾行俄罗斯', hint: '每 12 秒底部会涌入一行带缺口的垃圾方块', garbage: true),
];
