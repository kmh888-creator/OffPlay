import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';

/// 像素机器人：每款游戏在手机竖屏下渲染 → 检查画面非空白 → 随机交互 → 检查画面是否发生变化。
/// 结果输出到 stdout 的 BOT_RESULT 行，便于统计「无响应/空白」的游戏。
Future<Uint8List?> grab(WidgetTester tester, GlobalKey key) async {
  final ro = key.currentContext?.findRenderObject();
  if (ro is! RenderRepaintBoundary) return null;
  final bytes = await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 0.3);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    return bd?.buffer.asUint8List();
  });
  return bytes;
}

int diffPixels(Uint8List a, Uint8List b) {
  if (a.length != b.length) return 1 << 20;
  var diff = 0;
  for (var i = 0; i < a.length; i += 4) {
    if ((a[i] - b[i]).abs() > 6 || (a[i + 1] - b[i + 1]).abs() > 6 || (a[i + 2] - b[i + 2]).abs() > 6) diff++;
  }
  return diff;
}

int uniqueColors(Uint8List a) {
  final set = <int>{};
  for (var i = 0; i < a.length; i += 4) {
    if (a[i + 3] < 8) continue;
    set.add((a[i] >> 3) << 10 | (a[i + 1] >> 3) << 5 | (a[i + 2] >> 3));
    if (set.length > 40) break;
  }
  return set.length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = <GameEntry>[...kGames, ...kTwoPlayerGames];
  final results = <String>[];

  for (final g in all) {
    testWidgets('bot ${g.id}', (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(home: RepaintBoundary(key: key, child: g.build())));
      await tester.pump(const Duration(milliseconds: 200));
      final base = await grab(tester, key);
      if (base == null) {
        results.add('${g.id}\tNO_IMAGE');
        return;
      }
      final uc = uniqueColors(base);
      // 交互序列：网格点击 + 四方向滑动 + 中央长拖
      final w = 412.0, h = 915.0;
      final acts = <Future<void> Function()>[];
      for (final fy in [0.35, 0.5, 0.62, 0.75, 0.88]) {
        for (final fx in [0.2, 0.5, 0.8]) {
          acts.add(() => tester.tapAt(Offset(w * fx, h * fy)));
        }
      }
      acts.add(() => tester.dragFrom(Offset(w * 0.5, h * 0.6), const Offset(150, 0)));
      acts.add(() => tester.dragFrom(Offset(w * 0.7, h * 0.5), const Offset(0, 180)));
      acts.add(() => tester.dragFrom(Offset(w * 0.5, h * 0.7), const Offset(-160, -60)));
      acts.add(() => tester.dragFrom(Offset(w * 0.3, h * 0.5), const Offset(0, -200)));
      acts.add(() => tester.longPressAt(Offset(w * 0.5, h * 0.6)));
      var changes = 0;
      var prev = base;
      for (final a in acts) {
        try {
          await a();
        } catch (_) {}
        await tester.pump(const Duration(milliseconds: 120));
        final cur = await grab(tester, key);
        if (cur != null && diffPixels(prev, cur) > 3) changes++;
        if (cur != null) prev = cur;
      }
      await tester.pump(const Duration(milliseconds: 600));
      final end = await grab(tester, key);
      final anim = end != null ? diffPixels(prev, end) : 0;
      results.add('${g.id}\tcolors=$uc\tchanges=$changes\tanim=$anim');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('BOT_RESULTS_BEGIN\n${results.join('\n')}\nBOT_RESULTS_END');
  });
}
