import 'package:material_ui/material_ui.dart';
import 'engine/base.dart';
import 'catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState.init();
  runApp(const OffPlayApp());
}

class OffPlayApp extends StatelessWidget {
  const OffPlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4F8DF7), brightness: Brightness.dark);
    return MaterialApp(
      title: 'OffPlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF0F1218),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0F1218), surfaceTintColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
      ),
      home: const HomePage(),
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

  @override
  Widget build(BuildContext context) {
    final list = kGames.where((g) {
      if (cat != '全部' && g.cat != cat) return false;
      if (query.isNotEmpty && !g.name.contains(query) && !g.desc.contains(query)) return false;
      return true;
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Text('🎮 OffPlay', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(width: 10),
          Text('离线小游戏合集', style: TextStyle(fontSize: 13, color: Colors.white54)),
        ]),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => query = v.trim()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '搜索 ${kGames.length} 款游戏…',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(Icons.search, color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF1A1F2B),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final c in kCategories)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: cat == c,
                      onSelected: (_) => setState(() => cat = c),
                      backgroundColor: const Color(0xFF1A1F2B),
                      selectedColor: const Color(0xFF2563EB),
                      labelStyle: TextStyle(color: cat == c ? Colors.white : Colors.white70, fontSize: 13),
                      side: BorderSide.none,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.86),
              itemCount: list.length,
              itemBuilder: (ctx, i) {
                final g = list[i];
                final best = AppState.best(g.id);
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => g.build()));
                    if (mounted) setState(() {});
                  },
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
}
