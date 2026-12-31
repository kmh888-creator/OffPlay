import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/base.dart';

// 纸牌工具
const List<String> kSuits = ['♠', '♥', '♦', '♣'];
bool isRed(int card) => card ~/ 13 == 1 || card ~/ 13 == 2;
int cardRank(int card) => card % 13 + 1; // 1..13
String cardText(int card) => '${['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'][cardRank(card) - 1]}${kSuits[card ~/ 13]}';

void drawCard(Canvas cv, Rect r, int card, {bool faceDown = false, bool highlight = false}) {
  if (faceDown) {
    dRect(cv, r, const Color(0xFF1E3A8A), r.width * 0.12);
    cv.drawRRect(RRect.fromRectAndRadius(r.deflate(3), Radius.circular(r.width * 0.1)), pStroke(const Color(0x66FFFFFF), 1.5));
  } else {
    dRect(cv, r, Colors.white, r.width * 0.12);
    if (highlight) cv.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.12)), pStroke(const Color(0xFFFFD54F), 3));
    final col = isRed(card) ? const Color(0xFFDC2626) : const Color(0xFF111827);
    dText(cv, cardText(card), Offset(r.left + r.width * 0.08, r.top + r.height * 0.2), r.width * 0.34, col, w: FontWeight.bold);
    dText(cv, kSuits[card ~/ 13], r.center, r.width * 0.5, col, align: 1);
  }
}

// ============ 纸牌接龙（Klondike） ============
class KlondikeGame extends ArcadeGame {
  @override
  ArcadeState<KlondikeGame> createState() => _KlondikeState();
}

class _KlondikeState extends ArcadeState<KlondikeGame> {
  static const double W = 400, H = 620;
  static const double cardW = 50, cardH = 70;
  final math.Random rnd = math.Random();
  late List<List<int>> tab; // 明牌存 id，暗牌存 id+100
  late List<int> stock, waste;
  late List<int> found; // 每花色已放到的点数
  int? selCol, selIdx;
  bool selWaste = false;

  @override
  String get id => 'klondike';
  @override
  String get title => '纸牌接龙';
  @override
  String get hint => '点牌堆发牌；点明牌选中，再点目标列或花色堆完成移动；空列只能放 K';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    final deck = List.generate(52, (i) => i)..shuffle(rnd);
    tab = List.generate(7, (_) => <int>[]);
    int k = 0;
    for (int c = 0; c < 7; c++) {
      for (int r = 0; r <= c; r++) {
        final id = deck[k++];
        tab[c].add(r == c ? id : id + 100);
      }
    }
    stock = deck.sublist(k);
    waste = [];
    found = [0, 0, 0, 0];
    selCol = null;
    selIdx = null;
    selWaste = false;
  }

  Rect pileRect(int col) {
    final gap = (W - 7 * cardW) / 8;
    return Rect.fromLTWH(gap + col * (cardW + gap), 150, cardW, cardH);
  }

  Rect get stockRect => const Rect.fromLTWH(16, 62, cardW, cardH);
  Rect get wasteRect => const Rect.fromLTWH(16 + cardW + 10, 62, cardW, cardH);
  Rect foundRect(int i) => Rect.fromLTWH(W - 16 - (4 - i) * (cardW + 6) + 6, 62, cardW, cardH);

  int _topFace(int col) {
    final p = tab[col];
    if (p.isEmpty) return -1;
    return p.last;
  }

  void _flipTop(int col) {
    final p = tab[col];
    if (p.isNotEmpty && p.last >= 100) p[p.length - 1] = p.last - 100;
  }

  void _moveToFoundation() {
    if (selWaste && waste.isNotEmpty) {
      final c = waste.last;
      final suit = c ~/ 13;
      if (found[suit] == cardRank(c) - 1) {
        found[suit] = cardRank(c);
        waste.removeLast();
        selWaste = false;
        score += 10;
      }
    } else if (selCol != null && selIdx == tab[selCol!].length - 1) {
      final c = tab[selCol!].last;
      final suit = c ~/ 13;
      if (c < 100 && found[suit] == cardRank(c) - 1) {
        found[suit] = cardRank(c);
        tab[selCol!].removeLast();
        _flipTop(selCol!);
        selCol = null;
        selIdx = null;
        score += 10;
      }
    }
    _checkWin();
  }

  void _checkWin() {
    if (found.every((v) => v == 13)) win(500);
  }

  void _tapPile(int col) {
    final p = tab[col];
    // 若已有选中，尝试移动到该列
    if (selWaste && waste.isNotEmpty) {
      final c = waste.last;
      final ok = (p.isEmpty && cardRank(c) == 13) || (p.isNotEmpty && p.last < 100 && cardRank(p.last) == cardRank(c) + 1 && isRed(p.last) != isRed(c));
      if (ok) {
        p.add(c);
        waste.removeLast();
        selWaste = false;
      }
      return;
    }
    if (selCol != null && selCol != col) {
      final moving = p.isEmpty ? null : tab[selCol!].sublist(selIdx!);
      if (moving != null && moving.isNotEmpty && moving.first >= 100) return;
      final top = p.isEmpty ? null : p.last;
      final ok = (p.isEmpty && cardRank(moving!.first) == 13) ||
          (top != null && top < 100 && cardRank(top) == cardRank(moving!.first) + 1 && isRed(top) != isRed(moving.first));
      if (ok) {
        tab[col].addAll(moving!);
        tab[selCol!].removeRange(selIdx!, tab[selCol!].length);
        _flipTop(selCol!);
        selCol = null;
        selIdx = null;
      }
      return;
    }
    // 没有选中或点同一列：选中某张牌
    if (p.isEmpty) return;
    if (selCol == col) {
      selCol = null;
      selIdx = null;
      return;
    }
    // 找点击位置
    selCol = col;
    selIdx = p.length - 1;
  }

  void _tapAt(Offset p) {
    // 花色堆
    for (int i = 0; i < 4; i++) {
      if (foundRect(i).overlaps(Rect.fromLTWH(p.dx, p.dy, 1, 1))) {
        setState(_moveToFoundation);
        return;
      }
    }
    // 牌堆
    if (stockRect.overlaps(Rect.fromLTWH(p.dx, p.dy, 1, 1))) {
      setState(() {
        if (stock.isNotEmpty) {
          waste.add(stock.removeLast());
        } else {
          stock = List.of(waste.reversed);
          waste.clear();
        }
        selWaste = false;
        selCol = null;
      });
      return;
    }
    if (wasteRect.overlaps(Rect.fromLTWH(p.dx, p.dy, 1, 1)) && waste.isNotEmpty) {
      setState(() {
        selWaste = !selWaste;
        selCol = null;
      });
      return;
    }
    // 列
    for (int c = 0; c < 7; c++) {
      final base = pileRect(c);
      for (int i = 0; i < tab[c].length; i++) {
        final y = base.top + (i < 1 ? 0 : (i * 22));
        final r = Rect.fromLTWH(base.left, y, cardW, cardH);
        if (r.contains(p)) {
          setState(() {
            final card = tab[c][i];
            if (card >= 100) {
              // 翻开暗牌
              if (i == tab[c].length - 1) {
                tab[c][i] = card - 100;
                score += 1;
                selCol = null;
                selIdx = null;
              }
              return;
            }
            if (selCol == null && !selWaste) {
              selCol = c;
              selIdx = i;
              return;
            }
            if (selCol == c && selIdx == i) {
              selCol = null;
              selIdx = null;
              return;
            }
            if (selCol == c) {
              selIdx = i;
              return;
            }
            _tapPile(c);
          });
          return;
        }
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tapAt(d.localPosition / s),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF14532D));
    // 牌堆
    cv.drawRRect(RRect.fromRectAndRadius(stockRect, const Radius.circular(6)), pStroke(const Color(0x55FFFFFF), 2));
    if (stock.isNotEmpty) drawCard(cv, stockRect, stock.last, faceDown: true);
    cv.drawRRect(RRect.fromRectAndRadius(wasteRect, const Radius.circular(6)), pStroke(const Color(0x55FFFFFF), 2));
    if (waste.isNotEmpty) drawCard(cv, wasteRect, waste.last, highlight: selWaste);
    for (int i = 0; i < 4; i++) {
      final r = foundRect(i);
      cv.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), pStroke(const Color(0x55FFFFFF), 2));
      dText(cv, kSuits[i], r.center, 26, const Color(0x55FFFFFF), align: 1);
      if (found[i] > 0) drawCard(cv, r, i * 13 + found[i] - 1);
    }
    for (int c = 0; c < 7; c++) {
      final base = pileRect(c);
      cv.drawRRect(RRect.fromRectAndRadius(base, const Radius.circular(6)), pStroke(const Color(0x44FFFFFF), 2));
      for (int i = 0; i < tab[c].length; i++) {
        final y = base.top + i * 22;
        final card = tab[c][i];
        final selected = selCol == c && selIdx != null && i >= selIdx!;
        drawCard(cv, Rect.fromLTWH(base.left, y, cardW, cardH), card % 100, faceDown: card >= 100, highlight: selected);
      }
    }
  }
}

// ============ 蜘蛛纸牌（单花色） ============
class SpiderGame extends ArcadeGame {
  @override
  ArcadeState<SpiderGame> createState() => _SpiderState();
}

class _SpiderState extends ArcadeState<SpiderGame> {
  static const double W = 420, H = 640;
  static const double cw = 38, ch = 54;
  final math.Random rnd = math.Random();
  late List<List<int>> colsData;
  late List<int> stock;
  int? selCol, selIdx;
  int completed = 0;

  @override
  String get id => 'spider';
  @override
  String get title => '蜘蛛纸牌';
  @override
  String get hint => '单花色：任意递减序列可整组移动；凑齐 K 到 A 同花顺序自动消除；牌堆分发时不能有空列';
  @override
  bool get autoTick => false;

  @override
  void reset() {
    // 8 副 A-K 共 104 张，id 0..103，rank = id % 13
    final deck = List.generate(104, (i) => i)..shuffle(rnd);
    colsData = List.generate(10, (_) => <int>[]);
    int k = 0;
    for (int c = 0; c < 10; c++) {
      for (int r = 0; r < (c < 4 ? 6 : 5); r++) {
        final id = deck[k++];
        colsData[c].add(r == (c < 4 ? 5 : 4) ? id : id + 1000);
      }
    }
    stock = deck.sublist(k);
    selCol = null;
    selIdx = null;
    completed = 0;
  }

  double get gap => (W - 10 * cw) / 20;
  Rect colRect(int c) => Rect.fromLTWH(gap + c * (cw + gap), 110, cw, ch);

  int rankOf(int card) => card % 13; // 0=A? 用 0..12 表示 A..K；K=12

  bool _canMove(int fromCol, int fromIdx, int toCol) {
    final src = colsData[fromCol];
    final dst = colsData[toCol];
    if (fromCol == toCol) return false;
    // 源必须是递减连续序列（同花色）
    for (int i = fromIdx; i < src.length - 1; i++) {
      if (rankOf(src[i]) != rankOf(src[i + 1]) + 1) return false;
    }
    if (dst.isEmpty) return true;
    return rankOf(dst.last) == rankOf(src[fromIdx]) + 1;
  }

  void _doMove(int fromCol, int fromIdx, int toCol) {
    final moving = colsData[fromCol].sublist(fromIdx);
    colsData[fromCol].removeRange(fromIdx, colsData[fromCol].length);
    colsData[toCol].addAll(moving);
    if (colsData[fromCol].isNotEmpty && colsData[fromCol].last >= 1000) {
      colsData[fromCol][colsData[fromCol].length - 1] -= 1000;
    }
    score += 1;
    // 检查是否凑成 K..A
    for (final col in colsData) {
      if (col.length >= 13) {
        bool ok = true;
        for (int i = 0; i < 13; i++) {
          final card = col[col.length - 13 + i];
          if (card >= 1000 || rankOf(card) != 12 - i) ok = false;
        }
        if (ok) {
          col.removeRange(col.length - 13, col.length);
          completed++;
          score += 100;
          if (col.isNotEmpty && col.last >= 1000) col[col.length - 1] -= 1000;
          if (completed == 8) {
            win(500);
            return;
          }
        }
      }
    }
  }

  void _deal() {
    if (stock.isEmpty) return;
    if (colsData.any((c) => c.isEmpty)) return; // 有空列不能发牌
    setState(() {
      for (int i = 0; i < 10; i++) {
        colsData[i].add(stock.removeLast());
      }
    });
  }

  void _tapAt(Offset p) {
    // 牌堆
    if (const Rect.fromLTWH(W - 80, 20, cw + 20, ch + 10).contains(p)) {
      _deal();
      return;
    }
    for (int c = 0; c < 10; c++) {
      final base = colRect(c);
      for (int i = colsData[c].length - 1; i >= 0; i--) {
        final y = base.top + i * 20.0;
        final r = Rect.fromLTWH(base.left, y, cw, ch);
        if (r.contains(p)) {
          setState(() {
            final card = colsData[c][i];
            if (card >= 1000) {
              if (i == colsData[c].length - 1) {
                colsData[c][i] = card - 1000;
                selCol = null;
                selIdx = null;
              }
              return;
            }
            if (selCol != null) {
              if (selCol == c) {
                if (selIdx == i) {
                  selCol = null;
                  selIdx = null;
                } else {
                  selIdx = i;
                }
              } else if (_canMove(selCol!, selIdx!, c)) {
                _doMove(selCol!, selIdx!, c);
                selCol = null;
                selIdx = null;
              } else {
                selCol = c;
                selIdx = i;
              }
            } else if (selCol == c && selIdx == i) {
              selCol = null;
              selIdx = null;
            } else {
              selCol = c;
              selIdx = i;
            }
          });
          return;
        }
      }
    }
  }

  @override
  Widget play(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final s = math.min(box.maxWidth / W, box.maxHeight / H);
      return SizedBox(
        width: W * s,
        height: H * s,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tapAt(d.localPosition / s),
          child: CustomPaint(
            size: Size(W * s, H * s),
            painter: Painter2((cv, sz) {
              cv.save();
              cv.scale(s);
              _paint(cv);
              cv.restore();
            }),
          ),
        ),
      );
    });
  }

  void _paint(Canvas cv) {
    dRect(cv, const Rect.fromLTWH(0, 0, W, H), const Color(0xFF14532D));
    // 牌堆
    final sr = const Rect.fromLTWH(W - 80, 20, cw + 20, ch + 10);
    cv.drawRRect(RRect.fromRectAndRadius(sr.deflate(4), const Radius.circular(6)), pStroke(const Color(0x55FFFFFF), 2));
    if (stock.isNotEmpty) {
      drawCard(cv, sr.deflate(8), 0, faceDown: true);
      dText(cv, '${stock.length ~/ 10}', sr.center, 20, Colors.white, align: 1, w: FontWeight.bold);
    }
    dText(cv, '已完成 $completed / 8', const Offset(16, 46), 14, Colors.white70);
    for (int c = 0; c < 10; c++) {
      final base = colRect(c);
      cv.drawRRect(RRect.fromRectAndRadius(base, const Radius.circular(5)), pStroke(const Color(0x33FFFFFF), 1.5));
      for (int i = 0; i < colsData[c].length; i++) {
        final y = base.top + i * 20.0;
        final card = colsData[c][i];
        final selected = selCol == c && selIdx != null && i >= selIdx!;
        final cd = card % 1000;
        drawCard(cv, Rect.fromLTWH(base.left, y, cw, ch), cd % 13, faceDown: card >= 1000, highlight: selected);
      }
    }
  }
}
