import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'skin.dart';

/// v2.2：把 [GameSkin] 渲染成每个游戏各自不同的界面骨架——
/// 渐变背景 + 底纹（[SkinBackdrop]）、主题化顶栏（[SkinTopBar]）、13 种得分栏布局（[SkinHud]）。

/// 背景：对角渐变 + 低透明度底纹。
class SkinBackdrop extends StatelessWidget {
  final GameSkin skin;
  final Widget child;
  const SkinBackdrop({super.key, required this.skin, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: skin.bg,
        ),
      ),
      child: CustomPaint(
        painter: _DecoPainter(skin),
        child: child,
      ),
    );
  }
}

class _DecoPainter extends CustomPainter {
  final GameSkin skin;
  _DecoPainter(this.skin);

  @override
  void paint(Canvas canvas, Size size) {
    if (skin.deco == DecoKind.none) return;
    final rnd = math.Random(skin.id.hashCode ^ 0x5A17);
    final c1 = skin.dark ? const Color(0xFFFFFFFF) : skin.onBg;
    final c2 = skin.accent;
    final c3 = skin.accent2;
    final w = size.width, h = size.height;

    Paint fill(Color c, double a) => Paint()..color = c.withValues(alpha: a);
    Paint stroke(Color c, double a, double sw) => Paint()
      ..color = c.withValues(alpha: a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw;

    switch (skin.deco) {
      case DecoKind.dots:
        for (double y = 16; y < h; y += 26) {
          for (double x = 14 + ((y ~/ 26).isEven ? 0 : 13); x < w; x += 26) {
            canvas.drawCircle(Offset(x, y), 1.7, fill(c2, 0.16));
          }
        }
        break;
      case DecoKind.grid:
        final p = stroke(c1, skin.dark ? 0.06 : 0.07, 1);
        for (double x = 0; x < w; x += 28) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), p);
        }
        for (double y = 0; y < h; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(w, y), p);
        }
        break;
      case DecoKind.hills:
        final path1 = Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.80)
          ..quadraticBezierTo(w * 0.28, h * 0.66, w * 0.55, h * 0.80)
          ..quadraticBezierTo(w * 0.80, h * 0.92, w, h * 0.76)
          ..lineTo(w, h)
          ..close();
        final path2 = Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.90)
          ..quadraticBezierTo(w * 0.35, h * 0.78, w * 0.68, h * 0.90)
          ..quadraticBezierTo(w * 0.88, h * 0.96, w, h * 0.88)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(path1, fill(c2, 0.12));
        canvas.drawPath(path2, fill(c1, skin.dark ? 0.05 : 0.10));
        break;
      case DecoKind.stars:
        for (int i = 0; i < 30; i++) {
          final o = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.92);
          final r = 1.2 + rnd.nextDouble() * 2.2;
          final a = 0.10 + rnd.nextDouble() * 0.20;
          canvas.drawCircle(o, r, fill(i % 3 == 0 ? c3 : c1, a));
          if (i % 4 == 0) {
            canvas.drawLine(o - Offset(r * 2.4, 0), o + Offset(r * 2.4, 0), stroke(c1, a * 0.9, 1));
            canvas.drawLine(o - Offset(0, r * 2.4), o + Offset(0, r * 2.4), stroke(c1, a * 0.9, 1));
          }
        }
        break;
      case DecoKind.bubbles:
        for (int i = 0; i < 22; i++) {
          final o = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
          final r = 6.0 + rnd.nextDouble() * 22;
          canvas.drawCircle(o, r, stroke(i % 2 == 0 ? c2 : c1, 0.14, 1.4));
        }
        break;
      case DecoKind.waves:
        for (int row = 0; row < 4; row++) {
          final baseY = h * (0.55 + row * 0.12);
          final path = Path()..moveTo(0, baseY);
          for (double x = 0; x <= w; x += 12) {
            path.lineTo(x, baseY + math.sin((x / 46) + row * 1.3) * 8);
          }
          canvas.drawPath(path, stroke(row.isEven ? c2 : c1, 0.14, 2));
        }
        break;
      case DecoKind.confetti:
        final cols = [c2, c3, c1];
        for (int i = 0; i < 42; i++) {
          final o = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
          final col = cols[i % 3].withValues(alpha: 0.18);
          canvas.save();
          canvas.translate(o.dx, o.dy);
          canvas.rotate(rnd.nextDouble() * math.pi);
          if (i.isEven) {
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 9, height: 4), const Radius.circular(1.5)), Paint()..color = col);
          } else {
            canvas.drawCircle(Offset.zero, 2.6, Paint()..color = col);
          }
          canvas.restore();
        }
        break;
      case DecoKind.wood:
        for (double x = 0; x < w; x += 46) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), stroke(c1, 0.06, 1.2));
        }
        for (int i = 0; i < 14; i++) {
          final y = rnd.nextDouble() * h;
          final x = rnd.nextDouble() * w;
          final p = Path()
            ..moveTo(x, y)
            ..relativeQuadraticBezierTo(22, rnd.nextDouble() * 10 - 5, 46, 0);
          canvas.drawPath(p, stroke(c1, 0.07, 1));
        }
        break;
      case DecoKind.scanlines:
        final p = stroke(c1, 0.05, 1);
        for (double y = 0; y < h; y += 4) {
          canvas.drawLine(Offset(0, y), Offset(w, y), p);
        }
        break;
      case DecoKind.paper:
        final p = stroke(c1, 0.06, 1);
        for (double y = 34; y < h; y += 32) {
          canvas.drawLine(Offset(0, y), Offset(w, y), p);
        }
        canvas.drawLine(Offset(34, 0), Offset(34, h), stroke(c2, 0.12, 1.5));
        break;
      case DecoKind.checkers:
        const s = 18.0;
        for (double y = 0; y < h; y += s) {
          for (double x = 0; x < w; x += s) {
            if (((x ~/ s) + (y ~/ s)).isEven) {
              canvas.drawRect(Rect.fromLTWH(x, y, s, s), fill(c1, 0.04));
            }
          }
        }
        break;
      case DecoKind.diagonal:
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, w, h));
        canvas.rotate(-0.785);
        final p = stroke(c1, 0.05, 12);
        for (double x = -h * 2; x < w + h; x += 46) {
          canvas.drawLine(Offset(x, -h), Offset(x, h * 2), p);
        }
        canvas.restore();
        break;
      case DecoKind.clouds:
        for (int i = 0; i < 5; i++) {
          final cx = rnd.nextDouble() * w;
          final cy = h * (0.04 + rnd.nextDouble() * 0.5);
          final r = 22.0 + rnd.nextDouble() * 26;
          final col = fill(const Color(0xFFFFFFFF), 0.30);
          canvas.drawCircle(Offset(cx - r * 0.8, cy), r * 0.62, col);
          canvas.drawCircle(Offset(cx, cy - r * 0.25), r * 0.78, col);
          canvas.drawCircle(Offset(cx + r * 0.9, cy), r * 0.58, col);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - r * 1.3, cy, r * 2.7, r * 0.62), Radius.circular(r * 0.3)), col);
        }
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _DecoPainter oldDelegate) => oldDelegate.skin.signature != skin.signature;
}

/// 主题化顶栏：返回 / 标题 / 暂停（tooltip「暂停」）/ 重新开始（tooltip「重新开始」）。
class SkinTopBar extends StatelessWidget {
  final GameSkin skin;
  final String title;
  final bool paused;
  final bool over;
  final VoidCallback onBack;
  final VoidCallback onPause;
  final VoidCallback onRestart;

  const SkinTopBar({
    super.key,
    required this.skin,
    required this.title,
    required this.paused,
    required this.over,
    required this.onBack,
    required this.onPause,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final btnBg = skin.panel.withValues(alpha: skin.dark ? 0.85 : 0.92);
    final fg = skin.onPanel;
    final shape = skin.hud == HudStyle.cabinet
        ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))
        : CircleBorder(side: BorderSide(color: skin.accent.withValues(alpha: 0.45), width: 1.2));
    ButtonStyle btnStyle(bool active) => IconButton.styleFrom(
          backgroundColor: btnBg,
          foregroundColor: active ? fg : fg.withValues(alpha: 0.35),
          disabledForegroundColor: fg.withValues(alpha: 0.35),
          shape: shape,
          minimumSize: const Size(38, 38),
          maximumSize: const Size(38, 38),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
        );
    final titleStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: skin.onBg,
      letterSpacing: skin.hud == HudStyle.cabinet ? 1.5 : 0.2,
      fontFamily: skin.hud == HudStyle.cabinet || skin.hud == HudStyle.spaceHud ? 'monospace' : null,
      shadows: [Shadow(color: Colors.black.withValues(alpha: skin.dark ? 0.35 : 0.12), blurRadius: 4, offset: const Offset(0, 1))],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
      child: Row(
        children: [
          // 使用系统 BackButton（自动适配平台返回图标、支持系统返回语义与页面返回测试）。
          BackButton(
            onPressed: onBack,
            style: btnStyle(true),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: '暂停',
            icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 22),
            onPressed: over ? null : onPause,
            style: btnStyle(!over),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: '重新开始',
            icon: const Icon(Icons.refresh_rounded, size: 21),
            onPressed: onRestart,
            style: btnStyle(true),
          ),
        ],
      ),
    );
  }
}

/// 13 种得分栏（HUD）布局，由 [GameSkin.hud] 选择。
class SkinHud extends StatelessWidget {
  final GameSkin skin;
  final String label;
  final int score;
  final int best;
  final bool showScore;

  const SkinHud({super.key, required this.skin, required this.label, required this.score, required this.best, this.showScore = true});

  Widget _pop(String v, TextStyle style, {Key? k}) {
    return TweenAnimationBuilder<double>(
      key: k ?? ValueKey<String>('hud-$v-${style.fontSize}'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (c, t, child) => Transform.scale(scale: 1 + 0.26 * (1 - t), alignment: Alignment.centerLeft, child: child),
      child: Text(v, style: style, maxLines: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = showScore ? '$score' : '';
    final b = '$best';
    switch (skin.hud) {
      case HudStyle.candyPills:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              _capsule(
                bg: skin.panel,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('👑', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 3),
                  _pop(b, TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                ]),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showScore)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _pop(s, TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: skin.onBg, height: 1.05), k: ValueKey('score-$s')),
                      ),
                    Text(showScore ? label : '最高', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: skin.onBg.withValues(alpha: 0.72))),
                  ],
                ),
              ),
              _capsule(
                bg: skin.accent,
                child: Text(showScore ? label : '最高', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: skin.onAccent)),
              ),
            ],
          ),
        );

      case HudStyle.neonFrame:
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: skin.panel,
            borderRadius: BorderRadius.circular(skin.radius),
            border: Border.all(color: skin.accent, width: 1.6),
            boxShadow: [BoxShadow(color: skin.accent.withValues(alpha: 0.35), blurRadius: 12, spreadRadius: 0.5)],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: skin.accent, letterSpacing: 2)),
                    if (showScore)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _pop(s,
                            TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: skin.onPanel, height: 1.05, shadows: [Shadow(color: skin.accent, blurRadius: 10)]),
                            k: ValueKey('score-$s')),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('最高', style: TextStyle(fontSize: 11, color: skin.accent2, fontWeight: FontWeight.w700, letterSpacing: 1)),
                  _pop(b, TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                ],
              ),
            ],
          ),
        );

      case HudStyle.grassBoard:
        final frame = skin.accent2;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: skin.panel,
            borderRadius: BorderRadius.circular(skin.radius),
            border: Border.all(color: frame, width: 2.2),
            boxShadow: [BoxShadow(color: frame.withValues(alpha: 0.35), blurRadius: 0, offset: const Offset(0, 3))],
          ),
          child: Row(
            children: [
              Flexible(

                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: frame, borderRadius: BorderRadius.circular(skin.radius * 0.6)),
                  child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: inkOn(frame)), maxLines: 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: showScore
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _pop(s, TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: skin.onPanel), k: ValueKey('score-$s')),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 6),
              Text('最高 ', style: TextStyle(fontSize: 12, color: skin.onPanel.withValues(alpha: 0.65))),
              _pop(b, TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
            ],
          ),
        );

      case HudStyle.subwayHud:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [skin.accent, skin.accent2]),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 2))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, size: 18, color: skin.onAccent),
                        const SizedBox(width: 4),
                        if (showScore) _pop(s, TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: skin.onAccent, height: 1.0), k: ValueKey('score-$s')),
                        const SizedBox(width: 6),
                        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: skin.onAccent.withValues(alpha: 0.9))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: skin.panel,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: skin.accent.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('最高 ', style: TextStyle(fontSize: 11, color: skin.onPanel.withValues(alpha: 0.6))),
                        _pop(b, TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case HudStyle.candyRibbon:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [skin.accent2, skin.accent]),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 2.5),
                  boxShadow: [BoxShadow(color: skin.accent.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🏅', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    if (showScore) _pop(s, TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: skin.onAccent, height: 1.05), k: ValueKey('score-$s')),
                    const SizedBox(width: 6),
                    Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: skin.onAccent.withValues(alpha: 0.9))),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(color: skin.panel, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⭐', style: TextStyle(fontSize: 10)),
                    Text(' 最高 ', style: TextStyle(fontSize: 11, color: skin.onPanel.withValues(alpha: 0.62))),
                    _pop(b, TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                  ],
                ),
              ),
            ],
          ),
        );

      case HudStyle.flipBoard:
        Widget card(String t, String v, Color col, Key k) => Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: skin.panel,
                  borderRadius: BorderRadius.circular(skin.radius * 0.7),
                  border: Border.all(color: col.withValues(alpha: 0.55), width: 1.5),
                  boxShadow: [BoxShadow(color: col.withValues(alpha: 0.22), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: col, letterSpacing: 2.5)),
                    const SizedBox(height: 1),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _pop(v, TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: col, fontFamily: 'monospace', letterSpacing: 1.5, height: 1.1), k: k),
                    ),
                  ],
                ),
              ),
            );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              if (showScore) card(label, s, skin.accent2, ValueKey('score-$s')),
              if (showScore) const SizedBox(width: 10),
              card('最高', b, skin.accent, ValueKey('best-$b')),
            ],
          ),
        );

      case HudStyle.paperLine:
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: skin.panel,
            borderRadius: BorderRadius.circular(skin.radius * 0.45),
            border: Border.all(color: skin.onPanel.withValues(alpha: 0.28), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(width: 3, height: 22, color: skin.accent),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: skin.onPanel.withValues(alpha: 0.72), letterSpacing: 3)),
              const SizedBox(width: 8),
              Expanded(
                child: showScore
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _pop(s, TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: skin.onPanel), k: ValueKey('score-$s')),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 6),
              Container(width: 1, height: 20, color: skin.onPanel.withValues(alpha: 0.18)),
              const SizedBox(width: 8),
              Flexible(

                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('最高 ', style: TextStyle(fontSize: 12, color: skin.onPanel.withValues(alpha: 0.6))),
                      _pop(b, TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

      case HudStyle.goldFelt:
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.all(2.2),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [skin.accent, Color.lerp(skin.accent, Colors.black, 0.35)!]),
            borderRadius: BorderRadius.circular(skin.radius + 2),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: skin.panel,
              borderRadius: BorderRadius.circular(skin.radius),
              border: Border.all(color: skin.accent.withValues(alpha: 0.6), width: 1),
            ),
            child: Row(
              children: [
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: skin.accent, letterSpacing: 2)),
                const SizedBox(width: 8),
                Expanded(
                  child: showScore
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: _pop(s, TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: skin.onPanel), k: ValueKey('score-$s')),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 6),
                Flexible(

                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('最高 ', style: TextStyle(fontSize: 12, color: skin.onPanel.withValues(alpha: 0.65))),
                        _pop(b, TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

      case HudStyle.spaceHud:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: CustomPaint(
            painter: _BracketPainter(skin.accent),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: skin.panel.withValues(alpha: 0.72), borderRadius: BorderRadius.circular(4)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: skin.accent, letterSpacing: 3, fontFamily: 'monospace')),
                        if (showScore)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _pop(s, TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: skin.onPanel, fontFamily: 'monospace', height: 1.08, shadows: [Shadow(color: skin.accent.withValues(alpha: 0.8), blurRadius: 8)]), k: ValueKey('score-$s')),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('BEST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: skin.accent2, letterSpacing: 3, fontFamily: 'monospace')),
                      _pop(b, TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: skin.onPanel, fontFamily: 'monospace'), k: ValueKey('best-$b')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

      case HudStyle.cabinet:
        final hi = b.padLeft(6, '0');
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: skin.panel,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: skin.accent.withValues(alpha: 0.6), width: 1.5),
          ),
          child: Row(
            children: [
              if (showScore) ...[
                Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: skin.accent2, letterSpacing: 2, fontFamily: 'monospace')),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _pop(s.padLeft(6, '0'), TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: skin.accent, letterSpacing: 3, fontFamily: 'monospace', height: 1.1), k: ValueKey('score-$s')),
                  ),
                ),
              ] else
                const Spacer(),
              const SizedBox(width: 8),
              Text('HI ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: skin.accent2, letterSpacing: 1.5, fontFamily: 'monospace')),
              _pop(hi, TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: skin.accent2, letterSpacing: 1.5, fontFamily: 'monospace'), k: ValueKey('best-$b')),
            ],
          ),
        );

      case HudStyle.woodSign:
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [skin.panel, Color.lerp(skin.panel, skin.accent2, 0.28)!],
            ),
            borderRadius: BorderRadius.circular(skin.radius),
            border: Border.all(color: Color.lerp(skin.accent2, Colors.black, 0.15)!, width: 2),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 6, offset: const Offset(0, 3))],
          ),
          child: Stack(
            children: [
              // 两个小钉帽
              Positioned(left: 10, top: 6, child: _nail(skin)),
              Positioned(right: 10, top: 6, child: _nail(skin)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: skin.onPanel.withValues(alpha: 0.72), letterSpacing: 1.5)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: showScore
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _pop(s, TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: skin.onPanel), k: ValueKey('score-$s')),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 6),
                    Container(width: 1.5, height: 18, color: skin.onPanel.withValues(alpha: 0.22)),
                    const SizedBox(width: 6),
                    Flexible(

                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('最高 ', style: TextStyle(fontSize: 12, color: skin.onPanel.withValues(alpha: 0.65))),
                            _pop(b, TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case HudStyle.glassPill:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: skin.panel.withValues(alpha: skin.dark ? 0.62 : 0.84),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: skin.onBg.withValues(alpha: 0.16), width: 1),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: skin.dark ? 0.25 : 0.10), blurRadius: 12, offset: const Offset(0, 3))],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: skin.onPanel.withValues(alpha: 0.65))),
                    const SizedBox(width: 10),
                    if (showScore) _pop(s, TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: skin.onPanel, height: 1.05), k: ValueKey('score-$s')),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: skin.accent.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('最高 ', style: TextStyle(fontSize: 11, color: skin.onPanel.withValues(alpha: 0.7))),
                          _pop(b, TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: skin.onPanel), k: ValueKey('best-$b')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

      case HudStyle.splitVs:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [skin.accent, Color.lerp(skin.accent, Colors.black, 0.25)!]),
                    borderRadius: BorderRadius.circular(skin.radius),
                  ),
                  child: Row(
                    children: [
                      Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: skin.onAccent.withValues(alpha: 0.9))),
                      const SizedBox(width: 4),
                      Expanded(
                        child: showScore
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: _pop(s, TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: skin.onAccent, height: 1.05), k: ValueKey('score-$s')),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 7),
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [skin.accent, skin.accent2]),
                ),
                child: const Text('VS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: skin.accent2.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(skin.radius),
                  ),
                  child: Row(
                    children: [
                      Text('最高', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: inkOn(skin.accent2).withValues(alpha: 0.9))),
                      const SizedBox(width: 4),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: _pop(b, TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: inkOn(skin.accent2), height: 1.05), k: ValueKey('best-$b')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _capsule({required Color bg, required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: skin.onBg.withValues(alpha: 0.18)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: child,
      );

  Widget _nail(GameSkin s) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: s.accent.withValues(alpha: 0.8),
          border: Border.all(color: Colors.black.withValues(alpha: 0.25), width: 0.8),
        ),
      );
}

/// 科幻 HUD 四角括号。
class _BracketPainter extends CustomPainter {
  final Color color;
  _BracketPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.square;
    const l = 14.0;
    // 左上
    canvas.drawPath(Path()..moveTo(0, l)..lineTo(0, 0)..lineTo(l, 0), p);
    // 右上
    canvas.drawPath(Path()..moveTo(size.width - l, 0)..lineTo(size.width, 0)..lineTo(size.width, l), p);
    // 左下
    canvas.drawPath(Path()..moveTo(0, size.height - l)..lineTo(0, size.height)..lineTo(l, size.height), p);
    // 右下
    canvas.drawPath(Path()..moveTo(size.width - l, size.height)..lineTo(size.width, size.height)..lineTo(size.width, size.height - l), p);
  }

  @override
  bool shouldRepaint(covariant _BracketPainter oldDelegate) => oldDelegate.color != color;
}
