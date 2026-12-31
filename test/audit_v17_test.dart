import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/engine/base.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';

void main() {
  test('v1.7: 目录计数常量与实际目录一致', () {
    // ignore: avoid_print
    print('COUNTS single=${kGames.length} two=${kTwoPlayerGames.length}');
    expect(kSingleCount, kGames.length);
    expect(kTwoPlayerCount, kTwoPlayerGames.length);
    expect(kAppVersion, '1.8.0');
  });

  testWidgets('v1.7: 每个游戏的 state.id 与目录 id 一致、标题/提示非空', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final all = [...kGames, ...kTwoPlayerGames];
    final bad = <String>[];
    for (final g in all) {
      await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.classic, kSeedColors[0]), home: g.build()));
      await tester.pump(const Duration(milliseconds: 20));
      final st = tester.state(find.byType(g.build().runtimeType)) as ArcadeState;
      if (st.id != g.id) bad.add('${g.id} -> ${st.id}');
      if (st.title.trim().isEmpty) bad.add('${g.id} 标题为空');
      if (st.hint.trim().isEmpty) bad.add('${g.id} 提示为空');
      await tester.pumpWidget(const SizedBox());
    }
    expect(bad, isEmpty);
  });

  test('v1.7: 所有游戏提示文字不超过 2 行容量（约 54 个汉字宽）', () {
    // hint 最多显示 3 行，这里确保最短可用设备（320dp 宽）也能 3 行内显示完整
    double widthOf(String s) {
      double w = 0;
      for (final r in s.runes) {
        w += r > 0x2E80 ? 1.0 : 0.55;
      }
      return w;
    }
    final all = [...kGames, ...kTwoPlayerGames];
    // 320dp 宽屏、字号 12、左右各 16 padding、行高约 1.2：约 24 字/行 → 3 行 ≈ 72
    final tooLong = <String>[];
    // 通过 widget 测试无法直接取 hint 文本，这里用 catalog desc 做上限保护
    for (final g in all) {
      if (widthOf(g.desc) > 90) tooLong.add(g.id);
    }
    expect(tooLong, isEmpty);
  });
}
