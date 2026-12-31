import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';

/// 冒烟测试：逐款构建游戏页面，确认 initState / build / 若干 tick 不抛异常。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final g in kGames) {
    testWidgets('smoke ${g.id}', (tester) async {
      await tester.pumpWidget(MaterialApp(home: g.build()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
