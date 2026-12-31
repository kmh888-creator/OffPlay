import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'settings.dart' show kAppVersion, openExternal;
import 'thirdparty/pack.dart';
import 'thirdparty/script_game.dart';
import 'thirdparty/tp_samples.dart';
import 'thirdparty/tp_store.dart';

const String kMakerGithubUrl = 'https://github.com/kmh888-creator/OffPlay/blob/main/tools/maker.html';

String _stamp() {
  final d = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}${two(d.second)}';
}

void _toast(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
}

String _errText(Object e) => e is PackError ? e.message : e.toString();

/// 导入 .offpack 字节流 → 保存到本地。返回导入的游戏列表。
Future<List<ThirdPartyGame>> importPackBytes(List<int> bytes) async {
  final pack = decodePack(bytes);
  return TpStore.addGames(pack.games);
}

/// 读取 .offpack 文件并导入
Future<List<ThirdPartyGame>> importPackFromFile() async {
  final files = await FilePicker.pickFiles(dialogTitle: '选择 .offpack 游戏包');
  if (files.isEmpty) return const [];
  final pf = files.first;
  final bytes = await pf.readAsBytes();
  return importPackBytes(bytes);
}

/// 导出所选游戏为 .offpack；返回保存位置（Uri）或 null（用户取消）。
Future<Uri?> exportPackToFile(List<ThirdPartyGame> games, {String? packName, String? fileName}) async {
  final bytes = encodePack(games, packName: packName ?? 'OffPlay 游戏包');
  final name = fileName ?? 'offplay-${_stamp()}.$kPackExt';
  try {
    return await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: kPackMime, dialogTitle: '导出 OffPlay 游戏包');
  } on UnimplementedError catch (_) {
    return _fallbackSave(bytes, name);
  } catch (_) {
    // 某些平台不支持保存对话框：写入应用文档目录作为兜底
    return _fallbackSave(bytes, name);
  }
}

Future<Uri?> _fallbackSave(Uint8List bytes, String name) async {
  final dir = await getApplicationDocumentsDirectory();
  final f = File('${dir.path}${Platform.pathSeparator}$name');
  await f.writeAsBytes(bytes, flush: true);
  return Uri.file(f.path);
}

// ============================================================
// 第三方游戏管理页（设置 → 第三方游戏）
// ============================================================
class ThirdPartyPage extends StatefulWidget {
  const ThirdPartyPage({super.key});

  @override
  State<ThirdPartyPage> createState() => _ThirdPartyPageState();
}

class _ThirdPartyPageState extends State<ThirdPartyPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    TpStore.ensureInit();
  }

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final before = TpStore.games.value.map((e) => e.id).toSet();
      final got = await importPackFromFile();
      if (!mounted) return;
      if (got.isEmpty) {
        _toast(context, '未导入任何游戏');
      } else {
        final added = got.where((g) => !before.contains(g.id)).length;
        final updated = got.length - added;
        final parts = <String>[];
        if (added > 0) parts.add('新增 $added 款');
        if (updated > 0) parts.add('更新 $updated 款');
        _toast(context, '导入成功：${parts.join('，')}');
      }
    } catch (e) {
      if (mounted) _toast(context, '导入失败：${_errText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _installSamples() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final got = await importPackBytes(buildSamplePack());
      if (mounted) _toast(context, '已安装 ${got.length} 款示例第三方游戏');
    } catch (e) {
      if (mounted) _toast(context, '安装示例失败：${_errText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(ThirdPartyGame g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('删除「${g.name}」？'),
        content: const Text('将同时删除它的本地最高分记录。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok == true) {
      await TpStore.remove(g.id);
      if (mounted) _toast(context, '已删除「${g.name}」');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    final cs = th.colorScheme;
    final fg = cs.onSurface;
    return Scaffold(
      appBar: AppBar(title: const Text('第三方游戏')),
      body: ValueListenableBuilder<List<ThirdPartyGame>>(
        valueListenable: TpStore.games,
        builder: (context, games, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('自己增加游戏', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
                      const SizedBox(height: 6),
                      Text(
                        '第三方游戏与内置游戏使用同一种语言（Dart 风格脚本 OffScript）。'
                        '用「OffPlay 游戏制作器」把脚本打包成 .offpack 文件，再点下面的“导入游戏包”即可加入游戏列表。',
                        style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.72), height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : _import,
                              icon: const Icon(Icons.file_open_rounded, size: 18),
                              label: const Text('导入游戏包'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _installSamples,
                              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                              label: const Text('安装示例'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScriptDocPage())),
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: const Text('脚本说明 / 制作器'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                child: Text('已导入（${games.length} 款）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg.withValues(alpha: 0.65))),
              ),
              if (games.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text('还没有第三方游戏\n点“导入游戏包”选择 .offpack 文件，或先“安装示例”体验',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.55), height: 1.5)),
                  ),
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < games.length; i++) ...[
                        if (i > 0) Divider(height: 1, indent: 60, color: fg.withValues(alpha: 0.08)),
                        ListTile(
                          leading: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(child: Text(games[i].icon, style: const TextStyle(fontSize: 24))),
                          ),
                          title: Text(games[i].name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${games[i].desc.isNotEmpty ? games[i].desc : '第三方脚本游戏'}${games[i].author.isNotEmpty ? ' · ${games[i].author}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: fg.withValues(alpha: 0.6)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: '删除',
                                icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                                onPressed: () => _delete(games[i]),
                              ),
                              Icon(Icons.chevron_right_rounded, color: fg.withValues(alpha: 0.4)),
                            ],
                          ),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScriptGame(games[i]))),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// 导出游戏页（设置 → 导出游戏）
// ============================================================
class ExportPage extends StatefulWidget {
  const ExportPage({super.key});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  final Set<String> _selected = {};
  bool _inited = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    TpStore.ensureInit();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_inited) {
      _inited = true;
      _selected.addAll(TpStore.games.value.map((e) => e.id));
    }
  }

  Future<void> _export() async {
    if (_busy) return;
    final games = TpStore.games.value.where((g) => _selected.contains(g.id)).toList();
    if (games.isEmpty) {
      _toast(context, '请先勾选要导出的游戏');
      return;
    }
    setState(() => _busy = true);
    try {
      final uri = await exportPackToFile(games, packName: 'OffPlay 导出（${games.length} 款）');
      if (!mounted) return;
      if (uri == null) {
        _toast(context, '已取消导出');
      } else {
        final where = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
        _toast(context, '已导出 ${games.length} 款游戏 → $where');
      }
    } catch (e) {
      if (mounted) _toast(context, '导出失败：${_errText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    final cs = th.colorScheme;
    final fg = cs.onSurface;
    return Scaffold(
      appBar: AppBar(title: const Text('导出游戏')),
      body: ValueListenableBuilder<List<ThirdPartyGame>>(
        valueListenable: TpStore.games,
        builder: (context, games, _) {
          final selCount = games.where((g) => _selected.contains(g.id)).length;
          return Column(
            children: [
              Expanded(
                child: games.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text('还没有可导出的第三方游戏\n请先到“设置 → 第三方游戏”导入 .offpack 游戏包',
                              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.6), height: 1.5)),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                '把已导入的第三方游戏重新打包成 .offpack 文件，导出后的文件与制作器导出的格式完全相同，可以再次被 OffPlay 导入，也可以分享给其他人。',
                                style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.72), height: 1.4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text('选择要导出的游戏', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg.withValues(alpha: 0.65))),
                              const Spacer(),
                              TextButton(
                                onPressed: () => setState(() {
                                  if (selCount == games.length) {
                                    _selected.clear();
                                  } else {
                                    _selected.addAll(games.map((e) => e.id));
                                  }
                                }),
                                child: Text(selCount == games.length ? '取消全选' : '全选'),
                              ),
                            ],
                          ),
                          Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (var i = 0; i < games.length; i++)
                                  CheckboxListTile(
                                    value: _selected.contains(games[i].id),
                                    onChanged: (v) => setState(() {
                                      if (v == true) {
                                        _selected.add(games[i].id);
                                      } else {
                                        _selected.remove(games[i].id);
                                      }
                                    }),
                                    secondary: Text(games[i].icon, style: const TextStyle(fontSize: 24)),
                                    title: Text(games[i].name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                    subtitle: Text(
                                      games[i].desc.isNotEmpty ? games[i].desc : games[i].id,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 12, color: fg.withValues(alpha: 0.6)),
                                    ),
                                    controlAffinity: ListTileControlAffinity.trailing,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy || selCount == 0 ? null : _export,
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: Text(_busy ? '正在导出…' : '导出所选（$selCount 款）为 .offpack'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// 脚本说明 / 制作器入口
// ============================================================
/// 脚本说明全文（「脚本说明 / 制作器」页和内置打包器的「脚本速查」共用）。
const String kScriptDocText = r'''
一、第三方游戏是什么
第三方游戏是用 OffScript 写的单机小游戏。OffScript 与内置游戏使用同一种语言（Dart 语法子集），由 App 内置的解释器运行，所以导入后无需重新安装 App 就能玩、记最高分、再导出。

二、文件格式：.offpack
.offpack 是一个 zip 压缩包，里面是：
  manifest.json
  games/<id>/main.dart
manifest.json 示例：
{
  "format": "offplay-offpack",
  "version": 1,
  "packName": "我的游戏包",
  "games": [
    {"id":"tp_mygame","name":"我的游戏","icon":"🎮","desc":"说明","author":"作者","entry":"games/tp_mygame/main.dart"}
  ]
}
通常不需要手写，用下面的制作器一键生成即可。

三、游戏文件制作器
把制作器网页（tools/maker.html，仓库里同款）保存到手机/电脑，用浏览器打开：
1. 选择或粘贴脚本文件（.dart / .os / .txt 等文本文件）
2. 填写名称、图标（一个 emoji）、简介、作者、id（可选，自动加 tp_ 前缀）
3. 点击“生成 .offpack”，下载得到游戏包
4. 打开 OffPlay → 设置 → 第三方游戏 → 导入游戏包，选择该文件即可增加游戏
制作器完全在浏览器本地运行，不联网、不上传任何内容。

四、写出可玩的脚本
1. 画布逻辑尺寸：变量 W、H，或用 draw(g) 里的 g.width / g.height。
2. 生命周期函数（都可选）：
   void init()                     开始/重开时调用一次
   void update(double dt)          每帧调用（约 16ms 一次）
   void draw(Canvas g)             每帧绘制
   void onTap(double x, double y)  点击
   void onDrag(x, y, dx, dy)       按住拖动
   void onRelease()                手指抬起
3. 绘图对象 g：
   g.clear(color)                          清屏填充
   g.rect(x, y, w, h, color[, radius])     矩形
   g.circle(x, y, r, color)                圆
   g.line(x1, y1, x2, y2, color[, width])  线段
   g.text(s, x, y, size, color[, align])   文字，align: 0 左 1 中 2 右，y 为垂直中心
   g.emoji(s, x, y, size)                  emoji（x, y 为中心）
   颜色用 0xAARRGGBB，如 0xFF38BDF8；只写 0xRRGGBB 也会自动补不透明。
4. 计分与结束：
   全局变量 score 会显示在顶部并记录最高分；
   调用 finish("结算文字") 结束本局。
5. 语法：var / int / double / String / bool 声明，函数，if/else，while，for(;;)，for (var x in list)，break/continue/return，列表 [1,2,3]，字符串 +，? : 三元运算。
6. 内置函数：rand(a,b)、randInt(a,b)、abs、sin、cos、tan、atan2、sqrt、pow、floor、ceil、round、min、max、str、int、len、print、finish、pi。
7. 列表方法：add、remove、removeAt、clear、contains、indexOf、insert、join；列表有 length 属性。
8. 字符串方法：length、toUpperCase、toLowerCase、substring、contains、split、trim。

五、最小示例
int score = 0;
double x = 180;
void init() { score = 0; }
void update(double dt) { }
void draw(Canvas g) {
  g.clear(0xFF0B1220);
  g.circle(x, g.height - 80, 24, 0xFF38BDF8);
  g.text("得分 " + str(score), 12, 24, 16, 0xFFFFFFFF);
}
void onTap(double tx, double ty) { x = tx; }

六、导出与再次导入
设置 → 导出游戏：勾选任意多个已导入的第三方游戏 → 导出为 .offpack。该文件可直接再次导入本 App，也可以发给别人用。
''';

class ScriptDocPage extends StatelessWidget {
  const ScriptDocPage({super.key});


  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      appBar: AppBar(title: const Text('脚本说明 / 制作器')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('游戏文件制作器', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
                  const SizedBox(height: 6),
                  Text(
                    '制作器是一个单文件网页（OffPlay-游戏制作器.html / 仓库 tools/maker.html），完全离线运行。'
                    '把脚本文件导入制作器即可导出 .offpack 导入文件，再回到“第三方游戏”导入即可增加游戏。',
                    style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.72), height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => openExternal(context, Uri.parse(kMakerGithubUrl)),
                    icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                    label: const Text('在浏览器查看制作器源码'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                kScriptDocText.trim(),
                style: TextStyle(fontSize: 12.5, color: fg.withValues(alpha: 0.82), height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 供首页/设置显示的当前版本标签。
const String kThirdPartyVersionTag = 'OffPlay $kAppVersion';
