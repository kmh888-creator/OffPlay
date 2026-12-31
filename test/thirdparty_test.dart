import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:offplay/thirdparty/pack.dart';
import 'package:offplay/thirdparty/script_game.dart';
import 'package:offplay/thirdparty/script_lang.dart';
import 'package:offplay/thirdparty/tp_samples.dart';

class FakeCanvas implements ScriptCanvas {
  @override
  double width = 360;
  @override
  double height = 640;
  final List<String> calls = [];
  @override
  void clear(int color) => calls.add('clear:$color');
  @override
  void rect(double x, double y, double w, double h, int color, double radius) => calls.add('rect');
  @override
  void circle(double x, double y, double r, int color) => calls.add('circle');
  @override
  void line(double x1, double y1, double x2, double y2, int color, double stroke) => calls.add('line');
  @override
  void text(String s, double x, double y, double size, int color, int align) => calls.add('text:$s');
  @override
  void emoji(String e, double x, double y, double size) => calls.add('emoji:$e');
}

void main() {
  group('OffScript 解释器', () {
    test('基础语法：变量、运算、if/while/for/for-in、函数、递归、字符串', () {
      final vm = ScriptVm(seed: 1);
      vm.setCanvasSize(200, 100);
      vm.load(r'''
int add(int a, int b) { return a + b; }
int fib(int n) { if (n < 2) return n; return fib(n - 1) + fib(n - 2); }
var total = 0;
for (var i = 0; i <= 10; i++) { total += i; }
var words = ["a", "b", "c"];
var joined = "";
for (var w in words) { joined = joined + w; }
while (total > 0) { total = total - 5; }
var t = total < 0 ? "neg" : "ok";
double half = 7 / 2;
var lst = [1, 2, 3];
lst[0] = lst[0] + 9;
lst.add(lst.length);
var ok = (half == 3.5) && (add(2, 3) == 5);
var f = fib(10);
var s = str(1.50) + "|" + str(4) + "|" + str(true);
var r = randInt(2, 2);
''');
      final g = vm.globals;
      expect(g["total"], 0.0);
      expect(g['joined'], 'abc');
      expect(g['t'], 'ok');
      expect(g['half'], 3.5);
      expect(g['ok'], true);
      expect(g['f'], 55.0);
      expect(g['s'], '1.5|4|true');
      expect(g['r'], 2.0);
      expect(g["lst"], [10.0, 2.0, 3.0, 3.0]);
    });

    test('内置数学函数与常量', () {
      final vm = ScriptVm(seed: 3);
      vm.load(r'''
var a = abs(-3.5);
var b = sqrt(16);
var c = min(2, 9) + max(1, 4);
var d = floor(2.7) + ceil(2.1) + round(2.5);
var e = pow(2, 10);
var f = sin(0) + cos(0);
var r = rand(0, 1);
var ok = pi > 3.14 && pi < 3.15;
''');
      final g = vm.globals;
      expect(g['a'], 3.5);
      expect(g['b'], 4.0);
      expect(g['c'], 6.0);
      expect(g['d'], 8.0);
      expect(g['e'], 1024.0);
      expect(g['f'], 1.0);
      expect(g['ok'], true);
      expect(g['r'] as double, inInclusiveRange(0, 1));
    });

    test('错误提示：未定义变量/除零/语法错误', () {
      expect(() => ScriptVm().load('x = 1;'), throwsA(isA<ScriptError>()));
      expect(() => ScriptVm().load('var a = 1; a = a / 0;'), throwsA(isA<ScriptError>()));
      expect(() => ScriptVm().load('var a = ;'), throwsA(isA<ScriptError>()));
      expect(() => ScriptVm().load('if (1) { }'), throwsA(isA<ScriptError>()));
      expect(() => ScriptVm().load('var s = "abc'), throwsA(isA<ScriptError>()));
    });

    test('示例脚本 1：接苹果（init/update/draw/onDrag）', () {
      final vm = ScriptVm(seed: 5);
      vm.setCanvasSize(360, 640);
      vm.load(kSampleCatch);
      final g = FakeCanvas();
      expect(vm.callHook('init', const []), true);
      for (var i = 0; i < 400; i++) {
        vm.callHook('update', const [0.016]);
        // 追踪苹果位置并移动篮子去接
        final ax = vm.globals['ax'] as double;
        vm.callHook('onDrag', [ax, 600.0, 0.0, 0.0]);
        vm.callHook('draw', [g]);
      }
      expect(g.calls.contains('emoji:🍎'), true);
      expect(g.calls.any((c) => c.startsWith('text:得分')), true);
      expect((vm.globals['score'] as double) > 0, true);
    });

    test('示例脚本 2：打砖块（列表碰撞 + finish）', () {
      final vm = ScriptVm(seed: 7);
      vm.setCanvasSize(360, 640);
      String? finished;
      vm.onFinish = (m) => finished = m;
      vm.load(kSampleBreakout);
      final g = FakeCanvas();
      vm.callHook('init', const []);
      for (var i = 0; i < 20000 && finished == null; i++) {
        vm.callHook('update', const [0.016]);
        // 自动追球
        final bx = vm.globals['bx'] as double;
        vm.callHook('onDrag', [bx.clamp(40.0, 320.0), 600.0, 0.0, 0.0]);
        vm.callHook('draw', [g]);
      }
      expect((vm.globals['score'] as double) > 0, true);
      expect(finished, isNotNull);
    });

    test('示例脚本 3：跳跃小鸟（点击跳跃 + 失败结算）', () {
      final vm = ScriptVm(seed: 9);
      vm.setCanvasSize(360, 640);
      String? finished;
      vm.onFinish = (m) => finished = m;
      vm.load(kSampleJumper);
      final g = FakeCanvas();
      vm.callHook('init', const []);
      for (var i = 0; i < 6000 && finished == null; i++) {
        vm.callHook('update', const [0.016]);
        final y = vm.globals['y'] as double;
        if (y > 420) vm.callHook('onTap', [70.0, y]);
        vm.callHook('draw', [g]);
      }
      expect(finished, isNotNull);
      expect(finished, startsWith('得分 '));
    });
  });

  group('OffPack 游戏包', () {
    test('打包 → 解包往返一致', () {
      final games = sampleGames(now: 1700000000000);
      final bytes = encodePack(games, packName: '测试包', now: 1700000000001);
      expect(bytes.length > 100, true);
      final pack = decodePack(bytes);
      expect(pack.packName, '测试包');
      expect(pack.games.length, 3);
      expect(pack.games[0].id, 'tp_catch_apple');
      expect(pack.games[0].name, '接苹果');
      expect(pack.games[0].icon, '🍎');
      expect(pack.games[0].source, kSampleCatch);
      expect(pack.games[1].source, kSampleBreakout);
      expect(pack.games[2].source, kSampleJumper);
      // 再打包再解包仍然一致（导出游戏 → 再次导入）
      final bytes2 = encodePack(pack.games, packName: '二次导出');
      final pack2 = decodePack(bytes2);
      expect(pack2.games.map((e) => e.source).toList(), pack.games.map((e) => e.source).toList());
    });

    test('示例包可解包', () {
      final pack = decodePack(buildSamplePack(now: 1));
      expect(pack.games.map((e) => e.id).toList(), ['tp_catch_apple', 'tp_breakout', 'tp_jumper']);
    });

    test('id 规范化：自动加 tp_ 前缀且只保留安全字符', () {
      expect(sanitizeGameId('My Game!'), 'tp_my_game');
      expect(sanitizeGameId('tp_ok_1'), 'tp_ok_1');
      expect(sanitizeGameId(''), 'tp_game');
      expect(sanitizeGameId('中文名'), 'tp_game');
      expect(sanitizeGameId('a' * 80).length <= 40, true);
    });

    test('非法包给出中文错误', () {
      expect(() => decodePack(const []), throwsA(isA<PackError>()));
      expect(() => decodePack(utf8.encode('not a zip')), throwsA(isA<PackError>()));
      final ok = encodePack(sampleGames(now: 1));
      // 损坏的 zip
      final bad = Uint8List.fromList(ok.sublist(0, ok.length ~/ 2));
      expect(() => decodePack(bad), throwsA(isA<PackError>()));
      // 空包
      expect(() => encodePack(const []), throwsA(isA<PackError>()));
      // 缺少脚本
      expect(() => validateGame(const ThirdPartyGame(id: 'x', name: '空', icon: '🎮', source: '   ')), throwsA(isA<PackError>()));
      expect(() => validateGame(const ThirdPartyGame(id: 'x', name: '', icon: '🎮', source: 'void init() {}')), throwsA(isA<PackError>()));
    });

    test('包内重名 id 自动去重、同 id 重复导入覆盖', () {
      final a = sampleGames(now: 1)[0];
      final b = a.copyWith(name: '接苹果 2');
      final bytes = encodePack([a, b]);
      final pack = decodePack(bytes);
      expect(pack.games.map((e) => e.id).toList(), ['tp_catch_apple', 'tp_catch_apple_2']);
      final again = decodePack(encodePack([a.copyWith(desc: '新说明')]));
      expect(again.games.single.id, 'tp_catch_apple');
      expect(again.games.single.desc, '新说明');
    });

    test('脚本颜色：0xRRGGBB 自动补 alpha', () {
      expect(scriptColor(0xFF112233).toARGB32(), 0xFF112233);
      expect(scriptColor(0x112233).toARGB32(), 0xFF112233);
      expect(scriptColor(0x80112233).toARGB32(), 0x80112233);
    });
  });
}
