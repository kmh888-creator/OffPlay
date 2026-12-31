// 生成 OffPlay 示例第三方游戏包：dart run tools/gen_sample_pack.dart [输出路径]
import 'dart:io';

import '../lib/thirdparty/pack.dart';
import '../lib/thirdparty/tp_samples.dart';

void main(List<String> args) {
  final out = args.isNotEmpty ? args[0] : 'OffPlay-示例游戏包.offpack';
  final bytes = encodePack(
    sampleGames(now: DateTime.now().millisecondsSinceEpoch),
    packName: 'OffPlay 示例游戏',
  );
  File(out).writeAsBytesSync(bytes);
  stdout.writeln('wrote $out (${bytes.length} bytes)');
}
