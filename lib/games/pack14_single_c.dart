import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// ============================================================
// v1.4.0 新增单人游戏 · 第三组（9 款）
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
// 18. 塔防
// ============================================================
class _TDEnemy {
  double t, hp;
  final double maxHp, sp;
  _TDEnemy(this.t, this.hp, this.sp) : maxHp = hp;
}

class _TDBullet {
  double x, y;
  final _TDEnemy target;
  final double dmg;
  _TDBullet(this.x, this.y, this.target, this.dmg);
}

class _TDTower {
  final double x, y;
  int level = 0, cd = 0;
  double ang = 0;
  _TDTower(this.x, this.y);
}

class TowerDefenseGame extends ArcadeGame {
  const TowerDefenseGame({super.key});
  @override
  ArcadeState<TowerDefenseGame> createState() => _TDState();
}

class _TDState extends ArcadeState<TowerDefenseGame> {
  static const double W = 360, H = 560;
  static const List<List<double>> way = [
    [-20, 90],
    [80, 90],
    [80, 260],
    [200, 260],
    [200, 120],
    [320, 120],
    [320, 420],
    [380, 420],
  ];
  final math.Random rnd = math.Random();
  final List<double> segLen = [];
  double totalLen = 1;
  final List<_TDTower> towers = [
    _TDTower(150, 170),
    _TDTower(150, 345),
    _TDTower(268, 210),
    _TDTower(56, 400),
    _TDTower(248, 490),
    _TDTower(136, 500),
  ];
  final List<_TDEnemy> enemies = [];
  final List<_TDBullet> bullets = [];
  int gold = 160, lives = 3, wave = 1, spawnLeft = 4, spawnTimer = 30;

  @override
  String get id => 'tower_defense';
  @override
  String get title => '塔防';
  @override
  String get hint => '点击草坪上的空位建塔（50 金），再点已建的塔可升级；别让敌人走到终点';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    for (final t in towers) {
      t.level = 0;
      t.cd = 0;
      t.ang = 0;
    }
    enemies.clear();
    bullets.clear();
    gold = 160;
    lives = 3;
    wave = 1;
    spawnLeft = 4;
    spawnTimer = 30;
    segLen.clear();
    totalLen = 0;
    for (int i = 0; i < way.length - 1; i++) {
      final d = math.sqrt(math.pow(way[i + 1][0] - way[i][0], 2) + math.pow(way[i + 1][1] - way[i][1], 2)).toDouble();
      segLen.add(d);
      totalLen += d;
    }
  }

  Offset _pos(double d) {
    double left = d;
    for (int i = 0; i < segLen.length; i++) {
      if (left <= segLen[i]) {
        final k = segLen[i] <= 0 ? 0.0 : left / segLen[i];
        return Offset(way[i][0] + (way[i + 1][0] - way[i][0]) * k, way[i][1] + (way[i + 1][1] - way[i][1]) * k);
      }
      left -= segLen[i];
    }
    return Offset(way.last[0], way.last[1]);
  }

  @override
  void step() {
    if (spawnLeft > 0) {
      spawnTimer--;
      if (spawnTimer <= 0) {
        spawnTimer = 60;
        spawnLeft--;
        final hp = 26 * math.pow(1.22, wave - 1).toDouble();
        enemies.add(_TDEnemy(0, hp, math.min(1.7, 0.8 + wave * 0.07)));
      }
    }
    for (final e in enemies) {
      e.t += e.sp;
    }
    final escaped = enemies.where((e) => e.t >= totalLen).length;
    if (escaped > 0) {
      enemies.removeWhere((e) => e.t >= totalLen);
      lives -= escaped;
      if (lives <= 0) {
        end('防线失守了！');
        return;
      }
    }
    for (final t in towers) {
      if (t.level == 0) continue;
      if (t.cd > 0) t.cd--;
      if (t.cd > 0) continue;
      final range = 78.0 + t.level * 14;
      _TDEnemy? best;
      double bestT = -1;
      for (final e in enemies) {
        if (e.hp <= 0) continue;
        final p = _pos(e.t);
        final dx = p.dx - t.x, dy = p.dy - t.y;
        if (dx * dx + dy * dy <= range * range && e.t > bestT) {
          best = e;
          bestT = e.t;
        }
      }
      if (best != null) {
        final p = _pos(best.t);
        t.ang = math.atan2(p.dy - t.y, p.dx - t.x);
        t.cd = math.max(6, 16 - t.level * 3);
        bullets.add(_TDBullet(t.x, t.y, best, 12.0 + t.level * 8));
      }
    }
    for (final b in bullets) {
      if (b.target.hp <= 0) continue;
      final p = _pos(b.target.t);
      final dx = p.dx - b.x, dy = p.dy - b.y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 8) {
        b.target.hp -= b.dmg;
      } else if (d > 0.01) {
        b.x += dx / d * 7.5;
        b.y += dy / d * 7.5;
      }
    }
    bullets.removeWhere((b) => b.target.hp <= 0);
    final dead = enemies.where((e) => e.hp <= 0).toList();
    if (dead.isNotEmpty) {
      for (final e in dead) {
        enemies.remove(e);
        score += 10;
        gold += 14;
      }
    }
    if (spawnLeft == 0 && enemies.isEmpty) {
      wave++;
      gold += 40;
      score += 20;
      spawnLeft = 4 + wave * 2;
      spawnTimer = 40;
    }
    setState(() {});
  }

  void _tap(Offset p) {
    for (final t in towers) {
      final d = (Offset(t.x, t.y) - p).distance;
      if (d > 28) continue;
      if (t.level == 0) {
        if (gold >= 50) {
          gold -= 50;
          t.level = 1;
        }
      } else if (t.level < 3) {
        final cost = 60 + (t.level - 1) * 30;
        if (gold >= cost) {
          gold -= cost;
          t.level++;
        }
      }
      setState(() {});
      return;
    }
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF14532D)));
    for (int i = 0; i < 60; i++) {
      dCircle(cv, Offset((i * 61.3) % W, (i * 89.7) % H), 1.5, const Color(0x1AFFFFFF));
    }
    // 路径
    final path = Path()..moveTo(way[0][0], way[0][1]);
    for (int i = 1; i < way.length; i++) {
      path.lineTo(way[i][0], way[i][1]);
    }
    cv.drawPath(path, pStroke(const Color(0xFF78350F), 32));
    cv.drawPath(path, pStroke(const Color(0xFFD6B07A), 24));
    // 终点旗
    final endP = _pos(totalLen);
    dEmoji(cv, '🏁', Offset(endP.dx - 14, endP.dy - 22), 26);
    // 塔位
    for (final t in towers) {
      final c = Offset(t.x, t.y);
      if (t.level == 0) {
        cv.drawCircle(c, 20, pStroke(const Color(0x88FFFFFF), 2));
        dText(cv, '+', c, 22, const Color(0xCCFFFFFF), w: FontWeight.bold, align: 1);
        dText(cv, '50', c + const Offset(0, 26), 11, const Color(0xCCFDE68A), align: 1);
      } else {
        final cost = 60 + (t.level - 1) * 30;
        dCircle(cv, c, 19, const Color(0xFF1E293B));
        cv.drawCircle(c, 19, pStroke(const Color(0xFFF59E0B), 2.5));
        cv.save();
        cv.translate(c.dx, c.dy);
        cv.rotate(t.ang);
        dRect(cv, const Rect.fromLTWH(0, -5, 24, 10), const Color(0xFF94A3B8), 3);
        cv.restore();
        dCircle(cv, c, 10, Color(t.level == 1 ? 0xFF38BDF8 : (t.level == 2 ? 0xFFA855F7 : 0xFFFACC15)));
        if (t.level < 3) dText(cv, '↑$cost', c + const Offset(0, 28), 10, const Color(0xCCFDE68A), align: 1);
      }
    }
    // 敌人
    for (final e in enemies) {
      if (e.hp <= 0) continue;
      final p = _pos(e.t);
      final k = (e.hp / e.maxHp).clamp(0.0, 1.0);
      dCircle(cv, p, 10, Color.lerp(const Color(0xFFEF4444), const Color(0xFF22C55E), k)!);
      dCircle(cv, p + const Offset(-3, -3), 3, Colors.white);
      dCircle(cv, p + const Offset(3, -3), 3, Colors.white);
      dCircle(cv, p + const Offset(-3, -3), 1.4, Colors.black);
      dCircle(cv, p + const Offset(3, -3), 1.4, Colors.black);
      dRect(cv, Rect.fromLTWH(p.dx - 12, p.dy - 18, 24, 4), const Color(0xFF0F172A), 2);
      dRect(cv, Rect.fromLTWH(p.dx - 12, p.dy - 18, 24 * k, 4), const Color(0xFF22C55E), 2);
    }
    for (final b in bullets) {
      if (b.target.hp <= 0) continue;
      dCircle(cv, Offset(b.x, b.y), 4, const Color(0xFFFDE047));
    }
    // HUD
    dRect(cv, const Rect.fromLTWH(0, 0, W, 44), const Color(0xAA0F172A));
    dText(cv, '💰 $gold', const Offset(14, 22), 15, const Color(0xFFFDE047), w: FontWeight.bold);
    dText(cv, '❤ ${math.max(0, lives)}', const Offset(130, 22), 15, const Color(0xFFFCA5A5), w: FontWeight.bold);
    dText(cv, '第 $wave 波 · 剩余敌人 ${enemies.length + spawnLeft}', const Offset(W - 14, 22), 14, const Color(0xFFE2E8F0), align: 2);
  }
}

// ============================================================
// 19. 孔明棋
// ============================================================
class PegSolitaireGame extends ArcadeGame {
  const PegSolitaireGame({super.key});
  @override
  ArcadeState<PegSolitaireGame> createState() => _PegState();
}

class _PegState extends ArcadeState<PegSolitaireGame> {
  static const double W = 360, H = 560, cell = 44, ox = (W - 7 * cell) / 2, oy = 128;
  late List<List<bool>> peg;
  final List<List<int>> history = [];
  int sel = -1;

  @override
  String get id => 'peg_solitaire';
  @override
  String get title => '孔明棋';
  @override
  String get hint => '点击棋子选中，再点空位：棋子跳过相邻棋子落到空位，被跳过的棋子被吃掉；目标只剩 1 颗';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  bool _ok(int x, int y) => x >= 0 && x < 7 && y >= 0 && y < 7 && ((x >= 3 && x <= 5) || (y >= 3 && y <= 5));

  @override
  void reset() {
    peg = List.generate(7, (x) => List.generate(7, (y) => _ok(x, y)));
    peg[3][3] = false;
    sel = -1;
    history.clear();
  }

  int _cnt() {
    int n = 0;
    for (int x = 0; x < 7; x++) {
      for (int y = 0; y < 7; y++) {
        if (_ok(x, y) && peg[x][y]) n++;
      }
    }
    return n;
  }

  bool _hasMove() {
    const dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];
    for (int x = 0; x < 7; x++) {
      for (int y = 0; y < 7; y++) {
        if (!_ok(x, y) || !peg[x][y]) continue;
        for (final d in dirs) {
          final mx = x + d[0], my = y + d[1], tx = x + d[0] * 2, ty = y + d[1] * 2;
          if (_ok(mx, my) && _ok(tx, ty) && peg[mx][my] && !peg[tx][ty]) return true;
        }
      }
    }
    return false;
  }

  void _undo() {
    if (history.isEmpty || over) return;
    final m = history.removeLast();
    peg[m[0]][m[1]] = true;
    peg[m[2]][m[3]] = true;
    peg[m[4]][m[5]] = false;
    sel = -1;
    score = 32 - _cnt();
    setState(() {});
  }

  void _tap(Offset p) {
    if (over) return;
    if (p.dy > 490 && p.dx > 120 && p.dx < 240) {
      _undo();
      return;
    }
    final x = ((p.dx - ox) / cell).floor(), y = ((p.dy - oy) / cell).floor();
    if (!_ok(x, y)) return;
    if (sel < 0) {
      if (peg[x][y]) {
        sel = x * 7 + y;
        setState(() {});
      }
      return;
    }
    final sx = sel ~/ 7, sy = sel % 7;
    if (x == sx && y == sy) {
      sel = -1;
      setState(() {});
      return;
    }
    if (peg[x][y]) {
      sel = x * 7 + y;
      setState(() {});
      return;
    }
    final dx = x - sx, dy = y - sy;
    if ((dx.abs() == 2 && dy == 0) || (dy.abs() == 2 && dx == 0)) {
      final mx = sx + dx ~/ 2, my = sy + dy ~/ 2;
      if (_ok(mx, my) && peg[mx][my]) {
        peg[sx][sy] = false;
        peg[mx][my] = false;
        peg[x][y] = true;
        history.add([sx, sy, mx, my, x, y]);
        sel = -1;
        final remain = _cnt();
        if (remain == 1) {
          score = 62;
          setState(() {});
          end('只剩一颗棋子，完美通关！');
          return;
        }
        score = 32 - remain;
        if (!_hasMove()) {
          setState(() {});
          end('没有可跳的棋子了，还剩 $remain 颗');
          return;
        }
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF3B1F0F), Color(0xFF1C0F07)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    dRect(cv, const Rect.fromLTWH(ox - 14, oy - 14, 7 * cell + 28, 7 * cell + 28), const Color(0xFF7C4A22), 22);
    dRect(cv, const Rect.fromLTWH(ox - 6, oy - 6, 7 * cell + 12, 7 * cell + 12), const Color(0xFFC58B52), 16);
    for (int x = 0; x < 7; x++) {
      for (int y = 0; y < 7; y++) {
        if (!_ok(x, y)) continue;
        final c = Offset(ox + x * cell + cell / 2, oy + y * cell + cell / 2);
        dCircle(cv, c + const Offset(0, 2), 16, const Color(0x66000000));
        dCircle(cv, c, 15, const Color(0xFF5B3A1E));
        if (peg[x][y]) {
          dCircle(cv, c, 12.5, sel == x * 7 + y ? const Color(0xFFF59E0B) : const Color(0xFF334155));
          dCircle(cv, c + const Offset(-3.5, -4), 4.5, const Color(0x88FFFFFF));
          dCircle(cv, c, 12.5, const Color(0x11000000));
        }
      }
    }
    dText(cv, '还剩 ${_cnt()} 颗', const Offset(W / 2, 46), 18, const Color(0xFFFDE68A), w: FontWeight.bold, align: 1);
    dRect(cv, const Rect.fromLTWH(124, 492, 112, 42), history.isEmpty ? const Color(0xFF3F3F46) : const Color(0xFF0D9488), 12);
    dText(cv, '↩ 悔棋', const Offset(W / 2, 513), 15, Colors.white, w: FontWeight.bold, align: 1);
    dText(cv, '跳过相邻棋子，把它吃掉', const Offset(W / 2, 550), 11, const Color(0x99FFFFFF), align: 1);
  }
}

// ============================================================
// 20. 海战棋
// ============================================================
class BattleshipGame extends ArcadeGame {
  const BattleshipGame({super.key});
  @override
  ArcadeState<BattleshipGame> createState() => _BattleshipState();
}

class _BattleshipState extends ArcadeState<BattleshipGame> {
  static const double W = 360, H = 560;
  static const int n = 8;
  static const double cell = 34, bx = 44, by = 92, mcell = 13, mx = 22, my = 428;
  final math.Random rnd = math.Random();
  final Set<int> eOcc = {};
  final List<List<int>> eShips = [];
  final Map<int, int> eShots = {}; // 1 命中 2 未中 3 击沉
  final Set<int> pOcc = {};
  final List<List<int>> pShips = [];
  final Map<int, int> pShots = {}; // 1 未中 2 命中 3 击沉
  String msg = '';

  @override
  String get id => 'battleship';
  @override
  String get title => '海战棋';
  @override
  String get hint => '点击上方敌方海域开炮：命中继续行动，未命中轮到敌方反击；先把敌方 5 艘舰全部击沉就获胜';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  void _place(Set<int> occ, List<List<int>> ships) {
    occ.clear();
    ships.clear();
    const lens = [5, 4, 3, 3, 2];
    for (final len in lens) {
      for (int guard = 0; guard < 400; guard++) {
        final horiz = rnd.nextBool();
        final r = rnd.nextInt(n), c = rnd.nextInt(n);
        final cells = <int>[];
        bool ok = true;
        for (int i = 0; i < len; i++) {
          final rr = horiz ? r : r + i, cc = horiz ? c + i : c;
          if (rr >= n || cc >= n) {
            ok = false;
            break;
          }
          final idx = rr * n + cc;
          if (occ.contains(idx)) {
            ok = false;
            break;
          }
          cells.add(idx);
        }
        if (!ok) continue;
        occ.addAll(cells);
        ships.add(cells);
        break;
      }
    }
  }

  @override
  void reset() {
    _place(eOcc, eShips);
    _place(pOcc, pShips);
    eShots.clear();
    pShots.clear();
    msg = '';
  }

  bool _shipSunk(List<int> ship, Map<int, int> shots) => ship.every((c) => shots[c] == 1 || shots[c] == 2 || shots[c] == 3);

  void _enemyTurn() {
    final cand = <int>[];
    final smart = <int>[];
    const dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];
    for (final e in pShots.entries) {
      if (e.value != 2) continue;
      final r = e.key ~/ n, c = e.key % n;
      for (final d in dirs) {
        final rr = r + d[0], cc = c + d[1];
        if (rr < 0 || rr >= n || cc < 0 || cc >= n) continue;
        final idx = rr * n + cc;
        if (!pShots.containsKey(idx)) smart.add(idx);
      }
    }
    for (int i = 0; i < n * n; i++) {
      if (!pShots.containsKey(i)) cand.add(i);
    }
    if (cand.isEmpty) return;
    final target = (smart.isNotEmpty && rnd.nextDouble() < 0.65) ? smart[rnd.nextInt(smart.length)] : cand[rnd.nextInt(cand.length)];
    if (pOcc.contains(target)) {
      pShots[target] = 2;
      for (final s in pShips) {
        if (s.contains(target) && _shipSunk(s, pShots)) {
          for (final c in s) {
            pShots[c] = 3;
          }
          msg = '你的战舰被击沉了！';
        }
      }
    } else {
      pShots[target] = 1;
    }
    if (pShips.every((s) => _shipSunk(s, pShots))) {
      end('你的舰队被击沉了！');
    }
  }

  void _tap(Offset p) {
    if (over) return;
    final c = ((p.dx - bx) / cell).floor(), r = ((p.dy - by) / cell).floor();
    if (c < 0 || r < 0 || c >= n || r >= n) return;
    final idx = r * n + c;
    if (eShots.containsKey(idx)) return;
    if (eOcc.contains(idx)) {
      eShots[idx] = 1;
      score += 10;
      for (final s in eShips) {
        if (s.contains(idx) && _shipSunk(s, eShots)) {
          for (final x in s) {
            eShots[x] = 3;
          }
          score += 20;
          msg = '击沉一艘敌舰！';
        }
      }
      if (eShips.every((s) => _shipSunk(s, eShots))) {
        setState(() {});
        win(100);
        return;
      }
    } else {
      eShots[idx] = 2;
      msg = '';
      _enemyTurn();
      if (over) {
        setState(() {});
        return;
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0C4A6E)));
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final idx = r * n + c;
        final rect = Rect.fromLTWH(bx + c * cell, by + r * cell, cell, cell).deflate(1.5);
        final s = eShots[idx];
        Color col = const Color(0xFF1E40AF);
        if (s == 2) col = const Color(0xFF334155);
        if (s == 1) col = const Color(0xFFF59E0B);
        if (s == 3) col = const Color(0xFF7F1D1D);
        dRect(cv, rect, col, 5);
        if (s == 2) {
          dCircle(cv, rect.center, 4, const Color(0xFF94A3B8));
        } else if (s == 1 || s == 3) {
          dLine(cv, rect.topLeft + const Offset(7, 7), rect.bottomRight - const Offset(7, 7), s == 3 ? const Color(0xFFFCA5A5) : Colors.white, 3);
          dLine(cv, rect.topRight + const Offset(-7, 7), rect.bottomLeft - const Offset(-7, 7), s == 3 ? const Color(0xFFFCA5A5) : Colors.white, 3);
        }
      }
    }
    dText(cv, '敌方海域', const Offset(W / 2, 70), 15, const Color(0xFFE0F2FE), w: FontWeight.bold, align: 1);
    final sunk = eShips.where((s) => _shipSunk(s, eShots)).length;
    final lost = pShips.where((s) => _shipSunk(s, pShots)).length;
    dText(cv, '击沉敌舰 $sunk/5', const Offset(16, 38), 15, const Color(0xFFFDE68A), w: FontWeight.bold);
    dText(cv, '己方损失 $lost/5', const Offset(W - 16, 38), 15, const Color(0xFFFCA5A5), w: FontWeight.bold, align: 2);
    // 己方小地图
    dRect(cv, Rect.fromLTWH(mx - 6, my - 6, n * mcell + 12, n * mcell + 12), const Color(0x55000000), 8);
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final idx = r * n + c;
        final rect = Rect.fromLTWH(mx + c * mcell, my + r * mcell, mcell - 1.5, mcell - 1.5);
        Color col = const Color(0xFF0EA5E9);
        if (pOcc.contains(idx)) col = const Color(0xFF94A3B8);
        final s = pShots[idx];
        if (s == 1) col = const Color(0xFF334155);
        if (s == 2 || s == 3) col = const Color(0xFFEF4444);
        dRect(cv, rect, col, 2);
      }
    }
    dText(cv, '你的舰队', const Offset(mx + n * mcell / 2, my + n * mcell + 18), 11, const Color(0xFFBAE6FD), align: 1);
    if (msg.isNotEmpty) dText(cv, msg, const Offset(W - 16, 512), 14, const Color(0xFFFDE68A), w: FontWeight.bold, align: 2);
  }
}

// ============================================================
// 21. 猜单词
// ============================================================
const List<List<String>> _kHangWords = [
  ['APPLE', '苹果'], ['BANANA', '香蕉'], ['TIGER', '老虎'], ['RABBIT', '兔子'], ['SCHOOL', '学校'],
  ['WATER', '水'], ['ORANGE', '橙子'], ['MONKEY', '猴子'], ['FLOWER', '花'], ['PIANO', '钢琴'],
  ['SUMMER', '夏天'], ['WINTER', '冬天'], ['ORANGE', '橙色'], ['GUITAR', '吉他'], ['ROCKET', '火箭'],
  ['CASTLE', '城堡'], ['DRAGON', '龙'], ['PENCIL', '铅笔'], ['WINDOW', '窗户'], ['CIRCUS', '马戏团'],
  ['FOREST', '森林'], ['ISLAND', '岛屿'], ['PIRATE', '海盗'], ['TURTLE', '海龟'], ['YELLOW', '黄色'],
  ['CAMERA', '相机'], ['DOCTOR', '医生'], ['GARDEN', '花园'], ['MIRROR', '镜子'], ['PLANET', '行星'],
  ['SILVER', '银色'], ['TICKET', '车票'], ['VOYAGE', '航行'], ['BRIDGE', '桥'], ['CLOUD', '云'],
  ['DREAM', '梦'], ['ENGINE', '发动机'], ['FRIEND', '朋友'], ['HONEY', '蜂蜜'], ['JUNGLE', '丛林'],
  ['KITTEN', '小猫'], ['LEMON', '柠檬'], ['MARKET', '市场'], ['NOODLE', '面条'], ['PUZZLE', '拼图'],
  ['SILK', '丝绸'], ['TEMPLE', '寺庙'], ['VIOLIN', '小提琴'], ['WHALE', '鲸鱼'], ['ZEBRA', '斑马'],
  ['BREAD', '面包'], ['CHESS', '国际象棋'], ['EARTH', '地球'], ['GLASS', '玻璃杯'], ['HOUSE', '房子'],
  ['JUICE', '果汁'], ['KNIFE', '刀'], ['LIGHT', '光'], ['MOON', '月亮'], ['NURSE', '护士'],
];

class HangmanGame extends ArcadeGame {
  const HangmanGame({super.key});
  @override
  ArcadeState<HangmanGame> createState() => _HangmanState();
}

class _HangmanState extends ArcadeState<HangmanGame> {
  static const double W = 360, H = 560, KW = 34, KH = 40, KS = 36, KY = 336, KROWS = 46;
  final math.Random rnd = math.Random();
  String word = '', tip = '';
  final Set<String> guessed = {};
  int wrong = 0, wins = 0, idx = -1;

  @override
  String get id => 'hangman';
  @override
  String get title => '猜单词';
  @override
  String get hint => '点下方字母猜单词：猜中得分，猜错 6 次小人就被吊起来了';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    wins = 0;
    guessed.clear();
    wrong = 0;
    _next();
  }

  void _next() {
    int n = rnd.nextInt(_kHangWords.length);
    if (n == idx) n = (n + 1) % _kHangWords.length;
    idx = n;
    word = _kHangWords[n][0];
    tip = _kHangWords[n][1];
    guessed.clear();
    wrong = 0;
  }

  Rect _keyRect(int i) {
    final row = i < 9 ? 0 : (i < 18 ? 1 : 2);
    final col = i < 9 ? i : (i < 18 ? i - 9 : i - 18);
    final cnt = row == 2 ? 8 : 9;
    final sx = (W - (cnt - 1) * KS - KW) / 2;
    return Rect.fromLTWH(sx + col * KS, KY + row * KROWS, KW, KH);
  }

  void _tap(Offset p) {
    if (over) return;
    for (int i = 0; i < 26; i++) {
      if (!_keyRect(i).contains(p)) continue;
      final ch = String.fromCharCode(65 + i);
      if (guessed.contains(ch)) return;
      guessed.add(ch);
      if (word.contains(ch)) {
        score += 5;
        if (word.split('').every((c) => guessed.contains(c))) {
          score += 15;
          wins++;
          setState(() {});
          _next();
        }
      } else {
        wrong++;
        if (wrong >= 6) {
          setState(() {});
          end('猜错了！答案是 $word（$tip）');
          return;
        }
      }
      setState(() {});
      return;
    }
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF1E1B4B), Color(0xFF312E81)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    // 绞架
    dLine(cv, const Offset(60, 300), const Offset(170, 300), const Color(0xFF92400E), 8);
    dLine(cv, const Offset(92, 300), const Offset(92, 60), const Color(0xFF92400E), 8);
    dLine(cv, const Offset(92, 64), const Offset(160, 64), const Color(0xFF92400E), 7);
    dLine(cv, const Offset(160, 64), const Offset(160, 88), const Color(0xFFFDE68A), 3);
    const ink = Color(0xFFFDE68A);
    if (wrong >= 1) cv.drawCircle(const Offset(160, 110), 20, pStroke(ink, 4));
    if (wrong >= 2) dLine(cv, const Offset(160, 130), const Offset(160, 194), ink, 4);
    if (wrong >= 3) dLine(cv, const Offset(160, 146), const Offset(132, 174), ink, 4);
    if (wrong >= 4) dLine(cv, const Offset(160, 146), const Offset(188, 174), ink, 4);
    if (wrong >= 5) dLine(cv, const Offset(160, 194), const Offset(136, 228), ink, 4);
    if (wrong >= 6) dLine(cv, const Offset(160, 194), const Offset(184, 228), ink, 4);
    // 单词
    final chars = word.split('');
    final step = math.min(28.0, 300 / math.max(1, chars.length));
    final sx = W / 2 - (chars.length - 1) * step / 2;
    for (int i = 0; i < chars.length; i++) {
      final x = sx + i * step;
      final shown = guessed.contains(chars[i]);
      dLine(cv, Offset(x - 9, 262), Offset(x + 9, 262), const Color(0x99FFFFFF), 2);
      if (shown) dText(cv, chars[i], Offset(x, 246), 22, const Color(0xFFFFFFFF), w: FontWeight.bold, align: 1);
    }
    dText(cv, '提示：$tip', const Offset(W / 2, 288), 14, const Color(0xFFFDE68A), align: 1);
    // 键盘
    for (int i = 0; i < 26; i++) {
      final ch = String.fromCharCode(65 + i);
      final r = _keyRect(i);
      final used = guessed.contains(ch);
      final good = used && word.contains(ch);
      final bad = used && !word.contains(ch);
      final col = good ? const Color(0xFF16A34A) : (bad ? const Color(0xFF475569) : const Color(0xFFE0E7FF));
      dRect(cv, r, col, 8);
      dText(cv, ch, r.center, 17, bad ? const Color(0xFF94A3B8) : const Color(0xFF1E1B4B), w: FontWeight.bold, align: 1);
    }
    // HUD
    dText(cv, '❤ ${6 - wrong}', const Offset(W - 20, 34), 20, const Color(0xFFFCA5A5), w: FontWeight.bold, align: 2);
    dText(cv, '已猜对 $wins 个', const Offset(20, 34), 14, const Color(0xFFC7D2FE));
  }
}

// ============================================================
// 22. 麻将消消乐
// ============================================================
class _MTile {
  final double x, y;
  final int layer;
  String type;
  bool removed = false;
  _MTile(this.x, this.y, this.layer, this.type);
  Rect get rect => Rect.fromLTWH(x, y, _MW, _MH);
}

const double _MW = 50, _MH = 58;
const List<String> _MJackTypes = ['🍎', '🍇', '🍊', '🍋', '🍉', '🍒', '🍓', '🥝', '🍑', '🍍', '⭐', '🍄'];

class MahjongGame extends ArcadeGame {
  const MahjongGame({super.key});
  @override
  ArcadeState<MahjongGame> createState() => _MahjongState();
}

class _MahjongState extends ArcadeState<MahjongGame> {
  static const double W = 360, H = 560;
  final math.Random rnd = math.Random();
  final List<_MTile> tiles = [];
  _MTile? sel;
  int shuffles = 3, level = 1;

  @override
  String get id => 'mahjong';
  @override
  String get title => '麻将消消乐';
  @override
  String get hint => '点击两张没有被压住的相同牌即可消除，全部消完过关；洗牌可以把剩余牌重新打乱';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 1;
    shuffles = 3;
    sel = null;
    _build();
  }

  void _build() {
    tiles.clear();
    sel = null;
    const sx = 32.0, sy = 118.0, stx = 36.0, sty = 46.0, shift = 12.0;
    void addLayer(int c0, int c1, int r0, int r1, int layer) {
      for (int c = c0; c <= c1; c++) {
        for (int r = r0; r <= r1; r++) {
          tiles.add(_MTile(sx + c * stx + layer * shift, sy + r * sty + layer * shift + (layer == 2 ? 23 : 0), layer, ''));
        }
      }
    }

    addLayer(0, 7, 0, 3, 0);
    addLayer(1, 6, 1, 2, 1);
    addLayer(2, 5, 1, 1, 2);
    // 生成“必定可解”的牌面：在完整牌堆里反复挑两张当前可拿的牌配成一对并移出待分配池，
    // 这样按配对的先后顺序就能把所有牌消完，不会出现随机发牌导致的死局。
    bool ok = false;
    for (int attempt = 0; attempt < 30 && !ok; attempt++) {
      final pool = List<_MTile>.of(tiles);
      bool fail = false;
      while (pool.isNotEmpty) {
        bool freeIn(_MTile t) {
          final r = t.rect;
          for (final o in pool) {
            if (identical(o, t) || o.layer <= t.layer) continue;
            final ov = r.intersect(o.rect);
            if (ov.width > 4 && ov.height > 4) return false;
          }
          return true;
        }

        final freeOnes = pool.where(freeIn).toList();
        if (freeOnes.length < 2) {
          fail = true;
          break;
        }
        freeOnes.shuffle(rnd);
        final a = freeOnes[0], b = freeOnes[1];
        final t = _MJackTypes[rnd.nextInt(_MJackTypes.length)];
        a.type = t;
        b.type = t;
        pool.remove(a);
        pool.remove(b);
      }
      ok = !fail;
    }
    if (!ok) {
      final types = <String>[];
      for (int i = 0; i < tiles.length ~/ 2; i++) {
        final t = _MJackTypes[rnd.nextInt(_MJackTypes.length)];
        types.addAll([t, t]);
      }
      types.shuffle(rnd);
      for (int i = 0; i < tiles.length; i++) {
        tiles[i].type = types[i % types.length];
      }
    }
  }

  bool _free(_MTile t) {
    final r = t.rect;
    for (final o in tiles) {
      if (o.removed || o.layer <= t.layer) continue;
      final ov = r.intersect(o.rect);
      if (ov.width > 4 && ov.height > 4) return false;
    }
    return true;
  }

  void _tap(Offset p) {
    if (over) return;
    if (p.dy > 500 && p.dx > 116 && p.dx < 244) {
      if (shuffles > 0 && sel == null) {
        final rest = tiles.where((t) => !t.removed).toList();
        final types = rest.map((t) => t.type).toList()..shuffle(rnd);
        for (int i = 0; i < rest.length; i++) {
          rest[i].type = types[i];
        }
        shuffles--;
        setState(() {});
      }
      return;
    }
    _MTile? hit;
    for (final t in tiles) {
      if (t.removed) continue;
      if (!t.rect.contains(p)) continue;
      // 同层相邻牌有重叠时，后画的牌盖在上面，应优先选中它
      if (_free(t) && (hit == null || t.layer >= hit.layer)) hit = t;
    }
    if (hit == null) return;
    final s = sel;
    if (s == null || s.removed) {
      sel = hit;
      setState(() {});
      return;
    }
    if (identical(s, hit)) {
      sel = null;
      setState(() {});
      return;
    }
    if (s.type == hit.type) {
      s.removed = true;
      hit.removed = true;
      sel = null;
      score += 10;
      if (tiles.every((t) => t.removed)) {
        score += 50;
        level++;
        shuffles = 3;
        _build();
        setState(() {});
        return;
      }
    } else {
      sel = hit;
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF064E3B), Color(0xFF022C22)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (final t in tiles) {
      if (t.removed) continue;
      final blocked = !_free(t);
      final r = t.rect;
      dRect(cv, r.translate(2.5, 3.5), const Color(0x66000000), 9);
      dRect(cv, r, blocked ? const Color(0xFF64748B) : const Color(0xFFE7D7A8), 9);
      dRect(cv, r.deflate(3), blocked ? const Color(0xFF94A3B8) : const Color(0xFFFFFBEB), 7);
      dEmoji(cv, t.type, r.center + const Offset(0, 1), 26);
      if (identical(sel, t)) {
        cv.drawRRect(RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(9)), pStroke(const Color(0xFFFACC15), 4));
      }
    }
    dText(cv, '第 $level 关 · 剩余 ${tiles.where((t) => !t.removed).length}', const Offset(W / 2, 32), 16, const Color(0xFFCCFBF1), w: FontWeight.bold, align: 1);
    dRect(cv, Rect.fromLTWH(118, 502, 124, 42), shuffles > 0 ? const Color(0xFF0D9488) : const Color(0xFF334155), 12);
    dText(cv, '🔀 洗牌 ×$shuffles', const Offset(W / 2, 523), 15, Colors.white, w: FontWeight.bold, align: 1);
  }
}

// ============================================================
// 23. 数字配对
// ============================================================
class NumberMatchGame extends ArcadeGame {
  const NumberMatchGame({super.key});
  @override
  ArcadeState<NumberMatchGame> createState() => _NumMatchState();
}

class _NumMatchState extends ArcadeState<NumberMatchGame> {
  static const double W = 360, H = 560, cell = 34, ox = (W - 9 * cell) / 2, oy = 92;
  static const int rows = 12, cols = 9;
  final math.Random rnd = math.Random();
  late List<List<int>> grid;
  late List<List<bool>> crossed;
  List<int>? sel;

  @override
  String get id => 'number_match';
  @override
  String get title => '数字配对';
  @override
  String get hint => '点击两个相同或相加等于 10 的数字：相邻可直接消，同一行/列中间全被划掉也能消';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  List<int> _row() => List.generate(cols, (_) => 1 + rnd.nextInt(9));

  @override
  void reset() {
    grid = List.generate(rows, (_) => _row());
    crossed = List.generate(rows, (_) => List.filled(cols, false));
    sel = null;
  }

  bool _canPair(int r1, int c1, int r2, int c2) {
    final a = grid[r1][c1], b = grid[r2][c2];
    if (a == b) {
      // ok
    } else if (a + b != 10) {
      return false;
    }
    if (r1 == r2 && c1 == c2) return false;
    if ((r1 - r2).abs() <= 1 && (c1 - c2).abs() <= 1) return true;
    if (r1 == r2) {
      final lo = math.min(c1, c2), hi = math.max(c1, c2);
      for (int c = lo + 1; c < hi; c++) {
        if (!crossed[r1][c]) return false;
      }
      return true;
    }
    if (c1 == c2) {
      final lo = math.min(r1, r2), hi = math.max(r1, r2);
      for (int r = lo + 1; r < hi; r++) {
        if (!crossed[r][c1]) return false;
      }
      return true;
    }
    return false;
  }

  bool _hasMove() {
    final live = <List<int>>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (!crossed[r][c]) live.add([r, c]);
      }
    }
    for (int i = 0; i < live.length; i++) {
      for (int j = i + 1; j < live.length; j++) {
        if (_canPair(live[i][0], live[i][1], live[j][0], live[j][1])) return true;
      }
    }
    return false;
  }

  void _collapse() {
    bool changed = true;
    int guard = 0;
    while (changed && guard++ < 40) {
      changed = false;
      for (int r = rows - 1; r >= 0; r--) {
        if (crossed[r].every((b) => b)) {
          grid.removeAt(r);
          crossed.removeAt(r);
          grid.insert(0, _row());
          crossed.insert(0, List.filled(cols, false));
          score += 20;
          changed = true;
        }
      }
      for (int c = 0; c < cols; c++) {
        bool full = true;
        for (int r = 0; r < rows; r++) {
          if (!crossed[r][c]) full = false;
        }
        if (full) {
          for (int r = 0; r < rows; r++) {
            for (int k = c; k < cols - 1; k++) {
              grid[r][k] = grid[r][k + 1];
              crossed[r][k] = crossed[r][k + 1];
            }
            grid[r][cols - 1] = 1 + rnd.nextInt(9);
            crossed[r][cols - 1] = false;
          }
          score += 20;
          changed = true;
        }
      }
    }
  }

  void _tap(Offset p) {
    if (over) return;
    final c = ((p.dx - ox) / cell).floor(), r = ((p.dy - oy) / cell).floor();
    if (c < 0 || r < 0 || c >= cols || r >= rows) return;
    final s = sel;
    if (s == null) {
      if (!crossed[r][c]) sel = [r, c];
      setState(() {});
      return;
    }
    if (s[0] == r && s[1] == c) {
      sel = null;
      setState(() {});
      return;
    }
    if (crossed[r][c]) {
      setState(() {});
      return;
    }
    if (_canPair(s[0], s[1], r, c)) {
      crossed[s[0]][s[1]] = true;
      crossed[r][c] = true;
      sel = null;
      score += 10;
      _collapse();
      if (!_hasMove()) {
        setState(() {});
        end('没有可以配对的数字了！');
        return;
      }
    } else {
      sel = [r, c];
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0F172A)));
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(ox + c * cell, oy + r * cell, cell, cell).deflate(1.5);
        final cr = crossed[r][c];
        final selected = sel != null && sel![0] == r && sel![1] == c;
        dRect(cv, rect, cr ? const Color(0xFF1E293B) : (selected ? const Color(0xFF1D4ED8) : const Color(0xFF334155)), 6);
        if (cr) {
          dLine(cv, rect.topLeft + const Offset(8, 8), rect.bottomRight - const Offset(8, 8), const Color(0x55FFFFFF), 2);
          dLine(cv, rect.topRight + const Offset(-8, 8), rect.bottomLeft - const Offset(-8, 8), const Color(0x55FFFFFF), 2);
        } else {
          final v = grid[r][c];
          final col = v == 5 || v == 10 ? const Color(0xFFFDE047) : const Color(0xFFE0F2FE);
          dText(cv, '$v', rect.center, 17, selected ? Colors.white : col, w: FontWeight.bold, align: 1);
        }
        if (selected) {
          cv.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), pStroke(const Color(0xFFFACC15), 2.5));
        }
      }
    }
    dText(cv, '相同 或 相加等于 10 即可配对', const Offset(W / 2, 46), 15, const Color(0xFFCBD5E1), w: FontWeight.bold, align: 1);
    dText(cv, '选中：${sel == null ? '无' : '${grid[sel![0]][sel![1]]}'}', const Offset(W / 2, 68), 13, const Color(0xFF94A3B8), align: 1);
    dText(cv, '整行/整列划完会自动消除并补新数字', const Offset(W / 2, 534), 12, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 24. 颜色填充
// ============================================================
const List<Color> _kFloodColors = [
  Color(0xFFEF4444),
  Color(0xFFF59E0B),
  Color(0xFF10B981),
  Color(0xFF3B82F6),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
];

class FloodFillGame extends ArcadeGame {
  const FloodFillGame({super.key});
  @override
  ArcadeState<FloodFillGame> createState() => _FloodState();
}

class _FloodState extends ArcadeState<FloodFillGame> {
  static const double W = 360, H = 560, cell = 34, ox = (W - 8 * cell) / 2, oy = 112;
  static const int n = 8;
  final math.Random rnd = math.Random();
  late List<List<int>> grid;
  int moves = 22, level = 1;

  @override
  String get id => 'flood_fill';
  @override
  String get title => '颜色填充';
  @override
  String get hint => '从左上角开始，每次选一种颜色把相连的色块染成新颜色；在步数内把整块棋盘染成同色就过关';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 1;
    _newBoard();
  }

  void _newBoard() {
    grid = List.generate(n, (_) => List.generate(n, (_) => rnd.nextInt(_kFloodColors.length)));
    // 避免开局就全同色
    grid[0][0] = rnd.nextInt(_kFloodColors.length);
    moves = 20 + level;
  }

  int _floodCount() {
    final target = grid[0][0];
    final seen = List.generate(n, (_) => List.filled(n, false));
    final q = <List<int>>[
      [0, 0]
    ];
    seen[0][0] = true;
    int cnt = 0;
    while (q.isNotEmpty) {
      final p = q.removeLast();
      cnt++;
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1]
      ]) {
        final r = p[0] + d[0], c = p[1] + d[1];
        if (r < 0 || r >= n || c < 0 || c >= n) continue;
        if (seen[r][c]) continue;
        if (grid[r][c] != target) continue;
        seen[r][c] = true;
        q.add([r, c]);
      }
    }
    return cnt;
  }

  void _flood(int color) {
    final old = grid[0][0];
    if (color == old || over) return;
    final seen = List.generate(n, (_) => List.filled(n, false));
    final q = <List<int>>[
      [0, 0]
    ];
    seen[0][0] = true;
    while (q.isNotEmpty) {
      final p = q.removeLast();
      grid[p[0]][p[1]] = color;
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1]
      ]) {
        final r = p[0] + d[0], c = p[1] + d[1];
        if (r < 0 || r >= n || c < 0 || c >= n) continue;
        if (seen[r][c]) continue;
        if (grid[r][c] != old) continue;
        seen[r][c] = true;
        q.add([r, c]);
      }
    }
    moves--;
    final f = _floodCount();
    if (f >= n * n) {
      score += 20 + moves * 2;
      level++;
      _newBoard();
      setState(() {});
      return;
    }
    if (moves <= 0) {
      setState(() {});
      end('步数用完了！已填充 $f/${n * n}');
      return;
    }
    if (f > 0 && moves > 0) score += 0;
    setState(() {});
  }

  void _tap(Offset p) {
    if (p.dy < 452) return;
    for (int i = 0; i < _kFloodColors.length; i++) {
      final c = Offset(38 + i * 57.0, 500);
      if ((p - c).distance < 27) {
        _flood(i);
        return;
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) => _tap(p));
  }

  void _paint(Canvas cv) {
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF0F172A)));
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(ox + c * cell, oy + r * cell, cell, cell).deflate(1.2);
        dRect(cv, rect, _kFloodColors[grid[r][c]], 6);
        if (c == 0 && r == 0) dCircle(cv, rect.center, 4, const Color(0xAAFFFFFF));
      }
    }
    final f = _floodCount();
    dText(cv, '剩余步数 $moves', const Offset(W / 2, 40), 19, moves > 5 ? const Color(0xFFFDE68A) : const Color(0xFFF87171), w: FontWeight.bold, align: 1);
    dRect(cv, const Rect.fromLTWH(80, 62, 200, 10), const Color(0xFF1E293B), 5);
    dRect(cv, Rect.fromLTWH(80, 62, 200 * f / (n * n), 10), const Color(0xFF22C55E), 5);
    dText(cv, '已填充 $f/${n * n}', const Offset(W / 2, 90), 13, const Color(0xFFCBD5E1), align: 1);
    for (int i = 0; i < _kFloodColors.length; i++) {
      final c = Offset(38 + i * 57.0, 500);
      dCircle(cv, c, 23, _kFloodColors[i]);
      if (i == grid[0][0]) cv.drawCircle(c, 27, pStroke(Colors.white, 3));
    }
    dText(cv, '点下方颜色按钮，把左上角色块染过去', const Offset(W / 2, 544), 12, const Color(0x99CBD5E1), align: 1);
  }
}

// ============================================================
// 25. 冰面滑行
// ============================================================
class IceSlideGame extends ArcadeGame {
  const IceSlideGame({super.key});
  @override
  ArcadeState<IceSlideGame> createState() => _IceState();
}

class _IceState extends ArcadeState<IceSlideGame> {
  static const double W = 360, H = 560, cell = 34, ox = (W - 9 * cell) / 2, oy = 110;
  static const int n = 9;
  final math.Random rnd = math.Random();
  final Set<int> walls = {};
  final List<int> gems = [];
  int goal = -1, pos = 0, mask = 0, level = 1, wins = 0;
  Offset downAt = Offset.zero;
  int? downId;

  @override
  String get id => 'ice_slide';
  @override
  String get title => '冰面滑行';
  @override
  String get hint => '上下左右滑动屏幕，企鹅会一直滑到撞墙才停；吃掉全部宝石后滑进终点';
  @override
  Duration get tick => const Duration(milliseconds: 100);
  @override
  bool get autoTick => false;

  @override
  void reset() {
    level = 1;
    wins = 0;
    _gen();
  }

  List<int> _slide(int from, int mk, int dx, int dy) {
    int r = from ~/ n, c = from % n;
    while (true) {
      final nr = r + dy, nc = c + dx;
      if (nr < 0 || nr >= n || nc < 0 || nc >= n) break;
      final ni = nr * n + nc;
      if (walls.contains(ni)) break;
      r = nr;
      c = nc;
      final g = gems.indexOf(ni);
      if (g >= 0) mk |= 1 << g;
    }
    return [r * n + c, mk];
  }

  bool _solvable() {
    final full = (1 << gems.length) - 1;
    final seen = <int>{pos * 8 + 0};
    final q = <List<int>>[
      [pos, 0]
    ];
    while (q.isNotEmpty) {
      final s = q.removeAt(0);
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1]
      ]) {
        final ns = _slide(s[0], s[1], d[0], d[1]);
        if (ns[0] == s[0] && ns[1] == s[1]) continue;
        if (ns[0] == goal && ns[1] == full) return true;
        final code = ns[0] * 8 + ns[1];
        if (seen.add(code)) q.add(ns);
      }
    }
    return false;
  }

  void _gen() {
    for (int attempt = 0; attempt < 400; attempt++) {
      walls.clear();
      gems.clear();
      final cells = List.generate(n * n, (i) => i)..shuffle(rnd);
      int k = 0;
      final wn = 7 + math.min(8, level);
      for (int i = 0; i < wn && k < cells.length; i++) {
        walls.add(cells[k++]);
      }
      final free = cells.sublist(k);
      if (free.length < 6) continue;
      pos = free[0];
      goal = free[1];
      gems.addAll([free[2], free[3], free[4]]);
      mask = 0;
      if (_solvable()) return;
    }
    // 兜底：空地图（必定可解）。空地图只能停在边界上，宝石必须放在边界格子上，
    // 之前放在内部格子的宝石永远吃不到。
    walls.clear();
    gems.clear();
    pos = 0;
    goal = n * n - 1;
    gems.addAll([3, (n ~/ 2) * n, (n - 1) * n + (n - 3)]);
    mask = 0;
  }

  void _move(int dx, int dy) {
    if (over) return;
    final res = _slide(pos, mask, dx, dy);
    if (res[0] == pos) return;
    pos = res[0];
    mask = res[1];
    final all = (1 << gems.length) - 1;
    if (pos == goal) {
      if (mask == all) {
        score += 40;
        wins++;
        level++;
        _gen();
      }
    }
    setState(() {});
  }

  @override
  Widget play(BuildContext context) {
    return _stage(
      W,
      H,
      _paint,
      onDown: (id, p) {
        downId = id;
        downAt = p;
      },
      onUp: (id, p) {
        if (id != downId) return;
        downId = null;
        final d = p - downAt;
        if (d.distance < 22) return;
        if (d.dx.abs() > d.dy.abs()) {
          _move(d.dx > 0 ? 1 : -1, 0);
        } else {
          _move(0, d.dy > 0 ? 1 : -1);
        }
      },
    );
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFF0C4A6E), Color(0xFF082F49)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final idx = r * n + c;
        final rect = Rect.fromLTWH(ox + c * cell, oy + r * cell, cell, cell).deflate(1.2);
        if (walls.contains(idx)) {
          dRect(cv, rect, const Color(0xFF1E3A8A), 5);
          dRect(cv, rect.deflate(3), const Color(0xFF312E81), 5);
        } else {
          dRect(cv, rect, const Color(0xFFBAE6FD), 5);
          dRect(cv, Rect.fromLTWH(rect.left + 3, rect.top + 3, cell - 8, 4), const Color(0x88FFFFFF), 2);
        }
      }
    }
    // 终点
    final gc = Offset(ox + (goal % n) * cell + cell / 2, oy + (goal ~/ n) * cell + cell / 2);
    final all = (1 << gems.length) - 1;
    dCircle(cv, gc, 13, mask == all ? const Color(0xFFFACC15) : const Color(0xFF64748B));
    dText(cv, '终', gc, 15, mask == all ? const Color(0xFF7C2D12) : const Color(0xFF1E293B), w: FontWeight.bold, align: 1);
    // 宝石
    for (int i = 0; i < gems.length; i++) {
      if ((mask >> i) & 1 == 1) continue;
      final gp = Offset(ox + (gems[i] % n) * cell + cell / 2, oy + (gems[i] ~/ n) * cell + cell / 2);
      dEmoji(cv, '💎', gp, 24);
    }
    // 企鹅
    final pp = Offset(ox + (pos % n) * cell + cell / 2, oy + (pos ~/ n) * cell + cell / 2);
    dEmoji(cv, '🐧', pp, 30);
    dText(cv, '第 $level 关 · 宝石 ${gems.length - gems.where((g) => (mask >> gems.indexOf(g)) & 1 == 1).length}/${gems.length}', const Offset(W / 2, 44), 16, const Color(0xFFE0F2FE), w: FontWeight.bold, align: 1);
    dText(cv, '滑动屏幕让企鹅滑到撞墙，吃光 💎 后到「终」', const Offset(W / 2, 72), 12, const Color(0x99E0F2FE), align: 1);
    dText(cv, '已通关 $wins 关', const Offset(W / 2, 534), 13, const Color(0xFF7DD3FC), align: 1);
  }
}

// ============================================================
// 26. 抓娃娃机
// ============================================================
class _Doll {
  final double x;
  final String emoji;
  final int value;
  bool taken = false;
  _Doll(this.x, this.emoji, this.value);
}

class ClawMachineGame extends ArcadeGame {
  const ClawMachineGame({super.key});
  @override
  ArcadeState<ClawMachineGame> createState() => _ClawState();
}

class _ClawState extends ArcadeState<ClawMachineGame> {
  static const double W = 360, H = 560, TOP = 100, BOT = 388;
  final math.Random rnd = math.Random();
  final List<_Doll> dolls = [];
  double cx = 180, clawY = TOP, tx = 180;
  int phase = 0, coins = 10, dragId = -1;
  _Doll? holding;
  String msg = '';

  @override
  String get id => 'claw_machine';
  @override
  String get title => '抓娃娃机';
  @override
  String get hint => '左右拖动移动爪子，点「下爪」抓娃娃；对准才有机会抓上来，10 个币用完结束';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    dolls.clear();
    coins = 10;
    phase = 0;
    cx = 180;
    tx = 180;
    clawY = TOP;
    holding = null;
    msg = '';
    dragId = -1;
    const es = ['🧸', '🐰', '🐼', '🦊', '🐸', '🐷', '🦄', '🐥'];
    const vs = [30, 20, 40, 25, 15, 20, 60, 10];
    final step = (W - 124) / 7;
    for (int i = 0; i < 8; i++) {
      dolls.add(_Doll(62.0 + i * step, es[i], vs[i]));
    }
  }

  @override
  void step() {
    if (phase == 0) {
      cx += (tx - cx) * 0.25;
    } else if (phase == 1) {
      clawY += 6.5;
      if (clawY >= BOT - 18) {
        clawY = BOT - 18;
        _Doll? target;
        double bd = 17;
        for (final d in dolls) {
          if (d.taken) continue;
          final dd = (d.x - cx).abs();
          if (dd < bd) {
            bd = dd;
            target = d;
          }
        }
        if (target != null && rnd.nextDouble() < 0.78 - bd * 0.012) {
          target.taken = true;
          holding = target;
          msg = '抓到了！+${target.value}';
        } else {
          msg = '哎呀，滑掉了…';
        }
        phase = 2;
      }
    } else if (phase == 2) {
      clawY -= 6.5;
      if (clawY <= TOP) {
        clawY = TOP;
        if (holding != null) {
          score += holding!.value;
          holding = null;
        }
        coins--;
        if (coins <= 0) {
          end('游戏币用完了！');
          return;
        }
        phase = 0;
      }
    }
    setState(() {});
  }

  void _down(Offset p) {
    if (phase != 0) return;
    if (p.dy > H - 86 && p.dx > 110 && p.dx < 250) {
      phase = 1;
      msg = '';
      return;
    }
    dragId = 1;
    tx = clampD(p.dx, 56, W - 56);
  }

  @override
  Widget play(BuildContext context) {
    return _stage(W, H, _paint, onDown: (id, p) {
      dragId = id;
      _down(p);
    }, onMove: (id, p) {
      if (phase == 0 && id == dragId) tx = clampD(p.dx, 56, W - 56);
    }, onUp: (id, p) {
      dragId = -1;
    });
  }

  void _paint(Canvas cv) {
    final g = LinearGradient(
      colors: const [Color(0xFFF472B6), Color(0xFFEC4899), Color(0xFFDB2777)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = g.createShader(Rect.fromLTWH(0, 0, W, H)));
    // 橱窗
    dRect(cv, const Rect.fromLTWH(26, 84, W - 52, 348), const Color(0x66FFFFFF), 18);
    dRect(cv, const Rect.fromLTWH(34, 92, W - 68, 332), const Color(0x3320B4D8), 14);
    // 礼物堆底
    dRect(cv, const Rect.fromLTWH(38, 404, W - 76, 16), const Color(0xFFA855F7), 6);
    // 娃娃
    for (final d in dolls) {
      if (d.taken) continue;
      dCircle(cv, Offset(d.x, 408), 18, const Color(0x22FFFFFF));
      dEmoji(cv, d.emoji, Offset(d.x, 398), 36);
    }
    // 爪绳与爪子
    dLine(cv, Offset(cx, 92), Offset(cx, clawY), const Color(0xFFE5E7EB), 3);
    final open = phase == 1 ? 14.0 : 8.0;
    dLine(cv, Offset(cx, clawY), Offset(cx - open, clawY + 20), const Color(0xFFCBD5E1), 4);
    dLine(cv, Offset(cx, clawY), Offset(cx + open, clawY + 20), const Color(0xFFCBD5E1), 4);
    dRect(cv, Rect.fromCenter(center: Offset(cx, clawY), width: 22, height: 12), const Color(0xFF94A3B8), 4);
    if (holding != null) {
      dEmoji(cv, holding!.emoji, Offset(cx, clawY + 30), 32);
    }
    // 顶部栏
    dText(cv, '🪙 $coins', const Offset(22, 44), 22, const Color(0xFFFFF7ED), w: FontWeight.bold);
    dText(cv, msg, const Offset(W - 20, 46), 16, const Color(0xFFFFFBEB), w: FontWeight.bold, align: 2);
    // 下爪按钮
    dRect(cv, Rect.fromLTWH(110, H - 86, 140, 56), phase == 0 ? const Color(0xFFFFF7ED) : const Color(0xFF9CA3AF), 28);
    dText(cv, phase == 0 ? '下爪' : '抓取中…', const Offset(W / 2, H - 58), 20, const Color(0xFFBE185D), w: FontWeight.bold, align: 1);
  }
}
