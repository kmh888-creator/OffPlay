import 'package:flutter_test/flutter_test.dart';
import 'package:offplay/catalog.dart';

void main() {
  test('single-player catalog has at least 100 games with unique ids', () {
    final ids = kGames.map((e) => e.id).toList();
    final cats = <String, int>{};
    for (final g in kGames) {
      cats[g.cat] = (cats[g.cat] ?? 0) + 1;
    }
    print('SINGLE GAMES: ${kGames.length}  CATS: $cats');
    expect(kGames.length, greaterThanOrEqualTo(125));
    expect(ids.toSet().length, ids.length);
  });

  test('two-player catalog only contains 2P games with unique ids', () {
    final ids = kTwoPlayerGames.map((e) => e.id).toList();
    final cats = <String, int>{};
    for (final g in kTwoPlayerGames) {
      cats[g.cat] = (cats[g.cat] ?? 0) + 1;
    }
    print('TWO-PLAYER GAMES: ${kTwoPlayerGames.length}  CATS: $cats');
    expect(kTwoPlayerGames.length, greaterThanOrEqualTo(20));
    expect(ids.toSet().length, ids.length);
    expect(kTwoPlayerGames.every((g) => g.twoP), isTrue);
  });

  test('ids are unique across both modes', () {
    final ids = [...kGames, ...kTwoPlayerGames].map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(kTwoPlayerGames.every((g) => !kGames.any((s) => s.id == g.id)), isTrue);
  });
}
