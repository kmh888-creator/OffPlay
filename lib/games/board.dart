import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 井字棋（人机） ============
class TicTacToeGame extends ArcadeGame {
  final String id, name;
  final bool hard; // true = 无法战胜
  final double randomRate;
  const TicTacToeGame(this.id, this.name, {this.hard = false, this.randomRate = 0, super.key});
  @override
  ArcadeState<TicTacToeGame> createState() => _TTTState();
}

class _TTTState extends ArcadeState<TicTacToeGame> {
  final math.Random rnd = math.Random();
  late List<int> b;
  bool playerTurn = true;
  bool busy = false;

  @override
  String get id => widget.id;
  @override
  String get title => widget.name;
  @override
  String get hint => '你执 ✕ 先手，电脑执 ◯；三子连成一线即获胜';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    b = List.filled(9, 0);
    playerTurn = true;
    busy = false;
  }

  int _winner(List<int> s) {
    const lines = [
      [0, 1, 2], [3, 4, 5], [6, 7, 8],
      [0, 3, 6], [1, 4, 7], [2, 5, 8],
      [0, 4, 8], [2, 4, 6],
    ];
    for (final l in lines) {
      if (s[l[0]] != 0 && s[l[0]] == s[l[1]] && s[l[1]] == s[l[2]]) return s[l[0]];
    }
    return 0;
  }

  int _minimax(List<int> s, int player, int depth) {
    final w = _winner(s);
    if (w == 2) return 10 - depth;
    if (w == 1) return depth - 10;
    if (s.every((v) => v != 0)) return 0;
    int best = player == 2 ? -100 : 100;
    for (int i = 0; i < 9; i++) {
      if (s[i] != 0) continue;
      s[i] = player;
      final v = _minimax(s, player == 2 ? 1 : 2, depth + 1);
      s[i] = 0;
      if (player == 2) {
        if (v > best) best = v;
      } else {
        if (v < best) best = v;
      }
    }
    return best;
  }

  void _aiMove() {
    final empty = [for (int i = 0; i < 9; i++) if (b[i] == 0) i];
    if (empty.isEmpty) return;
    int pick;
    if (!widget.hard && rnd.nextDouble() < widget.randomRate) {
      pick = empty[rnd.nextInt(empty.length)];
    } else {
      int best = -100;
      pick = empty.first;
      for (final i in empty) {
        b[i] = 2;
        final v = _minimax(List.of(b), 1, 0);
        b[i] = 0;
        if (v > best) {
          best = v;
          pick = i;
        }
      }
    }
    b[pick] = 2;
    busy = false;
    playerTurn = true;
    _check();
  }

  void _check() {
    final w = _winner(b);
    if (w == 1) {
      score = 100;
      win(0);
    } else if (w == 2) {
      end('电脑获胜，再来一局！');
    } else if (b.every((v) => v != 0)) {
      end('平局！');
    }
  }

  void _tap(int i) {
    if (over || busy || !playerTurn || b[i] != 0) return;
    setState(() {
      b[i] = 1;
      _check();
      if (over) return;
      busy = true;
      playerTurn = false;
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted && !over) setState(_aiMove);
      });
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight) / 3.3;
      final size = cell * 3;
      return SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= 3 || rr < 0 || rr >= 3) return;
            _tap(rr * 3 + cc);
          },
          child: CustomPaint(
            size: Size(size, size),
            painter: Painter2((cv, sz) {
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF1B2436), 16);
              for (int i = 1; i < 3; i++) {
                cv.drawLine(Offset(i * cell, 10), Offset(i * cell, size - 10), pStroke(const Color(0x3360A5FA), 3));
                cv.drawLine(Offset(10, i * cell), Offset(size - 10, i * cell), pStroke(const Color(0x3360A5FA), 3));
              }
              for (int i = 0; i < 9; i++) {
                if (b[i] == 0) continue;
                final center = Offset((i % 3 + 0.5) * cell, (i ~/ 3 + 0.5) * cell);
                dText(cv, b[i] == 1 ? '✕' : '◯', center, cell * 0.6, b[i] == 1 ? const Color(0xFF38BDF8) : const Color(0xFFF87171), align: 1, w: FontWeight.bold);
              }
            }),
          ),
        ),
      );
    });
  }
}

// ============ 五子棋（人机） ============
class GomokuGame extends ArcadeGame {
  final String id, name;
  final int size;
  final bool pro;
  const GomokuGame(this.id, this.name, {this.size = 15, this.pro = false, super.key});
  @override
  ArcadeState<GomokuGame> createState() => _GomokuState();
}

class _GomokuState extends ArcadeState<GomokuGame> {
  final math.Random rnd = math.Random();
  late List<List<int>> g;
  int lastR = -1, lastC = -1;
  bool busy = false;

  int get n => widget.size;

  @override
  String get id => widget.id;
  @override
  String get title => widget.name;
  @override
  String get hint => '你执黑先手，五子连珠获胜；电脑会自动防守与进攻';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    g = List.generate(n, (_) => List.filled(n, 0));
    lastR = -1;
    lastC = -1;
    busy = false;
  }

  int _dirScore(int r, int c, int dr, int dc, int p) {
    int count = 1;
    int open = 0;
    int rr = r + dr, cc = c + dc;
    while (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == p) {
      count++;
      rr += dr;
      cc += dc;
    }
    if (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == 0) open++;
    rr = r - dr;
    cc = c - dc;
    while (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == p) {
      count++;
      rr -= dr;
      cc -= dc;
    }
    if (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == 0) open++;
    if (count >= 5) return 1000000;
    if (count == 4) return open == 2 ? 50000 : (open == 1 ? 8000 : 0);
    if (count == 3) return open == 2 ? 5000 : (open == 1 ? 500 : 0);
    if (count == 2) return open == 2 ? 300 : (open == 1 ? 60 : 0);
    if (count == 1) return open == 2 ? 20 : 4;
    return 0;
  }

  int _evalPoint(int r, int c, int p) {
    int s = 0;
    for (final d in const [[0, 1], [1, 0], [1, 1], [1, -1]]) {
      s += _dirScore(r, c, d[0], d[1], p);
    }
    return s;
  }

  bool _hasNeighbor(int r, int c) {
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        final rr = r + dr, cc = c + dc;
        if (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] != 0) return true;
      }
    }
    return false;
  }

  bool _win(int r, int c, int p) {
    for (final d in const [[0, 1], [1, 0], [1, 1], [1, -1]]) {
      int count = 1;
      for (final s in const [1, -1]) {
        int rr = r + d[0] * s, cc = c + d[1] * s;
        while (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == p) {
          count++;
          rr += d[0] * s;
          cc += d[1] * s;
        }
      }
      if (count >= 5) return true;
    }
    return false;
  }

  void _ai() {
    // 1) 自己能赢
    int br = -1, bc = -1;
    double best = -1;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (g[r][c] != 0 || !_hasNeighbor(r, c)) continue;
        final att = _evalPoint(r, c, 2);
        final def = _evalPoint(r, c, 1);
        double s = att * 1.05 + def * 1.0;
        if (widget.pro) {
          s += att >= 1000000 ? 1e9 : 0;
          s += def >= 1000000 ? 9e8 : 0;
          // 简易二层：假设对手最优应对
          if (att < 1000000 && def < 1000000) {
            g[r][c] = 2;
            int opp = 0;
            for (int r2 = 0; r2 < n; r2++) {
              for (int c2 = 0; c2 < n; c2++) {
                if (g[r2][c2] != 0 || !_hasNeighbor(r2, c2)) continue;
                final o = _evalPoint(r2, c2, 1);
                if (o > opp) opp = o;
              }
            }
            g[r][c] = 0;
            s -= opp * 0.55;
          }
        }
        s += rnd.nextDouble() * 1.5;
        if (s > best) {
          best = s;
          br = r;
          bc = c;
        }
      }
    }
    if (br < 0) {
      br = n ~/ 2;
      bc = n ~/ 2;
    }
    g[br][bc] = 2;
    lastR = br;
    lastC = bc;
    busy = false;
    if (_win(br, bc, 2)) {
      end('电脑五子连珠，再来一局！');
      return;
    }
    if (_full()) end('平局！');
  }

  bool _full() {
    for (final row in g) {
      for (final v in row) {
        if (v == 0) return false;
      }
    }
    return true;
  }

  void _tap(int r, int c) {
    if (over || busy || g[r][c] != 0) return;
    setState(() {
      g[r][c] = 1;
      lastR = r;
      lastC = c;
      if (_win(r, c, 1)) {
        score = 100;
        win(0);
        return;
      }
      if (_full()) {
        end('平局！');
        return;
      }
      busy = true;
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted && !over) setState(_ai);
      });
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
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFFD9B382), 8);
              final gp = pStroke(const Color(0x88704A23), 1);
              for (int i = 0; i < n; i++) {
                cv.drawLine(Offset(cell * 0.5 + i * cell, cell * 0.5), Offset(cell * 0.5 + i * cell, cell * (n - 0.5)), gp);
                cv.drawLine(Offset(cell * 0.5, cell * 0.5 + i * cell), Offset(cell * (n - 0.5), cell * 0.5 + i * cell), gp);
              }
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  final v = g[r][c2];
                  if (v == 0) continue;
                  final o = Offset((c2 + 0.5) * cell, (r + 0.5) * cell);
                  dCircle(cv, o, cell * 0.42, const Color(0x33000000));
                  if (v == 1) {
                    dCircle(cv, o, cell * 0.4, const Color(0xFF111827));
                    cv.drawCircle(o, cell * 0.4, pStroke(const Color(0xFF374151), 1));
                  } else {
                    dCircle(cv, o, cell * 0.4, const Color(0xFFF8FAFC));
                    cv.drawCircle(o, cell * 0.4, pStroke(const Color(0xFF94A3B8), 1));
                  }
                  if (r == lastR && c2 == lastC) {
                    cv.drawCircle(o, cell * 0.14, pFill(const Color(0xFFFF3B30)));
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

// ============ 黑白棋（奥赛罗） ============
class OthelloGame extends ArcadeGame {
  @override
  ArcadeState<OthelloGame> createState() => _OthelloState();
}

class _OthelloState extends ArcadeState<OthelloGame> {
  static const int n = 8;
  final math.Random rnd = math.Random();
  late List<List<int>> g; // 1 黑(玩家) 2 白(电脑)
  bool busy = false;

  @override
  String get id => 'othello';
  @override
  String get title => '黑白棋';
  @override
  String get hint => '你执黑，在能夹住白子的位置落子；填满棋盘后子多者胜';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    g = List.generate(n, (_) => List.filled(n, 0));
    g[3][3] = 2;
    g[4][4] = 2;
    g[3][4] = 1;
    g[4][3] = 1;
    busy = false;
  }

  List<List<int>> _flips(int r, int c, int p) {
    final res = <List<int>>[];
    if (g[r][c] != 0) return res;
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final line = <List<int>>[];
        int rr = r + dr, cc = c + dc;
        while (rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == 3 - p) {
          line.add([rr, cc]);
          rr += dr;
          cc += dc;
        }
        if (line.isNotEmpty && rr >= 0 && rr < n && cc >= 0 && cc < n && g[rr][cc] == p) {
          res.addAll(line);
        }
      }
    }
    return res;
  }

  List<List<int>> _validMoves(int p) {
    final moves = <List<int>>[];
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (g[r][c] == 0 && _flips(r, c, p).isNotEmpty) moves.add([r, c]);
      }
    }
    return moves;
  }

  int _count(int p) {
    int x = 0;
    for (final row in g) {
      for (final v in row) {
        if (v == p) x++;
      }
    }
    return x;
  }

  void _place(int r, int c, int p) {
    final flips = _flips(r, c, p);
    g[r][c] = p;
    for (final f in flips) {
      g[f[0]][f[1]] = p;
    }
  }

  void _finish() {
    final b = _count(1), w = _count(2);
    score = b * 10;
    if (b > w) {
      win((b - w) * 10);
    } else if (b == w) {
      end('平局！');
    } else {
      end('白棋 $w : $b 黑棋，电脑获胜');
    }
  }

  void _afterMove() {
    if (_validMoves(1).isEmpty && _validMoves(2).isEmpty) {
      _finish();
      return;
    }
    if (_validMoves(1).isEmpty) {
      // 玩家无子可下，电脑连下
      _aiTurn();
    }
  }

  void _aiTurn() {
    final moves = _validMoves(2);
    if (moves.isEmpty) {
      if (_validMoves(1).isEmpty) {
        _finish();
        return;
      }
      return;
    }
    // 贪心 + 角落权重
    double best = -1;
    List<int>? pick;
    for (final m in moves) {
      final f = _flips(m[0], m[1], 2);
      double s = f.length.toDouble();
      final corner = (m[0] == 0 || m[0] == n - 1) && (m[1] == 0 || m[1] == n - 1);
      if (corner) s += 8;
      if (m[0] == 0 || m[0] == n - 1 || m[1] == 0 || m[1] == n - 1) s += 2;
      s += rnd.nextDouble() * 0.5;
      if (s > best) {
        best = s;
        pick = m;
      }
    }
    _place(pick![0], pick[1], 2);
    busy = false;
    if (_validMoves(1).isEmpty) {
      if (_validMoves(2).isEmpty) {
        _finish();
      } else {
        setState(() {
          busy = true;
          Future.delayed(const Duration(milliseconds: 400), () {
            if (mounted && !over) setState(_aiTurn);
          });
        });
      }
    }
  }

  void _tap(int r, int c) {
    if (over || busy) return;
    if (_flips(r, c, 1).isEmpty) return;
    setState(() {
      _place(r, c, 1);
      if (_validMoves(1).isEmpty && _validMoves(2).isEmpty) {
        _finish();
        return;
      }
      busy = true;
      Future.delayed(const Duration(milliseconds: 260), () {
        if (!mounted || over) return;
        setState(() {
          _aiTurn();
          _afterMove();
        });
      });
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight - 40) / (n + 0.3);
      final size = cell * n;
      final b = _count(1), w = _count(2);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text('⚫ $b   ⚪ $w', style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SizedBox(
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
                dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF14532D), 8);
                for (int r = 0; r < n; r++) {
                  for (int c2 = 0; c2 < n; c2++) {
                    final rect = Rect.fromLTWH(c2 * cell + 1, r * cell + 1, cell - 2, cell - 2);
                    cv.drawRect(rect, pStroke(const Color(0x33000000), 1));
                    final v = g[r][c2];
                    final o = rect.center;
                    if (v != 0) {
                      dCircle(cv, o, cell * 0.4, v == 1 ? const Color(0xFF111827) : const Color(0xFFF8FAFC));
                    } else if (v == 0 && _flips(r, c2, 1).isNotEmpty && !busy) {
                      cv.drawCircle(o, cell * 0.1, pFill(const Color(0x55FFFFFF)));
                    }
                  }
                }
              }),
            ),
          ),
        ),
      ]);
    });
  }
}

// ============ 四子棋（人机） ============
class Connect4Game extends ArcadeGame {
  @override
  ArcadeState<Connect4Game> createState() => _C4State();
}

class _C4State extends ArcadeState<Connect4Game> {
  static const int rows = 6, cols = 7;
  final math.Random rnd = math.Random();
  late List<List<int>> g; // 1 玩家 2 电脑
  bool busy = false;

  @override
  String get id => 'connect4';
  @override
  String get title => '四子棋';
  @override
  String get hint => '你执红棋，点击列落子，横竖斜连成四子获胜';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    g = List.generate(rows, (_) => List.filled(cols, 0));
    busy = false;
  }

  int _dropRow(int c) {
    for (int r = rows - 1; r >= 0; r--) {
      if (g[r][c] == 0) return r;
    }
    return -1;
  }

  bool _winAt(int r, int c, int p) {
    for (final d in const [[0, 1], [1, 0], [1, 1], [1, -1]]) {
      int count = 1;
      for (final s in const [1, -1]) {
        int rr = r + d[0] * s, cc = c + d[1] * s;
        while (rr >= 0 && rr < rows && cc >= 0 && cc < cols && g[rr][cc] == p) {
          count++;
          rr += d[0] * s;
          cc += d[1] * s;
        }
      }
      if (count >= 4) return true;
    }
    return false;
  }

  int _scoreWindow(List<int> w, int p) {
    int me = w.where((v) => v == p).length;
    int opp = w.where((v) => v == 3 - p).length;
    if (me > 0 && opp > 0) return 0;
    if (me == 4) return 100000;
    if (me == 3) return 100;
    if (me == 2) return 10;
    if (opp == 3) return -120;
    if (opp == 2) return -12;
    return 0;
  }

  int _eval(int p) {
    int s = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (g[r][c] == p && r == rows ~/ 2) s += 6;
      }
    }
    for (final d in const [[0, 1], [1, 0], [1, 1], [1, -1]]) {
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final r3 = r + d[0] * 3, c3 = c + d[1] * 3;
          if (r3 < 0 || r3 >= rows || c3 < 0 || c3 >= cols) continue;
          final w = [for (int k = 0; k < 4; k++) g[r + d[0] * k][c + d[1] * k]];
          s += _scoreWindow(w, p);
        }
      }
    }
    return s;
  }

  int _minimax(int depth, int alpha, int beta, bool maxing) {
    int best = maxing ? -1 << 30 : 1 << 30;
    int? bestCol;
    for (int c = 0; c < cols; c++) {
      final r = _dropRow(c);
      if (r < 0) continue;
      g[r][c] = maxing ? 2 : 1;
      int v;
      if (_winAt(r, c, g[r][c])) {
        v = maxing ? 90000 + depth : -90000 - depth;
      } else if (depth == 0) {
        v = _eval(2);
      } else {
        v = _minimax(depth - 1, alpha, beta, !maxing);
      }
      g[r][c] = 0;
      if (maxing) {
        if (v > best) {
          best = v;
          bestCol = c;
        }
        if (best > alpha) alpha = best;
      } else {
        if (v < best) {
          best = v;
          bestCol = c;
        }
        if (best < beta) beta = best;
      }
      if (beta <= alpha) break;
    }
    if (bestCol != null) _lastBest = bestCol;
    return best;
  }

  int _lastBest = 3;

  void _ai() {
    _lastBest = rnd.nextInt(cols);
    _minimax(4, -1 << 30, 1 << 30, true);
    int c = _lastBest;
    int r = _dropRow(c);
    if (r < 0) {
      for (int k = 0; k < cols; k++) {
        r = _dropRow(k);
        if (r >= 0) {
          c = k;
          break;
        }
      }
    }
    if (r < 0) return;
    g[r][c] = 2;
    busy = false;
    if (_winAt(r, c, 2)) {
      end('电脑连成四子，再试一次！');
      return;
    }
    if (_full()) end('平局！');
  }

  bool _full() => g[0].every((v) => v != 0);

  void _tapCol(int c) {
    if (over || busy) return;
    final r = _dropRow(c);
    if (r < 0) return;
    setState(() {
      g[r][c] = 1;
      if (_winAt(r, c, 1)) {
        score = 100;
        win(0);
        return;
      }
      if (_full()) {
        end('平局！');
        return;
      }
      busy = true;
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted && !over) setState(_ai);
      });
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth / (cols + 0.4), box.maxHeight / (rows + 1.2));
      final w = cell * cols, h = cell * rows;
      return SizedBox(
        width: w,
        height: h + cell * 0.6,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor();
            if (cc < 0 || cc >= cols) return;
            _tapCol(cc);
          },
          child: CustomPaint(
            size: Size(w, h + cell * 0.6),
            painter: Painter2((cv, sz) {
              final top = cell * 0.6;
              dRect(cv, Rect.fromLTWH(0, top, w, h), const Color(0xFF1D4ED8), 14);
              for (int r = 0; r < rows; r++) {
                for (int c2 = 0; c2 < cols; c2++) {
                  final o = Offset((c2 + 0.5) * cell, top + (r + 0.5) * cell);
                  dCircle(cv, o, cell * 0.4, const Color(0xFF0B1220));
                  final v = g[r][c2];
                  if (v == 1) {
                    dCircle(cv, o, cell * 0.34, const Color(0xFFEF4444));
                  } else if (v == 2) {
                    dCircle(cv, o, cell * 0.34, const Color(0xFFFACC15));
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
