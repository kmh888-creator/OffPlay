import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show MethodCall, MethodChannel, MissingPluginException;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine/base.dart';

/// 支持导入的音频格式（Android MediaPlayer / iOS AVAudioPlayer 均支持的主流格式）。
const List<String> kMusicExtensions = ['mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac', 'opus', 'wma', 'aiff', 'aif', 'mid'];

/// 播放方式：
/// 0 = 随机播放；1 = 列表顺序（从上往下，播完回到第一首）。
const int kMusicModeShuffle = 0;
const int kMusicModeSequential = 1;

String musicModeLabel(int mode) => mode == kMusicModeShuffle ? '随机播放' : '列表顺序（从上往下）';

String musicModeDesc(int mode) => mode == kMusicModeShuffle
    ? '当前：随机播放 —— 每首播完后从列表里随机抽一首（不会连着重复同一首）'
    : '当前：列表顺序 —— 从列表最上面一首开始，从上往下依次播放，播完回到第一首';

/// 播放列表里的一首音乐。
class MusicTrack {
  final String id;
  final String title;
  /// 保存在应用私有 music/ 目录下的文件名（含扩展名）
  final String file;
  final int size;

  const MusicTrack({required this.id, required this.title, required this.file, this.size = 0});

  String get ext {
    final i = file.lastIndexOf('.');
    return i < 0 ? '' : file.substring(i + 1).toUpperCase();
  }

  String get sizeLabel {
    if (size <= 0) return '';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(0)} KB';
    return '${(size / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  Map<String, Object?> toJson() => {'id': id, 'title': title, 'file': file, 'size': size};

  static MusicTrack? fromJson(dynamic v) {
    if (v is! Map) return null;
    final id = v['id'];
    final title = v['title'];
    final file = v['file'];
    if (id is! String || title is! String || file is! String || id.isEmpty || file.isEmpty) return null;
    final size = v['size'];
    return MusicTrack(id: id, title: title, file: file, size: size is num ? size.toInt() : 0);
  }
}

/// 计算下一首 / 上一首在列表中的下标（纯函数，方便单测）。
/// [rand] 接收上限 max，返回 [0, max) 内的随机整数。
int musicNextIndex({
  required int mode,
  required int length,
  required int current,
  required bool forward,
  required int Function(int max) rand,
}) {
  if (length <= 0) return -1;
  if (length == 1) return 0;
  if (mode == kMusicModeShuffle) {
    if (current < 0 || current >= length) return rand(length).clamp(0, length - 1);
    var n = rand(length - 1).clamp(0, length - 2);
    if (n >= current) n += 1; // 跳过当前这首，保证不会连着重复
    return n;
  }
  if (current < 0 || current >= length) return forward ? 0 : length - 1;
  return forward ? (current + 1) % length : (current - 1 + length) % length;
}

class MusicImportResult {
  final int added;
  final String? message;
  const MusicImportResult(this.added, [this.message]);
}

/// 全局音乐服务：导入的音乐保存在应用私有目录 music/ 下，纯本地离线播放；
/// 原生播放器通过 MethodChannel("offplay/audio") 调用（Android: MediaPlayer，iOS: AVAudioPlayer）。
class MusicState {
  static final MusicState instance = MusicState._();
  MusicState._();

  static const MethodChannel _ch = MethodChannel('offplay/audio');
  static const String _kEnabled = 'music_enabled';
  static const String _kMode = 'music_mode';
  static const String _kTracks = 'music_tracks';

  final ValueNotifier<bool> enabled = ValueNotifier(false);
  final ValueNotifier<int> mode = ValueNotifier(kMusicModeSequential);
  final ValueNotifier<List<MusicTrack>> tracks = ValueNotifier(const []);
  final ValueNotifier<String?> currentId = ValueNotifier(null);
  final ValueNotifier<bool> playing = ValueNotifier(false);
  final ValueNotifier<String?> lastError = ValueNotifier(null);

  /// 当前曲目时长（毫秒，由原生播放器返回；未知为 0）
  int durationMs = 0;

  /// 是否成功调用过原生播放器（桌面/测试环境为 false）
  bool nativeAvailable = true;

  /// 测试用：覆盖音乐存放目录
  @visibleForTesting
  Directory? debugDirOverride;

  bool _inited = false;
  int _errStreak = 0;
  final Random _rnd = Random();

  static Future<void> ensureInit() async {
    try {
      await SharedPreferences.getInstance();
    } catch (_) {}
    await instance._init();
  }

  Future<void> _init() async {
    if (_inited) return;
    _inited = true;
    try {
      _ch.setMethodCallHandler(_onNativeCall);
    } catch (_) {}
    final p = AppState.prefs;
    enabled.value = p?.getBool(_kEnabled) ?? false;
    final m = p?.getInt(_kMode) ?? kMusicModeSequential;
    mode.value = m == kMusicModeShuffle ? kMusicModeShuffle : kMusicModeSequential;
    final raw = p?.getString(_kTracks);
    if (raw != null && raw.isNotEmpty) {
      try {
        final arr = jsonDecode(raw);
        if (arr is List) {
          tracks.value = arr.map(MusicTrack.fromJson).whereType<MusicTrack>().toList();
        }
      } catch (_) {}
    }
    // 启动时如果开关是开的且列表不为空 → 自动接着播放
    if (enabled.value && tracks.value.isNotEmpty) {
      unawaited(_autoStart());
    }
  }

  Future<Object?> _onNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onComplete':
        await _onTrackFinished();
        break;
      case 'onError':
        await _onTrackError();
        break;
    }
    return null;
  }

  Future<void> _onTrackFinished() async {
    if (!enabled.value || tracks.value.isEmpty) {
      playing.value = false;
      return;
    }
    await next();
  }

  Future<void> _onTrackError() async {
    _errStreak++;
    if (_errStreak >= max(1, tracks.value.length)) {
      // 所有曲目都播不了：停止，避免死循环
      playing.value = false;
      lastError.value = '音频无法播放，请检查文件格式是否受支持';
      await _invoke('stop');
      return;
    }
    if (enabled.value && tracks.value.length > 1) {
      await next();
    } else {
      playing.value = false;
      lastError.value = '音频无法播放，请检查文件格式是否受支持';
    }
  }

  Future<Directory?> _musicDir() async {
    try {
      Directory? base = debugDirOverride;
      base ??= await getApplicationDocumentsDirectory();
      final d = Directory('${base.path}${Platform.pathSeparator}music');
      if (!await d.exists()) await d.create(recursive: true);
      return d;
    } catch (_) {
      return null;
    }
  }

  int _indexOf(String? id) {
    if (id == null) return -1;
    return tracks.value.indexWhere((t) => t.id == id);
  }

  MusicTrack? get current {
    final i = _indexOf(currentId.value);
    return i < 0 ? null : tracks.value[i];
  }

  Future<bool> _invoke(String method, [Map<String, Object?>? args]) async {
    try {
      await _ch.invokeMethod<Object?>(method, args);
      return true;
    } on MissingPluginException {
      nativeAvailable = false;
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persist() async {
    final p = AppState.prefs;
    if (p == null) return;
    try {
      await p.setBool(_kEnabled, enabled.value);
      await p.setInt(_kMode, mode.value);
      await p.setString(_kTracks, jsonEncode(tracks.value.map((t) => t.toJson()).toList()));
    } catch (_) {}
  }

  // ---------------- 列表管理 ----------------

  /// 导入音乐（文件选择器，支持多选）。
  Future<MusicImportResult> importFiles() async {
    List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        dialogTitle: '选择音乐文件（可多选）',
        type: FileType.custom,
        allowedExtensions: kMusicExtensions,
      );
    } catch (e) {
      return MusicImportResult(0, '打开文件选择器失败：$e');
    }
    if (picked.isEmpty) return const MusicImportResult(0, null);
    var added = 0;
    final failed = <String>[];
    final firstNewIndex = tracks.value.length;
    for (final f in picked) {
      final src = f.path;
      if (src == null || src.isEmpty) {
        failed.add(f.name);
        continue;
      }
      try {
        final t = await _importOne(src, f.name);
        if (t == null) {
          failed.add(f.name);
          continue;
        }
        tracks.value = [...tracks.value, t];
        added++;
      } catch (_) {
        failed.add(f.name);
      }
    }
    await _persist();
    if (added > 0 && enabled.value && !playing.value) {
      // 开关打开时，导入完成直接播放新导入的第一首
      await playAt(firstNewIndex);
    }
    if (added == 0 && failed.isEmpty) return const MusicImportResult(0, '没有导入任何文件');
    return MusicImportResult(added, failed.isEmpty ? null : '${failed.length} 个文件导入失败（${failed.take(2).join('、')}）');
  }

  /// 把一个本地音频文件复制进应用私有目录并生成曲目信息。
  Future<MusicTrack?> _importOne(String srcPath, String displayName) async {
    final dir = await _musicDir();
    if (dir == null) return null;
    final dot = displayName.lastIndexOf('.');
    var title = dot > 0 ? displayName.substring(0, dot) : displayName;
    var ext = dot > 0 ? displayName.substring(dot + 1).toLowerCase() : '';
    if (ext.isEmpty) {
      final sdot = srcPath.lastIndexOf('.');
      if (sdot > 0) ext = srcPath.substring(sdot + 1).toLowerCase();
    }
    if (ext.isEmpty) ext = 'mp3';
    if (title.trim().isEmpty) title = '未命名';
    final id = 'm${DateTime.now().microsecondsSinceEpoch}_${tracks.value.length}';
    final fileName = '$id.$ext';
    final dst = File('${dir.path}${Platform.pathSeparator}$fileName');
    await File(srcPath).copy(dst.path);
    return MusicTrack(id: id, title: title.trim(), file: fileName, size: await dst.length());
  }

  /// 测试用：直接添加一个本地文件（与导入流程一致：复制到音乐目录并写入列表）。
  @visibleForTesting
  Future<MusicTrack?> addLocalFile(File src, String displayName) async {
    final t = await _importOne(src.path, displayName);
    if (t == null) return null;
    tracks.value = [...tracks.value, t];
    await _persist();
    return t;
  }

  /// 删除一首音乐（同时删除本地文件）。如果删的是正在播的那首，自动接着播下一首。
  Future<void> removeTrack(String id) async {
    final list = [...tracks.value];
    final idx = list.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final t = list.removeAt(idx);
    final wasCurrent = currentId.value == id;
    tracks.value = list;
    final dir = await _musicDir();
    if (dir != null) {
      try {
        final f = File('${dir.path}${Platform.pathSeparator}${t.file}');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _persist();
    if (wasCurrent) {
      currentId.value = null;
      if (list.isEmpty) {
        playing.value = false;
        await _invoke('stop');
      } else if (playing.value) {
        final n = idx.clamp(0, list.length - 1);
        await _playTrack(list[n]);
      }
    } else if (list.isEmpty) {
      playing.value = false;
      await _invoke('stop');
    }
  }

  // ---------------- 开关 / 模式 ----------------

  Future<void> setEnabled(bool v) async {
    enabled.value = v;
    await _persist();
    if (v) {
      if (tracks.value.isEmpty) return;
      final cur = current;
      if (cur != null) {
        await _playTrack(cur);
      } else {
        await _autoStart();
      }
    } else {
      playing.value = false;
      await _invoke('stop');
    }
  }

  Future<void> setMode(int m) async {
    mode.value = m == kMusicModeShuffle ? kMusicModeShuffle : kMusicModeSequential;
    await _persist();
  }

  // ---------------- 播放控制 ----------------

  Future<void> _autoStart() async {
    final list = tracks.value;
    if (list.isEmpty) {
      playing.value = false;
      currentId.value = null;
      return;
    }
    final cur = _indexOf(currentId.value);
    int idx;
    if (cur >= 0) {
      idx = musicNextIndex(mode: mode.value, length: list.length, current: cur, forward: true, rand: _rnd.nextInt);
    } else if (mode.value == kMusicModeShuffle) {
      idx = musicNextIndex(mode: mode.value, length: list.length, current: -1, forward: true, rand: _rnd.nextInt);
    } else {
      idx = 0;
    }
    if (idx >= 0) await _playTrack(list[idx]);
  }

  Future<void> _playTrack(MusicTrack t) async {
    currentId.value = t.id;
    durationMs = 0;
    playing.value = true;
    lastError.value = null;
    final dir = await _musicDir();
    if (dir == null) return; // 测试/异常环境：保持 UI 状态即可
    final path = '${dir.path}${Platform.pathSeparator}${t.file}';
    try {
      final r = await _ch.invokeMethod<Object?>('play', {'path': path});
      if (r is Map) {
        if (r['ok'] == true) {
          durationMs = (r['duration'] as num?)?.toInt() ?? 0;
          nativeAvailable = true;
          _errStreak = 0;
        } else {
          nativeAvailable = false;
          playing.value = false;
          lastError.value = '无法播放「${t.title}」：${r['error'] ?? '格式不受支持'}';
        }
      }
    } on MissingPluginException {
      nativeAvailable = false; // 非 Android/iOS 环境（如单元测试），保留乐观 UI 状态
    } catch (e) {
      nativeAvailable = false;
      lastError.value = '无法播放「${t.title}」';
    }
  }

  /// 播放列表里第 [index] 首（下标越界会被忽略）
  Future<void> playAt(int index) async {
    final list = tracks.value;
    if (index < 0 || index >= list.length) return;
    await _playTrack(list[index]);
  }

  /// 播放/暂停：没有当前曲目时按播放方式挑一首开始播。
  Future<void> toggle() async {
    if (playing.value) {
      playing.value = false;
      await _invoke('pause');
      return;
    }
    final cur = current;
    if (cur == null) {
      await _autoStart();
      return;
    }
    playing.value = true;
    final ok = await _invoke('resume');
    if (!ok) {
      // 原生播放器里已经没有这首在暂停着 → 重新加载播放
      await _playTrack(cur);
    }
  }

  /// 下一首（按当前播放方式）
  Future<void> next() async {
    final list = tracks.value;
    if (list.isEmpty) return;
    final idx = musicNextIndex(mode: mode.value, length: list.length, current: _indexOf(currentId.value), forward: true, rand: _rnd.nextInt);
    if (idx >= 0) await _playTrack(list[idx]);
  }

  /// 上一首（顺序模式下往上一首；随机模式下随机抽一首）
  Future<void> previous() async {
    final list = tracks.value;
    if (list.isEmpty) return;
    final cur = _indexOf(currentId.value);
    if (cur < 0) {
      await playAt(0);
      return;
    }
    final idx = musicNextIndex(mode: mode.value, length: list.length, current: cur, forward: false, rand: _rnd.nextInt);
    if (idx >= 0) await _playTrack(list[idx]);
  }

  @visibleForTesting
  void debugReset() {
    enabled.value = false;
    mode.value = kMusicModeSequential;
    tracks.value = const [];
    currentId.value = null;
    playing.value = false;
    lastError.value = null;
    durationMs = 0;
    _errStreak = 0;
    nativeAvailable = true;
  }

  @visibleForTesting
  void debugSetInited(bool v) => _inited = v;

  /// 测试用：重新从 SharedPreferences 加载（先 debugReset / 设置 mock 值再调用）。
  @visibleForTesting
  Future<void> debugInit() async {
    _inited = false;
    await _init();
  }
}
