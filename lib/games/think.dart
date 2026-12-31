import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 数独 ============
class SudokuCfg {
  final String id, name;
  final int clues;
  const SudokuCfg(this.id, this.name, this.clues);
}

class SudokuGame extends ArcadeGame {
  final SudokuCfg cfg;
  const SudokuGame(this.cfg, {super.key});
  @override
  ArcadeState<SudokuGame> createState() => _SudokuState();
}

class _SudokuState extends ArcadeState<SudokuGame> {
  final math.Random rnd = math.Random();
  late List<List<int>> sol, grid;
  late List<List<bool>> given;
  int? selR, selC;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '点击空格，再点下方数字填入；每行、每列、每个 3×3 宫都要有 1~9 不重复';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    selR = null;
    selC = null;
    sol = List.generate(9, (_) => List.filled(9, 0));
    _fill(sol);
    grid = [for (final r in sol) List<int>.from(r)];
    final cells = List.generate(81, (i) => i)..shuffle(rnd);
    int removed = 81 - widget.cfg.clues;
    for (final idx in cells) {
      if (removed <= 0) break;
      grid[idx ~/ 9][idx % 9] = 0;
      removed--;
    }
    given = List.generate(9, (r) => List.generate(9, (c) => grid[r][c] != 0));
  }

  bool _ok(int r, int c, int v) {
    for (int i = 0; i < 9; i++) {
      if (grid[r][i] == v || grid[i][c] == v) return false;
    }
    final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        if (grid[br + i][bc + j] == v) return false;
      }
    }
    return true;
  }

  bool _fill(List<List<int>> g) {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (g[r][c] != 0) continue;
        final vals = List.generate(9, (i) => i + 1)..shuffle(rnd);
        for (final v in vals) {
          bool ok = true;
          for (int i = 0; i < 9; i++) {
            if (g[r][i] == v || g[i][c] == v) {
              ok = false;
              break;
            }
          }
          if (ok) {
            final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
            for (int i = 0; i < 3; i++) {
              for (int j = 0; j < 3; j++) {
                if (g[br + i][bc + j] == v) ok = false;
              }
            }
          }
          if (ok) {
            g[r][c] = v;
            if (_fill(g)) return true;
            g[r][c] = 0;
          }
        }
        return false;
      }
    }
    return true;
  }

  void _input(int v) {
    if (selR == null || over) return;
    setState(() {
      final r = selR!, c = selC!;
      if (given[r][c]) return;
      if (v == 0) {
        grid[r][c] = 0;
      } else if (grid[r][c] == v) {
        grid[r][c] = 0;
      } else {
        grid[r][c] = v;
      }
      bool full = true;
      for (final row in grid) {
        for (final x in row) {
          if (x == 0) full = false;
        }
      }
      if (full) {
        bool good = true;
        for (int i = 0; i < 9; i++) {
          for (int j = 0; j < 9; j++) {
            final val = grid[i][j];
            grid[i][j] = 0;
            final ok = _ok(i, j, val);
            grid[i][j] = val;
            if (!ok) good = false;
          }
        }
        if (good) {
          score = widget.cfg.clues * 10;
          win(100);
        }
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 70) / 9.4;
      final size = cell * 9;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: size,
          height: size,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
              if (cc < 0 || cc >= 9 || rr < 0 || rr >= 9) return;
              setState(() {
                selR = rr;
                selC = cc;
              });
            },
            child: CustomPaint(
              size: Size(size, size),
              painter: Painter2((cv, sz) {
                dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF111827), 6);
                for (int r = 0; r < 9; r++) {
                  for (int c2 = 0; c2 < 9; c2++) {
                    final rect = Rect.fromLTWH(c2 * cell, r * cell, cell, cell);
                    if (selR == r && selC == c2) dRect(cv, rect, const Color(0x333B82F6));
                    final v = grid[r][c2];
                    if (v != 0) {
                      final bad = !given[r][c2] && !_ok(r, c2, v);
                      dText(cv, '$v', rect.center, cell * 0.6, bad ? const Color(0xFFF87171) : (given[r][c2] ? Colors.white : const Color(0xFF60A5FA)), align: 1, w: FontWeight.bold);
                    }
                  }
                }
                for (int i = 0; i <= 9; i++) {
                  final strong = i % 3 == 0;
                  cv.drawLine(Offset(i * cell, 0), Offset(i * cell, size), pStroke(strong ? const Color(0xFF94A3B8) : const Color(0x22FFFFFF), strong ? 2 : 1));
                  cv.drawLine(Offset(0, i * cell), Offset(size, i * cell), pStroke(strong ? const Color(0xFF94A3B8) : const Color(0x22FFFFFF), strong ? 2 : 1));
                }
              }),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          for (int i = 1; i <= 9; i++)
            InkWell(
              onTap: () => _input(i),
              borderRadius: BorderRadius.circular(8),
              child: Container(width: 34, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)), child: Text('$i', style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold))),
            ),
          InkWell(
            onTap: () => _input(0),
            borderRadius: BorderRadius.circular(8),
            child: Container(width: 44, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF7F1D1D), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.backspace_outlined, color: Colors.white, size: 20)),
          ),
        ]),
      ]);
    });
  }
}

const List<SudokuCfg> kSudokuConfigs = [
  SudokuCfg('sudoku_easy', '数独·入门', 42),
  SudokuCfg('sudoku_mid', '数独·进阶', 34),
  SudokuCfg('sudoku_hard', '数独·大师', 26),
];

// ============ 推箱子 ============
class SokobanCfg {
  final String id, name;
  final List<String> levels;
  const SokobanCfg(this.id, this.name, this.levels);
}

class SokobanGame extends ArcadeGame {
  final SokobanCfg cfg;
  const SokobanGame(this.cfg, {super.key});
  @override
  ArcadeState<SokobanGame> createState() => _SokoState();
}

class _SokoState extends ArcadeState<SokobanGame> {
  int level = 0;
  late List<String> rows;
  int pr = 0, pc = 0;
  int moves = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '滑动屏幕控制小人推箱子，把所有箱子推到目标点上即过关';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 0;
    score = 0;
    _load();
  }

  void _load() {
    rows = widget.cfg.levels[level].split('\n').map((e) => e).toList();
    moves = 0;
    for (int r = 0; r < rows.length; r++) {
      for (int c = 0; c < rows[r].length; c++) {
        if (rows[r][c] == '@' || rows[r][c] == '+') {
          pr = r;
          pc = c;
        }
      }
    }
  }

  bool _wall(int r, int c) {
    if (r < 0 || r >= rows.length || c < 0 || c >= rows[r].length) return true;
    return rows[r][c] == '#';
  }

  void _move(int dr, int dc) {
    if (over) return;
    final nr = pr + dr, nc = pc + dc;
    if (_wall(nr, nc)) return;
    final ch = rows[nr][nc];
    setState(() {
      if (ch == r'$' || ch == '*') {
        final br = nr + dr, bc = nc + dc;
        if (_wall(br, bc)) return;
        final bch = rows[br][bc];
        if (bch == r'$' || bch == '*' || bch == '#') return;
        // 移动箱子
        final newBox = bch == '.' ? '*' : r'$';
        rows[br] = rows[br].replaceRange(bc, bc + 1, newBox);
        rows[nr] = rows[nr].replaceRange(nc, nc + 1, ch == r'$' ? '@' : '+');
      } else {
        rows[nr] = rows[nr].replaceRange(nc, nc + 1, ch == '.' ? '+' : '@');
      }
      // 离开的格子恢复
      final oldCh = rows[pr][pc];
      rows[pr] = rows[pr].replaceRange(pc, pc + 1, oldCh == '+' ? '.' : ' ');
      pr = nr;
      pc = nc;
      moves++;
      // 过关判定：没有 $ 了
      bool done = true;
      for (final r in rows) {
        if (r.contains('\$')) done = false;
      }
      if (done) {
        if (level + 1 < widget.cfg.levels.length) {
          level++;
          score += 100;
          _load();
        } else {
          win(300);
        }
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final h = rows.length;
      int w = 0;
      for (final r in rows) {
        w = math.max(w, r.length);
      }
      final cell = math.min(box.maxWidth / (w + 0.5), (box.maxHeight - 110) / (h + 0.5));
      final size = Size(cell * w, cell * h);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: size.width,
          height: size.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (d) {
              if (d.delta.distance < 10) return;
              if (d.delta.dx.abs() > d.delta.dy.abs()) {
                _move(0, d.delta.dx > 0 ? 1 : -1);
              } else {
                _move(d.delta.dy > 0 ? 1 : -1, 0);
              }
            },
            child: CustomPaint(
              size: size,
              painter: Painter2((cv, sz) {
                for (int r = 0; r < rows.length; r++) {
                  for (int c2 = 0; c2 < rows[r].length; c2++) {
                    final ch = rows[r][c2];
                    final rect = Rect.fromLTWH(c2 * cell, r * cell, cell, cell);
                    if (ch == '#') {
                      dRect(cv, rect, const Color(0xFF475569), 3);
                    } else {
                      dRect(cv, rect, const Color(0xFF111827), 0);
                    }
                    if (ch == '.' || ch == '*' || ch == '+') dCircle(cv, rect.center, cell * 0.15, const Color(0xFFFFD54F));
                    if (ch == r'$' || ch == '*') dEmoji(cv, '📦', rect.center, cell * 0.8);
                    if (ch == '@' || ch == '+') dEmoji(cv, '🧑', rect.center, cell * 0.8);
                  }
                }
              }),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _pad(Icons.arrow_back, '撤销一步'),
          const SizedBox(width: 8),
          Text('第 ${level + 1} 关 · 步数 $moves', style: const TextStyle(color: Colors.white70)),
          const SizedBox(width: 8),
          _pad(Icons.refresh, '重玩本关', () => setState(_load)),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _pad(Icons.keyboard_arrow_left, '', () => _move(0, -1)),
          _pad(Icons.keyboard_arrow_up, '', () => _move(-1, 0)),
          _pad(Icons.keyboard_arrow_down, '', () => _move(1, 0)),
          _pad(Icons.keyboard_arrow_right, '', () => _move(0, 1)),
        ]),
      ]);
    });
  }

  Widget _pad(IconData icon, String tip, [VoidCallback? onTap]) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(width: 50, height: 42, decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.white)),
      );
}

const List<SokobanCfg> kSokobanConfigs = [
  SokobanCfg('sokoban', '推箱子', [
    '####\n# .#\n#  ###\n#*@  #\n#  \$ #\n#  ###\n####',
    '######\n#    #\n# #@ #\n# \$* #\n# .* #\n#    #\n######',
    '  ####\n###  ####\n#     \$ #\n# #  #\$ #\n# . .#@ #\n#########',
  ]),
  SokobanCfg('sokoban_master', '推箱子·大师', [
    '########\n#      #\n# .**\$@#\n#      #\n#####  #\n    ####',
    ' #######\n #     #\n # .\$. #\n## \$@\$ ##\n#  .\$.  #\n#       #\n#########',
    '#####\n#   ##\n# # @#\n# \$##\n## \$ #\n # . #\n #.. #\n ####',
  ]),
];

// ============ 华容道 ============
class KlotskiGame extends ArcadeGame {
  @override
  ArcadeState<KlotskiGame> createState() => _KlotskiState();
}

class _Blk {
  int r, c, w, h;
  final String name;
  _Blk(this.r, this.c, this.w, this.h, this.name);
}

class _KlotskiState extends ArcadeState<KlotskiGame> {
  late List<_Blk> blks;
  int moves = 0;

  @override
  String get id => 'klotski';
  @override
  String get title => '华容道';
  @override
  String get hint => '拖动方块（或滑动屏幕）把 2×2 的「曹操」移到最下方中间的出口';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    blks = [
      _Blk(0, 1, 2, 2, '曹操'),
      _Blk(0, 0, 1, 2, '张飞'),
      _Blk(0, 3, 1, 2, '赵云'),
      _Blk(2, 0, 1, 2, '马超'),
      _Blk(2, 3, 1, 2, '黄忠'),
      _Blk(2, 1, 2, 1, '关羽'),
      _Blk(4, 0, 1, 1, '卒'),
      _Blk(4, 1, 1, 1, '卒'),
      _Blk(4, 2, 1, 1, '卒'),
      _Blk(4, 3, 1, 1, '卒'),
    ];
    moves = 0;
  }

  bool _canMove(_Blk b, int dr, int dc) {
    final nr = b.r + dr, nc = b.c + dc;
    if (nr < 0 || nc < 0 || nr + b.h > 5 || nc + b.w > 4) return false;
    for (final o in blks) {
      if (identical(o, b)) continue;
      final overlap = !(nr + b.h <= o.r || o.r + o.h <= nr || nc + b.w <= o.c || o.c + o.w <= nc);
      if (overlap) return false;
    }
    return true;
  }

  void _tryMove(_Blk b, int dr, int dc) {
    if (over) return;
    if (!_canMove(b, dr, dc)) return;
    setState(() {
      b.r += dr;
      b.c += dc;
      moves++;
      score = moves;
      if (b.name == '曹操' && b.r == 3 && b.c == 1) {
        end('曹操已到出口！', 0);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth / 4.5, (box.maxHeight - 40) / 5.5);
      final size = Size(cell * 4, cell * 5);
      _Blk? pick;
      double accX = 0, accY = 0;
      return SizedBox(
        width: size.width,
        height: size.height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            pick = null;
            for (final b in blks) {
              if (rr >= b.r && rr < b.r + b.h && cc >= b.c && cc < b.c + b.w) pick = b;
            }
            accX = 0;
            accY = 0;
          },
          onPanUpdate: (d) {
            accX += d.delta.dx;
            accY += d.delta.dy;
            if (pick == null) return;
            if (accX.abs() > 10) {
              _tryMove(pick!, 0, accX > 0 ? 1 : -1);
              accX = 0;
            } else if (accY.abs() > 10) {
              _tryMove(pick!, accY > 0 ? 1 : -1, 0);
              accY = 0;
            }
          },
          child: CustomPaint(
            size: size,
            painter: Painter2((cv, sz) {
              dRect(cv, Rect.fromLTWH(0, 0, size.width, size.height), const Color(0xFF0F172A), 10);
              // 出口
              dRect(cv, Rect.fromLTWH(cell * 1 + 4, cell * 5 - 6, cell * 2 - 8, 6), const Color(0xFFFFD54F), 2);
              for (final b in blks) {
                final rect = Rect.fromLTWH(b.c * cell + 3, b.r * cell + 3, b.w * cell - 6, b.h * cell - 6);
                final isCao = b.name == '曹操';
                final hue = isCao ? 0.0 : (b.w > 1 || b.h > 1 ? 210.0 : 45.0);
                dRect(cv, rect, HSLColor.fromAHSL(1, hue, 0.65, isCao ? 0.45 : 0.5).toColor(), 8);
                dText(cv, b.name, rect.center, isCao ? cell * 0.34 : cell * 0.28, Colors.white, align: 1, w: FontWeight.bold);
              }
            }),
          ),
        ),
      );
    });
  }
}

// ============ 汉诺塔 ============
class HanoiGame extends ArcadeGame {
  @override
  ArcadeState<HanoiGame> createState() => _HanoiState();
}

class _HanoiState extends ArcadeState<HanoiGame> {
  static const int n = 5;
  final List<List<int>> pegs = [[n, n - 1, n - 2, n - 3, n - 4], [], []];
  int? sel;
  int moves = 0;

  @override
  String get id => 'hanoi';
  @override
  String get title => '汉诺塔';
  @override
  String get hint => '点击柱子拿起最上面的圆盘，再点另一根柱子放下（大盘不能压小盘），把 5 个圆盘全部移到最右';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    pegs[0] = [n, n - 1, n - 2, n - 3, n - 4];
    pegs[1] = [];
    pegs[2] = [];
    sel = null;
    moves = 0;
  }

  void _tap(int i) {
    if (over) return;
    setState(() {
      if (sel == null) {
        if (pegs[i].isNotEmpty) sel = i;
        return;
      }
      if (sel == i) {
        sel = null;
        return;
      }
      final from = pegs[sel!], to = pegs[i];
      if (to.isEmpty || to.last > from.last) {
        to.add(from.removeLast());
        moves++;
        score = math.max(0, 31 - moves) * 10;
        if (pegs[2].length == n) {
          end('完成！共 $moves 步', 0);
          return;
        }
      }
      sel = null;
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final w = math.min(box.maxWidth, 420.0);
      final h = math.min(box.maxHeight, 420.0);
      return SizedBox(
        width: w,
        height: h,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final i = (d.localPosition.dx / (w / 3)).floor();
            if (i >= 0 && i < 3) _tap(i);
          },
          child: CustomPaint(
            size: Size(w, h),
            painter: Painter2((cv, sz) {
              dRect(cv, const Rect.fromLTWH(0, 0, 0, 0), Colors.transparent);
              final baseY = h - 40;
              for (int i = 0; i < 3; i++) {
                final cx = w / 6 + i * w / 3;
                dRect(cv, Rect.fromLTWH(cx - 5, 50, 10, baseY - 50), const Color(0xFF475569), 4);
                dRect(cv, Rect.fromLTWH(cx - w / 9, baseY, w / 4.5, 12), const Color(0xFF64748B), 6);
                for (int k = 0; k < pegs[i].length; k++) {
                  final sz2 = pegs[i][k];
                  final dw = (w / 3 - 16) * (sz2 / n) + 26;
                  final y = baseY - (k + 1) * 30;
                  final rect = Rect.fromLTWH(cx - dw / 2, y, dw, 26);
                  dRect(cv, rect, HSLColor.fromAHSL(1, (sz2 * 40).toDouble(), 0.7, 0.55).toColor(), 13);
                  dText(cv, '$sz2', rect.center, 14, Colors.white, align: 1, w: FontWeight.bold);
                }
              }
            }),
          ),
        ),
      );
    });
  }
}

// ============ 算 24 点 ============
class Make24Game extends ArcadeGame {
  @override
  ArcadeState<Make24Game> createState() => _Make24State();
}

class _Num {
  String label;
  double v;
  _Num(this.label, this.v);
}

class _Make24State extends ArcadeState<Make24Game> {
  final math.Random rnd = math.Random();
  late List<_Num> nums;
  int? a, b;
  int solved = 0;

  @override
  String get id => 'make24';
  @override
  String get title => '算 24 点';
  @override
  String get hint => '选两个数字，再选运算符（+ - × ÷），把 4 个数算成 24 点';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    solved = 0;
    _deal();
  }

  void _deal() {
    do {
      nums = List.generate(4, (_) => _Num('${1 + rnd.nextInt(13)}', 0)..v = 0);
    } while (false);
    // 生成可解数组
    for (int attempt = 0; attempt < 200; attempt++) {
      final cand = [for (int i = 0; i < 4; i++) 1 + rnd.nextInt(10)];
      if (_solvable(cand.map((e) => e.toDouble()).toList())) {
        nums = [for (final x in cand) _Num('$x', x.toDouble())];
        break;
      }
    }
    a = null;
    b = null;
  }

  bool _solvable(List<double> v) {
    if (v.length == 1) return (v[0] - 24).abs() < 1e-6;
    for (int i = 0; i < v.length; i++) {
      for (int j = 0; j < v.length; j++) {
        if (i == j) continue;
        final rest = [for (int k = 0; k < v.length; k++) if (k != i && k != j) v[k]];
        final x = v[i], y = v[j];
        for (final r in [x + y, x - y, x * y, if (y != 0) x / y]) {
          if (_solvable([...rest, r])) return true;
        }
      }
    }
    return false;
  }

  String _fmt(double v) {
    if ((v - v.roundToDouble()).abs() < 1e-6) return '${v.round()}';
    return v.toStringAsFixed(2);
  }

  void _apply(int op) {
    if (a == null || b == null) return;
    setState(() {
      final x = nums[a!], y = nums[b!];
      double r;
      if (op == 0) {
        r = x.v + y.v;
      } else if (op == 1) {
        r = x.v - y.v;
      } else if (op == 2) {
        r = x.v * y.v;
      } else {
        if (y.v == 0) return;
        r = x.v / y.v;
      }
      final label = op == 0 ? '${x.label}+${y.label}' : (op == 1 ? '${x.label}-${y.label}' : (op == 2 ? '${x.label}×${y.label}' : '${x.label}÷${y.label}'));
      final nn = _Num('($label)', r);
      final idxA = a!, idxB = b!;
      final list = <_Num>[];
      for (int i = 0; i < nums.length; i++) {
        if (i == idxA || i == idxB) continue;
        list.add(nums[i]);
      }
      list.add(nn);
      nums = list;
      a = null;
      b = null;
      if (nums.length == 1) {
        if ((nums.first.v - 24).abs() < 1e-6) {
          score += 20;
          solved++;
          _deal();
        } else {
          score = math.max(0, score - 5);
          _deal();
        }
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (int i = 0; i < nums.length; i++)
          GestureDetector(
            onTap: () => setState(() {
              if (a == i) {
                a = null;
              } else if (b == i) {
                b = null;
              } else if (a == null) {
                a = i;
              } else if (b == null) {
                b = i;
              } else {
                a = b;
                b = i;
              }
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: a == i || b == i ? const Color(0xFF2563EB) : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(nums[i].label, style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
      ]),
      const SizedBox(height: 26),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int op = 0; op < 4; op++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: GestureDetector(
              onTap: () => _apply(op),
              child: Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFF334155), borderRadius: BorderRadius.circular(14)),
                child: Text(['+', '−', '×', '÷'][op], style: const TextStyle(fontSize: 26, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 20),
      Text('已解出 $solved 题', style: const TextStyle(color: Colors.white60)),
    ]);
  }
}

// ============ 猜数字 ============
class GuessNumberGame extends ArcadeGame {
  @override
  ArcadeState<GuessNumberGame> createState() => _GuessState();
}

class _GuessState extends ArcadeState<GuessNumberGame> {
  final math.Random rnd = math.Random();
  int target = 0, guess = 50, tries = 0;
  String feedback = '在 1~100 中猜一个数字';

  @override
  String get id => 'guess_number';
  @override
  String get title => '猜数字';
  @override
  String get hint => '用 +/− 调整数字，点「猜」提交；猜对即通关，次数越少得分越高';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    target = 1 + rnd.nextInt(100);
    guess = 50;
    tries = 0;
    feedback = '在 1~100 中猜一个数字';
  }

  void _submit() {
    if (over) return;
    setState(() {
      tries++;
      if (guess == target) {
        score = math.max(10, 200 - tries * 20);
        end('猜中了！数字就是 $target');
      } else if (guess < target) {
        feedback = '$guess 太小了 ⬆';
      } else {
        feedback = '$guess 太大了 ⬇';
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(feedback, style: const TextStyle(color: Colors.white70, fontSize: 18)),
      const SizedBox(height: 20),
      Text('$guess', style: const TextStyle(color: Colors.white, fontSize: 72, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _btn('-10', () => setState(() => guess = math.max(1, guess - 10))),
        _btn('-1', () => setState(() => guess = math.max(1, guess - 1))),
        _btn('+1', () => setState(() => guess = math.min(100, guess + 1))),
        _btn('+10', () => setState(() => guess = math.min(100, guess + 10))),
      ]),
      const SizedBox(height: 20),
      FilledButton(onPressed: _submit, child: const Text('猜！')),
      const SizedBox(height: 10),
      Text('已猜 $tries 次', style: const TextStyle(color: Colors.white38)),
    ]);
  }

  Widget _btn(String t, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(width: 60, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)), child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 16))),
        ),
      );
}

// ============ 记忆序列（Simon） ============
class SimonGame extends ArcadeGame {
  @override
  ArcadeState<SimonGame> createState() => _SimonState();
}

class _SimonState extends ArcadeState<SimonGame> {
  static const List<Color> cols = [Color(0xFFEF4444), Color(0xFF22C55E), Color(0xFF3B82F6), Color(0xFFFACC15)];
  final math.Random rnd = math.Random();
  final List<int> seq = [];
  int playing = 0; // 显示索引
  int inputIdx = 0;
  int lit = -1;
  double wait = 0.6;
  bool showing = false;

  @override
  String get id => 'simon';
  @override
  String get title => '记忆序列';
  @override
  String get hint => '记住亮起的顺序，然后按相同顺序点回去，序列会越来越长';
  @override
  Duration get tick => const Duration(milliseconds: 60);

  @override
  void reset() {
    seq.clear();
    seq.add(rnd.nextInt(4));
    playing = 0;
    inputIdx = 0;
    showing = true;
    lit = -1;
    wait = 0.6;
  }

  @override
  void step() {
    if (showing) {
      wait -= 0.06;
      if (wait <= 0) {
        if (lit >= 0) {
          lit = -1;
          wait = 0.18;
        } else if (playing < seq.length) {
          lit = seq[playing++];
          wait = 0.42;
        } else {
          showing = false;
          inputIdx = 0;
          lit = -1;
        }
      }
    }
    setState(() {});
  }

  void _tap(int i) {
    if (over || showing) return;
    setState(() {
      lit = i;
      if (seq[inputIdx] == i) {
        inputIdx++;
        if (inputIdx == seq.length) {
          score += seq.length * 10;
          seq.add(rnd.nextInt(4));
          showing = true;
          playing = 0;
          wait = 0.6;
          lit = -1;
        }
      } else {
        end('序列记错啦，正确序列长度 ${seq.length - 1}');
      }
    });
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => lit = -1);
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth, box.maxHeight - 40) * 0.46;
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(showing ? '注意看…' : '轮到你了！', style: const TextStyle(color: Colors.white70, fontSize: 18)),
        const SizedBox(height: 16),
        SizedBox(
          width: s * 2,
          height: s * 2,
          child: GridView.count(
            crossAxisCount: 2,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (int i = 0; i < 4; i++)
                GestureDetector(
                  onTap: () => _tap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    decoration: BoxDecoration(
                      color: lit == i ? Colors.white : cols[i].withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]);
    });
  }
}

// ============ 迷宫逃生 ============
class MazeGame extends ArcadeGame {
  @override
  ArcadeState<MazeGame> createState() => _MazeState();
}

class _MazeState extends ArcadeState<MazeGame> {
  final math.Random rnd = math.Random();
  int n = 9;
  late List<List<int>> m; // 1 墙 0 路
  int pr = 1, pc = 1;
  int level = 1;

  @override
  String get id => 'maze';
  @override
  String get title => '迷宫逃生';
  @override
  String get hint => '滑动屏幕移动，从左上角走到右下角⛳；每过一关迷宫会更大';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    n = 9;
    level = 1;
    _gen();
  }

  void _gen() {
    m = List.generate(n, (_) => List.filled(n, 1));
    final st = [[1, 1]];
    m[1][1] = 0;
    while (st.isNotEmpty) {
      final p = st.last;
      final r = p[0], c = p[1];
      final dirs = [
        [0, 2],
        [2, 0],
        [0, -2],
        [-2, 0],
      ]..shuffle(rnd);
      bool moved = false;
      for (final d in dirs) {
        final nr = r + d[0], nc = c + d[1];
        if (nr <= 0 || nc <= 0 || nr >= n - 1 || nc >= n - 1) continue;
        if (m[nr][nc] == 1) {
          m[nr][nc] = 0;
          m[r + d[0] ~/ 2][c + d[1] ~/ 2] = 0;
          st.add([nr, nc]);
          moved = true;
          break;
        }
      }
      if (!moved) st.removeLast();
    }
    pr = 1;
    pc = 1;
  }

  void _move(int dr, int dc) {
    if (over) return;
    final nr = pr + dr, nc = pc + dc;
    if (nr < 0 || nc < 0 || nr >= n || nc >= n || m[nr][nc] == 1) return;
    setState(() {
      pr = nr;
      pc = nc;
      score += 1;
      if (pr == n - 2 && pc == n - 2) {
        if (level >= 4) {
          win(200);
          return;
        }
        level++;
        n += 4;
        _gen();
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 40) / n;
      final size = cell * n;
      return SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (d) {
            if (d.delta.distance < 10) return;
            if (d.delta.dx.abs() > d.delta.dy.abs()) {
              _move(0, d.delta.dx > 0 ? 1 : -1);
            } else {
              _move(d.delta.dy > 0 ? 1 : -1, 0);
            }
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF0B1020));
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  if (m[r][c2] == 1) {
                    dRect(cv, Rect.fromLTWH(c2 * cell + 1, r * cell + 1, cell - 2, cell - 2), const Color(0xFF1E3A8A), 2);
                  }
                }
              }
              dEmoji(cv, '⛳', Offset((n - 1.5) * cell, (n - 1.5) * cell), cell * 0.8);
              dEmoji(cv, '🧑', Offset((pc + 0.5) * cell, (pr + 0.5) * cell), cell * 0.8);
            }),
          ),
        ),
      );
    });
  }
}

// ============ 接水管 ============
class PipeGame extends ArcadeGame {
  @override
  ArcadeState<PipeGame> createState() => _PipeState();
}

class _PipeState extends ArcadeState<PipeGame> {
  static const int n = 6;
  final math.Random rnd = math.Random();
  late List<List<int>> type; // 0 直管 1 弯管
  late List<List<int>> rot;
  late List<List<bool>> wet;
  int level = 1;

  @override
  String get id => 'pipe';
  @override
  String get title => '接水管';
  @override
  String get hint => '点击旋转水管，让左上角的水流连通所有水管';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 1;
    _gen(true);
  }

  void _gen(bool scrambled) {
    // 先构造一条必定全连通、经过每一格的蛇形通路（每行横向走完，在两端各用一个弯管拐弯向下），
    // 再把每个格子的旋转换个方向（至少拧 1 次），保证初始有解、且不是已解状态。
    type = List.generate(n, (_) => List.filled(n, 0));
    rot = List.generate(n, (_) => List.filled(n, 0));
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        int isCorner = 0;
        int solvedRot = 1; // 直管 rot=1 为横向
        if (c == 0 && (r == 0 || r.isEven)) {
          isCorner = 1;
          solvedRot = 0; // 弯管 上+右
        } else if (c == 0 && r.isOdd && r < n - 1) {
          isCorner = 1;
          solvedRot = 1; // 弯管 右+下
        } else if (c == n - 1) {
          isCorner = 1;
          solvedRot = r.isEven ? 2 : 3; // 偶数列尾 左+下（上一行），奇数行尾 上+左（下一行）
        }
        type[r][c] = isCorner;
        rot[r][c] = scrambled ? (solvedRot + 1 + rnd.nextInt(3)) % 4 : solvedRot;
      }
    }
    _flow();
  }

  // 每个方向的位：1=N 2=E 4=S 8=W
  int _open(int t, int r) {
    if (t == 0) return r.isEven ? (1 | 4) : (2 | 8);
    switch (r % 4) {
      case 0:
        return 1 | 2;
      case 1:
        return 2 | 4;
      case 2:
        return 4 | 8;
      default:
        return 8 | 1;
    }
  }

  void _flow() {
    wet = List.generate(n, (_) => List.filled(n, false));
    // 从 (0,0) 上方进水
    final q = <List<int>>[];
    if (_open(type[0][0], rot[0][0]) & 1 != 0) {
      wet[0][0] = true;
      q.add([0, 0]);
    }
    const dr = [-1, 0, 1, 0], dc = [0, 1, 0, -1];
    const bit = [1, 2, 4, 8], opp = [4, 8, 1, 2];
    while (q.isNotEmpty) {
      final p = q.removeLast();
      final r = p[0], c = p[1];
      final o = _open(type[r][c], rot[r][c]);
      for (int d = 0; d < 4; d++) {
        if (o & bit[d] == 0) continue;
        final nr = r + dr[d], nc = c + dc[d];
        if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue;
        if (wet[nr][nc]) continue;
        if (_open(type[nr][nc], rot[nr][nc]) & opp[d] == 0) continue;
        wet[nr][nc] = true;
        q.add([nr, nc]);
      }
    }
  }

  void _tap(int r, int c) {
    if (over) return;
    setState(() {
      rot[r][c] = (rot[r][c] + 1) % 4;
      _flow();
      bool all = true;
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          if (!wet[i][j]) all = false;
        }
      }
      if (all) {
        score += 50;
        if (level >= 3) {
          win(200);
          return;
        }
        level++;
        _gen(true);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 30) / n;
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
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF0B1020));
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  final rect = Rect.fromLTWH(c2 * cell + 2, r * cell + 2, cell - 4, cell - 4);
                  dRect(cv, rect, const Color(0xFF1E293B), 6);
                  final cx = rect.center.dx, cy = rect.center.dy;
                  final o = _open(type[r][c2], rot[r][c2]);
                  final col = wet[r][c2] ? const Color(0xFF38BDF8) : const Color(0xFF64748B);
                  final p = pStroke(col, cell * 0.16);
                  cv.drawLine(Offset(cx, cy), Offset(cx, cy - cell * 0.4), p);
                  cv.drawLine(Offset(cx, cy), Offset(cx, cy + cell * 0.4), p);
                  cv.drawLine(Offset(cx, cy), Offset(cx + cell * 0.4, cy), p);
                  cv.drawLine(Offset(cx, cy), Offset(cx - cell * 0.4, cy), p);
                  // 遮盖未开的方向
                  final bg = pFill(const Color(0xFF1E293B));
                  if (o & 1 == 0) cv.drawRect(Rect.fromLTWH(cx - cell * 0.2, cy - cell * 0.5, cell * 0.4, cell * 0.4), bg);
                  if (o & 2 == 0) cv.drawRect(Rect.fromLTWH(cx, cy - cell * 0.2, cell * 0.5, cell * 0.4), bg);
                  if (o & 4 == 0) cv.drawRect(Rect.fromLTWH(cx - cell * 0.2, cy + cell * 0.1, cell * 0.4, cell * 0.4), bg);
                  if (o & 8 == 0) cv.drawRect(Rect.fromLTWH(cx - cell * 0.5, cy - cell * 0.2, cell * 0.5, cell * 0.4), bg);
                  if (r == 0 && c2 == 0) dCircle(cv, Offset(cx, cy), cell * 0.16, const Color(0xFF38BDF8));
                }
              }
            }),
          ),
        ),
      );
    });
  }
}
