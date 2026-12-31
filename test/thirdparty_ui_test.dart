import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/devtools.dart';
import 'package:offplay/main.dart';
import 'package:offplay/packager_page.dart';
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

  testWidgets('设置页出现第三方游戏、导出游戏与开发者入口', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SettingsPage()));
    await tester.pump();
    expect(find.text('第三方游戏'), findsOneWidget);
    expect(find.text('导出游戏'), findsOneWidget);
    expect(find.text('开发者'), findsNWidgets(2)); // 分组标题 + 入口行
    expect(find.textContaining('v1.7.0'), findsWidgets);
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

  testWidgets('v1.6 开发者页：非 Android 走内置打包器入口', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    expect(DevTools.isAndroidNative, isFalse);
    await tester.pumpWidget(const MaterialApp(home: DeveloperPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('打开'), findsOneWidget);
    expect(find.textContaining('已内置在本 App 里'), findsOneWidget);
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(PackagerPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(DeveloperPage), findsOneWidget);
  });

  testWidgets('v1.6 内置打包器：图文教程 4 步齐全', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PackagerPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('新手图文教程'), findsOneWidget);
    for (final no in ['第 1 步', '第 2 步', '第 3 步', '第 4 步']) {
      expect(find.textContaining(no), findsOneWidget, reason: no);
    }
    // 4 张教程插画（Image.asset）
    expect(find.byType(Image), findsNWidgets(4));
    expect(find.textContaining('常见问题'), findsOneWidget);
  });

  testWidgets('v1.6 内置打包器：模板切换 + 校验 + 试玩', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PackagerPage()));
    await tester.pump(const Duration(milliseconds: 100));

    // 切到「制作游戏」
    await tester.tap(find.text('制作游戏'));
    await tester.pumpAndSettle();
    expect(find.text('🍎 接苹果'), findsOneWidget);
    expect(find.text('🧱 打砖块'), findsOneWidget);
    expect(find.text('🐤 跳跃小鸟'), findsOneWidget);

    // 切换模板：点「🧱 打砖块」→ 名称 / 图标 / ID / 代码一起换
    await tester.tap(find.text('🧱 打砖块'));
    await tester.pump(const Duration(milliseconds: 100));
    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    // 顺序：图标、名称、简介、作者、ID、代码
    expect(fields[0].controller!.text, '🧱');
    expect(fields[1].controller!.text, '打砖块');
    expect(fields[4].controller!.text, 'tp_breakout');
    expect(fields[5].controller!.text, contains('void draw(Canvas g)'));

    // 清空脚本 → 校验提示，不进入游戏
    fields[5].controller!.text = '';
    await tester.pump();
    await tester.tap(find.text('先试玩'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ScriptGame), findsNothing);
    expect(find.textContaining('请先写脚本'), findsOneWidget);

    // 名字清空 → 校验提示
    fields[0].controller!.text = '🎮';
    fields[5].controller!.text = 'void draw(Canvas g) { g.clear(0xFF000000); }';
    fields[1].controller!.text = '';
    await tester.pump();
    await tester.tap(find.text('先试玩'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('请填写游戏名称'), findsOneWidget);

    // 载入模板 → 试玩 → 进入内置脚本引擎
    await tester.tap(find.text('🍎 接苹果'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('先试玩'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ScriptGame), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('v1.6 内置打包器：脚本速查页可渲染', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PackagerPage()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('脚本速查'));
    await tester.pumpAndSettle();
    expect(find.textContaining('第三方游戏是什么'), findsWidgets);
  });

  test('v1.6 版本号与打包器模板一致', () {
    expect(kAppVersion, '1.7.0');
    expect(kSampleCatch, contains('void draw(Canvas g)'));
  });
}
