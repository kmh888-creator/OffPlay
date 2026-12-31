import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// 双人同屏 · 棋牌 / 记忆类（14 款双人游戏之二）
// ============================================================

const Color _bBg = Color(0xFF0B1220);
const Color _bP1 = Color(0xFF38BDF8);
const Color _bP2 = Color(0xFFFB923C);

// ------------------------------------------------------------
// 1. 双人五子棋
// ------------------------------------------------------------
class Gomoku2Game extends ArcadeGame {
  const Gomoku2Game({super.key});
  @override
  ArcadeState<Gomoku2Game> createState() => _Gomoku2State();
}

class _Gomoku2State extends ArcadeState<Gomoku2Game> {
  static const int n = 15;
  static const double cell = 24, W = n * cell, H = n * cell;
  late List<List<int>> b;
  int turn = 1; // 1 = 黑（玩家1），2 = 白（玩家2）
  int lastR = -1, lastC = -1;
  int steps = 0;

  @override
  String get id => 'p2_gomoku';
  @override
  String get title => '双人五子棋';
  @override
  String get hint => '黑棋（玩家1）先手，轮流落子，先连成五子者获胜';
  @override
  bool get showScore => false;
  @override
  bool get autoTick => false;

  @override
  void reset() {
    b = List.generate(n, (_) => List.filled(n, 0));
    turn = 1;
    lastR = lastC = -1;
    steps = 0;
  }

  bool _win(int r, int c, int p) {
    for (final d in [
      [1, 0],
      [0, 1],
      [1, 1],
      [1, -1]
    ]) {
      int cnt = 1;
      for (final s in [1, -1]) {
        int rr = r + d[0] * s, cc = c + d[1] * s;
        while (rr >= 0 && rr < n && cc >= 0 && cc < n && b[rr][cc] == p) {
          cnt++;
          rr += d[0] * s;
          cc += d[1] * s;
        }
      }
      if (cnt >= 5) return true;
    }
    return false;
  }

  void _tap(Offset p) {
    if (over) return;
    final c = (p.dx / cell).floor(), r = (p.dy / cell).floor();
    if (r < 0 || r >= n || c < 0 || c >= n || b[r][c] != 0) return;
    setState(() {
      b[r][c] = turn;
      lastR = r;
      lastC = c;
      steps++;
    });
    if (_win(r, c, turn)) {
      end(turn == 1 ? '黑棋玩家 1 获胜' : '白棋玩家 2 获胜');
      return;
    }
    if (steps >= n * n) {
      end('棋盘下满，平局！');
      return;
    }
    setState(() => turn = 3 - turn);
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
          onTapDown: (d) => _tap(d.localPosition / s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFFE3B871), 6);
    final line = pStroke(const Color(0xFF6B4B2A), 1);
    for (int i = 0; i < n; i++) {
      final p = cell / 2 + i * cell;
      cv.drawLine(Offset(p, cell / 2), Offset(p, H - cell / 2), line);
      cv.drawLine(Offset(cell / 2, p), Offset(W - cell / 2, p), line);
    }
    for (final pt in [
      [3, 3],
      [3, 11],
      [11, 3],
      [11, 11],
      [7, 7]
    ]) {
      dCircle(cv, Offset(cell / 2 + pt[1] * cell, cell / 2 + pt[0] * cell), 3, const Color(0xFF6B4B2A));
    }
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (b[r][c] == 0) continue;
        final o = Offset(cell / 2 + c * cell, cell / 2 + r * cell);
        dCircle(cv, o + const Offset(0.8, 1.2), 10, const Color(0x33000000));
        dCircle(cv, o, 10, b[r][c] == 1 ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC));
        dCircle(cv, o + const Offset(-3, -3), 3, b[r][c] == 1 ? const Color(0x55FFFFFF) : const Color(0x11000000));
      }
    }
    if (lastR >= 0) {
      final o = Offset(cell / 2 + lastC * cell, cell / 2 + lastR * cell);
      dCircle(cv, o, 3, b[lastR][lastC] == 1 ? const Color(0xFFF87171) : const Color(0xFFEF4444));
    }
  }
}

// ------------------------------------------------------------
// 2. 双人井字棋
// ------------------------------------------------------------
class TicTacToe2Game extends ArcadeGame {
  const TicTacToe2Game({super.key});
  @override
  ArcadeState<TicTacToe2Game> createState() => _TTT2State();
}

class _TTT2State extends ArcadeState<TicTacToe2Game> {
  static const double W = 344, H = 344, pad = 16, cell = (W - pad * 2) / 3;
  late List<int> b;
  int turn = 1;

  @override
  String get id => 'p2_tictactoe';
  @override
  String get title => '双人井字棋';
  @override
  String get hint => '玩家 1 执 ✕，玩家 2 执 ◯，轮流落子，先连成一线获胜';
  @override
  bool get showScore => false;
  @override
  bool get autoTick => false;

  @override
  void reset() {
    b = List.filled(9, 0);
    turn = 1;
  }

  int get _winner {
    const lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6]
    ];
    for (final l in lines) {
      if (b[l[0]] != 0 && b[l[0]] == b[l[1]] && b[l[1]] == b[l[2]]) return b[l[0]];
    }
    return 0;
  }

  void _tap(Offset p) {
    if (over) return;
    final c = ((p.dx - pad) / cell).floor(), r = ((p.dy - pad) / cell).floor();
    if (r < 0 || r > 2 || c < 0 || c > 2) return;
    final i = r * 3 + c;
    if (b[i] != 0) return;
    setState(() {
      b[i] = turn;
    });
    final w = _winner;
    if (w != 0) {
      end(w == 1 ? '玩家 1（✕）获胜' : '玩家 2（◯）获胜');
      return;
    }
    if (b.every((v) => v != 0)) {
      end('平局！');
      return;
    }
    setState(() => turn = 3 - turn);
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
          onTapDown: (d) => _tap(d.localPosition / s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _bBg, 14);
    final line = pStroke(const Color(0x33FFFFFF), 3);
    for (int i = 1; i < 3; i++) {
      cv.drawLine(Offset(pad + i * cell, pad), Offset(pad + i * cell, H - pad), line);
      cv.drawLine(Offset(pad, pad + i * cell), Offset(W - pad, pad + i * cell), line);
    }
    for (int i = 0; i < 9; i++) {
      final cx = pad + (i % 3 + 0.5) * cell, cy = pad + (i ~/ 3 + 0.5) * cell;
      if (b[i] == 1) {
        final d = cell * 0.24;
        dLine(cv, Offset(cx - d, cy - d), Offset(cx + d, cy + d), _bP1, 9);
        dLine(cv, Offset(cx + d, cy - d), Offset(cx - d, cy + d), _bP1, 9);
      } else if (b[i] == 2) {
        cv.drawCircle(Offset(cx, cy), cell * 0.26, pStroke(_bP2, 9));
      }
    }
  }
}

// ------------------------------------------------------------
// 3. 双人黑白棋
// ------------------------------------------------------------
class Othello2Game extends ArcadeGame {
  const Othello2Game({super.key});
  @override
  ArcadeState<Othello2Game> createState() => _Othello2State();
}

class _Othello2State extends ArcadeState<Othello2Game> {
  static const double W = 360, cell = 44, ox = 4, oy = 4;
  late List<List<int>> b;
  int turn = 1;
  String msg = '';

  static const List<List<int>> _dirs = [
    [1, 0],
    [-1, 0],
    [0, 1],
    [0, -1],
    [1, 1],
    [1, -1],
    [-1, 1],
    [-1, -1]
  ];

  @override
  String get id => 'p2_othello';
  @override
  String get title => '双人黑白棋';
  @override
  String get hint => '玩家 1 执黑先行，在能夹住对方棋子的位置落子，终局多子者胜';
  @override
  bool get showScore => false;
  @override
  bool get autoTick => false;

  @override
  void reset() {
    b = List.generate(8, (_) => List.filled(8, 0));
    b[3][3] = 2;
    b[4][4] = 2;
    b[3][4] = 1;
    b[4][3] = 1;
    turn = 1;
    msg = '';
  }

  List<int> _flips(int r, int c, int p) {
    final out = <int>[];
    if (b[r][c] != 0) return out;
    for (final d in _dirs) {
      int rr = r + d[0], cc = c + d[1];
      final tmp = <int>[];
      while (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && b[rr][cc] == 3 - p) {
        tmp.add(rr * 8 + cc);
        rr += d[0];
        cc += d[1];
      }
      if (tmp.isNotEmpty && rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && b[rr][cc] == p) out.addAll(tmp);
    }
    return out;
  }

  List<int> _legal(int p) {
    final res = <int>[];
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (b[r][c] == 0 && _flips(r, c, p).isNotEmpty) res.add(r * 8 + c);
      }
    }
    return res;
  }

  int _count(int p) {
    int n = 0;
    for (final row in b) {
      for (final v in row) {
        if (v == p) n++;
      }
    }
    return n;
  }

  void _finish() {
    final c1 = _count(1), c2 = _count(2);
    end('黑棋 $c1 : $c2 白棋 · ${c1 == c2 ? '平局' : (c1 > c2 ? '玩家 1 获胜' : '玩家 2 获胜')}');
  }

  void _tap(Offset p) {
    if (over) return;
    final c = ((p.dx - ox) / cell).floor(), r = ((p.dy - oy) / cell).floor();
    if (r < 0 || r >= 8 || c < 0 || c >= 8) return;
    final flips = _flips(r, c, turn);
    if (flips.isEmpty) return;
    setState(() {
      b[r][c] = turn;
      for (final idx in flips) {
        b[idx ~/ 8][idx % 8] = turn;
      }
      final nxt = 3 - turn;
      final curHas = _legal(turn).isNotEmpty;
      final nxtHas = _legal(nxt).isNotEmpty;
      if (nxtHas) {
        turn = nxt;
        msg = '';
      } else if (curHas) {
        msg = '玩家 $nxt 无处可下，跳过一回合';
      } else {
        msg = '';
      }
    });
    if (_legal(1).isEmpty && _legal(2).isEmpty) _finish();
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, math.max(0.5, (box.maxHeight - 92) / W));
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: W * s,
            height: W * s,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _tap(d.localPosition / s),
              child: CustomPaint(
                size: Size(W * s, W * s),
                painter: Painter2((cv, sz) {
                  cv.save();
                  cv.scale(s);
                  _paint(cv);
                  cv.restore();
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _chip('玩家1 黑 ${_count(1)}', _bP1, turn == 1),
            const SizedBox(width: 12),
            _chip('玩家2 白 ${_count(2)}', _bP2, turn == 2),
          ]),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(msg, style: const TextStyle(fontSize: 12, color: Color(0xFFFBBF24)))),
        ],
      );
    });
  }

  Widget _chip(String s, Color col, bool active) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: active ? col.withValues(alpha: 0.25) : const Color(0x11FFFFFF), borderRadius: BorderRadius.circular(20), border: Border.all(color: active ? col : const Color(0x22FFFFFF))),
        child: Text(s, style: TextStyle(fontSize: 12, color: active ? Colors.white : Colors.white60, fontWeight: active ? FontWeight.bold : FontWeight.normal)),
      );

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, W), const Color(0xFF14532D), 10);
    final g = pStroke(const Color(0x33000000), 1);
    for (int i = 0; i <= 8; i++) {
      cv.drawLine(Offset(ox + i * cell, oy), Offset(ox + i * cell, oy + 8 * cell), g);
      cv.drawLine(Offset(ox, oy + i * cell), Offset(ox + 8 * cell, oy + i * cell), g);
    }
    final legal = over ? <int>[] : _legal(turn);
    for (final mv in legal) {
      dCircle(cv, Offset(ox + (mv % 8 + 0.5) * cell, oy + (mv ~/ 8 + 0.5) * cell), 5, const Color(0x66FFFFFF));
    }
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        final v = b[r][c];
        if (v == 0) continue;
        final o = Offset(ox + (c + 0.5) * cell, oy + (r + 0.5) * cell);
        dCircle(cv, o + const Offset(1, 1.5), 17, const Color(0x55000000));
        dCircle(cv, o, 17, v == 1 ? const Color(0xFF111827) : const Color(0xFFF8FAFC));
        dCircle(cv, o + const Offset(-5, -5), 4, v == 1 ? const Color(0x33FFFFFF) : const Color(0x22000000));
      }
    }
  }
}

// ------------------------------------------------------------
// 4. 双人四子棋
// ------------------------------------------------------------
class Connect4_2Game extends ArcadeGame {
  const Connect4_2Game({super.key});
  @override
  ArcadeState<Connect4_2Game> createState() => _C4State();
}

class _C4State extends ArcadeState<Connect4_2Game> {
  static const int cols = 7, rows = 6;
  static const double cell = 48, ox = 12, oy = 12, W = cols * cell + ox * 2, H = rows * cell + oy * 2;
  late List<List<int>> b;
  int turn = 1;

  @override
  String get id => 'p2_connect4';
  @override
  String get title => '双人四子棋';
  @override
  String get hint => '玩家 1 红棋、玩家 2 黄棋，轮流点击列落子，先连成四子获胜';
  @override
  bool get showScore => false;
  @override
  bool get autoTick => false;

  @override
  void reset() {
    b = List.generate(rows, (_) => List.filled(cols, 0));
    turn = 1;
  }

  bool _win(int r, int c, int p) {
    for (final d in [
      [1, 0],
      [0, 1],
      [1, 1],
      [1, -1]
    ]) {
      int cnt = 1;
      for (final s in [1, -1]) {
        int rr = r + d[0] * s, cc = c + d[1] * s;
        while (rr >= 0 && rr < rows && cc >= 0 && cc < cols && b[rr][cc] == p) {
          cnt++;
          rr += d[0] * s;
          cc += d[1] * s;
        }
      }
      if (cnt >= 4) return true;
    }
    return false;
  }

  void _tap(Offset p) {
    if (over) return;
    final c = ((p.dx - ox) / cell).floor();
    if (c < 0 || c >= cols) return;
    int row = -1;
    for (int r = rows - 1; r >= 0; r--) {
      if (b[r][c] == 0) {
        row = r;
        break;
      }
    }
    if (row < 0) return;
    setState(() {
      b[row][c] = turn;
    });
    if (_win(row, c, turn)) {
      end(turn == 1 ? '红棋玩家 1 获胜' : '黄棋玩家 2 获胜');
      return;
    }
    if (b.every((r) => r.every((v) => v != 0))) {
      end('棋盘下满，平局！');
      return;
    }
    setState(() => turn = 3 - turn);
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
          onTapDown: (d) => _tap(d.localPosition / s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF1E3A8A), 14);
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final o = Offset(ox + (c + 0.5) * cell, oy + (r + 0.5) * cell);
        dCircle(cv, o, cell * 0.4, const Color(0xFF0B1220));
        if (b[r][c] == 1) {
          dCircle(cv, o, cell * 0.36, const Color(0xFFEF4444));
          dCircle(cv, o + const Offset(-4, -4), cell * 0.1, const Color(0x66FFFFFF));
        } else if (b[r][c] == 2) {
          dCircle(cv, o, cell * 0.36, const Color(0xFFFACC15));
          dCircle(cv, o + const Offset(-4, -4), cell * 0.1, const Color(0x88FFFFFF));
        }
      }
    }
  }
}

// ------------------------------------------------------------
// 5. 双人记忆翻牌
// ------------------------------------------------------------
class Memory2Game extends ArcadeGame {
  const Memory2Game({super.key});
  @override
  ArcadeState<Memory2Game> createState() => _Memory2State();
}

class _Memory2State extends ArcadeState<Memory2Game> {
  static const double W = 360, top = 56, cell = 80, gap = 6, ox = (W - (4 * cell + 3 * gap)) / 2, H = top + 4 * cell + 3 * gap + 10;
  final math.Random rnd = math.Random();
  static const List<String> _faces = ['🍎', '🍌', '🍇', '🍉', '🍓', '🍑', '🥝', '🍍'];
  late List<String> cards;
  late List<bool> matched;
  final List<int> revealed = [];
  int turn = 1;
  int s1 = 0, s2 = 0;
  int lock = 0;

  @override
  String get id => 'p2_memory';
  @override
  String get title => '双人记忆翻牌';
  @override
  String get hint => '轮流翻两张牌，翻到相同的一对可以继续翻并得分，配对多的获胜';
  @override
  bool get showScore => false;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    final list = <String>[];
    for (final f in _faces) {
      list.add(f);
      list.add(f);
    }
    list.shuffle(rnd);
    cards = list;
    matched = List.filled(16, false);
    revealed.clear();
    turn = 1;
    s1 = s2 = 0;
    lock = 0;
  }

  void _tap(Offset p) {
    if (over || lock > 0) return;
    final c = ((p.dx - ox) / (cell + gap)).floor();
    final r = ((p.dy - top) / (cell + gap)).floor();
    if (r < 0 || r > 3 || c < 0 || c > 3) return;
    final i = r * 4 + c;
    if (matched[i] || revealed.contains(i)) return;
    setState(() => revealed.add(i));
    if (revealed.length == 2) {
      final a = revealed[0], b = revealed[1];
      if (cards[a] == cards[b]) {
        setState(() {
          matched[a] = true;
          matched[b] = true;
          if (turn == 1) {
            s1++;
          } else {
            s2++;
          }
          revealed.clear();
        });
        if (matched.every((v) => v)) {
          end(s1 == s2 ? '平局！' : (s1 > s2 ? '玩家 1 获胜 $s1 : $s2' : '玩家 2 获胜 $s2 : $s1'));
        }
      } else {
        lock = 50;
      }
    }
  }

  @override
  void step() {
    if (lock > 0) {
      lock--;
      if (lock == 0) {
        setState(() {
          revealed.clear();
          turn = 3 - turn;
        });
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
          onTapDown: (d) => _tap(d.localPosition / s),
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), _bBg, 14);
    final tc = turn == 1 ? _bP1 : _bP2;
    dText(cv, '玩家 $turn 回合', const Offset(ox, 20), 16, tc, w: FontWeight.bold);
    dText(cv, '玩家1 $s1  :  $s2 玩家2', const Offset(W - ox, 20), 13, const Color(0xCCFFFFFF), align: 2);
    for (int i = 0; i < 16; i++) {
      final r = i ~/ 4, c = i % 4;
      final rect = Rect.fromLTWH(ox + c * (cell + gap), top + r * (cell + gap), cell, cell);
      if (matched[i]) {
        dRect(cv, rect, const Color(0xFF16233A), 12);
        dEmoji(cv, cards[i], rect.center, cell * 0.42);
      } else if (revealed.contains(i)) {
        dRect(cv, rect, const Color(0xFFF8FAFC), 12);
        dEmoji(cv, cards[i], rect.center, cell * 0.56);
      } else {
        dRect(cv, rect, turn == 1 ? const Color(0xFF1D4ED8) : const Color(0xFF92400E), 12);
        dText(cv, '?', rect.center, 30, const Color(0xCCFFFFFF), w: FontWeight.bold, align: 1);
      }
    }
  }
}
