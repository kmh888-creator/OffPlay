import 'package:material_ui/material_ui.dart';
import 'engine/base.dart';
import 'catalog.dart';
import 'theme.dart';
import 'settings.dart';
import 'thirdparty/pack.dart';
import 'thirdparty/tp_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState.init();
  await AppTheme.load();
  await TpStore.ensureInit();
  runApp(const OffPlayApp());
}

class OffPlayApp extends StatelessWidget {
  const OffPlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyle>(
      valueListenable: AppTheme.style,
      builder: (context, style, _) {
        return ValueListenableBuilder<Color>(
          valueListenable: AppTheme.seed,
          builder: (context, seed, __) {
            return MaterialApp(
              title: 'OffPlay',
              debugShowCheckedModeBanner: false,
              theme: buildTheme(style, seed),
              home: const HomePage(),
            );
          },
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String cat = '全部';
  String query = '';

  Future<void> _open(GameEntry g) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => g.build()));
    if (mounted) setState(() {});
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ThirdPartyGame>>(
      valueListenable: TpStore.games,
      builder: (context, tpGames, _) => ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) {
        final tp = dual ? const <GameEntry>[] : thirdPartyEntries(tpGames);
        final all = [...gamesForMode(dual: dual), ...tp];
        final cats = [...categoriesForMode(dual: dual), if (tp.isNotEmpty) '第三方'];
        final activeCat = cats.contains(cat) ? cat : '全部';
        final list = all.where((g) {
          if (activeCat != '全部' && g.cat != activeCat) return false;
          if (query.isNotEmpty && !g.name.contains(query) && !g.desc.contains(query)) return false;
          return true;
        }).toList();
        final style = AppTheme.style.value;
        switch (style) {
          case AppStyle.classic:
            return _classic(context, dual, all, cats, activeCat, list);
          case AppStyle.m3:
            return _m3(context, dual, all, cats, activeCat, list);
          case AppStyle.miuix:
            return _miuix(context, dual, all, cats, activeCat, list);
          case AppStyle.ios18:
            return _ios(context, dual, all, cats, activeCat, list);
        }
      },
    ),
    );
  }

  // ============================ 默认（深色）风格 ============================
  Widget _classic(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Text('🎮 OffPlay', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          // 窄屏（320dp）下副标题需要可收缩，否则会横向溢出
          Flexible(
            child: Text(dual ? '双人模式 · ${all.length} 款' : '离线小游戏合集', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white54)),
          ),
        ]),
        actions: [
          IconButton(tooltip: '设置', icon: const Icon(Icons.settings_outlined), onPressed: _openSettings),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => query = v.trim()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                hintText: '搜索 ${all.length} 款游戏…',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF1A1F2B),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          _chipRow(cats, activeCat, (c) => setState(() => cat = c), selectedColor: const Color(0xFF2563EB), bg: const Color(0xFF1A1F2B), fg: Colors.white70, fgSel: Colors.white),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 124),
              itemCount: list.length,
              itemBuilder: (ctx, i) {
                final g = list[i];
                final best = AppState.best(g.id);
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _open(g),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF1E2637), Color(0xFF161C29)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x1460A5FA)),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(g.icon, style: const TextStyle(fontSize: 32)),
                        const SizedBox(height: 6),
                        Text(g.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        if (best > 0)
                          Text('最高 $best', style: const TextStyle(fontSize: 10, color: Color(0xFF7DD3FC)))
                        else
                          Text(g.cat, style: const TextStyle(fontSize: 10, color: Colors.white38)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================ Material 3 风格 ============================
  Widget _m3(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    final cs = Theme.of(context).colorScheme;
    final tones = [cs.primaryContainer, cs.secondaryContainer, cs.tertiaryContainer, cs.surfaceContainerHigh];
    final onTones = [cs.onPrimaryContainer, cs.onSecondaryContainer, cs.onTertiaryContainer, cs.onSurface];
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('OffPlay', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text(dual ? '双人模式 · ${all.length} 款同屏对战' : '离线小游戏 · ${all.length} 款', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
        toolbarHeight: 60,
        actions: [IconButton(tooltip: '设置', icon: const Icon(Icons.settings_outlined), onPressed: _openSettings)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => query = v.trim()),
              decoration: InputDecoration(
                isDense: true,
                hintText: '搜索 ${all.length} 款游戏',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: cs.surfaceContainerHigh,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
              ),
            ),
          ),
          _chipRow(cats, activeCat, (c) => setState(() => cat = c), selectedColor: cs.primary, bg: cs.surfaceContainerHigh, fg: cs.onSurfaceVariant, fgSel: cs.onPrimary, padH: 6, radius: 20),
          const SizedBox(height: 4),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 132),
              itemCount: list.length,
              itemBuilder: (ctx, i) {
                final g = list[i];
                final best = AppState.best(g.id);
                final t = i % tones.length;
                final fg = onTones[t];
                return Material(
                  color: tones[t],
                  borderRadius: BorderRadius.circular(24),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _open(g),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(color: fg.withValues(alpha: 0.10), shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text(g.icon, style: const TextStyle(fontSize: 26)),
                          ),
                          const SizedBox(height: 8),
                          Text(g.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                          const SizedBox(height: 3),
                          Text(best > 0 ? '最高 $best' : g.cat, style: TextStyle(fontSize: 10, color: fg.withValues(alpha: 0.65))),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================ MIUI X（HyperOS）风格 ============================
  Widget _miuix(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    const accent = Color(0xFF3482FF);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 14, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('OffPlay', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A), letterSpacing: -0.5)),
                        const SizedBox(height: 2),
                        Text(dual ? '双人模式 · ${all.length} 款同屏对战' : '离线小游戏 · ${all.length} 款 · 纯本地', style: const TextStyle(fontSize: 12.5, color: Color(0xFF8A8F99))),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _openSettings,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.settings_outlined, color: Color(0xFF3C3F45), size: 22),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '搜索 ${all.length} 款游戏',
                  hintStyle: const TextStyle(color: Color(0xFF9AA0A8)),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF9AA0A8)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
              ),
            ),
            _chipRow(cats, activeCat, (c) => setState(() => cat = c), selectedColor: accent, bg: Colors.white, fg: const Color(0xFF4B4B4B), fgSel: Colors.white, padH: 6, radius: 18),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 122),
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final g = list[i];
                  final best = AppState.best(g.id);
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _open(g),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(g.icon, style: const TextStyle(fontSize: 32)),
                            const SizedBox(height: 8),
                            Text(g.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
                            const SizedBox(height: 3),
                            Text(best > 0 ? '最高 $best' : g.cat, style: TextStyle(fontSize: 10.5, color: best > 0 ? accent : const Color(0xFF9AA0A8), fontWeight: best > 0 ? FontWeight.w600 : FontWeight.normal)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================ iOS 18 系统 App 风格 ============================
  Widget _ios(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    const accent = Color(0xFF007AFF);
    const label = Color(0xFF1C1C1E);
    const secondary = Color(0xFF8E8E93);
    final order = <String>[];
    final groups = <String, List<GameEntry>>{};
    for (final g in list) {
      if (!groups.containsKey(g.cat)) {
        groups[g.cat] = [];
        order.add(g.cat);
      }
      groups[g.cat]!.add(g);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('游戏', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: label)),
                        const SizedBox(height: 2),
                        Text(dual ? '双人模式 · ${all.length} 款同屏对战' : '单人模式 · ${all.length} 款离线小游戏', style: const TextStyle(fontSize: 13, color: secondary)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _openSettings,
                    child: Container(
                      width: 36,
                      height: 36,
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.settings_rounded, color: accent, size: 21),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '搜索',
                  hintStyle: const TextStyle(color: secondary),
                  prefixIcon: const Icon(Icons.search_rounded, color: secondary),
                  filled: true,
                  fillColor: const Color(0xFFE3E3E8),
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
            ),
            _chipRow(cats, activeCat, (c) => setState(() => cat = c), selectedColor: accent, bg: const Color(0xFFE3E3E8), fg: label, fgSel: Colors.white, padH: 4, radius: 16),
            const SizedBox(height: 4),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  for (final c in order) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 7),
                      child: Text('${c.toUpperCase()}（${groups[c]!.length}）', style: const TextStyle(fontSize: 13, color: secondary, fontWeight: FontWeight.w500)),
                    ),
                    Container(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < groups[c]!.length; i++) ...[
                            if (i > 0) Padding(padding: const EdgeInsets.only(left: 64), child: Container(height: 0.6, color: const Color(0xFFE5E5EA))),
                            _iosRow(groups[c]![i], label, secondary, accent),
                          ],
                        ],
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: Center(
                      child: Text(dual ? '双人模式仅显示适合两人同屏的 $kTwoPlayerCount 款游戏' : '共 ${all.length} 款离线小游戏 · 全部本地运行', style: const TextStyle(fontSize: 12, color: secondary)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iosRow(GameEntry g, Color label, Color secondary, Color accent) {
    final best = AppState.best(g.id);
    return InkWell(
      onTap: () => _open(g),
      child: SizedBox(
        height: 54,
        child: Row(
          children: [
            const SizedBox(width: 12),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(9)),
              alignment: Alignment.center,
              child: Text(g.icon, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: label)),
            ),
            if (best > 0) Padding(padding: const EdgeInsets.only(right: 8), child: Text('最高 $best', style: TextStyle(fontSize: 13, color: secondary))),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFC7C7CC), size: 22),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  // ============================ 通用分类胶囊 ============================
  Widget _chipRow(List<String> cats, String activeCat, void Function(String) onTap,
      {required Color selectedColor, required Color bg, required Color fg, required Color fgSel, double padH = 12, double radius = 18}) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: padH),
        children: [
          for (final c in cats)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onTap: () => onTap(c),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c == activeCat ? selectedColor : bg, borderRadius: BorderRadius.circular(radius)),
                  child: Text(c, style: TextStyle(fontSize: 13, color: c == activeCat ? fgSel : fg, fontWeight: c == activeCat ? FontWeight.w600 : FontWeight.w400)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
