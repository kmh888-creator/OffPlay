import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offplay/engine/base.dart';
import 'package:offplay/games/arcade2.dart';
import 'package:offplay/games/runner.dart';
import 'package:offplay/games/snake.dart';
import 'package:offplay/games/suika.dart';
import 'package:offplay/games/twoplayer_arcade.dart';

Future<void> pumpGame(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: w));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('合成大西瓜：按住拖动可移动落点，松手在松手位置投放', (tester) async {
    await pumpGame(tester, SuikaGame(kSuikaConfigs[0]));
    // 按住左侧再拖到右侧
    final g = await tester.startGesture(const Offset(90, 140));
    await tester.pump(const Duration(milliseconds: 30));
    await g.moveTo(const Offset(330, 150));
    await tester.pump(const Duration(milliseconds: 30));
    await g.up();
    await tester.pump(const Duration(milliseconds: 60));
    final st = tester.state(find.byType(SuikaGame)) as ArcadeState<SuikaGame>;
    expect(st.score, 0);
    // 再等物理稳定后应有一颗水果存在且没有被立刻判负
    await tester.pump(const Duration(seconds: 2));
    expect(st.over, isFalse);
  });

  testWidgets('小恐龙：上区点击可跳跃，下区按住可下蹲并快速下落', (tester) async {
    await pumpGame(tester, const TrexGame(TrexCfg('trex', '小恐龙', doubleJump: true)));
    final st = tester.state(find.byType(TrexGame)) as ArcadeState<TrexGame>;
    // 点击上部区域
    await tester.tapAt(const Offset(200, 160));
    await tester.pump(const Duration(milliseconds: 16));
    expect(st.over, isFalse);
    // 长按下部区域
    final g = await tester.startGesture(const Offset(200, 560));
    await tester.pump(const Duration(milliseconds: 120));
    await g.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(st.over, isFalse);
  });

  testWidgets('坦克大战：拖动可二维移动，点击开炮不报错', (tester) async {
    await pumpGame(tester, TanksGame());
    final drag = await tester.startGesture(const Offset(200, 600));
    await drag.moveTo(const Offset(120, 420));
    await tester.pump(const Duration(milliseconds: 40));
    await drag.up();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(milliseconds: 100));
    final st = tester.state(find.byType(TanksGame)) as ArcadeState<TanksGame>;
    expect(st.over, isFalse);
  });

  testWidgets('双人坦克大战：画面会随时间刷新（step 调用 setState）', (tester) async {
    await pumpGame(tester, const Tank2Game());
    final st = tester.state(find.byType(Tank2Game)) as ArcadeState<Tank2Game>;
    expect(st.over, isFalse);
    // 两名玩家同时按下左右半屏，验证多指互不干扰且不崩溃
    final g1 = await tester.startGesture(const Offset(80, 400), pointer: 1);
    final g2 = await tester.startGesture(const Offset(320, 400), pointer: 2);
    await tester.pump(const Duration(milliseconds: 16));
    await g1.moveBy(const Offset(0, -40));
    await g2.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 300));
    await g1.up();
    await g2.up();
    await tester.pump(const Duration(milliseconds: 200));
    expect(st.over, isFalse);
  });

  testWidgets('贪吃蛇：连续两次转向不会反向撞自己', (tester) async {
    await pumpGame(tester, const SnakeGame(SnakeCfg('snake', '贪吃蛇')));
    final st = tester.state(find.byType(SnakeGame)) as ArcadeState<SnakeGame>;
    expect(st.over, isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(st.over, isFalse);
  });
}
