import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/engine/anim.dart';
import 'package:offplay/engine/base.dart';
import 'package:offplay/favorites.dart';
import 'package:offplay/games/arcade.dart';
import 'package:offplay/games/match.dart';
import 'package:offplay/games/puzzle.dart';
import 'package:offplay/games/snake.dart';
import 'package:offplay/games/suika.dart';
import 'package:offplay/games/tetris.dart';
import 'package:offplay/main.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 测试用最小游戏：点一下就算“游戏结束”（用来验证结算浮层入场动画与分数弹跳）。
class _EndGame extends ArcadeGame {
  const _EndGame();
  @override
  State<_EndGame> createState() => _EndGameState();
}

class _EndGameState extends ArcadeState<_EndGame> {
  @override
  String get id => 'test_end_v20';
  @override
  String get title => '结束测试';
  @override
  void reset() => score = 0;
  @override
  Widget play(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          score += 7;
          end('测试结束');
        },
        child: const SizedBox(width: 120, height: 120, child: ColoredBox(color: Colors.white10)),
      );
}

/// 找到游戏画面所在的画布（Painter2）。
final Finder _board = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Painter2);

Future<void> _pumpFrames(WidgetTester tester, int ms, {int step = 16}) async {
  for (var t = 0; t < ms; t += step) {
    await tester.pump(Duration(milliseconds: step));
  }
}

Future<void> _pumpHome(WidgetTester tester, {Size size = const Size(412 * 2, 915 * 2)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const OffPlayApp());
  await tester.pump(const Duration(milliseconds: 150));
}

/// 收集一段操作里产生的所有 FlutterError（RenderFlex 溢出、绘制异常等）。
Future<List<String>> _captureErrors(WidgetTester tester, Future<void> Function() body) async {
  final captured = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    final s = d.exceptionAsString();
    if (!captured.contains(s)) captured.add(s);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return captured;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState.init();
    FavStore.debugReset();
    FavStore.reload();
    AppTheme.isIOS = false;
    await AppTheme.setStyle(AppStyle.classic);
    await AppTheme.setDualMode(false);
  });

  // ============================ 一、收藏（长按弹窗 + 持久化 + 收藏分类） ============================
  group('v2.0 收藏：存储', () {
    test('toggle 收藏 / 取消收藏，并写入本地 SharedPreferences', () async {
      expect(FavStore.count, 0);
      expect(FavStore.has('g2048'), isFalse);
      final on = await FavStore.toggle('g2048');
      expect(on, isTrue);
      expect(FavStore.has('g2048'), isTrue);
      expect(AppState.prefs!.getStringList(FavStore.prefsKey), ['g2048']);
      await FavStore.toggle('snake');
      expect(FavStore.favorites.value, ['g2048', 'snake']);
      final off = await FavStore.toggle('g2048');
      expect(off, isFalse);
      expect(FavStore.has('g2048'), isFalse);
      expect(AppState.prefs!.getStringList(FavStore.prefsKey), ['snake']);
    });

    test('重启后能从本地恢复收藏', () async {
      await FavStore.toggle('tetris');
      await FavStore.toggle('suika_fruit');
      // 模拟重启：清空内存态再重新加载
      FavStore.debugReset();
      expect(FavStore.count, 0);
      await FavStore.ensureInit();
      expect(FavStore.favorites.value, ['tetris', 'suika_fruit']);
    });

    test('setFav / clear', () async {
      await FavStore.setFav('a', true);
      await FavStore.setFav('a', true);
      expect(FavStore.favorites.value, ['a']);
      await FavStore.setFav('a', false);
      expect(FavStore.isEmpty, isTrue);
      await FavStore.toggle('b');
      await FavStore.clear();
      expect(FavStore.isEmpty, isTrue);
      expect(AppState.prefs!.getStringList(FavStore.prefsKey), isEmpty);
    });
  });

  group('v2.0 收藏：默认风格（classic）长按弹窗', () {
    testWidgets('长按卡片弹出“是否收藏”，点收藏后写入并出现“⭐ 收藏”分类与星标', (tester) async {
      await _pumpHome(tester);
      expect(find.text(kFavCat), findsNothing); // 没有收藏时不显示收藏分类
      final g = kGames.first;
      final card = find.byKey(ValueKey<String>('card-${g.id}'));
      expect(card, findsOneWidget);
      await tester.longPress(card);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('收藏游戏'), findsOneWidget);
      expect(find.textContaining('是否收藏'), findsOneWidget);
      expect(find.textContaining(g.name), findsWidgets);
      // 先点“取消”：什么都不变
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(FavStore.has(g.id), isFalse);
      // 再长按 → 收藏
      await tester.longPress(card);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isTrue);
      expect(AppState.prefs!.getStringList(FavStore.prefsKey), [g.id]);
      // 首页出现“⭐ 收藏”分类
      expect(find.text(kFavCat), findsOneWidget);
      // 卡片右上角出现星标
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('切到“⭐ 收藏”只显示收藏的游戏；再次长按可取消收藏', (tester) async {
      await _pumpHome(tester);
      final g = kGames.first;
      await FavStore.toggle(g.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text(kFavCat), findsOneWidget);
      // 切换到收藏分类
      await tester.tap(find.text(kFavCat));
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byKey(ValueKey<String>('card-${g.id}')), findsOneWidget);
      // 只显示 1 张卡片
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.byKey(ValueKey<String>('card-${kGames[1].id}')), findsNothing);
      // 长按 → 弹窗变成“取消收藏”
      await tester.longPress(find.byKey(ValueKey<String>('card-${g.id}')));
      await tester.pumpAndSettle();
      expect(find.text('取消收藏'), findsWidgets);
      expect(find.textContaining('要取消收藏吗'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '取消收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isFalse);
      // 收藏清空后分类消失，自动回到“全部”
      expect(find.text(kFavCat), findsNothing);
      expect(find.byKey(ValueKey<String>('card-${kGames[1].id}')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('v2.0 收藏：M3 风格', () {
    testWidgets('M3 卡片长按弹出 Material 弹窗，收藏后显示星标', (tester) async {
      await AppTheme.setStyle(AppStyle.m3);
      await _pumpHome(tester);
      final g = kGames[2];
      final card = find.byKey(ValueKey<String>('card-${g.id}'));
      await tester.scrollUntilVisible(card, 100, scrollable: find.byType(Scrollable).first);
      await tester.longPress(card);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('收藏游戏'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isTrue);
      expect(find.text(kFavCat), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('v2.0 收藏：iOS 18 风格', () {
    testWidgets('iOS 列表长按弹出 CupertinoAlertDialog，收藏后收藏分组只显示收藏项', (tester) async {
      await AppTheme.setStyle(AppStyle.ios18);
      await _pumpHome(tester);
      final g = kGames.first;
      final card = find.byKey(ValueKey<String>('card-${g.id}'));
      expect(card, findsOneWidget);
      await tester.longPress(card);
      await tester.pumpAndSettle();
      expect(find.byType(cui.CupertinoAlertDialog), findsOneWidget);
      expect(find.text('收藏游戏'), findsOneWidget);
      expect(find.textContaining('是否收藏'), findsOneWidget);
      await tester.tap(find.widgetWithText(cui.CupertinoDialogAction, '收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isTrue);
      expect(find.byType(cui.CupertinoAlertDialog), findsNothing);
      expect(find.byIcon(cui.CupertinoIcons.star_fill), findsWidgets);
      // 收藏视图：分组标题为“⭐ 收藏（1）”
      await tester.tap(find.text(kFavCat));
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.textContaining('${kFavCat}（1）'), findsOneWidget);
      expect(find.byKey(ValueKey<String>('card-${kGames[1].id}')), findsNothing);
      // 取消收藏
      await tester.longPress(find.byKey(ValueKey<String>('card-${g.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(cui.CupertinoDialogAction, '取消收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isFalse);
      expect(find.text(kFavCat), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('v2.0 收藏：双人模式与窄屏', () {
    testWidgets('双人模式同样可以长按收藏，并出现在“⭐ 收藏”里', (tester) async {
      await AppTheme.setDualMode(true);
      await _pumpHome(tester);
      final g = kTwoPlayerGames.first;
      final card = find.byKey(ValueKey<String>('card-${g.id}'));
      expect(card, findsOneWidget);
      await tester.longPress(card);
      await tester.pumpAndSettle();
      expect(find.text('收藏游戏'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '收藏'));
      await tester.pumpAndSettle();
      expect(FavStore.has(g.id), isTrue);
      await tester.tap(find.text(kFavCat));
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byKey(ValueKey<String>('card-${g.id}')), findsOneWidget);
      expect(find.byKey(ValueKey<String>('card-${kTwoPlayerGames[1].id}')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('320×568 窄屏三种风格：有收藏时首页与弹窗都不溢出', (tester) async {
      for (final st in [AppStyle.classic, AppStyle.m3, AppStyle.ios18]) {
        await AppTheme.setStyle(st);
        SharedPreferences.setMockInitialValues({});
        await AppState.init();
        FavStore.debugReset();
        FavStore.reload();
        await FavStore.toggle(kGames.first.id);
        final errs = await _captureErrors(tester, () async {
          await _pumpHome(tester, size: const Size(320 * 2, 568 * 2));
          expect(find.text(kFavCat), findsWidgets);
          final card = find.byKey(ValueKey<String>('card-${kGames.first.id}'));
          await tester.longPress(card);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          if (st == AppStyle.ios18) {
            // 已收藏 → 确认按钮是“取消收藏”（“取消”是不做任何事）
            await tester.tap(find.widgetWithText(cui.CupertinoDialogAction, '取消收藏'));
          } else {
            // 这个游戏在进入前已被收藏，所以弹窗按钮是“取消收藏”
            expect(find.text('取消收藏'), findsWidgets);
            await tester.tap(find.byType(FilledButton).last);
          }
          await tester.pump(const Duration(milliseconds: 300));
          expect(FavStore.has(kGames.first.id), isFalse, reason: '$st 取消收藏后应移除');
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
        expect(errs, isEmpty, reason: '$st: ${errs.take(2).join(' || ')}');
      }
    });
  });

  // ============================ 二、动画 ============================
  group('v2.0 动画：时钟与基础组件', () {
    test('AnimClock：wake 期间逐帧通知，结束后自动停止通知，reset 归零', () {
      final c = AnimClock();
      var n = 0;
      c.addListener(() => n++);
      expect(c.busy, isFalse);
      c.advance(0.016);
      expect(n, 0); // 空闲时不通知
      c.wake(0.1);
      expect(c.busy, isTrue);
      final afterWake = n;
      c.advance(0.016);
      expect(n, greaterThan(afterWake));
      for (int i = 0; i < 10; i++) {
        c.advance(0.016);
      }
      expect(c.busy, isFalse);
      final afterEnd = n;
      c.advance(0.016);
      c.advance(0.016);
      expect(n, afterEnd); // 动画结束后不再白白通知
      c.reset();
      expect(c.now, 0);
      c.dispose();
    });

    test('缓动函数与进度边界', () {
      expect(animProgress(0, 0, 1), 0);
      expect(animProgress(0.5, 0, 1), 0.5);
      expect(animProgress(5, 0, 1), 1);
      expect(animProgress(0, 0, 0), 1);
      expect(easeOutBack(0), closeTo(0, 1e-9));
      expect(easeOutBack(1), closeTo(1, 1e-9));
      expect(easeOutBack(0.6), greaterThan(1)); // 回弹过冲
      expect(easeOutCubic(0), 0);
      expect(easeOutCubic(1), 1);
      expect(easeInOutCubic(0.5), closeTo(0.5, 1e-9));
      expect(lerpD(0, 10, 0.25), 2.5);
    });

    testWidgets('结算浮层入场动画 + 重新开始回到游戏', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: _EndGame()));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byType(_EndGame));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      // 动画进行中也能找到文字（此时正在放大/淡入）
      expect(find.text('测试结束'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('测试结束'), findsOneWidget);
      expect(find.text('新纪录！'), findsOneWidget);
      await tester.tap(find.text('再来一局'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('测试结束'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('v2.0 动画：2048 方块移动补间', () {
    testWidgets('滑动后方块进入补间动画，动画结束后自动停止逐帧重绘', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Game2048(G2048Cfg('g2048_t', '2048', 4))));
      await tester.pump(const Duration(milliseconds: 60));
      final st = tester.state(find.byType(Game2048)) as dynamic;
      expect(st.animated, isTrue);
      expect(st.autoTick, isFalse);
      // 依次点四个方向，直到出现一次有效移动（anim 进入 busy）
      final size = tester.getSize(_board);
      final c = tester.getCenter(_board);
      bool moved = false;
      for (final off in [Offset(size.width * 0.4, 0), Offset(-size.width * 0.4, 0), Offset(0, size.height * 0.4), Offset(0, -size.height * 0.4)]) {
        await tester.tapAt(c + off);
        await tester.pump();
        if (st.anim.busy) {
          moved = true;
          break;
        }
      }
      expect(moved, isTrue, reason: '2048 初始盘面至少有一个方向可移动');
      final t0 = st.anim.now as double;
      final errs = await _captureErrors(tester, () async {
        // 逐帧跑完整段动画（滑动 → 合并 → 新块出现 → 合并弹跳）
        await _pumpFrames(tester, 420, step: 16);
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      expect(st.anim.now as double, greaterThan(t0));
      expect(st.anim.busy, isFalse);
      // 动画结束后继续 pump 时钟仍在走，但不再请求重绘（不崩溃）
      await _pumpFrames(tester, 120, step: 40);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('5×5 / 6×6 变体同样带动画且不报错', (tester) async {
      for (final cfg in k2048Configs.skip(1)) {
        await tester.pumpWidget(MaterialApp(home: Game2048(cfg)));
        await tester.pump(const Duration(milliseconds: 60));
        final st = tester.state(find.byType(Game2048)) as dynamic;
        final c = tester.getCenter(_board);
        for (final off in const [Offset(80, 0), Offset(-80, 0), Offset(0, 80), Offset(0, -80)]) {
          await tester.tapAt(c + off);
          await tester.pump();
          if (st.anim.busy) break;
        }
        final errs = await _captureErrors(tester, () async => _pumpFrames(tester, 360, step: 16));
        expect(errs, isEmpty, reason: '${cfg.id}: ${errs.take(2).join(' || ')}');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });
  });

  group('v2.0 动画：其他游戏', () {
    testWidgets('贪吃蛇：逐帧平滑滑行不报错，重开/暂停/继续都正常', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SnakeGame(SnakeCfg('snake_t', '贪吃蛇'))));
      final errs = await _captureErrors(tester, () async {
        await _pumpFrames(tester, 900, step: 16);
        await tester.tap(find.byTooltip('暂停'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('已暂停'), findsOneWidget);
        await _pumpFrames(tester, 400, step: 40);
        await tester.tap(find.text('继续游戏'));
        await tester.pump(const Duration(milliseconds: 100));
        await _pumpFrames(tester, 500, step: 16);
        await tester.tap(find.byTooltip('重新开始'));
        await _pumpFrames(tester, 500, step: 16);
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('俄罗斯方块：直落后出现消行动画与得分飘字，不报错', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: TetrisGame(TetrisCfg('tetris_t', '俄罗斯方块'))));
      await tester.pump(const Duration(milliseconds: 60));
      final errs = await _captureErrors(tester, () async {
        for (int i = 0; i < 12; i++) {
          if (find.text('再来一局').evaluate().isNotEmpty) break; // 已堆满结束
          await tester.tap(find.byTooltip('直落'));
          await tester.pump(const Duration(milliseconds: 40));
          await _pumpFrames(tester, 240, step: 16);
        }
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('合成大西瓜：投放、合成动画逐帧运行不报错', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SuikaGame(SuikaCfg('suika_t', '合成大西瓜', ['🫐', '🍒', '🍓', '🍊', '🍎', '🍐', '🍋', '🍑', '🍍', '🍈', '🍉']))));
      await tester.pump(const Duration(milliseconds: 60));
      final c = tester.getCenter(_board);
      final errs = await _captureErrors(tester, () async {
        for (int i = 0; i < 4; i++) {
          final g = await tester.startGesture(c);
          await g.moveBy(const Offset(8, 0));
          await g.up();
          await _pumpFrames(tester, 900, step: 16);
        }
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('消消乐：选中方块弹一下，消除时播放破碎与飘字动画', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Match3Game(kMatch3Configs.first)));
      await tester.pump(const Duration(milliseconds: 60));
      final st = tester.state(find.byType(Match3Game)) as dynamic;
      expect(st.animated, isTrue);
      final c = tester.getCenter(_board);
      final sz = tester.getSize(_board);
      final cell = (sz.width < sz.height ? sz.width : sz.height) / (kMatch3Configs.first.n + 0.3);
      final origin = Offset(c.dx - sz.width / 2 + cell / 2, c.dy - sz.height / 2 + cell / 2);
      final errs = await _captureErrors(tester, () async {
        await tester.tapAt(origin); // 选中 (0,0)
        await tester.pump();
        expect(st.anim.busy, isTrue);
        await _pumpFrames(tester, 240, step: 16);
        // 把第一行相邻两格依次点一遍（能消就触发破碎动画，不能消就弹回）
        for (int r = 0; r < 4; r++) {
          for (int c2 = 0; c2 < 4; c2++) {
            await tester.tapAt(origin + Offset(c2 * cell, r * cell));
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        await _pumpFrames(tester, 600, step: 16);
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('打砖块：碎片粒子与拖尾逐帧绘制不报错', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BreakoutGame(BreakoutCfg('breakout_t', '打砖块'))));
      await tester.pump(const Duration(milliseconds: 60));
      final c = tester.getCenter(_board);
      final errs = await _captureErrors(tester, () async {
        for (int i = 0; i < 6; i++) {
          final g = await tester.startGesture(c);
          await g.moveBy(Offset(i.isEven ? 30 : -30, 0));
          await g.up();
          await _pumpFrames(tester, 400, step: 16);
        }
      });
      expect(errs, isEmpty, reason: errs.take(2).join(' || '));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('动画游戏退后台停时钟、回前台恢复', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Game2048(G2048Cfg('g2048_bg', '2048', 4))));
      await tester.pump(const Duration(milliseconds: 60));
      final st = tester.state(find.byType(Game2048)) as dynamic;
      final before = st.anim.now as double;
      for (final s in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await _pumpFrames(tester, 320, step: 16);
      expect(st.anim.now as double, before, reason: '后台时动画时钟应冻结');
      for (final s in const [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await _pumpFrames(tester, 160, step: 16);
      expect(st.anim.now as double, greaterThan(before));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('v2.0 版本号', () {
    test('应用版本号升到 2.0.0', () {
      expect(kAppVersion, '2.0.0');
    });
  });
}
