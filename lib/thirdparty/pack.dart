import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// OffPlay 第三方游戏包（.offpack）格式：
///
/// ```
/// manifest.json
/// games/<id>/main.dart    // OffScript 脚本（Dart 子集）
/// ```
///
/// 这是一个普通 zip 压缩包，只是扩展名为 `.offpack`。
/// manifest.json 结构：
/// ```json
/// {
///   "format": "offplay-offpack",
///   "version": 1,
///   "packName": "我的游戏合集",
///   "exportedBy": "OffPlay 1.2.0",
///   "games": [
///     {"id":"tp_catch_apple","name":"接苹果","icon":"🍎","desc":"...","author":"...","entry":"games/tp_catch_apple/main.dart"}
///   ]
/// }
/// ```
const String kPackFormat = 'offplay-offpack';
const int kPackVersion = 1;
const String kPackExt = 'offpack';
const String kPackMime = 'application/octet-stream';
const String kPackAppVersion = '1.2.0';

/// 单个游戏的最大脚本字节数 / 整个包的最大字节数
const int kMaxSourceBytes = 256 * 1024;
const int kMaxPackBytes = 4 * 1024 * 1024;
const int kMaxGamesPerPack = 200;

class PackError implements Exception {
  final String message;
  PackError(this.message);
  @override
  String toString() => message;
}

/// 第三方游戏（也用于应用内存储）
class ThirdPartyGame {
  final String id;
  final String name;
  final String icon;
  final String desc;
  final String author;
  final String source;
  final int addedAt;

  const ThirdPartyGame({
    required this.id,
    required this.name,
    required this.icon,
    this.desc = '',
    this.author = '',
    required this.source,
    this.addedAt = 0,
  });

  ThirdPartyGame copyWith({String? id, String? name, String? icon, String? desc, String? author, String? source, int? addedAt}) =>
      ThirdPartyGame(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        desc: desc ?? this.desc,
        author: author ?? this.author,
        source: source ?? this.source,
        addedAt: addedAt ?? this.addedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'desc': desc,
        'author': author,
        'source': source,
        'addedAt': addedAt,
      };

  Map<String, dynamic> toManifestEntry() => {
        'id': id,
        'name': name,
        'icon': icon,
        'desc': desc,
        'author': author,
        'entry': 'games/$id/main.dart',
      };

  factory ThirdPartyGame.fromJson(Map<String, dynamic> m) => ThirdPartyGame(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        icon: (m['icon'] ?? '🎮').toString(),
        desc: (m['desc'] ?? '').toString(),
        author: (m['author'] ?? '').toString(),
        source: (m['source'] ?? '').toString(),
        addedAt: (m['addedAt'] is num) ? (m['addedAt'] as num).toInt() : 0,
      );
}

class OffPack {
  final String packName;
  final String exportedBy;
  final List<ThirdPartyGame> games;
  const OffPack({this.packName = 'offplay-pack', this.exportedBy = 'OffPlay $kPackAppVersion', required this.games});
}

/// 规范化 id：只保留字母数字下划线，必须以 `tp_` 开头（避免与内置游戏冲突）。
String sanitizeGameId(String raw) {
  var s = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
  s = s.replaceAll(RegExp(r'^_+|_+$'), '');
  if (s.isEmpty) s = 'game';
  if (!s.startsWith('tp_')) s = 'tp_$s';
  if (s.length > 40) s = s.substring(0, 40).replaceAll(RegExp(r'_+$'), '');
  return s;
}

String _cleanText(String s, int max, [String fallback = '']) {
  final t = s.trim();
  if (t.isEmpty) return fallback;
  if (t.length <= max) return t;
  // 截断时避免把 emoji / 生僻字的代理对从中间劈开（会产生乱码方块）
  var cut = max;
  final unit = t.codeUnitAt(cut - 1);
  if (unit >= 0xD800 && unit <= 0xDBFF && cut > 1) cut--;
  return t.substring(0, cut);
}

/// 校验并规范化一个游戏；不合法则抛出 [PackError]。
ThirdPartyGame validateGame(ThirdPartyGame g, {int now = 0}) {
  final name = _cleanText(g.name, 40);
  if (name.isEmpty) throw PackError('游戏缺少名称（name）');
  final source = g.source;
  if (source.trim().isEmpty) throw PackError('游戏「$name」没有脚本内容');
  final srcBytes = utf8.encode(source);
  if (srcBytes.length > kMaxSourceBytes) {
    throw PackError('游戏「$name」脚本过大（${srcBytes.length} 字节，上限 $kMaxSourceBytes）');
  }
  if (source.contains('\u0000')) throw PackError('游戏「$name」脚本包含非法字符');
  final id = sanitizeGameId(g.id.isEmpty ? name : g.id);
  return ThirdPartyGame(
    id: id,
    name: name,
    icon: _cleanText(g.icon, 8, '🎮'),
    desc: _cleanText(g.desc, 120),
    author: _cleanText(g.author, 40),
    source: source,
    addedAt: g.addedAt > 0 ? g.addedAt : now,
  );
}

/// 把若干游戏打包成 `.offpack` 字节（zip）。
Uint8List encodePack(List<ThirdPartyGame> games, {String packName = 'offplay-pack', String exportedBy = 'OffPlay $kPackAppVersion', int now = 0}) {
  if (games.isEmpty) throw PackError('没有选中任何游戏');
  if (games.length > kMaxGamesPerPack) throw PackError('单个游戏包最多包含 $kMaxGamesPerPack 款游戏');
  final nowMs = now > 0 ? now : DateTime.now().millisecondsSinceEpoch;
  final seen = <String>{};
  final cleaned = <ThirdPartyGame>[];
  for (final g in games) {
    var v = validateGame(g, now: nowMs);
    // 同一个包内 id 不能重复
    if (!seen.add(v.id)) {
      var n = 2;
      while (!seen.add('${v.id}_$n')) {
        n++;
      }
      v = v.copyWith(id: '${v.id}_$n');
    }
    cleaned.add(v);
  }
  final manifest = {
    'format': kPackFormat,
    'version': kPackVersion,
    'packName': _cleanText(packName, 60, 'offplay-pack'),
    'exportedBy': exportedBy,
    'createdAt': nowMs,
    'games': [for (final g in cleaned) g.toManifestEntry()],
  };
  final arc = Archive();
  final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
  arc.addFile(ArchiveFile.bytes('manifest.json', manifestBytes));
  for (final g in cleaned) {
    arc.addFile(ArchiveFile.bytes('games/${g.id}/main.dart', utf8.encode(g.source)));
  }
  final bytes = ZipEncoder().encode(arc);
  if (bytes.length > kMaxPackBytes) throw PackError('打包后的文件过大（上限 ${kMaxPackBytes ~/ 1024} KB）');
  return Uint8List.fromList(bytes);
}

/// 解析 `.offpack` 字节；格式错误抛出 [PackError]（带中文原因）。
OffPack decodePack(List<int> bytes, {int now = 0}) {
  if (bytes.isEmpty) throw PackError('文件是空的');
  if (bytes.length > kMaxPackBytes) throw PackError('文件过大（上限 ${kMaxPackBytes ~/ 1024} KB）');
  Archive arc;
  try {
    arc = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw PackError('不是有效的 OffPlay 游戏包（.offpack 应为 zip 格式）');
  }
  ArchiveFile? manifestFile;
  for (final f in arc.files) {
    if (f.name == 'manifest.json' || f.name.endsWith('/manifest.json')) {
      manifestFile = f;
      break;
    }
  }
  if (manifestFile == null) throw PackError('游戏包缺少 manifest.json');
  Map<String, dynamic> manifest;
  try {
    final j = jsonDecode(utf8.decode(manifestFile.content));
    if (j is! Map) throw 'manifest 不是对象';
    manifest = Map<String, dynamic>.from(j);
  } catch (_) {
    throw PackError('manifest.json 不是合法的 JSON');
  }
  if (manifest['format'] != kPackFormat) {
    throw PackError('不是 OffPlay 游戏包（format 应为 $kPackFormat）');
  }
  final ver = manifest['version'];
  if (ver is! num || ver.toInt() > kPackVersion || ver.toInt() < 1) {
    throw PackError('游戏包版本不受支持（$ver），请升级 OffPlay');
  }
  final rawGames = manifest['games'];
  if (rawGames is! List || rawGames.isEmpty) throw PackError('游戏包里没有任何游戏');
  if (rawGames.length > kMaxGamesPerPack) throw PackError('游戏包内游戏过多（上限 $kMaxGamesPerPack）');
  final nowMs = now > 0 ? now : DateTime.now().millisecondsSinceEpoch;
  final out = <ThirdPartyGame>[];
  final ids = <String>{};
  for (final raw in rawGames) {
    if (raw is! Map) throw PackError('manifest.json 中 games 元素格式错误');
    final m = Map<String, dynamic>.from(raw);
    final name = _cleanText((m['name'] ?? '').toString(), 40);
    if (name.isEmpty) throw PackError('游戏包中存在没有名称的游戏');
    final rawId = (m['id'] ?? '').toString();
    final id = sanitizeGameId(rawId.isEmpty ? name : rawId);
    final entry = (m['entry'] ?? 'games/$id/main.dart').toString().replaceAll('\\', '/');
    if (entry.startsWith('/') || entry.contains('..')) throw PackError('游戏「$name」的入口路径非法');
    ArchiveFile? sf;
    for (final f in arc.files) {
      if (f.name == entry) {
        sf = f;
        break;
      }
    }
    if (sf == null) throw PackError('游戏「$name」缺少脚本文件：$entry');
    if (sf.size > kMaxSourceBytes) throw PackError('游戏「$name」脚本过大');
    String source;
    try {
      source = utf8.decode(sf.content);
    } catch (_) {
      throw PackError('游戏「$name」脚本不是合法的 UTF-8 文本');
    }
    var g = validateGame(
      ThirdPartyGame(
        id: id,
        name: name,
        icon: (m['icon'] ?? '🎮').toString(),
        desc: (m['desc'] ?? '').toString(),
        author: (m['author'] ?? '').toString(),
        source: source,
        addedAt: nowMs,
      ),
      now: nowMs,
    );
    if (!ids.add(g.id)) {
      var n = 2;
      while (!ids.add('${g.id}_$n')) {
        n++;
      }
      g = g.copyWith(id: '${g.id}_$n');
    }
    out.add(g);
  }
  return OffPack(
    packName: _cleanText((manifest['packName'] ?? 'offplay-pack').toString(), 60, 'offplay-pack'),
    exportedBy: _cleanText((manifest['exportedBy'] ?? '').toString(), 60),
    games: out,
  );
}
