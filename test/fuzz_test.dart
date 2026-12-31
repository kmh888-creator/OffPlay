import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';

/// 交互模糊测试：在手机竖屏尺寸下随机点击/拖动每一款游戏，收集所有 FlutterError（崩溃、溢出等）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = <GameEntry>[...kGames, ...kTwoPlayerGames];
  final errors = <String, List<String>>{};

  for (final g in all) {
    testWidgets('fuzz ${g.id}', (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final captured = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final s = d.exceptionAsString();
        if (!captured.contains(s)) captured.add(s);
      };
      final rnd = math.Random(g.id.hashCode);
      await tester.pumpWidget(MaterialApp(home: g.build()));
      await tester.pump(const Duration(milliseconds: 120));
      final size = tester.view.physicalSize / tester.view.devicePixelRatio;
      for (var i = 0; i < 40; i++) {
        final kind = rnd.nextInt(4);
        final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
        try {
          if (kind == 0) {
            await tester.tapAt(p);
          } else if (kind == 1) {
            await tester.dragFrom(p, Offset(rnd.nextDouble() * 120 - 60, rnd.nextDouble() * 120 - 60));
          } else if (kind == 2) {
            await tester.timedDragFrom(p, Offset(rnd.nextDouble() * 200 - 100, rnd.nextDouble() * 200 - 100), const Duration(milliseconds: 80));
          }
        } catch (e) {
          captured.add('TESTERR $e');
        }
        await tester.pump(const Duration(milliseconds: 60));
      }
      // 重新开始按钮
      try {
        final rb = find.byTooltip('重新开始');
        if (rb.evaluate().isNotEmpty) {
          await tester.tap(rb.first);
          await tester.pump(const Duration(milliseconds: 120));
        }
      } catch (_) {}
      FlutterError.onError = old;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      if (captured.isNotEmpty) errors[g.id] = captured;
      expect(captured, isEmpty, reason: '${g.id}: ${captured.take(3).join(' || ')}');
    });
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('FUZZ_FAILED_GAMES: ${errors.keys.toList()}');
  });
}
