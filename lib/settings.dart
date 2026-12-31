import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'devtools.dart';
import 'packager_page.dart';
import 'thirdparty/tp_store.dart';
import 'thirdparty_pages.dart';
import 'music.dart';
import 'engine/base.dart';
import 'theme.dart';

const String kAppVersion = '2.1.0';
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

// ------------------------------------------------------------
// 真正的 Cupertino（iOS 18）通用积木
// ------------------------------------------------------------
Color _iosSecondary(BuildContext c) => cui.CupertinoColors.secondaryLabel.resolveFrom(c);

Widget _iosPage(BuildContext context, String title, List<Widget> children, {Widget? trailing}) {
  return ResumeAware(child: cui.CupertinoTheme(
    data: buildCupertinoTheme(),
    child: cui.CupertinoPageScaffold(
      backgroundColor: cui.CupertinoColors.systemGroupedBackground,
      child: CustomScrollView(
        slivers: [
          cui.CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            trailing: trailing,
            backgroundColor: cui.CupertinoColors.systemGroupedBackground,
          ),
          cui.SliverSafeArea(
            top: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.only(bottom: 32),
              sliver: SliverList.list(children: children),
            ),
          ),
        ],
      ),
    ),
  ));
}

Widget _iosSection(BuildContext context, {String? header, String? footer, required List<Widget> children}) {
  final sec = _iosSecondary(context);
  return cui.CupertinoListSection.insetGrouped(
    header: header == null ? null : Text(header, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sec)),
    footer: footer == null ? null : Text(footer, style: TextStyle(fontSize: 12.5, height: 1.4, color: sec)),
    children: children,
  );
}

Widget _iosTile(BuildContext context,
    {Widget? leading, required String title, String? subtitle, String? trailing, bool chevron = true, VoidCallback? onTap}) {
  Widget? tr;
  if (trailing != null) {
    tr = Row(mainAxisSize: MainAxisSize.min, children: [
      Text(trailing, style: TextStyle(fontSize: 15, color: _iosSecondary(context))),
      if (chevron) const cui.CupertinoListTileChevron(),
    ]);
  } else if (chevron && onTap != null) {
    tr = const cui.CupertinoListTileChevron();
  }
  return cui.CupertinoListTile(
    leading: leading,
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    trailing: tr,
    onTap: onTap,
  );
}

// ------------------------------------------------------------
// 默认 / Material 3 风格的视觉参数与积木
// ------------------------------------------------------------
class _Look {
  final double radius, pagePadding;
  final Color card, text, sub, accent, divider;
  final bool grouped, m3;
  _Look(this.radius, this.pagePadding, this.card, this.text, this.sub, this.accent, this.divider, this.grouped, this.m3);
}

_Look _lookOf(BuildContext context) {
  final th = Theme.of(context);
  final cs = th.colorScheme;
  switch (AppTheme.style.value) {
    case AppStyle.classic:
      return _Look(16, 14, th.cardColor, cs.onSurface, cs.onSurface.withValues(alpha: 0.58), cs.primary, const Color(0x14FFFFFF), false, false);
    case AppStyle.m3:
      return _Look(20, 16, cs.surfaceContainerLow, cs.onSurface, cs.onSurfaceVariant, cs.primary, cs.outlineVariant, false, true);
    case AppStyle.ios18:
      return _Look(12, 16, Colors.white, cs.onSurface, cs.onSurface.withValues(alpha: 0.6), const Color(0xFF007AFF), const Color(0x1A000000), true, false);
  }
}

Widget _sectionTitle(String s, _Look look) => Padding(
      padding: EdgeInsets.fromLTRB(look.m3 ? 4 : 6, 18, 6, 8),
      child: Text(
        s,
        style: TextStyle(fontSize: look.m3 ? 14 : 13, fontWeight: FontWeight.w600, color: look.m3 ? look.accent : look.sub),
      ),
    );

Widget _card(BuildContext context, _Look look, List<Widget> children) {
  if (look.m3) {
    return Card.filled(
      margin: EdgeInsets.zero,
      color: look.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(look.radius)),
      child: Column(children: children),
    );
  }
  return Container(
    decoration: BoxDecoration(color: look.card, borderRadius: BorderRadius.circular(look.radius)),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

Widget _divider(_Look look) {
  if (look.m3) return Divider(height: 1, indent: 56, color: look.divider.withValues(alpha: 0.5));
  return Padding(
    padding: const EdgeInsets.only(left: 56),
    child: Container(height: 0.7, color: look.divider),
  );
}

Widget _row(BuildContext context, _Look look,
    {required Widget leading, required String title, String? subtitle, String? trailing, bool chevron = true, VoidCallback? onTap}) {
  if (look.m3) {
    final Widget? tr = (trailing != null || chevron)
        ? Row(mainAxisSize: MainAxisSize.min, children: [
            if (trailing != null) Text(trailing, style: TextStyle(fontSize: 13, color: look.sub)),
            if (chevron) Icon(Icons.chevron_right_rounded, color: look.sub, size: 22),
          ])
        : null;
    return ListTile(
      leading: leading,
      title: Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: look.text)),
      subtitle: subtitle == null ? null : Text(subtitle, style: TextStyle(fontSize: 12.5, color: look.sub)),
      trailing: tr,
      onTap: onTap,
    );
  }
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
// 设置首页
// ------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) {
        if (AppTheme.isIOSStyle) return _ios(context, dual);
        final look = _lookOf(context);
        return ResumeAware(
          child: Scaffold(
            appBar: AppBar(title: const Text('设置')),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
              children: [
                _sectionTitle('外观', look),
                _card(context, look, [
                  _row(
                    context,
                    look,
                    leading: const Text('🎨', style: TextStyle(fontSize: 22)),
                    title: '个性化',
                    subtitle: '当前：${styleLabel(AppTheme.style.value)}',
                    onTap: () => Navigator.of(context).push(appRoute((_) => const PersonalizePage())),
                  ),
                ]),
                _sectionTitle('游戏', look),
                _card(context, look, [
                  ValueListenableBuilder<bool>(
                    valueListenable: MusicState.instance.enabled,
                    builder: (context, musicOn, _) => ValueListenableBuilder<List<MusicTrack>>(
                      valueListenable: MusicState.instance.tracks,
                      builder: (context, tr, _) => _row(
                        context,
                        look,
                        leading: const Text('🎵', style: TextStyle(fontSize: 22)),
                        title: '音乐',
                        subtitle: '背景音乐：${musicOn ? '已开启' : '已关闭'} · 列表 ${tr.length} 首',
                        onTap: () => Navigator.of(context).push(appRoute((_) => const MusicPage())),
                      ),
                    ),
                  ),
                  _divider(look),
                  _row(
                    context,
                    look,
                    leading: Text(dual ? '👥' : '👤', style: const TextStyle(fontSize: 22)),
                    title: '模式切换',
                    subtitle: dual ? '当前：双人模式（同屏对战，$kTwoPlayerCount 款）' : '当前：单人模式（$kSingleCount 款）',
                    onTap: () => Navigator.of(context).push(appRoute((_) => const ModePage())),
                  ),
                  _divider(look),
                  _row(
                    context,
                    look,
                    leading: const Text('🧩', style: TextStyle(fontSize: 22)),
                    title: '第三方游戏',
                    subtitle: '导入 .offpack 游戏包，或安装示例脚本游戏',
                    onTap: () => Navigator.of(context).push(appRoute((_) => const ThirdPartyPage())),
                  ),
                  _divider(look),
                  _row(
                    context,
                    look,
                    leading: const Text('📦', style: TextStyle(fontSize: 22)),
                    title: '导出游戏',
                    subtitle: '把已导入的第三方游戏重新打包为 .offpack',
                    onTap: () => Navigator.of(context).push(appRoute((_) => const ExportPage())),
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
                    onTap: () => Navigator.of(context).push(appRoute((_) => const AboutPage())),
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
                    onTap: () => Navigator.of(context).push(appRoute((_) => const DeveloperPage())),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Center(child: Text('OffPlay v$kAppVersion · 纯离线 · 无广告', style: TextStyle(fontSize: 12, color: look.sub))),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _ios(BuildContext context, bool dual) {
    return _iosPage(context, '设置', [
      _iosSection(context, header: '外观', children: [
        _iosTile(
          context,
          leading: const Text('🎨', style: TextStyle(fontSize: 22)),
          title: '个性化',
          subtitle: '当前：${styleLabel(AppTheme.style.value)}',
          onTap: () => Navigator.of(context).push(appRoute((_) => const PersonalizePage())),
        ),
      ]),
      _iosSection(context, header: '游戏', children: [
        ValueListenableBuilder<bool>(
          valueListenable: MusicState.instance.enabled,
          builder: (context, musicOn, _) => ValueListenableBuilder<List<MusicTrack>>(
            valueListenable: MusicState.instance.tracks,
            builder: (context, tr, _) => _iosTile(
              context,
              leading: const Text('🎵', style: TextStyle(fontSize: 22)),
              title: '音乐',
              subtitle: '背景音乐：${musicOn ? '已开启' : '已关闭'} · 列表 ${tr.length} 首',
              onTap: () => Navigator.of(context).push(appRoute((_) => const MusicPage())),
            ),
          ),
        ),
        _iosTile(
          context,
          leading: Text(dual ? '👥' : '👤', style: const TextStyle(fontSize: 22)),
          title: '模式切换',
          subtitle: dual ? '当前：双人模式（同屏对战，$kTwoPlayerCount 款）' : '当前：单人模式（$kSingleCount 款）',
          onTap: () => Navigator.of(context).push(appRoute((_) => const ModePage())),
        ),
        _iosTile(
          context,
          leading: const Text('🧩', style: TextStyle(fontSize: 22)),
          title: '第三方游戏',
          subtitle: '导入 .offpack 游戏包，或安装示例脚本游戏',
          onTap: () => Navigator.of(context).push(appRoute((_) => const ThirdPartyPage())),
        ),
        _iosTile(
          context,
          leading: const Text('📦', style: TextStyle(fontSize: 22)),
          title: '导出游戏',
          subtitle: '把已导入的第三方游戏重新打包为 .offpack',
          onTap: () => Navigator.of(context).push(appRoute((_) => const ExportPage())),
        ),
      ]),
      _iosSection(context, header: '支持', children: [
        _iosTile(
          context,
          leading: const Text('✉️', style: TextStyle(fontSize: 22)),
          title: '反馈',
          subtitle: '发送邮件至 $kFeedbackMail',
          onTap: () => openExternal(
            context,
            Uri(scheme: 'mailto', path: kFeedbackMail, queryParameters: {'subject': 'OffPlay v$kAppVersion 反馈'}),
          ),
        ),
        _iosTile(
          context,
          leading: const Text('ℹ️', style: TextStyle(fontSize: 22)),
          title: '关于',
          subtitle: 'OffPlay v$kAppVersion · ${AppTheme.isIOS ? 'iOS' : 'Android'}',
          onTap: () => Navigator.of(context).push(appRoute((_) => const AboutPage())),
        ),
      ]),
      _iosSection(context, header: '开发者', children: [
        _iosTile(
          context,
          leading: const Text('🛠️', style: TextStyle(fontSize: 22)),
          title: '开发者',
          subtitle: '打包器：自己制作第三方游戏并导出 .offpack',
          onTap: () => Navigator.of(context).push(appRoute((_) => const DeveloperPage())),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Center(child: Text('OffPlay v$kAppVersion · 纯离线 · 无广告', style: TextStyle(fontSize: 12, color: _iosSecondary(context)))),
      ),
    ]);
  }
}

/// 目录计数直接取自 catalog，避免新增游戏后常量忘了同步。
final int kSingleCount = kGames.length;
final int kTwoPlayerCount = kTwoPlayerGames.length;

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
        if (AppTheme.isIOSStyle) return _ios(context, style);
        final look = _lookOf(context);
        return ResumeAware(
          child: Scaffold(
            appBar: AppBar(title: const Text('个性化')),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
              children: [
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
          ),
        );
      },
    );
  }

  Widget _ios(BuildContext context, AppStyle style) {
    return _iosPage(context, '个性化', [
      _iosSection(
        context,
        header: '界面风格',
        footer: 'iOS 端提供「默认风格」与「iOS 18 系统 App 风格」，可随时切换。',
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: cui.CupertinoSlidingSegmentedControl<AppStyle>(
              groupValue: style,
              backgroundColor: const Color(0xFFE9E9EF),
              children: {
                for (final s in kIosStyles)
                  s: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                    child: Text(styleLabel(s), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  ),
              },
              onValueChanged: (v) {
                if (v != null) AppTheme.setStyle(v);
              },
            ),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
        child: Text(styleDesc(style), style: TextStyle(fontSize: 12.5, height: 1.5, color: _iosSecondary(context))),
      ),
    ]);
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

  static const String _hint = '选择后立即生效，之后随时可以在「设置 → 模式切换」中更换。';

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppTheme.dualMode,
      builder: (context, dual, _) {
        if (AppTheme.isIOSStyle) return _ios(context, dual);
        final look = _lookOf(context);
        return ResumeAware(
          child: Scaffold(
            appBar: AppBar(title: const Text('模式切换')),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, left: 4),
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
                  padding: const EdgeInsets.only(top: 16, left: 4),
                  child: Text(_hint, style: TextStyle(fontSize: 12, color: look.sub)),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _modeCard(BuildContext context, _Look look, {required bool selected, required String emoji, required String title, required String desc, required VoidCallback onTap}) {
    final cs = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(16),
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
    );
    if (look.m3) {
      return Card.filled(
        margin: EdgeInsets.zero,
        color: selected ? cs.secondaryContainer : cs.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(look.radius), side: BorderSide(color: selected ? cs.primary : Colors.transparent, width: 2)),
        child: InkWell(onTap: onTap, child: content),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(look.radius),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: look.card,
          borderRadius: BorderRadius.circular(look.radius),
          border: Border.all(color: selected ? look.accent : Colors.transparent, width: 2),
        ),
        child: content,
      ),
    );
  }

  Widget _ios(BuildContext context, bool dual) {
    return _iosPage(context, '模式切换', [
      _iosSection(context, header: '请选择游戏模式', footer: _hint, children: [
        cui.CupertinoListTile(
          leading: const Text('👤', style: TextStyle(fontSize: 26)),
          title: const Text('单人模式'),
          subtitle: Text('$kSingleCount 款单人离线小游戏：合成大西瓜、小恐龙、俄罗斯方块、数独、扫雷……', maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: !dual ? const Icon(cui.CupertinoIcons.check_mark, color: cui.CupertinoColors.systemBlue, size: 24) : null,
          onTap: () async {
            await AppTheme.setDualMode(false);
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
        cui.CupertinoListTile(
          leading: const Text('👥', style: TextStyle(fontSize: 26)),
          title: const Text('双人模式'),
          subtitle: Text('$kTwoPlayerCount 款适合两人同屏对战的单机小游戏：双人乒乓球、双人贪吃蛇、双人坦克、双人俄罗斯方块、双人五子棋……', maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: dual ? const Icon(cui.CupertinoIcons.check_mark, color: cui.CupertinoColors.systemBlue, size: 24) : null,
          onTap: () async {
            await AppTheme.setDualMode(true);
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ]),
    ]);
  }
}

// ------------------------------------------------------------
// 关于
// ------------------------------------------------------------
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const String _foot = '本应用完全离线运行，不收集任何数据。\n小游戏界面参考同类经典玩法，代码全部自研实现。';

  @override
  Widget build(BuildContext context) {
    if (AppTheme.isIOSStyle) return _ios(context);
    final look = _lookOf(context);
    final plat = AppTheme.isIOS ? 'iOS' : 'Android';
    return ResumeAware(
      child: Scaffold(
        appBar: AppBar(title: const Text('关于')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
          children: [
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
                leading: Icon(AppTheme.isIOS ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22),
                title: 'GitHub 分发页',
                subtitle: AppTheme.isIOS ? '下载 iOS 端 IPA（未签名）' : '下载 Android 端 APK',
                onTap: () => openExternal(context, Uri.parse(kGithubReleases)),
              ),
            ]),
            const SizedBox(height: 18),
            Center(child: Text(_foot, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5, color: look.sub))),
          ],
        ),
      ),
      ),
    );
  }

  Widget _ios(BuildContext context) {
    final plat = AppTheme.isIOS ? 'iOS' : 'Android';
    final sec = _iosSecondary(context);
    return _iosPage(context, '关于', [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
        child: Column(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              alignment: Alignment.center,
              child: const Text('🎮', style: TextStyle(fontSize: 42)),
            ),
            const SizedBox(height: 10),
            const Text('OffPlay', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1C1C1E))),
            const SizedBox(height: 4),
            Text('版本 $kAppVersion · $plat', style: TextStyle(fontSize: 13, color: sec)),
            const SizedBox(height: 2),
            Text('纯离线小游戏合集 · $kSingleCount 款单人 + $kTwoPlayerCount 款双人', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: sec)),
          ],
        ),
      ),
      _iosSection(context, children: [
        _iosTile(
          context,
          leading: const Icon(Icons.code_rounded, size: 22, color: Color(0xFF1C1C1E)),
          title: 'GitHub 仓库',
          subtitle: 'kmh888-creator/OffPlay（$plat 端源码）',
          onTap: () => openExternal(context, Uri.parse(kGithubRepo)),
        ),
        _iosTile(
          context,
          leading: Icon(AppTheme.isIOS ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22, color: const Color(0xFF1C1C1E)),
          title: 'GitHub 分发页',
          subtitle: AppTheme.isIOS ? '下载 iOS 端 IPA（未签名）' : '下载 Android 端 APK',
          onTap: () => openExternal(context, Uri.parse(kGithubReleases)),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 0),
        child: Text(_foot, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5, color: sec)),
      ),
    ]);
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
    Navigator.of(context).push(appRoute((_) => const PackagerPage()));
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

  String get _packagerNote => DevTools.isAndroidNative
      ? '打包器是独立 APK（约 200 KB）：安装后桌面完全隐藏、没有任何入口，只能从本页打开。'
      : '打包器已经内置在 App 里，不需要安装第二个包，直接打开即可：里面有图文新手教程、3 个模板、代码编辑和试玩，导出 .offpack 后到「第三方游戏 → 导入游戏包」就能玩。';

  @override
  Widget build(BuildContext context) {
    if (AppTheme.isIOSStyle) return _buildIos(context);
    final look = _lookOf(context);
    final android = DevTools.isAndroidNative;
    return ResumeAware(
      child: Scaffold(
        appBar: AppBar(title: const Text('开发者')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
          children: [
            _sectionTitle('打包器', look),
            _card(context, look, [
              if (android) _androidPackagerRow(look) else _builtinPackagerRow(look),
            ]),
            if (android && _st.state != PackagerInstallStatus.idle) ...[
              const SizedBox(height: 10),
              _statusCard(look),
            ],
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
              child: Text(_packagerNote, style: TextStyle(fontSize: 12.5, color: look.sub, height: 1.55)),
            ),
            _sectionTitle('环境信息', look),
            _card(context, look, [
              _row(context, look, leading: const Icon(Icons.info_outline_rounded, size: 22), title: 'OffPlay', subtitle: '版本 v$kAppVersion · ${styleLabel(AppTheme.style.value)}', chevron: false),
              _divider(look),
              _row(
                context,
                look,
                leading: Icon(AppTheme.isIOS ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22),
                title: '运行平台',
                subtitle: AppTheme.isIOS ? 'iOS' : (android ? 'Android（原生桥可用）' : '桌面 / 其他'),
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
      ),
    );
  }

  Widget _statusCard(_Look look) {
    return _card(context, look, [
      Padding(
        padding: EdgeInsets.fromLTRB(look.m3 ? 16 : 14, 12, look.m3 ? 16 : 14, 14),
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
    ]);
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

  // ---------------- iOS 18：真正的 Cupertino 列表 ----------------
  Widget _buildIos(BuildContext context) {
    final android = DevTools.isAndroidNative;
    final sec = _iosSecondary(context);
    return _iosPage(context, '开发者', [
      _iosSection(context, header: '打包器', children: _iosPackagerTiles(android)),
      if (android && _st.state != PackagerInstallStatus.idle)
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _statusLine(),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _st.state == PackagerInstallStatus.failed ? const Color(0xFFD93025) : const Color(0xFF1C1C1E)),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _st.state == PackagerInstallStatus.preparing
                      ? null
                      : (_st.state == PackagerInstallStatus.success ? 1.0 : _st.progress.clamp(0, 100) / 100.0),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
              if (_st.state == PackagerInstallStatus.waitingUser || _st.busy)
                Text(
                  _st.state == PackagerInstallStatus.waitingUser
                      ? '系统要求确认：普通 Android 应用无法绕过系统安装确认这一步，点完「安装」后会自动继续。'
                      : '安装过程全自动，请稍候…',
                  style: TextStyle(fontSize: 12, color: sec, height: 1.45),
                ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
        child: Text(_packagerNote, style: TextStyle(fontSize: 12.5, color: sec, height: 1.55)),
      ),
      _iosSection(context, header: '环境信息', children: [
        _iosTile(context, leading: const Icon(Icons.info_outline_rounded, size: 22, color: Color(0xFF1C1C1E)), title: 'OffPlay', subtitle: '版本 v$kAppVersion · ${styleLabel(AppTheme.style.value)}', chevron: false),
        _iosTile(
          context,
          leading: Icon(AppTheme.isIOS ? Icons.phone_iphone_rounded : Icons.android_rounded, size: 22, color: const Color(0xFF1C1C1E)),
          title: '运行平台',
          subtitle: AppTheme.isIOS ? 'iOS' : (android ? 'Android（原生桥可用）' : '桌面 / 其他'),
          chevron: false,
        ),
        ValueListenableBuilder<List<dynamic>>(
          valueListenable: TpStore.games,
          builder: (context, games, _) => _iosTile(
            context,
            leading: const Text('🧩', style: TextStyle(fontSize: 20)),
            title: '第三方游戏',
            subtitle: '已导入 ${games.length} 款 · 内置 $kSingleCount 款单人 / $kTwoPlayerCount 款双人',
            chevron: false,
          ),
        ),
        _iosTile(context, leading: const Text('📦', style: TextStyle(fontSize: 20)), title: '脚本包格式', subtitle: '.offpack（zip：manifest.json + games/<id>/main.dart）· $kThirdPartyVersionTag', chevron: false),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Center(child: Text('开发者工具完全离线运行', style: TextStyle(fontSize: 12, color: sec))),
      ),
    ]);
  }

  List<Widget> _iosPackagerTiles(bool android) {
    if (!android) {
      return [
        _iosTile(
          context,
          leading: const Text('🧰', style: TextStyle(fontSize: 22)),
          title: '打包器',
          subtitle: '已内置在本 App 里 · 图文教程 / 模板 / 试玩 / 导出 .offpack',
          trailing: '打开',
          onTap: _openBuiltin,
        ),
      ];
    }
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.all(18),
          child: Center(child: cui.CupertinoActivityIndicator()),
        ),
      ];
    }
    if (_info.installed) {
      return [
        _iosTile(
          context,
          leading: const Text('🧰', style: TextStyle(fontSize: 22)),
          title: '打包器',
          subtitle: '已安装${_info.version.isNotEmpty ? ' v${_info.version}' : ''} · 独立隐藏 APK，只能从 OffPlay 打开',
          trailing: '打开',
          onTap: _open,
        ),
        _iosTile(
          context,
          leading: const Icon(Icons.system_update_alt_rounded, size: 22, color: Color(0xFF1C1C1E)),
          title: '重新安装 / 更新打包器',
          subtitle: '从 OffPlay 内嵌的 APK 重新安装一次（约 200 KB）',
          chevron: false,
          onTap: _st.busy ? null : _install,
        ),
      ];
    }
    if (!_info.canRequestInstall) {
      return [
        _iosTile(
          context,
          leading: const Icon(Icons.security_rounded, size: 22, color: Color(0xFF1C1C1E)),
          title: '先允许安装未知应用',
          subtitle: '点这里打开系统开关：「允许来自此来源的应用」，返回后即可安装打包器',
          trailing: '去允许',
          onTap: () async {
            await DevTools.openInstallPermission();
          },
        ),
      ];
    }
    return [
      _iosTile(
        context,
        leading: const Text('🧰', style: TextStyle(fontSize: 22)),
        title: '安装打包器',
        subtitle: '独立隐藏 APK（约 200 KB）· 装完桌面没有图标，只能从 OffPlay 打开',
        trailing: _st.busy ? '安装中' : '安装',
        onTap: _st.busy ? null : _install,
      ),
    ];
  }
}

// ------------------------------------------------------------
// v1.9 音乐：开关（最上）→ 导入 → 播放方式 → 音乐列表（最下）
// ------------------------------------------------------------
class MusicPage extends StatefulWidget {
  const MusicPage({super.key});
  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  bool _busy = false;

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MusicState.instance.importFiles();
    if (!mounted) return;
    setState(() => _busy = false);
    final String msg;
    if (r.added > 0) {
      msg = r.message == null ? '已导入 ${r.added} 首音乐' : '已导入 ${r.added} 首，${r.message}';
    } else {
      msg = r.message ?? '没有选择文件';
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleTrack(MusicTrack t) async {
    final ms = MusicState.instance;
    if (ms.currentId.value == t.id) {
      await ms.toggle();
    } else {
      final i = ms.tracks.value.indexWhere((e) => e.id == t.id);
      if (i >= 0) await ms.playAt(i);
    }
  }

  String _subtitle(MusicTrack t, {required bool isCur}) {
    final parts = <String>[];
    if (t.ext.isNotEmpty) parts.add(t.ext);
    if (t.sizeLabel.isNotEmpty) parts.add(t.sizeLabel);
    if (isCur) parts.add(MusicState.instance.playing.value ? '正在播放' : '已暂停');
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final ms = MusicState.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: ms.enabled,
      builder: (context, en, _) => ValueListenableBuilder<int>(
        valueListenable: ms.mode,
        builder: (context, md, _) => ValueListenableBuilder<List<MusicTrack>>(
          valueListenable: ms.tracks,
          builder: (context, list, _) => ValueListenableBuilder<String?>(
            valueListenable: ms.currentId,
            builder: (context, cur, _) => ValueListenableBuilder<bool>(
              valueListenable: ms.playing,
              builder: (context, playing, _) {
                if (AppTheme.isIOSStyle) return _ios(context, en, md, list, cur, playing);
                return _material(context, en, md, list, cur, playing);
              },
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- 默认 / Material 3 ----------------
  Widget _material(BuildContext context, bool en, int md, List<MusicTrack> list, String? cur, bool playing) {
    final look = _lookOf(context);
    return ResumeAware(
      child: Scaffold(
        appBar: AppBar(title: const Text('音乐')),
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(look.pagePadding, 12, look.pagePadding, 32),
            children: [
              // 1. 最上面：开关
              _card(context, look, [_switchRow(context, look, en)]),
              const SizedBox(height: 12),
              // 2. 紧接着：导入
              _card(context, look, [_importRow(look)]),
              // 3. 播放方式
              _sectionTitle('播放方式', look),
              _card(context, look, [_modeControl(look, md)]),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                child: Text(musicModeDesc(md), style: TextStyle(fontSize: 12, height: 1.45, color: look.sub)),
              ),
              // 4. 最下面：音乐列表
              _sectionTitle('音乐列表（${list.length} 首）', look),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Text(
                    '还没有音乐。点上面的「导入音乐」选择手机里的 mp3 / m4a / aac / wav / ogg / flac 等音频文件，导入后就会出现在这里，点一下即可播放。',
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: look.sub),
                  ),
                )
              else
                _card(context, look, [
                  for (int i = 0; i < list.length; i++) ...[
                    if (i > 0) _divider(look),
                    _trackRow(look, list[i], isCur: cur == list[i].id, playing: playing),
                  ],
                ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow(BuildContext context, _Look look, bool en) {
    final ms = MusicState.instance;
    final desc = en ? '已开启：进入游戏与浏览时自动播放音乐' : '已关闭：不播放任何音乐';
    if (look.m3) {
      return SwitchListTile(
        secondary: const Text('🎵', style: TextStyle(fontSize: 22)),
        title: const Text('音乐'),
        subtitle: Text(desc),
        value: en,
        onChanged: (v) => ms.setEnabled(v),
      );
    }
    return InkWell(
      onTap: () => ms.setEnabled(!en),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          const SizedBox(width: 34, child: Center(child: Text('🎵', style: TextStyle(fontSize: 22)))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('音乐', style: TextStyle(fontSize: 15.5, color: look.text, fontWeight: FontWeight.w500)),
              Padding(padding: const EdgeInsets.only(top: 2), child: Text(desc, style: TextStyle(fontSize: 12, color: look.sub))),
            ]),
          ),
          Switch(value: en, onChanged: (v) => ms.setEnabled(v)),
        ]),
      ),
    );
  }

  Widget _importRow(_Look look) {
    return _row(
      context,
      look,
      leading: look.m3 ? Icon(Icons.library_music_outlined, size: 22, color: look.accent) : const Text('📥', style: TextStyle(fontSize: 22)),
      title: '导入音乐',
      subtitle: '支持 mp3 / m4a / aac / wav / ogg / flac 等主流音频格式，可多选',
      trailing: _busy ? '导入中…' : '选择文件',
      onTap: _busy ? null : _import,
    );
  }

  Widget _modeControl(_Look look, int md) {
    final ms = MusicState.instance;
    if (look.m3) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: SegmentedButton<int>(
          segments: const [
            ButtonSegment<int>(value: kMusicModeShuffle, label: Text('随机'), icon: Icon(Icons.shuffle_rounded)),
            ButtonSegment<int>(value: kMusicModeSequential, label: Text('列表顺序'), icon: Icon(Icons.format_list_numbered_rounded)),
          ],
          selected: {md},
          showSelectedIcon: false,
          onSelectionChanged: (s) => ms.setMode(s.first),
        ),
      );
    }
    return Column(children: [
      _modeOption(look, md, kMusicModeShuffle, '随机播放', '每首播完后从列表里随机抽一首'),
      _divider(look),
      _modeOption(look, md, kMusicModeSequential, '列表从上往下', '按列表顺序从上往下依次播放，播完回到第一首'),
    ]);
  }

  Widget _modeOption(_Look look, int md, int value, String title, String desc) {
    final sel = md == value;
    return InkWell(
      onTap: () => MusicState.instance.setMode(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(children: [
          SizedBox(
            width: 34,
            child: Center(
              child: Icon(value == kMusicModeShuffle ? Icons.shuffle_rounded : Icons.format_list_numbered_rounded, size: 22, color: sel ? look.accent : look.sub),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 15.5, color: look.text, fontWeight: FontWeight.w500)),
              Padding(padding: const EdgeInsets.only(top: 2), child: Text(desc, style: TextStyle(fontSize: 12, color: look.sub))),
            ]),
          ),
          Icon(sel ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: sel ? look.accent : look.sub, size: 22),
        ]),
      ),
    );
  }

  Widget _trackRow(_Look look, MusicTrack t, {required bool isCur, required bool playing}) {
    final ms = MusicState.instance;
    final color = look.accent;
    final trailing = Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: isCur && playing ? '暂停' : '播放',
        icon: Icon(isCur && playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 30, color: color),
        onPressed: () => _toggleTrack(t),
      ),
      IconButton(
        tooltip: '删除',
        icon: Icon(Icons.delete_outline_rounded, size: 22, color: look.sub),
        onPressed: () => ms.removeTrack(t.id),
      ),
    ]);
    final titleStyle = TextStyle(fontSize: 15, fontWeight: isCur ? FontWeight.w700 : FontWeight.w500, color: isCur ? color : look.text);
    if (look.m3) {
      return ListTile(
        leading: Icon(isCur ? Icons.graphic_eq_rounded : Icons.music_note_rounded, color: isCur ? color : look.sub),
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
        subtitle: Text(_subtitle(t, isCur: isCur), style: TextStyle(fontSize: 12, color: look.sub)),
        trailing: trailing,
        onTap: () => _toggleTrack(t),
      );
    }
    return InkWell(
      onTap: () => _toggleTrack(t),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 2, 4),
        child: Row(children: [
          SizedBox(
            width: 34,
            child: Center(
              child: Icon(isCur ? Icons.graphic_eq_rounded : Icons.music_note_rounded, size: 22, color: isCur ? color : look.sub),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
              const SizedBox(height: 2),
              Text(_subtitle(t, isCur: isCur), style: TextStyle(fontSize: 12, color: look.sub)),
            ]),
          ),
          trailing,
        ]),
      ),
    );
  }

  // ---------------- iOS 18（真 Cupertino 组件） ----------------
  Widget _ios(BuildContext context, bool en, int md, List<MusicTrack> list, String? cur, bool playing) {
    final ms = MusicState.instance;
    final sec = _iosSecondary(context);
    const ink = Color(0xFF1C1C1E);
    return _iosPage(context, '音乐', [
      _iosSection(context, children: [
        cui.CupertinoListTile(
          leading: const Text('🎵', style: TextStyle(fontSize: 22)),
          title: const Text('音乐'),
          subtitle: Text(en ? '已开启：进入游戏与浏览时自动播放音乐' : '已关闭：不播放任何音乐', maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: cui.CupertinoSwitch(value: en, onChanged: (v) => ms.setEnabled(v)),
        ),
      ]),
      _iosSection(context, children: [
        _iosTile(
          context,
          leading: const Icon(cui.CupertinoIcons.music_note_2, size: 22, color: ink),
          title: '导入音乐',
          subtitle: '支持 mp3 / m4a / aac / wav / ogg / flac 等主流音频格式，可多选',
          trailing: _busy ? '导入中…' : '选择文件',
          onTap: _busy ? null : _import,
        ),
      ]),
      _iosSection(
        context,
        header: '播放方式',
        footer: musicModeDesc(md),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: cui.CupertinoSlidingSegmentedControl<int>(
              groupValue: md,
              backgroundColor: const Color(0xFFE9E9EF),
              children: {
                kMusicModeShuffle: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  child: Text('随机', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                ),
                kMusicModeSequential: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  child: Text('列表从上往下', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                ),
              },
              onValueChanged: (v) {
                if (v != null) ms.setMode(v);
              },
            ),
          ),
        ],
      ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 18, 32, 0),
          child: Text(
            '还没有音乐。点上面的「导入音乐」选择 mp3 / m4a / aac / wav / ogg / flac 等音频文件，导入后就会出现在这里，点一下即可播放。',
            style: TextStyle(fontSize: 12.5, height: 1.5, color: sec),
          ),
        )
      else
        _iosSection(
          context,
          header: '音乐列表（${list.length} 首）',
          children: [
            for (final t in list)
              cui.CupertinoListTile(
                leading: Icon(t.id == cur ? cui.CupertinoIcons.music_note_2 : cui.CupertinoIcons.music_note_2, size: 22, color: t.id == cur ? cui.CupertinoColors.systemBlue : ink),
                title: Text(
                  t.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: t.id == cur ? FontWeight.w700 : FontWeight.w400, color: t.id == cur ? cui.CupertinoColors.systemBlue : ink),
                ),
                subtitle: Text(_subtitle(t, isCur: t.id == cur), maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  cui.CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(34, 34),
                    onPressed: () => _toggleTrack(t),
                    child: Icon(t.id == cur && playing ? cui.CupertinoIcons.pause_circle_fill : cui.CupertinoIcons.play_circle_fill, size: 28, color: cui.CupertinoColors.systemBlue),
                  ),
                  cui.CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(34, 34),
                    onPressed: () => ms.removeTrack(t.id),
                    child: const Icon(cui.CupertinoIcons.delete, size: 20, color: cui.CupertinoColors.systemRed),
                  ),
                ]),
                onTap: () => _toggleTrack(t),
              ),
          ],
        ),
    ]);
  }
}
