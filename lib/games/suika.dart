import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

/// 合成玩法配置：同一条合成链 + 物理参数，不同主题 = 不同游戏。
class SuikaCfg {
  final String id;
  final String name;
  final List<String> chain;
  final String hint;
  final double gravity;
  final double dropTop; // 警戒线高度
  final int maxStartTier; // 初始可掉落的最大等级
  const SuikaCfg(this.id, this.name, this.chain,
      {this.hint = '按住左右移动，松手投放；相同图标相撞即可合成升级', this.gravity = 1500, this.dropTop = 96, this.maxStartTier = 3});
}

class SuikaGame extends ArcadeGame {
  final SuikaCfg cfg;
  const SuikaGame(this.cfg, {super.key});
  @override
  ArcadeState<SuikaGame> createState() => _SuikaState();
}

class _Body {
  double x, y, vx = 0, vy = 0;
  final double r;
  final int tier;
  double age = 0;
  double pop = 0; // 合成后的放大动画
  _Body(this.x, this.y, this.r, this.tier);
}

class _PopFx {
  double x, y, t = 0;
  final double r;
  _PopFx(this.x, this.y, this.r);
}

class _SuikaState extends ArcadeState<SuikaGame> {
  static const double W = 360, H = 560;
  final List<_Body> bodies = [];
  final List<_PopFx> fx = [];
  final math.Random rnd = math.Random();
  int nextTier = 0;
  int holdTier = 0;
  double holdX = W / 2;
  bool holding = false;
  bool dropping = false;
  double cooldown = 0;
  double dangerTime = 0;

  @override
  String get id => widget.cfg.id;
  @override
  String get title => widget.cfg.name;
  @override
  String get hint => widget.cfg.hint;
  @override
  Duration get tick => const Duration(milliseconds: 16);

  double radius(int t) {
    double r = 15;
    for (int i = 0; i < t; i++) {
      r *= 1.185;
    }
    return r;
  }

  @override
  void reset() {
    bodies.clear();
    fx.clear();
    dropping = false;
    holding = false;
    holdX = W / 2;
    cooldown = 0;
    dangerTime = 0;
    holdTier = rnd.nextInt(widget.cfg.maxStartTier + 1);
    nextTier = rnd.nextInt(widget.cfg.maxStartTier + 1);
  }

  void _sim(double dt) {
    final g = widget.cfg.gravity;
    for (final b in bodies) {
      b.age += dt;
      b.vy += g * dt;
      b.vx *= 0.998;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      if (b.pop > 0) b.pop = math.max(0, b.pop - dt * 4);
      if (b.x - b.r < 0) {
        b.x = b.r;
        b.vx = b.vx.abs() * 0.25;
      }
      if (b.x + b.r > W) {
        b.x = W - b.r;
        b.vx = -b.vx.abs() * 0.25;
      }
      if (b.y + b.r > H) {
        b.y = H - b.r;
        if (b.vy > 0) b.vy = -b.vy * 0.15;
        b.vx *= 0.92;
      }
    }
    for (int i = 0; i < bodies.length; i++) {
      for (int j = i + 1; j < bodies.length; j++) {
        final a = bodies[i], b = bodies[j];
        double dx = b.x - a.x, dy = b.y - a.y;
        double d2 = dx * dx + dy * dy;
        final rr = a.r + b.r;
        if (d2 >= rr * rr) continue;
        double d = math.sqrt(d2);
        if (d < 0.001) {
          dx = 0.1;
          dy = 0.1;
          d = 0.1414;
        }
        final nx = dx / d, ny = dy / d;
        final overlap = rr - d;
        a.x -= nx * overlap * 0.5;
        a.y -= ny * overlap * 0.5;
        b.x += nx * overlap * 0.5;
        b.y += ny * overlap * 0.5;
        // 法向冲量
        final rvx = b.vx - a.vx, rvy = b.vy - a.vy;
        final vn = rvx * nx + rvy * ny;
        if (vn < 0) {
          final imp = -(1 + 0.05) * vn / 2;
          a.vx -= imp * nx;
          a.vy -= imp * ny;
          b.vx += imp * nx;
          b.vy += imp * ny;
        }
        // 切向摩擦
        final tx = -ny, ty = nx;
        final vt = (b.vx - a.vx) * tx + (b.vy - a.vy) * ty;
        a.vx += vt * tx * 0.08;
        a.vy += vt * ty * 0.08;
        b.vx -= vt * tx * 0.08;
        b.vy -= vt * ty * 0.08;
      }
    }
  }

  void _merge() {
    bool again = true;
    final maxTier = widget.cfg.chain.length - 1;
    while (again) {
      again = false;
      outer:
      for (int i = 0; i < bodies.length; i++) {
        for (int j = i + 1; j < bodies.length; j++) {
          final a = bodies[i], b = bodies[j];
          if (a.tier != b.tier) continue;
          final dx = b.x - a.x, dy = b.y - a.y;
          final rr = a.r + b.r;
          if (dx * dx + dy * dy > rr * rr) continue;
          final mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
          bodies.removeAt(j);
          bodies.removeAt(i);
          fx.add(_PopFx(mx, my, a.r));
          if (a.tier >= maxTier) {
            score += 300;
          } else {
            final nt = a.tier + 1;
            score += (nt + 1) * (nt + 2);
            final nb = _Body(mx, my, radius(nt), nt);
            nb.vx = (a.vx + b.vx) / 2;
            nb.vy = (a.vy + b.vy) / 2 - 80;
            nb.pop = 1;
            bodies.add(nb);
          }
          again = true;
          break outer;
        }
      }
    }
  }

  @override
  void step() {
    const dt = 1 / 120;
    cooldown = math.max(0, cooldown - 0.016);
    for (int i = 0; i < 2; i++) {
      _sim(dt);
    }
    _merge();
    for (final f in fx) {
      f.t += 0.06;
    }
    fx.removeWhere((f) => f.t >= 1);
    bool danger = false;
    for (final b in bodies) {
      if (b.age > 1.2 && b.y - b.r < widget.cfg.dropTop) danger = true;
    }
    dangerTime = danger ? dangerTime + 0.016 : 0;
    if (dangerTime > 1.3) {
      end();
      return;
    }
    setState(() {});
  }

  void _pointer(Offset p, double s, bool down) {
    if (over || paused) return;
    if (dropping) return;
    if (down) {
      holdTier = nextTier;
      nextTier = rnd.nextInt(widget.cfg.maxStartTier + 1);
      holding = true;
      dropping = true;
      cooldown = 0;
    }
    holdX = clampD(p.dx / s, radius(holdTier), W - radius(holdTier));
  }

  void _release() {
    if (!holding || over || paused) return;
    holding = false;
    dropping = false;
    if (cooldown > 0) return;
    final nb = _Body(holdX, 40, radius(holdTier), holdTier);
    bodies.add(nb);
    cooldown = 0.45;
    holdTier = nextTier;
    nextTier = rnd.nextInt(widget.cfg.maxStartTier + 1);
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
          onPanDown: (d) => setState(() => _pointer(d.localPosition, s, true)),
          onPanUpdate: (d) => setState(() => _pointer(d.localPosition, s, false)),
          onPanEnd: (_) => _release(),
          onPanCancel: _release,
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
    final cfg = widget.cfg;
    // 背景容器
    cv.drawRect(const Rect.fromLTWH(0, 0, W, H), pFill(const Color(0xFF141A26)));
    final wall = pStroke(const Color(0x335B8DEF), 3);
    cv.drawLine(const Offset(1.5, 0), const Offset(1.5, H), wall);
    cv.drawLine(const Offset(W - 1.5, 0), const Offset(W - 1.5, H), wall);
    cv.drawLine(const Offset(0, H - 1.5), const Offset(W, H - 1.5), wall);
    // 警戒线
    final dash = pStroke(dangerTime > 0.6 ? const Color(0xFFFF5252) : const Color(0x33FFFFFF), 1.5);
    for (double x = 0; x < W; x += 12) {
      cv.drawLine(Offset(x, cfg.dropTop), Offset(x + 6, cfg.dropTop), dash);
    }
    // 待投放
    if (holding && !over) {
      dEmoji(cv, cfg.chain[holdTier], Offset(holdX, 46), radius(holdTier) * 2.1);
      cv.drawLine(Offset(holdX, 46 + radius(holdTier)), Offset(holdX, H), pStroke(const Color(0x22FFFFFF), 1));
    }
    // 下一颗预览
    dText(cv, '下一个', const Offset(12, 14), 11, Colors.white38);
    dEmoji(cv, cfg.chain[nextTier], const Offset(26, 44), radius(nextTier) * 1.5 + 6);

    // 水果
    for (final b in bodies) {
      final hue = (b.tier * 34 + 330) % 360;
      final tint = HSLColor.fromAHSL(0.28, hue.toDouble(), 0.8, 0.6).toColor();
      final rr = b.r * (1 + 0.18 * b.pop);
      dCircle(cv, Offset(b.x, b.y), rr, tint);
      dEmoji(cv, cfg.chain[b.tier], Offset(b.x, b.y), rr * 2.05);
    }
    // 合成特效
    for (final f in fx) {
      final p = Curves.easeOut.transform(f.t);
      cv.drawCircle(Offset(f.x, f.y), f.r * (1 + p * 1.2), pStroke(Color.fromARGB((255 * (1 - p)).round(), 255, 235, 150), 2.5));
    }
  }
}

const List<SuikaCfg> kSuikaConfigs = [
  SuikaCfg('suika_fruit', '合成大西瓜', ['🫐', '🍒', '🍓', '🍊', '🍎', '🍐', '🍋', '🍑', '🍍', '🍈', '🍉']),
  SuikaCfg('suika_drink', '合成饮料', ['💧', '🥛', '🧃', '🍵', '☕', '🥤', '🧋', '🍺', '🍷', '🍹', '🥂']),
  SuikaCfg('suika_animal', '合成动物', ['🐜', '🐝', '🐤', '🐰', '🐱', '🐶', '🦊', '🐼', '🐻', '🐯', '🐘']),
  SuikaCfg('suika_dessert', '合成甜品', ['🍬', '🍭', '🧁', '🍩', '🍪', '🍰', '🎂', '🥧', '🍮', '🍨', '🍦']),
  SuikaCfg('suika_planet', '合成星球', ['🌑', '🌒', '🌓', '🌔', '🌕', '🪐', '🌍', '☀️', '⭐', '🌟', '🌌']),
  SuikaCfg('suika_emoji', '合成表情', ['😐', '🙂', '😊', '😄', '😁', '🤣', '😎', '🤩', '🥳', '😍', '🤯']),
  SuikaCfg('suika_veggie', '合成蔬菜', ['🌱', '🌿', '🥒', '🍆', '🥕', '🌽', '🧄', '🧅', '🥔', '🍄', '🎃']),
  SuikaCfg('suika_ocean', '合成海洋', ['🦐', '🐟', '🐠', '🐡', '🦑', '🐙', '🦀', '🐬', '🦈', '🐳', '🐋']),
  SuikaCfg('suika_gem', '合成宝石', ['⚪', '🔵', '🟢', '🟡', '🟠', '🔴', '🟣', '🟤', '⬛', '⬜', '💎']),
  SuikaCfg('suika_sport', '合成运动', ['🏓', '🎾', '🏸', '⚾', '🏐', '🏀', '⚽', '🥅', '🏉', '🎳', '🏆']),
  SuikaCfg('suika_monster', '合成怪兽', ['🥚', '🐣', '🦖', '🐊', '🦕', '🐉', '👾', '👹', '👺', '👻', '💀']),
  SuikaCfg('suika_flower', '合成花园', ['🌱', '🌷', '🌹', '🌺', '🌸', '🌼', '🌻', '💐', '🪷', '🏵️', '🌳']),
  SuikaCfg('suika_fast', '合成大西瓜·极速', ['🫐', '🍒', '🍓', '🍊', '🍎', '🍐', '🍋', '🍑', '🍍', '🍈', '🍉'],
      hint: '重力翻倍、警戒线更低，手速与策略的双重考验', gravity: 3000, dropTop: 130),
];
