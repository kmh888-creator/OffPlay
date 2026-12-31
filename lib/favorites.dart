import 'package:flutter/foundation.dart';

import 'engine/base.dart';

/// v2.0：游戏收藏。长按首页游戏卡片弹出“是否收藏”弹窗，收藏状态持久化到本地。
///
/// 存储：SharedPreferences 的字符串列表 `fav_ids`（按收藏先后顺序）。
class FavStore {
  FavStore._();

  static const String prefsKey = 'fav_ids';

  /// 当前收藏的游戏 id（按收藏先后顺序，最新收藏的排后面）。
  static final ValueNotifier<List<String>> favorites = ValueNotifier<List<String>>(<String>[]);

  static bool _loaded = false;

  static bool get loaded => _loaded;

  /// 从本地读取收藏列表（App 启动时调用一次；重复调用安全）。
  static Future<void> ensureInit() async {
    if (_loaded) return;
    _loaded = true;
    reload();
  }

  /// 重新从 SharedPreferences 读取（测试里写完 prefs 后调用）。
  static void reload() {
    List<String>? saved;
    try {
      saved = AppState.prefs?.getStringList(prefsKey);
    } catch (_) {
      saved = null;
    }
    favorites.value = List<String>.unmodifiable(saved ?? const <String>[]);
  }

  static bool has(String id) => favorites.value.contains(id);

  static bool get isEmpty => favorites.value.isEmpty;

  static int get count => favorites.value.length;

  static Future<void> _persist(List<String> list) async {
    favorites.value = List<String>.unmodifiable(list);
    try {
      await AppState.prefs?.setStringList(prefsKey, list);
    } catch (_) {}
  }

  /// 收藏 / 取消收藏，返回操作后是否处于收藏状态。
  static Future<bool> toggle(String id) async {
    final list = List<String>.from(favorites.value);
    final had = list.remove(id);
    if (!had) list.add(id);
    await _persist(list);
    return !had;
  }

  /// 直接设定收藏状态。
  static Future<void> setFav(String id, bool fav) async {
    final list = List<String>.from(favorites.value);
    final had = list.remove(id);
    if (fav && !had) list.add(id);
    if (fav != had) await _persist(list);
  }

  /// 清空收藏。
  static Future<void> clear() async => _persist(<String>[]);

  /// 测试用：重置内存态（等于本地也没有收藏）。
  @visibleForTesting
  static void debugReset() {
    _loaded = false;
    favorites.value = <String>[];
  }
}
