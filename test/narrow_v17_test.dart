import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/main.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';

/// v1.7：窄屏（320×568 逻辑像素，相当于旧款小屏手机）下不能出现 RenderFlex 溢出等布局报错。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = <GameEntry>[...kGames, ...kTwoPlayerGames];
  final errors = <String, List<String>>{};

  Future<List<String>> capture(WidgetTester tester, Future<void> Function() body) async {
    final captured = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final s = d.exceptionAsString();
      if (!captured.contains(s)) {
        captured.add(s);
        // ignore: avoid_print
        print('DETAIL>>> ${d.toString()}');
      }
    };
    try {
      await body();
    } finally {
      FlutterError.onError = old;
    }
    return captured;
  }

  for (final g in all) {
    testWidgets('narrow ${g.id}', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      final cap = await capture(tester, () async {
        await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.classic, kSeedColors[0]), home: g.build()));
        await tester.pump(const Duration(milliseconds: 150));
        // 点一下画面中部，让部分游戏进入下一状态（如选中、弹窗等）
        await tester.tapAt(const Offset(160, 300));
        await tester.pump(const Duration(milliseconds: 120));
        // 排空延时回调（如棋类 AI 的 180~400ms 延迟），避免测试结束时残留定时器
        await tester.pump(const Duration(milliseconds: 600));
      });
      await tester.pumpWidget(const SizedBox());
      if (cap.isNotEmpty) errors[g.id] = cap;
      expect(cap, isEmpty, reason: '${g.id}: ${cap.take(2).join(' || ')}');
    });
  }

  for (final s in AppStyle.values) {
    testWidgets('narrow home/settings ${s.name}', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await AppTheme.setStyle(s);
      await AppTheme.setDualMode(false);
      final cap = await capture(tester, () async {
        await tester.pumpWidget(const OffPlayApp());
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const SettingsPage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const PersonalizePage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const ModePage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const AboutPage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const DeveloperPage()));
        await tester.pump(const Duration(milliseconds: 120));
      });
      await tester.pumpWidget(const SizedBox());
      expect(cap, isEmpty, reason: '${s.name}: ${cap.take(2).join(' || ')}');
    });
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('NARROW_FAILED: ${errors.keys.toList()}');
  });
}
