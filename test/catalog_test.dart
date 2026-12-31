import 'package:flutter_test/flutter_test.dart';
import 'package:offplay/catalog.dart';

void main() {
  test('catalog has at least 100 games with unique ids', () {
    final ids = kGames.map((e) => e.id).toList();
    print('TOTAL GAMES: ${kGames.length}');
    print('UNIQUE IDS: ${ids.toSet().length}');
    final cats = <String, int>{};
    for (final g in kGames) {
      cats[g.cat] = (cats[g.cat] ?? 0) + 1;
    }
    print('CATS: $cats');
    expect(kGames.length, greaterThanOrEqualTo(100));
    expect(ids.toSet().length, ids.length);
  });
}
