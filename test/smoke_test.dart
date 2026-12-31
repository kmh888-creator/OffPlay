import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/main.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';

/// 冒烟测试：逐款构建游戏页面（含 14 款双人游戏），确认 initState / build / 若干 tick 不抛异常；
/// 同时检查 4 种风格的首页与设置页可以正常渲染。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = <GameEntry>[...kGames, ...kTwoPlayerGames];
  for (final g in all) {
    testWidgets('smoke ${g.id}', (tester) async {
      await tester.pumpWidget(MaterialApp(home: g.build()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  for (final s in AppStyle.values) {
    testWidgets('home ${s.name}', (tester) async {
      AppTheme.style.value = s;
      AppTheme.dualMode.value = false;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const HomePage()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('home dual ${s.name}', (tester) async {
      AppTheme.style.value = s;
      AppTheme.dualMode.value = true;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const HomePage()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('settings ${s.name}', (tester) async {
      AppTheme.style.value = s;
      AppTheme.dualMode.value = false;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const SettingsPage()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('personalize ${s.name}', (tester) async {
      AppTheme.style.value = s;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const PersonalizePage()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('mode & about ${s.name}', (tester) async {
      AppTheme.style.value = s;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const ModePage()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(MaterialApp(theme: buildTheme(s, const Color(0xFF4F8DF7)), home: const AboutPage()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
