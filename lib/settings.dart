import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'devtools.dart';
import 'packager_page.dart';
import 'thirdparty/tp_store.dart';
import 'thirdparty_pages.dart';
import 'theme.dart';

const String kAppVersion = '1.7.0';
const String kGithubRepo = 'https://github.com/kmh888-creator/OffPlay';
const String kGithubReleases = 'https://github.com/kmh888-creator/OffPlay/releases';
const String kFeedbackMail = 'kinglll1311@gmail.com';

Future<void> openExternal(BuildContext context, Uri uri) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('无法打开：$uri')));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('无法打开：$uri')));
    }
  }
}

/// 当前风格下的圆角、分组底色等视觉参数。
class _Look {
  final double radius, pagePadding;
  final Color card, text, sub, accent, divider;
  final bool grouped;
  _Look(this.radius, this.pagePadding, this.card, this.text, this.sub, this.accent, this.divider, this.grouped);
}

_Look _lookOf(BuildContext context) {
  final th = Theme.of(context);
  final cs = th.colorScheme;
  final s = AppTheme.style.value;
  final card = th.cardColor;
  final sub = cs.onSurface.withValues(alpha: 0.58);
  switch (s) {
    case AppStyle.classic:
      return _Look(16, 14, card, cs.onSurface, sub, cs.primary, const Color(0x14FFFFFF), false);
    case AppStyle.m3:
      return _Look(24, 16, card, cs.onSurface, sub, cs.primary, const Color(0x14000000), false);
    case AppStyle.miuix:
      return _Look(20, 16, card, cs.onSurface, sub, cs.primary, const Color(0x0D000000), false);
    case AppStyle.ios18:
      return _Look(12, 16, card, cs.onSurface, sub, cs.primary, const Color(0x1A000000), true);
  }
}

// ------------------------------------------------------------
// 设置首页
// ------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) {
        final look = _lookOf(context);
        final ios = AppTheme.style.value == AppStyle.ios18;
        final body = ListView(
          padding: EdgeInsets.fromLTRB(look.pagePadding, ios ? 0 : 12, look.pagePadding, 32),
          children: [
            if (ios)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Text('设置', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: look.text)),
              ),
            _sectionTitle('外观', look),
            _card(context, look, [
              _row(
                context,
                look,
                leading: const Text('🎨', style: TextStyle(fontSize: 22)),
                title: '个性化',
                subtitle: '当前：${styleLabel(AppTheme.style.value)}',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PersonalizePage())),
              ),
            ]),
            _sectionTitle('游戏', look),
            _card(context, look, [
              _row(
                context,
                look,
                leading: Text(dual ? '👥' : '👤', style: const TextStyle(fontSize: 22)),
                title: '模式切换',
                subtitle: dual ? '当前：双人模式（同屏对战，${kTwoPlayerCount} 款）' : '当前：单人模式（$kSingleCount 款）',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ModePage())),
              ),
              _divider(look),
              _row(
                context,
                look,
                leading: const Text('🧩', style: TextStyle(fontSize: 22)),
                title: '第三方游戏',
                subtitle: '导入 .offpack 游戏包，或安装示例脚本游戏',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThirdPartyPage())),
              ),
              _divider(look),
              _row(
                context,
                look,
                leading: const Text('📦', style: TextStyle(fontSize: 22)),
                title: '导出游戏',
                subtitle: '把已导入的第三方游戏重新打包为 .offpack',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExportPage())),
              ),
            ]),
            _sectionTitle('支持', look),
            _card(context, look, [
              _row(
                context,
                look,
                leading: const Text('✉️', style: TextStyle(fontSize: 22)),
                title: '反馈',
                subtitle: '发送邮件至 $kFeedbackMail',
                onTap: () => openExternal(
                  context,
                  Uri(scheme: 'mailto', path: kFeedbackMail, queryParameters: {'subject': 'OffPlay v$kAppVersion 反馈'}),
                ),
              ),
              _divider(look),
              _row(
                context,
                look,
                leading: const Text('ℹ️', style: TextStyle(fontSize: 22)),
                title: '关于',
                subtitle: 'OffPlay v$kAppVersion · ${AppTheme.isIOS ? 'iOS' : 'Android'}',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage())),
              ),
            ]),
            _sectionTitle('开发者', look),
            _card(context, look, [
              _row(
                context,
                look,
                leading: const Text('🛠️', style: TextStyle(fontSize: 22)),
                title: '开发者',
                subtitle: '打包器：自己制作第三方游戏并导出 .offpack',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DeveloperPage())),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(child: Text('OffPlay v$kAppVersion · 纯离线 · 无广告', style: TextStyle(fontSize: 12, color: look.sub))),
            ),
          ],
        );
        return Scaffold(
          appBar: ios ? null : AppBar(title: const Text('设置')),
          body: SafeArea(child: body),
        );
      },
    );
  }
}

/// 目录计数直接取自 catalog，避免新增游戏后常量忘了同步。
final int kSingleCount = kGames.length;
final int kTwoPlayerCount = kTwoPlayerGames.length;

Widget _sectionTitle(String s, _Look look) => Padding(
      padding: EdgeInsets.fromLTRB(look.grouped ? 16 : 6, 18, 6, 8),
      child: Text(
        look.grouped ? s : s,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.grouped ? look.sub : look.sub),
      ),
    );

Widget _card(BuildContext context, _Look look, List<Widget> children) => Container(
      decoration: BoxDecoration(color: look.card, borderRadius: BorderRadius.circular(look.radius)),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );

Widget _divider(_Look look) => Padding(
      padding: EdgeInsets.only(left: 56),
      child: Container(height: 0.7, color: look.divider),
    );

Widget _row(BuildContext context, _Look look,
    {required Widget leading, required String title, String? subtitle, String? trailing, bool chevron = true, VoidCallback? onTap}) {
  return InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          SizedBox(width: 34, child: Center(child: leading)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15.5, color: look.text, fontWeight: FontWeight.w500)),
                if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle, style: TextStyle(fontSize: 12, color: look.sub))),
              ],
            ),
          ),
          if (trailing != null) Text(trailing, style: TextStyle(fontSize: 13, color: look.sub)),
          if (chevron) Icon(Icons.chevron_right_rounded, color: look.sub, size: 22),
        ],
      ),
    ),
  );
}

// ------------------------------------------------------------
// 个性化：风格切换（+ M3 自定义颜色 / iOS18 风格）
// ------------------------------------------------------------
class PersonalizePage extends StatelessWidget {
  const PersonalizePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyle>(
      valueListenable: AppTheme.style,
      builder: (context, style, _) {
        final look = _lookOf(context);
        final ios = AppTheme.style.value == AppStyle.ios18;
        return Scaffold(
          appBar: ios ? null : AppBar(title: const Text('个性化')),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(look.pagePadding, ios ? 0 : 12, look.pagePadding, 32),
              children: [
                if (ios)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 10),
                    child: Text('个性化', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: look.text)),
                  ),
                Text('界面风格', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.sub)),
                const SizedBox(height: 8),
                for (final s in AppTheme.styles) _StyleTile(style: s, selected: s == style, look: look),
                if (AppTheme.isIOS)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text('iOS 端提供「默认风格」与「iOS 18 系统 App 风格」，可随时切换。', style: TextStyle(fontSize: 12, color: look.sub)),
                  ),
                if (!AppTheme.isIOS) ...[
                  const SizedBox(height: 18),
                  if (style == AppStyle.m3)
                    _M3ColorPicker(look: look)
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('切换到 Material 3 后可以自定义主题色。', style: TextStyle(fontSize: 12, color: look.sub)),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StyleTile extends StatelessWidget {
  final AppStyle style;
  final bool selected;
  final _Look look;
  const _StyleTile({required this.style, required this.selected, required this.look});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(look.radius),
        onTap: () => AppTheme.setStyle(style),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: look.card,
            borderRadius: BorderRadius.circular(look.radius),
            border: Border.all(color: selected ? look.accent : Colors.transparent, width: 2),
          ),
          child: Row(
            children: [
              _StylePreview(style: style),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(styleLabel(style), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: look.text)),
                    const SizedBox(height: 3),
                    Text(styleDesc(style), style: TextStyle(fontSize: 12, color: look.sub)),
                  ],
                ),
              ),
              Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: selected ? look.accent : look.sub, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

/// 小尺寸风格预览图。
class _StylePreview extends StatelessWidget {
  final AppStyle style;
  const _StylePreview({required this.style});

  @override
  Widget build(BuildContext context) {
    late final Color bg, card, accent;
    late final double r;
    switch (style) {
      case AppStyle.classic:
        bg = const Color(0xFF0F1218);
        card = const Color(0xFF1E2637);
        accent = const Color(0xFF60A5FA);
        r = 6;
      case AppStyle.m3:
        final seed = AppTheme.seed.value;
        final sc = ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
        bg = sc.surface;
        card = sc.surfaceContainerHigh;
        accent = sc.primary;
        r = 8;
      case AppStyle.miuix:
        bg = const Color(0xFFF3F4F6);
        card = Colors.white;
        accent = const Color(0xFF3482FF);
        r = 8;
      case AppStyle.ios18:
        bg = const Color(0xFFF2F2F7);
        card = Colors.white;
        accent = const Color(0xFF007AFF);
        r = 5;
    }
    Widget bar(double w, double h, Color c, [double rad = 3]) => Container(width: w, height: h, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(rad)));
    return Container(
      width: 56,
      height: 72,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x22000000))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(20, 5, accent, 2.5),
          const SizedBox(height: 5),
          Container(
            width: 42,
            height: 18,
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(r)),
            child: Center(child: bar(16, 4, accent.withValues(alpha: 0.6), 2)),
          ),
          const SizedBox(height: 4),
          Row(children: [
            Container(width: 20, height: 20, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(r))),
            const SizedBox(width: 2),
            Container(width: 20, height: 20, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(r))),
          ]),
        ],
      ),
    );
  }
}

class _M3ColorPicker extends StatelessWidget {
  final _Look look;
  const _M3ColorPicker({required this.look});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: AppTheme.seed,
      builder: (context, seed, _) {
        final hsv = HSVColor.fromColor(seed);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('主题颜色', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.sub)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final c in kSeedColors)
                  GestureDetector(
                    onTap: () => AppTheme.setSeed(c),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: seed.toARGB32() == c.toARGB32() ? look.text : Colors.transparent, width: 3)),
                      child: seed.toARGB32() == c.toARGB32() ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text('自定义颜色', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.sub)),
                const Spacer(),
                Container(width: 26, height: 26, decoration: BoxDecoration(color: seed, shape: BoxShape.circle, border: Border.all(color: look.divider))),
              ],
            ),
            Slider(
              value: hsv.hue.clamp(0, 360),
              min: 0,
              max: 360,
              activeColor: seed,
              onChanged: (v) => AppTheme.setSeed(HSVColor.fromAHSV(1, v, 0.72, 0.78).toColor()),
            ),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------
// 模式切换
// ------------------------------------------------------------
class ModePage extends StatelessWidget {
  const ModePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) {
        final look = _lookOf(context);
        final ios = AppTheme.style.value == AppStyle.ios18;
        return Scaffold(
          appBar: ios ? null : AppBar(title: const Text('模式切换')),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(look.pagePadding, ios ? 0 : 12, look.pagePadding, 32),
              children: [
                if (ios)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text('模式切换', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: look.text)),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('请选择游戏模式', style: TextStyle(fontSize: 14, color: look.sub)),
                ),
                _modeCard(
                  context,
                  look,
                  selected: !dual,
                  emoji: '👤',
                  title: '单人模式',
                  desc: '$kSingleCount 款单人离线小游戏：合成大西瓜、小恐龙、俄罗斯方块、数独、扫雷……',
                  onTap: () async {
                    await AppTheme.setDualMode(false);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 12),
                _modeCard(
                  context,
                  look,
                  selected: dual,
                  emoji: '👥',
                  title: '双人模式',
                  desc: '$kTwoPlayerCount 款适合两人同屏对战的单机小游戏：双人乒乓球、双人贪吃蛇、双人坦克、双人俄罗斯方块、双人五子棋……',
                  onTap: () async {
                    await AppTheme.setDualMode(true);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text('选择后立即生效，之后随时可以在「设置 → 模式切换」中更换。', style: TextStyle(fontSize: 12, color: look.sub)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _modeCard(BuildContext context, _Look look, {required bool selected, required String emoji, required String title, required String desc, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(look.radius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: look.card,
          borderRadius: BorderRadius.circular(look.radius),
          border: Border.all(color: selected ? look.accent : Colors.transparent, width: 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: look.text)),
                  const SizedBox(height: 4),
                  Text(desc, style: TextStyle(fontSize: 12.5, height: 1.4, color: look.sub)),
                ],
              ),
            ),
            Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: selected ? look.accent : look.sub),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// 关于
// ------------------------------------------------------------
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(context);
    final ios = AppTheme.style.value == AppStyle.ios18;
    final plat = AppTheme.isIOS ? 'iOS' : 'Android';
    return Scaffold(
      appBar: ios ? null : AppBar(title: const Text('关于')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(look.pagePadding, ios ? 0 : 12, look.pagePadding, 32),
          children: [
            if (ios)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Text('关于', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: look.text)),
              ),
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                alignment: Alignment.center,
                child: const Text('🎮', style: TextStyle(fontSize: 42)),
              ),
            ),
            const SizedBox(height: 12),
            Center(child: Text('OffPlay', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: look.text))),
            const SizedBox(height: 4),
            Center(child: Text('版本 $kAppVersion · $plat', style: TextStyle(fontSize: 13, color: look.sub))),
            const SizedBox(height: 4),
            Center(child: Text('纯离线小游戏合集 · $kSingleCount 款单人 + $kTwoPlayerCount 款双人', style: TextStyle(fontSize: 12, color: look.sub))),
            const SizedBox(height: 20),
            _card(context, look, [
              _row(
                context,
                look,
                leading: const Icon(Icons.code_rounded, size: 22),
                title: 'GitHub 仓库',
                subtitle: 'kmh888-creator/OffPlay（$plat 端源码）',
                onTap: () => openExternal(context, Uri.parse(kGithubRepo)),
              ),
              _divider(look),
              _row(
                context,
                look,
                leading: Icon(ios ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22),
                title: 'GitHub 分发页',
                subtitle: ios ? '下载 iOS 端 IPA（未签名）' : '下载 Android 端 APK',
                onTap: () => openExternal(context, Uri.parse(kGithubReleases)),
              ),
            ]),
            const SizedBox(height: 18),
            Center(child: Text('本应用完全离线运行，不收集任何数据。\n小游戏界面参考同类经典玩法，代码全部自研实现。', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5, color: look.sub))),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// 开发者（v1.6）：打包器入口 · 内置教学 · 环境信息
// ------------------------------------------------------------
void _devToast(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
}

class DeveloperPage extends StatefulWidget {
  const DeveloperPage({super.key});

  @override
  State<DeveloperPage> createState() => _DeveloperPageState();
}

class _DeveloperPageState extends State<DeveloperPage> with WidgetsBindingObserver {
  PackagerInfo _info = const PackagerInfo();
  PackagerInstallStatus _st = const PackagerInstallStatus();
  bool _loading = true;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TpStore.ensureInit();
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!DevTools.isAndroidNative) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final info = await DevTools.packagerInfo();
    final st = await DevTools.installStatus();
    if (!mounted) return;
    setState(() {
      _info = info;
      _st = st;
      _loading = false;
    });
    if (st.busy) _startPolling();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 350), (t) async {
      final st = await DevTools.installStatus();
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _st = st);
      if (!st.busy) {
        t.cancel();
        final info = await DevTools.packagerInfo();
        if (mounted) {
          setState(() => _info = info);
          if (st.state == PackagerInstallStatus.success) {
            _devToast(context, '✅ 打包器已安装，点「打开打包器」开始制作游戏');
          } else if (st.state == PackagerInstallStatus.failed) {
            _devToast(context, '打包器安装失败：${st.message.isEmpty ? '未知原因' : st.message}');
          }
        }
      }
    });
  }

  Future<void> _install() async {
    if (_st.busy) return;
    final ok = await DevTools.installPackager();
    if (!ok) {
      await DevTools.openInstallPermission();
      if (mounted) _devToast(context, '请在设置里打开「允许来自此来源的应用」，然后返回本页再点「安装打包器」');
      return;
    }
    setState(() {
      _st = const PackagerInstallStatus(state: PackagerInstallStatus.preparing, message: '正在准备安装包…');
    });
    _startPolling();
  }

  Future<void> _open() async {
    final ok = await DevTools.openPackager();
    if (!ok && mounted) _devToast(context, '打不开打包器：请先点「安装打包器」');
  }

  void _openBuiltin() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PackagerPage()));
  }

  String _statusLine() {
    switch (_st.state) {
      case PackagerInstallStatus.preparing:
        return '正在准备安装包…';
      case PackagerInstallStatus.installing:
        return '正在写入安装包 ${_st.progress}%';
      case PackagerInstallStatus.waitingUser:
        return _st.message.isEmpty ? '请在系统弹窗里点「安装」' : _st.message;
      case PackagerInstallStatus.success:
        return '✅ 安装完成';
      case PackagerInstallStatus.failed:
        return _st.message.isEmpty ? '安装失败' : _st.message;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(context);
    final ios = AppTheme.style.value == AppStyle.ios18;
    final android = DevTools.isAndroidNative;
    return Scaffold(
      appBar: ios ? null : AppBar(title: const Text('开发者')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(look.pagePadding, ios ? 0 : 12, look.pagePadding, 32),
          children: [
            if (ios)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Text('开发者', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: look.text)),
              ),
            _sectionTitle('打包器', look),
            _card(context, look, [
              if (android) _androidPackagerRow(look) else _builtinPackagerRow(look),
            ]),
            if (android && _st.state != PackagerInstallStatus.idle) ...[
              const SizedBox(height: 10),
              _card(context, look, [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _statusLine(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _st.state == PackagerInstallStatus.failed ? const Color(0xFFF87171) : look.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _st.state == PackagerInstallStatus.preparing
                              ? null
                              : (_st.state == PackagerInstallStatus.success ? 1.0 : _st.progress.clamp(0, 100) / 100.0),
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _st.state == PackagerInstallStatus.waitingUser
                            ? '系统要求确认：普通 Android 应用无法绕过系统安装确认这一步，点完「安装」后会自动继续。'
                            : (_st.busy ? '安装过程全自动，请稍候…' : ''),
                        style: TextStyle(fontSize: 12, color: look.sub, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
              child: Text(
                android
                    ? '打包器是独立 APK（约 200 KB）：安装后桌面完全隐藏、没有任何入口，只能从本页打开。'
                    : '打包器已经内置在 App 里，不需要安装第二个包，直接打开即可：里面有图文新手教程、3 个模板、代码编辑和试玩，导出 .offpack 后到「第三方游戏 → 导入游戏包」就能玩。',
                style: TextStyle(fontSize: 12.5, color: look.sub, height: 1.55),
              ),
            ),
            _sectionTitle('环境信息', look),
            _card(context, look, [
              _row(context, look, leading: const Icon(Icons.info_outline_rounded, size: 22), title: 'OffPlay', subtitle: '版本 v$kAppVersion · ${ios ? 'iOS18 风格' : styleLabel(AppTheme.style.value)}', chevron: false),
              _divider(look),
              _row(
                context,
                look,
                leading: Icon(ios ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22),
                title: '运行平台',
                subtitle: ios ? 'iOS' : (android ? 'Android（原生桥可用）' : '桌面 / 其他'),
                chevron: false,
              ),
              _divider(look),
              ValueListenableBuilder<List<dynamic>>(
                valueListenable: TpStore.games,
                builder: (context, games, _) => _row(
                  context,
                  look,
                  leading: const Text('🧩', style: TextStyle(fontSize: 20)),
                  title: '第三方游戏',
                  subtitle: '已导入 ${games.length} 款 · 内置 $kSingleCount 款单人 / $kTwoPlayerCount 款双人',
                  chevron: false,
                ),
              ),
              _divider(look),
              _row(context, look, leading: const Text('📦', style: TextStyle(fontSize: 20)), title: '脚本包格式', subtitle: '.offpack（zip：manifest.json + games/<id>/main.dart）· $kThirdPartyVersionTag', chevron: false),
            ]),
            const SizedBox(height: 16),
            Center(child: Text('开发者工具完全离线运行', style: TextStyle(fontSize: 12, color: look.sub))),
          ],
        ),
      ),
    );
  }

  Widget _builtinPackagerRow(_Look look) {
    return _row(
      context,
      look,
      leading: const Text('🧰', style: TextStyle(fontSize: 22)),
      title: '打包器',
      subtitle: '已内置在本 App 里 · 图文教程 / 模板 / 试玩 / 导出 .offpack',
      trailing: '打开',
      onTap: _openBuiltin,
    );
  }

  Widget _androidPackagerRow(_Look look) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    }
    if (_info.installed) {
      return Column(
        children: [
          _row(
            context,
            look,
            leading: const Text('🧰', style: TextStyle(fontSize: 22)),
            title: '打包器',
            subtitle: '已安装${_info.version.isNotEmpty ? ' v${_info.version}' : ''} · 独立隐藏 APK，只能从 OffPlay 打开',
            trailing: '打开',
            onTap: _open,
          ),
          _divider(look),
          _row(
            context,
            look,
            leading: const Icon(Icons.system_update_alt_rounded, size: 22),
            title: '重新安装 / 更新打包器',
            subtitle: '从 OffPlay 内嵌的 APK 重新安装一次（约 200 KB）',
            chevron: false,
            onTap: _st.busy ? null : _install,
          ),
        ],
      );
    }
    if (!_info.canRequestInstall) {
      return _row(
        context,
        look,
        leading: const Icon(Icons.security_rounded, size: 22),
        title: '先允许安装未知应用',
        subtitle: '点这里打开系统开关：「允许来自此来源的应用」，返回后即可安装打包器',
        trailing: '去允许',
        onTap: () async {
          await DevTools.openInstallPermission();
        },
      );
    }
    return Column(
      children: [
        _row(
          context,
          look,
          leading: const Text('🧰', style: TextStyle(fontSize: 22)),
          title: '安装打包器',
          subtitle: '独立隐藏 APK（约 200 KB）· 装完桌面没有图标，只能从 OffPlay 打开',
          trailing: _st.busy ? '安装中' : '安装',
          onTap: _st.busy ? null : _install,
        ),
      ],
    );
  }
}
