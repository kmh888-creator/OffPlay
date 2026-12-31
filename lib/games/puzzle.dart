import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';
import '../engine/anim.dart';

// ============ 2048 ============
class G2048Cfg {
  final String id, name;
  final int n;
  const G2048Cfg(this.id, this.name, this.n);
}

class Game2048 extends ArcadeGame {
  final G2048Cfg cfg;
  const Game2048(this.cfg, {super.key});
  @override
  ArcadeState<Game2048> createState() => _G2048State();
}

/// v2.0：2048 的方块移动/合并动画记录。每个“目标格”一条，记录它从哪些格子滑过来。
class _CellAnim {
  final int toR, toC, v;

  /// 来源格坐标 [r, c]：空 = 本回合新生成的方块；1 个 = 普通滑动；2 个 = 两块合并。
  final List<List<int>> sources;
  const _CellAnim(this.toR, this.toC, this.v, this.sources);
}

class _G2048State extends ArcadeState<Game2048> {
  late List<List<int>> g;
  final math.Random rnd = math.Random();
  bool won = false;

  // ---- v2.0 动画 ----
  static const double kSlideDur = 0.11; // 滑动补间时长（秒）
  static const double kPopDur = 0.16; // 合并弹跳时长（秒）
  static const double kAppearDur = 0.16; // 新方块出现时长（秒）

  @override
  bool get animated => true;

  /// 最近一次移动产生的动画（为空或时间已过时按静态棋盘绘制）。
  List<_CellAnim> _anims = const [];
  double _animT0 = -10;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '滑动屏幕合并相同数字，冲击 2048！';
  @override
  Duration get tick => const Duration(milliseconds: 50);
  @override
  bool get autoTick => false; // v2.0：改用动画时钟按需重绘，不再空转定时器

  @override
  void reset() {
    g = List.generate(widget.cfg.n, (_) => List.filled(widget.cfg.n, 0));
    won = false;
    _anims = const [];
    _animT0 = -10;
    _add();
    _add();
  }

  void _add({List<_CellAnim>? record}) {
    final empty = <List<int>>[];
    for (int r = 0; r < widget.cfg.n; r++) {
      for (int c = 0; c < widget.cfg.n; c++) {
        if (g[r][c] == 0) empty.add([r, c]);
      }
    }
    if (empty.isEmpty) return;
    final p = empty[rnd.nextInt(empty.length)];
    final v = rnd.nextDouble() < 0.9 ? 2 : 4;
    g[p[0]][p[1]] = v;
    record?.add(_CellAnim(p[0], p[1], v, const []));
  }

  void _doMove(int dir) {
    // dir: 0 左 1 右 2 上 3 下
    final n = widget.cfg.n;
    bool moved = false;
    final ng = List.generate(n, (_) => List.filled(n, 0));
    final anims = <_CellAnim>[];
    for (int i = 0; i < n; i++) {
      final vals = <int>[];
      final pos = <List<int>>[];
      for (int k = 0; k < n; k++) {
        int r, c;
        if (dir == 0) {
          r = i;
          c = k;
        } else if (dir == 1) {
          r = i;
          c = n - 1 - k;
        } else if (dir == 2) {
          r = k;
          c = i;
        } else {
          r = n - 1 - k;
          c = i;
        }
        final v = g[r][c];
        if (v != 0) {
          vals.add(v);
          pos.add([r, c]);
        }
      }
      final out = <int>[];
      final srcs = <List<List<int>>>[];
      for (int k = 0; k < vals.length; k++) {
        if (k + 1 < vals.length && vals[k] == vals[k + 1]) {
          final nv = vals[k] * 2;
          out.add(nv);
          srcs.add([pos[k], pos[k + 1]]);
          score += nv;
          if (nv >= 2048) won = true;
          k++;
        } else {
          out.add(vals[k]);
          srcs.add([pos[k]]);
        }
      }
      for (int k = 0; k < n; k++) {
        int r, c;
        if (dir == 0) {
          r = i;
          c = k;
        } else if (dir == 1) {
          r = i;
          c = n - 1 - k;
        } else if (dir == 2) {
          r = k;
          c = i;
        } else {
          r = n - 1 - k;
          c = i;
        }
        final v = k < out.length ? out[k] : 0;
        ng[r][c] = v;
        if (v != g[r][c]) moved = true;
        if (v != 0) anims.add(_CellAnim(r, c, v, srcs[k]));
      }
    }
    if (!moved) return;
    g = ng;
    _add(record: anims);
    if (!_canMove()) {
      end();
    }
    _anims = anims;
    _animT0 = anim.now;
    anim.wake(kSlideDur + kPopDur + 0.06);
    setState(() {});
  }

  bool _canMove() {
    final n = widget.cfg.n;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (g[r][c] == 0) return true;
        if (r + 1 < n && g[r][c] == g[r + 1][c]) return true;
        if (c + 1 < n && g[r][c] == g[r][c + 1]) return true;
      }
    }
    return false;
  }

  Color _tileColor(int v) {
    const map = {
      0: Color(0xFF2A2F3A),
      2: Color(0xFFEEE4DA),
      4: Color(0xFFEDE0C8),
      8: Color(0xFFF2B179),
      16: Color(0xFFF59563),
      32: Color(0xFFF67C5F),
      64: Color(0xFFF65E3B),
      128: Color(0xFFEDCF72),
      256: Color(0xFFEDCC61),
      512: Color(0xFFEDC850),
      1024: Color(0xFFEDC53F),
      2048: Color(0xFFEDC22E),
    };
    return map[v] ?? const Color(0xFF3C3A32);
  }

  void _drawTile(Canvas cv, Offset center, double size, int v) {
    if (size <= 1 || v <= 0) return;
    final rect = Rect.fromCenter(center: center, width: size, height: size);
    dRect(cv, rect, _tileColor(v), size * 0.085);
    final fs = v < 100 ? size * 0.40 : (v < 1000 ? size * 0.30 : size * 0.24);
    dText(cv, '$v', center, fs, v <= 4 ? const Color(0xFF776E65) : Colors.white, align: 1, w: FontWeight.bold);
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final n = widget.cfg.n;
      final cell = math.min(box.maxWidth, box.maxHeight) / (n + 0.3) + 0.0;
      final size = cell * n;
      final pad = cell * 0.07;
      final tileSize = cell - pad * 2;
      Offset centerOf(int r, int c) => Offset((c + 0.5) * cell, (r + 0.5) * cell);
      return SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanEnd: (d) {
            final v = d.velocity.pixelsPerSecond;
            if (v.distance < 180) return;
            if (v.dx.abs() > v.dy.abs()) {
              _doMove(v.dx > 0 ? 1 : 0);
            } else {
              _doMove(v.dy > 0 ? 3 : 2);
            }
          },
          onTapDown: (d) {
            // 点按四分区域也可移动（点靠近哪边就往哪边滑）
            final p = d.localPosition;
            final dx = p.dx - size / 2, dy = p.dy - size / 2;
            if (dx.abs() > dy.abs()) {
              _doMove(dx > 0 ? 1 : 0);
            } else {
              _doMove(dy > 0 ? 3 : 2);
            }
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF1B1F2A), 10);
              // 底盘格
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  dRect(cv, Rect.fromLTWH(c2 * cell + pad, r * cell + pad, tileSize, tileSize), _tileColor(0), cell * 0.08);
                }
              }
              final el = anim.now - _animT0;
              final total = kSlideDur + kPopDur;
              if (_anims.isEmpty || el < 0 || el >= total) {
                // 静止状态：直接按逻辑棋盘绘制
                for (int r = 0; r < n; r++) {
                  for (int c2 = 0; c2 < n; c2++) {
                    final v = g[r][c2];
                    if (v > 0) _drawTile(cv, centerOf(r, c2), tileSize, v);
                  }
                }
                return;
              }
              // 动画中：滑动补间 → 合并弹跳 → 新块回弹出现
              final slideP = easeOutCubic((el / kSlideDur).clamp(0.0, 1.0));
              for (final a in _anims) {
                final to = centerOf(a.toR, a.toC);
                if (a.sources.isEmpty) {
                  // 新生成的方块：稍晚一点弹出
                  final p = ((el - kSlideDur * 0.45) / kAppearDur).clamp(0.0, 1.0);
                  if (p <= 0) continue;
                  _drawTile(cv, to, tileSize * easeOutBack(p), a.v);
                } else if (a.sources.length == 1) {
                  final s = a.sources[0];
                  final from = centerOf(s[0], s[1]);
                  _drawTile(cv, Offset.lerp(from, to, slideP)!, tileSize, a.v);
                } else {
                  // 两块合一块：两个源方块一起滑到目标格，然后合并结果弹一下
                  for (final s in a.sources) {
                    final from = centerOf(s[0], s[1]);
                    _drawTile(cv, Offset.lerp(from, to, slideP)!, tileSize, a.v ~/ 2);
                  }
                  if (el >= kSlideDur) {
                    final pp = ((el - kSlideDur) / kPopDur).clamp(0.0, 1.0);
                    _drawTile(cv, to, tileSize * (1 + 0.22 * math.sin(math.pi * pp)), a.v);
                  }
                }
              }
            }, repaint: anim),
          ),
        ),
      );
    });
  }
}

const List<G2048Cfg> k2048Configs = [
  G2048Cfg('g2048', '2048', 4),
  G2048Cfg('g2048_big', '2048·进阶 5×5', 5),
  G2048Cfg('g2048_huge', '2048·大师 6×6', 6),
];

// ============ 扫雷 ============
class MineCfg {
  final String id, name;
  final int rows, cols, mines;
  const MineCfg(this.id, this.name, this.rows, this.cols, this.mines);
}

class MinesweeperGame extends ArcadeGame {
  final MineCfg cfg;
  const MinesweeperGame(this.cfg, {super.key});
  @override
  ArcadeState<MinesweeperGame> createState() => _MineState();
}

class _MineState extends ArcadeState<MinesweeperGame> {
  final math.Random rnd = math.Random();
  late List<List<int>> board; // -1 未揭开，-2 旗子；揭开后 0..8
  late List<List<bool>> mine;
  bool flagMode = false;
  int opened = 0;
  bool dead = false;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '点按揭开格子，长按插旗；点击右上角按钮切换插旗模式';
  @override
  Duration get tick => const Duration(milliseconds: 200);
  @override
  bool get autoTick => false;

  int get rows => widget.cfg.rows;
  int get cols => widget.cfg.cols;

  @override
  void reset() {
    flagMode = false;
    opened = 0;
    dead = false;
    board = List.generate(rows, (_) => List.filled(cols, -1));
    mine = List.generate(rows, (_) => List.filled(cols, false));
  }

  int _count(int r, int c) {
    int n = 0;
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        final rr = r + dr, cc = c + dc;
        if (rr >= 0 && rr < rows && cc >= 0 && cc < cols && mine[rr][cc]) n++;
      }
    }
    return n;
  }

  void _place(int sr, int sc) {
    int placed = 0;
    while (placed < widget.cfg.mines) {
      final r = rnd.nextInt(rows), c = rnd.nextInt(cols);
      if (mine[r][c]) continue;
      if ((r - sr).abs() <= 1 && (c - sc).abs() <= 1) continue;
      mine[r][c] = true;
      placed++;
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        board[r][c] = _count(r, c);
      }
    }
  }

  void _open(int r, int c) {
    if (r < 0 || r >= rows || c < 0 || c >= cols) return;
    if (board[r][c] != -1) return;
    // 首次点击保证安全
    final anyOpen = opened > 0;
    if (mine[r][c]) {
      if (!anyOpen) {
        mine = List.generate(rows, (_) => List.filled(cols, false));
        _place(r, c);
      } else {
        dead = true;
        board[r][c] = 9;
        end();
        return;
      }
    }
    board[r][c] = _count(r, c);
    opened++;
    if (board[r][c] == 0) {
      for (int dr = -1; dr <= 1; dr++) {
        for (int dc = -1; dc <= 1; dc++) {
          _open(r + dr, c + dc);
        }
      }
    }
  }

  int get flags {
    int n = 0;
    for (final r in board) {
      for (final v in r) {
        if (v == -2) n++;
      }
    }
    return n;
  }

  void _checkWin() {
    if (opened == rows * cols - widget.cfg.mines) {
      score = widget.cfg.mines * 10;
      win(score);
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth / cols, (box.maxHeight - 60) / rows);
      final size = Size(cell * cols, cell * rows);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => setState(() => flagMode = !flagMode),
                icon: Icon(flagMode ? Icons.flag : Icons.touch_app),
                label: Text(flagMode ? '插旗模式' : '揭开模式'),
              ),
              const SizedBox(width: 12),
              Text('💣 ${widget.cfg.mines - flags}', style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: size.width,
            height: size.height,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                if (over) return;
                final c0 = (d.localPosition.dx / cell).floor(), r0 = (d.localPosition.dy / cell).floor();
                if (r0 < 0 || r0 >= rows || c0 < 0 || c0 >= cols) return;
                setState(() {
                  if (flagMode) {
                    if (board[r0][c0] == -1) board[r0][c0] = -2;
                    else if (board[r0][c0] == -2) board[r0][c0] = -1;
                  } else if (board[r0][c0] >= 0) {
                    // 已揭开数字：快速展开周围
                    int f = 0;
                    for (int dr = -1; dr <= 1; dr++) {
                      for (int dc = -1; dc <= 1; dc++) {
                        final rr = r0 + dr, cc = c0 + dc;
                        if (rr >= 0 && rr < rows && cc >= 0 && cc < cols && board[rr][cc] == -2) f++;
                      }
                    }
                    if (f == board[r0][c0]) {
                      for (int dr = -1; dr <= 1; dr++) {
                        for (int dc = -1; dc <= 1; dc++) {
                          _open(r0 + dr, c0 + dc);
                        }
                      }
                    }
                  } else if (board[r0][c0] == -1) {
                    _open(r0, c0);
                  }
                  _checkWin();
                });
              },
              onLongPressStart: (d) {
                if (over) return;
                final c0 = (d.localPosition.dx / cell).floor(), r0 = (d.localPosition.dy / cell).floor();
                if (r0 < 0 || r0 >= rows || c0 < 0 || c0 >= cols) return;
                setState(() {
                  if (board[r0][c0] == -1) board[r0][c0] = -2;
                  else if (board[r0][c0] == -2) board[r0][c0] = -1;
                });
              },
              child: CustomPaint(
                size: size,
                painter: Painter2((cv, sz) {
                  const numColors = [
                    Colors.transparent,
                    Color(0xFF60A5FA),
                    Color(0xFF4ADE80),
                    Color(0xFFF87171),
                    Color(0xFFA78BFA),
                    Color(0xFFFB923C),
                    Color(0xFF22D3EE),
                    Color(0xFFFDE047),
                    Color(0xFFE5E7EB),
                  ];
                  for (int r = 0; r < rows; r++) {
                    for (int c2 = 0; c2 < cols; c2++) {
                      final v = board[r][c2];
                      final rect = Rect.fromLTWH(c2 * cell + 1, r * cell + 1, cell - 2, cell - 2);
                      if (v == -1) {
                        dRect(cv, rect, const Color(0xFF374151), 3);
                        dRect(cv, Rect.fromLTWH(rect.left + 2, rect.top + 2, rect.width - 4, 3), const Color(0x22FFFFFF), 2);
                      } else if (v == -2) {
                        dRect(cv, rect, const Color(0xFF374151), 3);
                        dEmoji(cv, '🚩', rect.center, cell * 0.62);
                      } else if (v == 9) {
                        dRect(cv, rect, const Color(0xFF7F1D1D), 3);
                        dEmoji(cv, '💣', rect.center, cell * 0.62);
                      } else {
                        dRect(cv, rect, const Color(0xFF1F2937), 3);
                        if (v > 0) dText(cv, '$v', rect.center, cell * 0.55, numColors[v], align: 1, w: FontWeight.bold);
                      }
                    }
                  }
                }),
              ),
            ),
          ),
        ],
      );
    });
  }
}

const List<MineCfg> kMineConfigs = [
  MineCfg('mine_beginner', '扫雷·初级', 9, 9, 10),
  MineCfg('mine_inter', '扫雷·中级', 12, 14, 28),
  MineCfg('mine_expert', '扫雷·高级', 14, 18, 52),
];

// ============ 数字华容道（滑块拼图） ============
class SlideCfg {
  final String id, name;
  final int n;
  const SlideCfg(this.id, this.name, this.n);
}

class SlidingPuzzle extends ArcadeGame {
  final SlideCfg cfg;
  const SlidingPuzzle(this.cfg, {super.key});
  @override
  ArcadeState<SlidingPuzzle> createState() => _SlideState();
}

class _SlideState extends ArcadeState<SlidingPuzzle> {
  final math.Random rnd = math.Random();
  late List<int> tiles;
  int blank = 0;
  int moves = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '点击与空格相邻的数字即可滑动，按顺序排好 1~N 即通关';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  int get n => widget.cfg.n;

  @override
  void reset() {
    tiles = List.generate(n * n, (i) => i);
    blank = n * n - 1;
    moves = 0;
    // 随机走步打乱（保证可解）
    int last = -1;
    for (int k = 0; k < n * n * 60; k++) {
      final nb = _neighbors(blank).where((x) => x != last).toList();
      final pick = nb[rnd.nextInt(nb.length)];
      last = blank;
      tiles[blank] = tiles[pick];
      tiles[pick] = 0;
      blank = pick;
    }
  }

  List<int> _neighbors(int idx) {
    final r = idx ~/ n, c = idx % n;
    final res = <int>[];
    if (r > 0) res.add(idx - n);
    if (r < n - 1) res.add(idx + n);
    if (c > 0) res.add(idx - 1);
    if (c < n - 1) res.add(idx + 1);
    return res;
  }

  void _tap(int idx) {
    if (over) return;
    if (!_neighbors(blank).contains(idx)) return;
    setState(() {
      tiles[blank] = tiles[idx];
      tiles[idx] = 0;
      blank = idx;
      moves++;
      score = moves;
      bool ok = true;
      for (int i = 0; i < n * n - 1; i++) {
        if (tiles[i] != i + 1) ok = false;
      }
      if (ok) {
        // 通关
        best = math.max(best, 0);
        win(0);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight) / (n + 0.2);
      final size = cell * n;
      return SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= n || rr < 0 || rr >= n) return;
            _tap(rr * n + cc);
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              for (int i = 0; i < n * n; i++) {
                final r = i ~/ n, c2 = i % n;
                final rect = Rect.fromLTWH(c2 * cell + 3, r * cell + 3, cell - 6, cell - 6);
                final v = tiles[i];
                if (v == 0) {
                  dRect(cv, rect, const Color(0xFF161B24), 10);
                } else {
                  final done = v == i + 1;
                  dRect(cv, rect, done ? const Color(0xFF2563EB) : const Color(0xFF3B4A63), 10);
                  dText(cv, '$v', rect.center, cell * (n > 4 ? 0.32 : 0.4), Colors.white, align: 1, w: FontWeight.bold);
                }
              }
            }),
          ),
        ),
      );
    });
  }
}

const List<SlideCfg> kSlideConfigs = [
  SlideCfg('slide3', '数字华容道 3×3', 3),
  SlideCfg('slide4', '数字华容道 4×4', 4),
  SlideCfg('slide5', '数字华容道 5×5', 5),
];

// ============ 关灯（Lights Out） ============
class LightsGame extends ArcadeGame {
  final int n;
  final String id, name;
  const LightsGame(this.id, this.name, this.n, {super.key});
  @override
  ArcadeState<LightsGame> createState() => _LightsState();
}

class _LightsState extends ArcadeState<LightsGame> {
  final math.Random rnd = math.Random();
  late List<List<bool>> grid;
  int moves = 0;

  @override
  String get id => widget.id;
  @override
  String get title => widget.name;
  @override
  String get hint => '点击一盏灯会翻转它和上下左右相邻的灯，把所有灯熄灭即通关';
  @override
  bool get autoTick => false;

  int get n => widget.n;

  @override
  void reset() {
    // 从“全灭”状态出发做若干次随机翻转得到初始局面：这样每个初始局面都一定有解，
    // 且灯亮数不少于 n 盏（直接随机布雷会让 4×4 有 15/16 的局面无解）。
    moves = 0;
    do {
      grid = List.generate(n, (_) => List.filled(n, false));
      final k = n * 2 + rnd.nextInt(n * 2 + 1);
      for (int i = 0; i < k; i++) {
        _flip(rnd.nextInt(n), rnd.nextInt(n));
      }
    } while (_litCount() < n);
    score = 0;
  }

  int _litCount() {
    int x = 0;
    for (final r in grid) {
      for (final v in r) {
        if (v) x++;
      }
    }
    return x;
  }

  void _flip(int r, int c) {
    for (final d in const [
      [0, 0],
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1]
    ]) {
      final rr = r + d[0], cc = c + d[1];
      if (rr >= 0 && rr < n && cc >= 0 && cc < n) grid[rr][cc] = !grid[rr][cc];
    }
  }

  void _tap(int r, int c) {
    if (over) return;
    setState(() {
      _flip(r, c);
      moves++;
      score = moves;
      if (_litCount() == 0) {
        // 步数越少越好：分数按剩余步数计算（仅展示步数）
        end('全部熄灭！', 0);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight) / (n + 0.4);
      final size = cell * n;
      return SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= n || rr < 0 || rr >= n) return;
            _tap(rr, cc);
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  final rect = Rect.fromLTWH(c2 * cell + cell * 0.06, r * cell + cell * 0.06, cell * 0.88, cell * 0.88);
                  if (grid[r][c2]) {
                    dRect(cv, rect.inflate(3), const Color(0x44FFD54F), 14);
                    dRect(cv, rect, const Color(0xFFFFD54F), 12);
                  } else {
                    dRect(cv, rect, const Color(0xFF232A36), 12);
                  }
                }
              }
            }),
          ),
        ),
      );
    });
  }
}
