import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// v1.4.0 新增单人游戏 · 第二组（9 款）
// ============================================================

Widget _stage(
  double w,
  double h,
  void Function(Canvas) paint, {
  void Function(int id, Offset p)? onDown,
  void Function(int id, Offset p)? onMove,
  void Function(int id, Offset p)? onUp,
}) {
  return LayoutBuilder(builder: (c, box) {
    final s = math.min(box.maxWidth / w, box.maxHeight / h);
    final cp = CustomPaint(
      size: Size(w * s, h * s),
      painter: Painter2((cv, sz) {
        cv.save();
        cv.scale(s);
        paint(cv);
        cv.restore();
      }),
    );
    return SizedBox(
      width: w * s,
      height: h * s,
      child: onDown == null
          ? cp
          : MultiTouch(
              onDown: (id, p) => onDown(id, p / s),
              onMove: onMove == null ? null : (id, p) => onMove(id, p / s),
              onUp: onUp == null ? null : (id, p) => onUp(id, p / s),
              child: cp,
            ),
    );
  });
}

// ============================================================
// 9. 直升机穿洞
// ============================================================
class CopterGame extends ArcadeGame {
  const CopterGame({super.key});
  @override
  ArcadeState<CopterGame> createState() => _CopterState();
}

class _CopterState extends ArcadeState<CopterGame> {
  static const double W = 360, H = 560, gapH = 152, hx = 92;
  final Set<int> ids = {};
  double y = 280, vy = 0, worldX = 0, t = 0;

  @override
  String get id => 'copter';
  @override
  String get title => '直升机穿洞';
  @override
  String get hint => '按住屏幕上升，松开下降；贴着岩壁就会坠毁，越飞越快';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  double _center(double wx) => 280 + 78 * math.sin(wx / 170) + 44 * math.sin(wx / 71 + 1.3);

  @override
  void reset() {
    ids.clear();
    y = 280;
    vy = 0;
    worldX = 0;
    t = 0;
  }

  @override
  void step() {
    t++;
    final thrust = ids.isNotEmpty;
    vy += thrust ? -0.34 : 0.28;
    vy = clampD(vy, -5.6, 5.6);
    y += vy;
    final sp = 2.0 + math.min(2.3, score * 0.012);
    worldX += sp;
    score = (worldX / 18).floor();
    final c = _center(worldX + hx);
    if (y - 12 < c - gapH / 2 || y + 12 > c + gapH / 2 || y < 8 || y > H - 8) {
      end('撞上岩壁了！');
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) => ids.add(id),
      onUp: (id, p) => ids.remove(id),
    );
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF1E1B4B)));
    for (int i = 0; i < 30; i++) {
      final x = (i * 83.7) % W;
      final yy = (i * 47.3) % H;
      dCircle(cv, Offset(x, yy), 1.1, const Color(0x55E0E7FF));
    }
    // 洞顶
    final ceil = Path()
      ..moveTo(0, 0)
      ..lineTo(W, 0);
    for (double sx = W; sx >= 0; sx -= 6) {
      ceil.lineTo(sx, _center(worldX + sx) - gapH / 2);
    }
    ceil.close();
    cv.drawPath(ceil, pFill(const Color(0xFF78350F)));
    final ceilEdge = Path();
    for (double sx = 0; sx <= W; sx += 6) {
      final yy = _center(worldX + sx) - gapH / 2;
      if (sx == 0) {
        ceilEdge.moveTo(sx, yy);
      } else {
        ceilEdge.lineTo(sx, yy);
      }
    }
    cv.drawPath(ceilEdge, pStroke(const Color(0xFFF59E0B), 3));
    // 洞底
    final floor = Path()
      ..moveTo(0, H)
      ..lineTo(W, H);
    for (double sx = W; sx >= 0; sx -= 6) {
      floor.lineTo(sx, _center(worldX + sx) + gapH / 2);
    }
    floor.close();
    cv.drawPath(floor, pFill(const Color(0xFF78350F)));
    final floorEdge = Path();
    for (double sx = 0; sx <= W; sx += 6) {
      final yy = _center(worldX + sx) + gapH / 2;
      if (sx == 0) {
        floorEdge.moveTo(sx, yy);
      } else {
        floorEdge.lineTo(sx, yy);
      }
    }
    cv.drawPath(floorEdge, pStroke(const Color(0xFFF59E0B), 3));
    // 直升机
    cv.save();
    cv.translate(hx, y);
    cv.rotate(clampD(vy * 0.05, -0.35, 0.35));
    dRect(cv, const Rect.fromLTWH(-22, -11, 42, 22), const Color(0xFFFACC15), 10);
    dRect(cv, const Rect.fromLTWH(-40, -5, 20, 7), const Color(0xFFEAB308), 3);
    dCircle(cv, const Offset(9, -2), 7, const Color(0xFF38BDF8));
    dLine(cv, const Offset(0, -14), const Offset(0, -10), const Color(0xFF334155), 4);
    final rw = 30 + 12 * math.sin(t * 0.9);
    dLine(cv, Offset(-rw, -16), Offset(rw, -16), const Color(0xFFE2E8F0), 3);
    dLine(cv, const Offset(-12, 13), const Offset(12, 13), const Color(0xFF334155), 3);
    dLine(cv, const Offset(-16, 9), const Offset(-12, 13), const Color(0xFF334155), 2.5);
    dLine(cv, const Offset(16, 9), const Offset(12, 13), const Color(0xFF334155), 2.5);
    cv.restore();
    dText(cv, '${score} 米', const Offset(W / 2, 22), 15, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
  }
}

// ============================================================
// 10. 滑雪大冒险
// ============================================================
class _Obs {
  double x, y;
  final int kind; // 0 松树 1 岩石 2 星星
  _Obs(this.x, this.y, this.kind);
}

class SkiGame extends ArcadeGame {
  const SkiGame({super.key});
  @override
  ArcadeState<SkiGame> createState() => _SkiState();
}

class _SkiState extends ArcadeState<SkiGame> {
  static const double W = 360, H = 560, SY = 176;
  final math.Random rnd = math.Random();
  final List<_Obs> obs = [];
  double sx = 180, tx = 180, acc = 0, dist = 0, scrollY = 0;
  int coinStreak = 0;

  @override
  String get id => 'ski';
  @override
  String get title => '滑雪大冒险';
  @override
  String get hint => '左右拖动屏幕控制方向，躲开松树和岩石，顺路吃星星加分';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    obs.clear();
    sx = 180;
    tx = 180;
    acc = 0;
    dist = 0;
    scrollY = 0;
    coinStreak = 0;
  }

  @override
  void step() {
    final sp = 3.2 + math.min(3.8, score * 0.007);
    dist += sp;
    scrollY += sp;
    score = (dist / 12).floor();
    sx += (tx - sx) * 0.22;
    for (final o in obs) {
      o.y += sp;
    }
    acc += sp;
    if (acc >= 132) {
      acc = 0;
      final r = rnd.nextDouble();
      final x = 36 + rnd.nextDouble() * (W - 72);
      if (r < 0.22 && coinStreak < 4) {
        obs.add(_Obs(x, -30, 2));
        coinStreak++;
      } else {
        obs.add(_Obs(x, -30, rnd.nextDouble() < 0.68 ? 0 : 1));
        coinStreak = 0;
      }
    }
    obs.removeWhere((o) => o.y > H + 40);
    for (final o in obs) {
      final dx = (o.x - sx).abs();
      final dy = (o.y - (SY + 6)).abs();
      if (o.kind == 2) {
        if (dx < 22 && dy < 26) {
          o.y = H + 100;
          score += 5;
        }
      } else if (dx < 20 && dy < 26) {
        end(o.kind == 0 ? '撞到松树了！' : '撞到岩石了！');
        return;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    void drag(int id, Offset p) {
      tx = clampD(p.dx, 24, W - 24);
    }

    return _stage(W, H, _paint, onDown: drag, onMove: drag);
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFFE0F2FE), Color(0xFFF8FAFC)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    // 雪道痕迹
    for (int i = 0; i < 12; i++) {
      final yy = (i * 60.0 + scrollY * 0.6) % (H + 60) - 30;
      dLine(cv, Offset(40 + i * 23.0 % 90, yy), Offset(30 + i * 23.0 % 90, yy + 26), const Color(0x22475569), 1.5);
    }
    for (final o in obs) {
      if (o.kind == 2) {
        dEmoji(cv, '⭐', Offset(o.x, o.y), 28);
      } else if (o.kind == 0) {
        dRect(cv, Rect.fromLTWH(o.x - 4, o.y + 8, 8, 18), const Color(0xFF78350F));
        for (int k = 0; k < 3; k++) {
          final p = Path()
            ..moveTo(o.x, o.y - 30 + k * 12)
            ..lineTo(o.x + 18 - k * 3, o.y + k * 12 + 4)
            ..lineTo(o.x - 18 + k * 3, o.y + k * 12 + 4)
            ..close();
          cv.drawPath(p, pFill(Color(0xFF15803D + k * 0x001000)));
        }
        dRect(cv, Rect.fromLTWH(o.x - 10, o.y + 10, 20, 4), const Color(0x55FFFFFF), 2);
      } else {
        dCircle(cv, Offset(o.x, o.y + 6), 17, const Color(0xFF64748B));
        dCircle(cv, Offset(o.x - 4, o.y), 10, const Color(0xFF94A3B8));
        dCircle(cv, Offset(o.x - 5, o.y - 5), 5, const Color(0xFFF8FAFC));
      }
    }
    // 滑雪者
    cv.save();
    cv.translate(sx, SY);
    cv.rotate(clampD((tx - sx) * 0.018, -0.5, 0.5));
    dLine(cv, const Offset(-10, 18), const Offset(24, 22), const Color(0xFF0F172A), 4);
    dLine(cv, const Offset(-10, 24), const Offset(24, 28), const Color(0xFF334155), 4);
    dRect(cv, const Rect.fromLTWH(-8, -8, 16, 24), const Color(0xFFDC2626), 6);
    dCircle(cv, const Offset(0, -16), 8, const Color(0xFFFFE0BD));
    dRect(cv, const Rect.fromLTWH(-9, -25, 18, 7), const Color(0xFF2563EB), 3);
    dRect(cv, const Rect.fromLTWH(-12, -24, 16, 3), const Color(0xFF1D4ED8), 2);
    cv.restore();
    dText(cv, '⛷ ${(dist / 12).floor()} m', const Offset(W / 2, 22), 15, const Color(0xFF0F172A), w: FontWeight.bold, align: 1);
  }
}

// ============================================================
// 11. 三消堆叠
// ============================================================
class _TTile {
  final double x, y;
  final int layer;
  String type;
  bool removed = false;
  _TTile(this.x, this.y, this.layer, this.type);
  Rect get rect => Rect.fromLTWH(x, y, _TTW, _TTH);
}

const double _TTW = 44, _TTH = 52, _TSX = 36, _TSY = 42, _TLS = 11;
const List<String> _TTTypes = ['🍎', '🍇', '🍊', '🍋', '🍉', '🍒', '🍓', '🥝', '⭐', '🍄'];

class TripleTileGame extends ArcadeGame {
  const TripleTileGame({super.key});
  @override
  ArcadeState<TripleTileGame> createState() => _TripleTileState();
}

class _TripleTileState extends ArcadeState<TripleTileGame> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  final List<_TTile> tiles = [];
  final List<_TTile> slot = [];
  int level = 1, shuffles = 3;

  @override
  String get id => 'triple_tile';
  @override
  String get title => '三消堆叠';
  @override
  String get hint => '点击没有被压住的牌放进下方卡槽，凑够三张相同就消除；卡槽 7 格满了就输';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 1;
    shuffles = 3;
    _build();
  }

  void _build() {
    tiles.clear();
    slot.clear();
    const sx = 32.0, sy = 92.0;
    // [起始列, 起始行, 列数, 行数, 层]
    final defs = level.isEven
        ? [
            [0, 0, 8, 4, 0],
            [1, 0, 6, 2, 1],
            [2, 0, 4, 1, 2],
          ]
        : [
            [0, 0, 8, 3, 0],
            [1, 0, 6, 2, 1],
            [2, 0, 3, 2, 2],
          ];
    final pos = <List<double>>[];
    for (final d in defs) {
      for (int r = d[1]; r < d[1] + d[3]; r++) {
        for (int c = d[0]; c < d[0] + d[2]; c++) {
          pos.add([sx + c * _TSX + d[4] * _TLS, sy + r * _TSY + d[4] * _TLS, d[4].toDouble()]);
        }
      }
    }
    final tri = pos.length ~/ 3;
    final types = <String>[];
    for (int i = 0; i < tri; i++) {
      final t = _TTTypes[rnd.nextInt(_TTTypes.length)];
      types.addAll([t, t, t]);
    }
    types.shuffle(rnd);
    for (int i = 0; i < pos.length; i++) {
      tiles.add(_TTile(pos[i][0], pos[i][1], pos[i][2].toInt(), types[i % types.length]));
    }
  }

  bool _free(_TTile t) {
    final r = t.rect;
    for (final o in tiles) {
      if (o.removed || o.layer <= t.layer) continue;
      final ov = r.intersect(o.rect);
      if (ov.width > 3 && ov.height > 3) return false;
    }
    return true;
  }

  void _tap(Offset p) {
    if (over) return;
    if (p.dy > 486 && p.dx > 112 && p.dx < 248) {
      if (shuffles > 0) {
        final rest = tiles.where((t) => !t.removed).toList();
        final types = rest.map((t) => t.type).toList()..shuffle(rnd);
        for (int i = 0; i < rest.length; i++) {
          rest[i].type = types[i];
        }
        shuffles--;
      }
      setState(() {});
      return;
    }
    _TTile? hit;
    for (final t in tiles) {
      if (t.removed) continue;
      if (!t.rect.contains(p)) continue;
      if (hit == null || t.layer > hit.layer) {
        if (_free(t)) hit = t;
      }
    }
    if (hit == null) return;
    final tile = hit;
    tile.removed = true;
    slot.add(tile);
    final same = slot.where((t) => t.type == tile.type).toList();
    if (same.length >= 3) {
      for (final s in same.take(3)) {
        slot.remove(s);
      }
      score += 10;
      setState(() {});
      if (tiles.every((t) => t.removed)) {
        score += 50;
        level++;
        shuffles = 3;
        _build();
        setState(() {});
      }
      return;
    }
    if (slot.length >= 7) {
      setState(() {});
      end('卡槽满了！');
      return;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF0F766E), Color(0xFF115E59)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    dText(cv, '第 $level 关 · 剩余 ${tiles.where((t) => !t.removed).length}', const Offset(W / 2, 30), 15, const Color(0xFFCCFBF1), w: FontWeight.bold, align: 1);
    for (final t in tiles) {
      if (t.removed) continue;
      final blocked = !_free(t);
      final r = t.rect;
      dRect(cv, r.translate(2, 3), const Color(0x55000000), 8);
      dRect(cv, r, blocked ? const Color(0xFF94A3B8) : const Color(0xFFFEF3C7), 8);
      dRect(cv, r.deflate(2.5), blocked ? const Color(0xFFCBD5E1) : const Color(0xFFFFFBEB), 6);
      dEmoji(cv, t.type, r.center + const Offset(0, 1), 23);
    }
    // 卡槽
    dRect(cv, const Rect.fromLTWH(14, 402, 332, 72), const Color(0x660F172A), 16);
    for (int i = 0; i < 7; i++) {
      final r = Rect.fromLTWH(19 + i * 46, 410, 42, 56);
      dRect(cv, r, const Color(0x33FFFFFF), 8);
      if (i < slot.length) {
        dRect(cv, r, const Color(0xFFFEF3C7), 8);
        dEmoji(cv, slot[i].type, r.center, 22);
      }
    }
    // 洗牌按钮
    dRect(cv, Rect.fromLTWH(114, 486, 132, 42), shuffles > 0 ? const Color(0xFF0D9488) : const Color(0xFF334155), 12);
    dText(cv, '🔀 洗牌 ×$shuffles', const Offset(W / 2, 507), 15, Colors.white, w: FontWeight.bold, align: 1);
    dText(cv, '点击可点的牌，三张相同自动消除', const Offset(W / 2, 544), 11, const Color(0x99FFFFFF), align: 1);
  }
}

// ============================================================
// 12. 激光反射
// ============================================================
class LaserGame extends ArcadeGame {
  const LaserGame({super.key});
  @override
  ArcadeState<LaserGame> createState() => _LaserState();
}

class _LaserState extends ArcadeState<LaserGame> {
  static const double W = 360, H = 480, cell = 40, ox = 20, oy = 88;
  static const int n = 8;
  final math.Random rnd = math.Random();
  final Map<int, int> mir = {}; // 0 -> '/'  1 -> '\'
  final Set<int> walls = {};
  final List<int> targets = [];
  List<bool> hits = [];
  final List<Offset> beam = [];
  int emitterRow = 3, level = 1, winT = 0;

  @override
  String get id => 'laser';
  @override
  String get title => '激光反射';
  @override
  String get hint => '点击镜子切换 ／ 和 ＼ 朝向，让红色激光沿路点亮全部黄色靶子';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  Offset _ctr(int c, int r) => Offset(ox + c * cell + cell / 2, oy + r * cell + cell / 2);

  @override
  void reset() {
    level = 1;
    winT = 0;
    _gen();
  }

  List<int> _turn(int m, int dx, int dy) => m == 0 ? [-dy, -dx] : [dy, dx];

  void _gen() {
    mir.clear();
    walls.clear();
    targets.clear();
    final occupied = <int>{};
    int c = 0, r = 1 + rnd.nextInt(6), dx = 1, dy = 0;
    emitterRow = r;
    final path = <int>[];
    final len = 6 + math.min(12, level * 2);
    int turns = 0;
    for (int step = 0; step < len; step++) {
      final nc = c + dx, nr = r + dy;
      if (nc < 0 || nr < 0 || nc >= n || nr >= n) break;
      c = nc;
      r = nr;
      final idx = r * n + c;
      if (path.contains(idx) || occupied.contains(idx)) break;
      path.add(idx);
      occupied.add(idx);
      if (step >= 1 && step < len - 2 && turns < 4 && rnd.nextDouble() < 0.48) {
        final m = rnd.nextInt(2);
        final nd = _turn(m, dx, dy);
        final tc = c + nd[0], tr = r + nd[1];
        if (tc >= 0 && tc < n && tr >= 0 && tr < n) {
          final ti = tr * n + tc;
          if (!path.contains(ti) && !occupied.contains(ti)) {
            mir[idx] = m;
            dx = nd[0];
            dy = nd[1];
            turns++;
          }
        }
      }
    }
    final cand = path.where((i) => !mir.containsKey(i)).toList();
    final nT = math.min(3, cand.length);
    for (int k = 0; k < nT; k++) {
      final i = ((k + 1) * cand.length ~/ (nT + 1)).clamp(0, cand.length - 1);
      final t = cand[i];
      if (!targets.contains(t)) {
        targets.add(t);
        occupied.add(t);
      }
    }
    int guard = 0;
    int decoys = 4 + rnd.nextInt(3);
    while (decoys > 0 && guard++ < 200) {
      final i = rnd.nextInt(n * n);
      if (occupied.contains(i)) continue;
      mir[i] = rnd.nextInt(2);
      occupied.add(i);
      decoys--;
    }
    guard = 0;
    int wallN = 2 + rnd.nextInt(3);
    while (wallN > 0 && guard++ < 200) {
      final i = rnd.nextInt(n * n);
      if (occupied.contains(i)) continue;
      walls.add(i);
      occupied.add(i);
      wallN--;
    }
    int flipped = 0;
    for (final k in mir.keys.toList()) {
      if (rnd.nextDouble() < 0.55) {
        mir[k] = 1 - mir[k]!;
        flipped++;
      }
    }
    if (flipped < 2) {
      final ks = mir.keys.take(2).toList();
      for (final k in ks) {
        mir[k] = 1 - mir[k]!;
      }
    }
    _trace();
  }

  void _trace() {
    beam.clear();
    hits = List.filled(targets.length, false);
    beam.add(Offset(ox - 16, oy + emitterRow * cell + cell / 2));
    int c = 0, r = emitterRow, dx = 1, dy = 0, guard = 0;
    while (guard++ < 300) {
      if (c < 0 || r < 0 || c >= n || r >= n) break;
      final idx = r * n + c;
      if (walls.contains(idx)) {
        beam.add(_ctr(c, r));
        break;
      }
      final ti = targets.indexOf(idx);
      if (ti >= 0) {
        hits[ti] = true;
        beam.add(_ctr(c, r));
        break;
      }
      final m = mir[idx];
      if (m != null) {
        beam.add(_ctr(c, r));
        final nd = _turn(m, dx, dy);
        dx = nd[0];
        dy = nd[1];
      }
      c += dx;
      r += dy;
    }
  }

  @override
  void step() {
    if (winT > 0) {
      winT--;
      if (winT == 0) {
        level++;
        _gen();
      }
      setState(() {});
    }
  }

  void _tap(Offset p) {
    if (winT > 0) return;
    final c = ((p.dx - ox) / cell).floor(), r = ((p.dy - oy) / cell).floor();
    if (c < 0 || r < 0 || c >= n || r >= n) return;
    final idx = r * n + c;
    final m = mir[idx];
    if (m == null) return;
    mir[idx] = 1 - m;
    _trace();
    if (hits.isNotEmpty && hits.every((h) => h)) {
      score += 30;
      winT = 28;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0B1120)));
    dRect(cv, const Rect.fromLTWH(ox, oy, n * cell, n * cell), const Color(0xFF111827), 8);
    for (int i = 0; i <= n; i++) {
      dLine(cv, Offset(ox + i * cell, oy), Offset(ox + i * cell, oy + n * cell), const Color(0x22FFFFFF), 1);
      dLine(cv, Offset(ox, oy + i * cell), Offset(ox + n * cell, oy + i * cell), const Color(0x22FFFFFF), 1);
    }
    // 发射器
    final ey = oy + emitterRow * cell + cell / 2;
    dRect(cv, Rect.fromLTWH(6, ey - 12, 20, 24), const Color(0xFFEF4444), 5);
    dText(cv, '▶', Offset(16, ey), 14, Colors.white, align: 1, w: FontWeight.bold);
    // 墙
    for (final w in walls) {
      final c = w % n, r = w ~/ n;
      dRect(cv, Rect.fromLTWH(ox + c * cell + 3, oy + r * cell + 3, cell - 6, cell - 6), const Color(0xFF475569), 5);
      dRect(cv, Rect.fromLTWH(ox + c * cell + 6, oy + r * cell + 6, cell - 12, 5), const Color(0xFF64748B), 2);
    }
    // 靶子
    for (int i = 0; i < targets.length; i++) {
      final c = targets[i] % n, r = targets[i] ~/ n;
      final p = _ctr(c, r);
      final on = hits.isNotEmpty && i < hits.length && hits[i];
      final path = Path()
        ..moveTo(p.dx, p.dy - 14)
        ..lineTo(p.dx + 14, p.dy)
        ..lineTo(p.dx, p.dy + 14)
        ..lineTo(p.dx - 14, p.dy)
        ..close();
      cv.drawPath(path, on ? pFill(const Color(0xFFFDE047)) : pStroke(const Color(0xFFF59E0B), 3));
      dCircle(cv, p, 4, on ? const Color(0xFFB45309) : const Color(0x66F59E0B));
    }
    // 镜子
    for (final e in mir.entries) {
      final c = e.key % n, r = e.key ~/ n;
      final x = ox + c * cell, y = oy + r * cell;
      dRect(cv, Rect.fromLTWH(x + 5, y + 5, cell - 10, cell - 10), const Color(0xFF1E293B), 6);
      final a = e.value == 0 ? Offset(x + cell - 7, y + 7) : Offset(x + 7, y + 7);
      final b = e.value == 0 ? Offset(x + 7, y + cell - 7) : Offset(x + cell - 7, y + cell - 7);
      dLine(cv, a, b, const Color(0xFF67E8F9), 5);
      dLine(cv, a, b, const Color(0xFFE0F2FE), 1.5);
    }
    // 光束
    if (beam.length >= 2) {
      final path = Path()..moveTo(beam[0].dx, beam[0].dy);
      for (int i = 1; i < beam.length; i++) {
        path.lineTo(beam[i].dx, beam[i].dy);
      }
      cv.drawPath(path, pStroke(const Color(0x55EF4444), 8));
      cv.drawPath(path, pStroke(const Color(0xFFFF6B6B), 3));
      cv.drawPath(path, pStroke(const Color(0xFFFFFFB3), 1.2));
    }
    dText(cv, '第 $level 关', const Offset(14, 30), 16, const Color(0xFFE2E8F0), w: FontWeight.bold);
    dText(cv, '点亮 ${hits.where((h) => h).length}/${targets.length} 个靶子', const Offset(W - 14, 30), 14, const Color(0xFFFDE047), align: 2);
    dText(cv, '点击镜子旋转', const Offset(W / 2, 60), 12, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 13. 瓶子翻转
// ============================================================
class BottleFlipGame extends ArcadeGame {
  const BottleFlipGame({super.key});
  @override
  ArcadeState<BottleFlipGame> createState() => _BottleFlipState();
}

class _BottleFlipState extends ArcadeState<BottleFlipGame> {
  static const double W = 360, H = 560, GY = 420, g = 0.45;
  final math.Random rnd = math.Random();
  final List<List<double>> plats = [];
  double camX = 0, bx = 85, by = GY - 36, power = 0, pdir = 1, rot = 0;
  double startY = 0, vyT = 0, vxT = 0, rotSp = 0, flyT = 0, T = 0;
  int phase = 0, downT = 0;

  @override
  String get id => 'bottle_flip';
  @override
  String get title => '瓶子翻转';
  @override
  String get hint => '按住蓄力，在绿色区域松手，瓶子翻一圈稳稳落在下一张桌子上';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    plats
      ..clear()
      ..add([40, 90])
      ..add([196, 76]);
    camX = 0;
    bx = 85;
    by = GY - 36;
    power = 0;
    pdir = 1;
    rot = 0;
    phase = 0;
    flyT = 0;
  }

  double _flightTime(double p) => 2 * (11 + 6 * p) / g;
  double _rotSpeed(double p) => 0.15 + 0.11 * p;

  bool _inZone(double p) {
    final f = _rotSpeed(p) * _flightTime(p);
    final k = (f / (2 * math.pi)).round();
    return (f - k * 2 * math.pi).abs() < 0.55;
  }

  @override
  void step() {
    if (phase == 0 || phase == 1) {
      power += pdir * 0.0055;
      if (power >= 1) {
        power = 1;
        pdir = -1;
      }
      if (power <= 0) {
        power = 0;
        pdir = 1;
      }
    } else if (phase == 2) {
      flyT++;
      bx += vxT;
      by = startY + vyT * flyT + 0.5 * g * flyT * flyT;
      rot += rotSp;
      if (flyT >= T) {
        final k = (rot / (2 * math.pi)).round();
        final ok = (rot - k * 2 * math.pi).abs() < 0.55;
        if (ok) {
          score += 1;
          plats.removeAt(0);
          final lastX = plats[0][0] + plats[0][1];
          final gap = 36 + rnd.nextDouble() * 66;
          final w = 58 + rnd.nextDouble() * 48;
          plats.add([lastX + gap, w]);
          bx = plats[0][0] + plats[0][1] / 2;
          by = GY - 36;
          rot = 0;
          power = 0;
          pdir = 1;
          phase = 0;
        } else {
          phase = 3;
          downT = 0;
        }
      }
    } else if (phase == 3) {
      downT++;
      rot += 0.07;
      if (downT > 40) {
        end('瓶子倒了！');
        return;
      }
    }
    final target = plats[0][0] - 30;
    camX += (target - camX) * 0.14;
    setState(() {});
  }

  void _launch() {
    vyT = -(11 + power * 6);
    T = -2 * vyT / g;
    rotSp = _rotSpeed(power);
    vxT = (plats[1][0] + plats[1][1] / 2 - bx) / T;
    startY = by;
    flyT = 0;
    phase = 2;
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (phase == 0) {
        phase = 1;
        setState(() {});
      }
    }, onUp: (id, p) {
      if (phase == 1) {
        _launch();
        setState(() {});
      }
    });
  }

  void _paint(Canvas cv) {
    final bg = LinearGradient(
      colors: const [Color(0xFF1E1B4B), Color(0xFF312E81)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = bg.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 9; i++) {
      dRect(cv, Rect.fromLTWH(i * 42.0, 0, 20, GY), const Color(0x0AFFFFFF));
    }
    cv.save();
    cv.translate(-camX, 0);
    for (final p in plats) {
      dRect(cv, Rect.fromLTWH(p[0], GY, p[1], H - GY), const Color(0xFF92400E), 6);
      dRect(cv, Rect.fromLTWH(p[0], GY, p[1], 12), const Color(0xFFFBBF24), 4);
      dRect(cv, Rect.fromLTWH(p[0] + 6, GY + 30, p[1] - 12, 3), const Color(0x33FFFFFF));
    }
    // 瓶子
    cv.save();
    cv.translate(bx, by);
    cv.rotate(rot);
    dRect(cv, const Rect.fromLTWH(-10, -12, 20, 48), const Color(0xFF14B8A6), 7);
    dRect(cv, const Rect.fromLTWH(-5, -30, 10, 20), const Color(0xFF2DD4BF), 3);
    dRect(cv, const Rect.fromLTWH(-6, -38, 12, 9), const Color(0xFFFBBF24), 3);
    dRect(cv, const Rect.fromLTWH(-10, 2, 20, 16), const Color(0xFFF0FDFA), 2);
    dRect(cv, const Rect.fromLTWH(-7, -8, 3, 40), const Color(0x55FFFFFF), 2);
    cv.restore();
    cv.restore();
    // 蓄力条
    dRect(cv, const Rect.fromLTWH(30, H - 54, W - 60, 18), const Color(0x66000000), 9);
    for (double p = 0; p <= 1.0001; p += 0.01) {
      if (_inZone(p)) {
        dRect(cv, Rect.fromLTWH(30 + (W - 60) * p, H - 54, (W - 60) * 0.01 + 1, 18),
            (phase == 0 || phase == 1) ? const Color(0xFF22C55E) : const Color(0xFF14532D));
      }
    }
    dRect(cv, Rect.fromLTWH(30 + (W - 60) * power - 2, H - 60, 4, 30), Colors.white, 2);
    dText(cv, phase == 0 ? '按住蓄力，绿区松手' : (phase == 1 ? '松手抛！' : ''), const Offset(W / 2, H - 22), 13, const Color(0xFFE0E7FF), align: 1);
  }
}

// ============================================================
// 14. 颜色切换
// ============================================================
class _CBar {
  double y;
  final Color c;
  bool scored = false;
  _CBar(this.y, this.c);
}

const List<Color> _kCSColors = [Color(0xFFEF4444), Color(0xFFFACC15), Color(0xFF3B82F6), Color(0xFFA855F7)];

class ColorSwitchGame extends ArcadeGame {
  const ColorSwitchGame({super.key});
  @override
  ArcadeState<ColorSwitchGame> createState() => _ColorSwitchState();
}

class _ColorSwitchState extends ArcadeState<ColorSwitchGame> {
  static const double W = 360, H = 560, BY = 210;
  final math.Random rnd = math.Random();
  final List<_CBar> bars = [];
  int ci = 0, t = 0, lastC = -1;
  double acc = 0;

  @override
  String get id => 'color_switch';
  @override
  String get title => '颜色切换';
  @override
  String get hint => '点击屏幕切换小球颜色，颜色和横条一致才能穿过去，撞色就结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    bars.clear();
    ci = 0;
    t = 0;
    lastC = -1;
    acc = 0;
  }

  @override
  void step() {
    t++;
    final sp = 2.3 + math.min(2.2, score * 0.035);
    for (final b in bars) {
      b.y += sp;
      if (!b.scored && b.y >= BY) {
        b.scored = true;
        if (b.c != _kCSColors[ci]) {
          end('颜色不匹配，撞上去了！');
          return;
        }
        score += 1;
      }
    }
    bars.removeWhere((b) => b.y > H + 30);
    acc += sp;
    if (acc >= 205) {
      acc = 0;
      int c = rnd.nextInt(4);
      if (c == lastC) c = (c + 1) % 4;
      lastC = c;
      bars.add(_CBar(-20, _kCSColors[c]));
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      ci = (ci + 1) % 4;
      setState(() {});
    });
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF0F172A), Color(0xFF1E1B4B)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 24; i++) {
      dCircle(cv, Offset((i * 91.3) % W, (i * 57.7) % H), 1.1, const Color(0x44FFFFFF));
    }
    for (final b in bars) {
      final y = b.y - 9;
      dRect(cv, Rect.fromLTWH(0, y, W, 18), b.c, 6);
      dRect(cv, Rect.fromLTWH(0, y + 2, W, 4), const Color(0x33FFFFFF), 2);
      for (double x = 20; x < W; x += 44) {
        dCircle(cv, Offset(x, b.y), 4, const Color(0x55000000));
      }
    }
    final by = BY + 4 * math.sin(t * 0.07);
    dCircle(cv, const Offset(180, BY - 40), 0, Colors.transparent);
    dCircle(cv, Offset(180, by), 16, _kCSColors[ci]);
    dCircle(cv, Offset(174, by - 5), 5, const Color(0x66FFFFFF));
    dCircle(cv, Offset(180, by), 22, const Color(0x22000000));
    dCircle(cv, Offset(180, by), 15, _kCSColors[ci]);
    dCircle(cv, Offset(174, by - 5), 4.5, const Color(0x77FFFFFF));
    dCircle(cv, Offset(186, by - 2), 2.2, const Color(0xCC111827));
    dCircle(cv, Offset(176, by - 2), 2.2, const Color(0xCC111827));
    // 颜色指示
    for (int i = 0; i < 4; i++) {
      final c = Offset(140 + i * 27.0, 36);
      dCircle(cv, c, i == ci ? 11 : 8, _kCSColors[i]);
      if (i == ci) {
        cv.drawCircle(c, 13, pStroke(Colors.white, 2));
      }
    }
    dText(cv, '点击切换颜色', const Offset(W / 2, 66), 12, const Color(0x99E2E8F0), align: 1);
  }
}

// ============================================================
// 15. 螺旋跳跃
// ============================================================
class _HLayer {
  final double y;
  final int seq; // 稳定编号：层被移除后缺口相位不会跟着下标一起跳变
  int cracks;
  bool passed;
  _HLayer(this.y, this.seq) : cracks = 0, passed = false;
}

class HelixJumpGame extends ArcadeGame {
  const HelixJumpGame({super.key});
  @override
  ArcadeState<HelixJumpGame> createState() => _HelixState();
}

class _HelixState extends ArcadeState<HelixJumpGame> {
  static const double W = 360, H = 560, ballX = 180, towerL = 90, towerR = 270, gapW = 104;
  final math.Random rnd = math.Random();
  final List<_HLayer> layers = [];
  double ballY = 70, vy = 0, camY = 0, lastY = 0, t = 0;
  bool started = false;
  int _seq = 0;

  @override
  String get id => 'helix_jump';
  @override
  String get title => '螺旋跳跃';
  @override
  String get hint => '小球自动下落，看准每层缺口穿过去；撞在平台上会反弹并让它开裂，裂三次就碎';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  double _gapC(_HLayer l) => 180 + math.sin(t * 0.021 + l.seq * 0.75) * 92;

  @override
  void reset() {
    layers.clear();
    ballY = 70;
    vy = 0;
    camY = 0;
    t = 0;
    started = false;
    lastY = 250;
    _seq = 0;
    _genUpTo(900);
  }

  void _genUpTo(double y) {
    while (lastY < y) {
      layers.add(_HLayer(lastY, _seq++));
      lastY += 116;
    }
  }

  @override
  void step() {
    t++;
    if (!started) {
      started = true;
    }
    vy = math.min(14, vy + 0.62);
    final prev = ballY;
    ballY += vy;
    for (final l in layers) {
      if (l.passed) continue;
      if (prev + 11 <= l.y && ballY + 11 >= l.y) {
        if ((ballX - _gapC(l)).abs() < gapW / 2 - 10) {
          l.passed = true;
          score += 1;
          vy = math.max(vy, 6.5);
        } else {
          ballY = l.y - 11;
          vy = -6.4;
          l.cracks++;
          if (l.cracks >= 3) {
            end('平台碎了！');
            return;
          }
        }
      }
    }
    if (ballY - 300 > camY) camY = ballY - 300;
    _genUpTo(camY + 760);
    layers.removeWhere((l) => l.y < camY - 80);
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint);
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF0C4A6E), Color(0xFF082F49)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    // 塔身
    dRect(cv, Rect.fromLTWH(towerL, 0, towerR - towerL, H), const Color(0xFF1E293B));
    for (double yy = -(camY % 60); yy < H; yy += 60) {
      dRect(cv, Rect.fromLTWH(towerL, yy, towerR - towerL, 3), const Color(0x22FFFFFF));
    }
    for (final l in layers) {
      final y = l.y - camY;
      if (y < -40 || y > H + 40) continue;
      final gc = _gapC(l);
      final gl = gc - gapW / 2, gr = gc + gapW / 2;
      final col = l.cracks == 0
          ? const Color(0xFF22C55E)
          : (l.cracks == 1 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));
      if (gl > towerL) dRect(cv, Rect.fromLTWH(towerL, y - 9, gl - towerL, 18), col, 6);
      if (gr < towerR) dRect(cv, Rect.fromLTWH(gr, y - 9, towerR - gr, 18), col, 6);
      dRect(cv, Rect.fromLTWH(towerL, y - 9, (gl - towerL).clamp(0, 999), 5), const Color(0x44FFFFFF), 3);
      if (l.cracks > 0) {
        dLine(cv, Offset(towerL + 6, y - 6), Offset(towerL + 14, y + 6), const Color(0x88000000), 2);
        dLine(cv, Offset(towerR - 8, y - 5), Offset(towerR - 18, y + 7), const Color(0x88000000), 2);
      }
    }
    // 小球
    final by = ballY - camY;
    dCircle(cv, Offset(ballX, by), 13, const Color(0xFFFACC15));
    dCircle(cv, Offset(ballX - 4, by - 4), 4, const Color(0x88FFFFFF));
    dCircle(cv, Offset(ballX - 4, by), 2, const Color(0xFF1F2937));
    dCircle(cv, Offset(ballX + 4, by), 2, const Color(0xFF1F2937));
    dText(cv, '深度 ${(ballY / 40).floor()}', const Offset(W / 2, 24), 15, const Color(0xFFE0F2FE), w: FontWeight.bold, align: 1);
  }
}

// ============================================================
// 16. 点球大战
// ============================================================
class PenaltyGame extends ArcadeGame {
  const PenaltyGame({super.key});
  @override
  ArcadeState<PenaltyGame> createState() => _PenaltyState();
}

class _PenaltyState extends ArcadeState<PenaltyGame> {
  static const double W = 360, H = 560, GL = 56, GR = 304, GT = 58, GB = 198;
  final math.Random rnd = math.Random();
  double kx = 180, kdive = 180, tx = 180, ty = 140;
  int phase = 0, t = 0, flyT = 0, resT = 0, shots = 0, goals = 0, misses = 0;
  bool saved = false;
  String msg = '';

  @override
  String get id => 'penalty';
  @override
  String get title => '点球大战';
  @override
  String get hint => '点击球门内的任意位置射门，守门员会随机扑救；每轮 5 球，罚丢 3 个就结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    kx = 180;
    kdive = 180;
    phase = 0;
    t = 0;
    shots = 0;
    goals = 0;
    misses = 0;
    msg = '';
  }

  @override
  void step() {
    t++;
    if (phase == 0) {
      kx = 180 + math.sin(t * 0.042) * 78;
    } else if (phase == 1) {
      flyT++;
      kx += clampD(kdive - kx, -7.5, 7.5);
      if (flyT >= 30) {
        saved = (kx - tx).abs() < 36;
        if (saved) {
          misses++;
          msg = '被扑出了！';
        } else {
          goals++;
          score += 10;
          msg = '好球，进了！';
        }
        shots++;
        if (misses >= 3) {
          end('罚丢了 3 个点球！');
          return;
        }
        phase = 2;
        resT = 42;
      }
    } else if (phase == 2) {
      resT--;
      if (resT <= 0) {
        if (shots >= 5) {
          if (goals >= 4) {
            score += 20;
            msg = '本轮大胜 +20！';
          } else {
            msg = '本轮结束';
          }
          shots = 0;
          goals = 0;
          misses = 0;
        } else {
          msg = '';
        }
        phase = 0;
        t = 0;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      if (phase != 0) return;
      tx = clampD(p.dx, GL + 12, GR - 12);
      ty = clampD(p.dy, GT + 12, GB - 8);
      final guess = rnd.nextBool() ? tx : (tx < 180 ? 240 + rnd.nextDouble() * 40 : 120 - rnd.nextDouble() * 40);
      kdive = clampD(guess, GL + 14, GR - 14);
      phase = 1;
      flyT = 0;
      saved = false;
      setState(() {});
    });
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF166534), Color(0xFF15803D)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int i = 0; i < 8; i++) {
      dRect(cv, Rect.fromLTWH(0, 210.0 + i * 46, W, 23), const Color(0x0AFFFFFF));
    }
    // 禁区线
    cv.drawCircle(const Offset(180, 430), 130, pStroke(const Color(0x88FFFFFF), 2));
    dLine(cv, const Offset(0, 430), const Offset(W, 430), const Color(0x66FFFFFF), 2);
    // 球门
    dRect(cv, const Rect.fromLTWH(GL - 8, GT - 6, GR - GL + 16, 12), Colors.white, 3);
    dRect(cv, const Rect.fromLTWH(GL - 8, GT - 6, 8, GB - GT + 6), Colors.white, 3);
    dRect(cv, const Rect.fromLTWH(GR, GT - 6, 8, GB - GT + 6), Colors.white, 3);
    for (double x = GL; x <= GR; x += 16) {
      dLine(cv, Offset(x, GT), Offset(x, GB), const Color(0x33FFFFFF), 1);
    }
    for (double y = GT; y <= GB; y += 16) {
      dLine(cv, Offset(GL, y), Offset(GR, y), const Color(0x33FFFFFF), 1);
    }
    // 守门员
    final ky = 188.0;
    dRect(cv, Rect.fromLTWH(kx - 15, ky - 34, 30, 38), const Color(0xFFF97316), 8);
    dCircle(cv, Offset(kx, ky - 44), 10, const Color(0xFFFFD7B0));
    dCircle(cv, Offset(kx - 3.5, ky - 45), 1.6, Colors.black);
    dCircle(cv, Offset(kx + 3.5, ky - 45), 1.6, Colors.black);
    dCircle(cv, Offset(kx - 21, ky - 22), 6.5, const Color(0xFF22C55E));
    dCircle(cv, Offset(kx + 21, ky - 22), 6.5, const Color(0xFF22C55E));
    dRect(cv, Rect.fromLTWH(kx - 15, ky - 2, 12, 6), const Color(0xFF1F2937), 2);
    dRect(cv, Rect.fromLTWH(kx + 3, ky - 2, 12, 6), const Color(0xFF1F2937), 2);
    // 球
    Offset bp;
    double br;
    if (phase == 0) {
      bp = const Offset(180, 432);
      br = 15;
    } else {
      final f = (flyT / 30).clamp(0.0, 1.0);
      bp = Offset(180 + (tx - 180) * f, 432 + (ty - 432) * f - math.sin(f * math.pi) * 16);
      br = 15 - 6 * f;
    }
    dCircle(cv, bp, br, Colors.white);
    dCircle(cv, bp, br * 0.42, const Color(0xFF1F2937));
    for (int i = 0; i < 5; i++) {
      final a = i * math.pi * 2 / 5;
      dCircle(cv, bp + Offset(math.cos(a), math.sin(a)) * br * 0.62, br * 0.14, const Color(0xFF111827));
    }
    // HUD
    dText(cv, '进球 $goals', const Offset(14, 24), 15, const Color(0xFFFEF08A), w: FontWeight.bold);
    dText(cv, '罚丢 $misses/3', const Offset(W - 14, 24), 15, const Color(0xFFFECACA), w: FontWeight.bold, align: 2);
    dText(cv, '第 ${(shots % 5) + 1} 球', const Offset(W / 2, 24), 14, const Color(0xFFFFFFFF), align: 1);
    if (msg.isNotEmpty) {
      dText(cv, msg, const Offset(W / 2, 286), 22, const Color(0xFFFEF9C3), w: FontWeight.bold, align: 1);
    }
    if (phase == 0) dText(cv, '点击球门内位置射门', const Offset(W / 2, 500), 13, const Color(0xCCFFFFFF), align: 1);
  }
}

// ============================================================
// 17. 台球
// ============================================================
class _PBall {
  double x, y, vx = 0, vy = 0;
  final int num;
  final Color c;
  bool inPlay = true;
  _PBall(this.x, this.y, this.num, this.c);
}

const double _PL = 26, _PR = 314, _PT = 90, _PB = 474, _PBR = 9;
const List<Color> _kPoolColors = [
  Color(0xFFFACC15), Color(0xFF2563EB), Color(0xFFDC2626), Color(0xFF7C3AED), Color(0xFFF97316),
  Color(0xFF16A34A), Color(0xFF991B1B), Color(0xFF111827), Color(0xFFFACC15), Color(0xFF2563EB),
  Color(0xFFDC2626), Color(0xFF7C3AED), Color(0xFFF97316), Color(0xFF16A34A), Color(0xFF991B1B),
];

class PoolGame extends ArcadeGame {
  const PoolGame({super.key});
  @override
  ArcadeState<PoolGame> createState() => _PoolState();
}

class _PoolState extends ArcadeState<PoolGame> {
  static const double W = 340, H = 560;
  final math.Random rnd = math.Random();
  final List<_PBall> balls = [];
  final List<Offset> pockets = const [
    Offset(_PL, _PT),
    Offset(170, _PT - 2),
    Offset(_PR, _PT),
    Offset(_PL, _PB),
    Offset(170, _PB + 2),
    Offset(_PR, _PB),
  ];
  int potted = 0, dragId = -1;
  Offset dragO = Offset.zero, dragP = Offset.zero;

  @override
  String get id => 'pool';
  @override
  String get title => '台球';
  @override
  String get hint => '向后拖动屏幕像拉弓一样蓄力，松手击打白球，把 15 颗彩球全部打进袋';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    _rack();
  }

  void _rack() {
    balls.clear();
    potted = 0;
    dragId = -1;
    balls.add(_PBall(170, 372, 0, Colors.white));
    int num = 1;
    for (int row = 0; row < 5; row++) {
      for (int i = 0; i <= row; i++) {
        final x = 170 + (i - row / 2) * 19.0;
        final y = 152 + row * 17.0;
        balls.add(_PBall(x, y, num, _kPoolColors[(num - 1) % 15]));
        num++;
      }
    }
  }

  _PBall get _cue => balls.firstWhere((b) => b.num == 0, orElse: () => _PBall(170, 372, 0, Colors.white));

  @override
  void step() {
    for (int s = 0; s < 2; s++) {
      for (final b in balls) {
        if (!b.inPlay) continue;
        b.x += b.vx * 0.5;
        b.y += b.vy * 0.5;
        b.vx *= 0.997;
        b.vy *= 0.997;
        if (b.vx.abs() < 0.02) b.vx = 0;
        if (b.vy.abs() < 0.02) b.vy = 0;
        if (b.x < _PL + _PBR) {
          b.x = _PL + _PBR;
          b.vx = b.vx.abs() * 0.92;
        }
        if (b.x > _PR - _PBR) {
          b.x = _PR - _PBR;
          b.vx = -b.vx.abs() * 0.92;
        }
        if (b.y < _PT + _PBR) {
          b.y = _PT + _PBR;
          b.vy = b.vy.abs() * 0.92;
        }
        if (b.y > _PB - _PBR) {
          b.y = _PB - _PBR;
          b.vy = -b.vy.abs() * 0.92;
        }
      }
      // 袋口
      for (final b in balls) {
        if (!b.inPlay) continue;
        bool inPot = false;
        for (final p in pockets) {
          if ((b.x - p.dx).abs() < 14 && (b.y - p.dy).abs() < 14) inPot = true;
        }
        if (inPot) {
          b.vx = 0;
          b.vy = 0;
          if (b.num == 0) {
            b.x = 170;
            b.y = 372;
          } else {
            b.inPlay = false;
            potted++;
            score += 10;
          }
        }
      }
      // 球球碰撞
      for (int i = 0; i < balls.length; i++) {
        final a = balls[i];
        if (!a.inPlay) continue;
        for (int j = i + 1; j < balls.length; j++) {
          final b = balls[j];
          if (!b.inPlay) continue;
          final dx = b.x - a.x, dy = b.y - a.y;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d <= 0.001 || d >= _PBR * 2) continue;
          final nx = dx / d, ny = dy / d;
          final push = (_PBR * 2 - d) / 2;
          a.x -= nx * push;
          a.y -= ny * push;
          b.x += nx * push;
          b.y += ny * push;
          final p = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny;
          if (p < 0) {
            a.vx += p * nx * 0.96;
            a.vy += p * ny * 0.96;
            b.vx -= p * nx * 0.96;
            b.vy -= p * ny * 0.96;
          }
        }
      }
    }
    if (balls.where((b) => b.num != 0 && b.inPlay).isEmpty) {
      score += 50;
      _rack();
    }
    setState(() {});
  }

  void _shoot() {
    final v = (dragO - dragP) * 0.09;
    if (v.distance < 0.8) return;
    final sp = math.min(11.0, v.distance);
    final dir = v / v.distance;
    final c = _cue;
    c.x = clampD(c.x, _PL + 12, _PR - 12);
    c.y = clampD(c.y, _PT + 12, _PB - 12);
    c.vx = dir.dx * sp;
    c.vy = dir.dy * sp;
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) {
        dragId = id;
        dragO = p;
        dragP = p;
      },
      onMove: (id, p) {
        if (id == dragId) dragP = p;
      },
      onUp: (id, p) {
        if (id != dragId) return;
        dragId = -1;
        dragP = p;
        _shoot();
        dragO = Offset.zero;
        dragP = Offset.zero;
      },
    );
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF1C1917)));
    dRect(cv, const Rect.fromLTWH(8, 72, W - 16, 424), const Color(0xFF78350F), 18);
    dRect(cv, const Rect.fromLTWH(16, 80, W - 32, 408), const Color(0xFFB45309), 12);
    dRect(cv, const Rect.fromLTWH(_PL, _PT, _PR - _PL, _PB - _PT), const Color(0xFF15803D), 4);
    dRect(cv, const Rect.fromLTWH(_PL, _PT, _PR - _PL, 2), const Color(0x33FFFFFF));
    for (final p in pockets) {
      dCircle(cv, p, 12, const Color(0xFF0C0A09));
    }
    // 开球点
    dCircle(cv, const Offset(170, 372), 2, const Color(0x66FFFFFF));
    for (final b in balls) {
      if (!b.inPlay) continue;
      dCircle(cv, Offset(b.x + 1.5, b.y + 2), _PBR, const Color(0x55000000));
      dCircle(cv, Offset(b.x, b.y), _PBR, b.c);
      if (b.num != 0 && b.num != 8) {
        dCircle(cv, Offset(b.x, b.y), _PBR * 0.55, Colors.white);
        dText(cv, '${b.num}', Offset(b.x, b.y), 7.5, const Color(0xFF111827), w: FontWeight.bold, align: 1);
      } else if (b.num == 8) {
        dCircle(cv, Offset(b.x, b.y), 3, const Color(0x66FFFFFF));
      }
      dCircle(cv, Offset(b.x - 3, b.y - 3), 2, const Color(0x88FFFFFF));
    }
    // 瞄准线
    if (dragId >= 0) {
      final c = _cue;
      final v = (dragO - dragP) * 0.09;
      final sp = math.min(11.0, v.distance);
      if (v.distance > 0.8) {
        final dir = v / v.distance;
        final end = Offset(c.x + dir.dx * (20 + sp * 12), c.y + dir.dy * (20 + sp * 12));
        _dash(cv, Offset(c.x, c.y), end, sp);
        dLine(cv, dragO, dragP, const Color(0x55FFFFFF), 2);
      }
    }
    dText(cv, '已进球 $potted/15', const Offset(W / 2, 40), 16, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
  }

  void _dash(Canvas cv, Offset a, Offset b, double sp) {
    final total = (b - a).distance;
    if (total < 1) return;
    final dir = (b - a) / total;
    for (double d = 0; d < total; d += 12) {
      dLine(cv, a + dir * d, a + dir * (d + 6).clamp(0, total), Color.fromRGBO(255, 255, 255, 0.35 + 0.5 * (sp / 11)), 2.5);
    }
  }
}
