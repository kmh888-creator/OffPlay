import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'engine/base.dart';
import 'catalog.dart';
import 'theme.dart';
import 'settings.dart';
import 'thirdparty/pack.dart';
import 'thirdparty/tp_store.dart';
import 'music.dart';
import 'favorites.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState.init();
  await AppTheme.load();
  await TpStore.ensureInit();
  ResumeRepaint.instance.ensure(); // v1.9：退后台贴图失效修复
  await MusicState.ensureInit(); // v1.9：背景音乐（开关开启时启动即自动播放）
  await FavStore.ensureInit(); // v2.0：收藏夹
  runApp(const OffPlayApp());
}

/// v2.0：首页“收藏”分类的名字（长按游戏卡片即可收藏/取消收藏）。
const String kFavCat = '⭐ 收藏';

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
            // v1.9：根节点统一套 CupertinoTheme，iOS 18 风格下 CupertinoPageRoute 的导航栏 Hero 转场
            // 在 Overlay 里也能拿到同一套 Cupertino 文本样式（否则大标题/小标题样式 inherit 不一致会断言失败）。
            return cui.CupertinoTheme(
              data: buildCupertinoTheme(),
              child: MaterialApp(
                title: 'OffPlay',
                debugShowCheckedModeBanner: false,
                theme: buildTheme(style, seed),
                home: const HomePage(),
              ),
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

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  String cat = '全部';
  String query = '';
  int _epoch = 0;
  final SearchController _searchCtl = SearchController();

  @override
  void initState() {
    super.initState();
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    _searchCtl.dispose();
    super.dispose();
  }

  /// v1.9：退后台回来时整页用新 Key 重建（丢弃旧图层重新光栅化，贴图恢复显示）。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {
        _epoch++;
        query = '';
        _searchCtl.clear();
      });
    }
  }

  Future<void> _open(GameEntry g) async {
    await Navigator.of(context).push(appRoute((_) => g.build()));
    if (mounted) setState(() {});
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(appRoute((_) => const SettingsPage()));
    if (mounted) setState(() {});
  }

  /// v2.0：长按游戏卡片 → 弹出“是否收藏”弹窗；确认后写入本地收藏并刷新首页。
  /// iOS 18 风格用系统 CupertinoAlertDialog，其余风格用 Material AlertDialog。
  Future<void> _askFavorite(GameEntry g) async {
    final isFav = FavStore.has(g.id);
    final ios = AppTheme.isIOSStyle;
    final String message = isFav
        ? '「${g.name}」已经在收藏夹里，要取消收藏吗？'
        : '是否收藏「${g.name}」？\n收藏后可以在「$kFavCat」分类里快速找到它。';
    bool? ok;
    if (ios) {
      ok = await cui.showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => cui.CupertinoAlertDialog(
          title: Text(isFav ? '取消收藏' : '收藏游戏'),
          content: Text(message),
          actions: [
            cui.CupertinoDialogAction(
              isDefaultAction: false,
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            cui.CupertinoDialogAction(
              isDefaultAction: true,
              isDestructiveAction: isFav,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(isFav ? '取消收藏' : '收藏'),
            ),
          ],
        ),
      );
    } else {
      ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Icon(isFav ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFFFC107)),
            const SizedBox(width: 8),
            Expanded(child: Text(isFav ? '取消收藏' : '收藏游戏', maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(isFav ? '取消收藏' : '收藏')),
          ],
        ),
      );
    }
    if (ok != true) return;
    final nowFav = await FavStore.toggle(g.id);
    if (!mounted) return;
    if (!ios) {
      try {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(nowFav ? '已收藏「${g.name}」，可在「$kFavCat」里找到' : '已取消收藏「${g.name}」'),
          duration: const Duration(seconds: 2),
        ));
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey<int>(_epoch),
      child: ValueListenableBuilder<List<ThirdPartyGame>>(
      valueListenable: TpStore.games,
      builder: (context, tpGames, _) => ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) => ValueListenableBuilder<List<String>>(
      valueListenable: FavStore.favorites,
      builder: (context, favIds, _) {
        final tp = dual ? const <GameEntry>[] : thirdPartyEntries(tpGames);
        final all = [...gamesForMode(dual: dual), ...tp];
        // v2.0：收藏夹非空时，在分类最前面（“全部”之后）插入“⭐ 收藏”
        final favSet = favIds.toSet();
        final hasFav = all.any((g) => favSet.contains(g.id));
        final baseCats = [...categoriesForMode(dual: dual), if (tp.isNotEmpty) '第三方'];
        final cats = [
          if (baseCats.isNotEmpty) baseCats.first, // 始终是“全部”
          if (hasFav) kFavCat,
          ...baseCats.skip(baseCats.isEmpty ? 0 : 1),
        ];
        final activeCat = cats.contains(cat) ? cat : '全部';
        final list = all.where((g) {
          if (activeCat == kFavCat) {
            if (!favSet.contains(g.id)) return false;
          } else if (activeCat != '全部' && g.cat != activeCat) {
            return false;
          }
          if (query.isNotEmpty && !g.name.contains(query) && !g.desc.contains(query)) return false;
          return true;
        }).toList();
        final style = AppTheme.style.value;
        switch (style) {
          case AppStyle.classic:
            return _classic(context, dual, all, cats, activeCat, list);
          case AppStyle.m3:
            return _m3(context, dual, all, cats, activeCat, list);
          case AppStyle.ios18:
            return _ios(context, dual, all, cats, activeCat, list);
        }
      },
    ),
    ),
    ),
    );
  }

  // ============================ 默认（深色）风格：OffPlay 自有界面 ============================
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
                final fav = FavStore.has(g.id);
                return InkWell(
                  key: ValueKey<String>('card-${g.id}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _open(g),
                  onLongPress: () => _askFavorite(g), // v2.0：长按弹出“是否收藏”
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF1E2637), Color(0xFF161C29)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: fav ? const Color(0x66FFC107) : const Color(0x1460A5FA)),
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
                      if (fav)
                        const Positioned(
                          right: 5,
                          top: 5,
                          child: Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFC107), semanticLabel: '已收藏'),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================ Material 3 风格：真正的 M3 组件 ============================
  // SliverAppBar.large / SearchBar / ChoiceChip / SliverGrid + Card.filled / IconButton.filledTonal
  Widget _m3(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    final cs = Theme.of(context).colorScheme;
    final tones = [cs.primaryContainer, cs.secondaryContainer, cs.tertiaryContainer, cs.surfaceContainerHighest];
    final onTones = [cs.onPrimaryContainer, cs.onSecondaryContainer, cs.onTertiaryContainer, cs.onSurface];
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('OffPlay'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton.filledTonal(tooltip: '设置', icon: const Icon(Icons.settings_outlined), onPressed: _openSettings),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: SearchBar(
                controller: _searchCtl,
                hintText: '搜索 ${all.length} 款游戏',
                leading: const Icon(Icons.search),
                elevation: const WidgetStatePropertyAll(0),
                onChanged: (v) => setState(() => query = v.trim()),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
              child: Text(
                dual ? '双人模式 · ${all.length} 款同屏对战' : '单人模式 · ${all.length} 款离线小游戏',
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Center(
                        child: ChoiceChip(
                          label: Text(c),
                          selected: c == activeCat,
                          onSelected: (_) => setState(() => cat = c),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 132),
              delegate: SliverChildBuilderDelegate(
                childCount: list.length,
                (ctx, i) {
                  final g = list[i];
                  final best = AppState.best(g.id);
                  final fav = FavStore.has(g.id);
                  final t = i % tones.length;
                  final fg = onTones[t];
                  return Card.filled(
                    margin: EdgeInsets.zero,
                    color: tones[t],
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    child: InkWell(
                      key: ValueKey<String>('card-${g.id}'),
                      onTap: () => _open(g),
                      onLongPress: () => _askFavorite(g), // v2.0：长按弹出“是否收藏”
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(backgroundColor: fg.withValues(alpha: 0.10), radius: 23, child: Text(g.icon, style: const TextStyle(fontSize: 24))),
                                const SizedBox(height: 8),
                                Text(g.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                                const SizedBox(height: 3),
                                Text(best > 0 ? '最高 $best' : g.cat, style: TextStyle(fontSize: 10, color: fg.withValues(alpha: 0.7))),
                              ],
                            ),
                          ),
                          if (fav)
                            const Positioned(
                              right: 8,
                              top: 8,
                              child: Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B), semanticLabel: '已收藏'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================ iOS 18 风格：真正的 Cupertino 组件 ============================
  // CupertinoPageScaffold / CupertinoSliverNavigationBar(大标题) / CupertinoSearchTextField /
  // CupertinoListSection.insetGrouped + CupertinoListTile（系统分组列表）
  Widget _ios(BuildContext context, bool dual, List<GameEntry> all, List<String> cats, String activeCat, List<GameEntry> list) {
    final order = <String>[];
    final groups = <String, List<GameEntry>>{};
    for (final g in list) {
      // v2.0：收藏视图里所有游戏统一归到“⭐ 收藏”分组下
      final gc = activeCat == kFavCat ? kFavCat : g.cat;
      if (!groups.containsKey(gc)) {
        groups[gc] = [];
        order.add(gc);
      }
      groups[gc]!.add(g);
    }
    final secondary = cui.CupertinoColors.secondaryLabel.resolveFrom(context);
    return cui.CupertinoTheme(
      data: buildCupertinoTheme(),
      child: cui.CupertinoPageScaffold(
        backgroundColor: cui.CupertinoColors.systemGroupedBackground,
        child: CustomScrollView(
          slivers: [
            cui.CupertinoSliverNavigationBar(
              largeTitle: const Text('游戏'),
              trailing: cui.CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                onPressed: _openSettings,
                child: const Icon(cui.CupertinoIcons.gear_alt_fill, size: 26),
              ),
            ),
            cui.SliverSafeArea(
              top: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.only(bottom: 28),
                sliver: SliverList.list(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: cui.CupertinoSearchTextField(
                        placeholder: '搜索 ${all.length} 款游戏',
                        onChanged: (v) => setState(() => query = v.trim()),
                      ),
                    ),
                    // v2.0：分类筛选胶囊（CupertinoButton），收藏后这里会出现“⭐ 收藏”
                    SizedBox(
                      height: 46,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        children: [
                          for (final c in cats)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Center(
                                child: cui.CupertinoButton(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  minimumSize: const Size(0, 32),
                                  borderRadius: BorderRadius.circular(18),
                                  color: c == activeCat ? cui.CupertinoColors.activeBlue : const Color(0x1F767680),
                                  onPressed: () => setState(() => cat = c),
                                  child: Text(
                                    c,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: c == activeCat ? cui.CupertinoColors.white : cui.CupertinoColors.label.resolveFrom(context),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
                      child: Text(
                        dual ? '双人模式 · ${all.length} 款同屏对战' : '单人模式 · ${all.length} 款离线小游戏',
                        style: TextStyle(fontSize: 13, color: secondary),
                      ),
                    ),
                    for (final c in order)
                      cui.CupertinoListSection.insetGrouped(
                        margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        backgroundColor: cui.CupertinoColors.systemGroupedBackground,
                        header: Padding(
                          padding: const EdgeInsets.only(left: 15, bottom: 7),
                          child: Text('$c（${groups[c]!.length}）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: secondary)),
                        ),
                        children: [for (final g in groups[c]!) _iosTile(g, context)],
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                      child: Center(
                        child: Text(
                          dual ? '双人模式仅显示适合两人同屏的 $kTwoPlayerCount 款游戏' : '共 ${all.length} 款离线小游戏 · 全部本地运行',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iosTile(GameEntry g, BuildContext context) {
    final best = AppState.best(g.id);
    final fav = FavStore.has(g.id);
    // v2.0：CupertinoListTile 本身没有 onLongPress，外面套一层只负责长按的手势识别
    return GestureDetector(
      key: ValueKey<String>('card-${g.id}'),
      behavior: HitTestBehavior.translucent,
      onLongPress: () => _askFavorite(g),
      child: cui.CupertinoListTile(
        leading: Text(g.icon, style: const TextStyle(fontSize: 24)),
        title: Row(children: [
          Flexible(child: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (fav) const Padding(padding: EdgeInsets.only(left: 5), child: Icon(cui.CupertinoIcons.star_fill, size: 15, color: Color(0xFFFF9F0A), semanticLabel: '已收藏')),
        ]),
        subtitle: Text(g.desc, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: best > 0
            ? Text('最高 $best', style: TextStyle(fontSize: 13, color: cui.CupertinoColors.secondaryLabel.resolveFrom(context)))
            : const cui.CupertinoListTileChevron(),
        onTap: () => _open(g),
      ),
    );
  }

  // ============================ 默认风格用：通用分类胶囊 ============================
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
