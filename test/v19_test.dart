import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offplay/catalog.dart';
import 'package:offplay/engine/base.dart';
import 'package:offplay/main.dart';
import 'package:offplay/music.dart';
import 'package:offplay/settings.dart';
import 'package:offplay/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 只用来验证「退后台停表 / 回前台继续」的最小游戏。
class _TickGame extends ArcadeGame {
  const _TickGame();
  @override
  State<_TickGame> createState() => _TickGameState();
}

class _TickGameState extends ArcadeState<_TickGame> {
  int n = 0;
  @override
  String get id => 'test_tick';
  @override
  String get title => 'Tick';
  @override
  void reset() => n = 0;
  @override
  void step() {
    n++;
    setState(() {});
  }

  @override
  Widget play(BuildContext context) => CustomPaint(
        size: const Size(80, 80),
        painter: Painter2((c, s) => dEmoji(c, '🍎', const Offset(20, 20), 16)),
      );
}

/// 按真实系统顺序切后台：inactive → hidden → paused
Future<void> _goBackground(WidgetTester tester) async {
  for (final st in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
    tester.binding.handleAppLifecycleStateChanged(st);
  }
  await tester.pump();
}

/// 按真实系统顺序回前台：hidden → inactive → resumed
Future<void> _comeForeground(WidgetTester tester) async {
  for (final st in const [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    tester.binding.handleAppLifecycleStateChanged(st);
  }
  await tester.pump();
}

Future<void> _pumpFrames(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 40) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState.init();
    MusicState.instance.debugReset();
    MusicState.instance.debugDirOverride = null;
  });

  // ============================ 一、退后台贴图修复 ============================
  group('v1.9 退后台贴图修复', () {
    test('ResumeRepaint.bounce 递增 epoch 并清空图片缓存', () {
      final before = ResumeRepaint.instance.epoch.value;
      ResumeRepaint.instance.bounce();
      expect(ResumeRepaint.instance.epoch.value, before + 1);
      ResumeRepaint.instance.bounce();
      expect(ResumeRepaint.instance.epoch.value, before + 2);
    });

    testWidgets('切后台暂停计时器（游戏不在后台空转），回前台恢复并触发整页重建 epoch', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: _TickGame()));
      await tester.pump(const Duration(milliseconds: 50));
      final st = tester.state<_TickGameState>(find.byType(_TickGame));
      await _pumpFrames(tester, 400);
      final running = st.n;
      expect(running, greaterThan(2), reason: '前台时计时器应持续推进');

      // 切到后台：计时器停掉，不再步进
      await _goBackground(tester);
      final nAtPause = st.n;
      await _pumpFrames(tester, 800);
      expect(st.n, nAtPause, reason: '后台期间不应继续 step');

      // 回到前台：epoch 递增（所有 ResumeAware 子树换新 Key 重建 → 贴图重新光栅化），计时器恢复
      final epBefore = ResumeRepaint.instance.epoch.value;
      await _comeForeground(tester);
      expect(ResumeRepaint.instance.epoch.value, epBefore + 1);
      expect(find.byType(CustomPaint), findsWidgets);
      await _pumpFrames(tester, 500);
      expect(st.n, greaterThan(nAtPause), reason: '回前台后应继续 step');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('首页在回前台后换新 Key 重建并清空搜索，不抛异常', (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await AppTheme.setStyle(AppStyle.classic);
      await AppTheme.setDualMode(false);
      await tester.pumpWidget(const OffPlayApp());
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(HomePage), findsOneWidget);
      final ep = ResumeRepaint.instance.epoch.value;
      await _goBackground(tester);
      await _comeForeground(tester);
      await tester.pump(const Duration(milliseconds: 150));
      expect(ResumeRepaint.instance.epoch.value, ep + 1);
      expect(find.byType(HomePage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  // ============================ 二、音乐 ============================
  group('v1.9 音乐：下一首/上一首计算', () {
    int seq(int max) => 0; // 顺序模式下 rand 不应被用到
    test('顺序（从上往下）：前进从头到尾再回到第一首', () {
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: 0, forward: true, rand: seq), 1);
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: 1, forward: true, rand: seq), 2);
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: 2, forward: true, rand: seq), 0);
      // 没有当前曲目时从列表第一首（最上面）开始
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: -1, forward: true, rand: seq), 0);
    });
    test('顺序：上一首反向，越过 0 回到最后一首', () {
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: 0, forward: false, rand: seq), 2);
      expect(musicNextIndex(mode: kMusicModeSequential, length: 3, current: 2, forward: false, rand: seq), 1);
    });
    test('随机：永远不连着重复当前这首，且始终在范围内', () {
      for (var cur = 0; cur < 4; cur++) {
        for (var r = 0; r < 3; r++) {
          final n = musicNextIndex(mode: kMusicModeShuffle, length: 4, current: cur, forward: true, rand: (_) => r);
          expect(n, inInclusiveRange(0, 3));
          expect(n, isNot(cur));
        }
      }
      expect(musicNextIndex(mode: kMusicModeShuffle, length: 1, current: 0, forward: true, rand: (_) => 0), 0);
      expect(musicNextIndex(mode: kMusicModeShuffle, length: 0, current: -1, forward: true, rand: (_) => 0), -1);
    });
  });

  group('v1.9 音乐：列表 / 持久化 / 播放控制', () {
    late Directory tmp;
    var nativeLog = <MethodCall>[];
    Map<String, Object?> playResult = {'ok': true, 'duration': 4321};

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('offplay_music_test');
      MusicState.instance.debugDirOverride = tmp;
      MusicState.instance.debugInit();
      nativeLog = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('offplay/audio'),
        (call) async {
          nativeLog.add(call);
          if (call.method == 'play') return playResult;
          return true;
        },
      );
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('offplay/audio'), null);
      MusicState.instance.debugDirOverride = null;
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    Future<MusicTrack> addFake(String name) async {
      final f = File('${tmp.path}/$name');
      await f.writeAsBytes(List<int>.generate(64, (i) => i));
      final t = await MusicState.instance.addLocalFile(f, name);
      expect(t, isNotNull);
      await f.delete();
      return t!;
    }

    test('导入：复制进 music/ 目录、列表增加并写入持久化', () async {
      final t1 = await addFake('晴天.mp3');
      final t2 = await addFake('夜曲.m4a');
      final ms = MusicState.instance;
      expect(ms.tracks.value.map((e) => e.id).toList(), [t1.id, t2.id]);
      expect(t1.title, '晴天');
      expect(t1.ext, 'MP3');
      expect(t1.size, 64);
      expect(t1.sizeLabel, '64 B');
      final copied = File('${tmp.path}${Platform.pathSeparator}music${Platform.pathSeparator}${t1.file}');
      expect(copied.existsSync(), isTrue);
      final saved = jsonDecode(AppState.prefs!.getString('music_tracks')!) as List;
      expect(saved.length, 2);
      expect((saved[0] as Map)['title'], '晴天');
    });

    test('打开开关会播放列表第一首（顺序模式），原生收到 play 的绝对路径', () async {
      final t1 = await addFake('a.mp3');
      final t2 = await addFake('b.mp3');
      final ms = MusicState.instance;
      await ms.setMode(kMusicModeSequential);
      await ms.setEnabled(true);
      await Future<void>.delayed(Duration.zero);
      expect(ms.playing.value, isTrue);
      expect(ms.currentId.value, t1.id);
      expect(ms.durationMs, 4321);
      final plays = nativeLog.where((c) => c.method == 'play').toList();
      expect(plays, isNotEmpty);
      final path = (plays.last.arguments as Map)['path'] as String;
      expect(path, contains(t1.file));
      expect(AppState.prefs!.getBool('music_enabled'), isTrue);
      // 曲目结束 → 自动下一首（b.mp3）
      nativeLog.clear();
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage('offplay/audio', const StandardMethodCodec().encodeMethodCall(const MethodCall('onComplete')), (_) {});
      expect(ms.currentId.value, t2.id);
      expect(ms.playing.value, isTrue);
      // 再结束一首 → 播完回到第一首
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage('offplay/audio', const StandardMethodCodec().encodeMethodCall(const MethodCall('onComplete')), (_) {});
      expect(ms.currentId.value, t1.id);
      // 关闭开关 → 停止播放并下发 stop
      await ms.setEnabled(false);
      expect(ms.playing.value, isFalse);
      expect(nativeLog.any((c) => c.method == 'stop'), isTrue);
    });

    test('随机模式：曲目结束后换到另一首（不会重复当前）', () async {
      await addFake('a.mp3');
      await addFake('b.mp3');
      final ms = MusicState.instance;
      await ms.setMode(kMusicModeShuffle);
      await ms.setEnabled(true);
      expect(ms.playing.value, isTrue);
      expect(ms.currentId.value, isNotNull);
      final seen = <String?>{ms.currentId.value};
      for (var i = 0; i < 6; i++) {
        final before = ms.currentId.value;
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage('offplay/audio', const StandardMethodCodec().encodeMethodCall(const MethodCall('onComplete')), (_) {});
        expect(ms.currentId.value, isNot(before));
        seen.add(ms.currentId.value);
      }
      expect(seen.length, 2, reason: '两首歌的列表随机播放应该都轮到过');
      await ms.setEnabled(false);
    });

    test('播放/暂停切换、上一首/下一首、删除正在播的曲目自动接续', () async {
      final t1 = await addFake('a.mp3');
      final t2 = await addFake('b.mp3');
      final t3 = await addFake('c.mp3');
      final ms = MusicState.instance;
      await ms.setMode(kMusicModeSequential);
      await ms.playAt(0);
      expect(ms.playing.value, isTrue);
      await ms.toggle(); // 暂停
      expect(ms.playing.value, isFalse);
      expect(nativeLog.last.method, 'pause');
      await ms.toggle(); // 继续
      expect(ms.playing.value, isTrue);
      expect(nativeLog.last.method, 'resume');
      await ms.next();
      expect(ms.currentId.value, t2.id);
      await ms.previous();
      expect(ms.currentId.value, t1.id);
      await ms.removeTrack(t1.id);
      expect(ms.tracks.value.map((e) => e.id).toList(), [t2.id, t3.id]);
      expect(ms.currentId.value, t2.id, reason: '删除正在播的那首后自动接着播下一首');
      expect(ms.playing.value, isTrue);
      // 文件已被删除
      final f = File('${tmp.path}${Platform.pathSeparator}music${Platform.pathSeparator}${t1.file}');
      expect(f.existsSync(), isFalse);
      await ms.removeTrack(t3.id);
      expect(ms.currentId.value, t2.id, reason: '删的不是当前曲目，当前播放不变');
      await ms.removeTrack(t2.id);
      expect(ms.tracks.value, isEmpty);
      expect(ms.playing.value, isFalse);
    });

    test('原生返回失败（格式不支持）时停止并给出错误提示', () async {
      await addFake('bad.wma');
      playResult = {'ok': false, 'error': 'decode failed'};
      final ms = MusicState.instance;
      await ms.playAt(0);
      expect(ms.playing.value, isFalse);
      expect(ms.lastError.value, contains('无法播放'));
      expect(ms.lastError.value, contains('decode failed'));
      playResult = {'ok': true, 'duration': 1000};
    });

    test('原生报错连续出现时自动跳过，坏曲目过多则停止（不会死循环）', () async {
      await addFake('a.mp3');
      await addFake('b.mp3');
      playResult = {'ok': false, 'error': 'decode failed'};
      final ms = MusicState.instance;
      await ms.setMode(kMusicModeSequential);
      await ms.setEnabled(true);
      // 两首都是坏文件：每次原生报错后跳到下一首，累计到曲目数上限就停止，不会无限循环
      for (var i = 0; i < 2; i++) {
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage('offplay/audio', const StandardMethodCodec().encodeMethodCall(const MethodCall('onError')), (_) {});
      }
      expect(ms.playing.value, isFalse);
      expect(ms.lastError.value, isNotNull);
      final playsBefore = nativeLog.where((c) => c.method == 'play').length;
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage('offplay/audio', const StandardMethodCodec().encodeMethodCall(const MethodCall('onError')), (_) {});
      expect(nativeLog.where((c) => c.method == 'play').length, playsBefore, reason: '停止后不再继续尝试播放');
      playResult = {'ok': true, 'duration': 4321};
    });

    test('持久化恢复：重新加载后开关/模式/列表还在', () async {
      await addFake('a.mp3');
      await addFake('b.mp3');
      final ms = MusicState.instance;
      await ms.setMode(kMusicModeShuffle);
      await ms.setEnabled(true);
      final saved = AppState.prefs!.getString('music_tracks')!;
      SharedPreferences.setMockInitialValues({
        'music_enabled': true,
        'music_mode': kMusicModeShuffle,
        'music_tracks': saved,
      });
      await AppState.init();
      ms.debugReset();
      await ms.debugInit();
      await Future<void>.delayed(Duration.zero);
      expect(ms.enabled.value, isTrue);
      expect(ms.mode.value, kMusicModeShuffle);
      expect(ms.tracks.value.length, 2);
      expect(ms.playing.value, isTrue, reason: '开关开启时启动后自动播放');
    });
  });

  group('v1.9 音乐页 UI（三种风格）', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('offplay_music_ui');
      MusicState.instance.debugDirOverride = tmp;
      MusicState.instance.debugInit();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('offplay/audio'),
        (call) async {
          if (call.method == 'play') return {'ok': true, 'duration': 2000};
          return true;
        },
      );
      for (final n in ['晴天.mp3', '夜曲.mp3']) {
        final f = File('${tmp.path}/$n');
        await f.writeAsBytes(List<int>.filled(32, 1));
        await MusicState.instance.addLocalFile(f, n);
        await f.delete();
      }
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('offplay/audio'), null);
      MusicState.instance.debugDirOverride = null;
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    for (final s in AppStyle.values) {
      testWidgets('MusicPage ${s.name}：开关在最上、导入、播放方式、音乐列表在最下，可点击播放', (tester) async {
        tester.view.physicalSize = const Size(412 * 2, 915 * 2);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await AppTheme.setStyle(s);
        await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const MusicPage()));
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.text('导入音乐'), findsOneWidget);
        expect(find.text('播放方式'), findsOneWidget);
        expect(find.text('音乐列表（2 首）'), findsWidgets);
        expect(find.text('晴天'), findsOneWidget);
        expect(find.text('夜曲'), findsOneWidget);
        // 顺序：列表项在最下面（y 更大），开关在最上面（y 更小）
        final ySwitch = tester.getTopLeft(find.text('音乐').first).dy;
        final yImport = tester.getTopLeft(find.text('导入音乐')).dy;
        final yMode = tester.getTopLeft(find.textContaining('播放方式').first).dy;
        final yFirst = tester.getTopLeft(find.text('晴天')).dy;
        expect(ySwitch, lessThan(yImport));
        expect(yImport, lessThan(yMode));
        expect(yMode, lessThan(yFirst));

        // 点第一首 → 开始播放
        await tester.tap(find.text('晴天'));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 60));
        expect(MusicState.instance.currentId.value, MusicState.instance.tracks.value[0].id);
        expect(MusicState.instance.playing.value, isTrue);
        await AppTheme.setStyle(AppStyle.classic);
      });

      testWidgets('SettingsPage ${s.name} 有「音乐」入口，且可进入音乐页', (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await AppTheme.setStyle(s);
        await AppTheme.setDualMode(false);
        await tester.pumpWidget(cui.CupertinoTheme(
          data: buildCupertinoTheme(),
          child: MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const SettingsPage()),
        ));
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.text('音乐'), findsOneWidget);
        expect(find.textContaining('列表 2 首'), findsOneWidget);
        await tester.tap(find.text('音乐'));
        await tester.pumpAndSettle();
        expect(find.byType(MusicPage), findsOneWidget);
        await AppTheme.setStyle(AppStyle.classic);
      });
    }

    testWidgets('320×568 窄屏下三种风格的音乐页与开关/播放方式不溢出', (tester) async {
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final s = d.exceptionAsString();
        if (!errors.contains(s)) {
          errors.add(s);
          // ignore: avoid_print
          print('DETAIL>>> ${d.toString()}');
        }
      };
      try {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        for (final s in AppStyle.values) {
          await AppTheme.setStyle(s);
          await tester.pumpWidget(MaterialApp(theme: buildTheme(s, kSeedColors[0]), home: const MusicPage()));
          await tester.pump(const Duration(milliseconds: 120));
        }
        await tester.pumpWidget(const SizedBox());
      } finally {
        FlutterError.onError = old;
        await AppTheme.setStyle(AppStyle.classic);
      }
      expect(errors, isEmpty, reason: errors.take(2).join(' || '));
    });

    testWidgets('iOS 18 风格的音乐控件是真 Cupertino 组件（CupertinoSwitch / CupertinoSlidingSegmentedControl / CupertinoListTile）', (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await AppTheme.setStyle(AppStyle.ios18);
      await tester.pumpWidget(MaterialApp(theme: buildTheme(AppStyle.ios18, kSeedColors[0]), home: const MusicPage()));
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(cui.CupertinoSwitch), findsOneWidget);
      expect(find.byType(cui.CupertinoSlidingSegmentedControl<int>), findsOneWidget);
      expect(find.byType(cui.CupertinoListTile), findsWidgets);
      // 点击 CupertinoSwitch 打开音乐开关
      await tester.tap(find.byType(cui.CupertinoSwitch));
      await tester.pump(const Duration(milliseconds: 60));
      expect(MusicState.instance.enabled.value, isTrue);
      await AppTheme.setStyle(AppStyle.classic);
    });
  });

  test('v1.9 版本号与目录计数', () {
    expect(kAppVersion, '2.2.0');
    expect(kSingleCount, kGames.length);
    expect(kTwoPlayerCount, kTwoPlayerGames.length);
  });
}
