import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/engine/skin.dart';
import 'package:offplay/engine/skin_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v2.2：每款游戏独立界面皮肤测试。
/// 覆盖：140 款皮肤签名互不重复、13 种 HUD 布局均被使用且可渲染、
/// 14 种底纹均可绘制、全部游戏页面用各自皮肤正常构建（不溢出 / 不抛异常）、
/// 重点游戏皮肤与同类主流游戏风格对应、未知游戏走紫色兜底皮肤。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();
  });

  final all = [...kGames, ...kTwoPlayerGames];

  GameSkin dummy(HudStyle hud, DecoKind deco) => GameSkin(
        id: 'test_${hud.name}_${deco.name}',
        family: 't',
        bg: const [Color(0xFF2563EB), Color(0xFF1E3A8A)],
        panel: Colors.white,
        accent: const Color(0xFFFFC107),
        accent2: const Color(0xFFEF4444),
        hud: hud,
        deco: deco,
      );

  group('v2.2 皮肤表', () {
    test('140 款游戏皮肤签名互不重复', () {
      expect(all.length, 140);
      final seen = <String, String>{};
      for (final g in all) {
        final sk = GameSkin.of(g.id);
        expect(seen.containsKey(sk.signature), isFalse,
            reason: '${g.id} 与 ${seen[sk.signature]} 皮肤完全重复');
        seen[sk.signature] = g.id;
      }
      expect(seen.length, 140);
    });

    test('每款皮肤字段合法：双色以上渐变、HUD 与底纹枚举齐全', () {
      for (final g in all) {
        final sk = GameSkin.of(g.id);
        expect(sk.id, g.id);
        expect(sk.bg.length, greaterThanOrEqualTo(2), reason: g.id);
        expect(sk.onPanel, isA<Color>());
        expect(sk.onBg, isA<Color>());
        expect(sk.onAccent, isA<Color>());
        expect(sk.radius, greaterThanOrEqualTo(8));
      }
    });

    test('13 种 HUD 布局全部被内置游戏使用', () {
      final used = <HudStyle>{};
      for (final g in all) {
        used.add(GameSkin.of(g.id).hud);
      }
      expect(used.length, HudStyle.values.length);
      expect(HudStyle.values.length, 13);
      for (final h in HudStyle.values) {
        expect(used.contains(h), isTrue, reason: 'HUD 样式 ${h.name} 没有任何游戏使用');
      }
    });

    test('14 种底纹全部被内置游戏使用', () {
      final used = <DecoKind>{};
      for (final g in all) {
        used.add(GameSkin.of(g.id).deco);
      }
      for (final d in DecoKind.values) {
        expect(used.contains(d), isTrue, reason: '底纹 ${d.name} 没有任何游戏使用');
      }
      expect(DecoKind.values.length, 14);
    });

    test('重点指定游戏拥有各自独立的界面皮肤', () {
      // 用户点名必做的：T-Rex、合成大西瓜三款
      final must = ['trex', 'suika_fruit', 'suika_drink', 'suika_fast'];
      final sigs = must.map((id) => GameSkin.of(id).signature).toSet();
      expect(sigs.length, must.length);
      // 合成大西瓜系列保持奶油浅色系
      final suika = GameSkin.of('suika_fruit');
      expect(suika.hud, HudStyle.candyPills);
      expect(suika.dark, isFalse);
      // T-Rex 参考地铁跑酷式顶栏胶囊
      final trex = GameSkin.of('trex');
      expect(trex.hud, HudStyle.subwayHud);
    });

    test('参考主流同类游戏的精选皮肤布局正确', () {
      expect(GameSkin.of('tetris').hud, HudStyle.neonFrame);
      expect(GameSkin.of('tetris').dark, isTrue);
      expect(GameSkin.of('match3_fruit').hud, HudStyle.candyRibbon);
      expect(GameSkin.of('triple_tile').hud, HudStyle.grassBoard);
      expect(GameSkin.of('block_blast').deco, DecoKind.grid);
      expect(GameSkin.of('pacman').hud, HudStyle.cabinet);
      expect(GameSkin.of('sudoku_easy').hud, HudStyle.paperLine);
      expect(GameSkin.of('mahjong').hud, HudStyle.goldFelt);
      expect(GameSkin.of('p2_pong').hud, HudStyle.splitVs);
      expect(GameSkin.of('flappy').hud, HudStyle.subwayHud);
    });

    test('未知 / 第三方游戏走紫色兜底皮肤，且与内置皮肤不冲突', () {
      final fb = GameSkin.of('third_party_unknown_game');
      expect(fb.id, 'third_party_unknown_game');
      expect(fb.signature, GameSkin.fallback('third_party_unknown_game').signature);
      expect(fb.dark, isTrue);
      for (final g in all) {
        expect(GameSkin.of(g.id).signature, isNot(fb.signature));
      }
    });
  });

  group('v2.2 皮肤组件渲染', () {
    testWidgets('13 种 HUD 布局在 320 窄屏均可渲染且不溢出', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final h in HudStyle.values) {
        final sk = dummy(h, DecoKind.none);
        final errs = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final s = d.exceptionAsString();
          if (!errs.contains(s)) errs.add(s);
        };
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: SkinBackdrop(skin: sk, child: Column(children: [SkinHud(skin: sk, label: '得分', score: 12345, best: 99999, showScore: true)])))));
        await tester.pump(const Duration(milliseconds: 200));
        FlutterError.onError = old;
        expect(errs, isEmpty, reason: '${h.name}: ${errs.take(1).join(' | ')}');
        expect(find.textContaining('12345'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('不显示得分时（showScore=false）HUD 不渲染分值', (tester) async {
      final sk = dummy(HudStyle.candyPills, DecoKind.dots);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SkinHud(skin: sk, label: '得分', score: 321, best: 654, showScore: false))));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('321'), findsNothing);
    });

    testWidgets('14 种底纹背景均可绘制不报错', (tester) async {
      for (final d in DecoKind.values) {
        final sk = dummy(HudStyle.glassPill, d);
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: SkinBackdrop(skin: sk, child: const SizedBox.expand()))));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('顶栏：返回 / 暂停 / 重开三个按钮与标题均可渲染', (tester) async {
      final sk = dummy(HudStyle.splitVs, DecoKind.checkers);
      var back = 0, pause = 0, restart = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SkinTopBar(skin: sk, title: '测试游戏', paused: false, over: false, onBack: () => back++, onPause: () => pause++, onRestart: () => restart++),
        ),
      ));
      expect(find.text('测试游戏'), findsOneWidget);
      await tester.tap(find.byTooltip('暂停'));
      await tester.tap(find.byTooltip('重新开始'));
      await tester.tap(find.byType(BackButton));
      expect(back, 1);
      expect(pause, 1);
      expect(restart, 1);
    });
  });

  group('v2.2 全部游戏页面使用独立皮肤', () {
    testWidgets('140 款游戏均用各自皮肤骨架构建，标题与 HUD 都显示', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final g in all) {
        final errs = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final s = d.exceptionAsString();
          if (!errs.contains(s)) errs.add(s);
        };
        await tester.pumpWidget(MaterialApp(home: g.build()));
        await tester.pump(const Duration(milliseconds: 30));
        FlutterError.onError = old;
        expect(errs, isEmpty, reason: '${g.id}: ${errs.take(1).join(' | ')}');
        expect(find.byType(SkinBackdrop), findsOneWidget, reason: g.id);
        expect(find.byType(SkinTopBar), findsOneWidget, reason: g.id);
        expect(find.byType(SkinHud), findsOneWidget, reason: g.id);
        final bar = tester.widget<SkinTopBar>(find.byType(SkinTopBar));
        expect(bar.title, isNotEmpty, reason: g.id);
        expect(find.text(bar.title), findsOneWidget, reason: g.id);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });

    testWidgets('各游戏页面实际取到自己的皮肤（不是统一一套）', (tester) async {
      final got = <String>{};
      for (final g in [kGames.first, kGames[30], kGames[60], kGames[100], kTwoPlayerGames.first]) {
        await tester.pumpWidget(MaterialApp(home: g.build()));
        await tester.pump(const Duration(milliseconds: 20));
        final bd = tester.widget<SkinBackdrop>(find.byType(SkinBackdrop));
        expect(bd.skin.id, g.id);
        got.add(bd.skin.signature);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      expect(got.length, 5);
    });
  });
}
