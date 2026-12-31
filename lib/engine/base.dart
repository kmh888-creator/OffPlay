import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 本地持久化：最高分、游玩次数（纯本地，无网络）。
class AppState {
  static SharedPreferences? _p;
  static bool _ready = false;
  static Future<void> init() async {
    try {
      _p = await SharedPreferences.getInstance();
    } catch (_) {}
    _ready = true;
  }

  static bool get ready => _ready;
  static SharedPreferences? get prefs => _p;
  static int best(String id) => _p?.getInt('best_$id') ?? 0;
  static Future<void> saveBest(String id, int v) async => await _p?.setInt('best_$id', v);
  static int plays(String id) => _p?.getInt('plays_$id') ?? 0;
  static Future<void> addPlay(String id) async => await _p?.setInt('plays_$id', plays(id) + 1);
}

/// v1.9：退后台再回来「贴图不显示」修复。
///
/// Android / iOS 在应用切到后台时可能回收 GPU 上下文、字形图集与图片缓存；回到前台后，
/// 之前已经光栅化好的图层里引用的贴图（画布上的 emoji 精灵、图片、渐变）就会失效变空白，
/// 而 Flutter 默认不会重绘“没有变化”的图层，于是贴图一直不显示。
///
/// 处理方式：监听生命周期（以及系统内存告急），回到前台时：
///  1) 清空 Flutter 图片缓存（imageCache.clear() / clearLiveImages()）
///  2) 递增 [epoch] —— 所有页面/画布通过 [ResumeAware] 以新 Key 整体重建，
///     丢弃旧图层并重新光栅化，贴图立即恢复。
class ResumeRepaint with WidgetsBindingObserver {
  ResumeRepaint._();
  static final ResumeRepaint instance = ResumeRepaint._();

  final ValueNotifier<int> epoch = ValueNotifier<int>(0);
  bool _observing = false;

  void ensure() {
    if (_observing) return;
    _observing = true;
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) bounce();
  }

  @override
  void didHaveMemoryPressure() => bounce();

  /// 清理图片缓存并要求所有画布重建（回前台 / 内存告急时调用）。
  void bounce() {
    try {
      final cache = PaintingBinding.instance.imageCache;
      cache.clear();
      cache.clearLiveImages();
    } catch (_) {}
    epoch.value = epoch.value + 1;
  }
}

/// 包一层：当 [ResumeRepaint.epoch] 变化时用全新 Key 重建子树（丢弃旧图层，重新光栅化贴图）。
class ResumeAware extends StatelessWidget {
  final Widget child;
  const ResumeAware({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ResumeRepaint.instance.epoch,
      builder: (context, ep, _) => KeyedSubtree(key: ValueKey<int>(ep), child: child),
    );
  }
}

/// 统一的游戏页面骨架：标题栏 + 得分/最高分 + 暂停/重开 + 结算浮层。
abstract class ArcadeGame extends StatefulWidget {
  const ArcadeGame({super.key});
}

abstract class ArcadeState<T extends ArcadeGame> extends State<T> with WidgetsBindingObserver {
  int score = 0;
  int best = 0;
  bool over = false;
  bool paused = false;
  bool newRecord = false;
  String? resultMsg;
  Timer? _timer;
  bool _bgSuspended = false;

  String get id;
  String get title;
  String get hint => '';
  String get scoreLabel => '得分';
  String get overTitle => '游戏结束';
  Color? get bgColor => null;
  /// 结算浮层里显示的补充说明（如“玩家 1 获胜”）
  String? get endDetail => null;
  Duration get tick => const Duration(milliseconds: 80);
  bool get autoTick => true;
  /// 关卡类游戏可关闭“得分”展示
  bool get showScore => true;

  /// 初始化/重置游戏数据（不要在此调用 setState）
  void reset();
  /// 每个 tick 调用一次（已暂停/结束时不会调用）
  void step() {}
  /// 游戏画面
  Widget play(BuildContext context);

  @override
  void initState() {
    super.initState();
    ResumeRepaint.instance.ensure();
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
    _boot();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    if (!autoTick) return;
    _timer = Timer.periodic(tick, (_) {
      if (over || paused || !mounted) return;
      step();
    });
  }

  void _boot() {
    best = AppState.best(id);
    score = 0;
    over = false;
    paused = false;
    newRecord = false;
    resultMsg = null;
    _bgSuspended = false;
    reset();
    _startTimer();
  }

  /// v1.9：切到后台时暂停计时器（游戏不再在后台空转/耗电），回到前台时恢复计时并强制重绘贴图。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (_timer != null) {
        _timer!.cancel();
        _timer = null;
        _bgSuspended = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_bgSuspended) {
        _bgSuspended = false;
        _startTimer();
      }
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    _timer?.cancel();
    super.dispose();
  }

  void restart() {
    AppState.addPlay(id);
    setState(_boot);
  }

  void addScore(int v) => setState(() => score += v);

  void end([String? msg, int? bonus]) {
    if (over) return;
    if (bonus != null) score += bonus;
    over = true;
    if (msg != null) resultMsg = msg;
    if (score > best) {
      best = score;
      newRecord = true;
      AppState.saveBest(id, best);
    }
    setState(() {});
  }

  void win([int? bonus]) => end('通关！', bonus);

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    final cs = th.colorScheme;
    final bg = bgColor ?? th.scaffoldBackgroundColor;
    final fg = cs.onSurface;
    final sub = fg.withValues(alpha: 0.62);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: '暂停',
            icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            onPressed: over ? null : () => setState(() => paused = !paused),
          ),
          IconButton(tooltip: '重新开始', icon: const Icon(Icons.refresh_rounded), onPressed: restart),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    if (showScore) _stat(scoreLabel, '$score'),
                    if (showScore) const SizedBox(width: 16),
                    _stat('最高', '$best'),
                    const Spacer(),
                  ],
                ),
              ),
              if (hint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(hint, style: TextStyle(fontSize: 12, height: 1.25, color: sub), maxLines: 3, overflow: TextOverflow.ellipsis),
                  ),
                ),
              Expanded(child: Center(child: ResumeAware(child: play(context)))),
            ],
          ),
          if (over) _overlay(false),
          if (paused && !over) _overlay(true),
        ],
      ),
    );
  }

  Widget _stat(String label, String v) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('$label ', style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.6))),
        Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fg)),
      ],
    );
  }

  Widget _overlay(bool isPause) {
    final th = Theme.of(context);
    final cs = th.colorScheme;
    final fg = cs.onSurface;
    final card = th.cardColor;
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isPause ? '已暂停' : (resultMsg ?? overTitle), textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fg)),
              if (!isPause && endDetail != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(endDetail!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: fg.withValues(alpha: 0.7)))),
              const SizedBox(height: 12),
              if (!isPause && showScore) Text('$scoreLabel $score', style: TextStyle(fontSize: 18, color: fg)),
              if (!isPause && showScore && newRecord) const Padding(padding: EdgeInsets.only(top: 4), child: Text('新纪录！', style: TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold))),
              const SizedBox(height: 16),
              if (isPause)
                FilledButton(onPressed: () => setState(() => paused = false), child: const Text('继续游戏'))
              else
                FilledButton(onPressed: restart, child: const Text('再来一局')),
              const SizedBox(height: 4),
              TextButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('返回列表')),
            ],
          ),
        ),
      ),
    );
  }
}

/// 画布绘制封装
class Painter2 extends CustomPainter {
  final void Function(Canvas, Size) f;
  Painter2(this.f);
  @override
  void paint(Canvas canvas, Size size) => f(canvas, size);
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ---------- 绘图小工具 ----------
TextPainter _tp(String s, double size, Color color, FontWeight w) => TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: w, height: 1.0)),
      textDirection: TextDirection.ltr,
    )..layout();

/// align: 0 左对齐(左上为锚)，1 居中，2 右对齐；at 为垂直中心
void dText(Canvas c, String s, Offset at, double size, Color color,
    {FontWeight w = FontWeight.normal, int align = 0}) {
  if (s.isEmpty) return;
  final t = _tp(s, size, color, w);
  t.paint(c, Offset(at.dx - (align == 1 ? t.width / 2 : (align == 2 ? t.width : 0)), at.dy - t.height / 2));
}

void dEmoji(Canvas c, String e, Offset center, double size, {double rot = 0}) {
  final t = _tp(e, size, const Color(0xFF000000), FontWeight.normal);
  c.save();
  c.translate(center.dx, center.dy);
  if (rot != 0) c.rotate(rot);
  t.paint(c, Offset(-t.width / 2, -t.height / 2));
  c.restore();
}

Paint pFill(Color col) => Paint()..color = col;
Paint pStroke(Color col, double w) => Paint()
  ..color = col
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void dRect(Canvas c, Rect r, Color col, [double radius = 0]) {
  if (radius <= 0) {
    c.drawRect(r, pFill(col));
  } else {
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)), pFill(col));
  }
}

void dCircle(Canvas c, Offset o, double r, Color col) => c.drawCircle(o, r, pFill(col));
void dLine(Canvas c, Offset a, Offset b, Color col, double w) => c.drawLine(a, b, pStroke(col, w));

double clampD(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

/// 多指触摸容器：Flutter 的 GestureDetector(pan) 只跟踪单指，双人同屏时另一名玩家的手指会被忽略。
/// 使用 Listener 直接按 pointer id 分发按下 / 移动 / 抬起，支持两名玩家同时操作。
class MultiTouch extends StatelessWidget {
  final Widget child;
  final void Function(int id, Offset local) onDown;
  final void Function(int id, Offset local)? onMove;
  final void Function(int id, Offset local)? onUp;
  const MultiTouch({super.key, required this.child, required this.onDown, this.onMove, this.onUp});

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => onDown(e.pointer, e.localPosition),
      onPointerMove: (e) => onMove?.call(e.pointer, e.localPosition),
      onPointerUp: (e) => onUp?.call(e.pointer, e.localPosition),
      onPointerCancel: (e) => onUp?.call(e.pointer, e.localPosition),
      child: child,
    );
  }
}
