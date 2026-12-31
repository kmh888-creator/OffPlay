import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cui;
import 'package:flutter/foundation.dart';
import 'engine/base.dart';

/// 应用外观风格。
/// Android：classic（默认）/ m3；iOS：classic（默认）/ ios18。
/// v1.8 起不再自绘“高仿”界面：
///  · m3 全部使用官方 Material 3 组件（SearchBar / ChoiceChip / Card.filled / SegmentedButton …）
///  · ios18 全部使用真正的 Cupertino 组件（CupertinoSliverNavigationBar / CupertinoListSection …）
///  · 原来自绘仿 MIUI X 的 miuix 风格没有官方组件可用，已移除（旧配置自动回落默认风格）
enum AppStyle { classic, m3, ios18 }

const List<AppStyle> kAndroidStyles = [AppStyle.classic, AppStyle.m3];
const List<AppStyle> kIosStyles = [AppStyle.classic, AppStyle.ios18];

String styleLabel(AppStyle s) {
  switch (s) {
    case AppStyle.classic:
      return '默认风格';
    case AppStyle.m3:
      return 'Material 3';
    case AppStyle.ios18:
      return 'iOS 18';
  }
}

String styleDesc(AppStyle s) {
  switch (s) {
    case AppStyle.classic:
      return 'OffPlay 深色夜间界面，离线小游戏原始风格';
    case AppStyle.m3:
      return '真正的 Material 3 组件 + Material You 配色，可自定义主题色';
    case AppStyle.ios18:
      return '真正的 iOS 18 系统组件（Cupertino），大标题 + 分组列表';
  }
}

/// M3 可选的预设主题色。
const List<Color> kSeedColors = [
  Color(0xFF6750A4),
  Color(0xFF4F8DF7),
  Color(0xFF00897B),
  Color(0xFF2E7D32),
  Color(0xFFF4511E),
  Color(0xFFE53935),
  Color(0xFFD81B60),
  Color(0xFF8E24AA),
  Color(0xFF546E7A),
  Color(0xFF6D4C41),
  Color(0xFF00ACC1),
  Color(0xFFFFB300),
];

/// 全局外观/模式状态（持久化到 SharedPreferences）。
class AppTheme {
  static final ValueNotifier<AppStyle> style = ValueNotifier(AppStyle.classic);
  static final ValueNotifier<Color> seed = ValueNotifier(const Color(0xFF4F8DF7));
  /// true = 双人模式
  static final ValueNotifier<bool> dualMode = ValueNotifier(false);
  static bool isIOS = false;

  static List<AppStyle> get styles => isIOS ? kIosStyles : kAndroidStyles;

  static bool get isIOSStyle => style.value == AppStyle.ios18;

  static Future<void> load() async {
    isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final p = AppState.prefs;
    final saved = p?.getString('style');
    final allowed = styles;
    AppStyle s = AppStyle.classic;
    for (final a in allowed) {
      if (a.name == saved) s = a;
    }
    style.value = s;
    final sc = p?.getInt('seed');
    if (sc != null) seed.value = Color(sc);
    dualMode.value = p?.getString('mode') == 'dual';
  }

  static Future<void> setStyle(AppStyle s) async {
    style.value = s;
    await AppState.prefs?.setString('style', s.name);
  }

  static Future<void> setSeed(Color c) async {
    seed.value = c;
    await AppState.prefs?.setInt('seed', c.toARGB32());
  }

  static Future<void> setDualMode(bool v) async {
    dualMode.value = v;
    await AppState.prefs?.setString('mode', v ? 'dual' : 'single');
  }

  static ThemeData theme() => buildTheme(style.value, seed.value);
}

ThemeData buildTheme(AppStyle s, Color seed) {
  switch (s) {
    case AppStyle.classic:
      return _classicTheme();
    case AppStyle.m3:
      return _m3Theme(seed);
    case AppStyle.ios18:
      return _iosTheme();
  }
}

ThemeData _classicTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4F8DF7), brightness: Brightness.dark);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF0F1218),
    cardColor: const Color(0xFF1E232E),
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0F1218), surfaceTintColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
  );
}

/// 真正的 Material 3 主题：ColorScheme.fromSeed（Material You 配色算法）+ 官方组件默认 M3 外观。
ThemeData _m3Theme(Color seed) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardColor: scheme.surfaceContainerLow,
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 0),
  );
}

/// iOS 18 风格下，Material 小游戏页面（关卡内 UI）用克制的中性主题；主页/设置全部由真正的 Cupertino 组件构成。
ThemeData _iosTheme() {
  const accent = Color(0xFF007AFF);
  final base = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light);
  final scheme = base.copyWith(primary: accent, onPrimary: Colors.white, surface: const Color(0xFFF2F2F7), onSurface: const Color(0xFF1C1C1E));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF2F2F7),
    splashFactory: NoSplash.splashFactory,
    // v1.9：Material Theme 会顺带插入一个由 Material 字体推导的 CupertinoTheme，若不覆盖，
    // iOS 18 风格下导航栏 Hero 转场（在 Overlay 层，位于页面内 CupertinoTheme 之外）会出现
    // “大标题 inherit:true / 小标题 inherit:false” 混用，debug 下断言失败、release 下标题样式跳变。
    cupertinoOverrideTheme: buildCupertinoTheme(),
  );
}

/// 真正的 iOS 18 Cupertino 主题（系统蓝 + 系统分组背景）。
cui.CupertinoThemeData buildCupertinoTheme() {
  return const cui.CupertinoThemeData(
    brightness: Brightness.light,
    primaryColor: cui.CupertinoColors.systemBlue,
    scaffoldBackgroundColor: cui.CupertinoColors.systemGroupedBackground,
    barBackgroundColor: cui.CupertinoColors.systemGroupedBackground,
    textTheme: cui.CupertinoTextThemeData(
      // v1.9：导航栏 Hero 转场会把大标题/小标题样式与 navActionTextStyle 做 TextStyle.lerp，
      // 三者 inherit 必须一致（默认 navActionTextStyle 是 inherit:false，这里显式给 inherit:true）。
      navLargeTitleTextStyle: TextStyle(inherit: true, fontSize: 34, fontWeight: FontWeight.w700, color: cui.CupertinoColors.label),
      navTitleTextStyle: TextStyle(inherit: true, fontSize: 17, fontWeight: FontWeight.w600, color: cui.CupertinoColors.label),
      navActionTextStyle: TextStyle(inherit: true, fontSize: 17, fontWeight: FontWeight.w400, color: cui.CupertinoColors.systemBlue),
    ),
  );
}

/// iOS 18 风格下用真正的 Cupertino 页面转场（支持左缘右滑返回），其余风格用 Material 转场。
PageRoute<T> appRoute<T>(WidgetBuilder b) {
  if (AppTheme.isIOSStyle) {
    return cui.CupertinoPageRoute<T>(builder: b);
  }
  return MaterialPageRoute<T>(builder: b);
}

/// 统一的页面外壳：iOS 18 风格用真正的 CupertinoPageScaffold + 导航栏，其余用 Material Scaffold + AppBar。
Widget styleScaffold(BuildContext context, {required String title, required Widget body, Widget? trailing, Color? backgroundColor}) {
  if (AppTheme.isIOSStyle) {
    return ResumeAware(
      child: cui.CupertinoPageScaffold(
        backgroundColor: backgroundColor ?? cui.CupertinoColors.systemGroupedBackground,
        navigationBar: cui.CupertinoNavigationBar(
          middle: Text(title),
          trailing: trailing,
          backgroundColor: backgroundColor ?? cui.CupertinoColors.systemGroupedBackground,
          border: null,
        ),
        child: body,
      ),
    );
  }
  return ResumeAware(
    child: Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(title: Text(title), actions: trailing == null ? null : [trailing]),
      body: body,
    ),
  );
}
