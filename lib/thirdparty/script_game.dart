import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/base.dart';
import 'pack.dart';
import 'script_lang.dart';

/// 把脚本里的 0xAARRGGBB 数字转成 Color；若没写 alpha（<= 0xFFFFFF）自动补 0xFF。
Color scriptColor(int v) {
  var c = v & 0xFFFFFFFF;
  if (c <= 0xFFFFFF) c |= 0xFF000000;
  return Color(c);
}

class _UiCanvas implements ScriptCanvas {
  final Canvas c;
  @override
  final double width;
  @override
  final double height;
  _UiCanvas(this.c, this.width, this.height);

  @override
  void clear(int color) {
    c.drawRect(Rect.fromLTWH(0, 0, width, height), pFill(scriptColor(color)));
  }

  @override
  void rect(double x, double y, double w, double h, int color, double radius) {
    if (w <= 0 || h <= 0) return;
    final r = radius.clamp(0.0, (w < h ? w : h) / 2);
    dRect(c, Rect.fromLTWH(x, y, w, h), scriptColor(color), r);
  }

  @override
  void circle(double x, double y, double r, int color) {
    if (r <= 0) return;
    dCircle(c, Offset(x, y), r, scriptColor(color));
  }

  @override
  void line(double x1, double y1, double x2, double y2, int color, double stroke) {
    if (stroke <= 0) stroke = 1;
    c.drawLine(Offset(x1, y1), Offset(x2, y2), pStroke(scriptColor(color), stroke));
  }

  @override
  void text(String s, double x, double y, double size, int color, int align) {
    if (s.isEmpty) return;
    dText(c, s, Offset(x, y), size <= 0 ? 12 : size, scriptColor(color), align: align.clamp(0, 2));
  }

  @override
  void emoji(String e, double x, double y, double size) {
    if (e.isEmpty) return;
    dEmoji(c, e, Offset(x, y), size <= 0 ? 20 : size);
  }
}

String _fmtErr(Object e) {
  final s = e.toString();
  return s.length > 220 ? '${s.substring(0, 220)}…' : s;
}

/// 第三方脚本游戏（运行时由 [ScriptVm] 解释执行，无需重新编译 App）。
class ScriptGame extends ArcadeGame {
  final ThirdPartyGame game;
  const ScriptGame(this.game, {super.key});

  @override
  State<ScriptGame> createState() => _ScriptGameState();
}

class _ScriptGameState extends ArcadeState<ScriptGame> {
  ScriptVm? _vm;
  String? _err;
  double _w = 360, _h = 640;
  bool _started = false;
  bool _failScheduled = false;

  @override
  String get id => widget.game.id;
  @override
  String get title => widget.game.name;
  @override
  String get hint => widget.game.desc.isNotEmpty
      ? widget.game.desc
      : '第三方游戏${widget.game.author.isNotEmpty ? ' · 作者：${widget.game.author}' : ''}';
  @override
  Duration get tick => const Duration(milliseconds: 16);

  @override
  void reset() {
    _err = null;
    _started = false;
    _failScheduled = false;
    try {
      final vm = ScriptVm(seed: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF);
      vm.onFinish = (msg) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !over) end(msg ?? '游戏结束');
        });
      };
      vm.setCanvasSize(_w, _h);
      vm.load(widget.game.source);
      _vm = vm;
    } catch (e) {
      _vm = null;
      _err = _fmtErr(e);
    }
  }

  void _fail(Object e) {
    _err = _fmtErr(e);
    _vm = null;
    if (!_failScheduled) {
      _failScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !over) end('脚本出错');
      });
    }
  }

  void _call(String hook, List<Object?> args) {
    final vm = _vm;
    if (vm == null || _err != null || over || paused) return;
    try {
      vm.callHook(hook, args);
    } catch (e) {
      _fail(e);
      setState(() {});
    }
  }

  @override
  void step() {
    final vm = _vm;
    if (vm == null || _err != null) return;
    try {
      if (!_started) {
        vm.setCanvasSize(_w, _h);
        vm.callHook('init', const []);
        _started = true;
      }
      vm.callHook('update', const [0.016]);
      final s = vm.globals['score'];
      final ns = s is num ? s.toInt().clamp(0, 999999999) : 0;
      if (ns != score || _started) {
        setState(() => score = ns);
      }
    } catch (e) {
      _fail(e);
      setState(() {});
    }
  }

  @override
  Widget play(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return LayoutBuilder(builder: (ctx, cs) {
      _w = cs.maxWidth;
      _h = cs.maxHeight;
      final err = _err;
      if (err != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🐞', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 8),
                Text('脚本出错', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: fg)),
                const SizedBox(height: 6),
                Text(err, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.7))),
                const SizedBox(height: 10),
                Text('点右上角“重新开始”可重试，或回到“第三方游戏”删除/更新该游戏。',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: fg.withValues(alpha: 0.55))),
              ],
            ),
          ),
        );
      }
      return SizedBox.expand(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _call('onTap', [d.localPosition.dx, d.localPosition.dy]),
          onPanUpdate: (d) => _call('onDrag', [d.localPosition.dx, d.localPosition.dy, d.delta.dx, d.delta.dy]),
          onPanEnd: (_) => _call('onRelease', const []),
          child: ClipRect(
            child: CustomPaint(
              painter: Painter2((cv, sz) {
                final vm = _vm;
                if (vm == null) return;
                try {
                  vm.setCanvasSize(sz.width, sz.height);
                  vm.callHook('draw', [_UiCanvas(cv, sz.width, sz.height)]);
                } catch (e) {
                  if (_err == null) {
                    _err = _fmtErr(e);
                    _vm = null;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() {});
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !over) end('脚本出错');
                    });
                  }
                }
              }),
            ),
          ),
        ),
      );
    });
  }
}

/// 让 `dart:ui` 的 Canvas 类型在非绘制环境（如测试）也可被引用。
typedef ScriptUiCanvas = ui.Canvas;
