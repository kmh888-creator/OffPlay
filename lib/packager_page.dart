import 'package:material_ui/material_ui.dart';

import 'thirdparty/pack.dart';
import 'thirdparty/script_game.dart';
import 'engine/base.dart';
import 'theme.dart';
import 'thirdparty/tp_samples.dart';
import 'thirdparty_pages.dart' show kScriptDocText, exportPackToFile;

/// 内置打包器里的模板（与「第三方游戏 → 安装示例」以及 maker.html 模板完全一致）。
class _Tpl {
  final String icon, name, desc, id, code;
  const _Tpl(this.icon, this.name, this.desc, this.id, this.code);
}

const List<_Tpl> _kTemplates = [
  _Tpl('🍎', '接苹果', '拖动篮子接住落下的苹果', 'tp_catch_apple', kSampleCatch),
  _Tpl('🧱', '打砖块', '弹球击碎所有砖块', 'tp_breakout', kSampleBreakout),
  _Tpl('🐤', '跳跃小鸟', '点击跳跃穿过柱子', 'tp_jumper', kSampleJumper),
];

String _sanitizeId(String raw) {
  var s = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '_').replaceAll(RegExp(r'_+'), '_');
  s = s.replaceAll(RegExp(r'^_+|_+$'), '');
  if (s.isEmpty) s = 'my_game';
  if (s.length > 32) s = s.substring(0, 32);
  if (s.startsWith('tp_')) s = s.substring(3);
  return 'tp_$s';
}

String _safeFileName(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  if (s.isEmpty) s = 'mygame';
  if (s.length > 32) s = s.substring(0, 32);
  return s;
}

void _snack(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
}

/// 内置打包器（iOS 直接内置；桌面/测试环境同样走这里）。
/// 图文教程 + 模板 + 代码编辑 + 试玩 + 导出 .offpack，全部离线完成。
class PackagerPage extends StatefulWidget {
  const PackagerPage({super.key});

  @override
  State<PackagerPage> createState() => _PackagerPageState();
}

class _PackagerPageState extends State<PackagerPage> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  final TextEditingController _name = TextEditingController(text: _kTemplates[0].name);
  final TextEditingController _icon = TextEditingController(text: _kTemplates[0].icon);
  final TextEditingController _desc = TextEditingController(text: _kTemplates[0].desc);
  final TextEditingController _author = TextEditingController(text: '我');
  final TextEditingController _gid = TextEditingController(text: _kTemplates[0].id);
  final TextEditingController _code = TextEditingController(text: _kTemplates[0].code);
  int _tpl = 0;
  bool _busy = false;

  @override
  void dispose() {
    _tab.dispose();
    _name.dispose();
    _icon.dispose();
    _desc.dispose();
    _author.dispose();
    _gid.dispose();
    _code.dispose();
    super.dispose();
  }

  void _loadTemplate(int i) {
    final t = _kTemplates[i];
    setState(() {
      _tpl = i;
      _name.text = t.name;
      _icon.text = t.icon;
      _desc.text = t.desc;
      _author.text = '我';
      _gid.text = t.id;
      _code.text = t.code;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('已载入模板「${t.name}」，改改数字、颜色或 emoji 就是你的新游戏了'), duration: const Duration(seconds: 2)));
  }

  String? _validate() {
    final src = _code.text;
    final name = _name.text.trim();
    if (src.trim().isEmpty) return '请先写脚本，或点上面的模板载入一个现成的';
    if (name.isEmpty) return '请填写游戏名称';
    if (!RegExp(r'\bvoid\s+draw\s*\(').hasMatch(src)) return '脚本里没有找到 void draw(Canvas g) 绘制函数，游戏会没有画面';
    if (src.length > 256 * 1024) return '脚本太大了（上限 256 KB）';
    return null;
  }

  ThirdPartyGame _currentGame() {
    final name = _name.text.trim();
    var gid = _gid.text.trim();
    gid = _sanitizeId(gid.isEmpty ? name : gid);
    final icon = _icon.text.trim();
    return ThirdPartyGame(
      id: gid,
      name: name,
      icon: icon.isEmpty ? '🎮' : icon,
      desc: _desc.text.trim(),
      author: _author.text.trim(),
      source: _code.text,
      addedAt: 0,
    );
  }

  void _play() {
    final err = _validate();
    if (err != null) {
      _snack(context, err);
      return;
    }
    final g = _currentGame();
    Navigator.of(context).push(appRoute((_) => ScriptGame(g)));
  }

  Future<void> _export() async {
    if (_busy) return;
    final err = _validate();
    if (err != null) {
      _snack(context, err);
      return;
    }
    final g = _currentGame();
    setState(() => _busy = true);
    try {
      final uri = await exportPackToFile([g], packName: g.name, fileName: '${_safeFileName(g.name)}.$kPackExt');
      if (!mounted) return;
      if (uri == null) {
        _snack(context, '已取消导出');
      } else {
        final where = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
        _snack(context, '✅ 已导出 ${g.name}.offpack → $where\n到「设置 → 第三方游戏 → 导入游戏包」选择它即可开玩');
      }
    } catch (e) {
      if (mounted) _snack(context, '导出失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ResumeAware(
      child: Scaffold(
      appBar: AppBar(
        title: const Text('打包器'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: '图文教程'),
            Tab(text: '制作游戏'),
            Tab(text: '脚本速查'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildTutorial(cs),
          _buildEditor(cs),
          _buildCheatSheet(cs),
        ],
      ),
      ),
    );
  }

  // ------------------------------------------------------------
  // Tab 1 图文教程
  // ------------------------------------------------------------
  Widget _buildTutorial(ColorScheme cs) {
    final fg = cs.onSurface;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('📖 新手图文教程 · 第一次做游戏，照着 4 步走就行',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: fg)),
        const SizedBox(height: 6),
        Text('全程离线、不需要懂编程：先选一个模板，改几个数字和 emoji，就能变成你的新游戏。',
            style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.68), height: 1.45)),
        const SizedBox(height: 12),
        _StepCard(
          no: '第 1 步 · 先弄懂两样东西',
          title: '「脚本」和「.offpack」',
          image: 'assets/tutorial/step1.jpg',
          children: [
            _p('脚本就是一页文字代码，它告诉游戏：每一帧画什么（draw）、怎么动（update）、手指点了怎么反应（onTap）。'),
            _p('「.offpack」像一个小纸箱：把脚本、名称、图标、简介一起封进去，就变成可以导入 OffPlay 的游戏包文件。你只管写脚本，装箱由打包器自动完成。'),
          ],
        ),
        _StepCard(
          no: '第 2 步 · 打开打包器',
          title: '从 OffPlay 的「设置 → 开发者」进入',
          image: 'assets/tutorial/step2.jpg',
          children: [
            _li('Android：设置 → 开发者 → 打包器。第一次会提示「安装打包器」，装完桌面上没有它的图标（完全隐藏），只能从 OffPlay 里打开；'),
            _li('iOS：设置 → 开发者 → 打包器，已经内置在 App 里，就是现在这个页面；'),
            _li('电脑：也可以用浏览器打开 Release 里的 OffPlay-2.0.0-maker.html，功能完全一样。'),
          ],
        ),
        _StepCard(
          no: '第 3 步 · 选模板 → 改一改 → 试玩 → 导出',
          title: '最快做出第一个游戏的办法',
          image: 'assets/tutorial/step3.jpg',
          children: [
            _li('到「制作游戏」页点一个模板：🍎 接苹果 / 🧱 打砖块 / 🐤 跳跃小鸟，都是完整可玩的源码；'),
            _li('想改难度就改数字：速度 160 改大 = 更难，篮子宽度 88 改大 = 更简单；'),
            _li('想换样子就改 emoji 和颜色："🍎" 换成 "🍊"，0xFF38BDF8 换成 0xFFFF6B6B；'),
            _li('改个名称和游戏 ID（如 tp_my_apple，不重复就行），先点「试玩」确认好玩，再点「导出 .offpack」保存；'),
          ],
        ),
        _StepCard(
          no: '第 4 步 · 导入 OffPlay，开玩',
          title: '把游戏包装进 OffPlay',
          image: 'assets/tutorial/step4.jpg',
          children: [
            _li('回到 OffPlay → 设置 → 第三方游戏 → 导入游戏包 → 选刚导出的 .offpack；'),
            _li('首页切到「第三方」分类就能看到图标并开玩，最高分会自动记录；'),
            _li('想分享给同学：设置 → 导出游戏，可以把已导入的游戏再打包成 .offpack。'),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('常见问题（报错先看这里）', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 6),
                _li('提示「没有找到 void draw(Canvas g)」：绘制函数名字写错了或漏了，到「脚本速查」抄一份最小示例。'),
                _li('画面全黑 / 不动：draw 里第一句要 g.clear(颜色)；想让东西动，就在 update(dt) 里改坐标。'),
                _li('颜色怎么写：0xAARRGGBB，如 0xFFFF6B6B（红）、0xFF34D399（绿），不要加引号。'),
                _li('能不能直接导入 .py 文件：OffPlay 用的是 Dart 风格脚本，Python 需要改写成同样结构（变量、void update(double dt)、void draw(Canvas g)）。'),
                _li('导入失败：确认选的是 .offpack 文件，单个脚本不超过 256 KB、整包不超过 200 款。'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _tab.animateTo(1),
            icon: const Icon(Icons.brush_rounded, size: 18),
            label: const Text('看完了，去「制作游戏」做一个 →'),
          ),
        ),
      ],
    );
  }

  Widget _p(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 13, height: 1.55)),
      );

  Widget _li(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(top: 1, right: 6), child: Text('•', style: TextStyle(fontSize: 13, height: 1.5))),
            Expanded(child: Text(s, style: const TextStyle(fontSize: 13, height: 1.5))),
          ],
        ),
      );

  // ------------------------------------------------------------
  // Tab 2 制作游戏
  // ------------------------------------------------------------
  Widget _buildEditor(ColorScheme cs) {
    final fg = cs.onSurface;
    final sub = fg.withValues(alpha: 0.62);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('① 选一个模板（可改）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _kTemplates.length; i++)
              ChoiceChip(
                label: Text('${_kTemplates[i].icon} ${_kTemplates[i].name}'),
                selected: _tpl == i,
                onSelected: (_) => _loadTemplate(i),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('② 游戏信息', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
              width: 84,
              child: TextField(
                controller: _icon,
                maxLength: 4,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(labelText: '图标', counterText: '', border: OutlineInputBorder(), isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _name,
                maxLength: 40,
                decoration: const InputDecoration(labelText: '游戏名称 *', counterText: '', border: OutlineInputBorder(), isDense: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _desc,
          maxLength: 120,
          decoration: const InputDecoration(labelText: '简介（可选）', counterText: '', border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _author,
                maxLength: 40,
                decoration: const InputDecoration(labelText: '作者（可选）', counterText: '', border: OutlineInputBorder(), isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _gid,
                maxLength: 40,
                decoration: const InputDecoration(labelText: '游戏 ID（自动加 tp_）', counterText: '', border: OutlineInputBorder(), isDense: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text('③ 脚本代码', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
            const Spacer(),
            Text('${_code.text.length} 字符 / 上限 256K', style: TextStyle(fontSize: 11.5, color: sub)),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _code,
          maxLines: null,
          minLines: 16,
          keyboardType: TextInputType.multiline,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.45),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            filled: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.all(12),
            hintText: '// 在这里写 OffScript 脚本…',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _play,
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('先试玩'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.file_download_outlined, size: 18),
                label: Text(_busy ? '导出中…' : '导出 .offpack'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '试玩直接在内置引擎里运行，不保存、不上传；点「导出 .offpack」后，到 设置 → 第三方游戏 → 导入游戏包 选择该文件即可加入游戏列表。',
          style: TextStyle(fontSize: 12, color: sub, height: 1.45),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // Tab 3 脚本速查
  // ------------------------------------------------------------
  Widget _buildCheatSheet(ColorScheme cs) {
    final fg = cs.onSurface;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              kScriptDocText.trim(),
              style: TextStyle(fontSize: 12.5, color: fg.withValues(alpha: 0.85), height: 1.55),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  final String no, title, image;
  final List<Widget> children;
  const _StepCard({required this.no, required this.title, required this.image, required this.children});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = cs.onSurface;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: cs.surfaceContainerHighest,
                alignment: Alignment.center,
                child: const Icon(Icons.image_outlined, size: 40),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(999)),
                  child: Text(no, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: cs.onPrimary)),
                ),
                const SizedBox(height: 6),
                Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 6),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
