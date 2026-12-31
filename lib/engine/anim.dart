import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// v2.0：游戏内动画时钟。
///
/// 由 [ArcadeState] 里的 Ticker 按帧驱动（约 60fps）。游戏在开始一段动画时调用
/// [wake] 约定“接下来这段时间需要每帧重绘”，时钟只在 [busy] 期间通知监听者
/// （[Painter2] 的 repaint 参数），动画结束后自动停止通知，不会白白耗电。
class AnimClock extends ChangeNotifier {
  /// 时钟累计秒数（仅在 [reset] 时归零，暂停/切后台期间冻结）。
  double now = 0;

  /// 上一帧间隔（秒），已做上下限保护。
  double dt = 0;

  double _awakeUntil = 0;
  bool _wasAwake = false;

  /// 当前是否处于“需要逐帧重绘”的动画时段。
  bool get busy => now < _awakeUntil;

  /// 约定在接下来 [seconds] 秒内逐帧重绘，并立刻通知一次。
  void wake(double seconds) {
    final until = now + math.max(0.0, seconds);
    if (until > _awakeUntil) _awakeUntil = until;
    _wasAwake = true;
    notifyListeners();
  }

  /// 推进时钟（由 Ticker 调用）。
  void advance(double delta) {
    dt = delta < 0 ? 0 : (delta > 0.1 ? 0.1 : delta);
    now += dt;
    final awake = now < _awakeUntil;
    // 动画结束后的第一帧仍然通知一次，保证画布能画到最终静止状态。
    if (awake || _wasAwake) notifyListeners();
    _wasAwake = awake;
  }

  /// 重开一局时归零。
  void reset() {
    now = 0;
    dt = 0;
    _awakeUntil = 0;
    _wasAwake = false;
    notifyListeners();
  }
}

/// 归一化进度：从 [start] 开始、持续 [dur] 秒，返回 0..1。
double animProgress(double now, double start, double dur) {
  if (dur <= 0) return 1;
  final p = (now - start) / dur;
  return p <= 0 ? 0 : (p >= 1 ? 1 : p);
}

/// 由淡出回弹的缓动（0→1，途中略微超过 1 再回落，适合“弹出”类动画）。
double easeOutBack(double t, {double s = 1.70158}) {
  final u = t.clamp(0.0, 1.0) - 1;
  return 1 + (s + 1) * u * u * u + s * u * u;
}

/// 三次缓出。
double easeOutCubic(double t) {
  final u = 1 - t.clamp(0.0, 1.0);
  return 1 - u * u * u;
}

/// 三次缓入缓出。
double easeInOutCubic(double t) {
  final x = t.clamp(0.0, 1.0);
  return x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;
}

/// 线性插值（double）。
double lerpD(double a, double b, double t) => a + (b - a) * t;
