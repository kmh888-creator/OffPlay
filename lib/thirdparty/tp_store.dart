import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'pack.dart';

/// 第三方游戏的本地存储：App 文档目录下 thirdparty 子目录，每款游戏一个 json 文件。
/// 全部离线；测试环境无插件时退化为仅内存。
class TpStore {
  static final ValueNotifier<List<ThirdPartyGame>> games = ValueNotifier<List<ThirdPartyGame>>(const []);
  static Directory? _dir;
  static bool _inited = false;
  static Future<void>? _initializing;

  static Future<void> ensureInit() {
    if (_inited) return Future.value();
    return _initializing ??= _init();
  }

  static Future<void> _init() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final d = Directory('${docs.path}${Platform.pathSeparator}thirdparty');
      if (!await d.exists()) await d.create(recursive: true);
      _dir = d;
    } catch (_) {
      _dir = null; // 测试或插件不可用：纯内存
    }
    await _reloadFromDisk();
    _inited = true;
  }

  static Future<void> _reloadFromDisk() async {
    final d = _dir;
    if (d == null) return;
    final out = <ThirdPartyGame>[];
    try {
      await for (final ent in d.list()) {
        if (ent is! File || !ent.path.endsWith('.json')) continue;
        try {
          final j = jsonDecode(await ent.readAsString());
          if (j is Map) {
            final g = ThirdPartyGame.fromJson(Map<String, dynamic>.from(j));
            if (g.id.isNotEmpty && g.name.isNotEmpty && g.source.isNotEmpty) out.add(g);
          }
        } catch (_) {
          // 跳过损坏文件
        }
      }
    } catch (_) {}
    out.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    games.value = List.unmodifiable(out);
  }

  static Future<void> _write(ThirdPartyGame g) async {
    final d = _dir;
    if (d == null) return;
    final f = File('${d.path}${Platform.pathSeparator}${g.id}.json');
    await f.writeAsString(jsonEncode(g.toJson()), flush: true);
  }

  /// 导入（新增或覆盖同 id 的旧版本），返回最终保存的游戏列表。
  /// 内存列表立即更新（界面即时刷新），磁盘写入在后台完成。
  static Future<List<ThirdPartyGame>> addGames(List<ThirdPartyGame> incoming) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final map = <String, ThirdPartyGame>{for (final g in games.value) g.id: g};
    final out = <ThirdPartyGame>[];
    for (final raw in incoming) {
      final g = validateGame(raw, now: now);
      map[g.id] = g;
      out.add(g);
    }
    final list = map.values.toList()..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    games.value = List.unmodifiable(list);
    unawaited(_persistAll(out));
    return out;
  }

  static Future<void> _persistAll(List<ThirdPartyGame> list) async {
    try {
      await ensureInit();
      for (final g in list) {
        await _write(g);
      }
    } catch (_) {}
  }

  static Future<void> remove(String id) async {
    games.value = List.unmodifiable(games.value.where((g) => g.id != id));
    unawaited(_removeFromDisk(id));
  }

  static Future<void> _removeFromDisk(String id) async {
    try {
      await ensureInit();
      final d = _dir;
      if (d == null) return;
      final f = File('${d.path}${Platform.pathSeparator}$id.json');
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static Future<void> clear() async {
    final ids = games.value.map((e) => e.id).toList();
    games.value = const [];
    for (final id in ids) {
      unawaited(_removeFromDisk(id));
    }
  }

  static ThirdPartyGame? byId(String id) {
    for (final g in games.value) {
      if (g.id == id) return g;
    }
    return null;
  }

  @visibleForTesting
  static void debugResetMemory() {
    _dir = null;
    _inited = false;
    _initializing = null;
    games.value = const [];
  }

  @visibleForTesting
  static void debugSetGames(List<ThirdPartyGame> list) {
    games.value = List.unmodifiable(list);
  }
}
