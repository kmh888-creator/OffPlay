import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 西洋跳棋（人机） ============
class CheckersGame extends ArcadeGame {
  @override
  ArcadeState<CheckersGame> createState() => _CheckersState();
}

class _CheckersState extends ArcadeState<CheckersGame> {
  static const int n = 8;
  final math.Random rnd = math.Random();
  late List<List<int>> g; // 0 空 1 玩家 2 电脑 3 玩家王 4 电脑王
  int? sr, sc;
  bool busy = false;

  @override
  String get id => 'checkers';
  @override
  String get title => '跳棋';
  @override
  String get hint => '你执黑棋向右上斜走，可跳过相邻白棋吃子；吃光对手或让其无路可走即胜';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    g = List.generate(n, (_) => List.filled(n, 0));
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if ((r + c) % 2 == 0) {
          if (r < 3) g[r][c] = 2;
          if (r > 4) g[r][c] = 1;
        }
      }
    }
    sr = null;
    sc = null;
    busy = false;
  }

  bool _mine(int v) => v == 1 || v == 3;
  bool _foe(int v) => v == 2 || v == 4;

  List<List<int>> _movesFor(int r, int c) {
    final res = <List<int>>[];
    final v = g[r][c];
    if (v == 0) return res;
    final dirs = _mine(v)
        ? (v == 3 ? const [[-1, -1], [-1, 1], [1, -1], [1, 1]] : const [[-1, -1], [-1, 1]])
        : (v == 4 ? const [[-1, -1], [-1, 1], [1, -1], [1, 1]] : const [[1, -1], [1, 1]]);
    for (final d in dirs) {
      final nr = r + d[0], nc = c + d[1];
      if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue;
      if (g[nr][nc] == 0) {
        res.add([nr, nc]);
      } else if ((_mine(v) ? _foe(g[nr][nc]) : _mine(g[nr][nc]))) {
        final jr = r + d[0] * 2, jc = c + d[1] * 2;
        if (jr >= 0 && jc >= 0 && jr < n && jc < n && g[jr][jc] == 0) {
          res.add([jr, jc, nr, nc]);
        }
      }
    }
    return res;
  }

  void _apply(int r, int c, List<int> m) {
    int v = g[r][c];
    g[r][c] = 0;
    if (m.length == 4) {
      g[m[2]][m[3]] = 0;
      score += 5;
    }
    if (_mine(v) && m[0] == 0) v = 3;
    if (_foe(v) && m[0] == n - 1) v = 4;
    g[m[0]][m[1]] = v;
  }

  bool _hasAny(bool mine) {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (_mine(g[r][c]) == mine && g[r][c] != 0 && _movesFor(r, c).isNotEmpty) return true;
      }
    }
    return false;
  }

  void _ai() {
    final opts = <List<int>>[]; // [r, c, ...move]
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (!_foe(g[r][c])) continue;
        for (final m in _movesFor(r, c)) {
          opts.add([r, c, ...m]);
        }
      }
    }
    busy = false;
    if (opts.isEmpty) {
      end('电脑无路可走，你赢了！', 200);
      return;
    }
    // 优先吃子
    final caps = opts.where((o) => o.length == 6).toList();
    final pick = caps.isNotEmpty ? caps[rnd.nextInt(caps.length)] : opts[rnd.nextInt(opts.length)];
    _apply(pick[0], pick[1], pick.sublist(2));
    if (!_hasAny(true)) end();
  }

  void _tap(int r, int c) {
    if (over || busy) return;
    setState(() {
      if (sr != null) {
        final moves = _movesFor(sr!, sc!);
        for (final m in moves) {
          if (m[0] == r && m[1] == c) {
            _apply(sr!, sc!, m);
            sr = null;
            sc = null;
            if (!_hasAny(false)) {
              win(200);
              return;
            }
            busy = true;
            Future.delayed(const Duration(milliseconds: 240), () {
              if (mounted && !over) setState(_ai);
            });
            return;
          }
        }
      }
      if (_mine(g[r][c])) {
        sr = r;
        sc = c;
      } else {
        sr = null;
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
            _tap(rr, cc);
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  dRect(cv, Rect.fromLTWH(c2 * cell, r * cell, cell, cell), (r + c2) % 2 == 0 ? const Color(0xFFF1E3C8) : const Color(0xFF7C4A21));
                  final v = g[r][c2];
                  final o = Offset((c2 + 0.5) * cell, (r + 0.5) * cell);
                  if (v != 0) {
                    final isMine = _mine(v);
                    dCircle(cv, o, cell * 0.36, isMine ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC));
                    cv.drawCircle(o, cell * 0.36, pStroke(const Color(0x33FFFFFF), 1.5));
                    if (v == 3 || v == 4) dText(cv, '♛', o, cell * 0.42, isMine ? const Color(0xFFFFD54F) : const Color(0xFFB45309), align: 1);
                  }
                  if (sr == r && sc == c2) cv.drawCircle(o, cell * 0.42, pStroke(const Color(0xFFFFD54F), 3));
                }
              }
            }),
          ),
        ),
      );
    });
  }
}

// ============ 数织（Nonogram） ============
class NonogramGame extends ArcadeGame {
  @override
  ArcadeState<NonogramGame> createState() => _NonogramState();
}

class _NonogramState extends ArcadeState<NonogramGame> {
  static const int n = 5;
  static const List<List<int>> puzzle = [
    [0, 1, 1, 1, 0],
    [1, 0, 1, 0, 1],
    [1, 1, 1, 1, 1],
    [1, 0, 1, 0, 1],
    [1, 0, 0, 0, 1],
  ];
  late List<List<int>> marks; // 0 空 1 填 2 划叉

  @override
  String get id => 'nonogram';
  @override
  String get title => '数织';
  @override
  String get hint => '根据行列数字提示填满格子（点按填色，长按打叉），完成图案即过关';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    marks = List.generate(n, (_) => List.filled(n, 0));
  }

  List<int> _clue(List<int> line) {
    final res = <int>[];
    int run = 0;
    for (final v in line) {
      if (v == 1) {
        run++;
      } else if (run > 0) {
        res.add(run);
        run = 0;
      }
    }
    if (run > 0) res.add(run);
    return res.isEmpty ? [0] : res;
  }

  void _tap(int r, int c, bool long) {
    if (over) return;
    setState(() {
      marks[r][c] = long ? (marks[r][c] == 2 ? 0 : 2) : (marks[r][c] == 1 ? 0 : 1);
      bool ok = true;
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          final filled = marks[i][j] == 1 ? 1 : 0;
          if (filled != puzzle[i][j]) ok = false;
        }
      }
      if (ok) win(100);
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final clueW = 54.0;
      final cell = math.min((box.maxWidth - clueW) / n, (box.maxHeight - clueW) / n);
      final grid = cell * n;
      return SizedBox(
        width: grid + clueW,
        height: grid + clueW,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final p = d.localPosition;
            if (p.dx < clueW || p.dy < clueW) return;
            final cc = ((p.dx - clueW) / cell).floor(), rr = ((p.dy - clueW) / cell).floor();
            if (cc < 0 || cc >= n || rr < 0 || rr >= n) return;
            _tap(rr, cc, false);
          },
          onLongPressStart: (d) {
            final p = d.localPosition;
            if (p.dx < clueW || p.dy < clueW) return;
            final cc = ((p.dx - clueW) / cell).floor(), rr = ((p.dy - clueW) / cell).floor();
            if (cc < 0 || cc >= n || rr < 0 || rr >= n) return;
            _tap(rr, cc, true);
          },
          child: CustomPaint(
            size: Size(grid + clueW, grid + clueW),
            painter: Painter2((cv, sz) {
              dRect(cv, Rect.fromLTWH(0, 0, grid + clueW, grid + clueW), const Color(0xFF0F172A), 8);
              // 行提示
              for (int r = 0; r < n; r++) {
                final clue = _clue([for (int j = 0; j < n; j++) puzzle[r][j]]);
                dText(cv, clue.join(' '), Offset(clueW - 8, clueW + (r + 0.5) * cell), cell * 0.32, Colors.white70, align: 2, w: FontWeight.bold);
              }
              // 列提示
              for (int c2 = 0; c2 < n; c2++) {
                final clue = _clue([for (int i = 0; i < n; i++) puzzle[i][c2]]);
                dText(cv, clue.join('\n'), Offset(clueW + (c2 + 0.5) * cell, clueW / 2), cell * 0.26, Colors.white70, align: 1, w: FontWeight.bold);
              }
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  final rect = Rect.fromLTWH(clueW + c2 * cell + 1, clueW + r * cell + 1, cell - 2, cell - 2);
                  dRect(cv, rect, marks[r][c2] == 1 ? const Color(0xFF38BDF8) : const Color(0xFF1E293B), 4);
                  if (marks[r][c2] == 2) {
                    cv.drawLine(rect.topLeft + const Offset(8, 8), rect.bottomRight - const Offset(8, 8), pStroke(const Color(0xFF94A3B8), 2));
                    cv.drawLine(rect.topRight + const Offset(-8, 8), rect.bottomLeft - const Offset(-8, 8), pStroke(const Color(0xFF94A3B8), 2));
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

// ============ 取石子游戏（Nim 人机） ============
class NimGame extends ArcadeGame {
  @override
  ArcadeState<NimGame> createState() => _NimState();
}

class _NimState extends ArcadeState<NimGame> {
  final math.Random rnd = math.Random();
  int stones = 21;
  int take = 1;
  bool myTurn = true;
  String msg = '你先手：每次可取 1~3 颗，取走最后一颗的人获胜';

  @override
  String get id => 'nim';
  @override
  String get title => '取石子游戏';
  @override
  String get hint => '共 21 颗石子，双方轮流取 1~3 颗，取走最后一颗的人赢；试着找出必胜策略';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    stones = 21;
    take = 1;
    myTurn = true;
    msg = '你先手：每次可取 1~3 颗，取走最后一颗的人获胜';
  }

  void _confirm() {
    if (over || !myTurn) return;
    final k = math.min(take, stones);
    setState(() {
      stones -= k;
      if (stones == 0) {
        score = 100;
        win(0);
        return;
      }
      myTurn = false;
      msg = '你取了 $k 颗，电脑思考中…';
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted || over) return;
      setState(() {
        int ai;
        final rem = stones % 4;
        if (rem == 0) {
          ai = 1 + rnd.nextInt(math.min(3, stones));
        } else {
          ai = math.min(rem, math.min(3, stones));
        }
        stones -= ai;
        msg = '电脑取了 $ai 颗';
        if (stones == 0) {
          end('电脑取走了最后一颗，再试一次！');
          return;
        }
        myTurn = true;
        take = 1;
      });
    });
  }

  @override
  Widget play(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(msg, style: const TextStyle(color: Colors.white70, fontSize: 14), textAlign: TextAlign.center),
      const SizedBox(height: 20),
      Wrap(spacing: 6, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (int i = 0; i < stones; i++)
          Container(width: 26, height: 26, decoration: const BoxDecoration(color: Color(0xFF94A3B8), shape: BoxShape.circle)),
      ]),
      const SizedBox(height: 20),
      Text('剩余 $stones 颗', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int k = 1; k <= 3; k++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: InkWell(
              onTap: () => setState(() => take = k),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 62,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: take == k ? const Color(0xFF2563EB) : const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
                child: Text('取$k', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 18),
      FilledButton(onPressed: myTurn ? _confirm : null, child: const Text('确认取走')),
    ]);
  }
}
