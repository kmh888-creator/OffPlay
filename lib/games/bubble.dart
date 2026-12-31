import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============ 泡泡龙 ============
class BubbleCfg {
  final String id, name, hint;
  final List<String> icons;
  final int startRows;
  const BubbleCfg(this.id, this.name, this.icons, {this.hint = '点击屏幕瞄准并发射泡泡，三个及以上同色相连即可消除', this.startRows = 6});
}

class BubbleGame extends ArcadeGame {
  final BubbleCfg cfg;
  const BubbleGame(this.cfg, {super.key});
  @override
  ArcadeState<BubbleGame> createState() => _BubbleState();
}

class _BubbleState extends ArcadeState<BubbleGame> {
  static const double W = 360, H = 560, R = 19;
  static const int cols = 9, rows = 15;
  static const double rowH = 33;
  static const double shooterY = H - 46;
  final math.Random rnd = math.Random();
  late List<List<int>> grid;
  int cur = 0, next = 0;
  double aim = -math.pi / 2;
  bool flying = false;
  double px = W / 2, py = shooterY, vx = 0, vy = 0;
  int shots = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  int get nColors => widget.cfg.icons.length;

  double _cx(int r, int c) => R + c * 2 * R + (r.isOdd ? R : 0);
  double _cy(int r) => R + r * rowH;

  @override
  void reset() {
    grid = List.generate(rows, (_) => List.filled(cols, -1));
    for (int r = 0; r < widget.cfg.startRows; r++) {
      for (int c = 0; c < cols; c++) {
        if (r.isOdd && c == cols - 1) continue;
        grid[r][c] = rnd.nextInt(nColors);
      }
    }
    cur = rnd.nextInt(nColors);
    next = rnd.nextInt(nColors);
    aim = -math.pi / 2;
    flying = false;
    shots = 0;
  }

  bool _hasNeighbor(int r, int c) {
    for (final d in const [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
      final rr = r + d[0], cc = c + d[1];
      if (rr < 0 || rr >= rows || cc < 0 || cc >= cols) continue;
      if (grid[rr][cc] >= 0) return true;
    }
    return false;
  }

  void _shoot(Offset p) {
    if (flying || over) return;
    aim = math.atan2(p.dy - shooterY, p.dx - W / 2);
    aim = clampD(aim, -math.pi * 0.92, -math.pi * 0.08);
    flying = true;
    vx = math.cos(aim) * 9;
    vy = math.sin(aim) * 9;
    px = W / 2;
    py = shooterY;
    shots++;
  }

  void _snap() {
    int br = -1, bc = -1;
    double bd = 1e9;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (grid[r][c] >= 0) continue;
        if (r > 0 && !_hasNeighbor(r, c)) continue;
        if (r.isOdd && c == cols - 1) continue;
        final d = math.pow(px - _cx(r, c), 2) + math.pow(py - _cy(r), 2);
        if (d < bd) {
          bd = d.toDouble();
          br = r;
          bc = c;
        }
      }
    }
    if (br < 0) {
      end();
      return;
    }
    grid[br][bc] = cur;
    flying = false;
    cur = next;
    next = rnd.nextInt(nColors);
    _pop(br, bc);
    // 失败判定：泡泡接近底部
    for (int r = rows - 1; r >= rows - 4; r--) {
      for (int c = 0; c < cols; c++) {
        if (grid[r][c] >= 0) {
          end();
          return;
        }
      }
    }
    // 清空则补充新行
    bool any = false;
    for (final r in grid) {
      for (final v in r) {
        if (v >= 0) any = true;
      }
    }
    if (!any) {
      score += 500;
      for (int r = 0; r < 4; r++) {
        for (int c = 0; c < cols; c++) {
          if (r.isOdd && c == cols - 1) continue;
          grid[r][c] = rnd.nextInt(nColors);
        }
      }
    }
  }

  void _pop(int r0, int c0) {
    final color = grid[r0][c0];
    final seen = <int>{r0 * cols + c0};
    final st = [[r0, c0]];
    final grp = <List<int>>[];
    while (st.isNotEmpty) {
      final p = st.removeLast();
      grp.add(p);
      for (final d in const [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
        final r = p[0] + d[0], c = p[1] + d[1];
        if (r < 0 || r >= rows || c < 0 || c >= cols) continue;
        if (grid[r][c] != color) continue;
        if (seen.add(r * cols + c)) st.add([r, c]);
      }
    }
    if (grp.length < 3) return;
    for (final p in grp) {
      grid[p[0]][p[1]] = -1;
    }
    score += grp.length * 10;
    // 掉落悬空泡泡
    final keep = List.generate(rows, (_) => List.filled(cols, false));
    final q = <List<int>>[];
    for (int c = 0; c < cols; c++) {
      if (grid[0][c] >= 0) {
        keep[0][c] = true;
        q.add([0, c]);
      }
    }
    while (q.isNotEmpty) {
      final p = q.removeLast();
      for (final d in const [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
        final r = p[0] + d[0], c = p[1] + d[1];
        if (r < 0 || r >= rows || c < 0 || c >= cols) continue;
        if (grid[r][c] < 0 || keep[r][c]) continue;
        keep[r][c] = true;
        q.add([r, c]);
      }
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (grid[r][c] >= 0 && !keep[r][c]) {
          grid[r][c] = -1;
          score += 20;
        }
      }
    }
  }

  @override
  void step() {
    if (flying) {
      for (int k = 0; k < 3; k++) {
        px += vx;
        py += vy;
        if (px - R < 0) {
          px = R;
          vx = -vx;
        }
        if (px + R > W) {
          px = W - R;
          vx = -vx;
        }
        if (py - R < 0) {
          py = R;
          _snap();
          break;
        }
        bool hit = false;
        for (int r = 0; r < rows && !hit; r++) {
          for (int c = 0; c < cols; c++) {
            if (grid[r][c] < 0) continue;
            final dx = px - _cx(r, c), dy = py - _cy(r);
            if (dx * dx + dy * dy < (2 * R * 0.88) * (2 * R * 0.88)) {
              hit = true;
              break;
            }
          }
        }
        if (hit) {
          _snap();
          break;
        }
        if (py > H + 20) {
          flying = false;
          break;
        }
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      final dragging = <int>{};
      void setAim(Offset local) {
        final lp = local / s;
        aim = clampD(math.atan2(lp.dy - shooterY, lp.dx - W / 2), -math.pi * 0.92, -math.pi * 0.08);
      }

      return SizedBox(
        width: W * s,
        height: H * s,
        child: MultiTouch(
          // 按下或拖动可瞄准，松手才发射；直接点按 = 朝点击方向发射
          onDown: (id, p) {
            dragging.add(id);
            setState(() => setAim(p));
          },
          onMove: (id, p) {
            if (!dragging.contains(id)) return;
            setState(() => setAim(p));
          },
          onUp: (id, p) {
            if (!dragging.remove(id)) return;
            setAim(p);
            _shoot(Offset(W / 2 + math.cos(aim) * 120, shooterY + math.sin(aim) * 120));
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
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF101728));
    // 顶部边框
    dRect(cv, const Rect.fromLTWH(0, 0, W, 3), const Color(0x3360A5FA));
    // 网格泡泡
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final v = grid[r][c];
        if (v < 0) continue;
        final o = Offset(_cx(r, c), _cy(r));
        dCircle(cv, o, R - 1, const Color(0xFF1E293B));
        dEmoji(cv, widget.cfg.icons[v], o, R * 1.7);
      }
    }
    // 瞄准线
    if (!flying) {
      for (double t = 40; t < 360; t += 30) {
        final x = W / 2 + math.cos(aim) * t, y = shooterY + math.sin(aim) * t;
        if (y < 0) break;
        cv.drawCircle(Offset(x, y), 2.5, pFill(const Color(0x66FFFFFF)));
      }
    }
    // 待发射
    if (flying) {
      dCircle(cv, Offset(px, py), R - 1, const Color(0xFF1E293B));
      dEmoji(cv, widget.cfg.icons[cur], Offset(px, py), R * 1.7);
    } else {
      dCircle(cv, Offset(W / 2, shooterY), R - 1, const Color(0xFF1E293B));
      dEmoji(cv, widget.cfg.icons[cur], Offset(W / 2, shooterY), R * 1.7);
    }
    // 底线
    cv.drawLine(Offset(0, H - 26), Offset(W, H - 26), pStroke(const Color(0x33FFFFFF), 2));
    // 下一个
    dEmoji(cv, widget.cfg.icons[next], const Offset(W - 34, shooterY + 6), 28);
    dText(cv, '下一个', const Offset(W - 34, shooterY - 22), 10, Colors.white38, align: 1);
  }
}

const List<BubbleCfg> kBubbleConfigs = [
  BubbleCfg('bubble', '泡泡龙', ['🔴', '🟡', '🔵', '🟢', '🟣', '🟠']),
  BubbleCfg('bubble_fast', '泡泡龙·极速', ['🍎', '🍋', '🫐', '🍏', '🍇', '🍊'], hint: '初始行数更多，开局压力拉满', startRows: 8),
];

// ============ 连连看 ============
class LianLianKanGame extends ArcadeGame {
  @override
  ArcadeState<LianLianKanGame> createState() => _LLKState();
}

class _LLKState extends ArcadeState<LianLianKanGame> {
  static const int rows = 10, cols = 8;
  static const List<String> icons = ['🍎', '🍌', '🍇', '🍓', '🍊', '🍋', '🍑', '🥝', '🍒', '🥥'];
  final math.Random rnd = math.Random();
  late List<List<int>> g; // -1 空
  int? sr, sc;
  int remain = 0;

  @override
  String get id => 'lianliankan';
  @override
  String get title => '连连看';
  @override
  String get hint => '点击两个相同图案，连通路径拐弯不超过两次即可消除';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    final total = rows * cols;
    final list = <int>[];
    for (int i = 0; i < total; i++) {
      list.add(i % icons.length);
    }
    list.shuffle(rnd);
    g = List.generate(rows, (r) => List.generate(cols, (c) => list[r * cols + c]));
    // 随机发牌可能一开始就没有可消的一对，这里重排到有解为止，避免开局即死局
    int guard = 0;
    while (!_anyMove() && guard++ < 60) {
      list.shuffle(rnd);
      g = List.generate(rows, (r) => List.generate(cols, (c) => list[r * cols + c]));
    }
    sr = null;
    sc = null;
    remain = total;
  }

  bool _empty(int r, int c) => r < 0 || r >= rows || c < 0 || c >= cols || g[r][c] < 0;

  bool _hClear(int r, int c1, int c2) {
    final a = math.min(c1, c2), b = math.max(c1, c2);
    for (int c = a + 1; c < b; c++) {
      if (!_empty(r, c)) return false;
    }
    return true;
  }

  bool _vClear(int c, int r1, int r2) {
    final a = math.min(r1, r2), b = math.max(r1, r2);
    for (int r = a + 1; r < b; r++) {
      if (!_empty(r, c)) return false;
    }
    return true;
  }

  bool _oneTurn(int r1, int c1, int r2, int c2) {
    if (r1 == r2 && _hClear(r1, c1, c2)) return true;
    if (c1 == c2 && _vClear(c1, r1, r2)) return true;
    if (_empty(r1, c2) && _hClear(r1, c1, c2) && _vClear(c2, r1, r2)) return true;
    if (_empty(r2, c1) && _vClear(c1, r1, r2) && _hClear(r2, c1, c2)) return true;
    return false;
  }

  bool _link(int r1, int c1, int r2, int c2) {
    if (_oneTurn(r1, c1, r2, c2)) return true;
    for (int c = -1; c <= cols; c++) {
      if (_empty(r1, c) && _hClear(r1, c1, c) && _oneTurn(r1, c, r2, c2)) return true;
    }
    for (int r = -1; r <= rows; r++) {
      if (_empty(r, c1) && _vClear(c1, r1, r) && _oneTurn(r, c1, r2, c2)) return true;
    }
    return false;
  }

  bool _anyMove() {
    for (int r1 = 0; r1 < rows; r1++) {
      for (int c1 = 0; c1 < cols; c1++) {
        if (g[r1][c1] < 0) continue;
        for (int r2 = r1; r2 < rows; r2++) {
          for (int c2 = 0; c2 < cols; c2++) {
            if (r1 == r2 && c2 <= c1) continue;
            if (g[r2][c2] != g[r1][c1]) continue;
            if (_link(r1, c1, r2, c2)) return true;
          }
        }
      }
    }
    return false;
  }

  void _shuffle() {
    final vals = <int>[];
    for (final row in g) {
      for (final v in row) {
        if (v >= 0) vals.add(v);
      }
    }
    // 洗牌后仍可能无解：最多重洗 60 次，确保洗完一定有可消的一对
    int guard = 0;
    do {
      vals.shuffle(rnd);
      int i = 0;
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (g[r][c] >= 0) g[r][c] = vals[i++];
        }
      }
    } while (vals.length >= 2 && !_anyMove() && guard++ < 60);
  }

  void _tap(int r, int c) {
    if (over || g[r][c] < 0) return;
    setState(() {
      if (sr == null) {
        sr = r;
        sc = c;
        return;
      }
      if (sr == r && sc == c) {
        sr = null;
        return;
      }
      if (g[sr!][sc!] == g[r][c] && _link(sr!, sc!, r, c)) {
        g[sr!][sc!] = -1;
        g[r][c] = -1;
        remain -= 2;
        score += 10;
        sr = null;
        if (remain == 0) {
          win(300);
          return;
        }
        if (!_anyMove()) _shuffle();
      } else {
        sr = r;
        sc = c;
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final cell = math.min(box.maxWidth / (cols + 1), box.maxHeight / rows);
      final size = Size(cell * cols, cell * rows);
      return SizedBox(
        width: size.width,
        height: size.height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final cc = (d.localPosition.dx / cell).floor(), rr = (d.localPosition.dy / cell).floor();
            if (cc < 0 || cc >= cols || rr < 0 || rr >= rows) return;
            _tap(rr, cc);
          },
          child: CustomPaint(
            size: size,
            painter: Painter2((cv, sz) {
              for (int r = 0; r < rows; r++) {
                for (int c2 = 0; c2 < cols; c2++) {
                  final v = g[r][c2];
                  if (v < 0) continue;
                  final rect = Rect.fromLTWH(c2 * cell + 2, r * cell + 2, cell - 4, cell - 4);
                  dRect(cv, rect, const Color(0xFF1F2937), 8);
                  if (sr == r && sc == c2) {
                    cv.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), pStroke(const Color(0xFFFFD54F), 3));
                  }
                  dEmoji(cv, icons[v], rect.center, cell * 0.66);
                }
              }
            }),
          ),
        ),
      );
    });
  }
}

// ============ 倒水排序 ============
class WaterSortGame extends ArcadeGame {
  @override
  ArcadeState<WaterSortGame> createState() => _WaterState();
}

class _WaterState extends ArcadeState<WaterSortGame> {
  static const int cap = 4;
  final math.Random rnd = math.Random();
  late List<List<int>> tubes;
  int nColors = 6;
  int? sel;

  @override
  String get id => 'water_sort';
  @override
  String get title => '倒水排序';
  @override
  String get hint => '点击倒出顶部同色水，倒进同色或空管；每管只剩单一颜色即过关';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    nColors = 6;
    sel = null;
    _deal();
  }

  void _deal() {
    final list = <int>[];
    for (int i = 0; i < nColors; i++) {
      for (int k = 0; k < cap; k++) {
        list.add(i);
      }
    }
    // 随机发牌不一定有解：用带剪枝的 DFS 验证可解性，无解就重新发牌
    int guard = 0;
    do {
      list.shuffle(rnd);
      tubes = List.generate(nColors + 2, (i) => i < nColors ? List<int>.from(list.sublist(i * cap, (i + 1) * cap)) : <int>[]);
    } while ((_solved() || !_solvable(tubes)) && guard++ < 200);
    score = 0;
  }

  /// 判断当前牌面是否可解（DFS + 状态记忆 + 步数预算，避免不可解牌面卡死玩家）。
  static bool _solvable(List<List<int>> start) {
    final seen = <String>{};
    int budget = 40000;
    String key(List<List<int>> t) {
      final parts = [for (final x in t) x.join(',')]..sort();
      return parts.join('|');
    }

    bool dfs(List<List<int>> t) {
      if (--budget < 0) return false;
      bool done = true;
      for (final x in t) {
        if (x.isEmpty) continue;
        if (x.length != cap) {
          done = false;
          break;
        }
        for (final v in x) {
          if (v != x.first) {
            done = false;
            break;
          }
        }
        if (!done) break;
      }
      if (done) return true;
      final k = key(t);
      if (!seen.add(k)) return false;
      for (int i = 0; i < t.length; i++) {
        final from = t[i];
        if (from.isEmpty) continue;
        final color = from.last;
        var run = 0;
        for (int q = from.length - 1; q >= 0 && from[q] == color; q--) {
          run++;
        }
        for (int j = 0; j < t.length; j++) {
          if (i == j) continue;
          final to = t[j];
          if (to.length + run > cap) continue;
          if (to.isNotEmpty && to.last != color) continue;
          // 整管只有一种颜色且目标为空管时，搬过去没有意义
          if (to.isEmpty && run == from.length) continue;
          final nt = [for (final x in t) List<int>.from(x)];
          for (int q = 0; q < run; q++) {
            nt[i].removeLast();
            nt[j].add(color);
          }
          if (dfs(nt)) return true;
        }
      }
      return false;
    }

    return dfs(start);
  }

  bool _solved() {
    for (final t in tubes) {
      if (t.isEmpty) continue;
      if (t.length != cap) return false;
      if (t.any((v) => v != t.first)) return false;
    }
    return true;
  }

  void _tap(int i) {
    if (over) return;
    setState(() {
      if (sel == null) {
        if (tubes[i].isNotEmpty) sel = i;
        return;
      }
      if (sel == i) {
        sel = null;
        return;
      }
      final from = tubes[sel!], to = tubes[i];
      final color = from.last;
      int run = 0;
      for (int k = from.length - 1; k >= 0 && from[k] == color; k--) {
        run++;
      }
      if (to.length + run <= cap && (to.isEmpty || to.last == color)) {
        for (int k = 0; k < run; k++) {
          from.removeLast();
          to.add(color);
        }
        sel = null;
        if (_solved()) {
          score = 100;
          end('排序完成！');
        }
      } else {
        sel = i;
      }
    });
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final perRow = (tubes.length / 2).ceil();
      final tw = math.min(box.maxWidth / perRow, 78.0);
      final th = math.min((box.maxHeight - 20) / 2 / 1.0, 160.0);
      final w = perRow * tw, h = th * 2;
      return SizedBox(
        width: w,
        height: h,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final col = (d.localPosition.dx / tw).floor();
            final row = (d.localPosition.dy / th).floor();
            final idx = row * perRow + col;
            if (idx < 0 || idx >= tubes.length) return;
            _tap(idx);
          },
          child: CustomPaint(
            size: Size(w, h),
            painter: Painter2((cv, sz) {
              for (int i = 0; i < tubes.length; i++) {
                final col = i % perRow, row = i ~/ perRow;
                final cx = col * tw + tw / 2;
                final bottom = row * th + th - 14;
                final tubeW = tw * 0.46;
                final slotH = math.min(26.0, (th - 50) / cap);
                final tubeH = slotH * cap;
                final rect = Rect.fromLTWH(cx - tubeW / 2, bottom - tubeH, tubeW, tubeH);
                // 液体
                final t = tubes[i];
                for (int k = 0; k < t.length; k++) {
                  final hue = (t[k] * 55 + 15) % 360;
                  final c2 = HSLColor.fromAHSL(1, hue.toDouble(), 0.75, 0.55).toColor();
                  final r = Rect.fromLTWH(rect.left + 3, bottom - (k + 1) * slotH + 1, tubeW - 6, slotH - 1);
                  dRect(cv, r, c2, 4);
                }
                // 管壁
                final lift = sel == i ? -14.0 : 0.0;
                final rr = rect.translate(0, lift);
                final p = pStroke(sel == i ? const Color(0xFFFFD54F) : const Color(0x99FFFFFF), 3);
                cv.drawRRect(RRect.fromRectAndCorners(rr.inflate(1), topLeft: const Radius.circular(6), topRight: const Radius.circular(6), bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)), p);
              }
            }),
          ),
        ),
      );
    });
  }
}
