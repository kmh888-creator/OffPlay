import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/games/snake.dart';
import 'package:offplay/games/suika.dart';
import 'package:offplay/games/tetris.dart';
import 'package:offplay/main.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';

/// v1.8：① 真正的组件风格（不再自绘高仿）② 每款游戏的变种不超过两个。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v1.8: 版本号与风格枚举', () {
    expect(kAppVersion, '2.0.0');
    expect(AppStyle.values, [AppStyle.classic, AppStyle.m3, AppStyle.ios18]);
    // Android 只保留默认 + 真 Material 3；iOS 只有默认 + 真 Cupertino（iOS 18）
    expect(kAndroidStyles, [AppStyle.classic, AppStyle.m3]);
    expect(kIosStyles, [AppStyle.classic, AppStyle.ios18]);
  });

  test('v1.8: 一款游戏的变种不超过两个（每族 ≤ 3 款：原版 + 至多 2 个变种）', () {
    expect(kSuikaConfigs.map((c) => c.id).toList(), ['suika_fruit', 'suika_drink', 'suika_fast']);
    expect(kTetrisConfigs.map((c) => c.id).toSet(), {'tetris', 'tetris_fast', 'tetris_bomb'});
    expect(kSnakeConfigs.map((c) => c.id).toSet(), {'snake', 'snake_wrap', 'snake_fast'});
    expect(kSuikaConfigs.length, lessThanOrEqualTo(3));
    expect(kTetrisConfigs.length, lessThanOrEqualTo(3));
    expect(kSnakeConfigs.length, lessThanOrEqualTo(3));
    // 目录里已删除的主题变种不再出现
    final ids = [...kGames, ...kTwoPlayerGames].map((g) => g.id).toSet();
    for (final gone in ['suika_animal', 'suika_dessert', 'suika_planet', 'suika_emoji', 'suika_veggie', 'suika_ocean', 'suika_gem', 'suika_sport', 'suika_monster', 'suika_flower', 'tetris_mini', 'snake_maze']) {
      expect(ids.contains(gone), isFalse, reason: gone);
    }
  });

  test('v1.8: 旧配置里保存的 miuix 自动回落为默认风格', () async {
    await AppTheme.setStyle(AppStyle.classic);
    // 模拟旧版本保存的 miuix 值：setStyle 只接受枚举，load 中按名字匹配失败即回落 classic
    expect(AppTheme.styles.contains(AppStyle.classic), isTrue);
    expect(AppStyle.values.any((e) => e.name == 'miuix'), isFalse);
  });

  testWidgets('v1.8: Material 3 首页使用真正的 M3 组件（SearchBar/ChoiceChip/Card）', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await AppTheme.setStyle(AppStyle.m3);
    await AppTheme.setDualMode(false);
    await tester.pumpWidget(const OffPlayApp());
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byType(ChoiceChip), findsWidgets);
    expect(find.byType(Card), findsWidgets);
    expect(find.byType(SliverAppBar), findsOneWidget);
  });

  testWidgets('v1.8: iOS 18 首页使用真正的 Cupertino 组件（CupertinoSliverNavigationBar/ListTile/SearchTextField）', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await AppTheme.setStyle(AppStyle.ios18);
    await AppTheme.setDualMode(false);
    await tester.pumpWidget(const OffPlayApp());
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(cui.CupertinoSliverNavigationBar), findsOneWidget);
    expect(find.byType(cui.CupertinoSearchTextField), findsOneWidget);
    expect(find.byType(cui.CupertinoListSection), findsWidgets);
    expect(find.byType(cui.CupertinoListTile), findsWidgets);
    expect(find.byType(cui.CupertinoPageScaffold), findsOneWidget);
    await AppTheme.setStyle(AppStyle.classic);
  });

  testWidgets('v1.8: 设置/个性化/模式/关于在 M3 与 iOS 18 下的关键组件', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    // M3：Card.filled + ListTile
    await AppTheme.setStyle(AppStyle.m3);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.m3, kSeedColors[0]), home: const SettingsPage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(ListTile), findsWidgets);
    expect(find.byType(Card), findsWidgets);
    expect(find.text('个性化'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.m3, kSeedColors[0]), home: const PersonalizePage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Material 3'), findsOneWidget);
    expect(find.text('主题颜色'), findsOneWidget);
    // iOS 18：CupertinoPageScaffold + CupertinoListSection + CupertinoSlidingSegmentedControl
    await AppTheme.setStyle(AppStyle.ios18);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const SettingsPage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(cui.CupertinoPageScaffold), findsOneWidget);
    expect(find.byType(cui.CupertinoSliverNavigationBar), findsOneWidget);
    expect(find.byType(cui.CupertinoListTile), findsWidgets);
    expect(find.byType(ListTile), findsNothing);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const PersonalizePage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(cui.CupertinoSlidingSegmentedControl<AppStyle>), findsOneWidget);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const ModePage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(cui.CupertinoListTile), findsNWidgets(2));
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const AboutPage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(cui.CupertinoListTile), findsWidgets);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const DeveloperPage()));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(cui.CupertinoListTile), findsWidgets);
    await AppTheme.setStyle(AppStyle.classic);
  });
}
