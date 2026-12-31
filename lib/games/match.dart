import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';
import '../engine/anim.dart';

// ============ 消消乐（三消） ============
class Match3Cfg {
  final String id, name;
  final List<String> icons;
  final int n;
  const Match3Cfg(this.id, this.name, this.icons, {this.n = 8});
}

class Match3Game extends ArcadeGame {
  final Match3Cfg cfg;
  const Match3Game(this.cfg, {super.key});
  @override
  ArcadeState<Match3Game> createState() => _M3State();
}

/// v2.0：三消消除时的“破碎”动画记录（在原格子位置炸开并淡出）。
class _Burst {
  final int r, c, icon;
  final double delay;
  const _Burst(this.r, this.c, this.icon, this.delay);
}

class _M3State extends ArcadeState<Match3Game> {
  final math.Random rnd = math.Random();
  late List<List<int>> g;
  int? selR, selC;
  int combo = 0;

  // ---- v2.0 动画 ----
  static const double kBurstDur = 0.34;
  List<_Burst> _bursts = const [];
  double _burstT0 = -10;
  double _selT0 = -10;
  double _floatT0 = -10;
  String _floatText = '';

  @override
  bool get animated => true;

  int get n => widget.cfg.n;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '点击相邻的两个图标交换位置，三个或以上同色相连即可消除';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    selR = null;
    selC = null;
    combo = 0;
    _bursts = const [];
    _burstT0 = -10;
    _selT0 = -10;
    _floatT0 = -10;
    _floatText = '';
    do {
      g = List.generate(n, (_) => List.generate(n, (_) => rnd.nextInt(widget.cfg.icons.length)));
    } while (_findMatches().isNotEmpty || !_hasMove());
  }

  List<List<int>> _findMatches() {
    final m = <List<int>>[];
    for (int r = 0; r < n; r++) {
      int run = 1;
      for (int c = 1; c <= n; c++) {
        if (c < n && g[r][c] == g[r][c - 1]) {
          run++;
        } else {
          if (run >= 3) {
            for (int k = c - run; k < c; k++) {
              m.add([r, k]);
            }
          }
          run = 1;
        }
      }
    }
    for (int c = 0; c < n; c++) {
      int run = 1;
      for (int r = 1; r <= n; r++) {
        if (r < n && g[r][c] == g[r - 1][c]) {
          run++;
        } else {
          if (run >= 3) {
            for (int k = r - run; k < r; k++) {
              m.add([k, c]);
            }
          }
          run = 1;
        }
      }
    }
    return m;
  }

  bool _hasMove() {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        for (final d in const [[0, 1], [1, 0]]) {
          final r2 = r + d[0], c2 = c + d[1];
          if (r2 >= n || c2 >= n) continue;
          final t = g[r][c];
          g[r][c] = g[r2][c2];
          g[r2][c2] = t;
          final ok = _findMatches().isNotEmpty;
          g[r2][c2] = g[r][c];
          g[r][c] = t;
          if (ok) return true;
        }
      }
    }
    return false;
  }

  /// 结算消除并把本次得分/动画信息记下来（动画不改动逻辑结果）。
  void _resolve() {
    final bursts = <_Burst>[];
    final gained = _resolveInner(bursts);
    if (gained > 0) {
      _bursts = bursts;
      _burstT0 = anim.now;
      _floatText = '+$gained';
      _floatT0 = anim.now;
      double maxDelay = 0;
      for (final b in bursts) {
        if (b.delay > maxDelay) maxDelay = b.delay;
      }
      final total = math.max(maxDelay + kBurstDur + 0.05, 0.7) + 0.05;
      anim.wake(total);
    }
  }

  int _resolveInner(List<_Burst> bursts) {
    int total = 0;
    int casc = 0;
    while (true) {
      final ms = _findMatches();
      if (ms.isEmpty) break;
      casc++;
      for (final p in ms) {
        bursts.add(_Burst(p[0], p[1], g[p[0]][p[1]], (casc - 1) * 0.09));
        g[p[0]][p[1]] = -1;
      }
      final gain = ms.length * 10 * casc;
      score += gain;
      total += gain;
      // 下落
      for (int c = 0; c < n; c++) {
        final col = <int>[];
        for (int r = n - 1; r >= 0; r--) {
          if (g[r][c] >= 0) col.add(g[r][c]);
        }
        for (int r = n - 1; r >= 0; r--) {
          g[r][c] = (n - 1 - r) < col.length ? col[n - 1 - r] : rnd.nextInt(widget.cfg.icons.length);
        }
      }
    }
    if (!_hasMove()) {
      // 无解重排
      g = List.generate(n, (_) => List.generate(n, (_) => rnd.nextInt(widget.cfg.icons.length)));
      total += _resolveInner(bursts);
    }
    return total;
  }

  void _tap(int r, int c) {
    if (over) return;
    setState(() {
      if (selR == null) {
        selR = r;
        selC = c;
        _selT0 = anim.now;
        anim.wake(0.2);
        return;
      }
      final pr = selR!, pc = selC!;
      if (pr == r && pc == c) {
        selR = null;
        return;
      }
      final adj = (pr - r).abs() + (pc - c).abs() == 1;
      if (!adj) {
        selR = r;
        selC = c;
        return;
      }
      final t = g[pr][pc];
      g[pr][pc] = g[r][c];
      g[r][c] = t;
      selR = null;
      if (_findMatches().isEmpty) {
        g[r][c] = g[pr][pc];
        g[pr][pc] = t;
      } else {
        _resolve();
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight) / (n + 0.3);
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
              final now = anim.now;
              dRect(cv, Rect.fromLTWH(0, 0, size, size), const Color(0xFF141C2B), 12);
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  var rect = Rect.fromLTWH(c2 * cell + 3, r * cell + 3, cell - 6, cell - 6);
                  final v = g[r][c2];
                  final hue = (v * 47) % 360;
                  dRect(cv, rect, HSLColor.fromAHSL(0.85, hue.toDouble(), 0.55, 0.28).toColor(), 10);
                  final selected = selR == r && selC == c2;
                  if (selected) {
                    // v2.0：选中方块弹一下（由大回落到正常）
                    final sp = easeOutCubic(animProgress(now, _selT0, 0.16));
                    final grow = 1 + 0.12 * (1 - sp);
                    final d = (cell - 6) * 0.12 * (1 - sp);
                    rect = rect.deflate(-d);
                    dEmoji(cv, widget.cfg.icons[v], rect.center, cell * 0.62 * grow);
                    cv.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)), pStroke(const Color(0xFFFFD54F), 3));
                    continue;
                  }
                  dEmoji(cv, widget.cfg.icons[v], rect.center, cell * 0.62);
                }
              }
              // v2.0：消除动画——被消掉的图标在原格炸开（放大、变亮、淡出）
              for (final b in _bursts) {
                final p = animProgress(now, _burstT0 + b.delay, kBurstDur);
                if (p <= 0 || p >= 1) continue;
                final center = Offset((b.c + 0.5) * cell, (b.r + 0.5) * cell);
                final hue = (b.icon * 47) % 360;
                final base = HSLColor.fromAHSL(0.85, hue.toDouble(), 0.55, 0.28).toColor();
                final grow = 1 + 0.45 * easeOutCubic(p);
                final br = Rect.fromCenter(center: center, width: (cell - 6) * grow, height: (cell - 6) * grow);
                dRect(cv, br, base.withValues(alpha: 1 - p), 10);
                dCircle(cv, center, cell * (0.34 + 0.5 * p), Colors.white.withValues(alpha: 0.55 * (1 - p)));
                cv.drawCircle(center, cell * (0.4 + 0.55 * p), pStroke(const Color(0xFFFFF59D).withValues(alpha: 1 - p), 2.5));
              }
              // v2.0：得分飘字
              if (_floatT0 >= 0) {
                final fp = animProgress(now, _floatT0, 0.7);
                if (fp > 0 && fp < 1) {
                  final rise = Curves.easeOutCubic.transform(fp);
                  dText(cv, _floatText, Offset(size / 2, size * 0.48 - 34 * rise), 24,
                      const Color(0xFFFFF59D).withValues(alpha: (1 - fp * fp).clamp(0.0, 1.0)), align: 1, w: FontWeight.bold);
                }
              }
            }, repaint: anim),
          ),
        ),
      );
    });
  }
}

const List<Match3Cfg> kMatch3Configs = [
  Match3Cfg('match3_fruit', '水果消消乐', ['🍓', '🍇', '🍊', '🍋', '🥝', '🍑']),
  Match3Cfg('match3_gem', '宝石消消乐', ['💎', '🔴', '🟢', '🔵', '🟡', '🟣']),
  Match3Cfg('match3_animal', '动物消消乐', ['🐱', '🐶', '🐼', '🦊', '🐸', '🐷']),
];

// ============ 翻牌记忆 ============
class MemoryCfg {
  final String id, name;
  final List<String> icons;
  final int cols, rows;
  const MemoryCfg(this.id, this.name, this.icons, this.cols, this.rows);
}

class MemoryGame extends ArcadeGame {
  final MemoryCfg cfg;
  const MemoryGame(this.cfg, {super.key});
  @override
  ArcadeState<MemoryGame> createState() => _MemState();
}

class _MemState extends ArcadeState<MemoryGame> {
  final math.Random rnd = math.Random();
  late List<int> cards;
  late List<bool> up, done;
  int? a, b;
  int moves = 0;
  double wait = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => '翻开两张牌，图案相同则配对成功；用最少的步数记住全部图案';
  @override
  Duration get tick => const Duration(milliseconds: 50);

  @override
  void reset() {
    final pairs = widget.cfg.cols * widget.cfg.rows ~/ 2;
    cards = List.generate(pairs * 2, (i) => i % pairs);
    cards.shuffle(rnd);
    up = List.filled(cards.length, false);
    done = List.filled(cards.length, false);
    a = null;
    b = null;
    moves = 0;
    wait = 0;
  }

  void _tap(int i) {
    if (over || done[i] || up[i] || a != null && b != null) return;
    setState(() {
      up[i] = true;
      if (a == null) {
        a = i;
      } else {
        b = i;
        moves++;
        if (cards[a!] == cards[b!]) {
          done[a!] = true;
          done[b!] = true;
          score += 20;
          a = null;
          b = null;
          if (done.every((v) => v)) {
            end('全部配对完成！', math.max(0, 200 - moves * 5));
          }
        } else {
          wait = 0.7;
        }
      }
    });
  }

  @override
  void step() {
    if (wait > 0) {
      wait -= 0.05;
      if (wait <= 0 && a != null && b != null) {
        setState(() {
          up[a!] = false;
          up[b!] = false;
          a = null;
          b = null;
        });
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cols = widget.cfg.cols, rows = widget.cfg.rows;
      final cell = math.min(box.maxWidth / cols, box.maxHeight / rows);
      final size = Size(cell * cols, cell * rows);
      return SizedBox(
        width: size.width,
        height: size.height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= cols || rr < 0 || rr >= rows) return;
            _tap(rr * cols + cc);
          },
          child: CustomPaint(
            size: size,
            painter: Painter2((cv, sz) {
              for (int i = 0; i < cards.length; i++) {
                final r = i ~/ cols, c2 = i % cols;
                final rect = Rect.fromLTWH(c2 * cell + 4, r * cell + 4, cell - 8, cell - 8);
                if (done[i]) {
                  dRect(cv, rect, const Color(0xFF14532D), 10);
                } else if (up[i]) {
                  dRect(cv, rect, const Color(0xFFF8FAFC), 10);
                } else {
                  dRect(cv, rect, const Color(0xFF334155), 10);
                  dText(cv, '?', rect.center, cell * 0.4, Colors.white38, align: 1, w: FontWeight.bold);
                }
                if (up[i] || done[i]) dEmoji(cv, widget.cfg.icons[cards[i]], rect.center, cell * 0.56);
              }
            }),
          ),
        ),
      );
    });
  }
}

const List<MemoryCfg> kMemoryConfigs = [
  MemoryCfg('memory_animal', '翻牌记忆·动物', ['🐶', '🐱', '🐼', '🦊', '🐸', '🐷', '🐨', '🦁', '🐯', '🐵', '🐰', '🐻'], 4, 4),
  MemoryCfg('memory_fruit', '翻牌记忆·水果', ['🍎', '🍌', '🍇', '🍓', '🍊', '🍋', '🍑', '🥝', '🍍', '🥥', '🍐', '🍉', '🥭', '🫐', '🍒', '🥑', '🍅', '🍈', '🥕', '🌽'], 4, 5),
  MemoryCfg('memory_emoji', '翻牌记忆·表情', ['😀', '😅', '😍', '😎', '🤔', '😴', '🥳', '😭', '😡', '🤯', '😇', '🤓', '😜', '🫠', '🥶', '🤠', '😈', '🤡', '👻', '💀'], 4, 5),
];

// ============ 方块爆破（SameGame） ============
class BlockBlastGame extends ArcadeGame {
  @override
  ArcadeState<BlockBlastGame> createState() => _BlastState();
}

class _BlastState extends ArcadeState<BlockBlastGame> {
  static const int n = 10;
  final math.Random rnd = math.Random();
  late List<List<int>> g;
  int combo = 0;

  @override
  String get id => 'block_blast';
  @override
  String get title => '方块爆破';
  @override
  String get hint => '点击相连 2 个及以上同色方块即可整块爆破，块越大分数越高';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    g = List.generate(n, (_) => List.generate(n, (_) => rnd.nextInt(5)));
    combo = 0;
  }

  List<List<int>> _group(int r, int c) {
    final color = g[r][c];
    if (color < 0) return [];
    final seen = <int>{r * n + c};
    final st = [[r, c]];
    final res = <List<int>>[];
    while (st.isNotEmpty) {
      final p = st.removeLast();
      res.add(p);
      for (final d in const [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        final rr = p[0] + d[0], cc = p[1] + d[1];
        if (rr < 0 || rr >= n || cc < 0 || cc >= n) continue;
        if (g[rr][cc] != color) continue;
        if (seen.add(rr * n + cc)) st.add([rr, cc]);
      }
    }
    return res;
  }

  void _tap(int r, int c) {
    if (over) return;
    final grp = _group(r, c);
    if (grp.length < 2) return;
    setState(() {
      for (final p in grp) {
        g[p[0]][p[1]] = -1;
      }
      score += grp.length * grp.length * 5;
      // 重力：下落
      for (int c2 = 0; c2 < n; c2++) {
        final col = <int>[];
        for (int r2 = n - 1; r2 >= 0; r2--) {
          if (g[r2][c2] >= 0) col.add(g[r2][c2]);
        }
        for (int r2 = n - 1; r2 >= 0; r2--) {
          g[r2][c2] = (n - 1 - r2) < col.length ? col[n - 1 - r2] : -1;
        }
      }
      // 空列左移
      final cols = <List<int>>[];
      for (int c2 = 0; c2 < n; c2++) {
        if (g.any((row) => row[c2] >= 0)) cols.add([for (int r2 = 0; r2 < n; r2++) g[r2][c2]]);
      }
      for (int c2 = 0; c2 < n; c2++) {
        for (int r2 = 0; r2 < n; r2++) {
          g[r2][c2] = c2 < cols.length ? cols[c2][r2] : -1;
        }
      }
      // 判断是否还有可消除的组
      bool any = false;
      for (int r2 = 0; r2 < n && !any; r2++) {
        for (int c2 = 0; c2 < n && !any; c2++) {
          if (g[r2][c2] >= 0 && _group(r2, c2).length >= 2) any = true;
        }
      }
      if (!any) {
        int left = 0;
        for (final row in g) {
          for (final v in row) {
            if (v >= 0) left++;
          }
        }
        end(left == 0 ? '完美清场！' : '没有可消除的方块了', left == 0 ? 1000 : 0);
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth, box.maxHeight) / (n + 0.3);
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
              const colors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF22C55E), Color(0xFF3B82F6), Color(0xFFA855F7)];
              for (int r = 0; r < n; r++) {
                for (int c2 = 0; c2 < n; c2++) {
                  final v = g[r][c2];
                  final rect = Rect.fromLTWH(c2 * cell + 2, r * cell + 2, cell - 4, cell - 4);
                  if (v >= 0) {
                    dRect(cv, rect, colors[v], 8);
                    dRect(cv, Rect.fromLTWH(rect.left + 4, rect.top + 4, rect.width - 8, rect.height * 0.25), const Color(0x33FFFFFF), 4);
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
