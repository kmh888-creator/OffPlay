import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/main.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';
import 'package:offplay/thirdparty/pack.dart';
import 'package:offplay/thirdparty/script_game.dart';
import 'package:offplay/thirdparty/tp_samples.dart';
import 'package:offplay/thirdparty/tp_store.dart';
import 'package:offplay/thirdparty_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TpStore.debugResetMemory();
    TpStore.debugSetGames(sampleGames(now: 1000));
    AppTheme.style.value = AppStyle.classic;
    AppTheme.dualMode.value = false;
  });

  testWidgets('ScriptGame 三款示例游戏可跑、可点击拖动', (tester) async {
    for (final g in sampleGames(now: 1)) {
      await tester.pumpWidget(MaterialApp(home: ScriptGame(g)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(const Offset(200, 400));
      await tester.dragFrom(const Offset(200, 500), const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('脚本出错'), findsNothing, reason: g.id);
      expect(find.text(g.name), findsOneWidget);
      // 错误脚本：界面给出提示而不是崩溃
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('ScriptGame 遇到错误脚本显示提示并可重试', (tester) async {
    const bad = ThirdPartyGame(id: 'tp_bad', name: '坏脚本', icon: '🐞', source: 'void draw(g) { g.circle(1, 2, ); }');
    await tester.pumpWidget(const MaterialApp(home: ScriptGame(bad)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('脚本出错'), findsOneWidget);
    expect(find.textContaining('语法错误'), findsOneWidget);
  });

  testWidgets('设置页出现第三方游戏与导出游戏入口', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsPage()));
    await tester.pump();
    expect(find.text('第三方游戏'), findsOneWidget);
    expect(find.text('导出游戏'), findsOneWidget);
    expect(find.textContaining('v1.4.0'), findsWidgets);
  });

  testWidgets('第三方游戏页显示已导入列表、可进入游戏、可删除', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ThirdPartyPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('已导入（3 款）'), findsOneWidget);
    expect(find.text('接苹果'), findsOneWidget);
    expect(find.text('打砖块'), findsOneWidget);
    // 进入游戏
    await tester.tap(find.text('接苹果'));
    await tester.pumpAndSettle();
    expect(find.byType(ScriptGame), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // 删除
    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();
    expect(find.text('已导入（2 款）'), findsOneWidget);
  });

  testWidgets('导出游戏页可勾选/全选并在底部显示数量', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ExportPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('导出所选（3 款）'), findsOneWidget);
    await tester.tap(find.text('取消全选'));
    await tester.pump();
    expect(find.textContaining('导出所选（0 款）'), findsOneWidget);
    await tester.tap(find.text('全选'));
    await tester.pump();
    expect(find.textContaining('导出所选（3 款）'), findsOneWidget);
    await tester.tap(find.text('打砖块'));
    await tester.pump();
    expect(find.textContaining('导出所选（2 款）'), findsOneWidget);
  });

  testWidgets('脚本说明页可渲染', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ScriptDocPage()));
    await tester.pump();
    expect(find.textContaining('.offpack'), findsWidgets);
  });

  testWidgets('首页单人模式出现「第三方」分类，双人模式不出现', (tester) async {
    AppTheme.style.value = AppStyle.classic;
    AppTheme.dualMode.value = false;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.classic, const Color(0xFF4F8DF7)), home: const HomePage()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('第三方'), findsWidgets);
    // 点击「第三方」分类后只显示第三方游戏
    await tester.tap(find.text('第三方').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('接苹果'), findsOneWidget);
    AppTheme.dualMode.value = true;
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('第三方'), findsNothing);
    expect(find.text('接苹果'), findsNothing);
  });
}
